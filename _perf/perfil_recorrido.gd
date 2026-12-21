# Lo corre _perf/perfil.py. Lleva al jugador a varios sitios, 500 cuadros en cada uno
extends SceneTree
var main: Node
var frames := 0
var spots := []
var k := -1
var wait := 0
var player: Node3D
func _initialize() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	paused = false
	frames += 1
	if k < 0:
		if frames < 60 or not main.find_child("Maqueta", true, false).lista(): return false
		player = main.find_child("Player", true, false)
		var G = load("res://scripts/city_grid.gd")
		for s in [["plata", 864, -36], ["centro", 5, 60], ["barrio_cobre", -250, 250], ["brasa", 330, 960]]:
			spots.append([s[0], Vector3(s[1], G.ground_y(s[1], s[2]) + 0.6, s[2])])
		print("PERFILA")
	wait -= 1
	if wait <= 0:
		k += 1
		if k == spots.size():
			print("FIN")
			return true
		player.global_position = spots[k][1]
		print("SITIO ", spots[k][0])
		wait = 500
	return false
