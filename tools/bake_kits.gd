extends SceneTree

## Hornea los kits CC0 de art/kits/ en una sola biblioteca de mallas:
##   godot --headless --path . --script res://tools/bake_kits.gd
## Cada modelo queda en una superficie con color de vértice. El alfa en 0 marca
## los muros que cada barrio pinta con su paleta (shaders/kit.gdshader).
## Las piezas modulares del Fantasy Town Kit se arman aquí en casonas, portales,
## templos y casas de la loma, para que el juego solo coloque edificios completos.

const OUT := "res://assets/city/kits/kits.res"
const SRC := "res://art/kits/"
## Metros por unidad de las piezas modulares: cada piso mide 3.1 m
const CELL := 3.1

# Paleta común. Los nombres son los de los materiales de cada kit.
const PALETTE := {
	"stone": Color("eadbc3"), "stoneDark": Color("b79878"),
	"wood": Color("7b4e30"), "woodDark": Color("5a3822"), "woodBark": Color("6e4a32"),
	"woodBarkDark": Color("57392a"), "woodInner": Color("d8b48a"),
	"roof": Color("b4572f"), "roofLight": Color("c96c40"), "roofRed": Color("a94b2c"), "roofRedLight": Color("c26340"),
	"foliage": Color("4f7d3a"), "leafsGreen": Color("4b7a36"), "leaves": Color("4f8a3f"), "grass": Color("5f8f45"),
	"water": Color("3f9fbf"), "dirt": Color("8a6a4c"), "sand": Color("d8c39a"),
	"colorRed": Color("c8423a"), "colorYellow": Color("e7b43a"), "colorPurple": Color("8a5bb5"),
	"iron": Color("4a4d52"), "textile": Color("eee6d4"), "window": Color("8fb4c4"), "_defaultMat": Color("9a9a96"),
	"Dark_blue_metal": Color("38506b"), "Dark_metal": Color("4c5054"), "Grey_metal_1": Color("dcdfe2"),
	"Grey_metal_2": Color("b8bcc0"), "Grey_metal_3": Color("9ea2a6"), "Green_metal": Color("3f8a6a"),
	"Blue_metal": Color("3b7ea8"), "Red_metal": Color("c84b44"), "Yellow_metal": Color("e6b93c"),
	"Cloth": Color("f2ede0"), "Glass": Color("9ec9d8"), "Wood": Color("a27a52"),
}
# Materiales que toman el color del barrio
const PAINTABLE := ["stone"]
## Cantera rosa de esquinas, cornisas y arcos
const CANTERA := {"stone": Color("c9a586"), "stoneDark": Color("a7826a")}

var _cache := {}
var _kaykit_atlas: Image
var _lib := MeshLibrary.new()
var _next := 0
var _stats := []


func _init() -> void:
	_kaykit_atlas = Image.load_from_file(ProjectSettings.globalize_path(SRC + "kaykit_city/citybits_texture.png"))
	_props()
	_trees()
	_buildings()
	var err := ResourceSaver.save(_lib, OUT, ResourceSaver.FLAG_COMPRESS)
	print("Guardado ", OUT, " (", err, ") con ", _lib.get_item_list().size(), " modelos")
	for line in _stats:
		print("  ", line)
	quit()


# --- Lectura de los kits -----------------------------------------------------------------

## Superficies de un modelo en su sistema original: [vértices, normales, índices, color, pintable]
func _part(kit: String, file: String, recolor := {}) -> Array:
	var key := kit + "/" + file + str(recolor)
	if _cache.has(key):
		return _cache[key]
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	state.handle_binary_image = GLTFState.HANDLE_BINARY_DISCARD_TEXTURES
	var path := ProjectSettings.globalize_path(SRC + kit + "/" + file)
	if doc.append_from_file(path, state) != OK:
		push_error("No se pudo leer " + path)
		return []
	var root := doc.generate_scene(state)
	var surfaces := []
	# Según el modo del motor, el documento entrega mallas de importación o mallas finales
	var nodes: Array = root.find_children("*", "ImporterMeshInstance3D", true, false)
	nodes.append_array(root.find_children("*", "MeshInstance3D", true, false))
	if root is ImporterMeshInstance3D or root is MeshInstance3D:
		nodes.append(root)
	for node: Node3D in nodes:
		var xform := Transform3D.IDENTITY
		var walk: Node = node
		while walk != null:
			xform = (walk as Node3D).transform * xform
			walk = walk.get_parent()
		var mesh: Resource = node.get("mesh")
		var count: int = mesh.get_surface_count()
		for s in count:
			var arrays: Array = mesh.get_surface_arrays(s) if mesh is ImporterMesh else (mesh as ArrayMesh).surface_get_arrays(s)
			var material: Material = mesh.get_surface_material(s) if mesh is ImporterMesh else (mesh as ArrayMesh).surface_get_material(s)
			var name := material.resource_name if material != null else ""
			var color := Color.WHITE
			if material is BaseMaterial3D:
				color = (material as BaseMaterial3D).albedo_color
			color = recolor.get(name, PALETTE.get(name, color))
			var vertices := PackedVector3Array()
			var normals := PackedVector3Array()
			var colors := PackedColorArray()
			var normal_basis := xform.basis.inverse().transposed()
			var src_v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var src_n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var src_uv = arrays[Mesh.ARRAY_TEX_UV]
			var paint := name in PAINTABLE and not recolor.has(name)
			# Los muros del kit traen postes y vigas de madera al estilo europeo. En Puerto
			# Cobre los postes se enjarran con el muro y la viga alta se vuelve cornisa de cantera.
			var framed := kit == "fantasy_town" and file.begins_with("wall") and name == "wood" and not recolor.has("wood")
			for i in src_v.size():
				vertices.append(xform * src_v[i])
				normals.append((normal_basis * src_n[i]).normalized() if src_n.size() > i else Vector3.UP)
				var c := color
				var painted := paint
				if framed:
					var local := src_v[i]
					if absf(local.z) > 0.38 or local.y < 0.07:
						c = PALETTE["stone"]
						painted = true
					elif local.y > 0.86:
						c = CANTERA["stone"]
				if kit == "kaykit_city" and src_uv != null and (src_uv as PackedVector2Array).size() > i:
					c = _atlas((src_uv as PackedVector2Array)[i])
				c.a = 0.0 if painted else 1.0
				colors.append(c)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			if indices.is_empty():
				indices.resize(src_v.size())
				for i in src_v.size():
					indices[i] = i
			surfaces.append([vertices, normals, colors, indices])
	root.free()
	_cache[key] = surfaces
	return surfaces


func _atlas(uv: Vector2) -> Color:
	var x := clampi(int(fposmod(uv.x, 1.0) * _kaykit_atlas.get_width()), 0, _kaykit_atlas.get_width() - 1)
	var y := clampi(int(fposmod(uv.y, 1.0) * _kaykit_atlas.get_height()), 0, _kaykit_atlas.get_height() - 1)
	return _kaykit_atlas.get_pixel(x, y)


func _aabb(surfaces: Array, xform := Transform3D.IDENTITY) -> AABB:
	var box := AABB()
	var first := true
	for surface: Array in surfaces:
		for v: Vector3 in surface[0]:
			var w := xform * v
			if first:
				box = AABB(w, Vector3.ZERO)
				first = false
			else:
				box = box.expand(w)
	return box


# --- Armado ------------------------------------------------------------------------------

class Assembly:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func add(surfaces: Array, xform: Transform3D, tint := Color(0, 0, 0, 0)) -> void:
		var normal_basis := xform.basis.inverse().transposed()
		for surface: Array in surfaces:
			var offset := vertices.size()
			var src_v: PackedVector3Array = surface[0]
			var src_n: PackedVector3Array = surface[1]
			var src_c: PackedColorArray = surface[2]
			for i in src_v.size():
				vertices.append(xform * src_v[i])
				normals.append((normal_basis * src_n[i]).normalized())
				var c := src_c[i]
				if tint.a > 0.0:
					c = Color(tint.r, tint.g, tint.b, c.a)
				colors.append(c)
			# Un giro con escala negativa invierte las caras
			var flip := xform.basis.determinant() < 0.0
			var src_i: PackedInt32Array = surface[3]
			for t in range(0, src_i.size(), 3):
				if flip:
					indices.append(offset + src_i[t])
					indices.append(offset + src_i[t + 2])
					indices.append(offset + src_i[t + 1])
				else:
					indices.append(offset + src_i[t])
					indices.append(offset + src_i[t + 1])
					indices.append(offset + src_i[t + 2])

	func primitive(mesh: PrimitiveMesh, xform: Transform3D, color: Color, paint := false) -> void:
		var arrays := mesh.get_mesh_arrays()
		var c := color
		c.a = 0.0 if paint else 1.0
		var colors_p := PackedColorArray()
		colors_p.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		colors_p.fill(c)
		add([[arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_NORMAL], colors_p, arrays[Mesh.ARRAY_INDEX]]], xform)


## Guarda un modelo. Con `recenter` el piso queda en y = 0 y el centro de la planta en el origen.
func _save(name: String, assembly: Assembly, recenter := true, scale := 1.0) -> void:
	var box := AABB()
	for i in assembly.vertices.size():
		box = AABB(assembly.vertices[i], Vector3.ZERO) if i == 0 else box.expand(assembly.vertices[i])
	var shift := Vector3.ZERO
	if recenter:
		shift = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
	var vertices := PackedVector3Array()
	vertices.resize(assembly.vertices.size())
	for i in assembly.vertices.size():
		vertices[i] = (assembly.vertices[i] + shift) * scale
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = assembly.normals
	arrays[Mesh.ARRAY_COLOR] = assembly.colors
	arrays[Mesh.ARRAY_INDEX] = assembly.indices
	var importer := ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if assembly.indices.size() > 900:
		importer.generate_lods(25.0, 60.0, [])
	var mesh := importer.get_mesh()
	mesh.resource_name = name
	_lib.create_item(_next)
	_lib.set_item_name(_next, name)
	_lib.set_item_mesh(_next, mesh)
	_next += 1
	var size := mesh.get_aabb().size
	_stats.append("%s  %.1f x %.1f x %.1f m  %d tri  %d lod" % [name, size.x, size.y, size.z, assembly.indices.size() / 3, importer.get_surface_lod_count(0)])


func _single(name: String, kit: String, file: String, scale: float, recolor := {}, turn := 0.0) -> void:
	var assembly := Assembly.new()
	assembly.add(_part(kit, file, recolor), Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO))
	_save(name, assembly, true, scale)


# --- Árboles texturizados ----------------------------------------------------------------

## Ultimate Stylized Nature de Quaternius: corteza y follaje con textura propia.
## Estos modelos guardan sus materiales en la malla; el juego no les pone el del kit.
const TEX := "res://assets/city/kits/textures/"
var _tree_materials := {}


func _tree_material(texture: String, leaves: bool) -> StandardMaterial3D:
	if _tree_materials.has(texture):
		return _tree_materials[texture]
	var material := StandardMaterial3D.new()
	material.resource_name = texture
	material.albedo_texture = load(TEX + texture + ".png")
	material.roughness = 1.0
	material.metallic_specular = 0.2
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if leaves:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		material.alpha_scissor_threshold = 0.45
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		# Las hojas de una sola cara se iluminan igual por los dos lados
		material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		# El verde original es muy chillón para la luz de la costa
		if texture in ["normaltree_leaves", "bush_leaves"]:
			material.albedo_color = Color(0.74, 0.84, 0.66)
		elif texture == "pinetree_leaves":
			material.albedo_color = Color(0.6, 0.72, 0.5)
	_tree_materials[texture] = material
	return material


## `height` en metros: el modelo se escala para que mida eso de alto
func _textured(name: String, file: String, height: float, swap := {}) -> void:
	var doc := FBXDocument.new()
	var state := FBXState.new()
	state.handle_binary_image = GLTFState.HANDLE_BINARY_DISCARD_TEXTURES
	var path := ProjectSettings.globalize_path(SRC + "quaternius_nature/FBX/" + file + ".fbx")
	if doc.append_from_file(path, state) != OK:
		push_error("No se pudo leer " + path)
		return
	var root := doc.generate_scene(state)
	var parts := []
	var box := AABB()
	var first := true
	var nodes: Array = root.find_children("*", "ImporterMeshInstance3D", true, false)
	nodes.append_array(root.find_children("*", "MeshInstance3D", true, false))
	for node: Node3D in nodes:
		var xform := Transform3D.IDENTITY
		var walk: Node = node
		while walk != null:
			xform = (walk as Node3D).transform * xform
			walk = walk.get_parent()
		var mesh: Resource = node.get("mesh")
		for s in mesh.get_surface_count():
			var arrays: Array = mesh.get_surface_arrays(s) if mesh is ImporterMesh else (mesh as ArrayMesh).surface_get_arrays(s)
			var source: Material = mesh.get_surface_material(s) if mesh is ImporterMesh else (mesh as ArrayMesh).surface_get_material(s)
			parts.append([xform, arrays, source.resource_name if source else ""])
			for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
				var w := xform * v
				box = AABB(w, Vector3.ZERO) if first else box.expand(w)
				first = false
	root.free()
	# Algunos modelos vienen con Z hacia arriba: su base queda en z = 0 y no en y = 0
	var turn := Basis.IDENTITY
	if absf(box.position.z) < absf(box.position.y):
		turn = Basis(Vector3.RIGHT, -PI * 0.5)
	var turned := AABB()
	first = true
	for part: Array in parts:
		for v: Vector3 in part[1][Mesh.ARRAY_VERTEX]:
			var w: Vector3 = turn * ((part[0] as Transform3D) * v)
			turned = AABB(w, Vector3.ZERO) if first else turned.expand(w)
			first = false
	var scale := height / turned.size.y
	var shift := Vector3(-turned.get_center().x, -turned.position.y, -turned.get_center().z)
	var importer := ImporterMesh.new()
	var total := 0
	for part: Array in parts:
		var xform: Transform3D = Transform3D(turn, Vector3.ZERO) * (part[0] as Transform3D)
		var normal_basis := xform.basis.inverse().transposed()
		var arrays: Array = part[1]
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		for i in (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			vertices.append((xform * arrays[Mesh.ARRAY_VERTEX][i] + shift) * scale)
			normals.append((normal_basis * arrays[Mesh.ARRAY_NORMAL][i]).normalized())
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = vertices
		out[Mesh.ARRAY_NORMAL] = normals
		out[Mesh.ARRAY_TEX_UV] = arrays[Mesh.ARRAY_TEX_UV]
		out[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
		var material_name: String = part[2]
		var leaves := material_name.contains("Leaves") or material_name == "Grass" or material_name == "Flowers"
		var texture: String = swap.get(material_name.to_lower(), material_name.to_lower())
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, _tree_material(texture, leaves))
		total += vertices.size()
	importer.generate_lods(25.0, 60.0, [])
	var mesh := importer.get_mesh()
	mesh.resource_name = name
	_lib.create_item(_next)
	_lib.set_item_name(_next, name)
	_lib.set_item_mesh(_next, mesh)
	_next += 1
	_stats.append(name + ": " + str(total) + " vértices, " + str(snappedf(height, 0.1)) + " m")


func _trees() -> void:
	# Árboles de hoja ancha para plazas, jardines y laderas
	for i in 5:
		_textured("fresno_%d" % (i + 1), "NormalTree_%d" % (i + 1), [7.5, 6.8, 7.2, 6.4, 5.6][i])
		# Tabachines: el árbol de flor roja de las calles de la costa
		_textured("tabachin_%d" % (i + 1), "MapleTree_%d" % (i + 1), [6.8, 7.4, 6.2, 5.4, 6.6][i])
		_textured("palma_%d" % (i + 1), "PalmTree_%d" % (i + 1), [8.5, 9.5, 7.8, 10.0, 8.8][i])
		# Pinos para las laderas de Las Curvas. El cuarto viene doblado por el viento.
		if i != 3:
			_textured("pino_%d" % (i + 1), "PineTree_%d" % (i + 1), [8.5, 9.6, 7.4, 0.0, 6.8][i])
	# Isla Plata tiene sus propias especies: abedules (verdes y dorados de otoño), abetos de
	# follaje azul oscuro y árboles secos en el acantilado. La ciudad no usa ninguno.
	for i in 5:
		_textured("isla_abedul_%d" % (i + 1), "BirchTree_%d" % (i + 1), [9.0, 10.5, 8.2, 11.0, 9.6][i])
		_textured("isla_abedul_oro_%d" % (i + 1), "BirchTree_%d" % (i + 1), [8.6, 10.0, 8.0, 10.4, 9.2][i], {"birchtree_leaves": "birchtree_leaves_otono"})
	for i in [0, 1, 2, 4]:
		_textured("isla_abeto_%d" % (i + 1), "PineTree_%d" % (i + 1), [12.5, 14.0, 11.0, 0.0, 10.0][i], {"pinetree_leaves": "pinetree_leaves_abeto"})
	for i in [1, 2, 3, 5, 7]:
		_textured("isla_seco_%d" % i, "DeadTree_%d" % i, [6.5, 7.5, 5.5, 0.0, 6.8, 0.0, 6.0][i - 1])
	# Matas y pasto de la costa para Isla Plata: otras especies que los arbustos de la ciudad
	_textured("isla_mata_1", "Plant_1", 1.2)
	_textured("isla_mata_2", "Plant_2", 1.0)
	_textured("isla_mata_flor", "Plant_Flowers", 0.9)
	_textured("isla_pasto", "Grass_Large", 0.9, {"grass": "grass_isla"})
	_textured("arbusto", "Bush", 1.3)
	_textured("arbusto_chico", "Bush_Small", 0.9)
	_textured("arbusto_chico_flores", "Bush_Small_Flowers", 0.9)
	_textured("arbusto_grande", "Bush_Large", 1.7)
	_textured("arbusto_flores", "Bush_Flowers", 1.3)
	_textured("arbusto_grande_flores", "Bush_Large_Flowers", 1.7)


# --- Objetos sueltos ----------------------------------------------------------------------

func _props() -> void:
	# Caja unitaria pintable para los zócalos: el juego la escala y le da el color de la piedra
	var block := Assembly.new()
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	block.primitive(unit, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)), Color.WHITE, true)
	_save("zocalo", block, false)
	var ft := "fantasy_town"
	# Puestos del tianguis con lonas de colores
	var lonas := {"rosa": Color("d6517f"), "azul": Color("2f79b8"), "naranja": Color("e07b2e"), "verde": Color("3c9a5a")}
	for lona: String in lonas:
		var awning: Color = lonas[lona]
		_single("puesto_" + lona, ft, "stallRed.glb", 2.6, {"roofRed": awning, "roofRedLight": awning.lightened(0.18)})
	_single("puesto_mesa", ft, "stall.glb", 2.6)
	_single("banca_puesto", ft, "stallBench.glb", 2.6)
	_single("carreta", ft, "cart.glb", 2.2)
	_single("carreta_alta", ft, "cartHigh.glb", 2.2)
	_single("farol_colonial", ft, "lantern.glb", 2.8)
	_single("fuente_redonda", ft, "fountainRound.glb", 4.0)
	_single("fuente_cuadrada", ft, "fountainSquareDetail.glb", 3.4)
	_single("seto", ft, "hedge.glb", 3.0)
	_single("seto_curvo", ft, "hedgeCurved.glb", 3.0)
	_single("reja_madera", ft, "fence.glb", 3.0)
	_single("escalon", ft, "stairsStone.glb", 3.0, {"stone": Color("c7b498")})
	_single("escalon_barandal", ft, "stairsStoneHandrail.glb", 3.0, {"stone": Color("c7b498")})
	_single("estandarte_rojo", ft, "bannerRed.glb", 3.0)
	_single("estandarte_verde", ft, "bannerGreen.glb", 3.0)
	var nk := "nature"
	# Los árboles salen de Quaternius (_trees); de este kit quedan arbustos, flores y rocas
	for bush: String in ["plant_bushLarge", "plant_bushDetailed", "plant_bush", "plant_flatTall", "grass_large"]:
		_single(bush.replace("plant_", "planta_"), nk, bush + ".glb", 4.0)
	for flower: String in ["flower_redA", "flower_yellowA", "flower_purpleA"]:
		_single(flower.replace("flower_", "flor_"), nk, flower + ".glb", 4.0)
	for rock: String in ["rock_largeA", "rock_largeC", "rock_tallA", "rock_tallE", "stone_largeA", "stone_tallB"]:
		_single("roca_" + rock, nk, rock + ".glb", 5.0)
	_single("nopal_alto", nk, "cactus_tall.glb", 4.2)
	_single("nopal", nk, "cactus_short.glb", 4.2)
	_single("obelisco", nk, "statue_obelisk.glb", 6.0)
	_single("columna", nk, "statue_column.glb", 4.0)
	_single("maceta_grande", nk, "pot_large.glb", 2.5)
	_single("lena", nk, "log_stack.glb", 3.0)
	var pk := "pirate"
	_single("galeon", pk, "ship_light.gltf", 3.6)
	_single("galeon_oscuro", pk, "ship_dark.gltf", 3.6)
	_single("naufragio", pk, "ship_wreck.gltf", 3.6)
	_single("torre_vigia", pk, "tower.gltf", 3.0)
	_single("canon", pk, "cannon.gltf", 2.6)
	_single("canon_grande", pk, "cannonLarge.gltf", 2.6)
	_single("lancha_remos", pk, "boat_small.gltf", 3.0)
	_single("roca_costa", pk, "formationLarge_rock.gltf", 5.0)
	var wc := "watercraft"
	for boat: String in ["001", "005", "008", "010", "012", "015", "018", "020", "022", "025", "028", "003"]:
		_single("barco_" + boat, wc, "watercraftPack_%s.gltf" % boat, 1.5)
	var kk := "kaykit_city"
	for letter in "ABCDEFGH":
		_single("bloque_" + letter.to_lower(), kk, "building_%s_withoutBase.gltf" % letter, 8.0)
	_single("tinaco_torre", kk, "watertower.gltf", 8.0)
	_single("contenedor_basura", kk, "dumpster.gltf", 5.5)
	_single("hidrante", kk, "firehydrant.gltf", 4.0)
	_single("semaforo", kk, "trafficlight_A.gltf", 6.5)
	_single("luminaria", kk, "streetlight.gltf", 7.0)
	_single("arbusto_redondo", kk, "bush.gltf", 5.0)
	_single("basura_a", kk, "trash_A.gltf", 5.0)
	_single("caja_carton", kk, "box_A.gltf", 5.0)


# --- Edificios armados con el Fantasy Town Kit ---------------------------------------------------

## Pieza modular en la celda (cx, cz) del piso `level`, sobre el lado indicado.
## Las paredes del kit miran al oeste; el giro las lleva a cada lado.
const SIDE_TURN := {"oeste": 0.0, "sur": PI * 0.5, "este": PI, "norte": -PI * 0.5}


func _cell(cx: float, cz: float, level: float, side := "oeste") -> Transform3D:
	var turn: float = SIDE_TURN[side]
	return Transform3D(Basis(Vector3.UP, turn), Vector3(cx + 0.5, level, cz + 0.5))


func _piece(a: Assembly, file: String, xform: Transform3D, recolor := {}) -> void:
	a.add(_part("fantasy_town", file, recolor), xform)


## Caja de muros de `w` por `d` celdas y `floors` pisos. El frente mira a +Z (sur).
## `front` y `upper` eligen la pieza de cada celda del frente según su índice.
func _shell(a: Assembly, w: int, d: int, floors: int, front: Callable, upper: Callable, sides := "wall.glb", back := "wall.glb", first := 0) -> void:
	for level in range(first, floors):
		for cx in w:
			var piece: String = front.call(cx, level) if level == 0 else upper.call(cx, level)
			if piece != "":
				_piece(a, piece, _cell(cx, d - 1, level, "sur"))
			_piece(a, back if level > 0 or cx % 3 != 1 else "wallWindowSmall.glb", _cell(cx, 0, level, "norte"))
		for cz in d:
			var window := level > 0 and cz % 2 == 0 and d > 1
			_piece(a, "wallWindowShutters.glb" if window else sides, _cell(0, cz, level, "oeste"))
			_piece(a, "wallWindowShutters.glb" if window else sides, _cell(w - 1, cz, level, "este"))
	# Esquinas de cantera que suben todo el edificio
	for corner: Vector2 in [Vector2(0, 0), Vector2(w, 0), Vector2(0, d), Vector2(w, d)]:
		for level in floors:
			_piece(a, "pillarStone.glb", Transform3D(Basis.IDENTITY, Vector3(corner.x, level, corner.y)), CANTERA)


func _loma_variant(variant: Array) -> void:
	const DOORS := {"puerta": "wallDoor.glb", "arco": "wallDoorwayRound.glb", "ancha": "wallDoorwaySquareWide.glb"}
	const WINDOWS := {"postigo": "wallWindowShutters.glb", "vidrio": "wallWindowGlass.glb",
		"redonda": "wallWindowRound.glb", "piedra": "wallWindowStone.glb"}
	var w: int = variant[0]
	var d: int = variant[1]
	var floors: int = variant[2]
	var roof: String = variant[3]
	var door: String = DOORS[variant[4]]
	var window: String = WINDOWS[variant[5]]
	var door_at := 0 if w < 3 else 1
	var a := Assembly.new()
	var front := func(cx: int, _level: int) -> String: return door if cx == door_at else window
	var upper := func(cx: int, _level: int) -> String: return window if (cx + door_at) % 2 == 0 else "wallWindowShutters.glb"
	if roof == "escalon" and floors > 1 and w > 2:
		# La planta baja ocupa todo; los pisos de arriba dejan una terraza al lado
		_shell(a, w, d, 1, front, upper)
		_shell(a, w - 1, d, floors, front, upper, "wall.glb", "wall.glb", 1)
		for cz in d:
			_piece(a, "roofFlat.glb", Transform3D(Basis.IDENTITY, Vector3(w - 0.5, 0.9, cz + 0.5)), {"roof": Color("cdbca4")})
			_piece(a, "wallHalf.glb", _cell(w - 1, cz, 0.95, "este"))
		_piece(a, "wallHalf.glb", _cell(w - 1, d - 1, 0.95, "sur"))
		_piece(a, "wallHalf.glb", _cell(w - 1, 0, 0.95, "norte"))
		_flat_roof(a, w - 1, d, floors)
		_tinaco(a, Vector3(w - 1.6, floors, 0.6))
	else:
		_shell(a, w, d, floors, front, upper)
		if roof == "teja" and d == 2:
			_tile_roof(a, w, floors)
		else:
			_flat_roof(a, w, d, floors)
			_tinaco(a, Vector3(w - 0.6, floors, 0.6))
	_save(variant[6], a, true, CELL)


func _popular_variant(variant: Array) -> void:
	var w: int = variant[0]
	var d: int = variant[1]
	var floors: int = variant[2]
	var style: String = variant[3]
	var a := Assembly.new()
	var front := func(cx: int, _level: int) -> String:
		if style == "tienda" and cx < w - 1:
			return "wallDoorwaySquareWide.glb" if cx == 0 else "wallWindowGlass.glb"
		return "wallDoor.glb" if cx == w - 1 else "wallWindowSmall.glb"
	var upper := func(cx: int, _level: int) -> String:
		if style == "obra":
			return "wallBroken.glb" if cx % 2 == 0 else "wallHalf.glb"
		return "wallWindowSmall.glb" if cx % 2 == 0 else "wall.glb"
	_shell(a, w, d, floors, front, upper, "wallBlock.glb" if style == "obra" else "wall.glb")
	if style == "teja" and d == 2:
		_tile_roof(a, w, floors)
	else:
		_flat_roof(a, w, d, floors, style != "obra")
		_tinaco(a, Vector3(0.55, floors, d - 0.55))
	if style == "tienda":
		# Toldo sobre la tienda
		var awning := BoxMesh.new()
		awning.size = Vector3(w - 1.1, 0.05, 0.45)
		a.primitive(awning, Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3((w - 1) * 0.5, 0.82, d + 0.2)), Color("c8423a"))
	_save(variant[4], a, true, CELL)


## Azotea plana con pretil, como las casas del centro y de la loma
func _flat_roof(a: Assembly, w: int, d: int, height: float, parapet := true) -> void:
	for cx in w:
		for cz in d:
			_piece(a, "roofFlat.glb", Transform3D(Basis.IDENTITY, Vector3(cx + 0.5, height - 0.1, cz + 0.5)), {"roof": Color("cdbca4")})
	if not parapet:
		return
	for cx in w:
		_piece(a, "wallHalf.glb", _cell(cx, d - 1, height - 0.05, "sur"))
		_piece(a, "wallHalf.glb", _cell(cx, 0, height - 0.05, "norte"))
	for cz in d:
		_piece(a, "wallHalf.glb", _cell(0, cz, height - 0.05, "oeste"))
		_piece(a, "wallHalf.glb", _cell(w - 1, cz, height - 0.05, "este"))
	# Cornisa de cantera bajo el pretil
	var cornice := BoxMesh.new()
	cornice.size = Vector3(w + 0.12, 0.08, d + 0.12)
	a.primitive(cornice, Transform3D(Basis.IDENTITY, Vector3(w * 0.5, height - 0.02, d * 0.5)), CANTERA["stone"])


## Techo de teja a dos aguas sobre una crujía de dos celdas de fondo
func _tile_roof(a: Assembly, w: int, height: float) -> void:
	for cx in w:
		_piece(a, "roof.glb", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(cx + 0.5, height, 1.5)))
		_piece(a, "roof.glb", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(cx + 0.5, height, 0.5)))


func _tinaco(a: Assembly, at: Vector3) -> void:
	var tank := CylinderMesh.new()
	tank.top_radius = 0.17
	tank.bottom_radius = 0.17
	tank.height = 0.36
	tank.radial_segments = 10
	tank.rings = 0
	a.primitive(tank, Transform3D(Basis.IDENTITY, at + Vector3(0, 0.18, 0)), Color("1e2124"))


func _buildings() -> void:
	# Casonas del centro histórico: muros pintados, rejas, balcones y pretil
	for variant in [[4, 3, 2, "casona_a"], [3, 3, 2, "casona_b"], [5, 3, 1, "casona_c"], [3, 2, 2, "casona_d"], [6, 3, 2, "casona_e"]]:
		var w: int = variant[0]
		var d: int = variant[1]
		var floors: int = variant[2]
		var a := Assembly.new()
		var door := w / 2
		_shell(a, w, d, floors,
			func(cx: int, _level: int) -> String: return "wallDoorwayRound.glb" if cx == door else ("wallWindowStone.glb" if cx % 2 == 0 else "wallWindowShutters.glb"),
			func(cx: int, _level: int) -> String: return "wallWindowGlass.glb" if cx % 2 == 0 else "wallWindowShutters.glb")
		if floors > 1:
			for cx in w:
				if cx % 2 == 0:
					_piece(a, "overhang.glb", _cell(cx, d - 1, 1.0, "sur").translated_local(Vector3(-0.02, -0.55, 0)))
		_flat_roof(a, w, d, floors)
		_save(variant[3], a, true, CELL)
	# Portales: arcada al frente y la fachada una crujía atrás
	for variant in [[5, 3, 2, "portal_a"], [4, 3, 2, "portal_b"], [6, 3, 1, "portal_c"]]:
		var w: int = variant[0]
		var d: int = variant[1]
		var floors: int = variant[2]
		var a := Assembly.new()
		for cx in w:
			_piece(a, "wallArchTopDetail.glb", _cell(cx, d - 1, 0, "sur"), CANTERA)
			_piece(a, "wallDoorwaySquareWide.glb" if cx % 2 == 0 else "wallWindowGlass.glb", _cell(cx, d - 2, 0, "sur"))
			_piece(a, "roofFlat.glb", Transform3D(Basis.IDENTITY, Vector3(cx + 0.5, 0.93, d - 0.5)), {"roof": Color("cdbca4")})
		for cx in range(w + 1):
			_piece(a, "pillarStone.glb", Transform3D(Basis.IDENTITY, Vector3(cx, 0, d)), CANTERA)
		_shell(a, w, d, floors,
			func(_cx: int, _level: int) -> String: return "",
			func(cx: int, _level: int) -> String: return "wallWindowShutters.glb" if cx % 2 == 0 else "wallWindowGlass.glb")
		_flat_roof(a, w, d, floors)
		_save(variant[3], a, true, CELL)
	# Templo con torre de campanario
	var templo := Assembly.new()
	var tw := 4
	var td := 7
	for level in 3:
		for cx in tw:
			var piece := "wall.glb"
			if level == 0:
				piece = "wallDoorwayRound.glb" if cx == 1 or cx == 2 else "wallBlock.glb"
			elif level == 1:
				piece = "wallWindowRound.glb" if cx == 1 or cx == 2 else "wallBlock.glb"
			_piece(templo, piece, _cell(cx, td - 1, level, "sur"), {"stone": Color("d9c3a0")})
			_piece(templo, "wallBlock.glb", _cell(cx, 0, level, "norte"), {"stone": Color("d9c3a0")})
		for cz in td:
			for side in [["oeste", 0], ["este", tw - 1]]:
				_piece(templo, "wallWindowStone.glb" if level == 1 and cz % 2 == 1 else "wallBlock.glb", _cell(side[1], cz, level, side[0]), {"stone": Color("d9c3a0")})
	_flat_roof(templo, tw, td, 3)
	# Cúpula sobre el crucero y linternilla
	var dome := SphereMesh.new()
	dome.radius = 1.45
	dome.height = 2.6
	dome.is_hemisphere = true
	dome.radial_segments = 20
	dome.rings = 8
	templo.primitive(dome, Transform3D(Basis.IDENTITY, Vector3(tw * 0.5, 3.0, 2.2)), Color("c9673b"))
	var drum := CylinderMesh.new()
	drum.top_radius = 1.5
	drum.bottom_radius = 1.5
	drum.height = 0.5
	drum.radial_segments = 20
	drum.rings = 0
	templo.primitive(drum, Transform3D(Basis.IDENTITY, Vector3(tw * 0.5, 2.95, 2.2)), Color("d9c3a0"))
	# Dos torres a los lados de la fachada
	for tx in [-1, tw]:
		for level in 5:
			for side in ["sur", "norte", "oeste", "este"]:
				var piece := "wallArchTop.glb" if level == 4 else ("wallWindowStone.glb" if level == 3 else "wallBlock.glb")
				_piece(templo, piece, _cell(tx, td - 1, level, side), {"stone": Color("d9c3a0")})
			_piece(templo, "pillarStone.glb", Transform3D(Basis.IDENTITY, Vector3(tx, level, td - 1)), {"stone": Color("d9c3a0")})
			_piece(templo, "pillarStone.glb", Transform3D(Basis.IDENTITY, Vector3(tx + 1, level, td - 1)), {"stone": Color("d9c3a0")})
			_piece(templo, "pillarStone.glb", Transform3D(Basis.IDENTITY, Vector3(tx, level, td)), {"stone": Color("d9c3a0")})
			_piece(templo, "pillarStone.glb", Transform3D(Basis.IDENTITY, Vector3(tx + 1, level, td)), {"stone": Color("d9c3a0")})
		_piece(templo, "roofHighPoint.glb", Transform3D(Basis.IDENTITY, Vector3(tx + 0.5, 5.0, td - 0.5)))
		var cross_v := BoxMesh.new()
		cross_v.size = Vector3(0.05, 0.5, 0.05)
		templo.primitive(cross_v, Transform3D(Basis.IDENTITY, Vector3(tx + 0.5, 6.2, td - 0.5)), Color("2b2622"))
		var cross_h := BoxMesh.new()
		cross_h.size = Vector3(0.28, 0.05, 0.05)
		templo.primitive(cross_h, Transform3D(Basis.IDENTITY, Vector3(tx + 0.5, 6.3, td - 0.5)), Color("2b2622"))
	_save("templo", templo, true, CELL)
	# Casas de La Loma: cubos de colores, a veces con teja
	for variant in [[2, 2, 1, "teja", "loma_a"], [3, 2, 2, "azotea", "loma_b"], [2, 2, 2, "azotea", "loma_c"],
			[3, 2, 1, "teja", "loma_d"], [2, 3, 2, "azotea", "loma_e"], [2, 2, 3, "azotea", "loma_f"]]:
		var w: int = variant[0]
		var d: int = variant[1]
		var floors: int = variant[2]
		var a := Assembly.new()
		_shell(a, w, d, floors,
			func(cx: int, _level: int) -> String: return "wallDoor.glb" if cx == 0 else "wallWindowShutters.glb",
			func(cx: int, _level: int) -> String: return "wallWindowShutters.glb" if cx % 2 == 0 else "wallWindowGlass.glb")
		if variant[3] == "teja" and d == 2:
			_tile_roof(a, w, floors)
		else:
			_flat_roof(a, w, d, floors)
			_tinaco(a, Vector3(w - 0.6, floors, 0.6))
		_save(variant[4], a, true, CELL)
	# Más casas de La Loma para que no se repitan: puertas de arco, ventanas redondas
	# o de cantera, techos de teja y casas escalonadas con terraza en el primer piso
	for variant in [[3, 2, 2, "teja", "arco", "redonda", "loma_g"], [2, 2, 2, "azotea", "arco", "piedra", "loma_h"],
			[4, 2, 1, "teja", "puerta", "postigo", "loma_i"], [3, 3, 2, "escalon", "puerta", "vidrio", "loma_j"],
			[2, 2, 3, "azotea", "arco", "postigo", "loma_k"], [4, 3, 2, "escalon", "ancha", "redonda", "loma_l"],
			[3, 2, 3, "escalon", "arco", "piedra", "loma_m"], [2, 3, 1, "azotea", "puerta", "redonda", "loma_n"]]:
		_loma_variant(variant)
	# Vivienda popular de Barrio Cobre: obra negra en la azotea, varillas y tinaco
	for variant in [[3, 3, 1, "popular_a"], [2, 3, 2, "popular_b"], [4, 3, 1, "popular_c"], [3, 2, 2, "popular_d"]]:
		var w: int = variant[0]
		var d: int = variant[1]
		var floors: int = variant[2]
		var a := Assembly.new()
		_shell(a, w, d, floors,
			func(cx: int, _level: int) -> String: return "wallDoorwaySquareWide.glb" if cx == w - 1 else ("wallDoor.glb" if cx == 0 else "wallWindowSmall.glb"),
			func(cx: int, _level: int) -> String: return "wallWindowSmall.glb" if cx % 2 == 0 else "wall.glb")
		_flat_roof(a, w, d, floors, false)
		# Medio cuarto sin terminar y castillos con las varillas al aire
		_piece(a, "wallHalf.glb", _cell(0, 0, floors, "oeste"))
		_piece(a, "wallHalf.glb", _cell(0, 0, floors, "norte"))
		var rod := BoxMesh.new()
		rod.size = Vector3(0.03, 0.5, 0.03)
		for corner: Vector2 in [Vector2(0.05, 0.05), Vector2(w - 0.05, 0.05), Vector2(0.05, d - 0.05), Vector2(w - 0.05, d - 0.05)]:
			a.primitive(rod, Transform3D(Basis.IDENTITY, Vector3(corner.x, floors + 0.25, corner.y)), Color("6b4a3a"))
		_tinaco(a, Vector3(w - 0.55, floors, d - 0.55))
		_save(variant[3], a, true, CELL)
	# Más vivienda popular: casa chica de un cuarto, tienda con cortina y cuarto
	# arriba, segundo piso en obra negra y casita con techo de teja
	for variant in [[2, 2, 1, "chica", "popular_e"], [4, 2, 2, "tienda", "popular_f"],
			[3, 3, 2, "obra", "popular_g"], [3, 2, 1, "teja", "popular_h"], [2, 3, 2, "tienda", "popular_i"]]:
		_popular_variant(variant)
	# Taller: cortina metálica ancha y letrero
	for variant in [[3, 3, "taller_a"], [4, 3, "taller_b"]]:
		var w: int = variant[0]
		var d: int = variant[1]
		var a := Assembly.new()
		_shell(a, w, d, 1,
			func(cx: int, _level: int) -> String: return "wallDoorwaySquareWide.glb" if cx < w - 1 else "wallWindowSmall.glb",
			func(_cx: int, _level: int) -> String: return "wall.glb", "wallBlock.glb", "wallBlock.glb")
		_flat_roof(a, w, d, 1)
		var shutter := BoxMesh.new()
		shutter.size = Vector3(w - 1.2, 0.18, 0.06)
		a.primitive(shutter, Transform3D(Basis.IDENTITY, Vector3((w - 1) * 0.5, 0.9, d + 0.02)), Color("7d8287"))
		_save(variant[2], a, true, CELL)
