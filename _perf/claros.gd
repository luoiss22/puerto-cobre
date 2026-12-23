extends Node
## Busca claros planos y despejados para posar helicópteros, cerca de cada punto pedido.
## Los choques de los edificios cargan solo cerca: confirma cada claro parado en el, con --fotos=CARPETA
## Uso: godot --headless --path . res://_perf/claros.tscn -- "--puntos=nombre,x,z,radio[,lado libre];..."

var _main: Node
var _fotos := ""


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_ir()


func _ir() -> void:
	for k in 60:
		await get_tree().physics_frame
	print("DATO sitios de Brasa ", Volcan.sites.keys(), " lugares ", Volcan.places())
	print("DATO H de Cardenillo ", Cardenillo.lugar("helipuerto"), " torre ", MegaTower.block())
	var puntos := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			_fotos = a.trim_prefix("--fotos=")
		if a.begins_with("--puntos="):
			puntos = a.trim_prefix("--puntos=")
	var jugador: Node3D = _main.get_node("Player")
	for item in puntos.split(";", false):
		var d := item.split(",")
		var centro := Vector2(float(d[1]), float(d[2]))
		jugador.call("stand_at", CityGrid.lift(Vector3(centro.x, 1.0, centro.y)))
		for k in 90:
			await get_tree().physics_frame
		_busca(d[0], centro, float(d[3]), float(d[4]) if d.size() > 4 else 19.0)
		if not _fotos.is_empty():
			var cam := Camera3D.new()
			add_child(cam)
			var piso := CityGrid.lift(Vector3(centro.x, 0.0, centro.y))
			cam.look_at_from_position(piso + Vector3(-22, 34, 30), piso)
			cam.make_current()
			for k in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(_fotos + "/claro_" + d[0] + ".jpg", 0.85)
			cam.queue_free()
		var q := PhysicsRayQueryParameters3D.create(Vector3(centro.x, 400, centro.y), Vector3(centro.x, -20, centro.y), 1)
		var toque := get_viewport().find_world_3d().direct_space_state.intersect_ray(q)
		print("DATO rayo ", d[0], " ", toque.get("position"), " suelo ", CityGrid.ground_y(centro.x, centro.y))
	get_tree().quit()


func _busca(nombre: String, centro: Vector2, radio: float, claro: float) -> void:
	var space := (_main as Node3D).get_world_3d().direct_space_state if _main is Node3D else get_viewport().find_world_3d().direct_space_state
	var buenos := []
	var caja := BoxShape3D.new()
	caja.size = Vector3(claro, 7, claro)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = caja
	q.collision_mask = 1
	var x := -radio
	while x <= radio:
		var z := -radio
		while z <= radio:
			var p := centro + Vector2(x, z)
			z += 4.0
			var bajo := INF
			var alto := -INF
			for i in 5:
				for j in 5:
					var y := CityGrid.ground_y(p.x + (i - 2) * 4.0, p.y + (j - 2) * 4.0)
					bajo = minf(bajo, y)
					alto = maxf(alto, y)
			if alto - bajo > 1.1 or bajo < -0.6:
				continue
			var calle: Array = StreetPlan.nearest_street(p, 40.0, 0)
			var lejos := 40.0
			if int(calle[0]) >= 0:
				var e: Vector4 = StreetPlan.segments[int(calle[0])]
				lejos = Geometry2D.get_closest_point_to_segment(p, Vector2(e.x, e.y), Vector2(e.z, e.w)).distance_to(p)
			if lejos < 17.0:
				continue
			q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, alto + 0.7 + 3.5, p.y))
			if not space.intersect_shape(q, 1).is_empty():
				continue
			buenos.append([p.distance_to(centro), p, snappedf(bajo, 0.01), snappedf(alto - bajo, 0.01), snappedf(lejos, 0.1), CityGrid.district(Vector3(p.x, alto, p.y))])
		x += 4.0
	buenos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	print("DATO == ", nombre, " claros ", buenos.size())
	for k in mini(5, buenos.size()):
		print("DATO    ", buenos[k])
	buenos.sort_custom(func(a: Array, b: Array) -> bool: return a[3] < b[3])
	for k in mini(3, buenos.size()):
		print("DATO    plano ", buenos[k])
