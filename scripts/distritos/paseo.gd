extends "res://scripts/ciudad_obra.gd"

## Paseo del Cobre. Las manzanas salen de recortar el distrito con las calles: cada una se cierra con casas por las
## orillas, una esquina hecha a su ángulo en cada punta y un patio en medio. Lo único (teatro, banco, hotel, pasaje,
## casino, correos, cine, parque) está puesto a mano y sus plazas se recortan antes, para que las casas las rodeen.

const Trazo := preload("res://scripts/distritos/paseo_trazo.gd")
const PIEDRA := Color("b3aa9b")
const PIEDRA_CLARA := Color("c9c1b1")
const PASTO := Color("60793f")

## Banqueta de cada calle; las demás llevan 4
const BANQUETAS := {"Calzada del Puente": 14.0, "Avenida de la Ópera": 8.0, "Ronda Real": 5.0, "Avenida de los Tilos": 7.0, "Avenida de los Cisnes": 5.0, "Avenida de las Magnolias": 5.0, "Ronda del Palacio": 5.0}
## Qué casas lleva cada calle: grupo -> peso
const MEZCLAS := {
	"Calzada del Puente": {"piedra": 5, "neo": 5, "nuevo": 2, "deco": 0.8, "color": 0.5},
	"Avenida de la Ópera": {"piedra": 5, "neo": 4, "nuevo": 2},
	"Ronda Real": {"piedra": 4, "nuevo": 2.5, "ladrillo": 2, "color": 2, "deco": 1.6, "neo": 1},
	"Avenida de los Tilos": {"piedra": 3, "neo": 2, "deco": 2.4, "nuevo": 2, "ladrillo": 1},
	"Avenida de las Magnolias": {"nuevo": 3, "color": 3, "ladrillo": 2, "piedra": 1.6, "deco": 0.8, "colada": 0.8},
	"Avenida de los Cisnes": {"piedra": 3, "nuevo": 3, "deco": 1.6, "color": 1.2, "neo": 1},
	"Ronda del Palacio": {"piedra": 4, "neo": 3, "nuevo": 2, "color": 0.8},
	"Diagonal de los Plateros": {"color": 3.5, "nuevo": 2, "piedra": 2, "ladrillo": 1.6, "colada": 0.6},
	"Diagonal de la Concordia": {"nuevo": 3, "piedra": 2.4, "deco": 2, "color": 1.6, "ladrillo": 1},
	"Calle de los Músicos": {"piedra": 3, "nuevo": 2.4, "color": 1.6, "neo": 1.4},
	"Calle de los Naranjos": {"color": 5, "ladrillo": 2, "nuevo": 1.6, "colada": 1.4},
	"Calle de los Joyeros": {"color": 4.4, "ladrillo": 2.4, "nuevo": 1.6, "piedra": 1.2, "colada": 1.6},
	"plaza": {"piedra": 3, "neo": 3, "nuevo": 2.4, "color": 1},
	"canto": {"color": 4, "ladrillo": 2, "piedra": 1.5, "nuevo": 1, "colada": 1},
	"": {"piedra": 2.4, "color": 3, "ladrillo": 2.2, "nuevo": 2, "deco": 0.8, "neo": 0.6, "colada": 0.5},
}
## Tres plazas redondas en los cruces de diagonales: [grados sobre la Ronda Real, radio]
const ESTRELLAS := [[180.0, 47.0], [210.0, 35.0], [120.0, 36.0]]

class Via:
	var nombre := ""
	var linea := PackedVector2Array()
	var media := 5.0
	var banqueta := 4.0

var vias: Array[Via] = []
## Recortes a mano: [polígono, "plaza" (las casas la miran) o "ciego" (medianera)]
var recortes: Array[Array] = []
## Puntas de manzana que ya tienen dueño: [cerca de aquí, modelo]
var puntas: Array[Array] = []
## Manzanas sin casas, por un punto de adentro
var jardines: Array[Vector2] = []
## Mobiliario que se repite: nombre -> [Transform3D]; se dibuja por montones en vivir()
var muebles := {}
var luces: Array[Vector3] = []
## Lugares que no se deben tapar con árboles: frentes de edificios
var despejes: Array[PackedVector2Array] = []
var estrella: Vector2


func es_agua(p: Vector2) -> bool:
	return Trazo.lago(p) < 1.12 and Trazo.isla(p) > Trazo.ISLA_RADIO + 1.0


func armar() -> void:
	estrella = Trazo.real(180.0)
	_junta_vias()
	_puerta()
	_paseo()
	_opera()
	_flores()
	_concordia()
	_musas()
	_cine()
	_parque()
	_manzanas()
	_arboladas()
	_plazas_redondas()
	_jardin_del_cerro()
	_huertas()


# --- Calles y manzanas ----------------------------------------------------------------------

func _junta_vias() -> void:
	var medias := {}
	for item: Array in trazo.calles():
		medias[item[0]] = item[2]
	for nombre: String in ["Calzada del Puente", "Ronda Real", "Ronda del Palacio", "Calle Real 4", "Calle Real 5", "Calle Real 7", "Calle Real 8"] + medias.keys():
		var linea := calle(nombre)
		if linea.size() < 2:
			continue
		var v := Via.new()
		v.nombre = nombre
		v.media = medias.get(nombre, 7.0 if nombre in ["Calzada del Puente", "Ronda Real"] else 5.0)
		v.banqueta = BANQUETAS.get(nombre, 4.0)
		# Sólo el pedazo que pasa por aquí
		for p in linea:
			var a := rad_to_deg(fposmod(Trazo.angulo(p), TAU))
			if a > 88.0 and a < 272.0 and p.distance_to(GranPlata.CENTRO) > 120.0 and GranPlata.del_muro(2, p) < 60.0:
				v.linea.append(p)
		vias.append(v)


func via(nombre: String) -> Via:
	for v in vias:
		if v.nombre == nombre:
			return v
	return null


static func area(pol: PackedVector2Array) -> float:
	var s := 0.0
	for i in pol.size():
		s += pol[i].cross(pol[(i + 1) % pol.size()])
	return s * 0.5


static func medio(pol: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for p in pol:
		c += p
	return c / pol.size()


static func circulo(c: Vector2, r: float, n := 28) -> PackedVector2Array:
	var pol := PackedVector2Array()
	for i in n:
		pol.append(c + Vector2.from_angle(TAU * i / n) * r)
	return pol


## Rectángulo de `ancho` por `largo` metros que empieza en p y sigue hacia `hacia`
static func solar(p: Vector2, hacia: Vector2, ancho_: float, largo_: float) -> PackedVector2Array:
	var d := hacia.normalized()
	var u := d.orthogonal() * ancho_ * 0.5
	return PackedVector2Array([p - u, p + u, p + u + d * largo_, p - u + d * largo_])


## El distrito menos las calles. extra: lo que se le suma a la media calzada (la banqueta, o nada para el cordón)
func _recorta(con_banqueta: bool) -> Array[PackedVector2Array]:
	var pol := PackedVector2Array()
	for i in 86:
		var a := deg_to_rad(95.5 + 1.988 * i)
		pol.append(GranPlata.polar(GranPlata.eje(2, a) - 40.0, a))
	for i in 86:
		pol.append(GranPlata.polar(Trazo.PALACIO + 3.0, deg_to_rad(264.5 - 1.988 * i)))
	var quedan: Array[PackedVector2Array] = [pol]
	var quita: Array[PackedVector2Array] = []
	for v in vias:
		for banda_ in Geometry2D.offset_polyline(v.linea, v.media + (v.banqueta if con_banqueta else -0.45), Geometry2D.JOIN_MITER, Geometry2D.END_BUTT):
			quita.append(banda_)
	if con_banqueta:
		for item in ESTRELLAS:
			quita.append(circulo(Trazo.real(item[0]), item[1]))
		for item in recortes:
			quita.append(item[0])
	for q in quita:
		var salen: Array[PackedVector2Array] = []
		for p in quedan:
			for s in Geometry2D.clip_polygons(p, q):
				if absf(area(s)) > 60.0:
					salen.append(s)
		quedan = salen
	var limpios: Array[PackedVector2Array] = []
	for p in quedan:
		if area(p) < 0.0:
			p.reverse()
		var fino := PackedVector2Array()
		for i in p.size():
			if fino.is_empty() or fino[-1].distance_to(p[i]) > 0.9:
				fino.append(p[i])
		if fino.size() > 3 and fino[0].distance_to(fino[-1]) < 0.9:
			fino.remove_at(fino.size() - 1)
		if con_banqueta:
			_sin_astillas(fino)
		limpios.append(fino)
	return limpios


## Quita las orillas de menos de 4 m que dejan los recortes; de sus dos puntas se queda la que más dobla
static func _sin_astillas(pol: PackedVector2Array) -> void:
	var i := 0
	while i < pol.size() and pol.size() > 4:
		var n := pol.size()
		var j := (i + 1) % n
		if pol[i].distance_to(pol[j]) > 4.0:
			i += 1
			continue
		var a := absf((pol[i] - pol[(i + n - 1) % n]).angle_to(pol[j] - pol[i]))
		var b := absf((pol[j] - pol[i]).angle_to(pol[(j + 1) % n] - pol[j]))
		pol.remove_at(j if a > b else i)
		i = maxi(0, i - 1)


## Qué hay enfrente de una orilla de manzana: nombre de la calle, "plaza", "ciego" o "borde"
func _da_a(m: Vector2) -> String:
	var gana := "borde"
	var cerca := 1.6
	for v in vias:
		for i in v.linea.size() - 1:
			var d := absf(Geometry2D.get_closest_point_to_segment(m, v.linea[i], v.linea[i + 1]).distance_to(m) - v.media - v.banqueta)
			if d < cerca:
				cerca = d
				gana = v.nombre
	if gana != "borde":
		return gana
	for item in ESTRELLAS:
		if absf(m.distance_to(Trazo.real(item[0])) - float(item[1])) < 1.5:
			return "plaza"
	for item in recortes:
		var pol: PackedVector2Array = item[0]
		for i in pol.size():
			if Geometry2D.get_closest_point_to_segment(m, pol[i], pol[(i + 1) % pol.size()]).distance_to(m) < 0.7:
				return item[1]
	# Las orillas que colindan con Las Quintas también se cierran
	var g := rad_to_deg(fposmod(Trazo.angulo(m), TAU))
	return "canto" if g < 96.2 or g > 263.8 else "borde"


func _manzanas() -> void:
	for pol in _recorta(false):
		_banqueta(pol)
	for pol in _recorta(true):
		if jardines.any(func(p: Vector2) -> bool: return Geometry2D.is_point_in_polygon(p, pol)):
			continue
		_cierra(pol)


## Banqueta con su cordón alrededor de la manzana; el ancho cambia según la calle
func _banqueta(pol: PackedVector2Array) -> void:
	var n := pol.size()
	var anchos: Array[float] = []
	for i in n:
		var m := (pol[i] + pol[(i + 1) % n]) * 0.5
		var w := 0.0
		for v in vias:
			for j in v.linea.size() - 1:
				if absf(Geometry2D.get_closest_point_to_segment(m, v.linea[j], v.linea[j + 1]).distance_to(m) - v.media + 0.45) < 0.9:
					w = maxf(w, v.banqueta + 1.15)
		anchos.append(w)
	var dentro := PackedVector2Array()
	for i in n:
		dentro.append(_inglete(pol, i, anchos[(i + n - 1) % n], anchos[i]))
	for i in n:
		if anchos[i] < 0.1:
			continue
		var j := (i + 1) % n
		var a := pol[i]
		var b := pol[j]
		_tira(a, b, dentro[j], dentro[i], PIEDRA, "losa", 0.10)
		# Cordón de cantera
		var fuera := (b - a).normalized().orthogonal()
		var d := -fuera * 0.32
		if (dentro[i] - a).dot(d) < 0.0:
			d = -d
		_tira(a, b, b + d, a + d, PIEDRA_CLARA, "cal", 0.125)
		var largo_ := a.distance_to(b)
		var v3 := PackedVector3Array()
		var uv := PackedVector2Array()
		var k := maxi(1, ceili(largo_ / 4.0))
		for s in k:
			var p := a.lerp(b, float(s) / k)
			var q := a.lerp(b, float(s + 1) / k)
			var ya := suelo(p)
			var yb := suelo(q)
			for e: Array in [[p, ya - 0.2], [q, yb - 0.2], [q, yb + 0.125], [p, ya - 0.2], [q, yb + 0.125], [p, ya + 0.125]]:
				v3.append(Vector3((e[0] as Vector2).x, e[1], (e[0] as Vector2).y))
				uv.append(Vector2(a.distance_to(e[0]), e[1]))
		triangulos(v3, uv, "cal", PIEDRA_CLARA)


## Vértice i de la manzana corrido hacia adentro: d0 desde la orilla de antes y d1 desde la que sigue
static func _inglete(pol: PackedVector2Array, i: int, d0: float, d1: float) -> Vector2:
	var n := pol.size()
	var a := (pol[i] - pol[(i + n - 1) % n]).normalized()
	var b := (pol[(i + 1) % n] - pol[i]).normalized()
	var na := Vector2(-a.y, a.x)
	var nb := Vector2(-b.y, b.x)
	var det := na.x * nb.y - na.y * nb.x
	if absf(det) < 0.2:
		return pol[i] + (na + nb).normalized() * maxf(d0, d1) * (1.0 if minf(d0, d1) > 0.0 else 0.5)
	return pol[i] + Vector2(d0 * nb.y - d1 * na.y, d1 * na.x - d0 * nb.x) / det


## Cuadro de piso entre cuatro puntos, partido para que siga el terreno
func _tira(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color, capa: String, alza: float) -> void:
	var n := maxi(1, ceili(maxf(a.distance_to(b), d.distance_to(c)) / 4.5))
	var m := maxi(1, ceili(maxf(a.distance_to(d), b.distance_to(c)) / 4.5))
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	for i in n:
		for j in m:
			for e: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var s := float(i + e.x) / n
				var t := float(j + e.y) / m
				var p := a.lerp(b, s).lerp(d.lerp(c, s), t)
				v.append(Vector3(p.x, suelo(p) + alza, p.y))
				uv.append(p)
	triangulos(v, uv, capa, color)


## Rodea la manzana de casas: primero las esquinas y luego cada orilla, medida para que no sobre ni falte
func _cierra(pol: PackedVector2Array) -> void:
	var n := pol.size()
	var esquinas: Array[int] = []
	for i in n:
		var a := pol[i] - pol[(i + n - 1) % n]
		var b := pol[(i + 1) % n] - pol[i]
		if absf(a.angle_to(b)) > deg_to_rad(15.0):
			esquinas.append(i)
	if esquinas.size() < 3:
		return
	var lados: Array[Dictionary] = []
	for k in esquinas.size():
		var linea := PackedVector2Array([pol[esquinas[k]]])
		var i := esquinas[k]
		while i != esquinas[(k + 1) % esquinas.size()]:
			i = (i + 1) % n
			linea.append(pol[i])
		var m := en(linea, largo(linea) * 0.5)[0]
		lados.append({"linea": linea, "da": _da_a(m), "desde": 0.0, "hasta": largo(linea), "largo": largo(linea)})
	_cabezas(lados)
	for k in lados.size():
		var antes: Dictionary = lados[(k + lados.size() - 1) % lados.size()]
		var ahora: Dictionary = lados[k]
		var la: PackedVector2Array = antes["linea"]
		var lb: PackedVector2Array = ahora["linea"]
		var v := lb[0]
		var d0 := (la[-1] - la[-2]).normalized()
		var d1 := (lb[1] - lb[0]).normalized()
		var angulo_ := 180.0 - rad_to_deg(d0.angle_to(d1))
		var cierra_a: bool = antes["da"] in ["ciego", "borde"]
		var cierra_b: bool = ahora["da"] in ["ciego", "borde"]
		if angulo_ > 180.0 or (cierra_a and cierra_b) or ahora.has("sin_punta"):
			continue
		if cierra_a or cierra_b:
			# Contra una medianera a la que le falta escuadra
			if angulo_ < 84.0:
				var mete := 11.0 / tan(deg_to_rad(angulo_))
				if cierra_a:
					ahora["desde"] = mete
				else:
					antes["hasta"] = float(antes["hasta"]) - mete
			continue
		var ala := _esquina(v, d0, d1, angulo_, minf(antes["largo"], ahora["largo"]))
		if ala < 0.0:
			# No cupo ninguna: las orillas empiezan donde ya no se estorban
			ala = 12.5 / tan(deg_to_rad(clampf(angulo_, 24.0, 178.0)) * 0.5)
		antes["hasta"] = float(antes["hasta"]) - ala
		ahora["desde"] = maxf(ahora["desde"], ala)
	for lado: Dictionary in lados:
		if lado["da"] in ["ciego", "borde"] or lado.has("hecho"):
			continue
		if lado["da"] == "Calle de los Embajadores":
			_embajadas(lado)
		else:
			_orilla(lado["linea"], lado["desde"], lado["hasta"], lado["da"])
	_patio(pol, lados.any(func(l: Dictionary) -> bool: return l["da"] == "Calle de los Embajadores"))


## Las cuñas angostas se cierran con una sola casa de tres fachadas: la punta de dos calles, o la orilla corta que
## da a una plaza entre dos calles
func _cabezas(lados: Array[Dictionary]) -> void:
	var n := lados.size()
	for k in n:
		var a: Dictionary = lados[k]
		# La orilla de la plaza puede venir partida en dos o tres tramos
		var plaza: Array[Dictionary] = []
		var b: Dictionary = lados[(k + 1) % n]
		var suma := 0.0
		while b["da"] == "plaza" and suma + float(b["largo"]) < 38.0 and plaza.size() < 4:
			plaza.append(b)
			suma += float(b["largo"])
			b = lados[(k + 1 + plaza.size()) % n]
		if a == b or a["da"] in ["ciego", "borde", "plaza"] or b["da"] in ["ciego", "borde", "plaza"]:
			continue
		var la: PackedVector2Array = a["linea"]
		var lb: PackedVector2Array = b["linea"]
		var d0 := (la[-1] - la[-2]).normalized()
		var d1 := (lb[1] - lb[0]).normalized()
		var cuna := 180.0 - rad_to_deg(d0.angle_to(d1))
		if d0.angle_to(d1) < 0.0 or cuna > (121.0 if not plaza.is_empty() else 41.0) or cuna < 13.0:
			continue
		var punta: Variant = Geometry2D.line_intersects_line(la[-1], d0, lb[0], d1)
		if punta == null or puntas.any(func(item: Array) -> bool: return la[-1].distance_to(item[0]) < 14.0 or lb[0].distance_to(item[0]) < 14.0):
			continue
		var eje := (d1 - d0).normalized()
		var medio_ := deg_to_rad(cuna * 0.5)
		# A qué distancia de la punta ya no estorba la plaza
		var minimo := maxf((la[-1] - (punta as Vector2)).dot(eje), (lb[0] - (punta as Vector2)).dot(eje))
		var lista := grupo("cabeza").filter(func(x: String) -> bool: return absf(float(modelos[x]["ang"]) - cuna) < 9.0)
		var mejor := ""
		var pena := INF
		var donde := 0.0
		for nombre: String in lista:
			var lejos := float(modelos[nombre]["frente"]) * 0.5 / tan(medio_)
			var cerca := 500.0
			for q: Vector2 in _usos.get(nombre, []):
				cerca = minf(cerca, q.distance_to(punta))
			var cuesta := maxf(0.0, minimo - lejos) * 9.0 + maxf(0.0, lejos - minimo) + absf(float(modelos[nombre]["ang"]) - cuna) * 1.5 + (400.0 if cerca < 60.0 else 40.0 - cerca * 0.08)
			if cuesta < pena:
				pena = cuesta
				mejor = nombre
				donde = maxf(lejos, minimo + 0.3)
		if mejor == "":
			continue
		var p: Vector2 = (punta as Vector2) + eje * donde
		# Las calles curvas se meten a la cuña: se recorre hacia atrás hasta librar la banqueta
		var ancho_ := eje.orthogonal() * float(modelos[mejor]["frente"]) * 0.5
		var libre := false
		for i in 16:
			libre = true
			for atras: float in [0.0, 4.0, 8.0, 12.0]:
				for lado_calle: float in [-1.0, 1.0]:
					if StreetPlan.street_distance(p + eje * atras + (ancho_ + eje.orthogonal() * tan(medio_) * atras) * lado_calle) < 7.8:
						libre = false
			if libre:
				break
			p += eje
			donde += 1.0
		if not libre:
			continue
		var frente := -eje
		var lado_ := float(modelos[mejor]["lado"])
		var y := maxf(suelo(p), maxf(suelo(p + eje * 6.0 + eje.orthogonal() * 8.0), suelo(p + eje * 6.0 - eje.orthogonal() * 8.0)))
		_planta(mejor, p, frente, y)
		var u := eje.orthogonal() * float(modelos[mejor]["frente"]) * 0.5
		var abre := eje.orthogonal() * tan(medio_) * 9.0
		_tira(p - u - eje * 0.4, p + u - eje * 0.4, p + u + abre + eje * 9.0, p - u - abre + eje * 9.0, PIEDRA, "losa", 0.145)
		aparta(p + eje * 7.0, eje, Vector2(6.5, float(modelos[mejor]["frente"]) * 0.5))
		# Lo que ocupa sobre cada calle, medido desde la punta de cada orilla
		var s := (donde / cos(medio_)) + lado_
		a["hasta"] = float(a["hasta"]) - (s - (la[-1] - (punta as Vector2)).length())
		b["desde"] = s - (lb[0] - (punta as Vector2)).length()
		b["sin_punta"] = true
		for tramo in plaza:
			tramo["hecho"] = true
			tramo["sin_punta"] = true


func _esquina(v: Vector2, d0: Vector2, d1: Vector2, angulo_: float, corto: float) -> float:
	var elegido := ""
	for item in puntas:
		if v.distance_to(item[0]) < 14.0:
			elegido = item[1]
	var na := Vector2(d0.y, -d0.x)
	var nb := Vector2(d1.y, -d1.x)
	var frente := (na + nb).normalized()
	var lista: Array[String] = []
	if elegido != "":
		lista.append(elegido)
	else:
		var falta := 9.5
		for nombre in grupo("esquina"):
			if absf(float(modelos[nombre]["ang"]) - angulo_) < falta and float(modelos[nombre]["ala"]) < corto * 0.62:
				lista.append(nombre)
		# Las de mejor ángulo primero, y entre parecidas la que esté más lejos de su igual
		lista.sort_custom(func(a: String, b: String) -> bool: return _pena(a, angulo_, v) < _pena(b, angulo_, v))
	for nombre in lista:
		if _repetida(nombre, v, 60.0) and elegido == "":
			continue
		var ala: float = modelos[nombre]["ala"]
		var libre := true
		for w: Array in [[-d0, na], [d1, nb]]:
			var c: Vector2 = v + (w[0] as Vector2) * ala * 0.55 - (w[1] as Vector2) * 5.0
			if ocupado(c, w[0], Vector2(ala * 0.42, 4.4)) or not trazo.contiene(c) or pisa_muro(c):
				libre = false
		if not libre:
			_rechaza("esquina")
			continue
		var y := -INF
		for p: Vector2 in [v + frente * -2.0, v - d0 * ala, v + d1 * ala, v - d0 * ala * 0.5, v + d1 * ala * 0.5]:
			y = maxf(y, suelo(p))
		aparta(v - d0 * ala * 0.5 - na * 5.8, d0, Vector2(ala * 0.5 - 0.1, 5.8))
		aparta(v + d1 * ala * 0.5 - nb * 5.8, d1, Vector2(ala * 0.5 - 0.1, 5.8))
		_tira(v - d0 * ala - na * 0.8, v - na * 0.8, v - na * 4.6, v - d0 * ala - na * 4.6, PIEDRA, "losa", 0.105)
		_tira(v - nb * 0.8, v + d1 * ala - nb * 0.8, v + d1 * ala - nb * 4.6, v - nb * 4.6, PIEDRA, "losa", 0.108)
		_planta(nombre, v, frente, y)
		return ala
	return -1.0


func _pena(nombre: String, angulo_: float, v: Vector2) -> float:
	var lejos := 400.0
	for q: Vector2 in _usos.get(nombre, []):
		lejos = minf(lejos, q.distance_to(v))
	return absf(float(modelos[nombre]["ang"]) - angulo_) * 14.0 - lejos


## Pone un modelo donde ya se sabe que cabe
func _planta(nombre: String, p: Vector2, frente: Vector2, y: float, tinte_ := Color(-1, 0, 0)) -> void:
	var f := frente.normalized()
	puestas.append([nombre, Transform3D(Basis(Vector3(f.y, 0, -f.x), Vector3.UP, Vector3(f.x, 0, f.y)), Vector3(p.x, y, p.y)), tinte() if tinte_.r < 0.0 else tinte_])
	if not _usos.has(nombre):
		_usos[nombre] = []
	(_usos[nombre] as Array).append(p)


func _de(mezcla: Dictionary) -> Array[String]:
	var total := 0.0
	for g: String in mezcla:
		total += float(mezcla[g])
	var t := rng.randf() * total
	for g: String in mezcla:
		t -= float(mezcla[g])
		if t <= 0.0:
			return grupo(g)
	return grupo(mezcla.keys()[0])


func _orilla(linea: PackedVector2Array, desde: float, hasta: float, da: String) -> void:
	var mezcla: Dictionary = MEZCLAS.get(da, MEZCLAS[""])
	var s := desde
	var tranquila: bool = da not in ["Calzada del Puente", "Avenida de la Ópera", "plaza"]
	var seguidas := 0
	var fallas := 0
	while hasta - s > 4.5 and fallas < 30:
		var falta := hasta - s
		var p := en(linea, s + minf(6.0, falta * 0.5))[0]
		if tranquila and seguidas > 3 and falta > 40.0 and rng.randf() < 0.13:
			# Respiro: la reja de un patio, con árboles atrás
			if _pega(linea, s, "reja", 1.0):
				s += ancho("reja") + 0.1
				seguidas = 0
				continue
		var tanda: Array[String] = []
		if falta > 36.0:
			var lista := _de(mezcla)
			lista = lista.filter(func(x: String) -> bool: return not _repetida(x, p, 62.0))
			if lista.is_empty():
				lista = grupo(["piedra", "color", "nuevo", "ladrillo"]).filter(func(x: String) -> bool: return not _repetida(x, p, 45.0))
			if lista.is_empty():
				s += 3.0
				fallas += 1
				continue
			tanda.append(elige(lista, p, 95.0))
		else:
			tanda = _justas(falta, mezcla, p)
			if tanda.is_empty():
				break
		var suma := 0.0
		for nombre in tanda:
			suma += ancho(nombre) + 0.04
		var estira := clampf(falta / suma, 0.86, 1.14) if falta <= 36.0 else 1.0
		for nombre in tanda:
			if _pega(linea, s, nombre, estira):
				seguidas += 1
				s += ancho(nombre) * estira + 0.04
			else:
				fallas += 1
				s += 2.0
				break


## Una o dos casas que entre las dos midan lo que falta
func _justas(falta: float, mezcla: Dictionary, p: Vector2) -> Array[String]:
	var lista: Array[String] = []
	for g: String in mezcla:
		for nombre in grupo(g):
			if not _repetida(nombre, p, 48.0):
				lista.append(nombre)
	for g: String in ["color", "piedra", "nuevo", "ladrillo"]:
		if not mezcla.has(g):
			for nombre in grupo(g):
				if not _repetida(nombre, p, 48.0):
					lista.append(nombre)
	var mejor: Array[String] = []
	var error := 3.2 if falta < 9.0 else 99.0
	for i in lista.size():
		var a := ancho(lista[i])
		var e := absf(a - falta) + rng.randf() * 0.5
		if e < error:
			error = e
			mejor = [lista[i]]
		if falta < 14.0:
			continue
		for j in range(i + 1, lista.size()):
			var b := a + ancho(lista[j])
			e = absf(b - falta) + rng.randf() * 0.5
			if e < error:
				error = e
				mejor = [lista[i], lista[j]]
			if falta > 25.0 and b < falta - 6.0:
				for k in range(j + 1, lista.size(), 3):
					e = absf(b + ancho(lista[k]) - falta) + rng.randf() * 0.5
					if e < error:
						error = e
						mejor = [lista[i], lista[j], lista[k]]
	return mejor


## Una casa sobre la orilla de la manzana, estirada a lo largo para que cierre
func _pega(linea: PackedVector2Array, s: float, nombre: String, estira: float) -> bool:
	var w := ancho(nombre) * estira
	var a := en(linea, s)[0]
	var b := en(linea, s + w)[0]
	var d := (b - a).normalized()
	var fuera := Vector2(d.y, -d.x)
	var p := (a + b) * 0.5 - fuera * rng.randf_range(0.0, 0.22)
	if not pon(nombre, p, fuera, {"margen": -1.0, "calle": 0.8, "pendiente": 4.4}):
		return false
	var t: Transform3D = puestas[-1][1]
	t.basis.x *= estira
	puestas[-1][1] = t
	if nombre.begins_with("neo"):
		# Los portales se caminan: el piso de la banqueta sigue hasta el fondo
		_tira(a - fuera * 0.8, b - fuera * 0.8, b - fuera * 4.6, a - fuera * 4.6, PIEDRA, "losa", 0.11)
	return true


## Lo de adentro. Chico: patio con fuente y árboles. Grande: una privada, con casas bajas viendo a un jardín
func _patio(pol: PackedVector2Array, solo_jardin: bool) -> void:
	var grava := Color("b8a582")
	for corazon in Geometry2D.offset_polygon(pol, -34.0, Geometry2D.JOIN_MITER):
		if solo_jardin or absf(area(corazon)) < 700.0:
			continue
		if area(corazon) < 0.0:
			corazon.reverse()
		var n := corazon.size()
		for i in n:
			var a := corazon[i]
			var b := corazon[(i + 1) % n]
			var d := (b - a).normalized()
			var mira := Vector2(-d.y, d.x)
			var s := 1.0
			while s < a.distance_to(b) - 7.0:
				if rng.randf() < 0.55:
					_arbol(rng.randi() % 5, a + d * (s + 4.0) - mira * 5.0, 1.0)
					s += 8.5
					continue
				var nombre := elige(grupo("patio"), a + d * s, 70.0)
				var w := ancho(nombre)
				if s + w > a.distance_to(b) + 1.0:
					break
				if pon(nombre, a + d * (s + w * 0.5) - mira * rng.randf_range(0.0, 1.6), mira, {"igual": 35.0, "margen": -0.2, "pendiente": 4.0}):
					s += w + (0.1 if rng.randf() < 0.7 else 4.0)
				else:
					s += 2.5
		for jardin in Geometry2D.offset_polygon(corazon, -3.2, Geometry2D.JOIN_MITER):
			if absf(area(jardin)) < 260.0:
				continue
			var vuelta := jardin.duplicate()
			vuelta.append(vuelta[0])
			banda(vuelta, -1.4, 1.4, "cal", grava, NAN, 0.07)
			for fila in Geometry2D.offset_polygon(jardin, -4.6, Geometry2D.JOIN_MITER):
				fila.append(fila[0])
				var total := largo(fila)
				var k := 0
				while k * 9.0 < total:
					var q := en(fila, k * 9.0)
					if k % 5 == 2:
						_banca(q[0], q[1].orthogonal())
					elif k % 5 == 4:
						mueble("farola_0", q[0], q[1])
					else:
						_arbol([0, 2, 3, 4, 1][(k / 5 + n) % 5], q[0], 1.05)
					k += 1
	for dentro in Geometry2D.offset_polygon(pol, -14.5, Geometry2D.JOIN_MITER):
		var a := absf(area(dentro))
		if a < 90.0:
			continue
		var c := medio(dentro)
		if a < 20000.0 and Geometry2D.is_point_in_polygon(c, dentro) and pon(["fuente_0", "fuente_1", "fuente_2", "estatua_b", "estatua_d"][rng.randi() % 5], c, Vector2.DOWN, {"igual": 60.0, "margen": 0.4}):
			var r := minf(7.5, sqrt(a) * 0.26)
			piso(circulo(c, r, 16), "cal", grava, NAN, 0.08)
			if r > 5.0:
				for k in 5:
					var d := Vector2.from_angle(TAU * k / 5.0 + 0.3)
					if not ocupado(c + d * (r + 0.8), d, Vector2(0.3, 1.5)):
						mueble("seto_0", c + d * (r + 0.8), d, 0.8)
		var caja := Rect2(dentro[0], Vector2.ZERO)
		for p in dentro:
			caja = caja.expand(p)
		var paso := 8.0 if a < 6000.0 else 10.5
		var z := caja.position.y
		while z < caja.end.y:
			var x := caja.position.x
			while x < caja.end.x:
				var p := Vector2(x, z) + Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4)) * paso
				x += paso
				if Geometry2D.is_point_in_polygon(p, dentro) and rng.randf() < 0.55 and not ocupado(p, Vector2.RIGHT, Vector2.ONE * 2.2):
					_arbol(rng.randi() % 5 if rng.randf() < 0.85 else 9, p, rng.randf_range(0.8, 1.2))
			z += paso


# --- Muebles y árboles ------------------------------------------------------------------------

func mueble(nombre: String, p: Vector2, frente := Vector2.DOWN, escala := 1.0, choque := Vector3.ZERO) -> void:
	var f := frente.normalized()
	var y := CityGrid.ground_y(p.x, p.y) + 0.12
	if not muebles.has(nombre):
		muebles[nombre] = []
	(muebles[nombre] as Array).append(Transform3D(Basis(Vector3(f.y, 0, -f.x), Vector3.UP, Vector3(f.x, 0, f.y)).scaled(Vector3.ONE * escala), Vector3(p.x, y, p.y)))
	asiento(nombre, (muebles[nombre] as Array)[-1])
	if choque != Vector3.ZERO:
		kits.collider(choque, Transform3D(Basis(Vector3(f.y, 0, -f.x), Vector3.UP, Vector3(f.x, 0, f.y)), Vector3(p.x, y + choque.y * 0.5, p.y)))


## Árbol propio (0 a 4) o ciprés (9), si el lugar está libre. Se ven desde lejos, los del juego no
func _arbol(cual: int, p: Vector2, escala := 1.0, orilla := 8.3) -> bool:
	if despejes.any(func(d: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, d)):
		return false
	if StreetPlan.street_distance(p) < orilla or es_agua(p) or not trazo.contiene(p) or pisa_muro(p) or ocupado(p, Vector2.RIGHT, Vector2.ONE * 1.1):
		return false
	aparta(p, Vector2.RIGHT, Vector2.ONE * 0.8)
	mueble("cipres" if cual == 9 else "arbol_%d" % cual, p, Vector2.from_angle(rng.randf() * TAU), escala * rng.randf_range(0.88, 1.12), Vector3(0.45, 3, 0.45))
	return true


func _farola(cual: int, p: Vector2, frente: Vector2) -> void:
	if StreetPlan.street_distance(p) < 7.35 or ocupado(p, Vector2.RIGHT, Vector2.ONE * 0.3):
		return
	mueble("farola_%d" % cual, p, frente, 1.0, Vector3(0.3, 4, 0.3))


func _banca(p: Vector2, frente: Vector2) -> void:
	if not ocupado(p, frente, Vector2(0.6, 1.1)) and StreetPlan.street_distance(p) > 7.6:
		aparta(p, frente, Vector2(0.5, 1.0))
		mueble("banca", p, frente, 1.0, Vector3(1.9, 0.5, 0.6))


func _mesa(p: Vector2, con_sombrilla := true) -> void:
	if despejes.any(func(d: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, d)) or ocupado(p, Vector2.RIGHT, Vector2.ONE * 0.9) or StreetPlan.street_distance(p) < 8.6:
		return
	aparta(p, Vector2.RIGHT, Vector2.ONE * 0.9)
	mueble("mesa_%d" % (rng.randi() % 4 if con_sombrilla else 4), p, Vector2.from_angle(rng.randf() * TAU), 1.0, Vector3(0.8, 0.8, 0.8))


## Seto a lo largo de una línea, con huecos donde ya hay algo o pasa una calle
func _seto(linea: PackedVector2Array, orilla := 7.6) -> void:
	var total := largo(linea)
	var n := roundi(total / 4.0)
	for i in n:
		var q := en(linea, total * (i + 0.5) / n)
		if StreetPlan.street_distance(q[0]) < orilla or ocupado(q[0], q[1], Vector2(1.7, 0.3)) or es_agua(q[0]):
			continue
		mueble("seto_0", q[0], q[1].orthogonal(), total / n / 4.0 * 1.02, Vector3(4, 0.9, 0.8))


# --- Plaza de la Puerta -----------------------------------------------------------------------

## Al pie de la muralla queda libre para la puerta y el elevador: una explanada empedrada con árboles en las orillas
func _puerta() -> void:
	var x := 2853.0
	var z0 := estrella.y - 82.0
	var z1 := estrella.y + 76.0
	recortes.append([PackedVector2Array([Vector2(2700, z0), Vector2(x, z0), Vector2(x, z1), Vector2(2700, z1)]), "plaza"])
	aparta(Vector2(2800, estrella.y), Vector2.RIGHT, Vector2(38.0, 82.0))
	var pol := PackedVector2Array([Vector2(x + 0.6, z0), Vector2(x + 0.6, z1)])
	for i in 13:
		var a := lerpf(172.5, 186.6, i / 12.0)
		pol.append(GranPlata.polar(GranPlata.eje(2, deg_to_rad(a)) - 36.0, deg_to_rad(a)))
	for p in Geometry2D.clip_polygons(pol, PackedVector2Array([Vector2(2700, estrella.y - 6.6), Vector2(2900, estrella.y - 6.6), Vector2(2900, estrella.y + 6.6), Vector2(2700, estrella.y + 6.6)])):
		piso(p, "adoquin", Color("a39a8b"), NAN, 0.10)
	for i in 7:
		for s: float in [-1.0, 1.0]:
			var q := Vector2(x - 6.0, estrella.y + s * (16.0 + i * 9.0))
			if q.y > z0 + 2.0 and q.y < z1 - 2.0:
				mueble("arbol_1" if i % 2 == 0 else "arbol_0", q, Vector2.from_angle(rng.randf() * TAU), 1.05, Vector3(0.45, 3, 0.45))
				if i % 2 == 0:
					mueble("farola_1", q + Vector2(-5.0, 4.5), Vector2.LEFT, 1.0, Vector3(0.3, 4, 0.3))
					mueble("banca", q + Vector2(0, 4.5), Vector2.LEFT, 1.0, Vector3(0.6, 0.5, 1.9))


# --- El Paseo ---------------------------------------------------------------------------------

func _paseo() -> void:
	# El arco abre el Paseo antes de la plaza
	var x := estrella.x - 98.0
	_planta("arco_triunfo", Vector2(x, estrella.y), Vector2.LEFT, suelo(Vector2(x, estrella.y)), Color.WHITE)
	for s: float in [-1.0, 1.0]:
		aparta(Vector2(x, estrella.y + s * 13.0), Vector2.RIGHT, Vector2(6, 6))
	# La cuña de enfrente: hotel, banco y pasaje, pegados uno con otro
	var z := estrella.y + 21.0
	var norte := Vector2(0, -1)
	recortes.append([PackedVector2Array([Vector2(3030, z - 0.5), Vector2(3126.1, z - 0.5), Vector2(3126.1, z + 39.0), Vector2(3036, z)]), "ciego"])
	recortes.append([solar(Vector2(3168.2, z - 0.5), Vector2.DOWN, 16.1, 60.0), "ciego"])
	_planta("hotel", Vector2(3080, z), norte, suelo(Vector2(3084, z)) + 0.1, Color.WHITE)
	aparta(Vector2(3080, z + 8.0), Vector2.RIGHT, Vector2(18.0, 8.0))
	pon("banco", Vector2(3112, z), norte, {"margen": -2.0, "tinte": Color.WHITE})
	_planta("pasaje", Vector2(3168.2, z), norte, suelo(Vector2(3168.2, z)) + 0.05, Color.WHITE)
	aparta(Vector2(3168.2, z + 23.0), Vector2.RIGHT, Vector2(8.0, 24.0))
	piso(PackedVector2Array([Vector2(3160.2, z + 44.0), Vector2(3176.2, z + 44.0), Vector2(3176.2, z + 53.5), Vector2(3160.2, z + 46.5)]), "losa", PIEDRA)
	for x_: float in [3112.0, 3168.2]:
		despejes.append(PackedVector2Array([Vector2(x_ - 10, z - 13), Vector2(x_ + 10, z - 13), Vector2(x_ + 10, z), Vector2(x_ - 10, z)]))
	_tira(Vector2(3160.4, z - 0.4), Vector2(3176.0, z - 0.4), Vector2(3176.0, z + 44.4), Vector2(3160.4, z + 44.4), PIEDRA_CLARA, "losa", 0.05)
	_tira(Vector2(3098.2, z - 0.4), Vector2(3125.8, z - 0.4), Vector2(3125.8, z + 6.0), Vector2(3098.2, z + 6.0), PIEDRA, "losa", 0.09)
	# Plazoleta a espaldas del banco, con su café
	piso(PackedVector2Array([Vector2(3098.4, z + 15.6), Vector2(3125.9, z + 15.6), Vector2(3125.9, z + 29.6), Vector2(3098.4, z + 17.6)]), "losa", PIEDRA_CLARA, NAN, 0.12)
	pon("estatua_c", Vector2(3112, z + 19.2), Vector2.DOWN, {"margen": 0.0, "tinte": Color.WHITE, "calle": 0.6})
	for i in 3:
		_mesa(Vector2(3116.4 + i * 2.9, z + 18.4 + (i % 2) * 1.6))
	for i in 3:
		_arbol(9, Vector2(3124.2, z + 17.4 + i * 3.4), 0.8)
	# Jinete en la punta de la cuña, viendo llegar a los que entran
	var punta := Vector2(3042, z - 2.0)
	pon("estatua_ecuestre", punta, Vector2.LEFT, {"margen": 0.5, "tinte": Color.WHITE})
	for i in 10:
		var a := TAU * i / 10.0
		mueble("macetero_%d" % (i % 2), punta + Vector2(cos(a) * 5.6, sin(a) * 4.6))


## Hileras de árboles, faroles, bancas, kioscos y mesas a los lados del Paseo; después de las casas
func _arboladas() -> void:
	var eje := estrella.y
	var kioscos := [[3036.0, -1, "quiosco_0"], [3078.0, -1, "cartelera"], [3140.0, 1, "quiosco_1"], [3196.0, -1, "quiosco_2"], [3214.0, 1, "cartelera"], [3282.0, 1, "quiosco_3"], [3310.0, -1, "quiosco_0"], [2940.0, 1, "quiosco_2"]]
	for k: Array in kioscos:
		var p := Vector2(k[0], eje + float(k[1]) * 13.2)
		if k[2] == "cartelera":
			mueble("cartelera", p, Vector2.DOWN, 1.0, Vector3(1.4, 3, 1.4))
			aparta(p, Vector2.RIGHT, Vector2.ONE)
		else:
			pon(k[2], p, Vector2(0, float(-k[1])), {"margen": 0.4, "tinte": Color.WHITE})
	for s: float in [-1.0, 1.0]:
		var x := 2860.0
		var i := 0
		while x < 3398.0:
			var libre := absf(x - 3112.0) > 9.0 or s > 0.0
			if absf(x - (estrella.x - 98.0)) > 9.0 and libre:
				_arbol(0 if s < 0.0 else 1, Vector2(x, eje + s * 9.4), 0.94, 8.2)
				if x > 3056.0 or x < 2900.0:
					_arbol(1 if s < 0.0 else 0, Vector2(x + 4.6, eje + s * 15.6), 0.8, 8.2)
			if i % 3 == 1:
				_farola(1, Vector2(x + 4.6, eje + s * 8.1), Vector2(0, s))
			if i % 2 == 0:
				_banca(Vector2(x + 4.6, eje + s * 11.2), Vector2(0, s))
			elif i % 4 == 1 and x > 3050.0:
				for k in 3:
					_mesa(Vector2(x + 2.0 + k * 2.9, eje + s * rng.randf_range(17.6, 18.6)))
			i += 1
			x += 9.2
	# Las avenidas con su árbol: tilos, magnolias, dorados
	for item: Array in [["Avenida de la Ópera", 2, 8.6, 11.0, 1], ["Ronda Real", 1, 9.6, 14.0, 0], ["Avenida de los Tilos", 0, 9.4, 9.6, 1], ["Avenida de las Magnolias", 3, 8.6, 10.5, 0], ["Avenida de los Cisnes", 4, 8.6, 11.0, 0], ["Ronda del Palacio", 2, 8.6, 13.0, 1],
			["Diagonal de la Concordia", 4, 8.4, 17.0, 0], ["Calle Real 4", 0, 8.4, 16.0, 0], ["Calle Real 5", 2, 8.4, 14.0, 0], ["Calle Real 7", 1, 8.4, 15.0, 0], ["Calle Real 8", 3, 8.4, 15.0, 0], ["Diagonal de los Plateros", -1, 0.0, 12.0, 1], ["Calle de los Músicos", -1, 0.0, 12.0, 1],
			["Calle de los Naranjos", -1, 0.0, 12.0, 0], ["Calle de los Joyeros", -1, 0.0, 13.0, 0], ["Calle de los Embajadores", 9, 8.2, 13.0, 1]]:
		var v := via(item[0])
		var total := largo(v.linea)
		for s: float in [-1.0, 1.0]:
			var d := 5.0 + (3.0 if s > 0.0 else 0.0)
			var i := 0
			while d < total - 4.0:
				var q := en(v.linea, d)
				var afuera := q[1].orthogonal() * s
				var lejos: float = v.media + float(item[2]) - 7.0
				if int(item[1]) >= 0 and rng.randf() > 0.06:
					_arbol(item[1], q[0] + afuera * lejos, 0.86 if v.banqueta < 5.0 else 0.95, 8.0)
				if i % 2 == 1:
					var r := en(v.linea, d + float(item[3]) * 0.5)
					_farola(item[4], r[0] + r[1].orthogonal() * s * (v.media + 0.85), afuera)
				elif i % 6 == 2 and v.banqueta >= 5.0:
					var r := en(v.linea, d + float(item[3]) * 0.4)
					_banca(r[0] + r[1].orthogonal() * s * (v.media + 2.0), afuera)
				i += 1
				d += float(item[3])
	# Cafés sueltos en las calles chicas
	for item: Array in [["Calle de los Músicos", 0.3, 1], ["Calle de los Músicos", 0.62, -1], ["Diagonal de los Plateros", 0.42, 1], ["Diagonal de los Plateros", 0.75, -1], ["Calle de los Naranjos", 0.5, 1], ["Calle de los Joyeros", 0.3, -1], ["Calle de los Joyeros", 0.55, 1], ["Diagonal de la Concordia", 0.3, 1], ["Diagonal de la Concordia", 0.66, -1]]:
		var v := via(item[0])
		for k in 4:
			var q := en(v.linea, largo(v.linea) * float(item[1]) + k * 2.8)
			_mesa(q[0] + q[1].orthogonal() * float(item[2]) * (v.media + 2.35))


func _plazas_redondas() -> void:
	for item: Array in ESTRELLAS:
		var c := Trazo.real(item[0])
		var r: float = item[1]
		_disco(c, r + 8.0)
		var n := roundi(TAU * r / 7.5)
		for i in n:
			var d := Vector2.from_angle(TAU * i / n)
			if is_equal_approx(item[0], 120.0) and d.x > 0.75:
				continue
			if i % 4 == 0:
				_farola(1, c + d * (r - 5.0), d)
			elif i % 2 == 1:
				_arbol(0 if r > 40.0 else 4, c + d * (r - 6.5), 0.85, 8.6)
			else:
				_banca(c + d * (r - 7.5), -d)
			var m := c + d.rotated(PI / n) * (r - 3.4)
			if i % 3 == 0:
				_mesa(m)
				_mesa(m + d.orthogonal() * 2.8)
		luces.append(Vector3(c.x, 5.0, c.y))


## Pavimento redondo que se salta las calles que lo cruzan
func _disco(c: Vector2, r: float, color := PIEDRA) -> void:
	_pavimenta(circulo(c, r, 36), color, 0.13)


func _pavimenta(forma: PackedVector2Array, color: Color, alza: float) -> void:
	var pedazos: Array[PackedVector2Array] = [forma]
	for v in vias:
		for q in Geometry2D.offset_polyline(v.linea, v.media - 0.45, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT):
			var salen: Array[PackedVector2Array] = []
			for p in pedazos:
				salen.append_array(Geometry2D.clip_polygons(p, q))
			pedazos = salen
	for p in pedazos:
		if absf(area(p)) > 4.0:
			piso(p, "losa", color, NAN, alza)


# --- Lugares ----------------------------------------------------------------------------------

func _opera() -> void:
	var c := Vector2(3112, -218)
	recortes.append([PackedVector2Array([Vector2(3067, -274), Vector2(3157, -274), Vector2(3157, -165), Vector2(3067, -165)]), "plaza"])
	pon("teatro", c, Vector2.DOWN, {"margen": 0.0, "tinte": Color.WHITE})
	pon("fuente_grande", Vector2(3112, -194.4), Vector2.DOWN, {"margen": -0.5, "tinte": Color.WHITE, "calle": 0.4})
	piso(PackedVector2Array([Vector2(3066.5, -274), Vector2(3157.5, -274), Vector2(3157.5, -174), Vector2(3135, -180.0), Vector2(3112, -180.9), Vector2(3090, -180.3), Vector2(3066.5, -178)]), "losa", Color("bdb3a2"), NAN, 0.09)
	for s: float in [-1.0, 1.0]:
		pon("estatua_a" if s < 0.0 else "estatua_c", c + Vector2(s * 21.0, 21.0), Vector2.DOWN, {"margen": 0.2, "tinte": Color.WHITE})
		for k in 4:
			_arbol(2, c + Vector2(s * 35.5, 26.0 - k * 9.5), 0.85)
			mueble("macetero_1", c + Vector2(s * (13.0 + k * 1.9), 11.4), Vector2.DOWN, 1.1)
		for k in 3:
			_banca(c + Vector2(s * 31.0, 21.0 - k * 9.5), Vector2(-s, 0))
			_farola(1, c + Vector2(s * (12.0 + k * 9.0), 28.0), Vector2.DOWN)
			_mesa(c + Vector2(s * 40.5, 24.0 - k * 3.2))
		for k in 5:
			_arbol(9, c + Vector2(s * 33.0, -14.0 - k * 6.0), 0.9)
	luces.append(Vector3(c.x, 5.0, c.y + 14.0))


## Plaza de las Flores: se entra desde la diagonal y el mercado queda en el corazón de la manzana
func _flores() -> void:
	var l := via("Diagonal de los Plateros").linea
	var q := en(l, 172.0)
	var hacia := -q[1].orthogonal()
	if hacia.y < 0.0:
		hacia = -hacia
	var p := q[0] + hacia * 9.0
	recortes.append([solar(p - hacia * 2.0, hacia, 44.0, 72.0), "plaza"])
	var c := p + hacia * 37.0
	piso(solar(p - hacia * 3.6, hacia, 45.0, 74.4), "adoquin", Color("a69a88"), NAN, 0.09)
	pon("mercado_flores", c, -hacia, {"margen": 0.0, "tinte": Color.WHITE})
	pon("fuente_2", p + hacia * 13.0, -hacia, {"margen": 0.5, "tinte": Color.WHITE})
	for s: float in [-1.0, 1.0]:
		var u := hacia.orthogonal() * s
		for k in 5:
			_arbol(3 if k % 2 == 0 else 2, p + u * 17.0 + hacia * (7.0 + k * 13.0), 0.8)
			if k < 4:
				_mesa(p + u * 18.0 + hacia * (13.0 + k * 13.0))
				_mesa(p + u * 18.4 + hacia * (16.0 + k * 13.0))
		_farola(1, p + u * 9.0 + hacia * 14.0, hacia)
		_farola(1, p + u * 11.0 + hacia * 60.0, hacia)
		_banca(p + u * 5.6 + hacia * 13.0, -u)
	luces.append(Vector3(c.x, 5.0, c.y))


## El casino, entre la diagonal y la ronda, con su explanada triangular
func _concordia() -> void:
	var c := Trazo.real(120.0)
	var p := c + Vector2(52, 3)
	# El fondo de la plaza va a escuadra con la diagonal, para que la manzana de atrás cierre con esquina
	var forma := PackedVector2Array([c, c + Vector2(61.2, -37.4), c + Vector2(118, 55), c + Vector2(63, 41)])
	recortes.append([forma, "plaza"])
	despejes.append(PackedVector2Array([c + Vector2(8, -18), c + Vector2(42, -22), c + Vector2(42, 20), c + Vector2(8, 16)]))
	pon("casino", p, Vector2.LEFT, {"margen": 0.0, "tinte": Color.WHITE})
	pon("estatua_obelisco", p + Vector2(-21, 0), Vector2.LEFT, {"margen": 0.4, "tinte": Color.WHITE})
	_pavimenta(forma, Color("bdb3a2"), 0.16)
	for s: float in [-1.0, 1.0]:
		for k in 3:
			_arbol(9, p + Vector2(4.0 + k * 8.0, s * 18.5), 0.85)
			_arbol(3, p + Vector2(24.0 + k * 5.0, s * 4.0 + k * 8.0 - 2.0), 0.8)
			mueble("macetero_%d" % (k % 2), p + Vector2(-11.0 - k * 3.0, s * 7.5), Vector2.LEFT, 1.1)
		_banca(p + Vector2(-20, s * 5.0), Vector2(0, -s))
		_farola(1, p + Vector2(-13, s * 10.0), Vector2.LEFT)
	luces.append(Vector3(p.x - 6.0, 6.0, p.y))


## Plaza de las Musas: correos en la punta de la manzana y dos jardines en las cuñas que sobran
func _musas() -> void:
	var c := Trazo.real(210.0)
	puntas.append([c + Vector2(29, -20), "correos"])
	puntas.append([c + Vector2(24, -28), "correos"])
	despejes.append(circulo(c + Vector2(20, -15), 10.0, 12))
	jardines.append(Vector2(2930, -421))
	jardines.append(Vector2(3290, -345))
	jardines.append(Vector2(3034, 266))


func _cine() -> void:
	# Sobre los Tilos, en la banqueta que recibe el sol
	var l := via("Avenida de los Tilos")
	var q := en(l.linea, 74.0)
	var hacia := q[1].orthogonal()
	if hacia.y > 0.0:
		hacia = -hacia
	var p := q[0] + hacia * (l.media + l.banqueta)
	recortes.append([solar(p - hacia * 0.5, hacia, 24.3, 27.4), "ciego"])
	pon("cine", p, -hacia, {"margen": -2.0, "tinte": Color.WHITE})


# --- El parque --------------------------------------------------------------------------------

func _de_lago(u: float, v: float) -> Vector2:
	return Trazo.LAGO + Vector2(u, v).rotated(Trazo.LAGO_GIRO)


func _parque() -> void:
	jardines.append(Vector2(3253, 203))
	# Agua: la orilla sale de la misma cuenta que el relieve
	var orilla := PackedVector2Array()
	var malecon := PackedVector2Array()
	for i in 72:
		var a := TAU * i / 72.0
		var d := Vector2.from_angle(a + Trazo.LAGO_GIRO)
		var r := 10.0
		while Trazo.lago(Trazo.LAGO + d * r) < 1.03 and r < 80.0:
			r += 0.25
		orilla.append(Trazo.LAGO + d * r)
		malecon.append(Trazo.LAGO + d * (r + 0.1))
	malecon.append(malecon[0])
	agua(orilla, Trazo.LAGO_Y, Color("2f5e58"))
	barda(malecon, 0.6, 0.5, "piedra", PIEDRA_CLARA, Trazo.LAGO_Y + 0.75, 1.6)
	var rueda := PackedVector2Array()
	for i in 25:
		rueda.append(_de_lago(Trazo.ISLA.x, Trazo.ISLA.y) + Vector2.from_angle(TAU * i / 24.0) * (Trazo.ISLA_RADIO + 0.2))
	barda(rueda, 0.5, 0.5, "piedra", PIEDRA_CLARA, Trazo.LAGO_Y + 0.8, 1.6)
	piso(circulo(_de_lago(Trazo.ISLA.x, Trazo.ISLA.y), 6.6, 16), "losa", PIEDRA)
	# Kiosco de música en la isla y su puente
	var isla_ := _de_lago(Trazo.ISLA.x, Trazo.ISLA.y)
	var abajo := Vector2(0, 1).rotated(Trazo.LAGO_GIRO)
	_planta("kiosco_musica", isla_, abajo, Trazo.LAGO_Y + 0.72, Color.WHITE)
	aparta(isla_, abajo, Vector2(5.6, 5.6))
	var paso := isla_ + abajo * 14.6
	_planta("puente", paso, abajo.orthogonal(), Trazo.LAGO_Y + 0.62, Color.WHITE)
	aparta(paso, abajo, Vector2(8.6, 2.0))
	for k in 5:
		var a := TAU * k / 5.0 + 0.4
		mueble("seto_1", isla_ + Vector2.from_angle(a) * 7.6)
	# Andadores de grava: vuelta al lago y salidas a las puntas
	var grava := Color("b8a582")
	var vuelta := PackedVector2Array()
	for i in 49:
		var a := TAU * i / 48.0
		vuelta.append(_de_lago(cos(a) * 57.0, sin(a) * 35.0))
	banda(vuelta, -1.9, 1.9, "cal", grava, NAN, 0.07)
	var salidas := [[_de_lago(-57, 0), Vector2(3122, 214)], [_de_lago(20, 34), Vector2(3252, 272)], [_de_lago(52, -14), Vector2(3282, 176), Vector2(3300, 116)], [_de_lago(56, 8), Vector2(3300, 208), Vector2(3326, 206), Vector2(3388, 226)], [_de_lago(-20, -33), Vector2(3176, 183)]]
	for s: Array in salidas:
		banda(Trazo.curva(s, 6.0) if s.size() > 2 else PackedVector2Array(s), -1.7, 1.7, "cal", grava, NAN, 0.075)
	# Invernadero en la parte alta
	var i_ := Vector2(3326, 186)
	piso(solar(i_ - Vector2(0, 14).rotated(-0.45), Vector2(0, 1).rotated(-0.45), 42.0, 28.0), "losa", PIEDRA, NAN, 0.1)
	pon("invernadero", i_, Vector2(-0.43, 0.9), {"margen": 0.0, "tinte": Color.WHITE, "calle": 3.0})
	for k in 8:
		var a := TAU * k / 8.0 + 0.3
		mueble("macetero_%d" % (k % 2), i_ + Vector2(cos(a) * 19.0, sin(a) * 11.0).rotated(-0.45), Vector2.DOWN, 1.2)
	# Parterres recortados frente a la Ronda Real
	var flor := _de_lago(-72, -8)
	pon("fuente_1", flor, Vector2.LEFT, {"margen": 0.5, "tinte": Color.WHITE})
	piso(circulo(flor, 6.6, 20), "cal", grava, NAN, 0.08)
	for k in 6:
		var a := TAU * k / 6.0 + 0.5
		var m := flor + Vector2.from_angle(a) * 9.4
		mueble("seto_0", m, Vector2.from_angle(a), 0.9)
		mueble("seto_2", flor + Vector2.from_angle(a + 0.5) * 9.0)
	pon("estatua_b", _de_lago(20, 46), abajo, {"margen": 0.5, "tinte": Color.WHITE})
	pon("estatua_d", Vector2(3283, 158), Vector2.LEFT, {"margen": 0.5, "tinte": Color.WHITE})
	pon("quiosco_1", _de_lago(-34, 38), abajo, {"margen": 0.5, "tinte": Color.WHITE})
	pon("quiosco_3", _de_lago(44, 32), abajo, {"margen": 0.5, "tinte": Color.WHITE})
	for k in 6:
		_mesa(_de_lago(-39.0 - 3.2 * (k % 3), 39.0 + 3.4 * (k / 3)))
	for i in 20:
		var a := TAU * i / 20.0
		var p := _de_lago(cos(a) * 54.0, sin(a) * 32.0)
		if i % 5 == 0:
			_farola(1, _de_lago(cos(a) * 59.6, sin(a) * 37.6), p - Trazo.LAGO)
		else:
			_banca(_de_lago(cos(a) * 59.8, sin(a) * 37.8), Trazo.LAGO - p)
	for k in 3:
		var p := _de_lago(-26.0 + k * 9.0, 6.0 - k * 7.0)
		kits.add("lancha_remos", Transform3D(Basis(Vector3.UP, 0.6 + k * 1.3), Vector3(p.x, Trazo.LAGO_Y - 0.12, p.y)))
	# Setos en la orilla de la calle y arboleda suelta
	var borde := Geometry2D.offset_polygon(PackedVector2Array(Trazo.PARQUE), -11.5, Geometry2D.JOIN_MITER)
	for b in borde:
		b.append(b[0])
		_seto(b, 9.4)
	var puestos := 0
	for _i in 900:
		var p := Vector2(rng.randf_range(3105, 3412), rng.randf_range(98, 306))
		if puestos > 150 or not Trazo.en_parque(p) or Trazo.lago(p) < 1.28 or absf(((p - Trazo.LAGO).rotated(-Trazo.LAGO_GIRO) / Vector2(57, 35)).length() - 1.0) < 0.09 or p.distance_to(i_) < 24.0 or p.distance_to(flor) < 13.0:
			continue
		if salidas.any(func(s: Array) -> bool: return range(s.size() - 1).any(func(j: int) -> bool: return Geometry2D.get_closest_point_to_segment(p, s[j], s[j + 1]).distance_to(p) < 3.4)):
			continue
		if puestos % 14 == 0:
			if arbol("tabachin_5", p, rng.randf_range(1.1, 1.5)):
				puestos += 1
		elif _arbol([0, 1, 2, 3, 4, 9, 2][rng.randi() % 7], p, rng.randf_range(0.95, 1.4)):
			puestos += 1
	luces.append(Vector3(isla_.x, 4.0, isla_.y))


# --- Jardines ---------------------------------------------------------------------------------

## Palacetes sueltos con su jardín, a los dos lados de la calle de las embajadas
func _embajadas(lado: Dictionary) -> void:
	var linea: PackedVector2Array = lado["linea"]
	var s: float = float(lado["desde"]) + 14.0
	var fin: float = float(lado["hasta"]) - 12.0
	_seto(linea, 8.4)
	while s < fin:
		var q := en(linea, s)
		var fuera := Vector2(q[1].y, -q[1].x)
		var p := q[0] - fuera * 8.0
		var nombre := elige(grupo("palacete"), p, 110.0)
		if pon(nombre, p, fuera, {"margen": 1.5, "pendiente": 4.5}):
			_tira(q[0] - q[1] * 1.4 + fuera, q[0] + q[1] * 1.4 + fuera, p + q[1] * 1.4 + fuera * 2.0, p - q[1] * 1.4 + fuera * 2.0, PIEDRA, "losa", 0.08)
			for k: float in [-1.0, 1.0]:
				mueble("seto_2", q[0] + q[1] * k * 2.4 - fuera * 2.0)
				_arbol(9, p + q[1] * k * (ancho(nombre) * 0.5 + 3.0) + fuera * 3.0, 0.9)
				_arbol([0, 2, 3, 4][rng.randi() % 4], p + q[1] * k * (ancho(nombre) * 0.5 + 3.4) - fuera * 8.0, 0.9)
			s += ancho(nombre) + 11.0
		else:
			s += 3.0


## La falda del cerro: terrazas de setos, cipreses y estatuas entre las embajadas y Las Quintas
func _jardin_del_cerro() -> void:
	for lado_: Array in [[100.0, 168.0], [192.0, 260.0]]:
		var g: float = lado_[0]
		var k := 0
		while g < float(lado_[1]):
			var a := deg_to_rad(g)
			for r: float in [188.0, 206.0]:
				var p := GranPlata.polar(r, a)
				if k % 2 == 0:
					_arbol(9 if r < 200.0 else [0, 2, 3][k % 3], p, 1.0)
			if k % 6 == 3:
				var c := GranPlata.polar(222.0, a)
				if pon(["fuente_0", "estatua_a", "fuente_1", "estatua_c", "estatua_obelisco", "estatua_d"][(k / 6) % 6], c, Vector2.from_angle(a), {"margen": 2.0, "tinte": Color.WHITE, "igual": 50.0}):
					piso(circulo(c, 6.4, 18), "cal", Color("b8a582"), NAN, 0.07)
					for j in 6:
						var d := Vector2.from_angle(TAU * (j + 0.5) / 6.0)
						if not ocupado(c + d * 7.6, d, Vector2(0.4, 1.6)):
							mueble("seto_0", c + d * 7.6, d, 0.86)
			g += 2.6
			k += 1
		var arco := PackedVector2Array()
		for i in 40:
			arco.append(GranPlata.polar(197.0, deg_to_rad(lerpf(lado_[0], lado_[1], i / 39.0))))
		banda(arco, -1.6, 1.6, "cal", Color("b8a582"), NAN, 0.07)
		for s: float in [-3.0, 3.0]:
			var fila := PackedVector2Array()
			for p in arco:
				fila.append(p + (p - GranPlata.CENTRO).normalized() * s)
			_seto(fila)
	# Cuñas que sobran entre calles
	var j := Vector2(3290, -345)
	pon("estatua_columna", j, Vector2.DOWN, {"margen": 0.5, "tinte": Color.WHITE})
	for i in 9:
		var d := Vector2.from_angle(TAU * i / 9.0)
		mueble("seto_0", j + d * 7.4, d, 0.95)
		_arbol([0, 3, 4][i % 3], j + d * 13.5, 0.85)
		if i % 3 == 0:
			_banca(j + d.rotated(0.35) * 9.6, d.rotated(0.35))
	var t := Vector2(2930, -421)
	pon("fuente_2", t, Vector2.RIGHT, {"margen": 0.0, "tinte": Color.WHITE})
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8.0 + 0.2)
		_arbol(3, t + Vector2(d.x * 14.0, d.y * 8.0), 0.8)
		_banca(t + Vector2(d.x * 7.0, d.y * 6.0), -d)
	_arbol(1, Vector2(3034, 265), 0.9)


## Atrás de la última calle, contra la muralla: una fila de huertos con su barda de seto; unos con casita
func _huertas() -> void:
	var g := 96.0
	var k := 0
	while g < 263.0:
		var a := deg_to_rad(g)
		var radio := GranPlata.eje(2, a)
		var u := Vector2.from_angle(a)
		var v := u.orthogonal()
		var c := GranPlata.polar(radio - 70.0, a)
		g += rad_to_deg(rng.randf_range(27.0, 36.0) / radio)
		k += 1
		if StreetPlan.street_distance(c) < 15.9 or ocupado(c, u, Vector2(8, 9)) or ocupado(c - u * 13.0, u, Vector2(5, 8)):
			for i in 5:
				_arbol(rng.randi() % 5, c + u * rng.randf_range(-6, 22) + v * rng.randf_range(-12, 12), rng.randf_range(0.9, 1.3))
			continue
		var tipo := k % 5
		if tipo in [0, 3]:
			var casa := elige(grupo("patio"), c, 90.0)
			pon(casa, c - u * 4.0, -u, {"margen": 1.0, "igual": 44.0})
		if tipo != 4:
			for i in 4:
				for j in 4:
					_arbol([0, 3, 4, 2, 0][tipo], c + u * (12.0 - i * 6.4) + v * (-9.6 + j * 6.4), 0.62)
		else:
			for i in 8:
				_arbol([1, 9, 2][i % 3], c + u * rng.randf_range(-16, 20) + v * rng.randf_range(-13, 13), rng.randf_range(1.0, 1.4))
		_seto(PackedVector2Array([c - u * 18.0 - v * 14.5, c + u * 18.0 - v * 14.5]))
		if tipo != 4:
			_seto(PackedVector2Array([c - u * 18.0 - v * 12.0, c - u * 18.0 + v * 12.0]))


# --- Lo que se dibuja aparte ------------------------------------------------------------------

func _malla(nombre: String, nivel: int) -> Array:
	var n: Array = modelos[nombre]["niveles"][nivel]
	var pinta := PackedByteArray()
	pinta.resize((n[0] as PackedVector3Array).size() * 4)
	pinta.fill(255)
	return [n[0], n[1], n[2], n[3], n[4], pinta]


static func _arma(partes: Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var donde := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2]
	for i in 6:
		arrays[donde[i]] = partes[i]
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return malla


## Los muebles van por sectores de 128 m: de cerca un montón por modelo, a media distancia los árboles por modelo y
## lo demás en una sola malla, y de lejos sólo las copas, también en una
func vivir(mundo: Node3D) -> void:
	var material: ShaderMaterial = mundo.get_parent()._material
	var sectores := {}
	for nombre: String in muebles:
		for t: Transform3D in muebles[nombre]:
			var k := Vector2i(floori(t.origin.x / 128.0), floori(t.origin.z / 128.0))
			if not sectores.has(k):
				sectores[k] = {}
			if not (sectores[k] as Dictionary).has(nombre):
				sectores[k][nombre] = []
			(sectores[k][nombre] as Array).append(t)
	var mallas := {}
	for k: Vector2i in sectores:
		var medias: Array = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedByteArray(), PackedByteArray(), PackedByteArray()]
		var lejanas: Array = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedByteArray(), PackedByteArray(), PackedByteArray()]
		# El rango se mide al centro del sector, que es el mismo para todas sus versiones
		var centro := Vector3((k.x + 0.5) * 128.0, suelo(Vector2(k.x + 0.5, k.y + 0.5) * 128.0), (k.y + 0.5) * 128.0)
		var caja := AABB(Vector3(-66, -30, -66), Vector3(132, 76, 132))
		for nombre: String in sectores[k]:
			var es_arbol := nombre.begins_with("arbol") or nombre == "cipres"
			for nivel in ([0, 1] if es_arbol else [0]):
				var clave := "%s%d" % [nombre, nivel]
				if not mallas.has(clave):
					mallas[clave] = _arma(_malla(nombre, nivel))
				var monton := MultiMesh.new()
				monton.transform_format = MultiMesh.TRANSFORM_3D
				monton.mesh = mallas[clave]
				monton.instance_count = (sectores[k][nombre] as Array).size()
				for i in monton.instance_count:
					monton.set_instance_transform(i, (sectores[k][nombre][i] as Transform3D).translated(-centro))
				var nodo := MultiMeshInstance3D.new()
				nodo.multimesh = monton
				_cuelga(mundo, nodo, material, centro, caja, 0.0 if nivel == 0 else 112.0, 112.0 if nivel == 0 else 215.0, nivel == 0 and (es_arbol or nombre.begins_with("mesa") or nombre.begins_with("farola") or nombre == "banca"))
			_suma(lejanas if es_arbol else medias, _malla(nombre, 2 if es_arbol else 1), sectores[k][nombre], centro)
		for item: Array in [[medias, 112.0, 215.0], [lejanas, 215.0, 0.0]]:
			if (item[0][0] as PackedVector3Array).is_empty():
				continue
			var nodo := MeshInstance3D.new()
			nodo.mesh = _arma(item[0])
			_cuelga(mundo, nodo, material, centro, caja, item[1], item[2], false)
	for p in luces:
		farol(mundo, Vector3(p.x, suelo(Vector2(p.x, p.z)) + p.y, p.z), Color("ffc58a"), 1.6, 24.0)


static func _suma(junta: Array, partes: Array, lista: Array, centro: Vector3) -> void:
	for t: Transform3D in lista:
		var aqui := t.translated(-centro)
		junta[0].append_array(aqui * (partes[0] as PackedVector3Array))
		junta[1].append_array(Transform3D(aqui.basis.orthonormalized(), Vector3.ZERO) * (partes[1] as PackedVector3Array))
		junta[2].append_array(partes[2])
		for i in [3, 4, 5]:
			junta[i].append_array(partes[i])


static func _cuelga(mundo: Node3D, nodo: GeometryInstance3D, material: Material, centro: Vector3, caja: AABB, desde: float, hasta: float, sombra: bool) -> void:
	nodo.position = centro
	nodo.custom_aabb = caja
	nodo.material_override = material
	nodo.visibility_range_begin = desde
	nodo.visibility_range_end = hasta
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mundo.add_child(nodo)
