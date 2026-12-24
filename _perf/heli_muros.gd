extends Node
# Vuelo sobre los muros y la Torre Cobre, y persecución de la policía: que nadie cruce una pared, que llegue subiendo
# y que el haz se corte en los techos.
# godot --path . --fixed-fps 60 res://_perf/heli_muros.tscn -- --out=carpeta
var main: Node
var frame := 0
var heli: FlyableHelicopter
var wanted: WantedSystem
var player: Node3D
var out := ""
var fase := 0
var t := 0
var alto := 0.0
var paso := {}
var antes := {}
var cruces := 0
var foto := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT and get_tree() != null:
		get_tree().set_deferred("paused", false)


func _rayo(a: Vector3, b: Vector3) -> Dictionary:
	return heli.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))


func _pone(p: Vector3, yaw: float) -> void:
	heli.global_position = p
	heli.rotation = Vector3(0, yaw, 0)
	heli.velocity = Vector3.ZERO
	heli.reset_physics_interpolation()


func _foto(nombre: String) -> void:
	if out != "":
		get_viewport().get_texture().get_image().save_jpg(out.path_join(nombre + ".jpg"), 0.9)


func _sigue(nombre: String) -> void:
	print("FASE ", nombre)
	fase += 1
	t = 0
	cruces = 0


func _physics_process(_d: float) -> void:
	frame += 1
	get_tree().paused = false
	if frame < 60:
		return
	if heli == null:
		heli = main.get("_heli")
		player = main.get_node("Player")
		wanted = get_tree().get_first_node_in_group("wanted_system") as WantedSystem
		if wanted == null:
			wanted = main.find_children("*", "WantedSystem", true, false)[0]
		player.call("stand_at", heli.global_position + heli.global_basis.x * 2.6 + Vector3.DOWN * (FlyableHelicopter.SKIDS - 0.05))
		return
	t += 1
	for p in wanted.helis():
		var id := p.get_instance_id()
		if antes.has(id) and not p.falling:
			if not _rayo(antes[id], p.global_position).is_empty():
				cruces += 1
			alto = maxf(alto, (p.global_position.y - antes[id].y) * 60.0)
		antes[id] = p.global_position
	match fase:
		0:
			if t == 5:
				main.call("_board_heli")
				heli.spin = 1.0
				# Frente al Muro de la Ribera, por el poniente
				_pone(Vector3(1650, 120, -60), -PI * 0.5)
			if t == 120:
				Input.action_press("accelerate")
			if heli.global_position.y > 385.0 or t > 2400:
				print("alto sobre el agua %.1f en %d cuadros" % [heli.global_position.y, t])
				Input.action_release("accelerate")
				Input.action_press("move_forward")
				_sigue("cruza los tres muros")
		1:
			if t % 180 == 0:
				var p := heli.global_position
				var hit := _rayo(p, p + Vector3.DOWN * 500.0)
				print("x=%.0f y=%.1f libre abajo %.1f roto=%s" % [p.x, p.y, p.y - hit["position"].y if not hit.is_empty() else -1.0, heli.wrecked])
			if t in [500, 1000, 1500]:
				_foto("muro%d" % t)
			if heli.global_position.x > 3560.0 or t > 3000 or heli.wrecked:
				print("FIN CRUCE x=%.0f roto=%s" % [heli.global_position.x, heli.wrecked])
				Input.action_release("move_forward")
				var torre := MegaTower.block()
				_pone(Vector3(torre.x + 60.0, 700, torre.y + 60.0), 0.0)
				Input.action_press("accelerate")
				_sigue("sube junto a la torre")
		2:
			if heli.global_position.y > 800.0 or t > 1500:
				print("junto a la Torre Cobre: %.1f" % heli.global_position.y)
			if t > 1500:
				print("techo %.1f" % heli.global_position.y)
				Input.action_release("accelerate")
				_pone(heli.global_position * Vector3(1, 0, 1) + Vector3.UP * 780.0, 0.0)
				wanted.set("stars", 4)
				_sigue("policía en lo alto")
			elif heli.global_position.y > 800.0:
				t = maxi(t, 1300)
		3:
			wanted.set("stars", 4)
			wanted.unseen_time = 0.0
			_pone(Vector3(heli.global_position.x, 780, heli.global_position.z), 0.0)
			if t % 420 == 0:
				for p in wanted.helis():
					print("t=%.0fs policía y=%.0f a %.0f m en horizontal" % [t / 60.0, p.global_position.y, Vector2(p.global_position.x - heli.global_position.x, p.global_position.z - heli.global_position.z).length()])
			if t > 60 * 75:
				print("subida máxima %.1f m/s, cruces de pared %d" % [alto, cruces])
				_foto("torre")
				for p in wanted.helis():
					p.queue_free()
				antes.clear()
				alto = 0.0
				# Abajo, entre edificios
				_pone(Vector3(120, 45, 60), 0.0)
				_sigue("policía entre edificios")
		4:
			wanted.set("stars", 5)
			wanted.unseen_time = 0.0
			heli.velocity = Vector3.ZERO
			if t % 300 == 0:
				for p in wanted.helis():
					var haz: MeshInstance3D = p.get("_beam")
					var foco: SpotLight3D = p.get("_spot")
					var punta := haz.global_position * 2.0 - foco.global_position
					var tapado := _rayo(foco.global_position, foco.global_position.lerp(punta, 0.985))
					print("t=%.0fs y=%.0f a %.0f m haz=%s largo=%.0f atraviesa=%s" % [t / 60.0, p.global_position.y, Vector2(p.global_position.x - heli.global_position.x, p.global_position.z - heli.global_position.z).length(), haz.visible, foco.global_position.distance_to(punta), haz.visible and not tapado.is_empty()])
			if t % 900 == 0:
				_foto("abajo%d" % t)
			if t > 60 * 60:
				print("subida máxima %.1f m/s, cruces de pared %d" % [alto, cruces])
				get_tree().quit()
