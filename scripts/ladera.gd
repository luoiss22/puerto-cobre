extends RefCounted

## Un barrio en ladera: hileras de casas que comparten muro y siguen la curva del cerro, cada una con su
## vereda al nivel de las puertas, y andadores de escalones que cruzan de vereda en vereda hasta la calle.
## La casa se encaja en el cerro por atrás en vez de alzarse sobre una base de piedra.

const TIRAS := ["tira_a", "tira_b", "tira_c", "tira_d", "tira_e"]
const SOLAS := ["tira_f", "tira_g", "tira_h"]
const VEREDA := 1.1  # media vereda
const PATIO := 3.0
const SUBE := 0.7  # lo más parado que se camina sin resbalar
const PARADO := 0.88  # lo más parado que sube una escalera de bajada
const DESPLANTE := 3.3  # lo más que el cerro tapa una casa por atrás

var m: ColonialMundo
var b: Node3D
var planner: LotPlanner
var area: Rect2
## [abajo, arriba, medio ancho]: las escalinatas que ya hay y los andadores nuevos
var escaleras: Array[Array] = []
var veredas: Array[Array] = []  # puntos (x, piso, z)
var rampas: Array[Array] = []
## Por dónde se abre el muro de una escalinata para que salga la vereda
var huecos: Array[Vector2] = []
var _tendidos: Array[Array] = []  # escalones puestos: [abajo, arriba, alturas]
var _celdas := {}
var _pisadas := PackedVector3Array()


func _init(world: ColonialMundo, barrios: Node3D, plan: LotPlanner) -> void:
	m = world
	b = barrios
	planner = plan
	area = plan.area


static func _y(p: Vector2) -> float:
	return CityGrid.ground_y(p.x, p.y)


static func _pendiente(p: Vector2) -> Vector2:
	return Vector2(_y(p + Vector2(1.5, 0)) - _y(p - Vector2(1.5, 0)), _y(p + Vector2(0, 1.5)) - _y(p - Vector2(0, 1.5))) / 3.0


## Andadores que salen de una calle derecho por la ladera, cada `cada` metros
func andadores(calles: Array, cada: float, sirve: Callable) -> void:
	for nombre: String in calles:
		var line: PackedVector2Array = Ensanche.calles.get(nombre, PackedVector2Array())
		var corre := cada * 0.35
		for i in range(1, line.size()):
			var a := line[i - 1]
			var tramo := a.distance_to(line[i])
			var along := (line[i] - a) / maxf(tramo, 0.01)
			corre += tramo
			if corre < cada or not area.has_point(line[i]):
				continue
			var puesto := false
			for side: float in [-1.0, 1.0]:
				puesto = _andador(line[i], Vector2(-along.y, along.x) * side, sirve) or puesto
			if puesto:
				corre = 0.0


func _andador(calle: Vector2, way: Vector2, sirve: Callable) -> bool:
	var desde := calle
	while StreetPlan.street_distance(desde) < StreetPlan.AVENIDA + 0.2:
		desde += way * 0.5
		if desde.distance_to(calle) > 14.0:
			return false
	var hasta := desde
	var largo := 0.0
	while largo < 66.0:
		var p := desde + way * (largo + 3.0)
		if largo > 6.0 and StreetPlan.street_distance(p) < StreetPlan.AVENIDA + 0.3:
			hasta = p
			largo += 3.0
			break
		if not sirve.call(p) or absf(_pendiente(p).dot(way)) > 0.62 or not planner.fits(LotPlanner.rect_polygon(p - way * 1.5, Vector2(3.0, 3.0), atan2(way.x, way.y)), 0.1 if largo < 4.0 else 0.4, 1.0):
			break
		for otra: Array in escaleras:
			if Geometry2D.get_closest_point_to_segment(p, otra[0], otra[1]).distance_to(p) < 24.0:
				largo += 1000.0
				break
		if largo > 900.0:
			largo -= 1000.0
			break
		largo += 3.0
		hasta = p
	if largo < 21.0:
		return false
	escaleras.append([desde, hasta, 1.1])
	planner.claim(LotPlanner.rect_polygon((desde + hasta) * 0.5, Vector2(2.5, desde.distance_to(hasta)), atan2(way.x, way.y)))
	_escalones(desde, hasta, 1.1)
	return true


func hileras() -> void:
	for escalera: Array in escaleras:
		var a: Vector2 = escalera[0]
		var way := ((escalera[1] as Vector2) - a).normalized()
		var largo := a.distance_to(escalera[1])
		for side: float in [-1.0, 1.0]:
			var normal := Vector2(-way.y, way.x) * side
			# En la boca de un andador el cerro está cortado para la calle: ahí todavía no cabe un descanso
			var margen := 4.5 if float(escalera[2]) < 1.5 else 1.5
			var t := margen
			while t < largo - margen + 0.7:
				# Un descanso no cabe donde los escalones van muy parados
				var s := a + way * t
				if absf(_piso(s + way * 1.5) - _piso(s - way * 1.5)) > 3.0 * 0.6:
					t += 1.0
					continue
				if _hilera(s, normal, float(escalera[2])):
					t += 4.0
				t += 1.6


## Hileras en los huecos que quedaron lejos de una escalera; unos escalones las bajan a lo más cercano
func sueltas(sirve: Callable) -> void:
	var paso := 6.0
	for ix in int(area.size.x / paso):
		for iz in int(area.size.y / paso):
			var p := area.position + Vector2(ix + 0.5, iz + 0.5) * paso
			if not sirve.call(p) or StreetPlan.street_distance(p) < StreetPlan.AVENIDA + 3.0 or not planner.fits(LotPlanner.rect_polygon(p, Vector2(6.0, 6.0), 0.0), 1.4, 1.0):
				continue
			var g := _pendiente(p)
			var n := Vector2(-g.y, g.x).normalized() if g.length() > 0.04 else Vector2.RIGHT
			var antes := veredas.size()
			if not _hilera(p, n, 0.0) and not _hilera(p, -n, 0.0):
				continue
			for ruta: Array in veredas.slice(antes):
				_baja(ruta)


func _baja(ruta: Array) -> void:
	for punta: Vector3 in [ruta[0], ruta[-1]]:
		var p := Vector2(punta.x, punta.z)
		var abajo := -_pendiente(p).normalized()
		if abajo == Vector2.ZERO:
			abajo = Vector2.RIGHT
		# Derecho cuesta abajo si se puede; si está muy parado o hay algo, en diagonal, a nivel o hacia arriba
		for giro: float in [0.0, 0.6, -0.6, 1.1, -1.1, 1.6, -1.6, 2.2, -2.2, PI]:
			if _tiende(ruta, punta, abajo.rotated(giro)):
				return


func _tiende(ruta: Array, punta: Vector3, way: Vector2) -> bool:
	var p := Vector2(punta.x, punta.z)
	var desde := p + way * (VEREDA + 0.1)
	if absf(_y(desde + way * 3.0) - punta.y) > 3.0 * PARADO:
		return false
	for largo in range(3, 34):
		var q := desde + way * largo
		if absf(_y(q) - _y(q - way)) > PARADO:
			return false
		var toca := StreetPlan.street_distance(q) < StreetPlan.AVENIDA + ColonialMundo.ANCHO
		var llega := NAN
		for otra: Array in veredas:
			if otra == ruta or toca:
				continue
			for i in range(1, otra.size()):
				var u := Vector2(otra[i - 1].x, otra[i - 1].z)
				var w := Vector2(otra[i].x, otra[i].z)
				var cerca := Geometry2D.get_closest_point_to_segment(q, u, w)
				if cerca.distance_to(q) < VEREDA:
					toca = true
					llega = lerpf(otra[i - 1].y, otra[i].y, u.distance_to(cerca) / maxf(u.distance_to(w), 0.01))
					break
		var hueco := Vector2.INF
		if not toca:
			for escalera: Array in escaleras:
				var cerca := Geometry2D.get_closest_point_to_segment(q, escalera[0], escalera[1])
				if cerca.distance_to(q) < float(escalera[2]):
					toca = true
					llega = _y(q) + 0.09
					hueco = q
					break
		if toca:
			var tramo := desde.distance_to(q)
			if not is_nan(llega) and absf(llega - _y(q - way * minf(3.0, tramo))) > 3.0 * SUBE:
				return false
			planner.claim(LotPlanner.rect_polygon((desde + q) * 0.5, Vector2(2.0, tramo), atan2(way.x, way.y)))
			_escalones(desde, q, 0.9)
			# Las veredas van en alto del lado de abajo: una rampa las junta con los escalones en cada punta
			var pie := desde + way * minf(3.2, tramo)
			rampas.append([Vector3(p.x, punta.y - 0.01, p.y), Vector3(desde.x, punta.y - 0.01, desde.y), Vector3(pie.x, _y(pie) + 0.05, pie.y)])
			if not is_nan(llega):
				var sale := q - way * minf(3.0, tramo)
				rampas.append([Vector3(sale.x, _y(sale) + 0.05, sale.y), Vector3(q.x, llega - 0.01, q.y)])
			if hueco != Vector2.INF:
				huecos.append(hueco)
			return true
		if not planner.fits(LotPlanner.rect_polygon(q, Vector2(1.9, 1.0), atan2(way.x, way.y)), 0.0, 1.0):
			return false
	return false


## Una vereda a nivel que sale de la escalera `s`, con casas del lado alto, hasta donde quepa
func _hilera(s: Vector2, normal: Vector2, medio: float) -> bool:
	var p := s + normal * (medio + 0.1)
	var nivel := _y(p)
	var rumbo := normal
	var ruta: Array[Vector3] = [Vector3(p.x, nivel + 0.07, p.y)]
	var fijos := [true]
	var previo := NAN
	var casas := 0
	var ocupa: Array[PackedVector2Array] = []
	var ultima := 0
	var fallas := 0
	p = _sigue(p, rumbo, nivel, 1.4)
	while casas < 9 and fallas < 3:
		var hecho := false
		var orden := TIRAS.duplicate()
		orden.sort_custom(func(x: String, y: String) -> bool: return hash([x, roundi(p.x)]) < hash([y, roundi(p.x)]))
		# Donde no cabe una hilera entera va una casa sola, alternando tres techos
		orden.append(SOLAS[(veredas.size() + casas) % SOLAS.size()])
		for id: String in orden:
			var size := Colonial.planta(id)
			var ancho := size.x - 0.04
			var q := p
			var d := rumbo
			for k in ceili(ancho / 2.0):
				var otro := _sigue(q, d, nivel, ancho / ceilf(ancho / 2.0))
				d = (otro - q).normalized()
				q = otro
			var e := (q - p).normalized()
			if e.dot(rumbo) < (0.72 if casas > 0 else 0.25):
				continue
			q = p + e * ancho
			var medio_ := (p + q) * 0.5
			var g := _pendiente(medio_)
			var alto := Vector2(-e.y, e.x)
			if alto.dot(g) < 0.0:
				alto = -alto
			# Piso a la altura de lo más alto que toca la fachada
			var piso := -INF
			var bajo := INF
			for k in 5:
				var frente := p.lerp(q, k / 4.0) + alto * VEREDA
				piso = maxf(piso, _y(frente))
				bajo = minf(bajo, _y(frente - alto * VEREDA * 2.0))
			# De una casa a la siguiente la vereda sube o baja poco, para que se camine de corrido
			if not is_nan(previo) and fallas == 0:
				if piso > previo + 0.6:
					continue
				piso = maxf(piso, previo - 0.6)
			if piso - bajo > 2.3 or absf(piso - nivel) > 1.5:
				continue
			var centro := medio_ + alto * (VEREDA + size.y * 0.5)
			var atras := maxf(_y(centro + alto * size.y * 0.5), maxf(_y(p + alto * (VEREDA + size.y)), _y(q + alto * (VEREDA + size.y))))
			if atras - piso > (DESPLANTE if size.x > 8.0 else 4.6) or _y(centro + alto * size.y * 0.5) < piso - 1.6:
				continue
			var yaw := atan2(-alto.x, -alto.y)
			if not planner.fits(LotPlanner.rect_polygon(centro - alto * VEREDA, Vector2(ancho - 0.3, size.y + VEREDA * 2.0 - 0.1), yaw), 1.4, 1.0):
				continue
			var variante := posmod(hash(Vector2i(centro.round())), 5)
			var modelo := id
			if id == "tira_f" and variante < 3:
				modelo = "tira_mansarda"
			elif id == "tira_g" and variante < 2:
				modelo = "tira_fogon"
			m.edificio(modelo, centro, yaw, "canada", 0.0, false, piso + 0.12)
			ocupa.append(LotPlanner.rect_polygon(centro + alto * (PATIO * 0.5 - VEREDA), Vector2(ancho, size.y + VEREDA * 2.0 + PATIO), yaw))
			# El último punto del andador llega ya a la altura de la casa: sin quiebre junto a la primera puerta
			if not fijos[-1]:
				ruta[-1].y = piso + 0.05
				fijos[-1] = true
			ruta.append(Vector3(p.x + e.x * 0.5, piso + 0.05, p.y + e.y * 0.5))
			ruta.append(Vector3(q.x - e.x * 0.5, piso + 0.05, q.y - e.y * 0.5))
			# Un árbol en el patio de atrás asoma por encima de los techos
			if casas % 2 == 0:
				var tras := centro + alto * (size.y * 0.5 + 1.7) + e * (float(hash(roundi(q.x))) / 4294967296.0 - 0.5) * ancho * 0.6
				b._prop(["fresno_4", "tabachin_3", "fresno_5", "fresno_4"][posmod(roundi(q.x + q.y), 4)], tras, q.x, 0.72)
			fijos.append_array([true, true])
			previo = piso
			rumbo = e
			p = q
			casas += 1
			ultima = ruta.size()
			hecho = true
			break
		if hecho:
			fallas = 0
			continue
		fallas += 1
		var sigue := _sigue(p, rumbo, nivel, 2.6)
		if not planner.fits(LotPlanner.rect_polygon((p + sigue) * 0.5, Vector2(2.2, 2.2), 0.0), 0.6, 1.0):
			break
		rumbo = (sigue - p).normalized()
		p = sigue
		ruta.append(Vector3(p.x, _y(p) + 0.35, p.y))
		fijos.append(false)
	if casas == 0:
		return false
	# Si del otro lado queda cerca otra escalera, la vereda llega hasta ella
	ruta.resize(ultima)
	fijos.resize(ultima)
	var fin := Vector2(ruta[-1].x, ruta[-1].z)
	for otra: Array in escaleras:
		var toca := Geometry2D.get_closest_point_to_segment(fin, otra[0], otra[1])
		if toca.distance_to(fin) < 9.0 and (toca - fin).normalized().dot(rumbo) > 0.5 and absf(_y(toca) - ruta[-1].y) < 2.6:
			ruta.append(Vector3(toca.x, _piso(toca), toca.y))
			fijos.append(true)
			_descanso(toca, otra, (fin - toca).normalized())
			huecos.append(toca.move_toward(fin, float(otra[2])))
			break
	if medio > 0.0:
		# La vereda nace en medio de la escalera, en un descanso con su rampa hacia abajo
		ruta[0].y = _piso(s)
		ruta.push_front(Vector3(s.x, _piso(s), s.y))
		fijos.push_front(true)
		_descanso(s, _escalera_en(s), normal)
		huecos.append(s + normal * medio)
	_empareja(ruta, fijos)
	for polygon in ocupa:
		planner.claim(polygon)
	veredas.append(ruta)
	return true


## Altura de lo que se pisa en `s`: el escalón, si hay, o el cerro
func _piso(s: Vector2) -> float:
	var y := _y(s) + 0.07
	for tendido: Array in _tendidos:
		var a: Vector2 = tendido[0]
		var c: Vector2 = tendido[1]
		if Geometry2D.get_closest_point_to_segment(s, a, c).distance_to(s) < 0.6:
			var altos: PackedVector2Array = tendido[2]
			var alto := altos[clampi(int((s - a).dot((c - a).normalized()) / a.distance_to(c) * altos.size()), 0, altos.size() - 1)]
			y = maxf(y, (alto.x + alto.y) * 0.5)
	return y


func _escalera_en(s: Vector2) -> Array:
	var mejor: Array = escaleras[0]
	for otra: Array in escaleras:
		if Geometry2D.get_closest_point_to_segment(s, otra[0], otra[1]).distance_squared_to(s) < Geometry2D.get_closest_point_to_segment(s, mejor[0], mejor[1]).distance_squared_to(s):
			mejor = otra
	return mejor


## La vereda cruza la escalera a nivel y del lado de abajo queda en alto: una rampa junta el canto con el piso
func _descanso(s: Vector2, escalera: Array, hacia: Vector2) -> void:
	var way := ((escalera[1] as Vector2) - (escalera[0] as Vector2)).normalized()
	if _y(s + way) > _y(s - way):
		way = -way
	var nivel := _piso(s)
	# Tan ancha como la mitad de la escalera que cruza la vereda
	for lado: float in [0.0, maxf(0.0, float(escalera[2]) - VEREDA)]:
		var canto := s + way * (VEREDA - 0.1) + hacia * lado
		for k in range(1, 14):
			var pie := canto + way * k * 0.5
			if nivel - k * 0.5 * 0.8 <= _piso(pie) - 0.04:
				rampas.append([Vector3(canto.x, nivel - 0.01, canto.y), Vector3(pie.x, _piso(pie) - 0.05, pie.y)])
				break
		if float(escalera[2]) < VEREDA + 0.2:
			return


## La punta suelta de una vereda baja al cerro con una rampa en su mismo rumbo, o hacia un lado si no cabe
func _remata(ruta: Array) -> void:
	for punta: Array in [[ruta[0], ruta[1]], [ruta[-1], ruta[-2]]]:
		var p := Vector2(punta[0].x, punta[0].z)
		var sobre := false
		for escalera: Array in escaleras:
			sobre = sobre or Geometry2D.get_closest_point_to_segment(p, escalera[0], escalera[1]).distance_to(p) < float(escalera[2]) + 0.3
		if sobre:
			continue
		var rumbo := (p - Vector2(punta[1].x, punta[1].z)).normalized()
		var nivel: float = punta[0].y - 0.01
		for giro: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.57, -1.57]:
			var way := rumbo.rotated(giro)
			var largo := 0.0
			for k in range(1, 12):
				var pie := p + way * k * 0.5
				if absf(nivel - _y(pie)) <= k * 0.5 * 0.7:
					largo = k * 0.5
					break
			if largo == 0.0:
				continue
			var pie := p + way * largo
			if largo > 0.5 and not planner.fits(LotPlanner.rect_polygon(p + way * (largo * 0.5 + 0.4), Vector2(1.8, largo), atan2(way.x, way.y)), 0.0, 1.0) and absf(giro) < 1.5:
				continue
			rampas.append([Vector3(p.x, nivel, p.y), Vector3(pie.x, _y(pie) + 0.01, pie.y)])
			planner.claim(LotPlanner.rect_polygon(p + way * (largo * 0.5 + 0.4), Vector2(1.8, largo), atan2(way.x, way.y)))
			break


## Entre una casa y otra (o la escalera) la vereda sube parejo, sin seguir los brincos del cerro
static func _empareja(ruta: Array[Vector3], fijos: Array) -> void:
	var desde := 0
	for i in range(1, ruta.size()):
		if not fijos[i]:
			continue
		var largo := 0.0
		for k in range(desde + 1, i + 1):
			largo += Vector2(ruta[k].x - ruta[k - 1].x, ruta[k].z - ruta[k - 1].z).length()
		var va := 0.0
		for k in range(desde + 1, i):
			va += Vector2(ruta[k].x - ruta[k - 1].x, ruta[k].z - ruta[k - 1].z).length()
			ruta[k].y = lerpf(ruta[desde].y, ruta[i].y, va / largo)
		desde = i


## Avanza por la curva de nivel sin perder la altura de salida
func _sigue(p: Vector2, rumbo: Vector2, nivel: float, paso: float) -> Vector2:
	var g := _pendiente(p)
	if g.length() < 0.05:
		return p + rumbo * paso
	var t := Vector2(-g.y, g.x).normalized()
	if t.dot(rumbo) < 0.0:
		t = -t
	t = rumbo.slerp(t, 0.7) if rumbo.dot(t) > -0.9 else rumbo
	var corrige := (g / g.length_squared() * (nivel - _y(p))).limit_length(paso * 0.35)
	return p + (t * paso + corrige).normalized() * paso


# --- Piso ---------------------------------------------------------------------------------------

func _malla(p: Vector2) -> SurfaceTool:
	var key := Vector2i((p / 150.0).floor())
	if not _celdas.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_celdas[key] = st
	return _celdas[key]


func _cuadro(st: SurfaceTool, a: Vector3, c: Vector3, d: Vector3, e: Vector3, n: Vector3, tono: float) -> void:
	st.set_color(Color(tono, tono, tono))
	st.set_normal(n)
	var orden: Array = [a, c, d, a, d, e]
	if (d - a).cross(c - a).dot(n) < 0.0:
		orden = [a, d, c, a, e, d]
	for q: Vector3 in orden:
		st.add_vertex(q)


func _escalones(a: Vector2, c: Vector2, half: float) -> void:
	var largo := a.distance_to(c)
	var way := (c - a) / largo
	var lado := Vector2(-way.y, way.x) * half
	var n := ceili(largo / 0.42)
	var antes := Vector2(NAN, NAN)
	var w3 := Vector3(way.x, 0, way.y)
	var altos := PackedVector2Array()
	for k in n:
		var p := a.lerp(c, float(k) / n)
		var q := a.lerp(c, float(k + 1) / n)
		var alto := Vector2(maxf(_y(p - lado), _y(q - lado)), maxf(_y(p + lado), _y(q + lado))) + Vector2.ONE * 0.03
		# En las dos puntas cada orilla llega al ras de su suelo, y en medio el escalón va a nivel
		var plano := smoothstep(0.0, minf(6.0, largo * 0.4), minf(k, n - 1 - k) * largo / n)
		altos.append(alto.lerp(Vector2.ONE * maxf(alto.x, alto.y), plano))
	# Donde el cerro brinca, los peldaños de abajo se levantan: ninguno queda más parado de lo que se sube
	var tope := Vector2.ONE * 0.74 * largo / n
	for k in range(1, n):
		altos[k] = altos[k].max(altos[k - 1] - tope)
	for k in range(n - 2, -1, -1):
		altos[k] = altos[k].max(altos[k + 1] - tope)
	# Si la punta quedó levantada, una rampa corta la baja al piso
	for punta: Array in [[a, -way, altos[0]], [c, way, altos[n - 1]]]:
		var alto: float = maxf(punta[2].x, punta[2].y)
		if alto - _y(punta[0]) < 0.12:
			continue
		for k in range(1, 14):
			var pie: Vector2 = punta[0] + punta[1] * k * 0.3
			if alto - k * 0.3 * 0.8 <= _y(pie) + 0.02:
				rampas.append([Vector3(punta[0].x, alto, punta[0].y), Vector3(pie.x, _y(pie) + 0.02, pie.y)])
				break
	_tendidos.append([a, c, altos])
	for k in n:
		var p := a.lerp(c, float(k) / n)
		var q := a.lerp(c, float(k + 1) / n)
		var izq := altos[k].x
		var der := altos[k].y
		var st := _malla(p)
		var v := [Vector3(p.x - lado.x, izq, p.y - lado.y), Vector3(q.x - lado.x, izq, q.y - lado.y), Vector3(q.x + lado.x, der, q.y + lado.y), Vector3(p.x + lado.x, der, p.y + lado.y)]
		_cuadro(st, v[0], v[1], v[2], v[3], Vector3.UP, 1.0 if k % 2 else 0.94)
		var baja := Vector3.DOWN * 0.9
		var l3 := Vector3(lado.x, 0, lado.y).normalized()
		_cuadro(st, v[3], v[2], v[2] + baja, v[3] + baja, l3, 0.7)
		_cuadro(st, v[0], v[1], v[1] + baja, v[0] + baja, -l3, 0.7)
		if not is_nan(antes.x):
			var a0 := Vector3(v[0].x, antes.x, v[0].z)
			var a3 := Vector3(v[3].x, antes.y, v[3].z)
			if absf(antes.x - izq) + absf(antes.y - der) > 0.01:
				_cuadro(st, v[0], v[3], a3, a0, -w3 if izq + der > antes.x + antes.y else w3, 0.78)
			# Se pisa una rampa lisa que pasa por en medio de los escalones
			var atras := (p - a.lerp(c, float(k - 1) / n))
			var b0 := Vector3(v[0].x - atras.x, antes.x, v[0].z - atras.y)
			var b3 := Vector3(v[3].x - atras.x, antes.y, v[3].z - atras.y)
			_pisadas.append_array([b0, v[0], v[3], b0, v[3], b3])
			_orilla(_pisadas, b0, v[0], -l3)
			_orilla(_pisadas, b3, v[3], l3)
		if k == n - 1:
			_pisadas.append_array([v[0], v[1], v[2], v[0], v[2], v[3]])
		antes = Vector2(izq, der)


## Donde el canto queda bajo, un chaflán que no se ve deja subir y bajar por la orilla: al personaje lo
## detiene hasta un canto de siete centímetros
func _orilla(formas: PackedVector3Array, a: Vector3, c: Vector3, fuera: Vector3) -> void:
	var partes := maxi(1, ceili(a.distance_to(c) / 1.5))
	for k in partes:
		var p := a.lerp(c, float(k) / partes)
		var q := a.lerp(c, float(k + 1) / partes)
		var pies: Array[Vector3] = []
		for v: Vector3 in [p, q]:
			var alto := v.y - _y(Vector2(v.x, v.z))
			for _vez in 3:
				var pie := v + fuera * maxf(alto, 0.0) * 2.1
				alto = v.y - _y(Vector2(pie.x, pie.z))
			if alto > 0.55 or alto < 0.0:
				break
			pies.append(v + fuera * (alto + 0.03) * 2.1 + Vector3.DOWN * (alto + 0.03))
		if pies.size() == 2:
			formas.append_array([p, q, pies[1], p, pies[1], pies[0]])


func cerrar() -> void:
	for ruta: Array in veredas:
		_remata(ruta)
	var formas := _pisadas
	for ruta: Array in veredas + rampas:
		var izq: Array[Vector3] = []
		var der: Array[Vector3] = []
		for i in ruta.size():
			var va := (ruta[mini(i + 1, ruta.size() - 1)] as Vector3) - (ruta[maxi(i - 1, 0)] as Vector3)
			var l := Vector3(-va.z, 0, va.x).normalized() * VEREDA
			izq.append(ruta[i] - l)
			der.append(ruta[i] + l)
		for i in range(1, ruta.size()):
			var st := _malla(Vector2(ruta[i].x, ruta[i].z))
			_cuadro(st, izq[i - 1], izq[i], der[i], der[i - 1], Vector3.UP, 0.97)
			formas.append_array([izq[i - 1], izq[i], der[i], izq[i - 1], der[i], der[i - 1]])
			var baja := Vector3.DOWN * 2.6
			var l3: Vector3 = (der[i] - (ruta[i] as Vector3)).normalized()
			_orilla(formas, der[i - 1], der[i], l3)
			_orilla(formas, izq[i - 1], izq[i], -l3)
			_cuadro(st, der[i - 1], der[i], der[i] + baja, der[i - 1] + baja, l3, 0.62)
			_cuadro(st, izq[i - 1], izq[i], izq[i] + baja, izq[i - 1] + baja, -l3, 0.62)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = preload("res://assets/city/coast/concrete_pavement_02_diff_4k.jpg")
	mat.albedo_color = Color(0.93, 0.87, 0.76)
	mat.vertex_color_use_as_albedo = true
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.24
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for key: Vector2i in _celdas:
		var node := MeshInstance3D.new()
		node.mesh = (_celdas[key] as SurfaceTool).commit()
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 420.0
		node.set_meta("movil", true)
		b.add_child(node)
	if formas.is_empty():
		return
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(formas)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.name = "Veredas"
	body.add_child(collider)
	b.add_child(body)
