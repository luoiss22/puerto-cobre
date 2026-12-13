extends "res://scripts/facade_layout.gd"

# Ejecutar con el renderizador gráfico, desde la raíz del proyecto.
const OUTPUT := "res://assets/city/facades.png"
const PIXELS_PER_METER := 60
const INNER := TILE - 2 * BORDER


func _ready() -> void:
	_prepare_modules()
	var view := SubViewport.new()
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.msaa_3d = Viewport.MSAA_4X
	view.mesh_lod_threshold = 0.01
	add_child(view)
	var camera := Camera3D.new()
	camera.rotation.y = PI
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("343a3b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.72
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	camera.environment = env
	view.add_child(camera)
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.36
	fill.shadow_enabled = true
	fill.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	fill.directional_shadow_max_distance = 56.0
	view.add_child(fill)
	fill.look_at_from_position(Vector3(-3, 9, -6), Vector3.ZERO)
	var atlas := Image.create_empty(SIDES * TILE, STYLES.size() * TILE, false, Image.FORMAT_RGB8)
	for row in STYLES.size():
		for column in SIDES:
			_plan = Facade.new()
			_plan_side(STYLES[row], Transform3D.IDENTITY, column)
			var side := _plan.sides[0]
			var width: float = side.width
			var height: float = side.height
			var layer := Node3D.new()
			for batch: Dictionary in _plan.batches.values():
				var instance := MeshLod.batch(batch.mesh, batch.transforms, Transform3D.IDENTITY, batch.colors)
				instance.material_override = batch.material
				layer.add_child(instance)
			for data in _plan.signs:
				_add_lettering(layer, data)
			view.add_child(layer)
			view.size = Vector2i(roundi(width * PIXELS_PER_METER), roundi(height * PIXELS_PER_METER))
			camera.size = height
			camera.position = Vector3(width * 0.5, height * 0.5, -48.0)
			camera.reset_physics_interpolation()
			await get_tree().process_frame
			view.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			var tile := view.get_texture().get_image()
			tile.convert(Image.FORMAT_RGB8)
			tile.resize(INNER, INNER, Image.INTERPOLATE_LANCZOS)
			_write_tile(atlas, tile, Vector2i(column, row) * TILE)
			layer.free()
	var error := atlas.save_png(OUTPUT)
	if error != OK:
		push_error(error_string(error))
	else:
		print("Fachadas guardadas en ", OUTPUT)
	get_tree().quit(error)


# Extender los bordes impide que los mipmaps arrastren colores de la celda vecina.
func _write_tile(atlas: Image, tile: Image, origin: Vector2i) -> void:
	var start := origin + Vector2i(BORDER, BORDER)
	atlas.blit_rect(tile, Rect2i(0, 0, INNER, INNER), start)
	for i in range(1, BORDER + 1):
		atlas.blit_rect(tile, Rect2i(0, 0, 1, INNER), start - Vector2i(i, 0))
		atlas.blit_rect(tile, Rect2i(INNER - 1, 0, 1, INNER), start + Vector2i(INNER - 1 + i, 0))
	var top := atlas.get_region(Rect2i(origin.x, start.y, TILE, 1))
	var bottom := atlas.get_region(Rect2i(origin.x, start.y + INNER - 1, TILE, 1))
	for i in BORDER:
		atlas.blit_rect(top, Rect2i(0, 0, TILE, 1), origin + Vector2i(0, i))
		atlas.blit_rect(bottom, Rect2i(0, 0, TILE, 1), origin + Vector2i(0, TILE - 1 - i))


# El anuncio del almacén sobresale del techo. Se encaja en la cara plana.
func _sign(frame: Transform3D, caption: String, height: float, depth: float, width: float, paint: String, scale_factor: float) -> void:
	var top: float = _plan.sides[0].height
	super._sign(frame, caption, minf(height, top - 0.36), depth, width, paint, scale_factor)
