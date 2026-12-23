extends Node
# Prueba del helicóptero pilotable: subir, despegar, avanzar, girar, aterrizar y bajar.
# godot --headless --path . --fixed-fps 60 res://_perf/heli_test.tscn
var main: Node
var frame := 0
var heli: FlyableHelicopter
var player: Node3D
var steps := [
	[30, "colocar"], [40, "subir"], [200, "despegar"], [500, "avanzar"], [620, "girar"],
	[1100, "aterrizar"], [1500, "bajar"], [1560, "volver"], [1600, "chocar"], [3300, "fin"],
]
var step := 0

func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)

func _press(action: String, on: bool) -> void:
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)

func _physics_process(_d: float) -> void:
	frame += 1
	if heli == null:
		heli = main.get("_heli")
		player = main.get_node("Player")
	if frame % 60 == 0 and heli != null:
		print("f=%d piloted=%s spin=%.2f alt=%.1f speed=%.1f pos=%s on_floor=%s flying=%s player_visible=%s" % [frame, heli.piloted, heli.spin, heli.altitude(), heli.ground_speed, heli.global_position.snapped(Vector3.ONE * 0.1), heli.is_on_floor(), main.get("_flying"), player.visible])
	if step >= steps.size() or frame < steps[step][0]:
		return
	var name: String = steps[step][1]
	step += 1
	print("PASO ", name, " frame ", frame)
	match name:
		"colocar":
			player.call("stand_at", heli.global_position + heli.global_basis.x * 2.6 + Vector3.DOWN * (FlyableHelicopter.SKIDS - 0.05))
		"subir":
			print("alcance ", main.call("_heli_in_reach"))
			_press("interact", true)
			await get_tree().physics_frame
			await get_tree().physics_frame
			_press("interact", false)
		"despegar":
			_press("accelerate", true)
		"avanzar":
			_press("accelerate", false)
			_press("move_forward", true)
		"girar":
			_press("move_left", true)
		"aterrizar":
			_press("move_left", false)
			_press("move_forward", false)
			_press("reverse", true)
		"bajar":
			_press("reverse", false)
			_press("interact", true)
			await get_tree().physics_frame
			await get_tree().physics_frame
			_press("interact", false)
		"volver":
			print("A PIE flying=%s player_visible=%s player_pos=%s" % [main.get("_flying"), player.visible, player.global_position.snapped(Vector3.ONE * 0.1)])
			# De nuevo a los mandos, en el aire frente a la torre, a toda velocidad contra ella
			main.call("_board_heli")
			var tower := MegaTower.block()
			heli.global_position = Vector3(tower.x, 60.0, tower.y + 90.0)
			heli.rotation.y = 0.0
			heli.spin = 1.0
		"chocar":
			_press("move_forward", true)
		"fin":
			_press("move_forward", false)
			print("RESULTADO flying=%s player_visible=%s player_pos=%s heli_wrecked=%s en_casa=%s health=%.0f" % [main.get("_flying"), player.visible, player.global_position.snapped(Vector3.ONE * 0.1), heli.wrecked, not heli.fuera_de_lugar(), player.get("health")])
			get_tree().quit()
