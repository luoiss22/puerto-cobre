extends Node
## Cuánto pesa cada parte de la ciudad en una vista: apaga una categoría a la vez y resta.
##   godot --path . --rendering-driver opengl3 res://_perf/colonial_cuenta.tscn -- --vistas=<archivo> --solo=h1_calle_real,h5_noreste

var main: Node
var cam: Camera3D
var views := []
var only := PackedStringArray()
var groups := {}
var names := []
var frames := 0
var base := []
var step := -1
var wait := 0
var _nula := false


func _ready() -> void:
	var file := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vistas="):
			file = a.substr(9)
		if a.begins_with("--solo="):
			only = a.substr(7).split(",")
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for line: String in FileAccess.get_file_as_string(file).split("\n", false):
		var n := line.strip_edges().split(" ", false)
		if n.size() >= 7 and not n[0].begins_with("#") and (only.is_empty() or n[0] in only):
			views.append([n[0], Vector3(float(n[1]), float(n[2]), float(n[3])), Vector3(float(n[4]), float(n[5]), float(n[6]))])


func _put(key: String, node: Node3D) -> void:
	if not groups.has(key):
		groups[key] = []
	groups[key].append(node)


func _classify() -> void:
	var world := main.find_child("World", true, false)
	if world == null:
		world = (main.find_child("Maqueta", true, false) as Node).get_parent()
	for child in world.get_children():
		if not child is Node3D:
			continue
		if child is ColonialMundo:
			for g in child.get_children():
				if not g is GeometryInstance3D:
					continue
				if g.has_meta("intermedio"):
					_put("edificios_medio", g)
				elif g.has_meta("lejano"):
					_put("edificios_lejos", g)
				elif g.has_meta("sombra"):
					_put("edificios_sombra", g)
				elif g.has_meta("movil"):
					_put("banquetas" if g is MeshInstance3D else "bardas_y_utileria", g)
				else:
					_put("edificios_cerca", g)
		elif child is CharacterBody3D or child is RigidBody3D or child is VehicleBody3D:
			_put("coches_y_gente", child)
		elif child is MeshInstance3D or child is MultiMeshInstance3D:
			_put("suelo_y_varios", child)
		else:
			var script: Script = child.get_script()
			_put(script.resource_path.get_file() if script != null else String(child.name), child)
	names = groups.keys()


func _process(_d: float) -> void:
	var brasa := main.find_child("Brasa", true, false)
	var maqueta := main.find_child("Maqueta", true, false)
	if frames < 30 and ((brasa != null and not brasa.lista) or (maqueta != null and not maqueta.lista())):
		return
	frames += 1
	if frames < 32:
		return
	if frames == 32:
		main.get_node("HUD").visible = false
		get_tree().paused = true
		process_mode = Node.PROCESS_MODE_ALWAYS
		_classify()
		cam = Camera3D.new()
		cam.fov = 68.0
		add_child(cam)
		cam.make_current()
	wait += 1
	if wait < 10:
		return
	wait = 0
	var vp := get_viewport()
	var now := [vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)]
	if step == 0:
		if not _nula:
			_nula = true
			return
		_nula = false
		base = now
		print("VISTA ", views[0][0], " total ", now)
	elif step > 0:
		var key: String = names[step - 1]
		if base[0] - now[0] > 2 or base[1] - now[1] > 3000:
			print("   ", key, " llamadas ", base[0] - now[0], " triangulos ", base[1] - now[1])
		for node: Node3D in groups[key]:
			if is_instance_valid(node) and node.has_meta("_vis"):
				node.visible = node.get_meta("_vis")
		if step == names.size():
			views.pop_front()
			step = -1
	if views.is_empty():
		get_tree().quit()
		return
	if step == -1:
		var from: Vector3 = views[0][1]
		var to: Vector3 = views[0][2]
		cam.far = 900.0 + from.distance_to(to)
		cam.global_position = from + Vector3.UP * CityGrid.ground_y(from.x, from.z)
		cam.look_at(to + Vector3.UP * CityGrid.ground_y(to.x, to.z))
		step = 0
		return
	step += 1
	for node: Node3D in groups[names[step - 1]]:
		if is_instance_valid(node):
			node.set_meta("_vis", node.visible)
			node.visible = false
