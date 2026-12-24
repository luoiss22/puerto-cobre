class_name Ciudad
extends RefCounted

## Los distritos de la Isla Amurallada. Cada uno son dos scripts en scripts/distritos/:
##   <id>_trazo.gd  sus límites, sus calles y lo que le cambia al relieve (entra al horneado del terreno)
##   <id>.gd        qué se pone y dónde (extiende ciudad_obra.gd)
## y un catálogo de modelos en assets/ciudad/<id>.bin que arma tools/ciudad/<id>.py.
## Aquí se juntan; ciudad_mundo.gd los dibuja.

const IDS := ["relojes", "fundicion", "zoco", "canales", "paseo", "quintas", "caleta", "pueblos"]
const CARPETA := "res://scripts/distritos/"

## Para probar uno solo sin armar los demás; vacío los usa todos
static var solo := ""
static var _trazos: Array[Script] = []
static var _nombres: Array[String] = []


static func activa() -> bool:
	return GranPlata.enabled and Ajustes.valor("mapa", "ciudad")


static func ids() -> Array[String]:
	var lista: Array[String] = []
	for id: String in IDS:
		if (solo == "" or solo == id) and ResourceLoader.exists(CARPETA + id + ".gd"):
			lista.append(id)
	return lista


## Scripts que cambian el terreno: el horneado se repite cuando cambia alguno
static func fuentes() -> Array[String]:
	var lista: Array[String] = ["res://scripts/ciudad.gd"]
	for id: String in IDS:
		if (solo == "" or solo == id) and ResourceLoader.exists(CARPETA + id + "_trazo.gd"):
			lista.append(CARPETA + id + "_trazo.gd")
	return lista


static func refresh() -> void:
	_trazos.clear()
	_nombres.clear()
	if not activa():
		return
	for id: String in IDS:
		if (solo == "" or solo == id) and ResourceLoader.exists(CARPETA + id + "_trazo.gd"):
			var guion := load(CARPETA + id + "_trazo.gd") as Script
			if guion == null or not guion.can_instantiate():
				push_error("No compila el trazo de " + id)
				continue
			_trazos.append(guion)
			_nombres.append(id)


## El distrito que manda en un punto, o vacío
static func distrito(p: Vector2) -> String:
	for i in _trazos.size():
		if _trazos[i].contiene(p):
			return _nombres[i]
	return ""


static func trazo(id: String) -> Script:
	var i := _nombres.find(id)
	return _trazos[i] if i >= 0 else null


static func nombre(p: Vector2) -> String:
	for i in _trazos.size():
		if _trazos[i].contiene(p):
			return _trazos[i].nombre_en(p) if _nombres[i] == "pueblos" else _trazos[i].NOMBRE
	return ""


## Nivel del agua donde se puede nadar (canales y lago del parque), o -INF si está seco
static func agua(p: Vector2) -> float:
	for i in _trazos.size():
		if not _nombres[i] in ["canales", "paseo"] or not _trazos[i].contiene(p):
			continue
		if _nombres[i] == "canales":
			return _trazos[i].agua(p) if _trazos[i].orilla(p) < 0.0 and not _trazos[i]._bajo_calle(p) else -INF
		return _trazos[i].LAGO_Y if _trazos[i].lago(p) < 1.0 else -INF
	return -INF


## Nombres para el mapa grande
static func labels() -> Dictionary:
	if not activa() or _trazos.is_empty():
		return {}
	return {"PASEO DEL COBRE": Vector2(3050, -250), "LAS QUINTAS": Vector2(4020, 60), "LOS RELOJES": Vector2(2480, -20), "LA FUNDICIÓN": Vector2(3330, -1040), "EL ZOCO": Vector2(4640, 0),
		"LOS CANALES": Vector2(3560, 1020), "LA CALETA": Vector2(3680, 1830), "EL ROBLE VIEJO": Vector2(1905, -930), "PEÑA GRIS": Vector2(5100, 735), "CALICANTO": Vector2(2996, 1405), "VUELTA DEL VIENTO": Vector2(4226, -1285)}


## Lugares con número en el mapa
static func places() -> Dictionary:
	if not activa() or _trazos.is_empty():
		return {}
	return {"Palacio del Cobre": Vector2(3582, -60), "Torre del Reloj": Vector2(2438, -81), "Teatro del Cobre": Vector2(3112, -218), "Mercado de la Cúpula": Vector2(4617, 86), "Dársena de los Canales": Vector2(3298, 1112),
		"Patio del Tren": Vector2(3222, -985), "Faro de la Caleta": Vector2(4051, 1704)}


## Relieve con lo que le cambia cada distrito: canales, terrazas, explanadas
static func relieve(p: Vector2, y: float) -> float:
	for t in _trazos:
		if t.contiene(p):
			return t.relieve(p, y)
	return y


## Qué tan pisado está el suelo: 1 es tierra con laja y 0 pasto
static func pisado(p: Vector2) -> float:
	for t in _trazos:
		if t.contiene(p):
			return t.pisado(p)
	return 0.0


# --- Calles -------------------------------------------------------------------------------

## Junta las calles de todos: donde dos se cruzan quedan con el mismo punto, y donde tocan una calle de la
## isla se pegan a su nodo más cercano. Regresa [nombre, línea, media anchura, piso]
static func calles() -> Array[Array]:
	var lista: Array[Array] = []
	for i in _trazos.size():
		for item: Array in _trazos[i].calles():
			lista.append([item[0], (item[1] as PackedVector2Array).duplicate(), item[2], item[3]])
	if lista.is_empty():
		return lista
	var viejas: Array[PackedVector2Array] = []
	for nombre_calle: String in GranPlata.calles:
		viejas.append(GranPlata.calles[nombre_calle])
	var salen: Array[Array] = []
	var cortes: Array[Dictionary] = []
	for item in lista:
		cortes.append({})
	for a in lista.size():
		var la: PackedVector2Array = lista[a][1]
		for i in la.size() - 1:
			for b in range(a, lista.size()):
				var lb: PackedVector2Array = lista[b][1]
				for j in range(i + 2 if a == b else 0, lb.size() - 1):
					var x: Variant = _cruce(la[i], la[i + 1], lb[j], lb[j + 1])
					if x == null:
						continue
					var q := (x as Vector2).snapped(Vector2.ONE * 0.5)
					# Si el cruce cae casi en una punta, manda la punta
					for e: Vector2 in [la[i], la[i + 1], lb[j], lb[j + 1]]:
						if e.distance_to(x) < 3.0:
							q = e.snapped(Vector2.ONE * 0.5)
							break
					_corta(cortes[a], i, q)
					_corta(cortes[b], j, q)
			for vieja in viejas:
				for j in vieja.size() - 1:
					var x: Variant = _cruce(la[i], la[i + 1], vieja[j], vieja[j + 1])
					if x != null:
						_corta(cortes[a], i, vieja[j] if vieja[j].distance_to(x) < vieja[j + 1].distance_to(x) else vieja[j + 1])
	for a in lista.size():
		var la: PackedVector2Array = lista[a][1]
		var linea := PackedVector2Array()
		for i in la.size():
			var punto := la[i].snapped(Vector2.ONE * 0.5)
			if i == 0 or i == la.size() - 1:
				punto = _pega(punto, viejas)
			_agrega(linea, punto)
			if i == la.size() - 1:
				break
			var puntos: Array = cortes[a].get(i, [])
			puntos.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.distance_squared_to(la[i]) < q.distance_squared_to(la[i]))
			for p: Vector2 in puntos:
				_agrega(linea, p)
		if linea.size() < 2:
			continue
		# Un nodo cada 14 m para que la rasante siga el terreno
		var fina := PackedVector2Array([linea[0]])
		for i in range(1, linea.size()):
			var n := maxi(1, roundi(linea[i - 1].distance_to(linea[i]) / 14.0))
			for k in range(1, n + 1):
				fina.append(linea[i - 1].lerp(linea[i], float(k) / n) if k < n else linea[i])
		salen.append([lista[a][0], fina, lista[a][2], lista[a][3]])
	return salen


static func _agrega(linea: PackedVector2Array, p: Vector2) -> void:
	if linea.is_empty() or linea[-1].distance_to(p) > 0.6:
		linea.append(p)


static func _corta(cortes: Dictionary, i: int, p: Vector2) -> void:
	if not cortes.has(i):
		cortes[i] = []
	if not (cortes[i] as Array).has(p):
		(cortes[i] as Array).append(p)


static func _cruce(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> Variant:
	if maxf(a.x, b.x) < minf(c.x, d.x) or maxf(c.x, d.x) < minf(a.x, b.x) or maxf(a.y, b.y) < minf(c.y, d.y) or maxf(c.y, d.y) < minf(a.y, b.y):
		return null
	return Geometry2D.segment_intersects_segment(a, b, c, d)


## Una punta a menos de 16 m de una calle de la isla se pega a su nodo
static func _pega(p: Vector2, viejas: Array[PackedVector2Array]) -> Vector2:
	var mejor := p
	var lejos := 16.0
	for vieja in viejas:
		for q in vieja:
			if q.distance_to(p) < lejos:
				lejos = q.distance_to(p)
				mejor = q
	return mejor
