extends Node
# Cuenta triángulos que la GPU dibuja de verdad (LOD x instancias) desde la cámara activa
var frames := 0
var main: Node
var variant := ""
var lod_cache := {}

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--variant="): variant = a.substr(10)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)

func _bucket(n: Node) -> String:
	var p := n
	while p and p != main:
		if p.get_script() and p.get_script().resource_path != "":
			return p.get_script().resource_path.get_file()
		p = p.get_parent()
	return "otro:" + n.get_class()

func _surf_lods(mesh: Mesh, s: int) -> Array:
	var key := "%d:%d" % [mesh.get_instance_id(), s]
	if not lod_cache.has(key):
		var d: Dictionary = RenderingServer.mesh_get_surface(mesh.get_rid(), s)
		var full: int = d.get("index_count", 0)
		if full == 0: full = d.get("vertex_count", 0)
		var lods := []
		for l in d.get("lods", []):
			lods.append([l["edge_length"], (l["index_data"] as PackedByteArray).size() / (2 if full < 65536 and d.get("vertex_count",0) < 65536 else 4)])
		lod_cache[key] = [full, lods]
	return lod_cache[key]

func _lod_count(mesh: Mesh, s: int, dist: float, mult: float, thr: float, scale: float) -> int:
	var info := _surf_lods(mesh, s)
	var count: int = info[0]
	for l in info[1]:
		var screen_size: float = l[0] * scale / maxf(dist * mult, 0.0001)
		if screen_size > thr: break
		count = l[1]
	return count / 3

func _walk(n: Node, cam: Camera3D, planes: Array, acc: Dictionary, mult: float, thr: float) -> void:
	if n is Node3D and not (n as Node3D).visible: return
	if n is GeometryInstance3D:
		var gi := n as GeometryInstance3D
		var mesh: Mesh = null
		var inst := 1
		if n is MeshInstance3D: mesh = n.mesh
		elif n is MultiMeshInstance3D and n.multimesh:
			mesh = n.multimesh.mesh
			inst = n.multimesh.visible_instance_count if n.multimesh.visible_instance_count >= 0 else n.multimesh.instance_count
		if mesh and inst > 0:
			var aabb: AABB = gi.global_transform * gi.get_aabb()
			var cpos := cam.global_position
			var center_d := cpos.distance_to(aabb.get_center())
			var in_range := gi.visibility_range_end <= 0.0 or center_d < gi.visibility_range_end + gi.visibility_range_end_margin
			var in_frustum := true
			for p: Plane in planes:
				var v := aabb.position
				# vértice positivo
				var pv := Vector3(aabb.end.x if p.normal.x > 0 else aabb.position.x, aabb.end.y if p.normal.y > 0 else aabb.position.y, aabb.end.z if p.normal.z > 0 else aabb.position.z)
				if p.distance_to(pv) > 0.0:
					in_frustum = false; break
			var dvec := Vector3.ZERO.max(aabb.position - cpos).max(cpos - aabb.end)
			var lod_d := dvec.length()
			var scale := gi.global_transform.basis.get_scale().abs()
			var ms := maxf(scale.x, maxf(scale.y, scale.z)) * gi.lod_bias
			var b := _bucket(n)
			if b == "city_buildings.gd": b += ":" + (mesh.resource_name if mesh.resource_name != "" else mesh.get_class())
			if b == "car.gd" and variant.contains("cars"):
				var p := n
				while p and not ("definition" in p): p = p.get_parent()
				if p: b += ":" + str(p.definition.title) + (" (%s)" % p.get_parent().name)
			if in_range and in_frustum:
				var t := 0
				for s in mesh.get_surface_count():
					t += _lod_count(mesh, s, lod_d, mult, thr, ms)
				acc[b] = acc.get(b, [0, 0, 0])
				acc[b][0] += t * inst
				acc[b][1] += mesh.get_surface_count()
			if in_range and gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and lod_d < 70.0:
				var t2 := 0
				for s in mesh.get_surface_count():
					t2 += _lod_count(mesh, s, lod_d, mult, thr, ms)
				acc[b] = acc.get(b, [0, 0, 0])
				acc[b][2] += t2 * inst
	for c in n.get_children(): _walk(c, cam, planes, acc, mult, thr)

func _process(_d: float) -> void:
	frames += 1
	if frames == 3 and (variant.contains("perf") or variant.contains("balanced")):
		Ajustes.profile = Ajustes.Profile.PERFORMANCE if variant.contains("perf") else Ajustes.Profile.BALANCED
		main._apply_profile()
		get_tree().call_group("city_buildings", "refresh_draw_distance")
	if frames == 15:
		var cam := get_viewport().get_camera_3d()
		var vp_size := get_viewport().get_visible_rect().size
		var mult := 2.0 / cam.get_camera_projection().x.x
		var thr := get_viewport().mesh_lod_threshold / vp_size.x
		var acc := {}
		_walk(main, cam, cam.get_frustum(), acc, mult, thr)
		var tot := [0, 0, 0]
		var keys := acc.keys(); keys.sort()
		for k in keys:
			print("VIS %-24s pantalla=%9d  superficies=%5d  sombra(<70m)=%9d" % [k, acc[k][0], acc[k][1], acc[k][2]])
			for i in 3: tot[i] += acc[k][i]
		print("VIS TOTAL pantalla=%d superficies=%d sombra=%d cam=%s fov=%.0f lodthr=%.2f" % [tot[0], tot[1], tot[2], cam.global_position, cam.fov, get_viewport().mesh_lod_threshold])
		get_tree().quit()
