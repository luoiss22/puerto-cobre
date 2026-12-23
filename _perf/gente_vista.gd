extends Node3D
## Fotos de los cuerpos de assets/gente con los clips y las poses del juego.
## Uso: godot --path . res://_perf/gente_vista.tscn -- --salida=CARPETA

const LEY := ["policia", "detective", "swat", "ejercito"]
var _salida := ""
var _cam := Camera3D.new()
var _fila: Array[Node3D] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--salida="):
			_salida = a.trim_prefix("--salida=")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.69, 0.76)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.86, 1.0)
	env.environment.ambient_light_energy = 0.75
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-38, 205, 0)
	sol.light_energy = 1.25
	sol.shadow_enabled = true
	add_child(sol)
	var piso := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(60, 60)
	piso.mesh = plano
	var gris := StandardMaterial3D.new()
	gris.albedo_color = Color(0.42, 0.42, 0.43)
	piso.material_override = gris
	add_child(piso)
	_cam.fov = 28
	add_child(_cam)
	_cam.make_current()
	_ir()


func _ir() -> void:
	await get_tree().process_frame
	# El jugador en los clips que usa
	var poses := [["Idle", 0.4], ["Walk", 0.25], ["Jog_Fwd", 0.15], ["Sprint", 0.1], ["Punch_Cross", 0.36], ["Crouch_Idle", 0.2], ["Jump", 0.2], ["Roll", 0.45]]
	_limpia()
	for k in poses.size():
		_pon("jugador", k, poses.size(), 1.05, poses[k][0], poses[k][1], 0.6)
	await _foto("poses", 8.6)
	_limpia()
	for k in poses.size():
		_pon("mujer_playera", k, poses.size(), 1.05, poses[k][0], poses[k][1], 0.6)
	await _foto("poses_mujer", 8.6)
	# Brazos resueltos por los scripts del juego
	_limpia()
	var armas := ["pistola", "subfusil", "escopeta", "rifle", "pistola", "rifle"]
	for k in armas.size():
		var m := _pon("jugador" if k < 4 else "policia", k, 8, 1.05, "Idle", 0.3, 0.6)
		var pose := WeaponArmPose.attach(m)
		pose.weapon = armas[k]
		pose.aiming = k < 4
		pose.body_forward = -m.global_basis.z
		pose.target_position = m.global_position - m.global_basis.z * 20.0 + Vector3.UP * 1.4
		var mano := BoneAttachment3D.new()
		mano.bone_name = "MiddleHand.R"
		pose.get_skeleton().add_child(mano)
		var arma := WeaponArmPose.make_weapon(armas[k])
		mano.add_child(arma)
		arma.scale = Vector3.ONE / pose.get_skeleton().global_basis.get_scale().abs()
	for k in 2:
		var m := _pon("jugador", 6 + k, 8, 1.05, "Driving", 0.0, 0.6 + k * 0.9)
		m.position.y = 0.25
		var pose := DrivingPose.attach(m)
		pose.holding = true
		pose.wheel = m.global_position + m.global_basis * Vector3(0, 0.93, -0.42)
		pose.wheel_basis = m.global_basis
	for k in 40:
		await get_tree().process_frame
	await _foto("armas", 8.6)
	_limpia()
	for k in LEY.size():
		_pon(LEY[k], k, LEY.size(), 0.95, "Idle", 0.3 + k * 0.4, 0.35)
	await _foto("ley", 4.3)
	_limpia()
	for k in LEY.size():
		_pon(LEY[k], k, LEY.size(), 0.95, "Idle", 0.3 + k * 0.4, PI + 0.35)
	await _foto("ley_espalda", 4.3)
	_limpia()
	var viejo: Node3D = load("res://assets/models/luis.glb").instantiate()
	add_child(viejo)
	_fila.append(viejo)
	viejo.position.x = 0.5
	viejo.rotation.y = PI * 0.0 + 0.35
	_pon("jugador", 1, 2, 1.0, "Idle", 0.3, 0.35)
	await _foto("antes_ahora", 2.4)
	get_tree().quit()


func _limpia() -> void:
	for n in _fila:
		n.queue_free()
	_fila.clear()


func _pon(quien: String, k: int, total: int, sep: float, clip: String, cuando: float, giro: float) -> Node3D:
	var m: Node3D = load("res://assets/gente/%s.glb" % quien).instantiate()
	add_child(m)
	m.position.x = (total - 1) * sep * 0.5 - k * sep
	m.rotation.y = giro
	_fila.append(m)
	var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
	ap.add_animation_library("ual", load("res://assets/animations/ual_%s.res" % ("mujer" if quien.begins_with("mujer") else "hombre")))
	ap.play("ual/" + clip)
	ap.seek(cuando, true)
	ap.speed_scale = 0.0
	return m


func _foto(nombre: String, ancho: float) -> void:
	var tam := get_viewport().get_visible_rect().size
	var alto := maxf(ancho * tam.y / tam.x, 2.2)
	var lejos := alto * 0.5 / tan(deg_to_rad(_cam.fov * 0.5))
	_cam.position = Vector3(0, 1.15, -lejos)
	_cam.look_at(Vector3(0, 0.92, 0))
	for k in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg(_salida + "/" + nombre + ".jpg", 0.9)
	print("FOTO ", nombre)
