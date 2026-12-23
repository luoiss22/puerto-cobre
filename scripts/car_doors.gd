class_name CarDoors
extends RefCounted

## Puertas delanteras que se abren al subir y bajar del coche. Los modelos traen la puerta
## dentro de la carrocería, así que la primera vez que se abre una puerta se recorta de la
## malla: los triángulos del costado entre el paso de rueda delantero y el poste central, del
## estribo a la ventanilla, se pasan a una pieza aparte que gira sobre su bisagra. Los
## triángulos que cruzan el borde se cortan para que el hueco quede limpio. Detrás del hueco
## se ve el interior oscuro de la cabina.

const ATTRS := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]
const OPEN_ANGLE := 1.15
const SECONDS := 0.32

var car: Node3D
var visual: Node3D
var _hinges := {}  # lado -> Node3D
var _cabins := {}  # lado -> MeshInstance3D
var _target := {}  # lado -> 0..1
var _amount := {}  # lado -> 0..1
var _split_failed := {}
var _turn := {}  # lado -> signo del giro


func _init(owner: Node3D, model_visual: Node3D) -> void:
	car = owner
	visual = model_visual


## Abre (true) o cierra la puerta de un lado: -1 conductor, 1 copiloto
func set_open(side: float, open: bool) -> void:
	var key := int(signf(side))
	if open and not _hinges.has(key) and not _split_failed.has(key):
		if not _split(key):
			_split_failed[key] = true
	_target[key] = 1.0 if open else 0.0
	if not _amount.has(key):
		_amount[key] = 0.0


func is_moving() -> bool:
	for key in _target:
		if absf(float(_target[key]) - float(_amount.get(key, 0.0))) > 0.001:
			return true
	return false


func update(delta: float) -> void:
	for key: int in _target:
		if not _hinges.has(key):
			continue
		var target: float = _target[key]
		var amount: float = _amount.get(key, 0.0)
		amount = move_toward(amount, target, delta / SECONDS)
		_amount[key] = amount
		# Abre con un tirón y cierra con un golpe al final
		var eased := sin(amount * PI * 0.5) if target > 0.5 else amount * amount
		(_hinges[key] as Node3D).rotation.y = float(_turn[key]) * OPEN_ANGLE * eased
		(_cabins[key] as MeshInstance3D).visible = amount > 0.001


func _parts() -> Array[MeshInstance3D]:
	var parts: Array[MeshInstance3D] = []
	for part: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		if part.mesh == null or not part.visible or part.visibility_range_begin > 0.0:
			continue
		if part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var name := String(part.name)
		if name.begins_with("Wheel") or name == "DistantCar" or name.begins_with("Puerta") or name.begins_with("Cabina"):
			continue
		if part.get_parent() != null and String(part.get_parent().name).begins_with("Bisagra"):
			continue
		parts.append(part)
	return parts


## Los modelos de tools/arma_coches.py ya traen la puerta aparte, con su origen en la bisagra
func _precortada(side: int) -> bool:
	var puerta := visual.find_child("Puerta_L" if side < 0 else "Puerta_R", true, false) as Node3D
	if puerta == null:
		return false
	_hinges[side] = puerta
	_turn[side] = float(side)
	var hueco := MeshInstance3D.new()
	visual.add_child(hueco)
	_cabins[side] = hueco
	return true


func _split(side: int) -> bool:
	if _precortada(side):
		return true
	var parts := _parts()
	if parts.is_empty():
		return false
	var to_visual := visual.global_transform.affine_inverse()
	# Caja de la carrocería en el espacio del coche
	var box := AABB()
	var first := true
	for part in parts:
		var xform := to_visual * part.global_transform
		var b := xform * part.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var hubs: Array = car.get("_rest_centers")
	var radius: float = car.get("definition").wheel_radius
	var wheelbase: float = car.get("_wheelbase")
	var front_z: float = (hubs[0].z + hubs[1].z) * 0.5 if hubs.size() >= 2 else box.position.z + box.size.z * 0.2
	var rear_z: float = (hubs[2].z + hubs[3].z) * 0.5 if hubs.size() >= 4 else box.end.z - box.size.z * 0.2
	var back := signf(rear_z - front_z)
	if back == 0.0:
		back = 1.0
	var axle_y: float = hubs[0].y if hubs.size() > 0 else box.position.y + radius
	var z0 := front_z + back * (radius + 0.14)
	var length := clampf(wheelbase * 0.42, 0.9, 1.35)
	var z1 := z0 + back * length
	var lo_z := minf(z0, z1)
	var hi_z := maxf(z0, z1)
	var lo_y := axle_y - radius * 0.25
	var half_x := maxf(absf(box.position.x), absf(box.end.x))
	# El canto de arriba de la puerta es lo más alto del costado en ese tramo (el marco de la
	# ventanilla), no el techo ni un letrero de taxi
	var hi_y := lo_y + 0.5
	for part in parts:
		var xform := to_visual * part.global_transform
		for s in part.mesh.get_surface_count():
			for v: Vector3 in part.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var w := xform * v
				if w.x * side > half_x - 0.42 and w.z > minf(z0, z1) and w.z < maxf(z0, z1):
					hi_y = maxf(hi_y, w.y)
	hi_y -= 0.02
	var inner := half_x - 0.42
	var moved := 0
	var inner_panel: SurfaceTool = null
	var hinge := Node3D.new()
	hinge.name = "Bisagra%d" % side
	hinge.position = Vector3(side * (half_x - 0.05), 0.0, z0)
	visual.add_child(hinge)
	for part in parts:
		var xform := to_visual * part.global_transform
		var inverse := xform.affine_inverse()
		var stay := ArrayMesh.new()
		var door := ArrayMesh.new()
		var stay_overrides := []
		var door_overrides := []
		var normal_basis := xform.basis.inverse().transposed()
		for s in part.mesh.get_surface_count():
			var arrays := part.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if index.is_empty():
				index.resize(verts.size())
				for i in verts.size():
					index[i] = i
			var keep := SurfaceTool.new()
			var take := SurfaceTool.new()
			if inner_panel == null:
				inner_panel = SurfaceTool.new()
				inner_panel.begin(Mesh.PRIMITIVE_TRIANGLES)
			keep.begin(Mesh.PRIMITIVE_TRIANGLES)
			take.begin(Mesh.PRIMITIVE_TRIANGLES)
			var kept := 0
			var taken := 0
			for t in range(0, index.size(), 3):
				var poly: Array = []
				var center := Vector3.ZERO
				for k in 3:
					var v := _vertex(arrays, index[t + k])
					v["p"] = xform * (v[Mesh.ARRAY_VERTEX] as Vector3)
					center += v["p"]
					poly.append(v)
				center /= 3.0
				# Solo el costado exterior de este lado puede ser puerta
				if center.x * side < inner:
					_emit(keep, poly, inverse)
					kept += 1
					continue
				var pieces := [poly]
				var inside: Array = []
				var outside: Array = []
				for plane: Array in [[2, lo_z, true], [2, hi_z, false], [1, lo_y, true], [1, hi_y, false]]:
					var next := []
					for piece: Array in pieces:
						var cut := _clip(piece, plane[0], plane[1])
						# cut[0]: debajo del plano, cut[1]: arriba
						var good: Array = cut[1] if plane[2] else cut[0]
						var bad: Array = cut[0] if plane[2] else cut[1]
						if bad.size() >= 3:
							outside.append(bad)
						if good.size() >= 3:
							next.append(good)
					pieces = next
				inside = pieces
				for piece: Array in outside:
					_emit(keep, piece, inverse)
					kept += 1
				for piece: Array in inside:
					_emit(take, piece, inverse, hinge.position)
					_emit_back(inner_panel, piece, hinge.position)
					taken += 1
			moved += taken
			var material := part.mesh.surface_get_material(s)
			var override := part.get_surface_override_material(s)
			if kept > 0:
				keep.index()
				keep.commit(stay)
				stay.surface_set_material(stay.get_surface_count() - 1, material)
				stay_overrides.append(override)
			if taken > 0:
				take.index()
				take.commit(door)
				door.surface_set_material(door.get_surface_count() - 1, material)
				door_overrides.append(override)
		if door.get_surface_count() == 0:
			continue
		part.mesh = stay
		for i in stay_overrides.size():
			part.set_surface_override_material(i, stay_overrides[i])
		var piece := MeshInstance3D.new()
		piece.name = "Puerta%d" % side
		piece.mesh = door
		for i in door_overrides.size():
			piece.set_surface_override_material(i, door_overrides[i])
		piece.material_overlay = part.material_overlay
		hinge.add_child(piece)
	if moved == 0:
		hinge.queue_free()
		return false
	# Tapiz de la puerta: las mismas caras vistas por dentro, en gris oscuro
	if inner_panel != null:
		inner_panel.generate_normals()
		var lining := MeshInstance3D.new()
		lining.name = "PuertaTapiz%d" % side
		lining.mesh = inner_panel.commit()
		var cloth := StandardMaterial3D.new()
		cloth.albedo_color = Color(0.16, 0.16, 0.17)
		cloth.roughness = 0.85
		lining.material_override = cloth
		hinge.add_child(lining)
	_hinges[side] = hinge
	_turn[side] = float(side) * back
	# Interior oscuro de la cabina detrás del hueco: piso, techo, pared del otro lado y
	# mamparas, vistos desde adentro
	var cabin := _cabin(side, half_x, lo_z, hi_z, lo_y, hi_y)
	visual.add_child(cabin)
	cabin.visible = false
	_cabins[side] = cabin
	return true


func _cabin(side: int, half_x: float, lo_z: float, hi_z: float, lo_y: float, hi_y: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x_out := side * (half_x - 0.4)
	var x_far := -side * (half_x - 0.4)
	var z0 := lo_z - 0.2
	var z1 := hi_z + 0.6
	var y0 := lo_y + 0.05
	var y1 := hi_y - 0.12
	var quads := [
		[Vector3(x_far, y0, z0), Vector3(x_far, y0, z1), Vector3(x_far, y1, z1), Vector3(x_far, y1, z0)],
		[Vector3(x_out, y0, z0), Vector3(x_far, y0, z0), Vector3(x_far, y0, z1), Vector3(x_out, y0, z1)],
		[Vector3(x_out, y1, z0), Vector3(x_far, y1, z0), Vector3(x_far, y1, z1), Vector3(x_out, y1, z1)],
		[Vector3(x_out, y0, z0), Vector3(x_far, y0, z0), Vector3(x_far, y1, z0), Vector3(x_out, y1, z0)],
		[Vector3(x_out, y0, z1), Vector3(x_far, y0, z1), Vector3(x_far, y1, z1), Vector3(x_out, y1, z1)],
	]
	for q: Array in quads:
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(q[i])
	st.generate_normals()
	var mesh := st.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.07, 0.07, 0.075)
	material.roughness = 0.9
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cabin := MeshInstance3D.new()
	cabin.name = "Cabina%d" % side
	cabin.mesh = mesh
	cabin.material_override = material
	cabin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cabin


static func _vertex(arrays: Array, i: int) -> Dictionary:
	var v := {}
	for a: int in ATTRS:
		var data: Variant = arrays[a]
		if data == null:
			continue
		if a == Mesh.ARRAY_TANGENT:
			var tangents: PackedFloat32Array = data
			if tangents.size() >= (i + 1) * 4:
				v[a] = Quaternion(tangents[i * 4], tangents[i * 4 + 1], tangents[i * 4 + 2], tangents[i * 4 + 3])
			continue
		if (data as Variant).size() > i:
			v[a] = data[i]
	return v


static func _lerp(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var v := {}
	for key: Variant in a:
		if not b.has(key):
			continue
		var x: Variant = a[key]
		var y: Variant = b[key]
		if x is Quaternion:
			var q := (x as Quaternion)
			var r := (y as Quaternion)
			v[key] = Quaternion(lerpf(q.x, r.x, t), lerpf(q.y, r.y, t), lerpf(q.z, r.z, t), q.w)
		else:
			v[key] = lerp(x, y, t)
	return v


## Corta un polígono con el plano eje = valor (eje 1 = y, 2 = z, en el espacio del coche).
## Devuelve [parte de abajo, parte de arriba]
static func _clip(poly: Array, axis: int, value: float) -> Array:
	var below := []
	var above := []
	for i in poly.size():
		var a: Dictionary = poly[i]
		var b: Dictionary = poly[(i + 1) % poly.size()]
		var da: float = (a["p"] as Vector3)[axis] - value
		var db: float = (b["p"] as Vector3)[axis] - value
		if da <= 0.0:
			below.append(a)
		if da >= 0.0:
			above.append(a)
		if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
			var cut := _lerp(a, b, da / (da - db))
			below.append(cut)
			above.append(cut)
	return [below, above]


## Las mismas caras con el orden invertido, para ver la puerta por dentro
static func _emit_back(st: SurfaceTool, poly: Array, hinge: Vector3) -> void:
	if poly.size() < 3:
		return
	for i in range(1, poly.size() - 1):
		for v: Dictionary in [poly[0], poly[i + 1], poly[i]]:
			st.add_vertex((v["p"] as Vector3) - hinge)


## Agrega el polígono en abanico, de vuelta en el espacio de la pieza (o de la bisagra)
static func _emit(st: SurfaceTool, poly: Array, inverse: Transform3D, hinge := Vector3.INF) -> void:
	if poly.size() < 3:
		return
	for i in range(1, poly.size() - 1):
		for v: Dictionary in [poly[0], poly[i], poly[i + 1]]:
			if v.has(Mesh.ARRAY_NORMAL):
				var n: Vector3 = v[Mesh.ARRAY_NORMAL]
				if hinge != Vector3.INF:
					n = (inverse.affine_inverse().basis * n).normalized()
				st.set_normal(n.normalized())
			if v.has(Mesh.ARRAY_TANGENT):
				var q: Quaternion = v[Mesh.ARRAY_TANGENT]
				var tv := Vector3(q.x, q.y, q.z)
				if hinge != Vector3.INF:
					tv = (inverse.affine_inverse().basis * tv).normalized()
				st.set_tangent(Plane(tv.normalized(), q.w))
			if v.has(Mesh.ARRAY_TEX_UV):
				st.set_uv(v[Mesh.ARRAY_TEX_UV])
			if v.has(Mesh.ARRAY_TEX_UV2):
				st.set_uv2(v[Mesh.ARRAY_TEX_UV2])
			if v.has(Mesh.ARRAY_COLOR):
				st.set_color(v[Mesh.ARRAY_COLOR])
			var p: Vector3 = v["p"]
			# La puerta queda en el espacio del coche, con la bisagra como origen
			st.add_vertex(p - hinge if hinge != Vector3.INF else inverse * p)
