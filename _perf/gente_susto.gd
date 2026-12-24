extends Node3D
# La gente que platica o está sentada se levanta y corre con un disparo, cae y se levanta con un empujón, y muere con
# una bala.  godot --headless --fixed-fps 60 --path . res://_perf/gente_susto.tscn
var fallas := 0


func _ready() -> void:
	var piso := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(400, 1, 400)
	forma.shape = caja
	piso.position.y = -0.5
	piso.add_child(forma)
	add_child(piso)
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 6, 14), Vector3.ZERO)
	cam.make_current()
	for clip: StringName in [&"ual/Sitting_Idle", &"ual/Idle_Talking", &"ual/Dance"]:
		var g := _persona(clip)
		await _pasos(60)
		_ve(clip, "quieta sin motivo", g.global_position.length() < 0.2 and g.parada == clip)
		_ve(clip, "tiene la animación", g._animator.current_animation == clip)
		Eventos.disparo.emit(g.global_position + Vector3(2, 0, 0), true)
		await _pasos(150)
		_ve(clip, "corre con un disparo (%.1f m)" % g.global_position.length(), g.global_position.length() > 3.0 and g.global_position.y > -0.3)
		g.queue_free()
		await _pasos(2)
		g = _persona(clip)
		await _pasos(20)
		g.knock_down(Vector3(3, 0, 0))
		await _pasos(40)
		_ve(clip, "cae con un empujón y se mueve al caer", g.is_down and g._animator.current_animation == g._death_clip and g._animator.current_animation_position > 0.3)
		var lejos := 0.0
		var parado_en := -1
		for i in 2200:
			await get_tree().physics_frame
			if not g.is_down:
				if parado_en < 0: parado_en = i
				lejos = maxf(lejos, g.global_position.length())
		_ve(clip, "se levanta a los %.1f s y camina hasta %.1f m" % [parado_en / 60.0, lejos], parado_en >= 0 and lejos > 3.0)
		g.queue_free()
		await _pasos(2)
		g = _persona(clip)
		await _pasos(20)
		g.apply_damage(50.0, false)
		await _pasos(200)
		_ve(clip, "muere y se queda en el piso", g.is_dead and g.is_down)
		g.queue_free()
		await _pasos(2)
	print("LISTO fallas %d" % fallas)
	get_tree().quit()


func _persona(clip: StringName) -> Pedestrian:
	var g := Pedestrian.new()
	g.outfit = 3
	g.raised_walkway = true
	g.parada = clip
	g.route = PackedVector3Array([Vector3.ZERO, Vector3(0, 0, -8)])
	add_child(g)
	return g


func _pasos(n: int) -> void:
	for i in n: await get_tree().physics_frame


func _ve(clip: StringName, que: String, bien: bool) -> void:
	if not bien: fallas += 1
	print("SUSTO %s: %s -> %s" % [clip, que, "BIEN" if bien else "FALLA"])
