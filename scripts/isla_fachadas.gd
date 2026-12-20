class_name IslaFachadas
extends RefCounted

## Arma edificios de Isla Plata con las piezas modulares del Downtown City MegaKit de
## Quaternius (assets/isla/piezas). Cada pieza mide 2 m de ancho y 3 m de alto con el frente
## hacia +Z. Los edificios se juntan en una malla con una superficie por material, así una
## casa completa cuesta lo mismo que una pieza en llamadas de dibujo.

const PIEZAS := "res://assets/isla/piezas/"
## Superficies que solo se ven por dentro de las ventanas: se omiten
const HIDDEN := ["MI_InteriorWall", "MI_InteriorFloor", "MI_InteriorRoof"]

static var _pieces := {}
static var _materials := {}


static func _piece(name: String) -> Array:
	if _pieces.has(name):
		return _pieces[name]
	var scene := load(PIEZAS + name + ".gltf") as PackedScene
	var found := []
	if scene != null:
		var root := scene.instantiate()
		for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var xform := Transform3D.IDENTITY
			var walk: Node = node
			while walk != null and walk != root.get_parent():
				if walk is Node3D:
					xform = (walk as Node3D).transform * xform
				walk = walk.get_parent()
			found.append([node.mesh, xform])
		root.free()
	else:
		push_warning("Falta la pieza " + name)
	_pieces[name] = found
	return found


## Material compartido por nombre, teñido. Sin color de vértice: el kit trae manchas de
## desgaste en los vértices que esperan su propio shader.
static func material(source: Material, tint: Color) -> Material:
	var name := source.resource_name if source != null else ""
	var key := name + tint.to_html()
	if _materials.has(key):
		return _materials[key]
	var result := source
	if source is BaseMaterial3D:
		var copy := (source as BaseMaterial3D).duplicate() as BaseMaterial3D
		copy.vertex_color_use_as_albedo = false
		copy.albedo_color = copy.albedo_color * tint
		# Las piezas sueltas traen el interior falso sin imagen: se le pone el cuarto iluminado
		if name.begins_with("MI_FakeInterior") and copy.albedo_texture == null:
			copy.albedo_texture = load("res://assets/isla/edificios/T_lit_interior_%d.png" % (1 + name.length() % 2))
			copy.albedo_color = Color(0.85, 0.82, 0.78)
		result = copy
	_materials[key] = result
	return result


## Material sin teñir que toma el tinte del color de vértice. Con él, casas, oficinas y bodegas
## de colores distintos comparten material y se pueden juntar en una sola malla por sector.
static func shared_material(source: Material, finish := "ladrillo") -> Material:
	var name := source.resource_name if source != null else ""
	var walls := name.begins_with("MI_RedBrick")
	var key := "comun:" + name + (":" + finish if walls else "")
	if _materials.has(key):
		return _materials[key]
	var base := material(source, Color.WHITE)
	var result := base
	if base is BaseMaterial3D:
		var copy := (base as BaseMaterial3D).duplicate() as BaseMaterial3D
		copy.vertex_color_use_as_albedo = true
		copy.vertex_color_is_srgb = true
		# El muro cambia de acabado: aplanado pintado o cantera en lugar del ladrillo
		if walls and FINISHES.has(finish):
			copy.albedo_texture = load(FINISHES[finish])
			copy.normal_enabled = false
			copy.normal_texture = null
			copy.uv1_scale = Vector3(0.5, 0.5, 0.5)
		elif walls and finish == "ladrillo_pintado":
			# Ladrillo pintado: la textura se aclara para que mande el color de la pintura
			copy.albedo_color = Color(1.6, 1.6, 1.6)
		result = copy
	_materials[key] = result
	return result


## Acabados de muro además del ladrillo: aplanado de ambientCG y sillares de Poly Haven (CC0),
## texturas propias de la isla que la ciudad no usa
const FINISHES := {
	"aplanado": "res://assets/isla/superficies/aplanado_blanco_diff.jpg",
	"cantera": "res://assets/isla/superficies/sillares_diff.jpg",
}


## Niveles de detalle para que de lejos un edificio cueste menos triángulos
static func with_lods(mesh: ArrayMesh) -> ArrayMesh:
	var importer := ImporterMesh.new()
	for s in mesh.get_surface_count():
		# Solo posición, normal, tangente, UV e índices: los huesos y los canales extra no hacen falta
		var source := mesh.surface_get_arrays(s)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		for channel: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]:
			arrays[channel] = source[channel]
		# Las casas y oficinas armadas llevan su tinte en el color de vértice
		if source[Mesh.ARRAY_COLOR] is PackedColorArray and not (source[Mesh.ARRAY_COLOR] as PackedColorArray).is_empty():
			arrays[Mesh.ARRAY_COLOR] = source[Mesh.ARRAY_COLOR]
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, mesh.surface_get_material(s))
	importer.generate_lods(25.0, 60.0, [])
	return importer.get_mesh()


class Builder:
	var tools := {}
	var order: Array[String] = []
	var sources := {}
	var tints := {}
	var finish := "ladrillo"

	func _init(brick: Color, trim: Color, accent: Color) -> void:
		tints = {"MI_RedBrick": brick, "MI_RedBrick_Pale": brick.lerp(Color.WHITE, 0.35), "MI_Trim": trim,
			"MI_Trim_Green": accent, "MI_Trim_Dark": accent.darkened(0.4)}

	func add(name: String, xform: Transform3D) -> void:
		for entry: Array in IslaFachadas._piece(name):
			var mesh: Mesh = entry[0]
			for s in mesh.get_surface_count():
				var source := mesh.surface_get_material(s)
				var key := source.resource_name if source != null else "?"
				if key in IslaFachadas.HIDDEN:
					continue
				if not tools.has(key):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					tools[key] = st
					order.append(key)
					sources[key] = source
				(tools[key] as SurfaceTool).append_from(mesh, s, xform * (entry[1] as Transform3D))

	func commit() -> ArrayMesh:
		var mesh := ArrayMesh.new()
		for key in order:
			var st: SurfaceTool = tools[key]
			st.index()
			# El tinte va en el color de vértice (que en el kit traía manchas) y el material se comparte
			var raw := st.commit_to_arrays()
			# Solo los canales que se usan: los extra del kit vienen en un formato que add_surface rechaza
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			for channel: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]:
				arrays[channel] = raw[channel]
			var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var colors := PackedColorArray()
			colors.resize(count)
			colors.fill(tints.get(key, Color.WHITE))
			arrays[Mesh.ARRAY_COLOR] = colors
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_material(mesh.get_surface_count() - 1, IslaFachadas.shared_material(sources[key], finish))
		return mesh


## Fachada de un lado: `count` módulos de 2 m a lo largo de `along`, con el frente hacia `normal`.
## `pick` recibe (módulo, piso) y devuelve [pieza, módulos que ocupa].
static func _side(b: Builder, origin: Vector3, along: Vector3, normal: Vector3, count: int, floors: int, pick: Callable, y0 := 0.0) -> void:
	var basis := Basis(along, Vector3.UP, normal)
	for floor_index in floors:
		var i := 0
		while i < count:
			var choice: Array = pick.call(i, floor_index, count)
			var span: int = choice[1]
			if i + span > count:
				choice = ["Brick_Plain_3", 1]
				span = 1
			var center := origin + along * (i * 2.0 + span) + Vector3.UP * (y0 + floor_index * 3.0)
			b.add(choice[0], Transform3D(basis, center))
			i += span


## Edificio de ladrillo con planta de `w` por `d` módulos y `floors` pisos.
## style: "casa" (casa de vecindad con escalinata), "bodega" (almacén con ventanas de arco),
## "oficina" (locales abajo y oficinas arriba)
static func build(style: String, w: int, d: int, floors: int, seed_value: int, brick: Color, trim: Color, accent: Color, finish := "ladrillo") -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var b := Builder.new(brick, trim, accent)
	b.finish = finish
	var width := w * 2.0
	var depth := d * 2.0
	var raise := 1.0 if style == "casa" else 0.0
	var door := w / 2 if style == "casa" else rng.randi_range(0, w - 1)
	var uppers := ["Brick_Window_Trim_Single", "Brick_Window_Square_Single"]
	if style == "oficina":
		uppers = ["Brick_Window_Trim", "Brick_Window_Trim_Single", "Brick_RedWhite_DoubleWindow"]
	var upper: String = uppers[rng.randi() % uppers.size()]
	var front_pick := func(i: int, f: int, count: int) -> Array:
		# Oficina moderna: cortina de vidrio con marcos de metal
		if style == "vidrio":
			if f == 0:
				return ["DoorFrame_Trim", 1] if i == door else ["Metal_FirstFloor_Window", 1]
			return ["Metal_FullWindow", 1] if (i + f) % 3 != 2 else ["Metal_Window", 1]
		if f == 0:
			if style == "casa":
				return ["DoorFrame_Trim", 1] if i == door else ["Trim_Window", 1]
			if style == "bodega":
				if i % 3 == 1:
					return ["Metal_FirstFloor_Window", 1]
				return ["DoorFrame_Wooden", 1] if i == door else ["Metal_FirstFloor_Wall", 1]
			return ["DoorFrame_Trim", 1] if i == door else ["Trim_FirstFloor_Window_001", 1]
		if style == "bodega":
			if i % 2 == 0 and i + 2 <= count:
				return ["Brick_Inset_Window_Curved", 2]
			return ["Brick_Plain_3", 1]
		if upper.contains("Double") or upper == "Brick_Window_Trim":
			if upper.contains("Double") and i % 2 == 0 and i + 2 <= count:
				return [upper, 2]
			return ["Brick_Window_Trim", 1] if upper == "Brick_Window_Trim" else ["Brick_Window_Trim_Single", 1]
		return [upper, 1]
	var side_pick := func(i: int, f: int, count: int) -> Array:
		if style == "vidrio":
			if f == 0:
				return ["Metal_FirstFloor_Wall", 1]
			return ["Metal_FullWindow", 1] if i % 2 == 0 else ["Metal_Window", 1]
		if f > 0 and i % 3 == 1 and style != "casa":
			return ["Brick_Window_Square_Single", 1]
		return ["Brick_Plain_3", 1]
	var back_pick := func(i: int, f: int, count: int) -> Array:
		if style == "vidrio":
			return ["Metal_FirstFloor_Wall", 1] if f == 0 else ["Metal_Window", 1]
		if f > 0 and i % 2 == 0:
			return ["Brick_Window_Square_Single", 1]
		return ["Brick_Plain_3", 1]
	var half := width * 0.5
	# Frente, costados y fondo
	_side(b, Vector3(-half, raise, 0), Vector3.RIGHT, Vector3.BACK, w, floors, front_pick)
	_side(b, Vector3(half, raise, 0), Vector3.FORWARD, Vector3.RIGHT, d, floors, side_pick)
	_side(b, Vector3(half, raise, -depth), Vector3.LEFT, Vector3.FORWARD, w, floors, back_pick)
	_side(b, Vector3(-half, raise, -depth), Vector3.BACK, Vector3.LEFT, d, floors, side_pick)
	var top := raise + floors * 3.0
	# Basamento de cantera cuando la planta baja va sobre la escalinata
	if raise > 0.0:
		var stone := func(_i: int, _f: int, _c: int) -> Array: return ["Trim_Plain_3", 1]
		_side(b, Vector3(-half, raise - 3.0, 0), Vector3.RIGHT, Vector3.BACK, w, 1, stone)
		_side(b, Vector3(half, raise - 3.0, 0), Vector3.FORWARD, Vector3.RIGHT, d, 1, stone)
		_side(b, Vector3(half, raise - 3.0, -depth), Vector3.LEFT, Vector3.FORWARD, w, 1, stone)
		_side(b, Vector3(-half, raise - 3.0, -depth), Vector3.BACK, Vector3.LEFT, d, 1, stone)
		var step := Transform3D(Basis.IDENTITY, Vector3(-half + door * 2.0 + 1.0, 0.0, 0.0))
		b.add("Stairs_Entrance_Concrete", step)
		b.add("Stairs_Rails_Metal", step)
	# Esquinas (la oficina de vidrio va sin columnas de ladrillo)
	for corner: Vector3 in ([] if style == "vidrio" else  [Vector3(-half, 0, 0), Vector3(half, 0, 0), Vector3(half, 0, -depth), Vector3(-half, 0, -depth)]):
		for f in floors + (1 if raise > 0.0 else 0):
			b.add("Brick_Column_Small", Transform3D(Basis.IDENTITY, corner + Vector3(0, raise - (3.0 if raise > 0.0 else 0.0) + f * 3.0, 0)))
	# Remate: mansarda de pizarra en las casas, cornisa en oficinas y bodegas
	var roof_y := top
	if style == "casa" and rng.randf() < 0.65:
		var dormer := func(i: int, _f: int, _c: int) -> Array: return ["Roof_SlateCornice_Window_1" if i % 2 == 1 else "Roof_SlateCornice_Center", 1]
		_side(b, Vector3(-half, top, 0), Vector3.RIGHT, Vector3.BACK, w, 1, dormer)
		_side(b, Vector3(half, top, -depth), Vector3.LEFT, Vector3.FORWARD, w, 1, func(_i: int, _f: int, _c: int) -> Array: return ["Roof_Slate_Center", 1])
		var gable := func(_i: int, _f: int, _c: int) -> Array: return ["Brick_Plain_3", 1]
		_side(b, Vector3(half, top, 0), Vector3.FORWARD, Vector3.RIGHT, d, 1, gable)
		_side(b, Vector3(-half, top, -depth), Vector3.BACK, Vector3.LEFT, d, 1, gable)
		roof_y = top + 3.0
	else:
		var cornice := "Cornice_Brick_Center" if style == "bodega" else ("Cornice_Metal_Center" if style == "vidrio" or rng.randf() < 0.3 else "Cornice_Trim_Center")
		var rim := func(_i: int, _f: int, _c: int) -> Array: return [cornice, 1]
		_side(b, Vector3(-half, top, 0), Vector3.RIGHT, Vector3.BACK, w, 1, rim)
		_side(b, Vector3(half, top, 0), Vector3.FORWARD, Vector3.RIGHT, d, 1, rim)
		_side(b, Vector3(half, top, -depth), Vector3.LEFT, Vector3.FORWARD, w, 1, rim)
		_side(b, Vector3(-half, top, -depth), Vector3.BACK, Vector3.LEFT, d, 1, rim)
	# Azotea de impermeabilizante con equipos de aire
	var x := -half
	while x < half - 0.1:
		var z := 0.0
		while z > -depth + 0.1:
			b.add("Roof_2x2", Transform3D(Basis.IDENTITY, Vector3(x + 1.0, roof_y + 0.2 - 0.02, z - 1.0)))
			z -= 2.0
		x += 2.0
	for k in rng.randi_range(0, 3):
		b.add("Prop_ACUnit", Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(rng.randf_range(-half + 1.5, half - 1.5), roof_y, rng.randf_range(-depth + 2.0, -2.5))))
	return b.commit()
