extends Node
# Mide tiempo de cuadro y estadísticas de render desde cuatro direcciones alrededor del inicio
var frames := 0
var variant := ""
var main: Node
var rig: Node
var t_last := 0
var rows := []
const SETTLE := 20
const PER_VIEW := 6

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--variant="): variant = a.substr(10)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	rig = main.get_node("CameraRig")

func _apply_variant() -> void:
	var w := main.get_node("World")
	for v in variant.split(","):
		if "=" in v:
			var kv := v.split("=")
			var x := float(kv[1])
			var sun: DirectionalLight3D = main.get_node("Sun")
			var env: Environment = main.get_node("WorldEnvironment").environment if main.has_node("WorldEnvironment") else get_viewport().world_3d.environment
			match kv[0]:
				"nb": sun.shadow_normal_bias = x
				"sb": sun.shadow_bias = x
				"fog": env.fog_density = x
				"fsky": env.fog_sky_affect = x
			continue
		match v:
			"noshadow": main.get_node("Sun").shadow_enabled = false
			"nobuild":
				for n in get_tree().get_nodes_in_group("city_buildings"): n.visible = false
			"nopalms":
				for c in w.get_children():
					if c.get_script() and c.get_script().resource_path.ends_with("coastal_palms.gd"): c.visible = false
			"nocars":
				for c in get_tree().get_nodes_in_group("driveable_cars"): c.visible = false
			"showmode": print("MODE ", main.get_node("Sun").directional_shadow_mode, " max ", main.get_node("Sun").directional_shadow_max_distance)
			"noblend": main.get_node("Sun").directional_shadow_blend_splits = false
			"bias": main.get_node("Sun").shadow_bias = 0.1
			"split4": main.get_node("Sun").directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			"split2": main.get_node("Sun").directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			"orth": main.get_node("Sun").directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			"palmnoshadow":
				for c in w.get_children():
					if c.get_script() and c.get_script().resource_path.ends_with("coastal_palms.gd"):
						for m in c.get_children():
							if m is GeometryInstance3D: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"d150", "d120":
				Ajustes._config.set_value("mapa", "distancia_dibujo", float(v.substr(1)))
				get_tree().call_group("city_buildings", "refresh_draw_distance")
			"lod4": get_viewport().mesh_lod_threshold = 4.0
			"perf", "balanced":
				Ajustes.profile = Ajustes.Profile.PERFORMANCE if v == "perf" else Ajustes.Profile.BALANCED
				main._apply_profile()
				get_tree().call_group("city_buildings", "refresh_draw_distance")

func _process(_d: float) -> void:
	frames += 1
	var now := Time.get_ticks_usec()
	if frames == 5: _apply_variant()
	var view := (frames - SETTLE) / PER_VIEW
	if frames >= SETTLE and (frames - SETTLE) % PER_VIEW == 0:
		rig.set("_yaw", float(view) * PI * 0.5)
	if frames > SETTLE and (frames - SETTLE) % PER_VIEW >= 3:
		var vp := get_viewport()
		rows.append([view, (now - t_last) / 1000.0,
			vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
			vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME),
			vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
			vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_OBJECTS_IN_FRAME)])
	if frames > SETTLE and (frames - SETTLE) % PER_VIEW == 5 and OS.get_environment("SHOTS") != "":
		get_viewport().get_texture().get_image().save_png("/home/user/shots/%s_%d.png" % [variant.replace(",", "_"), view])
	t_last = now
	if view >= 4:
		var tot := [0.0, 0.0, 0.0, 0.0, 0.0]
		for r in rows:
			for i in 5: tot[i] += r[i + 1]
		for i in 5: tot[i] /= rows.size()
		print("RESULT %-22s frame_ms=%7.1f draws=%5d objects=%5d shadow_draws=%5d shadow_objects=%5d" % [variant, tot[0], tot[1], tot[2], tot[3], tot[4]])
		get_tree().quit()
