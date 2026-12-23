extends Node
## Revisa que la lancha regrese cerca de donde se entró al agua, a pie y en coche o helicóptero.
##   godot --headless --path . --fixed-fps 60 res://_perf/nado_lancha.tscn -- [--parte=0/3]
## nombre, dónde está parado (null si cae sin haber pisado cerca), dónde cae
var casos := []
var main: Node
var p: PlayerController
var n := 0
var k := 0
var t := 0
var parado := Vector3.ZERO
var bien := 0


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)


func _arma() -> void:
	for a: float in [-0.35, -0.1, 0.1, 0.35]:
		casos.append(["corona al lago", Presa.polar(a, 656.0), Presa.CORONA, Presa.polar(a, 690.0)])
		casos.append(["calle a la poza", Presa.polar(a, 541.0), Presa.CAMINO, Presa.polar(a, 505.0)])
	for c: Array in [["lago", Vector2(-1000, -100)], ["lago norte", Vector2(-1000, -200)], ["poza", Vector2(-650, 0)], ["poza arcos", Presa.polar(0.0, 515.0)], ["rio", Vector2(-650, 120)], ["mar", Vector2(560, 60)], ["mar poniente", Vector2(-960, 330)]]:
		casos.append([c[0] + " volando", null, 0.0, c[1]])
	casos = casos.filter(func(c: Array) -> bool:
		if Isla.water_y(c[3]) == -INF:
			print("SIN AGUA ", c, " suelo ", CityGrid.ground_y(c[3].x, c[3].y))
		return Isla.water_y(c[3]) != -INF)
	# Orillas de verdad: camina de tierra al agua
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	while casos.size() < 33:
		var q := Vector2(rng.randf_range(-1000, 560), rng.randf_range(-560, 560))
		var d := Vector2.from_angle(rng.randf() * TAU) * 14.0
		var y := Isla.water_y(q + d)
		if y != -INF and CityGrid.ground_y(q.x + d.x, q.y + d.y) < y - 2.0 and CityGrid.ground_y(q.x, q.y) > y + 0.5 and CityGrid.ground_y(q.x, q.y) < y + 40.0 and CityTerrain.normal_at(q.x, q.y).y > 0.85:
			casos.append(["orilla", q, CityGrid.ground_y(q.x, q.y), q + d])


func _physics_process(_delta: float) -> void:
	n += 1
	if n < 60:
		return
	if n == 60:
		p = main.find_child("Player", true, false)
		_arma()
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--parte="):
				var m := a.substr(8).split("/")
				casos = range(casos.size()).filter(func(i: int) -> bool: return i % int(m[1]) == int(m[0])).map(func(i: int) -> Array: return casos[i])
	if k >= casos.size():
		print("BIEN ", bien, " de ", casos.size())
		get_tree().quit()
		set_physics_process(false)
		return
	var c: Array = casos[k]
	t += 1
	var agua := Vector3(c[3].x, Isla.water_y(c[3]) - 1.4, c[3].y)
	if t == 1:
		p.reset_vitals()
		Input.action_release("interact")
		p.nado._pisadas.clear()
		if c[1] == null:
			# Lo último que pisó queda lejos
			p.stand_at(CityGrid.lift(Vector3(0, 0, 0)) + Vector3.UP * 0.3)
		else:
			p.stand_at(Vector3(c[1].x, float(c[2]) + 0.4, c[1].y))
	elif t == 50:
		parado = p.global_position
		if c[1] == null:
			p.stand_at(agua)
		else:
			p.global_position = agua
	elif t == 60:
		if not p.nado.activo:
			print("  NO NADA ", c)
		p.camera_rig._yaw = k * 0.9
		p.camera_rig._look_delay = 100.0
		Input.action_press("move_forward")
		Input.action_press("sprint")
	elif t == 180:
		Input.action_release("move_forward")
		Input.action_release("sprint")
	elif t == 190:
		Input.action_press("interact")
	elif t == 192:
		Input.action_release("interact")
	elif t == 250:
		var en := agua if c[1] == null else parado
		var lejos := p.global_position.distance_to(en)
		var ok := not p.nado.activo and p.is_on_floor() and lejos < (200.0 if c[1] == null else 20.0)
		bien += int(ok)
		print("LANCHA ", "ok    " if ok else "FALLA ", c[0], " a ", snappedf(lejos, 0.1), " m  en ", p.global_position.snapped(Vector3.ONE), " cayo ", agua.snapped(Vector3.ONE), " parado ", parado.snapped(Vector3.ONE) if c[1] != null else "")
		t = 0
		k += 1
