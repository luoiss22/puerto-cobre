class_name EstadioCobre
extends Node3D

## Dos anillos de gradas con palcos entre pisos. El mismo trazo define las
## butacas, el perfil de colisión, la fachada y la cubierta tensada.
const MeshLod := preload("res://scripts/mesh_lod.gd")
const CENTER := Vector2(0, 260)
const PITCH := Vector2(46, 28)
const LINES := Vector2(42, 25)
const RING := Vector2(86, 72)

const COPPER := "c65a30"
const TEAL := "075461"
const CREAM := "fff0cf"
const STEEL := "344954"
const GLASS := "193844"
const LOAD_RANGE := 300.0
const UNLOAD_RANGE := 345.0
const ROWS := 11
const WALK := 6.42
const UPPER := 9.8
const BACK := 16.07

# Una letra por cada dos sectores de la tribuna baja, de arriba hacia abajo.
const MOSAIC := [
	[14, 17, 16, 16, 16, 17, 14],
	[14, 17, 17, 17, 17, 17, 14],
	[30, 17, 17, 30, 17, 17, 30],
	[30, 17, 17, 30, 20, 18, 17],
	[31, 16, 16, 30, 16, 16, 31],
]

var g: GeoBatch
var _base := 0.0
var _body: StaticBody3D
var _bays: Array[Bay] = []
var _interior: Node3D
var _next_bay := 0
## Cancha y gradas sencillas que se ven desde el aire mientras no se carga el interior
var _sencillo: Node3D
var _cooldown := 0.0
var _seats: Array[Transform3D] = []
var _colors: Array[Color] = []


## Cada sector interpola entre el borde de la cancha y el óvalo exterior.
## t recorre el frente del sector, d avanza desde la cancha hacia la calle.
class Bay:
	var a: Vector3
	var b: Vector3
	var c: Vector3
	var d: Vector3
	var out: Vector3

	func _init(p: Vector3, q: Vector3, r: Vector3, s: Vector3) -> void:
		a = p
		b = q
		c = r
		d = s
		out = (d - c).cross(Vector3.UP).normalized()
		if out.dot(c - a) < 0:
			out = -out

	func at(t: float, depth: float, height: float) -> Vector3:
		return a.lerp(b, t).lerp(c.lerp(d, t), depth) + Vector3.UP * height


func build(batch: GeoBatch, palms: Array[Vector3]) -> void:
	g = batch
	_base = CityGrid.ground_y(CENTER.x, CENTER.y)
	_plaza()
	_body = StaticBody3D.new()
	add_child(_body)
	for sx: float in [-1.0, 1.0]:
		_entry(sx, palms)
		for sz: float in [-1.0, 1.0]:
			_quarter(Vector2(sx, sz))
	_silueta()
	g = null


## La envolvente se dibuja con el barrio. Solo el helicóptero del jugador
## activa el interior. Dos distancias evitan recargarlo en el límite.
func _process(delta: float) -> void:
	_cooldown -= delta
	if _cooldown <= 0.0:
		_cooldown = 0.2
		_update_flight()
	if _interior != null and not _interior.visible:
		_build_slice()


func _update_flight() -> void:
	var heli: FlyableHelicopter = null
	for otro: FlyableHelicopter in get_tree().get_nodes_in_group("flyable_helis"):
		if otro.piloted:
			heli = otro
	if heli != null and heli.piloted and not heli.wrecked:
		var p := to_local(heli.global_position)
		var distance := Vector2(p.x, p.z).distance_to(CENTER)
		if _interior == null and distance < LOAD_RANGE and heli.altitude() > 4.0:
			_begin_interior()
		if distance < UNLOAD_RANGE:
			return
	if _interior == null:
		return
	# Al aterrizar, la cámara puede seguir dentro aunque el piloto ya bajó.
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var cam := to_local(camera.global_position)
		var offset := (Vector2(cam.x, cam.z) - CENTER) / Vector2(76, 60)
		if offset.length_squared() <= 1.0:
			return
	_interior.queue_free()
	_sencillo.show()
	_interior = null
	_body = null
	g = null
	_seats.clear()
	_colors.clear()


## Dos tribunas lisas con franjas de color y el césped: una malla para las gradas y otra para la cancha
func _silueta() -> void:
	_sencillo = Node3D.new()
	add_child(_sencillo)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tramos := [[0.0, 0.0, 0.0, 1.25, "706f68"], [0.0, 0.15, 1.25, 2.9, COPPER], [0.15, 0.31, 2.9, 4.7, "e6dcc4"], [0.31, 0.46, 4.7, WALK, COPPER],
		[0.46, 0.57, WALK, WALK, "b3ae9f"], [0.57, 0.57, WALK, UPPER, GLASS], [0.57, 0.78, UPPER, 12.9, TEAL], [0.78, 1.0, 12.9, BACK, "2f7f86"]]
	for bay in _bays:
		for item: Array in tramos:
			st.set_color(Color(item[4]))
			var cara: Vector3 = (Vector3.UP - bay.out).normalized()
			CityTerrain.quad(st, bay.at(0.0, item[0], item[2]), bay.at(1.0, item[0], item[2]), bay.at(1.0, item[1], item[3]), bay.at(0.0, item[1], item[3]), cara)
	var gradas := MeshInstance3D.new()
	gradas.mesh = st.commit()
	var mate := StandardMaterial3D.new()
	mate.vertex_color_use_as_albedo = true
	mate.vertex_color_is_srgb = true
	mate.cull_mode = BaseMaterial3D.CULL_DISABLED
	mate.roughness = 0.95
	gradas.material_override = mate
	gradas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gradas.visibility_range_end = 900.0
	_sencillo.add_child(gradas)
	var plano := PlaneMesh.new()
	plano.size = (PITCH + Vector2(4, 4)) * 2.0
	var cesped := MeshInstance3D.new()
	cesped.mesh = plano
	cesped.position = _v3(CENTER, 0.32)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/pitch.gdshader")
	cesped.material_override = material
	cesped.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cesped.visibility_range_end = 900.0
	_sencillo.add_child(cesped)


func _begin_interior() -> void:
	_interior = Node3D.new()
	_interior.name = "InteriorEstadio"
	_interior.hide()
	add_child(_interior)
	_body = StaticBody3D.new()
	_interior.add_child(_body)
	g = GeoBatch.new()
	_next_bay = 0
	# La explanada ya es plana. Un solo rectángulo basta para el shader de césped.
	var field := PlaneMesh.new()
	field.size = (PITCH + Vector2(4, 4)) * 2.0
	var grass := MeshInstance3D.new()
	grass.mesh = field
	grass.position = _v3(CENTER, 0.075)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/pitch.gdshader")
	grass.material_override = material
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_interior.add_child(grass)


func _build_slice() -> void:
	# Reparte el graderío en varios fotogramas durante la aproximación.
	if _next_bay < _bays.size():
		var limit := mini(_next_bay + 4, _bays.size())
		while _next_bay < limit:
			var bay := _bays[_next_bay]
			_bowl(bay, is_equal_approx(bay.a.z, bay.b.z))
			_next_bay += 1
		return
	if _next_bay == _bays.size():
		_seat_mesh(_interior)
		_seats.clear()
		_colors.clear()
		_next_bay += 1
		return
	if _next_bay == _bays.size() + 1:
		_pitch_furniture()
		_next_bay += 1
		return
	_scoreboard(-1.0)
	_scoreboard(1.0)
	g.commit(_interior, 0.0, false)
	g = null
	_interior.show()
	_sencillo.hide()


func _v3(p: Vector2, lift := 0.0) -> Vector3:
	return Vector3(p.x, _base + lift, p.y)


func _quarter(signs: Vector2) -> void:
	# Centros distintos para redondear más la fachada y librar el anillo vial.
	var inner := PackedVector2Array()
	var outer := PackedVector2Array()
	for i in 2:
		inner.append(Vector2(50, i * 8))
		outer.append(Vector2(68, i * 3.5))
	for i in 9:
		var radial := Vector2.from_angle(i * PI / 16.0)
		inner.append(Vector2(35, 16) + radial * 15.0)
		outer.append(Vector2(25, 7) + radial * Vector2(43, 44))
	for i in range(4, -1, -1):
		inner.append(Vector2(i * 7, 31))
		outer.append(Vector2(i * 5, 51))
	for i in inner.size() - 1:
		var bay := Bay.new(_v3(CENTER + inner[i] * signs), _v3(CENTER + inner[i + 1] * signs),
			_v3(CENTER + outer[i] * signs), _v3(CENTER + outer[i + 1] * signs))
		_bays.append(bay)
		_shell(bay)
		_canopy(bay, i, signs.x * signs.y < 0.0)


# --- Explanada --------------------------------------------------------------------------

## Explanada de concreto en óvalo, dentro del anillo vial, con una franja de
## adoquín rojizo junto a las tribunas. La cancha se dibuja encima.
func _plaza() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 4
	var segments := 64
	var outer := RING - Vector2(9.5, 9.5)
	for r in rings:
		for s in segments:
			var a0 := TAU * s / segments
			var a1 := TAU * (s + 1) / segments
			var f0 := float(r) / rings
			var f1 := float(r + 1) / rings
			var pts := []
			for pair: Array in [[f0, a0], [f0, a1], [f1, a1], [f1, a0]]:
				var p := CENTER + Vector2(cos(pair[1]) * outer.x, sin(pair[1]) * outer.y) * float(pair[0])
				pts.append(Vector3(p.x, CityGrid.ground_y(p.x, p.y) + 0.05, p.y))
			var color := Color("c4c1b8") if r < rings - 1 else Color("9c948a")
			st.set_color(color)
			CityTerrain.quad(st, pts[0], pts[1], pts[2], pts[3], Vector3.UP)
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.95
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


# --- Graderío -------------------------------------------------------------

func _wall(bay: Bay, depth: float, low: float, high: float, facing: Vector3, key: String) -> void:
	g.quad(bay.at(0, depth, low), bay.at(1, depth, low), bay.at(1, depth, high),
		bay.at(0, depth, high), facing, key)


func _deck(bay: Bay, start: float, finish: float, height: float, face: Vector3, key: String) -> void:
	g.quad(bay.at(0, start, height), bay.at(1, start, height), bay.at(1, finish, height),
		bay.at(0, finish, height), face, key)


func _bowl(bay: Bay, lettering: bool) -> void:
	var stone := g.material(Color("b3ae9f"))
	var concrete := g.material(Color("706f68"))
	var trim := g.material(Color(COPPER))
	_wall(bay, 0, -0.2, 1.25, -bay.out, concrete)
	_wall(bay, -0.002, 0.95, 1.25, -bay.out, trim)
	_tier(bay, 0.0, 0.46, 1.25, WALK, lettering)
	_deck(bay, 0.46, 0.57, WALK, Vector3.UP, stone)
	_solid(bay, 0.46, 0.57, WALK, WALK, -0.2)
	# Palcos con cristal continuo, montantes y cinta de luz bajo el voladizo.
	_wall(bay, 0.57, WALK, WALK + 0.8, -bay.out, trim)
	_wall(bay, 0.57, WALK + 0.8, UPPER - 0.52, -bay.out, g.material(Color(GLASS), 0.24, 0.4))
	_wall(bay, 0.57, UPPER - 0.52, UPPER, -bay.out, g.material(Color(STEEL)))
	_wall(bay, 0.566, UPPER - 0.25, UPPER - 0.14, -bay.out, _light())
	for t: float in [0.0, 0.5]:
		_beam(bay.at(t, 0.568, WALK + 0.8), bay.at(t, 0.568, UPPER - 0.52), 0.14, stone)
	_tier(bay, 0.57, 1.0, UPPER, BACK, false)
	_wall(bay, 1.0, BACK, BACK + 1.3, -bay.out, g.material(Color(TEAL)))
	_solid(bay, 0.985, 1.0, BACK + 1.3, BACK + 1.3, BACK - 0.5)


func _tier(bay: Bay, start: float, finish: float, low: float, high: float, lettering: bool) -> void:
	var tread := g.material(Color("9b9b91"))
	var riser := g.material(Color("555d5c"))
	var upper := low == UPPER
	for row in ROWS:
		var d0 := lerpf(start, finish, float(row) / ROWS)
		var d1 := lerpf(start, finish, float(row + 1) / ROWS)
		var y := lerpf(low, high, float(row) / ROWS)
		_deck(bay, d0, d1, y, Vector3.UP, tread)
		_wall(bay, d1, y, y + (high - low) / ROWS, -bay.out, riser)
		var depth := lerpf(d0, d1, 0.52)
		var left := bay.at(0, depth, y)
		var right := bay.at(1, depth, y)
		var width := left.distance_to(right)
		var seats := maxi(1, floori((width - 0.92) / 0.52))
		var basis := Basis.looking_at(-bay.out, Vector3.UP)
		for j in seats:
			var pos := left.lerp(right, 0.5 + (j - (seats - 1) * 0.5) * 0.52 / width)
			_seats.append(Transform3D(basis, pos))
			var color := Color("ec7438") if upper else Color("09717a")
			if upper and row in [2, 3]:
				color = Color(TEAL)
			elif lettering and row >= 2 and row <= 8:
				var u := 2.5 * (1.0 - bay.out.z * (pos.x - CENTER.x) / lerpf(35, 25, depth))
				var column := floori(fposmod(u, 1.0) * 7) - 1
				var bits: int = MOSAIC[clampi(floori(u), 0, 4)][8 - row]
				if column >= 0 and column < 5 and (bits & (16 >> column)) != 0:
					color = Color(CREAM)
			elif not upper and row == 0:
				color = Color(COPPER)
			_colors.append(color)
	_solid(bay, start, finish, low, high, -0.2)


## Una sola malla instanciada para todas las butacas. El respaldo se inclina
## hacia el escalón superior y deja ver la separación entre asientos.
func _seat_mesh(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var l := Vector3(-0.23, 0.27, 0.12)
	var r := Vector3(0.23, 0.27, 0.12)
	CityTerrain.quad(st, l, r, r + Vector3.FORWARD * 0.37, l + Vector3.FORWARD * 0.37, Vector3.UP)
	CityTerrain.quad(st, l, r, Vector3(0.21, 0.71, 0.21), Vector3(-0.21, 0.71, 0.21), Vector3.FORWARD)
	CityTerrain.quad(st, l, r, Vector3(0.16, 0, 0.1), Vector3(-0.16, 0, 0.1), Vector3.FORWARD)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var seats := MeshLod.batch(st.commit(), _seats, Transform3D.IDENTITY, _colors)
	seats.material_override = material
	seats.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(seats)


## La rampa ocupa el trapecio de cada sector.
func _solid(bay: Bay, start: float, finish: float, low: float, high: float, bottom: float) -> void:
	var points := PackedVector3Array()
	for t: float in [0, 1]:
		points.append(bay.at(t, start, bottom) - bay.a)
		points.append(bay.at(t, finish, bottom) - bay.a)
		points.append(bay.at(t, start, low) - bay.a)
		points.append(bay.at(t, finish, high) - bay.a)
	_hull(points, bay.a)


func _hull(points: PackedVector3Array, center: Vector3) -> void:
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	var collision := CollisionShape3D.new()
	collision.shape = hull
	collision.position = center
	_body.add_child(collision)


func _light() -> String:
	return g.material(Color(CREAM), 0.3, 0.0, 1.0)


# --- Fachada y cubierta -------------------------------------------------------------

func _eave(p: Vector3) -> float:
	# La cubierta sube sobre las tribunas largas y baja detrás de las porterías.
	return 22.0 + 6.5 * (1.0 - pow((p.x - CENTER.x) / 68.0, 2.0))


func _shell(bay: Bay) -> void:
	var glass := g.material(Color(GLASS), 0.25, 0.4)
	var metal := g.material(Color("e58243"), 0.45, 0.5)
	var dark := g.material(Color(STEEL))
	var top_a := bay.c + Vector3.UP * _eave(bay.c)
	var top_b := bay.d + Vector3.UP * _eave(bay.d)
	_wall(bay, 1, -0.3, 5.95, bay.out, dark)
	_wall(bay, 1.002, 0.45, 4.35, bay.out, glass)
	for t: float in [0.0, 0.5]:
		_beam(bay.at(t, 1.01, 0), bay.at(t, 1.01, 5.95), 0.28, dark)
	_deck(bay, 1, 1.065, 4.4, Vector3.DOWN, dark)
	_deck(bay, 1, 1.065, 4.4, Vector3.UP, metal)
	_wall(bay, 1.065, 4.34, 4.52, bay.out, metal)
	_wall(bay, 1, 5.95, 6.95, bay.out, dark)
	_wall(bay, 1.004, 6.65, 6.85, bay.out, _light())
	g.quad(bay.at(0, 1, 6.95), bay.at(1, 1, 6.95), top_b, top_a, bay.out, glass)
	g.quad(bay.at(0, 1, BACK + 1.3), bay.at(1, 1, BACK + 1.3), top_b, top_a, -bay.out, dark)
	# Escamas de cobre plegadas sobre la fachada de vidrio. La franja de
	# cristal superior sigue la onda del techo.
	for i in 3:
		var t := i / 3.0
		var bottom := bay.at(t, 1.012, 7.05)
		var tip := top_a.lerp(top_b, t + 0.09) + bay.out * 0.4 - Vector3.UP * 2.1
		var width := (bay.d - bay.c) * 0.24
		var ridge := width * 0.5 + bay.out * 0.74
		g.quad(bottom, bottom + ridge, tip + ridge, tip, bay.out, metal)
		g.quad(bottom + ridge, bottom + width, tip + width, tip + ridge, bay.out, g.material(Color("a33d22")))
	_beam(top_a, top_b, 0.55, dark)
	_beam(top_a + bay.out * 0.25 - Vector3.UP * 0.42, top_b + bay.out * 0.25 - Vector3.UP * 0.42, 0.18, _light())


func _canopy(bay: Bay, index: int, reverse: bool) -> void:
	var ivory := g.material(Color("f4eedc"))
	var steel := g.material(Color(STEEL), 0.4, 0.5)
	var edge := g.material(Color(TEAL))
	var ha := _eave(bay.c)
	var hb := _eave(bay.d)
	_solid(bay, 0.96, 1.0, minf(ha, hb), minf(ha, hb), -0.4)
	var a := bay.at(0, 1.09, ha)
	var b := bay.at(1, 1.09, hb)
	var c := bay.at(1, 0.38, hb + 1.1)
	var d := bay.at(0, 0.38, ha + 1.1)
	var points := PackedVector3Array()
	for p: Vector3 in [a, b, c, d]:
		points.append(p - a + Vector3.UP * 0.45)
		points.append(p - a - Vector3.UP * 0.85)
	_hull(points, a)
	var fold := (a + b) * 0.5 + Vector3.UP * 0.95
	var lip := (c + d) * 0.5 + Vector3.UP * 0.45
	g.quad(a, fold, lip, d, Vector3.UP, ivory)
	g.quad(fold, b, c, lip, Vector3.UP, g.material(Color("d6cebb")))
	g.quad(a, b, c, d, Vector3.DOWN, g.material(Color("aaa99e")))
	g.quad(a, fold, b, (a + b) * 0.5, bay.out, ivory)
	g.quad(d, lip, c, (d + c) * 0.5, -bay.out, ivory)
	g.quad(a, b, b + Vector3.DOWN * 0.75, a + Vector3.DOWN * 0.75, bay.out, edge)
	g.quad(d, c, c + Vector3.DOWN * 1.2, d + Vector3.DOWN * 1.2, -bay.out, edge)
	_beam(d + Vector3.DOWN * 1.18, c + Vector3.DOWN * 1.18, 0.17, _light())
	# Baterías de reflectores orientadas hacia el césped.
	var mid := (d + c) * 0.5
	var lights := Transform3D(Basis.looking_at(bay.out + Vector3.UP * 0.45, Vector3.UP), mid + Vector3.DOWN * 1.65)
	g.box(Vector3(2.55, 0.86, 0.35), lights, steel)
	for col in 4:
		g.box(Vector3(0.49, 0.59, 0.08), lights.translated_local(Vector3((col - 1.5) * 0.61, 0, 0.2)), _light())
	# Una armadura radial por sector y mástiles alternos con dos tirantes.
	if reverse:
		a = b
		d = c
		ha = hb
	var t := 1.0 if reverse else 0.0
	var heel := bay.at(t, 1, ha - 1.65)
	_beam(heel, d + Vector3.DOWN * 0.72, 0.32, steel)
	_beam(heel, a, 0.25, steel)
	if index % 2 == 1:
		var mast := bay.at(t, 1.05, ha + 5.4)
		_beam(bay.at(t, 1.015, 7), mast, 0.54, ivory)
		_beam(mast, d, 0.13, steel)
		_beam(mast, a.lerp(d, 0.53) + Vector3.UP * 0.12, 0.14, steel)
		_beam(mast, mast + Vector3.UP * 0.45, 0.33, _light())


## Marquesina de la entrada principal, escudo y puertas de cristal cerradas.
func _entry(side: float, palms: Array[Vector3]) -> void:
	var front := Transform3D(Basis(Vector3.UP, 0 if side > 0 else PI), _v3(CENTER + Vector2(0, 51 * side)))
	var steel := g.material(Color(STEEL), 0.45, 0.45)
	var copper := g.material(Color(COPPER))
	var frame := g.material(Color("e5d9ba"))
	var dark := g.material(Color("092e3b"))
	var glass := g.material(Color("276171"), 0.25, 0.45)
	g.box(Vector3(36, 0.65, 5.8), front.translated_local(Vector3(0, 5.1, 2.7)), steel)
	g.box(Vector3(36, 0.16, 0.12), front.translated_local(Vector3(0, 5, 5.65)), _light())
	g.box(Vector3(34, 6, 1.55), front.translated_local(Vector3(0, 12.5, 1.35)), dark)
	g.box(Vector3(34, 0.22, 1.65), front.translated_local(Vector3(0, 9.5, 1.35)), copper)
	g.text("ESTADIO COBRE", 3.2, 0.18, front.translated_local(Vector3(2.8, 12.5, 2.28)), _light())
	_crest(front.translated_local(Vector3(-13, 12.5, 2.24)))
	for i in range(-3, 4):
		var door := front.translated_local(Vector3(5 * i, 0, 0.35))
		g.box(Vector3(4.7, 3.8, 0.3), door.translated_local(Vector3(0, 1.9, 0)), glass, true)
		g.box(Vector3(4.7, 0.66, 0.4), door.translated_local(Vector3(0, 4.05, 0)), dark)
		g.text("PUERTA %02d" % (i + (4 if side > 0 else 11)), 0.52, 0.03, door.translated_local(Vector3(0, 4.05, 0.23)), _light())
		for x: float in [-2.27, 0, 2.27]:
			g.box(Vector3(0.13, 3.8, 0.2), door.translated_local(Vector3(x, 1.9, 0.18)), frame)
		g.box(Vector3(4.6, 0.13, 0.06), door.translated_local(Vector3(0, 1.25, 0.24)), copper)
	for x: float in [-16, -8, 8, 16]:
		var foot := front * Vector3(x, 0, 3.6)
		for spread: float in [-1.6, 1.6]:
			_beam(foot, front * Vector3(x + spread, 4.9, 3.6), 0.38, frame)
		g.cyl(0.46, 0.6, 0.95, Transform3D(Basis.IDENTITY, foot + Vector3.UP * 0.47), steel, 8, true)
	for x: float in [-26, -20, 20, 26]:
		palms.append(front * Vector3(x, 0.04 - _base, 4.4))
	# Las cabeceras repiten el escudo, visible al llegar por la avenida.
	var end := Transform3D(Basis(Vector3.UP, side * PI * 0.5), _v3(CENTER + Vector2(68 * side, 0), 13.5))
	_crest(end.translated_local(Vector3(0, 0, 1.6)).scaled_local(Vector3.ONE * 2.2))


func _crest(face: Transform3D) -> void:
	var dark := g.material(Color(TEAL))
	for i in 2:
		var size := 1.0 - i * 0.12
		var pts := PackedVector3Array()
		var shape := PackedVector2Array([Vector2(-2, 2), Vector2(2, 2), Vector2(1.7, -1), Vector2(0, -2.4), Vector2(-1.7, -1)])
		for p in shape:
			pts.append(face * Vector3(p.x * size, p.y * size, i * 0.04))
		g.polygon(pts, shape, face.basis.z, _light() if i == 0 else dark)
	g.text("PC", 2.0, 0.05, face.translated_local(Vector3(0, 0.32, 0.12)), _light())
	for s: float in [-1, 1]:
		_beam(face * Vector3(0, -1.48, 0.12), face * Vector3(1.12 * s, -0.76, 0.12), 0.23, g.material(Color(COPPER)))


func _scoreboard(side: float) -> void:
	var face := Transform3D(Basis(Vector3.UP, -side * PI * 0.5), _v3(CENTER + Vector2(57 * side, 0), 17))
	var steel := g.material(Color(STEEL))
	for x: float in [-6, 6]:
		g.box(Vector3(0.28, 5.3, 0.28), face.translated_local(Vector3(x, 3.65, -0.45)), steel)
	g.box(Vector3(16, 6.4, 0.72), face, steel)
	g.box(Vector3(15.5, 5.9, 0.1), face.translated_local(Vector3(0, 0, 0.4)), g.material(Color("071b26")))
	g.box(Vector3(15.5, 0.26, 0.14), face.translated_local(Vector3(0, 2.8, 0.4)), g.material(Color(COPPER)))
	g.text("COBRE    2 - 1    BAHÍA", 1.26, 0.04, face.translated_local(Vector3(0, 0.62, 0.5)), _light())
	g.text("78:24", 1.15, 0.04, face.translated_local(Vector3(0, -1.4, 0.5)), _light())


func _beam(a: Vector3, b: Vector3, thick: float, key: String) -> void:
	var along := b - a
	var basis := Basis.looking_at(along.normalized(), Vector3.UP if absf(along.normalized().y) < 0.95 else Vector3.FORWARD)
	g.box(Vector3(thick, thick, along.length()), Transform3D(basis, (a + b) * 0.5), key)


# --- Cancha ------------------------------------------------------------------------------

## Porterías con red, bancas de suplentes, banderines y vallas de publicidad
func _pitch_furniture() -> void:
	var white := g.material(Color("fbf8ec"))
	var net := g.material(Color("d9d9d0"), 0.9)
	for end: float in [-1.0, 1.0]:
		var goal := Transform3D(Basis(Vector3.UP, PI * 0.5 * (1.0 - end)), _v3(CENTER + Vector2(LINES.x * end, 0)))
		for post: float in [-3.66, 3.66]:
			g.cyl(0.07, 0.07, 2.44, goal.translated_local(Vector3(0, 1.22, post)), white, 8, true)
		g.box(Vector3(0.14, 0.14, 7.46), goal.translated_local(Vector3(0, 2.44, 0)), white)
		# Red: dos costados, techo inclinado y fondo
		for post: float in [-3.66, 3.66]:
			g.box(Vector3(2.0, 2.44, 0.02), goal.translated_local(Vector3(1.0, 1.22, post)), net)
		g.box(Vector3(0.02, 2.0, 7.32), goal.translated_local(Vector3(2.0, 1.0, 0)), net, true)
		g.box(Vector3(2.0, 0.02, 7.32), goal.translated_local(Vector3(1.0, 2.2, 0)), net)
		for corner: float in [-1.0, 1.0]:
			var flag := _v3(CENTER + Vector2(LINES.x * end, LINES.y * corner))
			g.cyl(0.03, 0.03, 1.5, Transform3D(Basis.IDENTITY, flag + Vector3.UP * 0.75), white, 6)
			g.box(Vector3(0.02, 0.35, 0.45), Transform3D(Basis.IDENTITY, flag + Vector3(0, 1.32, 0.22)), g.material(Color(COPPER)))
	# Bancas techadas de los dos equipos frente a la tribuna principal
	for x: float in [-10.0, 10.0]:
		var bench := Transform3D(Basis.IDENTITY, _v3(CENTER + Vector2(x, -(PITCH.y + 1.4))))
		g.box(Vector3(7.0, 0.1, 1.6), bench.translated_local(Vector3(0, 2.0, 0)), g.material(Color("cfe3e8"), 0.2, 0.3))
		g.box(Vector3(7.0, 2.0, 0.1), bench.translated_local(Vector3(0, 1.0, -0.8)), g.material(Color(TEAL)), true)
		g.box(Vector3(6.6, 0.45, 0.5), bench.translated_local(Vector3(0, 0.22, -0.45)), g.material(Color(COPPER)), true)
	# Vallas de publicidad alrededor de la cancha, con huecos frente a las bancas
	var ads := ["REFRESCOS LA BAHÍA", "PESCADOS DON CHUY", "TALLER EL COBRE", "RADIO PUERTO 98.1", "MUEBLES LA LOMA", "FARMACIA DEL MAR"]
	var colors := ["c8423a", "1d6c75", "e3a13a", "2d4f8a", "6b8a3a", "b9532d"]
	var n := 0
	for side: float in [-1.0, 1.0]:
		for i in 9:
			var x := -40.0 + i * 10.0
			if side < 0.0 and absf(x) < 15.0:
				continue
			_ad(Transform3D(Basis(Vector3.UP, 0.0 if side < 0.0 else PI), _v3(CENTER + Vector2(x, side * (PITCH.y + 1.6)))), ads[n % ads.size()], colors[n % colors.size()])
			n += 1
	for end: float in [-1.0, 1.0]:
		for z: float in [-15.0, 15.0]:
			_ad(Transform3D(Basis(Vector3.UP, -PI * 0.5 * end), _v3(CENTER + Vector2(end * (PITCH.x + 2.2), z))), ads[n % ads.size()], colors[n % colors.size()])
			n += 1


func _ad(where: Transform3D, text: String, color: String) -> void:
	g.box(Vector3(9.6, 0.95, 0.25), where.translated_local(Vector3(0, 0.5, 0)), g.material(Color(color)), true)
	g.text(text, 0.62, 0.02, where.translated_local(Vector3(0, 0.52, 0.14)), g.material(Color("fff7e6")))
	g.text(text, 0.62, 0.02, where.translated_local(Vector3(0, 0.52, -0.14)).rotated_local(Vector3.UP, PI), g.material(Color("fff7e6")))
