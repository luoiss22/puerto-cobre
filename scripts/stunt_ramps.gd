extends Node3D
## Rampas de salto en la franja de arena que rodea la ciudad.
## Cada una es una cuña con colisión convexa en el grupo "stunt_ramps";
## los coches que suben por ella conservan la velocidad vertical al salir.

const LENGTH := 9.0
const HEIGHT := 2.6
const WIDTH := 5.2
const STRIPES := 6
const YELLOW := Color("f2c230")
const DARK := Color("2e2c2a")
const CONCRETE := Color("8f8a80")

var _material := StandardMaterial3D.new()


## Inicio de cada rampa y hacia dónde se sale volando; todas van a lo largo de la franja
static func spots() -> Array:
	var strip := CityGrid.half_extent() + 24.0
	var pitch := CityGrid.PITCH
	return [
		[Vector3(pitch * 1.5 - 14.0, 0.0, strip), Vector3.RIGHT],
		[Vector3(-pitch * 1.5 + 14.0, 0.0, -strip), Vector3.LEFT],
		[Vector3(-strip, 0.0, pitch * 0.5 - 14.0), Vector3.BACK],
		# La del oriente pasó al muelle de carga cuando ahí se hizo el malecón
		[Vector3(342.0, 0.0, -461.0), Vector3.RIGHT] if Costa.activa() else [Vector3(strip - 6.0, 0.0, -pitch * 1.5 + 14.0), Vector3.FORWARD],
		# Dos en el fondo del Dren del Cobre, una por sentido
		[Vector3(226.0, 0.0, -282.6), Vector3.RIGHT],
		[Vector3(298.0, 0.0, -294.6), Vector3.LEFT],
	]


func build() -> void:
	if not Ajustes.valor("mapa", "rampas"):
		return
	_material.vertex_color_use_as_albedo = true
	_material.roughness = 0.85
	var mesh := _wedge_mesh()
	var shape := ConvexPolygonShape3D.new()
	var w := WIDTH * 0.5
	shape.points = PackedVector3Array([
		Vector3(-w, 0.0, 0.0), Vector3(w, 0.0, 0.0), Vector3(w, 0.0, -LENGTH),
		Vector3(-w, 0.0, -LENGTH), Vector3(-w, HEIGHT, -LENGTH), Vector3(w, HEIGHT, -LENGTH),
	])
	for spot: Array in spots():
		var start: Vector3 = spot[0]
		var direction: Vector3 = spot[1]
		var ramp := StaticBody3D.new()
		ramp.collision_layer = 1
		ramp.collision_mask = 0
		ramp.add_to_group("stunt_ramps")
		# La entrada queda a ras del suelo; el resto de la cuña sigue la pendiente
		var middle := start + direction * LENGTH * 0.5
		var slope := Basis(Quaternion(Vector3.UP, CityTerrain.normal_at(middle.x, middle.z)))
		ramp.transform = Transform3D(slope * Basis.looking_at(direction, Vector3.UP), CityGrid.lift(start) + Vector3.DOWN * 0.03)
		var collider := CollisionShape3D.new()
		collider.shape = shape
		ramp.add_child(collider)
		var visual := MeshInstance3D.new()
		visual.mesh = mesh
		visual.material_override = _material
		visual.visibility_range_end = 160.0
		ramp.add_child(visual)
		var sign := Label3D.new()
		sign.text = "SALTO"
		sign.font = preload("res://assets/fonts/barlow-condensed.ttf")
		sign.font_size = 64
		sign.pixel_size = 0.02
		sign.modulate = YELLOW
		sign.outline_size = 8
		sign.outline_modulate = DARK
		sign.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sign.visibility_range_end = 120.0
		sign.position = Vector3(0.0, HEIGHT + 2.2, -LENGTH)
		ramp.add_child(sign)
		add_child(ramp)


func _wedge_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := WIDTH * 0.5
	# Rampa en franjas amarillas y oscuras, como las de obra
	for index in STRIPES:
		var near := -LENGTH * float(index) / STRIPES
		var far := -LENGTH * float(index + 1) / STRIPES
		var low := HEIGHT * float(index) / STRIPES
		var high := HEIGHT * float(index + 1) / STRIPES
		var color := YELLOW if index % 2 == 0 else DARK
		_quad(st, Vector3(-w, low, near), Vector3(-w, high, far), Vector3(w, high, far), Vector3(w, low, near), color)
	_quad(st, Vector3(-w, 0.0, -LENGTH), Vector3(w, 0.0, -LENGTH), Vector3(w, HEIGHT, -LENGTH), Vector3(-w, HEIGHT, -LENGTH), CONCRETE.darkened(0.15))
	_triangle(st, Vector3(-w, 0.0, 0.0), Vector3(-w, 0.0, -LENGTH), Vector3(-w, HEIGHT, -LENGTH), CONCRETE)
	_triangle(st, Vector3(w, 0.0, 0.0), Vector3(w, HEIGHT, -LENGTH), Vector3(w, 0.0, -LENGTH), CONCRETE)
	return st.commit()


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_triangle(st, a, b, c, color)
	_triangle(st, a, c, d, color)


func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	st.set_color(color)
	st.set_normal((c - a).cross(b - a).normalized())
	for vertex: Vector3 in [a, b, c]:
		st.add_vertex(vertex)
