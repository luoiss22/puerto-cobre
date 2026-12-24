class_name Maqueta
extends Node3D

## Lo que se ve de lejos. Los edificios se apagan entre 150 y 900 m para no pesar; aquí se arma
## una versión de pocas caras de cada uno, con su color, que aparece justo a la distancia en que
## el de verdad se apaga (shaders/maqueta.gdshader). Toda una zona cabe en unas cuantas mallas.
##
## Nada se modela a mano: se leen las mallas ya colocadas, sus vértices se juntan en celdas de
## 2 a 3.5 m y quedan los triángulos que sobreviven. El resultado se guarda en user://horneado/ con
## una firma de lo que hay en la escena. Si la ciudad cambia, se vuelve a hornear en segundo plano
## mientras se juega y entretanto se ve la maqueta anterior.

const Horneado := preload("res://scripts/horneado.gd")
const SHADER: Shader = preload("res://shaders/maqueta.gdshader")
## Lo que no pasa de este alto no se distingue desde donde se apaga
const ALTO_MINIMO := 3.5
const ALCANCE := Vector2(140.0, 1500.0)
const TROZO := 380.0
const PRESUPUESTO := 2000
## Lo que antes cortaba la cámara a 500 m: coches, gente y objetos sueltos sin límite propio
const CORTE_CHICOS := 480.0
## Materiales de muro donde vive o trabaja gente: de noche se les prenden ventanas
const HABITADOS := ["isla_tablas", "isla_aplanado", "isla_ladrillo", "isla_sillar", "isla_pintura", "isla_concreto", "brasa_hormigon"]
const ZONAS := ["ciudad", "plata", "brasa"]

var _material := ShaderMaterial.new()
var _mallas := {}  # zona -> Array[MeshInstance3D]
var _firmas := {}  # zona -> firma de lo que se está viendo
var _espera := 12
var _nodos: Array[Node] = []
var _cursor := 0
## Zonas por revisar en esta pasada
var _revisar: Array = []
var _brasa_revisada := false
var _piezas := {}  # zona -> Array de piezas encontradas
var _hilo: Thread
var _cancelado := false
var _candado := Mutex.new()
var _listas: Array = []  # [zona, firma, trozos]
var _colores := {}  # Texture2D -> Color promedio


func _ready() -> void:
	_material.shader = SHADER
	for zona: String in ZONAS:
		var saved := Horneado.leer_libre("maqueta_" + zona)
		if saved.size() == 2 and saved[1] is Array:
			_firmas[zona] = saved[0]
			_mostrar(zona, saved[1])


## La misma prueba sirve para las capturas de _perf: nada pendiente por hornear
func lista() -> bool:
	return _brasa_revisada and _revisar.is_empty() and _hilo == null and _listas.is_empty()


func _process(_delta: float) -> void:
	if _hilo != null:
		_recoger()
		return
	if _espera > 0:
		_espera -= 1
		if _espera == 0:
			_empezar(["ciudad", "plata"])
		return
	if not _revisar.is_empty():
		_recorrer()
		return
	if not _brasa_revisada:
		var brasa := get_node_or_null("../Volcan/Brasa")
		if brasa == null or brasa.lista:
			_brasa_revisada = true
			if brasa != null:
				_empezar(["brasa"])


func _empezar(zonas: Array) -> void:
	_revisar = zonas
	_piezas.clear()
	for zona: String in zonas:
		_piezas[zona] = []
	var root := get_parent() if zonas[0] != "brasa" else get_node("../Volcan")
	_nodos = root.find_children("*", "GeometryInstance3D", true, false)
	_cursor = 0


## Unas cuantas decenas de nodos por cuadro, para que revisar la escena no se sienta
func _recorrer() -> void:
	var limit := Time.get_ticks_usec() + PRESUPUESTO
	while _cursor < _nodos.size():
		if Time.get_ticks_usec() > limit:
			return
		var node: Node = _nodos[_cursor]
		_cursor += 1
		if is_instance_valid(node):
			_considerar(node as GeometryInstance3D)
	_nodos.clear()
	var pending := []
	for zona: String in _revisar:
		var signature := _firma(_piezas[zona])
		if signature != _firmas.get(zona, ""):
			pending.append([zona, signature, _piezas[zona]])
	_revisar = []
	_piezas = {}
	if pending.is_empty():
		return
	# Las posiciones de cada copia se leen aquí, donde está la escena; el hilo solo hace cuentas
	for job: Array in pending:
		for piece: Dictionary in job[2]:
			_copias(piece)
	_hilo = Thread.new()
	_hilo.start(_hornear.bind(pending), Thread.PRIORITY_LOW)


func _considerar(node: GeometryInstance3D) -> void:
	if node == null or not node.is_inside_tree() or is_ancestor_of(node):
		return
	var mesh: Mesh = null
	if node is MeshInstance3D:
		mesh = (node as MeshInstance3D).mesh
	elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
		mesh = (node as MultiMeshInstance3D).multimesh.mesh
	if mesh == null or mesh.get_surface_count() == 0:
		return
	var reach := node.visibility_range_end
	var scale := node.global_transform.basis.get_scale()
	var box := mesh.get_aabb()
	if reach <= 0.0:
		if (box.size * scale).length() < 14.0:
			node.visibility_range_end = CORTE_CHICOS
		return
	if reach < ALCANCE.x or reach > ALCANCE.y or (node.visibility_range_begin > 0.0 and not node.has_meta("lejano")) or not mesh is ArrayMesh or not node.visible:
		return
	if node.has_meta("movil"):
		return
	var tall := box.size.y * scale.y
	if node is MultiMeshInstance3D:
		var multi := (node as MultiMeshInstance3D).multimesh
		if multi.instance_count == 0:
			return
		tall = box.size.y * multi.get_instance_transform(0).basis.get_scale().y * scale.y
	if tall < ALTO_MINIMO:
		return
	var bounds := node.global_transform * node.get_aabb()
	var center := bounds.get_center()
	var zona := "ciudad"
	if get_node_or_null("../Volcan") != null and get_node("../Volcan").is_ancestor_of(node):
		zona = "brasa"
	elif center.x > 620.0:
		zona = "plata"
	if not _piezas.has(zona):
		return
	_piezas[zona].append({"node": node, "mesh": mesh, "center": center, "reach": reach - node.visibility_range_end_margin, "tall": tall, "burdo": node.has_meta("lejano"), "cubierta": node.has_meta("solar") and center.z < -455.0})


## Cambia si un edificio aparece, se mueve, cambia de forma o se apaga a otra distancia
func _firma(pieces: Array) -> String:
	var facts := []
	for piece: Dictionary in pieces:
		var mesh: ArrayMesh = piece.mesh
		var node: GeometryInstance3D = piece.node
		var points := 0
		for i in mesh.get_surface_count():
			points += mesh.surface_get_array_len(i)
		var copies := (node as MultiMeshInstance3D).multimesh.instance_count if node is MultiMeshInstance3D else 1
		var at := Vector3i.ZERO if node.has_meta("mece") else Vector3i((node.global_position * 2.0).round())
		facts.append([points, copies, at, Vector3i((mesh.get_aabb().size * 4.0).round()), int(piece.reach)])
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(FileAccess.get_file_as_bytes("res://scripts/maqueta.gd"))
	digest.update(var_to_bytes(facts))
	return digest.finish().hex_encode()


func _copias(piece: Dictionary) -> void:
	var node: GeometryInstance3D = piece.node
	var places := []
	if node is MultiMeshInstance3D:
		var multi := (node as MultiMeshInstance3D).multimesh
		for i in multi.instance_count:
			places.append([node.global_transform * multi.get_instance_transform(i), multi.get_instance_custom_data(i) if multi.use_custom_data else Color.BLACK])
	else:
		places.append([node.global_transform, Color.BLACK])
	piece.places = places
	var materials := []
	for i in (piece.mesh as Mesh).get_surface_count():
		var own: Material = node.material_override
		if own == null and node is MeshInstance3D:
			own = (node as MeshInstance3D).get_active_material(i)
		if own == null:
			own = (piece.mesh as Mesh).surface_get_material(i)
		materials.append(own)
	piece.materials = materials
	piece.erase("node")


# --- En el otro hilo -----------------------------------------------------------------------

func _hornear(jobs: Array) -> void:
	for job: Array in jobs:
		var chunks := {}
		var known := {}
		for piece: Dictionary in job[2]:
			if _cancelado:
				return
			_reducir(piece, chunks, known)
		var packed := []
		for key: Vector2i in chunks:
			packed.append(_juntar(chunks[key]))
		Horneado.guardar_libre("maqueta_" + String(job[0]), [job[1], packed])
		_candado.lock()
		_listas.append([job[0], job[1], packed])
		_candado.unlock()


func _juntar(parts: Array) -> Array:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var marks := PackedFloat32Array()
	for part: Array in parts:
		points.append_array(part[0])
		normals.append_array(part[1])
		colors.append_array(part[2])
		marks.append_array(part[3])
	return [points, normals, colors, marks]


## Reduce una malla y la copia en cada lugar donde aparece
func _reducir(piece: Dictionary, chunks: Dictionary, known: Dictionary) -> void:
	var places: Array = piece.places
	var scale := (places[0][0] as Transform3D).basis.get_scale().y
	var cell := clampf(float(piece.reach) * 0.0095, 1.7, 3.5) if not piece.burdo else 3.9
	# Un objeto angosto o un árbol no puede quedar en una sola celda
	cell = minf(cell, float(piece.tall) * 0.3) / maxf(scale, 0.0001)
	if piece.cubierta:
		cell = minf(cell, 1.68)
	var id := [piece.mesh, piece.materials, snappedf(cell, 0.0001)]
	if not known.has(id):
		known[id] = _simplificar(piece.mesh, piece.materials, cell)
	var small: Dictionary = known[id]
	var points: PackedVector3Array = small.points
	if points.is_empty():
		return
	var normals: PackedVector3Array = small.normals
	var colors: PackedColorArray = small.colors
	var paints: PackedFloat32Array = small.paints
	var center: Vector3 = piece.center
	var spot := Vector2i((Vector2(center.x, center.z) / TROZO).floor())
	if not chunks.has(spot):
		chunks[spot] = []
	var out_points := PackedVector3Array()
	var out_normals := PackedVector3Array()
	var out_colors := PackedColorArray()
	var out_marks := PackedFloat32Array()
	var barrio: ShaderMaterial = small.barrio
	for place: Array in places:
		var at: Transform3D = place[0]
		var paint: Color = place[1]
		if barrio != null:
			var tint := fposmod(at.origin.x * 0.127 + at.origin.z * 0.351, 1.0)
			paint = (barrio.get_shader_parameter("paint_a") as Color).lerp(barrio.get_shader_parameter("paint_b"), tint)
		var painted := barrio != null or paint.r + paint.g + paint.b > 0.01
		var turn := at.basis.orthonormalized()
		for i in points.size():
			var c := colors[i]
			if painted and paints[i] > 0.0:
				var kind := c.a
				if barrio != null:
					c = Color(c.r * lerpf(1.0, paint.r, paints[i]), c.g * lerpf(1.0, paint.g, paints[i]), c.b * lerpf(1.0, paint.b, paints[i]))
				else:
					c = c.lerp(paint * 0.95, paints[i])
				c.a = kind
			if barrio != null:
				# Este catálogo guarda el color lineal
				c = Color(sqrt(maxf(c.r, 0.0)), sqrt(maxf(c.g, 0.0)), sqrt(maxf(c.b, 0.0)), c.a)
			out_points.append(at * points[i])
			out_normals.append(turn * normals[i])
			if c.a > .09 and c.a < .11:
				c.r = paint.a
			out_colors.append(c)
			out_marks.append(center.x)
			out_marks.append(center.y)
			out_marks.append(center.z)
			out_marks.append(piece.reach)
	(chunks[spot] as Array).append([out_points, out_normals, out_colors, out_marks])


## Junta los vértices por celdas. Cada celda queda en el promedio de los suyos y cada triángulo
## que conserva tres celdas distintas se lleva el color de todo lo que cayó en él.
func _simplificar(mesh: ArrayMesh, materials: Array, cell: float) -> Dictionary:
	var cells := {}  # Vector3i -> índice
	var sums := PackedVector3Array()
	var weights := PackedFloat32Array()
	var tris := {}  # Vector3i ordenado -> [a, b, c, color por área, área, pintura, foliage]
	var barrio: ShaderMaterial = null
	for s in mesh.get_surface_count():
		if mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var look := _aspecto(materials[s])
		if look.skip:
			continue
		if look.barrio:
			barrio = materials[s]
		var arrays := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var acabados: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2] if look.get("urbana",false) and arrays[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
		var tints: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null and look.vertex else PackedColorArray()
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null and look.barrio else PackedVector2Array()
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var where := PackedInt32Array()
		where.resize(verts.size())
		for v in verts.size():
			var key := Vector3i((verts[v] / cell).round())
			var c: int = cells.get(key, -1)
			if c < 0:
				c = sums.size()
				cells[key] = c
				sums.append(Vector3.ZERO)
				weights.append(0.0)
			sums[c] += verts[v]
			weights[c] += 1.0
			where[v] = c
		var base: Color = look.color
		var total := index.size() if not index.is_empty() else verts.size()
		for t in range(0, total - 2, 3):
			var i := index[t] if not index.is_empty() else t
			var j := index[t + 1] if not index.is_empty() else t + 1
			var k := index[t + 2] if not index.is_empty() else t + 2
			var a := where[i]
			var b := where[j]
			var c := where[k]
			if a == b or b == c or a == c:
				continue
			var area := (verts[j] - verts[i]).cross(verts[k] - verts[i]).length()
			var color := base
			var paint := 0.0
			var kind: float = look.kind
			if not tints.is_empty():
				var tint := tints[i]
				color = Color(base.r * tint.r, base.g * tint.g, base.b * tint.b)
				if not acabados.is_empty() and floori(acabados[i].x)==22:
					kind = .10
				elif look.kit:
					paint = 1.0 if tint.a < 0.5 else 0.0
				elif look.barrio:
					if not uvs.is_empty() and uvs[i].x > 1.5:
						kind = 0.6
					elif not uvs.is_empty() and uvs[i].x < 0.1:
						paint = smoothstep(0.18, 0.56, minf(color.r, color.g)) * 0.8
			var lo := mini(a, mini(b, c))
			var hi := maxi(a, maxi(b, c))
			var key := Vector3i(lo, a + b + c - lo - hi, hi)
			var entry: Variant = tris.get(key)
			if entry == null:
				tris[key] = [a, b, c, Vector3(color.r, color.g, color.b) * area, area, paint * area, kind, look.leaf]
			else:
				entry[3] += Vector3(color.r, color.g, color.b) * area
				# El tipo lo decide la cara más grande de las que coincidieron
				if area > float(entry[4]) * 0.6:
					entry[6] = kind
				entry[4] += area
				entry[5] += paint * area
	for c in sums.size():
		sums[c] /= weights[c]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var paints := PackedFloat32Array()
	var middle := mesh.get_aabb().get_center()
	for key: Vector3i in tris:
		var tri: Array = tris[key]
		var a := sums[tri[0]]
		var b := sums[tri[1]]
		var c := sums[tri[2]]
		var n := (c - a).cross(b - a)
		if n.length_squared() < 0.0001 or tri[4] <= 0.0:
			continue
		n = n.normalized()
		if tri[7]:
			# Copas: luz de bulto redondo, sin importar hacia dónde mire cada hoja
			n = ((a + b + c) / 3.0 - middle + Vector3(0, mesh.get_aabb().size.y * 0.2, 0)).normalized()
		var mean: Vector3 = tri[3] / tri[4]
		var color := Color(mean.x, mean.y, mean.z, tri[6])
		for p: Vector3 in [a, b, c]:
			points.append(p)
			normals.append(n)
			colors.append(color)
			paints.append(tri[5] / tri[4])
	return {"points": points, "normals": normals, "colors": colors, "paints": paints, "barrio": barrio}


## Color y tipo de un material, sin sus texturas
func _aspecto(material: Material) -> Dictionary:
	var look := {"skip": false, "color": Color(0.6, 0.6, 0.6), "vertex": true, "kind": 0.0, "leaf": false, "kit": false, "barrio": false}
	if material is BaseMaterial3D:
		var m := material as BaseMaterial3D
		look.vertex = m.vertex_color_use_as_albedo
		look.color = m.albedo_color
		if m.albedo_texture != null:
			look.color = m.albedo_color * _promedio(m.albedo_texture)
		if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and m.albedo_color.a < 0.7:
			look.skip = true
		look.leaf = m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR or m.resource_name.contains("hoja")
		var title := m.resource_name
		if m.emission_enabled:
			look.kind = 1.0
			if m.emission_texture != null or m.albedo_texture != null:
				look.kind = 0.6
			elif m.emission.get_luminance() > look.color.get_luminance():
				look.color = m.emission
		elif title.begins_with("isla_fachada") or title.begins_with("isla_vidrio"):
			look.kind = 0.6
		elif title in HABITADOS:
			look.kind = 0.3
	elif material is ShaderMaterial:
		var path := (material as ShaderMaterial).shader.resource_path
		if path.ends_with("barrios.gdshader"):
			look.barrio = true
			look.color = Color.WHITE
			look.kind = 0.3
		elif path.ends_with("isla_triplanar.gdshader"):
			look.color = _promedio((material as ShaderMaterial).get_shader_parameter("surface_tex")) * 1.25
		elif path.ends_with("colonial.gdshader") or path.ends_with("moderna.gdshader"):
			look.kit = true
			look.urbana = path.ends_with("moderna.gdshader")
			look.color = Color(0.84, 0.84, 0.84)
			look.kind = 0.2
		elif path == "" or path.ends_with("kit.gdshader"):
			look.kit = true
			look.color = Color.WHITE
			look.kind = 0.0 if (material as ShaderMaterial).get_shader_parameter("masonry") else 0.2
		else:
			look.skip = true
	look.color.a = 1.0
	return look


func _promedio(texture: Texture2D) -> Color:
	if texture == null:
		return Color(0.6, 0.6, 0.6)
	if _colores.has(texture):
		return _colores[texture]
	var result := Color(0.6, 0.6, 0.6)
	var image := texture.get_image()
	if image != null and not image.is_empty():
		if image.is_compressed():
			image.decompress()
		image.clear_mipmaps()
		image.convert(Image.FORMAT_RGBA8)
		image.resize(24, 24, Image.INTERPOLATE_BILINEAR)
		var sum := Vector3.ZERO
		var weight := 0.0
		for y in 24:
			for x in 24:
				var c := image.get_pixel(x, y)
				if c.a > 0.4:
					sum += Vector3(c.r, c.g, c.b)
					weight += 1.0
		if weight > 0.0:
			result = Color(sum.x / weight, sum.y / weight, sum.z / weight)
	_colores[texture] = result
	return result


# --- De regreso ----------------------------------------------------------------------------

func _recoger() -> void:
	_candado.lock()
	var ready: Array = _listas.pop_front() if not _listas.is_empty() else []
	_candado.unlock()
	if not ready.is_empty():
		_firmas[ready[0]] = ready[1]
		_mostrar(ready[0], ready[2])
		return
	if _hilo.is_alive():
		# El hilo lee mallas y texturas a través del servidor de dibujo y a veces se quedaba esperándolo
		RenderingServer.force_sync()
	else:
		_hilo.wait_to_finish()
		_hilo = null


func _mostrar(zona: String, chunks: Array) -> void:
	for old: Node in _mallas.get(zona, []):
		old.queue_free()
	var made := []
	for chunk: Array in chunks:
		if (chunk[0] as PackedVector3Array).is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = chunk[0]
		arrays[Mesh.ARRAY_NORMAL] = chunk[1]
		arrays[Mesh.ARRAY_COLOR] = chunk[2]
		arrays[Mesh.ARRAY_CUSTOM0] = chunk[3]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = _material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		made.append(node)
	_mallas[zona] = made


## Igual que en brasa.gd: el hilo puede estar esperando al servidor de dibujo
func _exit_tree() -> void:
	_cancelado = true
	if _hilo != null:
		while _hilo.is_alive():
			RenderingServer.force_sync()
			OS.delay_msec(1)
		_hilo.wait_to_finish()
		_hilo = null
