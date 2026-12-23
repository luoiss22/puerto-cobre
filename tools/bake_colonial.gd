extends SceneTree

## Convierte los GLB de tools/build_colonial.py en mallas de una sola superficie y junta las texturas
## de tools/fetch_colonial.py en dos Texture2DArray:
##   godot --headless --path . --script res://tools/bake_colonial.gd -- --glb=<carpeta> --tex=<carpeta>
## Con --modernas convierte los de tools/build_modernas.py, que usan otro material y otra carpeta, y con
## --urbanas los de tools/build_urbanas.py. Con --presa, la presa de tools/build_presa.py.
## Cada material del GLB se reconoce por su nombre: aquí se le asigna su número, su color y si
## toma la pintura del lote. shaders/colonial.gdshader usa el número para elegir textura y acabado.

const DESTINO := "res://assets/city/colonial/"
## Mismo orden que EDIFICIOS en tools/fetch_colonial.py
const CAPAS := ["white_plaster_rough_01", "red_brick_plaster_patch_02", "seaworn_sandstone_brick", "coral_stone_wall",
	"distressed_painted_planks", "clay_roof_tiles_02", "concrete_floor_worn_001", "weathered_planks"]
## Las dos últimas ya estaban en el juego
const CALLES := ["cobblestone_05", "rock_tile_floor", "grass_ground", "sandy_gravel"]
const DEL_JUEGO := "res://assets/city/coast/"
## nombre -> [número, color, toma pintura del lote]
const MATERIALES := {
	"muro": [0, "d8cdb8", true], "moldura": [1, "ddd6c8", false], "cantera": [2, "b6b0a4", false], "sillar": [3, "b5ac9b", false],
	"mamposteria": [4, "9c9080", false], "ladrillo": [5, "9a6a50", false], "madera": [6, "5a5146", false], "madera_vieja": [7, "5c4c3e", false],
	"teja": [8, "a3745c", false], "teja_v": [9, "8d7f6d", false], "talavera": [9, "a59a80", false], "azotea": [10, "a08a76", false],
	"vidrio": [11, "2c3438", false], "hierro": [12, "24262a", false], "negro": [13, "15130f", false], "negro_teja": [13, "2a1c15", false],
	"lona": [14, "cbbd9f", false], "luz": [15, "ffdc9a", false], "hoja": [16, "4d5f34", false], "barro": [17, "9c6a4c", false],
	"tinaco": [18, "4a4a48", false], "fruta": [18, "b8762e", false], "lamina": [20, "4c5a50", false], "agua": [21, "2d4a48", false], "bronce": [19, "5d5236", false],
}

## Materiales de shaders/moderna.gdshader
const DESTINO_MODERNAS := "res://assets/city/modernas/"
const MODERNAS := {
	"blanco": [0, "ebe8e1", false], "concreto": [1, "a7a49e", false], "piedra": [2, "b5aa98", false], "basalto": [3, "55514d", false], "duela": [4, "ab8557", false],
	"piso": [5, "c4bcae", false], "marmol": [6, "cdbf9f", false], "vidrio": [7, "50616b", false], "metal": [8, "2a2b2d", false], "cobre": [9, "9c5a35", false],
	"agua": [10, "3aa0a6", false], "pasto": [11, "6f8048", false], "luz": [12, "ffdfae", false], "negro": [13, "15130f", false], "tela": [14, "ece7da", false],
	"hoja": [15, "4b6334", false], "azotea": [16, "cfcac0", false],
	"cortina_presa": [31, "ece2cf", false], "verde": [0, "2f6b3c", false], "cupula": [21, "d9cbb8", false],
	# De aquí en adelante, solo tools/build_urbanas.py
	"muro": [17, "ffffff", true], "ladrillo": [18, "a4654c", false], "cortina": [19, "6f8794", false], "acento": [20, "a8705a", false],
	"cantera": [21, "bdb0a1", false], "sillar": [21, "c4b5a3", false], "moldura": [0, "e4ddcf", false], "mamposteria": [2, "ab9d8a", false],
	"verdigris": [21, "52877e", false], "teja": [22, "a8623f", false], "teja_v": [22, "8d7f6d", false], "lamina": [23, "4a4e52", false], "corrida": [24, "566570", false],
	"balcones": [25, "a9adad", false], "baranda": [26, "a8bcc2", false], "reticula": [27, "a9adad", false], "segunda": [28, "c79a72", false], "escaparate": [29, "566570", false],
	# Muebles de tools/muebles.py
	"tela_azul": [14, "3f5666", false], "tela_ocre": [14, "b58a4c", false], "tela_gris": [14, "77736d", false], "alfombra": [14, "85453a", false], "pantalla": [30, "2f4c58", false],
	"madera": [4, "6b4a33", false], "madera_vieja": [4, "59422f", false], "palma": [4, "a8925c", false], "hierro": [8, "24262a", false], "lona": [14, "cbbd9f", false],
	"barro": [21, "a86a4a", false], "tinaco": [13, "2a2b2c", false], "negro_teja": [13, "2a1c15", false], "bronce": [9, "5d5236", false], "talavera": [6, "a59a80", false],
}
const DESTINO_PRESA := "res://assets/city/presa/"
const DESTINO_URBANAS := "res://assets/city/urbanas/"

var _destino := DESTINO
var _tabla := MATERIALES


func _init() -> void:
	var glb := ""
	var tex := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--glb="):
			glb = arg.substr(6)
		if arg == "--modernas":
			_destino = DESTINO_MODERNAS
			_tabla = MODERNAS
		if arg == "--presa":
			_destino = DESTINO_PRESA
			_tabla = MODERNAS
		if arg == "--urbanas":
			_destino = DESTINO_URBANAS
			_tabla = MODERNAS
		if arg.begins_with("--tex="):
			tex = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_destino + "modelos"))
	if tex != "":
		_texturas(tex, CAPAS, "edificios")
		_texturas(tex, CALLES, "calles")
	if glb != "":
		for file in DirAccess.get_files_at(glb):
			if file.ends_with(".glb"):
				_modelo(glb.path_join(file))
		DirAccess.copy_absolute(glb.path_join("catalogo.json"), ProjectSettings.globalize_path(_destino + "catalogo.json"))
	quit()


## Color en una; relieve (RG) y rugosidad (B) en la otra
func _texturas(folder: String, names: Array, out: String) -> void:
	var color: Array[Image] = []
	var relief: Array[Image] = []
	var means := []
	for name: String in names:
		var diff := _imagen([folder.path_join(name + "_diff.jpg"), DEL_JUEGO + name + "_diff_1k.jpg"], Color.WHITE)
		var nor := _imagen([folder.path_join(name + "_nor.jpg"), DEL_JUEGO + name + "_nor_gl_1k.jpg"], Color(0.5, 0.5, 1.0))
		var rough := _imagen([folder.path_join(name + "_rough.jpg")], Color(0.92, 0.92, 0.92))
		for image: Image in [diff, nor, rough]:
			image.convert(Image.FORMAT_RGB8)
			if image.get_width() != 1024 or image.get_height() != 1024:
				image.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
		var a := nor.get_data()
		var b := rough.get_data()
		for i in range(2, a.size(), 3):
			a[i] = b[i]
		var packed := Image.create_from_data(1024, 1024, false, Image.FORMAT_RGB8, a)
		var tiny: Image = diff.duplicate()
		tiny.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
		var small: Image = diff.duplicate()
		small.resize(32, 32, Image.INTERPOLATE_BILINEAR)
		var sum := Vector3.ZERO
		for y in 32:
			for x in 32:
				var c := small.get_pixel(x, y).srgb_to_linear()
				sum += Vector3(c.r, c.g, c.b) / 1024.0
		means.append(sum)
		diff.generate_mipmaps()
		packed.generate_mipmaps()
		diff.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_SRGB)
		packed.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_GENERIC)
		color.append(diff)
		relief.append(packed)
	for pair: Array in [[color, "_color"], [relief, "_relieve"]]:
		# Sin ventana un Texture2DArray se guarda vacío: van las imágenes y Colonial.capas() arma el arreglo
		var pack := Resource.new()
		pack.set_meta("capas", pair[0])
		ResourceSaver.save(pack, DESTINO + out + pair[1] + ".res", ResourceSaver.FLAG_COMPRESS)
	print("TEXTURAS ", out, " medias lineales ", means)


func _imagen(paths: Array, flat: Color) -> Image:
	for path: String in paths:
		var file := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(file):
			return Image.load_from_file(file)
	var image := Image.create_empty(1024, 1024, false, Image.FORMAT_RGB8)
	image.fill(flat)
	return image


func _modelo(path: String) -> void:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	document.append_from_file(path, state)
	var scene := document.generate_scene(state)
	var id := path.get_file().get_basename()
	var library := {}
	for node in scene.find_children("*", "", true, false):
		var mesh: Mesh = null
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
		elif node is ImporterMeshInstance3D:
			mesh = (node as ImporterMeshInstance3D).mesh.get_mesh()
		if mesh == null:
			continue
		var kind := String(node.name).trim_prefix(id).trim_prefix("_")
		if kind == "solido":
			var shape := ConcavePolygonShape3D.new()
			shape.backface_collision = true
			shape.set_faces(mesh.get_faces())
			ResourceSaver.save(shape, _destino + "modelos/%s_solido.res" % id, ResourceSaver.FLAG_COMPRESS)
		else:
			var merged := _junta(mesh)
			ResourceSaver.save(merged, _destino + "modelos/%s%s.res" % [id, "_" + kind if kind != "" else ""], ResourceSaver.FLAG_COMPRESS)
			library[kind] = merged.surface_get_array_len(0)
	scene.free()
	print("MODELO ", id, " ", library)


func _junta(mesh: Mesh) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var wear := PackedVector2Array()
	var indices := PackedInt32Array()
	for s in mesh.get_surface_count():
		var title := mesh.surface_get_material(s).resource_name.get_slice(".", 0)
		if not _tabla.has(title):
			push_error("Material sin asignar: " + title)
			continue
		var entry: Array = _tabla[title]
		var arrays := mesh.surface_get_arrays(s)
		var from := points.size()
		points.append_array(arrays[Mesh.ARRAY_VERTEX])
		normals.append_array(arrays[Mesh.ARRAY_NORMAL])
		var color := Color(entry[1])
		# Alfa 0 marca lo que toma la pintura del lote, igual que en shaders/kit.gdshader
		color.a = 0.0 if entry[2] else 1.0
		for uv: Vector2 in arrays[Mesh.ARRAY_TEX_UV]:
			uvs.append(Vector2(uv.x, 1.0 - uv.y))
			colors.append(color)
		for uv: Vector2 in arrays[Mesh.ARRAY_TEX_UV2]:
			# x = número de material + mancha; y = tono + luz
			wear.append(Vector2(float(entry[0]) + 0.05 + 0.9 * clampf(uv.x, 0.0, 1.0), 1.0 - uv.y))
		for index: int in arrays[Mesh.ARRAY_INDEX]:
			indices.append(from + index)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = points
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_COLOR] = colors
	out[Mesh.ARRAY_TEX_UV] = uvs
	out[Mesh.ARRAY_TEX_UV2] = wear
	out[Mesh.ARRAY_INDEX] = indices
	var merged := ArrayMesh.new()
	merged.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return merged
