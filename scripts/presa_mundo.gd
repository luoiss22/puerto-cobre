extends Node3D

## Dibuja la Presa del Cobre (medidas y corte del terreno en presa.gd): el muro de tools/build_presa.py,
## el lago, la poza, el río, las caídas de agua, la calzada de la plataforma y el puente de la Carretera
## Panorámica sobre el río.

const CARPETA := "res://assets/city/presa/modelos/"
const AGUA: Shader = preload("res://shaders/presa_agua.gdshader")
const CAE: Shader = preload("res://shaders/presa_caida.gdshader")
const VIA: Shader = preload("res://shaders/presa_via.gdshader")
const MALLA: Shader = preload("res://shaders/presa_malla.gdshader")
const FAROL: Shader = preload("res://shaders/presa_farol.gdshader")
const Elevador := preload("res://scripts/presa_elevador.gd")
## Se ve desde el Cerro de la Cruz y las azoteas, así que cambia de versión mucho más lejos que una casa
const CERCA := 420.0
const MEDIO := 900.0
## Material de moderna.gdshader: [número, color]
const CONCRETO := [31, "ece2cf"]
const BLANCO := [0, "ebe8e1"]
const PISO := [5, "c4bcae"]
const LUZ := [12, "ffdfae"]
const METAL := [8, "2a2b2d"]
## La misma cara que tools/build_presa.py: [cuánto sale, cota]
const RAMPA := [Vector2(6.0, 235.6), Vector2(8.4, 235.0), Vector2(10.9, 232.6), Vector2(12.0, 212.0), Vector2(17.4, 166.0), Vector2(26.4, 116.0), Vector2(37.4, 74.0), Vector2(50.2, 35.0)]
const VANOS := 13
const MEDIO_VERTEDOR := 0.34
## Ángulo entre arcos y medio ancho del chorro que sale por los nueve del centro
const PASO := 0.98 / 13.0
const CHORRO := 13.6

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _wear := PackedVector2Array()
var _solid := PackedVector3Array()
var _body := StaticBody3D.new()


func build() -> void:
	_body.name = "Cuerpo"
	add_child(_body)
	_muro()
	_lago()
	_poza()
	_rio()
	_caidas()
	_calzada()
	_mallas()
	_charcos()
	_puente()
	for lado: float in [-1.0, 1.0]:
		var elevador := Elevador.new()
		add_child(elevador)
		elevador.build(lado)


static func _en(q: float, y: float, n: float) -> Vector3:
	var p := Presa.punto(q, n)
	return Vector3(p.x, y, p.y)


static func _polar(a: float, r: float, y: float) -> Vector3:
	var p := Presa.polar(a, r)
	return Vector3(p.x, y, p.y)


static func _plano(at: Vector2) -> Vector2:
	return Presa.punto(at.x, at.y)


func _muro() -> void:
	var xform := Transform3D(Basis(Vector3.UP, Presa.GIRO), Vector3(Presa.CENTRO.x, 0.0, Presa.CENTRO.y))
	var material := Moderna.material().duplicate() as ShaderMaterial
	material.set_shader_parameter("relleno", 0.78)
	material.set_shader_parameter("relleno_hacia", Vector3(Presa.HACIA.x, 0.0, Presa.HACIA.y))
	for pieza: String in ["presa", "pasarelas"]:
		for step: Array in [["", 0.0, CERCA], ["_lejos", CERCA, MEDIO], ["_fondo", MEDIO, 0.0]]:
			var node := _pintado(load(CARPETA + pieza + "%s.res" % step[0]), xform)
			node.material_override = material
			node.visibility_range_begin = step[1]
			node.visibility_range_end = step[2]
		var collider := CollisionShape3D.new()
		collider.shape = load(CARPETA + pieza + "_solido.res")
		collider.transform = xform
		_body.add_child(collider)


## Los datos por copia que pide moderna.gdshader solo caben en un MultiMesh
func _pintado(mesh: Mesh, xform := Transform3D.IDENTITY) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = mesh
	multi.instance_count = 1
	multi.set_instance_transform(0, Transform3D.IDENTITY)
	multi.set_instance_color(0, Color.WHITE)
	multi.set_instance_custom_data(0, Color(1, 1, 1, 0.3))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = Moderna.material()
	node.transform = xform
	# Sin esto scripts/maqueta.gd la toma por un edificio y le dibuja ventanas encima
	node.set_meta("movil", true)
	add_child(node)
	return node


# --- Agua -------------------------------------------------------------------------------------

func _liquido(points: PackedVector3Array, colors: PackedColorArray, uvs: PackedVector2Array, corriente := 0.0, shader := AGUA) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		st.set_color(colors[i] if i < colors.size() else Color.BLACK)
		st.set_uv(uvs[i] if i < uvs.size() else Vector2.ZERO)
		st.add_vertex(points[i])
	st.index()
	st.generate_normals()
	var material := ShaderMaterial.new()
	material.shader = shader
	if shader == AGUA:
		material.set_shader_parameter("corriente", corriente)
		material.render_priority = -20
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("movil", true)
	add_child(node)
	return node


## El terreno recorta la orilla: la superficie se pasa unos metros por debajo de él
func _lago() -> void:
	var points := PackedVector3Array()
	const CELDA := 20
	for q in range(-460, 420, CELDA):
		for n in range(-780, 80, CELDA):
			var l := Vector2(q, n) + Vector2.ONE * CELDA * 0.5
			# Por el frente se mete bajo la corona, hasta las compuertas
			if Presa._giro(l).y < 654.0 or Presa._en_vaso(Presa.punto(l.x, l.y)) < -24.0:
				continue
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				points.append(_en(q + corner.x * CELDA, Presa.LAGO, n + corner.y * CELDA))
	_liquido(_boca_arriba(points), PackedColorArray(), PackedVector2Array())


static func _boca_arriba(points: PackedVector3Array) -> PackedVector3Array:
	for i in range(0, points.size(), 3):
		if (points[i + 1] - points[i]).cross(points[i + 2] - points[i]).y > 0.0:
			var other := points[i + 1]
			points[i + 1] = points[i + 2]
			points[i + 2] = other
	return points


func _poza() -> void:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	for q in range(-318, 276, 6):
		for n in range(-24, 324, 6):
			var l := Vector2(q + 3, n + 3)
			if Presa._en_poza(l) < -8.0 and _plano(l).distance_to(Presa.CAUCE[0]) > 66.0 or Presa._giro(l).y > 555.0:
				continue
			for corner: Vector2 in [Vector2(0, 0), Vector2(6, 0), Vector2(6, 6), Vector2(0, 0), Vector2(6, 6), Vector2(0, 6)]:
				var at := Vector2(q, n) + corner
				points.append(_en(at.x, Presa.POZA + 0.02, at.y))
				var g := Presa._giro(at)
				var lejos := 534.0 - g.y
				var ancho := 18.0 + maxf(0.0, lejos) * 0.16
				var foam := 0.0
				for k in range(-4, 5):
					foam = maxf(foam, (1.0 - smoothstep(ancho * 0.5, ancho, absf(g.x - k * PASO) * g.y)) * (1.0 - smoothstep(12.0, 120.0, lejos)))
				var orilla := 0.1 + 0.6 * (1.0 - smoothstep(0.0, 9.0, Presa._en_poza(at)))
				var eje := Presa.al_rio(_plano(at)).x
				# Donde sigue el río toma su color, para que no se vea la junta
				colors.append(Color(foam, lerpf(orilla, 0.1 + 0.45 * minf(1.0, eje / (Presa.ANCHO_RIO - 1.2)), (1.0 - smoothstep(36.0, 56.0, eje)) * smoothstep(34.0, 0.0, Presa._en_poza(at))), 0.0))
	_liquido(_boca_arriba(points), colors, PackedVector2Array())


func _rio() -> void:
	var line := Presa.rio()
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var rows := []
	var walked := 0.0
	for i in line.size():
		var dir := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal()
		if i > 0:
			walked += line[i].distance_to(line[i - 1])
		var row := []
		for s: float in [-1.0, -0.8, 0.0, 0.8, 1.0]:
			var p := line[i] + dir * s * (Presa.ANCHO_RIO + 4.0)
			var baja := 0.3 * smoothstep(-6.0, 14.0, Presa._en_poza(Presa.local(p)))
			row.append([Vector3(p.x, Presa.nivel_rio(Presa.parte_rio(i)) - baja, p.y), Vector2(s * (Presa.ANCHO_RIO + 4.0), walked), Color(0.25 if absf(s) == 1.0 else 0.8 * (1.0 - smoothstep(0.0, 0.035, absf(Presa.parte_rio(i) - 0.78))), 0.1 + 0.7 * smoothstep(0.5, 1.0, absf(s)), smoothstep(0.54, 0.84, Presa.parte_rio(i)))])
		rows.append(row)
	for i in range(1, rows.size()):
		# Dentro de la poza ya hay agua: el río empieza en su orilla y ahí entra un poco más abajo
		if Presa._en_poza(Presa.local(line[i])) > 24.0:
			continue
		for c in 4:
			for corner: Array in [rows[i - 1][c], rows[i - 1][c + 1], rows[i][c + 1], rows[i - 1][c], rows[i][c + 1], rows[i][c]]:
				points.append(corner[0])
				uvs.append(corner[1])
				colors.append(corner[2])
	_liquido(points, colors, uvs, 0.9)


## El agua baja por los trece vanos del vertedor, pasa bajo la calle y sale por los arcos del centro
func _caidas() -> void:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	for k in VANOS:
		var centro := MEDIO_VERTEDOR * (2.0 * (k + 0.5) / VANOS - 1.0)
		var half := MEDIO_VERTEDOR / VANOS - 2.1 / Presa.RADIO
		var down := 0.0
		for i in range(1, RAMPA.size()):
			var from: Vector2 = RAMPA[i - 1]
			var to: Vector2 = RAMPA[i]
			var step := from.distance_to(to)
			for j in 3:
				var corners := []
				for c: Vector2 in [Vector2(j, 0), Vector2(j + 1, 0), Vector2(j + 1, 1), Vector2(j, 1)]:
					var at := from.lerp(to, c.y)
					var a: float = centro + lerpf(-half, half, c.x / 3.0)
					var r := Presa.RADIO - at.x
					corners.append([_polar(a, r, at.y), Vector2(a * Presa.RADIO, down + step * c.y)])
				for c: int in [0, 1, 2, 0, 2, 3]:
					points.append(corners[c][0])
					uvs.append(corners[c][1])
			down += step
	for k in range(-4, 5):
		var down := 0.0
		var salto := [Vector2(551.6, 20.4), Vector2(545.0, 20.0), Vector2(539.5, 17.8), Vector2(535.0, 13.0), Vector2(531.6, 6.0), Vector2(529.8, -1.2)]
		for i in range(1, salto.size()):
			var from: Vector2 = salto[i - 1]
			var to: Vector2 = salto[i]
			var step := from.distance_to(to)
			var corners := []
			for c: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 1)]:
				var at := from.lerp(to, c.y)
				corners.append([_polar(k * PASO + c.x * CHORRO / at.x, at.x, at.y), Vector2(k * 40.0 + c.x * CHORRO, down + step * c.y)])
			for c: int in [0, 1, 2, 0, 2, 3]:
				points.append(corners[c][0])
				uvs.append(corners[c][1])
			down += step
	_liquido(points, PackedColorArray(), uvs, 0.0, CAE)
	# La pileta al pie del vertedor
	var pool := PackedVector3Array()
	for i in 44:
		var a0 := lerpf(-0.346, 0.346, i / 44.0)
		var a1 := lerpf(-0.346, 0.346, (i + 1) / 44.0)
		for at: Vector2 in [Vector2(a0, 553.0), Vector2(a1, 553.0), Vector2(a1, 592.0), Vector2(a0, 553.0), Vector2(a1, 592.0), Vector2(a0, 592.0)]:
			pool.append(_polar(at.x, at.y, Presa.CAMINO + 1.4))
	var colors := PackedColorArray()
	colors.resize(pool.size())
	colors.fill(Color(0.8, 0.6, 0.0))
	_liquido(_boca_arriba(pool), colors, PackedVector2Array())


# --- Calzadas -----------------------------------------------------------------------------------

func _pista(line: PackedVector3Array, media := StreetPlan.CALLE) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in line.size():
		var dir := line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
		var side := Vector3(-dir.z, 0.0, dir.x).normalized() * media
		for s: float in [-1.0, 1.0]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(s * StreetPlan.AVENIDA, 0.0))
			st.add_vertex(line[i] + side * s)
	for i in line.size() - 1:
		for k: int in [0, 2, 1, 1, 2, 3]:
			st.add_index(i * 2 + k)
	var material := ShaderMaterial.new()
	material.shader = VIA
	material.set_shader_parameter("paving", preload("res://assets/city/coast/worn_asphalt_diff_4k.jpg"))
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 1400.0
	node.set_meta("movil", true)
	add_child(node)


func _calzada() -> void:
	var line := PackedVector3Array()
	for k in 97:
		line.append(_polar(lerpf(-Presa.ANGULO_LOSA, Presa.ANGULO_LOSA, k / 96.0), Presa.R_CARRIL, Presa.CAMINO + 0.03))
	_pista(line)
	var arriba := PackedVector3Array()
	for k in 113:
		arriba.append(_polar(lerpf(-0.5575, 0.5565, k / 112.0), Presa.R_CORONA, Presa.CORONA + 0.03))
	_pista(arriba, Presa.MEDIA_CORONA)


static func _largo(k: int) -> float:
	return Presa.arranque(k).distance_to(Presa.PASARELAS[k][1])


## Punto de una pasarela: u a los lados y o metros desde su caseta hacia la corona
static func _en_pasarela(k: int, u: float, o: float, y: float) -> Vector3:
	var fin: Vector2 = Presa.PASARELAS[k][1]
	var dir := (Presa.arranque(k) - fin).normalized()
	var l := fin + dir * o + Vector2(dir.y, -dir.x) * u
	return _en(l.x, y, l.y)


## Dónde cruza el costado de la pasarela el arco de radio r: sale en diagonal de la corona
static func _orilla(k: int, u: float, r: float) -> float:
	var o := _largo(k) - 20.0
	while o < _largo(k) + 20.0:
		var p := _en_pasarela(k, u, o, 0.0)
		if Presa._giro(Presa.local(Vector2(p.x, p.z))).y <= r:
			break
		o += 0.05
	return o


## Malla con alambre de púas en la orilla que da al vacío, y rejas negras en las pasarelas de las casetas.
## Son planos calados por shader: de lejos no se distinguen y se dejan de dibujar
func _mallas() -> void:
	var tejido := [PackedVector3Array(), PackedVector2Array()]
	var puas := [PackedVector3Array(), PackedVector2Array()]
	var reja := [PackedVector3Array(), PackedVector2Array()]
	var plano := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, u0: float, u1: float, alto: float, en: Array) -> void:
		for item: Array in [[a, Vector2(u0, 0)], [b, Vector2(u1, 0)], [c, Vector2(u1, alto)], [a, Vector2(u0, 0)], [c, Vector2(u1, alto)], [d, Vector2(u0, alto)]]:
			en[0].append(item[0])
			en[1].append(item[1])
	for k in 160:
		var a := lerpf(-0.503, 0.503, k / 160.0)
		var b := lerpf(-0.503, 0.503, (k + 1) / 160.0)
		var r := Presa.RADIO - 18.9
		# Se abre donde llega el puente de cada elevador
		if absf((absf(a + b) * 0.5) - Presa.ANGULO_ELEVADOR) < 0.0095:
			continue
		plano.call(_polar(a, r, 261.2), _polar(b, r, 261.2), _polar(b, r, 264.4), _polar(a, r, 264.4), a * r, b * r, 3.2, tejido)
		plano.call(_polar(a, r, 264.4), _polar(b, r, 264.4), _polar(b, r + 1.0, 265.3), _polar(a, r + 1.0, 265.3), a * r, b * r, 1.35, puas)
	# Mismo trazo que la colisión de casetas() en tools/build_presa.py
	for k in Presa.PASARELAS.size():
		var medio := _largo(k) * 0.5
		for s: float in [-1.0, 1.0]:
			var linea := [Vector2(4.4, _orilla(k, s * 4.4, 669.2)), Vector2(4.4, medio + 8.8), Vector2(9.2, medio + 8.8), Vector2(9.2, medio - 8.8), Vector2(4.4, medio - 8.8), Vector2(4.4, 15.9)]
			for c in 4:
				linea.append(Vector2.DOWN.rotated(-TAU * (c + 0.5) / 8.0) * 17.2)
			linea.append(Vector2(0.0, -17.2 * cos(TAU / 16.0)))
			for c in linea.size() - 1:
				var p := _en_pasarela(k, s * linea[c].x, linea[c].y, 260.14)
				var q := _en_pasarela(k, s * linea[c + 1].x, linea[c + 1].y, 260.14)
				plano.call(p, q, q + Vector3.UP * 2.0, p + Vector3.UP * 2.0, 0.0, p.distance_to(q), 2.0, reja)
	for item: Array in [[tejido, 0], [puas, 1], [reja, 2]]:
		var node := _liquido(item[0][0], PackedColorArray(), item[0][1], 0.0, MALLA)
		(node.material_override as ShaderMaterial).set_shader_parameter("tipo", item[1])
		node.visibility_range_end = 1100.0


## Luz de los faroles en el piso: cada charco va en dos partes porque la banqueta está más alta que la calle
func _charcos() -> void:
	const ALCANCE := 11.0
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	for k in 27:
		var a := -0.49 + 0.98 * k / 26.0
		for lado: float in [-1.0, 1.0]:
			var r := Presa.R_CORONA + lado * (Presa.MEDIA_CORONA + 1.6)
			var orilla := -lado * 1.6
			for parte: Array in [[-ALCANCE * lado * -1.0, orilla, Presa.CORONA + 0.2], [orilla, -ALCANCE * lado, Presa.CORONA + 0.09]]:
				# Que no se salga del pretil del lago ni de la malla
				var desde := clampf(parte[0], Presa.RADIO - 19.2 - r, Presa.RADIO + 29.0 - r)
				var hasta: float = parte[1]
				var d := ALCANCE / r
				for v: Vector2 in [Vector2(-1, desde), Vector2(1, desde), Vector2(1, hasta), Vector2(-1, desde), Vector2(1, hasta), Vector2(-1, hasta)]:
					points.append(_polar(a + v.x * d, r + v.y, parte[2]))
					uvs.append(Vector2(v.x, v.y / ALCANCE))
	# Los de las pasarelas, que solo alumbran su piso
	for k in Presa.PASARELAS.size():
		var largo := _largo(k)
		for i in range(1, 11):
			var o := 16.0 + (largo - 24.0) * i / 11.0
			var u := 3.9 if i % 2 else -3.9
			for v: Vector2 in [Vector2(-4.4, -1), Vector2(4.4, -1), Vector2(4.4, 1), Vector2(-4.4, -1), Vector2(4.4, 1), Vector2(-4.4, 1)]:
				points.append(_en_pasarela(k, v.x, o + v.y * ALCANCE, Presa.CORONA + 0.19))
				uvs.append(Vector2((v.x - u) / ALCANCE, v.y))
	var node := _liquido(points, PackedColorArray(), uvs, 0.0, FAROL)
	node.visibility_range_end = 1600.0


## Cara con el formato de moderna.gdshader
func _cara(a: Vector3, b: Vector3, c: Vector3, d: Vector3, hacia: Vector3, tono: Array, luz := 1.0, solida := false) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var order := [a, b, c, d]
	if normal.dot(hacia) < 0.0:
		order = [a, d, c, b]
		normal = -normal
	var t := Vector3.RIGHT if absf(normal.y) > 0.94 else Vector3(normal.z, 0.0, -normal.x).normalized()
	var up := normal.cross(t)
	for k: int in [0, 2, 1, 0, 3, 2]:
		var p: Vector3 = order[k]
		_points.append(p)
		_normals.append(normal)
		_colors.append(Color(tono[1]))
		_uvs.append(Vector2(p.dot(t), p.dot(up)))
		_wear.append(Vector2(float(tono[0]) + 0.1, 0.05 + 0.9 * luz))
		if solida:
			_solid.append(p)


func _bloque(xform: Transform3D, size: Vector3, tono: Array, solido := false) -> void:
	var h := size * 0.5
	for axis in 3:
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = s
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = h[(axis + 2) % 3]
			var c := n * h
			_cara(xform * (c - u - v), xform * (c + u - v), xform * (c + u + v), xform * (c - u + v), xform.basis * n, tono, 1.0, solido)


## Puente de arcos rebajados, uno cada 30 m. Sigue los tramos volados de la carretera, con su curva y su pendiente
func _puente() -> void:
	var line := PackedVector3Array()
	for deck: Array in StreetPlan.decks:
		if deck.size() < 4 or not Presa.TERRENO.has_point(deck[0]) or float(deck[2]) > 6.5 or deck[3].x > 200.0:
			continue
		if line.is_empty():
			line.append(Vector3(deck[0].x, deck[3].x, deck[0].y))
		line.append(Vector3(deck[1].x, deck[3].y, deck[1].y))
	if line.size() < 3:
		push_error("La Carretera Panorámica no cruza el río")
		return
	var walked := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		walked.append(walked[i - 1] + line[i].distance_to(line[i - 1]))
	var total := walked[-1]
	var at := func(t: float) -> Array:
		var i := 1
		while i < line.size() - 1 and walked[i] < t:
			i += 1
		var dir := line[i] - line[i - 1]
		return [line[i - 1] + dir * inverse_lerp(walked[i - 1], walked[i], t), Vector3(-dir.z, 0.0, dir.x).normalized(), dir.normalized()]
	var road := PackedVector3Array()
	var count := ceili(total / 1.5)
	var vanos := maxi(3, roundi(total / 30.0))
	var w := total / vanos
	for k in count + 1:
		road.append(at.call(total * k / count)[0] + Vector3.UP * 0.03)
	_pista(road)
	for k in count:
		var t0 := total * k / count
		var t1 := total * (k + 1) / count
		var a: Array = at.call(t0)
		var b: Array = at.call(t1)
		var baja := func(t: float) -> float:
			var u := clampf((fposmod(t, w) / w * 2.0 - 1.0) / 0.88, -1.0, 1.0) if t < total - 0.01 else 1.0
			return 1.6 + 11.0 * (1.0 - sqrt(1.0 - u * u))
		var da: float = baja.call(t0)
		var db: float = baja.call(t1)
		for s: float in [-1.0, 1.0]:
			var p := func(e: Array, out: float, up: float) -> Vector3:
				return e[0] + e[1] * s * out + Vector3.UP * up
			var out: Vector3 = a[1] * s
			_cara(p.call(a, 6.3, -da), p.call(b, 6.3, -db), p.call(b, 6.3, -0.25), p.call(a, 6.3, -0.25), out, CONCRETO)
			_cara(p.call(a, 6.6, -0.25), p.call(b, 6.6, -0.25), p.call(b, 6.6, 0.25), p.call(a, 6.6, 0.25), out, BLANCO)
			_cara(p.call(a, 6.3, -0.25), p.call(b, 6.3, -0.25), p.call(b, 6.6, -0.25), p.call(a, 6.6, -0.25), Vector3.DOWN, BLANCO, 0.5)
			_cara(p.call(a, 6.4, 0.25), p.call(b, 6.4, 0.25), p.call(b, 6.4, 1.15), p.call(a, 6.4, 1.15), out, BLANCO)
			_cara(p.call(a, 6.1, 0.15), p.call(b, 6.1, 0.15), p.call(b, 6.1, 1.15), p.call(a, 6.1, 1.15), -out, BLANCO, 1.0, true)
			_cara(p.call(a, 6.1, 1.15), p.call(b, 6.1, 1.15), p.call(b, 6.4, 1.15), p.call(a, 6.4, 1.15), Vector3.UP, BLANCO)
			_cara(p.call(a, 6.4, 0.25), p.call(b, 6.4, 0.25), p.call(b, 6.6, 0.25), p.call(a, 6.6, 0.25), Vector3.UP, BLANCO)
			_cara(p.call(a, 5.0, 0.15), p.call(b, 5.0, 0.15), p.call(b, 6.1, 0.15), p.call(a, 6.1, 0.15), Vector3.UP, PISO, 1.0, true)
			_cara(p.call(a, 5.0, 0.0), p.call(b, 5.0, 0.0), p.call(b, 5.0, 0.15), p.call(a, 5.0, 0.15), -out, PISO)
		_cara(a[0] - a[1] * 6.3 - Vector3.UP * da, b[0] - b[1] * 6.3 - Vector3.UP * db, b[0] + b[1] * 6.3 - Vector3.UP * db, a[0] + a[1] * 6.3 - Vector3.UP * da, Vector3.DOWN, CONCRETO, 0.45)
		_solid.append_array([a[0] - a[1] * 6.3, b[0] + b[1] * 6.3, b[0] - b[1] * 6.3, a[0] - a[1] * 6.3, a[0] + a[1] * 6.3, b[0] + b[1] * 6.3])
	for k in vanos + 1:
		var e: Array = at.call(clampf(k * w, 0.6, total - 0.6))
		var foot: Vector3 = e[0]
		var low := CityGrid.ground_y(foot.x, foot.z) - 3.0
		var basis := Basis(e[1], Vector3.UP, (e[1] as Vector3).cross(Vector3.UP))
		var top := foot.y - 1.2
		if top > low + 0.5:
			_bloque(Transform3D(basis, Vector3(foot.x, (top + low) * 0.5, foot.z)), Vector3(12.3, top - low, 3.4), CONCRETO, true)
		for s: float in [-1.0, 1.0]:
			var post := Transform3D(basis, foot + e[1] * s * 6.35)
			_bloque(post.translated_local(Vector3(0, 0.1, 0)), Vector3(1.0, 2.9, 1.5), BLANCO, true)
			_bloque(post.translated_local(Vector3(0, 3.6, 0)), Vector3(0.14, 4.2, 0.14), METAL)
			_bloque(post.translated_local(Vector3(0, 5.8, 0)), Vector3(0.5, 0.6, 0.5), LUZ)
			_bloque(post.translated_local(Vector3(0, 6.16, 0)), Vector3(0.7, 0.12, 0.7), METAL)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_TEX_UV2] = _wear
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_pintado(mesh).visibility_range_end = 1100.0
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(_solid)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	_body.add_child(collider)

