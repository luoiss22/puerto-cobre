extends Node
## Milisegundos por cuadro y llamadas de dibujo en puntos fijos de la ciudad con la partida andando.
var main: Node
var cam := Camera3D.new()
const PUNTOS := [["centro", Vector3(0, 0, 30), Vector3(0, 0, -60)], ["zocalo", Vector3(60, 0, 60), Vector3(-10, 0, 0)], ["avenida", Vector3(-200, 0, 208), Vector3(200, 0, 208)], ["malecon", Vector3(420, 0, -60), Vector3(440, 0, 100)]]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	cam.far = 2500
	add_child(cam)
	for k in 8:
		await get_tree().create_timer(3.0, true).timeout
		if get_tree().paused:
			main._toggle_pause()
	cam.make_current()
	for p: Array in PUNTOS:
		cam.global_position = CityGrid.lift(p[1]) + Vector3.UP * 3.2
		cam.look_at(CityGrid.lift(p[2]) + Vector3.UP * 1.5)
		(main.player as Node3D).global_position = CityGrid.lift(p[1]) + Vector3.UP * 0.5
		await get_tree().create_timer(2.0, true).timeout
		var ms := []
		var antes := Time.get_ticks_usec()
		var fin := antes + 6000000
		var ll := 0
		var tr := 0
		while Time.get_ticks_usec() < fin:
			await get_tree().process_frame
			var ya := Time.get_ticks_usec()
			ms.append((ya - antes) / 1000.0)
			antes = ya
			ll += get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
			tr += get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		ms.sort()
		print("DATO ", p[0], " mediana ", snappedf(ms[ms.size() / 2], 0.1), " ms, peor 5% ", snappedf(ms[int(ms.size() * 0.95)], 0.1), " ms, llamadas ", ll / ms.size(), ", triangulos ", tr / ms.size())
	var mal := 0
	for c: DriveableCar in get_tree().get_nodes_in_group("driveable_cars"):
		if not c.traffic_route.is_empty() and c.global_position.y - CityGrid.surface_y(c.global_position.x, c.global_position.z, c.global_position.y) > 0.6:
			mal += 1
	print("DATO trafico montado en algo ", mal)
	get_tree().quit()
