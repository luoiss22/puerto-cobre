extends RefCounted

## Dónde anda la gente y dónde se estaciona en cada distrito. Se calcula una vez, después de acomodar las casas
## (ver paseos() en ciudad_obra.gd), y se guarda con el acomodo. Quien los crea y los quita según por dónde vas
## es ciudad_gente.gd.

const Obra := preload("res://scripts/ciudad_obra.gd")

## Qué hace cada quien
enum { PARADO, PLATICA, SENTADO, BAILA, TRABAJA }

## El carácter de cada distrito.
##   banqueta, vereda  personas caminando por cada 100 m de banqueta, y de pasaje, andador o malecón
##   corro             un grupo platicando cada tantos metros de banqueta o vereda
##   plaza             un grupo por cada tantos m² de plaza
##   puesto, banca     qué parte de los puestos tiene clientes, y de las bancas a alguien sentado
##   ropa              cuerpos de Pedestrian.GENTE; vacío, cualquiera
##   coche             metros entre estacionados;  modelos: con repetidos para que unos salgan más
const CARACTER := {
	"zoco": {"banqueta": 4.0, "vereda": 10.0, "corro": 34.0, "plaza": 110.0, "puesto": 0.95, "banca": 0.8, "ropa": [], "coche": 42.0,
		"modelos": ["compacto", "compact-cargo-van", "compact-cargo-van", "brown-hatchback-car", "pickup", "camion_comida", "yellow-taxi-cab"]},
	"paseo": {"banqueta": 5.0, "vereda": 5.0, "corro": 46.0, "plaza": 170.0, "puesto": 0.9, "banca": 0.6, "ropa": [0, 1, 6, 7, 11, 13, 16, 19, 20, 21, 22, 13, 22], "coche": 40.0,
		"modelos": ["limusina", "grand-tourer", "cobre_gt", "sedan_sport", "superdeportivo", "blue-sedan-car", "suv", "electrico", "yellow-taxi-cab"]},
	"relojes": {"banqueta": 3.4, "vereda": 5.0, "corro": 55.0, "plaza": 130.0, "puesto": 0.85, "banca": 0.6, "ropa": [], "coche": 46.0,
		"modelos": ["compacto", "compacto", "brown-hatchback-car", "blue-sedan-car", "yellow-taxi-cab"]},
	"canales": {"banqueta": 3.2, "vereda": 4.5, "corro": 55.0, "plaza": 150.0, "puesto": 0.85, "banca": 0.6, "ropa": [], "coche": 44.0,
		"modelos": ["compacto", "electrico", "brown-hatchback-car", "compact-cargo-van", "blue-sedan-car"]},
	"fundicion": {"banqueta": 5.0, "vereda": 4.0, "corro": 40.0, "plaza": 260.0, "puesto": 0.9, "banca": 0.5, "ropa": [18, 18, 18, 4, 3, 12, 14, 10, 27, 5, 9], "coche": 26.0,
		"modelos": ["camion", "camion", "pickup", "pickup_todoterreno", "compact-cargo-van", "muscle-coupe", "brown-hatchback-car"]},
	"caleta": {"banqueta": 3.0, "vereda": 5.0, "corro": 45.0, "plaza": 130.0, "puesto": 0.9, "banca": 0.8, "ropa": [0, 5, 8, 9, 10, 11, 15, 25, 27], "coche": 44.0,
		"modelos": ["pickup", "compacto", "boxy-off-roader", "camion_comida"]},
	"quintas": {"banqueta": 0.8, "vereda": 1.6, "corro": 190.0, "plaza": 600.0, "puesto": 0.8, "banca": 0.3, "ropa": [1, 8, 13, 15, 15, 19, 20, 21, 22, 25], "coche": 75.0,
		"modelos": ["superdeportivo", "grand-tourer", "limusina", "suv", "electrico", "cobre_gt"]},
	"pueblos": {"banqueta": 1.4, "vereda": 2.4, "corro": 95.0, "plaza": 220.0, "puesto": 0.9, "banca": 0.7, "ropa": [2, 3, 4, 7, 12, 16, 17, 18, 27], "coche": 60.0,
		"modelos": ["pickup", "pickup_todoterreno", "boxy-off-roader", "camion", "brown-hatchback-car"]},
}

## Explanadas donde se acomodan coches en fila: [distrito, centro, radio, rumbo en grados, cuántos]
const PATIOS := [["fundicion", Vector2(3222, -985), 62.0, 8.0, 12]]

## Lo que estorba para caminar, de todos los distritos: celda -> [centro, eje, medidas medias, sigue la forma]
static var _macizo := {}


static func limpia() -> void:
	_macizo.clear()


static func _anota(centro: Vector2, eje: Vector2, medio: Vector2, hueco := false) -> void:
	var r := medio.length()
	for x in range(floori((centro.x - r) / 32.0), floori((centro.x + r) / 32.0) + 1):
		for z in range(floori((centro.y - r) / 32.0), floori((centro.y + r) / 32.0) + 1):
			var k := Vector2i(x, z)
			if not _macizo.has(k):
				_macizo[k] = []
			(_macizo[k] as Array).append([centro, eje.normalized(), medio, hueco])


## Los choques de las piezas a la altura de una persona. Los puentes, arcos y pasadizos llevan `hueco`: se pasa por ahí
static func _junta(obra: Obra) -> void:
	for item: Array in obra.puestas:
		var m: Dictionary = obra.modelos[item[0]]
		var t: Transform3D = item[1]
		var eje := Vector2(t.basis.x.x, t.basis.x.z).normalized()
		var e := t.basis.get_scale().x
		var cajas: Array = []
		if m["choque"] is Array:
			cajas = m["choque"]
		else:
			var q: Array = m["todo"]
			cajas = [[q[0], q[1], q[2], q[3], 0.0, 2.0]]
		for c: Array in cajas:
			if float(c[4]) > 1.8 or float(c[5]) < 0.3:
				continue
			var centro := t * Vector3((float(c[0]) + float(c[1])) * 0.5, 0.0, (float(c[2]) + float(c[3])) * 0.5)
			_anota(Vector2(centro.x, centro.z), eje, Vector2(float(c[1]) - float(c[0]), float(c[3]) - float(c[2])) * 0.5 * e, not m["choque"] is Array)
	for k: Vector2i in obra.kits._bodies:
		for c: Array in obra.kits._bodies[k]:
			var t: Transform3D = c[1]
			if not c[0] is BoxShape3D:
				continue
			var tam: Vector3 = (c[0] as BoxShape3D).size * t.basis.get_scale()
			_anota(Vector2(t.origin.x, t.origin.z), Vector2(t.basis.x.x, t.basis.x.z), Vector2(tam.x, tam.z) * 0.5)


static func libre(obra: Obra, p: Vector2, eje: Vector2, medio: Vector2, por_huecos := false) -> bool:
	if obra.es_agua(p) or not obra.trazo.contiene(p) or Obra.pisa_muro(p):
		return false
	var u := eje.normalized()
	for otro: Array in _macizo.get(Vector2i(floori(p.x / 32.0), floori(p.y / 32.0)), []):
		if not (por_huecos and otro[3]) and Obra._chocan(p, u, medio, otro[0], otro[1], otro[2]):
			return false
	return true


static func reparte(obra: Obra) -> void:
	_junta(obra)
	var c: Dictionary = CARACTER.get(obra.id, CARACTER["relojes"])
	var azar := RandomNumberGenerator.new()
	azar.seed = hash("vida " + obra.id)
	var calles := []
	for item: Array in obra.trazo.calles():
		calles.append([GranPlata.calles.get(item[0], PackedVector2Array()), float(item[2]), item[0]])
	for nombre in ["Ronda de la Ciudad", "Ronda Real", "Ronda de la Ribera", "Ronda de los Campos", "Calzada del Puente", "Calzada del Norte", "Calzada del Sur", "Calzada del Oriente"]:
		calles.append([obra.calle(nombre), StreetPlan.CALLE if nombre in ["Ronda de la Ribera", "Ronda de los Campos"] else StreetPlan.AVENIDA, nombre])
	for item: Array in calles:
		var linea: PackedVector2Array = item[0]
		if linea.size() < 2:
			continue
		for lado: float in [-1.0, 1.0]:
			_camina(obra, azar, linea, lado * (float(item[1]) + 1.3), c["banqueta"], c["corro"], 3.0, false)
	for item: Array in obra.veredas:
		var linea: PackedVector2Array = item[0]
		var ancho: float = item[1]
		# En las angostas van por en medio; en las anchas, por los dos lados
		for lado: float in ([0.0] if ancho < 1.6 else [-1.0, 1.0]):
			_camina(obra, azar, linea, lado * minf(ancho * 0.42, 1.5), float(c["vereda"]) / (1.0 if ancho < 1.6 else 2.0), float(c["corro"]) * (1.0 if ancho < 1.6 else 1.6), 3.0, true)
	for poligono: PackedVector2Array in obra.plazas:
		_plaza(obra, azar, poligono, c["plaza"])
	for item: Array in obra.puestas:
		var nombre := String(item[0]).get_slice(":", 0)
		if nombre.trim_prefix("o_").begins_with("puesto") and azar.randf() < float(c["puesto"]):
			_clientela(obra, azar, obra.modelos[item[0]], item[1])
	for t: Transform3D in obra.bancas:
		if azar.randf() < float(c["banca"]):
			_sienta(azar, obra, t)
	_estaciona(obra, azar, calles, c["coche"])


## Junta los tramos libres de una orilla y reparte ahí caminantes y corros
static func _camina(obra: Obra, azar: RandomNumberGenerator, linea: PackedVector2Array, corre: float, por_cien: float, corro: float, paso: float, vereda: bool) -> void:
	var total := Obra.largo(linea)
	var tramo := PackedVector2Array()
	# Rodea bancas, macetas y escalones por la orilla o pegado a la pared
	var lados := [0.0] if vereda else [0.0, -0.65, 0.6]
	var va := 0.0
	var s := 2.0
	while true:
		var acaba := s >= total
		var bien := false
		if not acaba:
			var q := Obra.en(linea, s)
			for desvio: float in [va] + lados:
				var p := q[0] - q[1].orthogonal() * (corre + desvio * signf(corre))
				if StreetPlan.street_distance(p) > 7.5 and libre(obra, p, q[1], Vector2(paso * 0.55, 0.4 if vereda else 0.32), vereda):
					bien = true
					va = desvio
					tramo.append(p)
					break
		s += paso
		if not bien or tramo.size() * paso > 105.0:
			var mide := (tramo.size() - 1) * paso
			if mide >= (14.0 if vereda else 9.0):
				var n := int(mide * por_cien / 100.0 + azar.randf())
				if n > 0:
					obra.paseantes.append(tramo)
					obra.cuantos.append(n)
				n = int(mide / corro + azar.randf())
				for i in n:
					var q := Obra.en(tramo, mide * (i + azar.randf_range(0.2, 0.8)) / n)
					# Hacia la pared, para no tapar el paso
					var orilla := q[1].orthogonal() * (-signf(corre) if corre != 0.0 else 1.0) * 0.7
					_corro(obra, azar, q[0] + orilla if libre(obra, q[0] + orilla, q[1], Vector2.ONE) else q[0], azar.randi_range(2, 3), vereda)
			tramo = PackedVector2Array()
		if acaba:
			return


## Gente en rueda, viéndose
static func _corro(obra: Obra, azar: RandomNumberGenerator, c: Vector2, cuantos: int, vereda := false) -> void:
	var giro := azar.randf() * TAU
	var r := 0.62 + 0.13 * (cuantos - 2)
	for i in cuantos:
		var d := Vector2.from_angle(giro + TAU * i / cuantos + azar.randf_range(-0.25, 0.25))
		var p := c + d * r * azar.randf_range(0.92, 1.15)
		if StreetPlan.street_distance(p) > 7.3 and libre(obra, p, Vector2.RIGHT, Vector2.ONE * 0.32, vereda):
			obra.parados.append([p, (-d).angle(), PLATICA if i % 2 == 0 else PARADO, NAN])


static func _plaza(obra: Obra, azar: RandomNumberGenerator, poligono: PackedVector2Array, cada: float) -> void:
	var caja := Rect2(poligono[0], Vector2.ZERO)
	var area := 0.0
	for i in poligono.size():
		caja = caja.expand(poligono[i])
		area += poligono[i].cross(poligono[(i + 1) % poligono.size()]) * 0.5
	area = minf(absf(area), 6000.0)
	var faltan := int(area / cada + azar.randf())
	var puestos := PackedVector2Array()
	var dentro := func(margen: Vector2) -> Vector2:
		for intento in 24:
			var p := caja.position + Vector2(azar.randf(), azar.randf()) * caja.size
			if Geometry2D.is_point_in_polygon(p, poligono) and StreetPlan.street_distance(p) > 8.0 and libre(obra, p, Vector2.RIGHT, margen):
				return p
		return Vector2.INF
	for k in faltan:
		var p: Vector2 = dentro.call(Vector2.ONE * 1.1)
		if p == Vector2.INF or Array(puestos).any(func(q: Vector2) -> bool: return q.distance_to(p) < 5.0):
			continue
		puestos.append(p)
		if k == 0 and area > 350.0 and obra.id in ["zoco", "caleta", "paseo"]:
			# Alguien baila y se junta público
			obra.parados.append([p, azar.randf() * TAU, BAILA, NAN])
			for i in 6:
				var d := Vector2.from_angle(TAU * i / 6.0 + azar.randf_range(-0.3, 0.3)) * azar.randf_range(2.6, 3.4)
				if libre(obra, p + d, Vector2.RIGHT, Vector2.ONE * 0.35):
					obra.parados.append([p + d, (-d).angle(), PARADO, NAN])
			continue
		_corro(obra, azar, p, azar.randi_range(1, 4))
	# Y unos que la cruzan
	for k in faltan:
		var a: Vector2 = dentro.call(Vector2.ONE * 0.6)
		var b: Vector2 = dentro.call(Vector2.ONE * 0.6)
		if a == Vector2.INF or b == Vector2.INF or a.distance_to(b) < 14.0:
			continue
		var cruza := PackedVector2Array()
		var n := ceili(a.distance_to(b) / 2.0)
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			if not Geometry2D.is_point_in_polygon(p, poligono) or StreetPlan.street_distance(p) < 7.5 or not libre(obra, p, b - a, Vector2(1.1, 0.4)):
				break
			cruza.append(p)
		if cruza.size() >= 7:
			obra.paseantes.append(cruza)
			obra.cuantos.append(1)


## Uno o dos clientes de frente al puesto y, si cabe, quien atiende a un lado
static func _clientela(obra: Obra, azar: RandomNumberGenerator, m: Dictionary, t: Transform3D) -> void:
	var c: Array = m["choque"][0] if m["choque"] is Array and not (m["choque"] as Array).is_empty() else [m["planta"][0], m["planta"][1], m["planta"][2], m["planta"][3], 0.0, 1.0]
	var f := Vector2(t.basis.z.x, t.basis.z.z).normalized()
	var n := azar.randi_range(1, 2)
	for i in n:
		var u := (float(c[0]) + float(c[1])) * 0.5 + (i - (n - 1) * 0.5) * 0.85 + azar.randf_range(-0.15, 0.15)
		var q := t * Vector3(u, 0.0, float(c[3]) + azar.randf_range(0.5, 0.75))
		if libre(obra, Vector2(q.x, q.z), f, Vector2.ONE * 0.3, true) and StreetPlan.street_distance(Vector2(q.x, q.z)) > 7.2:
			obra.parados.append([Vector2(q.x, q.z), (-f).angle() + azar.randf_range(-0.3, 0.3), PLATICA if i == 0 else PARADO, NAN])
	for lado: Array in [[float(c[1]) + 0.45, 0.0], [float(c[0]) - 0.45, 0.0]]:
		var q := t * Vector3(lado[0], 0.0, lado[1])
		if libre(obra, Vector2(q.x, q.z), f, Vector2.ONE * 0.3, true):
			obra.parados.append([Vector2(q.x, q.z), f.angle(), PLATICA, NAN])
			break


static func _sienta(azar: RandomNumberGenerator, obra: Obra, t: Transform3D) -> void:
	var f := Vector2(t.basis.z.x, t.basis.z.z).normalized()
	var dos := azar.randf() < 0.45
	for u: float in ([-0.45, 0.45] if dos else [azar.randf_range(-0.4, 0.4)]):
		var q := t * Vector3(u, 0.0, 0.0)
		obra.parados.append([Vector2(q.x, q.z), f.angle(), SENTADO, t.origin.y])


static func _estaciona(obra: Obra, azar: RandomNumberGenerator, calles: Array, cada: float) -> void:
	var puestos := PackedVector2Array()
	for item: Array in calles:
		var linea: PackedVector2Array = item[0]
		var media: float = item[1]
		if linea.size() < 2 or media < 4.0 or (media < 6.5 and GranPlata.TRANSITO.has(item[2])):
			continue
		var total := Obra.largo(linea)
		# En las angostas sólo de un lado, para que se pueda pasar
		for lado: float in ([-1.0, 1.0] if media > 5.5 else [1.0 if hash(item[2]) % 2 else -1.0]):
			var s := 16.0 + azar.randf() * cada
			while s < total - 16.0:
				var q := Obra.en(linea, s)
				var p := q[0] - q[1].orthogonal() * lado * (media - 1.12)
				s += cada * azar.randf_range(0.3, 1.7) if azar.randf() < 0.6 else 6.6
				if not libre(obra, p, q[1], Vector2(3.0, 1.0)) or Array(puestos).any(func(o: Vector2) -> bool: return o.distance_to(p) < 6.4):
					continue
				# En curva cerrada, o cerca de otra calle, estorba
				if Obra.en(linea, maxf(0.0, s - 12.0))[1].dot(Obra.en(linea, minf(total, s + 6.0))[1]) < 0.9 or _cruce(calles, linea, p):
					continue
				if Obra.pasos().any(func(paso: Array) -> bool: return Obra._chocan(p, q[1], Vector2(3.0, 1.2), paso[0], (paso[1] as Vector2).normalized(), paso[2])):
					continue
				puestos.append(p)
				obra.estacionados.append([p, (q[1] * lado).angle()])
	for patio: Array in PATIOS:
		if patio[0] != obra.id:
			continue
		var eje := Vector2.from_angle(deg_to_rad(patio[3]))
		var n := 0
		for intento in 400:
			var fila := azar.randi_range(-3, 3)
			var p: Vector2 = patio[1] + eje * fila * 17.0 + eje.orthogonal() * azar.randi_range(-14, 14) * 4.0
			if n < int(patio[4]) and p.distance_to(patio[1]) < float(patio[2]) and StreetPlan.street_distance(p) > 12.0 and libre(obra, p, eje, Vector2(4.2, 1.7)) and not Array(puestos).any(func(o: Vector2) -> bool: return o.distance_to(p) < 3.9):
				puestos.append(p)
				obra.estacionados.append([p, eje.angle() + (PI if fila % 2 else 0.0)])
				n += 1


static func _cruce(calles: Array, propia: PackedVector2Array, p: Vector2) -> bool:
	for item: Array in calles:
		var otra: PackedVector2Array = item[0]
		if otra == propia:
			continue
		var cerca := float(item[1]) + 8.0
		for i in range(1, otra.size()):
			if p.distance_squared_to(otra[i]) < 3600.0 and p.distance_to(Geometry2D.get_closest_point_to_segment(p, otra[i - 1], otra[i])) < cerca:
				return true
	return false
