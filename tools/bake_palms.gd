extends SceneTree

# Dieciséis vistas alrededor del eje vertical. El centro local y el tamaño de
# la cámara coinciden con el plano usado por coastal_palms.gd.
const MODEL := preload("res://assets/city/palms/palm_tree.glb")
const OUTPUT := "res://assets/city/palms/distant.png"
const TILE := 256
const GRID := 4


func _init() -> void:
	call_deferred("_bake")


func _bake() -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.size = Vector2i(TILE, TILE) * 2
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.msaa_3d = Viewport.MSAA_4X
	view.mesh_lod_threshold = 0.01
	root.add_child(view)
	view.add_child(MODEL.instantiate())
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.16
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.59, 0.73, 0.91)
	env.ambient_light_energy = 0.48
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	camera.environment = env
	view.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.86, 0.7)
	sun.light_energy = 1.05
	sun.rotation_degrees = Vector3(-42, -48, 0)
	view.add_child(sun)
	var atlas := Image.create_empty(TILE * GRID, TILE * GRID, false, Image.FORMAT_RGBA8)
	for i in GRID * GRID:
		var angle := TAU * i / (GRID * GRID)
		camera.look_at_from_position(Vector3(sin(angle), 0.0, cos(angle)) * 4.0, Vector3.ZERO)
		camera.reset_physics_interpolation()
		await process_frame
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var tile := view.get_texture().get_image()
		tile.convert(Image.FORMAT_RGBA8)
		tile.fix_alpha_edges()
		tile.resize(TILE, TILE, Image.INTERPOLATE_LANCZOS)
		atlas.blit_rect(tile, Rect2i(0, 0, TILE, TILE), Vector2i(i % GRID, i / GRID) * TILE)
	atlas.fix_alpha_edges()
	var error := atlas.save_png(OUTPUT)
	if error != OK:
		push_error(error_string(error))
	else:
		print("Palmeras guardadas en ", OUTPUT)
	quit(error)
