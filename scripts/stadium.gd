class_name EstadioCobre
extends RefCounted

## Estadio Cobre: cuatro tribunas escalonadas alrededor de la cancha, la principal
## con dos pisos y techo volado, accesos por las esquinas con taquillas y puestos,
## torres de luz, marcador y una explanada que llega hasta el anillo vial.
##
## Las gradas se barren a lo largo de un perfil escalonado (peldaño, contrahuella y
## una fila de respaldos por grada) y se pintan por sectores con pasillos entre ellos.
## Todo va en una sola GeoBatch; las colisiones son cajas: el muro frontal, una rampa
## por piso, la fachada y los costados.

const CENTER := Vector2(0, 260)
## Media cancha (largo, ancho) en metros
const PITCH := Vector2(46, 28)
## Media cancha marcada con cal (shaders/pitch.gdshader): ahí van porterías y banderines
const LINES := Vector2(42, 25)
## Media anchura del anillo vial y su banqueta: la explanada llega hasta aquí
const RING := Vector2(86, 72)

const CONCRETE := "a59f95"
const CONCRETE_DARK := "6f6b65"
const FACADE := "d9d2c3"
const COPPER := "b9532d"
const TEAL := "1d6c75"
const CREAM := "efe6cf"
const STEEL := "5d6870"

var g: GeoBatch
var _base := 0.0
var _kits := KitBatch.new()
var _palms: Array[Vector3]


func build(parent: Node3D, batch: GeoBatch, palms: Array[Vector3]) -> void:
	g = batch
	_palms = palms
	_base = CityGrid.ground_y(CENTER.x, CENTER.y)
	_plaza(parent)
	_pitch_furniture()
	# Tribuna principal al norte, de dos pisos y con techo; la de enfrente con techo;
	# las cabeceras abiertas, la del oriente con el marcador encima.
	_stand(CENTER + Vector2(0, -(PITCH.y + 3.0)), Vector2(0, -1), 40.0,
		[[14, 0.42, 0.8], [8, 0.5, 0.85]], true, "TRIBUNA COBRE")
	_stand(CENTER + Vector2(0, PITCH.y + 3.0), Vector2(0, 1), 40.0, [[16, 0.42, 0.8]], true, "TRIBUNA DEL PUERTO")
	_stand(CENTER + Vector2(PITCH.x + 4.0, 0), Vector2(1, 0), 24.0, [[14, 0.42, 0.8]], false, "CABECERA ORIENTE")
	_stand(CENTER + Vector2(-(PITCH.x + 4.0), 0), Vector2(-1, 0), 24.0, [[14, 0.42, 0.8]], false, "CABECERA PONIENTE")
	_scoreboard(CENTER + Vector2(PITCH.x + 4.0 + 12.0, 0))
	for corner: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		_corner(corner)
	_kits.commit(parent, 110.0, 220.0)


func _y(p: Vector2, lift := 0.0) -> float:
	return _base + lift


func _v3(p: Vector2, lift := 0.0) -> Vector3:
	return Vector3(p.x, _base + lift, p.y)


# --- Explanada --------------------------------------------------------------------------

## Explanada de concreto en óvalo, dentro del anillo vial, con una franja de
## adoquín rojizo junto a las tribunas. La cancha se dibuja encima.
func _plaza(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 10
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
			var color := Color("c4c1b8") if r < rings - 2 else Color("9c948a")
			st.set_color(color)
			CityTerrain.quad(st, pts[0], pts[1], pts[2], pts[3], Vector3.UP)
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.95
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)


# --- Tribunas ---------------------------------------------------------------------------

## `inner` es el centro del muro frontal; `out` apunta de la cancha hacia afuera.
## Cada piso es [filas, contrahuella, huella]. Entre dos pisos queda un pasillo con palcos.
func _stand(inner: Vector2, out: Vector2, half: float, tiers: Array, roof: bool, title: String) -> void:
	var side := Vector2(-out.y, out.x)
	var at := func(u: float, w: float, v: float) -> Vector3:
		var p := inner + out * u + side * w
		return Vector3(p.x, _base + v, p.y)
	var up := Vector3.UP
	var toward_pitch := Vector3(-out.x, 0, -out.y)
	var outward := Vector3(out.x, 0, out.y)
	var concrete := g.material(Color(CONCRETE))
	var dark := g.material(Color(CONCRETE_DARK))
	# Perfil de la tribuna: pares (u, v) del muro frontal a lo alto de la grada
	var profile := PackedVector2Array([Vector2(0, -0.2), Vector2(0, 1.3)])
	var u := 0.0
	var v := 1.3
	var ramps := []  # [u0, v0, u1, v1] de cada piso, para la colisión
	var rows := []  # [u inicio, u fin, v, piso, fila] de cada huella
	for t in tiers.size():
		var tier: Array = tiers[t]
		if t > 0:
			# Pasillo de circulación y franja de palcos con ventanales
			profile.append(Vector2(u + 3.2, v))
			_band(at, u + 3.2, half, v, 2.4, toward_pitch)
			u += 3.2
			v += 2.4
			profile.append(Vector2(u, v))
		var start := Vector2(u, v)
		for r in int(tier[0]):
			var tread: float = tier[2]
			var rise: float = tier[1]
			rows.append([u, u + tread, v, t, r])
			u += tread
			profile.append(Vector2(u, v))
			v += rise
			profile.append(Vector2(u, v))
		ramps.append([start.x, start.y, u, v])
	# Pretil trasero y fachada hasta abajo del terreno
	profile.append(Vector2(u, v + 1.1))
	profile.append(Vector2(u + 0.5, v + 1.1))
	profile.append(Vector2(u + 0.5, -6.0))
	var back := u + 0.5
	var top := v + 1.1
	# Superficies barridas del perfil: concreto en peldaños y contrahuellas
	for i in range(1, profile.size()):
		var a := profile[i - 1]
		var b := profile[i]
		var p0: Vector3 = at.call(a.x, -half, a.y)
		var p1: Vector3 = at.call(a.x, half, a.y)
		var p2: Vector3 = at.call(b.x, half, b.y)
		var p3: Vector3 = at.call(b.x, -half, b.y)
		var facing := up if absf(a.y - b.y) < 0.001 else toward_pitch
		if i == profile.size() - 1:
			facing = outward
		var key := dark if i == profile.size() - 1 else concrete
		if i == profile.size() - 1:
			key = g.material(Color(FACADE))
		g.quad(p0, p1, p2, p3, facing, key)
	# Butacas: un respaldo por fila, pintado por sectores, con pasillos de escalera
	var sector := 7.6
	var aisle := 1.2
	var count := maxi(1, roundi(half * 2.0 / (sector + aisle)))
	var width := half * 2.0 / count
	for row: Array in rows:
		var u0: float = row[0]
		var u1: float = row[1]
		var seat_v: float = row[2]
		var tier_index: int = row[3]
		var row_index: int = row[4]
		for k in count:
			var w0 := -half + k * width + aisle * 0.5
			var w1 := -half + (k + 1) * width - aisle * 0.5
			var color := _seat_color(title, tier_index, row_index, k, count)
			var key := g.material(color)
			var back_u := u1 - 0.16
			var seat_top := seat_v + 0.42
			g.quad(at.call(back_u, w0, seat_v), at.call(back_u, w1, seat_v), at.call(back_u, w1, seat_top), at.call(back_u, w0, seat_top), toward_pitch, key)
			g.quad(at.call(back_u, w0, seat_top), at.call(back_u, w1, seat_top), at.call(back_u + 0.14, w1, seat_top), at.call(back_u + 0.14, w0, seat_top), up, key)
			g.quad(at.call(u0 + 0.15, w0, seat_v + 0.2), at.call(u0 + 0.15, w1, seat_v + 0.2), at.call(back_u, w1, seat_v + 0.2), at.call(back_u, w0, seat_v + 0.2), up, key)
	# Costados de la tribuna: el perfil cerrado contra la fachada
	for edge: float in [-half, half]:
		var points := PackedVector3Array()
		var flat := PackedVector2Array()
		for q in profile:
			points.append(at.call(q.x, edge, q.y))
			flat.append(q)
		points.append(at.call(0.0, edge, -6.0))
		flat.append(Vector2(0.0, -6.0))
		var facing := Vector3(side.x, 0, side.y) * signf(edge)
		g.polygon(points, flat, facing, g.material(Color(FACADE)))
	_facade(at, back, top, half, outward, title)
	if roof:
		_roof(at, back, top, half, toward_pitch, rows)
	_stand_collision(inner, out, side, half, ramps, back, top)


func _seat_color(title: String, tier: int, row: int, sector: int, count: int) -> Color:
	# La tribuna principal escribe la franja del club; las demás alternan cobre y verde mar
	if title == "TRIBUNA COBRE":
		if tier == 1:
			return Color(CREAM) if row % 4 == 3 else Color(COPPER)
		return Color(TEAL) if (row / 3) % 2 == 0 else Color("2a8a8f")
	if title.begins_with("CABECERA"):
		return Color(COPPER) if (sector + row / 4) % 2 == 0 else Color("d06a3c")
	return Color(TEAL) if row % 5 != 4 else Color(CREAM)


## Franja de palcos entre pisos: muro bajo y ventanales oscuros
func _band(at: Callable, u: float, half: float, v: float, height: float, toward: Vector3) -> void:
	var glass := g.material(Color("2b3a44"), 0.2, 0.4)
	var frame := g.material(Color(FACADE))
	var steps := int(half * 2.0 / 4.0)
	for i in steps:
		var w0 := -half + i * 4.0 + 0.2
		var w1 := w0 + 3.6
		g.quad(at.call(u, w0, v + 0.5), at.call(u, w1, v + 0.5), at.call(u, w1, v + height - 0.2), at.call(u, w0, v + height - 0.2), toward, glass)
	g.quad(at.call(u, -half, v), at.call(u, half, v), at.call(u, half, v + 0.5), at.call(u, -half, v + 0.5), toward, frame)
	g.quad(at.call(u, -half, v + height - 0.2), at.call(u, half, v + height - 0.2), at.call(u, half, v + height), at.call(u, -half, v + height), toward, frame)


## Fachada exterior: pilastras, aletas de cobre, portones y el nombre de la tribuna
func _facade(at: Callable, back: float, top: float, half: float, outward: Vector3, title: String) -> void:
	var yaw := atan2(outward.x, outward.z)
	var basis := Basis(Vector3.UP, yaw)
	var rib := g.material(Color("ece6d8"))
	var fin := g.material(Color(COPPER), 0.5, 0.45)
	var door := g.material(Color("3a3530"))
	var height := top + 6.0
	var spacing := 6.0
	var count := int(half * 2.0 / spacing)
	for i in count + 1:
		var w := -half + i * spacing
		var center: Vector3 = at.call(back + 0.35, w, top - height * 0.5)
		g.box(Vector3(0.9, height, 0.7), Transform3D(basis, center), rib)
		if i < count:
			var mid: Vector3 = at.call(back + 0.12, w + spacing * 0.5, 0.0)
			# Aleta vertical de cobre entre pilastras y un portón cada tercer vano
			g.box(Vector3(0.35, top - 3.4, 0.25), Transform3D(basis, mid + Vector3.UP * (3.4 + (top - 3.4) * 0.5)), fin)
			if i % 3 == 1:
				g.box(Vector3(3.2, 2.9, 0.3), Transform3D(basis, mid + Vector3.UP * 1.45), door)
				g.box(Vector3(3.8, 0.35, 0.6), Transform3D(basis, mid + Vector3.UP * 3.1), rib)
	var label_at: Vector3 = at.call(back + 0.78, 0.0, top - 2.2)
	g.text(title, 2.6, 0.08, Transform3D(basis, label_at), g.material(Color(TEAL)))


## Techo volado sobre la tribuna: columnas al fondo, vigas en voladizo y la lámina
func _roof(at: Callable, back: float, top: float, half: float, toward: Vector3, rows: Array) -> void:
	var steel := g.material(Color(STEEL), 0.4, 0.6)
	var sheet := g.material(Color("e9e6df"))
	var reach := float(rows[rows.size() * 2 / 5][0])
	var rear_h := top + 5.5
	var front_h := top + 7.0
	var a: Vector3 = at.call(back + 0.6, -half - 1.0, rear_h)
	var b: Vector3 = at.call(back + 0.6, half + 1.0, rear_h)
	var c: Vector3 = at.call(reach, half + 1.0, front_h)
	var d: Vector3 = at.call(reach, -half - 1.0, front_h)
	g.quad(a, b, c, d, Vector3.UP, sheet)
	g.quad(a, b, c, d, Vector3.DOWN, g.material(Color("b9b5ad")))
	# Canto del techo hacia la cancha
	g.quad(d, c, c + Vector3.DOWN * 0.6, d + Vector3.DOWN * 0.6, toward, g.material(Color(TEAL)))
	var bays := int(half * 2.0 / 10.0)
	for i in bays + 1:
		var w := -half + i * (half * 2.0 / bays)
		var foot: Vector3 = at.call(back + 0.6, w, -1.0)
		var head: Vector3 = at.call(back + 0.6, w, rear_h)
		var tip: Vector3 = at.call(reach, w, front_h - 0.1)
		g.cyl(0.32, 0.42, head.y - foot.y, Transform3D(Basis.IDENTITY, (foot + head) * 0.5), steel, 10, true)
		# Viga en voladizo y su tirante desde lo alto de la columna
		_beam(head, tip, 0.35, steel)
		_beam(head + Vector3.UP * 3.0, tip + Vector3.UP * 0.2, 0.12, steel)
		g.cyl(0.1, 0.1, 3.0, Transform3D(Basis.IDENTITY, head + Vector3.UP * 1.5), steel, 6)


func _beam(a: Vector3, b: Vector3, thick: float, key: String) -> void:
	var along := b - a
	var basis := Basis.looking_at(along.normalized(), Vector3.UP if absf(along.normalized().y) < 0.95 else Vector3.FORWARD)
	g.box(Vector3(thick, thick, along.length()), Transform3D(basis, (a + b) * 0.5), key)


## Cajas de colisión: muro frontal, una rampa por piso (se puede caminar por la grada),
## el pasillo entre pisos, la fachada y los dos costados para no meterse debajo.
func _stand_collision(inner: Vector2, out: Vector2, side: Vector2, half: float, ramps: Array, back: float, top: float) -> void:
	var yaw := atan2(out.x, out.y)
	var flat := Basis(Vector3.UP, yaw)
	var at := func(u: float, v: float, w := 0.0) -> Vector3:
		var p := inner + out * u + side * w
		return Vector3(p.x, _base + v, p.y)
	g.collider_box(Vector3(half * 2.0, 1.5, 0.4), Transform3D(flat, at.call(-0.2, 0.55)))
	for ramp: Array in ramps:
		var u0: float = ramp[0]
		var v0: float = ramp[1]
		var u1: float = ramp[2]
		var v1: float = ramp[3]
		var run := u1 - u0
		var climb := v1 - v0
		var pitch := atan2(climb, run)
		var slope := flat * Basis(Vector3.RIGHT, -pitch)
		var mid: Vector3 = at.call((u0 + u1) * 0.5, (v0 + v1) * 0.5 + 0.2)
		g.collider_box(Vector3(half * 2.0, 0.6, sqrt(run * run + climb * climb)), Transform3D(slope, mid).translated_local(Vector3(0, -0.3, 0)))
	var height := top + 6.0
	g.collider_box(Vector3(half * 2.0 + 1.0, height, 1.0), Transform3D(flat, at.call(back + 0.2, top - height * 0.5)))
	for edge: float in [-half, half]:
		g.collider_box(Vector3(0.6, height, back + 0.4), Transform3D(flat, at.call(back * 0.5, top - height * 0.5, edge)))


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


# --- Marcador y esquinas ----------------------------------------------------------------

func _scoreboard(p: Vector2) -> void:
	var steel := g.material(Color(STEEL), 0.4, 0.6)
	var face := Transform3D(Basis(Vector3.UP, -PI * 0.5), _v3(p, 0.0))
	for z: float in [-5.0, 5.0]:
		g.cyl(0.35, 0.45, 18.0, face.translated_local(Vector3(z, 9.0, 0)), steel, 10, true)
	g.box(Vector3(14.0, 6.0, 0.8), face.translated_local(Vector3(0, 17.0, 0)), g.material(Color("1c2226")))
	var screen := g.material(Color("0f1418"), 0.2, 0.0, 0.0)
	g.box(Vector3(13.0, 5.0, 0.1), face.translated_local(Vector3(0, 17.0, 0.42)), screen)
	var glow := g.material(Color("ffcf5a"), 0.3, 0.0, 1.0)
	var glow_white := g.material(Color("f4f1e6"), 0.3, 0.0, 1.0)
	g.text("COBRE  2 - 1  BAHÍA", 1.25, 0.03, face.translated_local(Vector3(0, 18.2, 0.5)), glow)
	g.text("MIN 78'", 0.9, 0.03, face.translated_local(Vector3(0, 16.2, 0.5)), glow_white)
	g.text("ESTADIO COBRE", 0.8, 0.03, face.translated_local(Vector3(0, 14.9, 0.5)), g.material(Color(COPPER), 0.3, 0.0, 1.0))


## Esquina de acceso: torre de luz, arco de entrada, taquillas, puestos y estandartes
func _corner(corner: Vector2) -> void:
	var toward := corner.normalized()
	var spot := CENTER + Vector2(corner.x * 56.0, corner.y * 41.0)
	_floodlight(spot)
	# Arco de acceso mirando a la cancha
	var gate_at := CENTER + Vector2(corner.x * 47.0, corner.y * 33.5)
	var yaw := atan2(toward.x, toward.y)
	var gate := Transform3D(Basis(Vector3.UP, yaw), _v3(gate_at))
	var rib := g.material(Color("ece6d8"))
	for s: float in [-3.2, 3.2]:
		g.box(Vector3(0.8, 5.2, 0.8), gate.translated_local(Vector3(s, 2.6, 0)), rib, true)
	g.box(Vector3(7.4, 1.2, 0.9), gate.translated_local(Vector3(0, 5.6, 0)), g.material(Color(COPPER)))
	var gate_name := "ACCESO %s" % ["A", "B", "C", "D"][(0 if corner.x > 0 else 2) + (0 if corner.y > 0 else 1)]
	g.text(gate_name, 0.75, 0.03, gate.translated_local(Vector3(0, 5.6, 0.47)), g.material(Color(CREAM)))
	g.text(gate_name, 0.75, 0.03, gate.translated_local(Vector3(0, 5.6, -0.47)).rotated_local(Vector3.UP, PI), g.material(Color(CREAM)))
	# Taquilla con ventanillas hacia la explanada
	var booth_at := CENTER + Vector2(corner.x * 63.0, corner.y * 30.0)
	var booth := Transform3D(Basis(Vector3.UP, yaw), _v3(booth_at))
	g.box(Vector3(5.0, 2.8, 2.6), booth.translated_local(Vector3(0, 1.4, 0)), g.material(Color(FACADE)), true)
	g.box(Vector3(5.6, 0.3, 3.2), booth.translated_local(Vector3(0, 2.95, 0)), g.material(Color(TEAL)))
	for x: float in [-1.4, 0.0, 1.4]:
		g.box(Vector3(0.9, 0.8, 0.06), booth.translated_local(Vector3(x, 1.5, 1.32)), g.material(Color("2b3a44"), 0.2, 0.4))
	g.text("TAQUILLA", 0.5, 0.02, booth.translated_local(Vector3(0, 2.35, 1.33)), g.material(Color(CREAM)))
	# Puestos de comida y estandartes a lo largo del acceso
	var lonas := ["puesto_rosa", "puesto_azul", "puesto_naranja", "puesto_verde"]
	for i in 3:
		var along := Vector2(-toward.y, toward.x) * (i - 1) * 4.5
		var stall_at := CENTER + Vector2(corner.x * 70.0, corner.y * 46.0) + along
		if StreetPlan.street_distance(stall_at) < StreetPlan.AVENIDA + 3.0:
			continue
		_kits.add(lonas[(i + int(corner.x + corner.y * 2.0 + 4.0)) % 4], Transform3D(Basis(Vector3.UP, yaw + PI), _v3(stall_at)), Color(0, 0, 0), true)
	for s: float in [-1.0, 1.0]:
		var banner := gate_at + Vector2(-toward.y, toward.x) * s * 6.0 + toward * 3.0
		_kits.add("estandarte_rojo" if s > 0.0 else "estandarte_verde", Transform3D(Basis(Vector3.UP, yaw), _v3(banner)))
	# Palmeras en la orilla de la explanada
	for a: float in [-0.18, 0.18]:
		var angle := atan2(corner.y * RING.y, corner.x * RING.x) + a
		var p := CENTER + Vector2(cos(angle) * (RING.x - 12.0), sin(angle) * (RING.y - 12.0))
		if StreetPlan.street_distance(p) >= 10.0:
			_palms.append(Vector3(p.x, 0.04, p.y))


func _floodlight(p: Vector2) -> void:
	var steel := g.material(Color("74817a"), 0.4, 0.6)
	var tower := Transform3D(Basis(Vector3.UP, atan2(CENTER.x - p.x, CENTER.y - p.y)), _v3(p))
	g.cyl(0.32, 0.8, 28.0, tower.translated_local(Vector3(0, 14.0, 0)), steel, 8, true)
	g.box(Vector3(7.5, 4.2, 0.55), tower.translated_local(Vector3(0, 28.0, 0)), g.material(Color("263e49")))
	var lamp := g.material(Color("fffbe8"), 0.3, 0.0, 1.0)
	for row in 3:
		for col in 6:
			g.box(Vector3(0.95, 0.95, 0.22), tower.translated_local(Vector3(col * 1.15 - 2.9, 26.8 + row * 1.18, 0.32)), lamp)
