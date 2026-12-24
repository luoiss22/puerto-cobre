extends RefCounted

## Base de cada distrito de la ciudad: catálogo de modelos y acomodo. Los scripts/distritos/<id>.gd la
## extienden y ponen todo en armar(). Nada se encima: cada pieza revisa que no pise calles, muros, agua ni a
## otra pieza, y que no haya otra igual cerca. ciudad_mundo.gd convierte lo puesto en mallas.
##
## Posiciones en metros (X, Z). `frente` es hacia dónde mira la fachada, también en (X, Z).

const CELDA := 64.0
const NIVELES := 3
## Orden de tools/ciudad/kit.py
const CAPAS := ["liso", "cal", "ladrillo", "sillar", "piedra", "teja", "rayado", "adoquin", "hojas", "losa", "madera", "lamina"]
const METROS := [Vector2(4, 4), Vector2(4, 4), Vector2(1.92, 1.2), Vector2(4.4, 3.36), Vector2(2.6, 2.6), Vector2(3.4, 3.4), Vector2(1.76, 3.5), Vector2(3, 3), Vector2(1.6, 1.6), Vector2(3, 3), Vector2(1.2, 2.4), Vector2(2.4, 4.8)]
enum Clase { NORMAL, MURO, LUZ, VIDRIO, AGUA, TELA, HOJA }

## Con campos y no en un arreglo: un PackedArray sacado de un Array es una copia
class Suelta:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c0 := PackedInt32Array()
	var c1 := PackedInt32Array()
	var solido := PackedVector3Array()

var id := ""
var trazo: Script
var rng := RandomNumberGenerator.new()
## nombre -> {planta, todo, alto, choque, grupo, niveles: [[vértices, normales, uv, color, dato] x 3]}
var modelos := {}
## [nombre, Transform3D, Color]
var puestas: Array[Array] = []
## Árboles, bancas y demás del juego
var kits := KitBatch.new()
## Suelos, canales, bardas: celda -> Suelta
var sueltas := {}
var rechazos := {}
## Líneas libres de estorbos por donde camina la gente
var paseantes: Array[PackedVector2Array] = []
var _usos := {}
var _pisos := 0
## Lo que ya está ocupado, de todos los distritos: celda -> [centro, eje, medidas medias]
static var _ocupado := {}


static func limpia() -> void:
	_ocupado.clear()
	for paso in pasos():
		aparta(paso[0], paso[1], paso[2])


# --- Lo que escribe cada distrito -----------------------------------------------------------

func armar() -> void:
	pass


## Nodos propios: letreros, luces, cosas que se mueven
func vivir(_mundo: Node3D) -> void:
	pass


## Lugares sin suelo firme donde no debe caer una casa
func es_agua(_p: Vector2) -> bool:
	return false


# --- Paso a los elevadores ---

## Lo que queda libre para llegar en coche a cada elevador de la muralla: enfrente de la cabina, y pegado al muro
## hasta la calzada de su puerta. Cada uno es [centro, rumbo, medias medidas]
static func pasos() -> Array[Array]:
	var out: Array[Array] = []
	if not Muralla.activa():
		return out
	for k in 12:
		var e := Muralla.sitio_elevador(k)
		var dentro := -Vector2(e.z, e.w)
		var frente := Vector2(e.x, e.y) + dentro * (Muralla.ELEVADOR_O + 17.0)
		out.append([frente, dentro, Vector2(10.0, 7.0)])
		var q := Muralla.en(k / 4, Muralla.puertas(k / 4)[k % 4])
		var puerta := Vector2(q.x, q.y) - Vector2(q.z, q.w) * (Muralla.ELEVADOR_O + 17.0)
		out.append([(frente + puerta) * 0.5, (puerta - frente).normalized(), Vector2(frente.distance_to(puerta) * 0.5, 6.0)])
	return out


## Quita lo que haya quedado en esos pasos aunque se pusiera a mano
func despeja() -> void:
	for paso: Array in pasos():
		var centro: Vector2 = paso[0]
		var eje: Vector2 = paso[1]
		var medio: Vector2 = paso[2]
		var cerca := medio.length() + 40.0
		puestas = puestas.filter(func(item: Array) -> bool:
			var t: Transform3D = item[1]
			if Vector2(t.origin.x, t.origin.z).distance_to(centro) > cerca:
				return true
			var pl: Array = modelos[item[0]]["todo"]
			for i in 5:
				for j in 5:
					var p := t * Vector3(lerpf(pl[0], pl[1], i / 4.0), 0.0, lerpf(pl[2], pl[3], j / 4.0))
					var d := Vector2(p.x, p.z) - centro
					if absf(d.dot(eje)) < medio.x and absf(d.cross(eje)) < medio.y:
						return false
			return true)
		var libre := func(p: Vector3) -> bool:
			var d := Vector2(p.x, p.z) - centro
			return absf(d.dot(eje)) > medio.x + 0.8 or absf(d.cross(eje)) > medio.y + 0.8
		for clave: Variant in kits._items:
			kits._items[clave] = (kits._items[clave] as Array).filter(func(item: Array) -> bool: return libre.call((item[0] as Transform3D).origin))
		for clave: Variant in kits._bodies:
			kits._bodies[clave] = (kits._bodies[clave] as Array).filter(func(item: Array) -> bool: return libre.call((item[1] as Transform3D).origin))


# --- Acomodo guardado -----------------------------------------------------------------------

const NO_SE_GUARDA := ["id", "trazo", "rng", "modelos", "puestas", "kits", "sueltas", "rechazos", "_usos", "_pisos"]


## Todo lo que dejó armar(), en datos sueltos, para no repetirlo en cada carga
func resumen() -> Dictionary:
	var otras := {}
	for item in get_property_list():
		if item["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not item["name"] in NO_SE_GUARDA:
			var valor: Variant = get(item["name"])
			if _simple(valor):
				otras[item["name"]] = valor
	var suelos := {}
	for k: Vector2i in sueltas:
		var s: Suelta = sueltas[k]
		suelos[k] = [s.v, s.n, s.uv, s.c0, s.c1, s.solido]
	var cuerpos := {}
	for k: Vector2i in kits._bodies:
		cuerpos[k] = (kits._bodies[k] as Array).map(func(c: Array) -> Array: return [(c[0] as BoxShape3D).size, c[1]])
	# Copia: commit() vacía la lista de plantas antes de que esto llegue al disco
	return {"puestas": puestas, "plantas": kits._items.duplicate(), "cuerpos": cuerpos, "suelos": suelos, "otras": otras}


func recupera(datos: Dictionary) -> void:
	puestas.assign(datos["puestas"])
	for item in puestas:
		# Las copias con nombre propio ("seto:12") usan el modelo de antes de los dos puntos
		if not modelos.has(item[0]):
			modelos[item[0]] = modelos[(item[0] as String).get_slice(":", 0)]
	kits._items = datos["plantas"]
	for k: Vector2i in datos["cuerpos"]:
		for c: Array in datos["cuerpos"][k]:
			kits.collider(c[0], c[1])
	for k: Vector2i in datos["suelos"]:
		var s := Suelta.new()
		var d: Array = datos["suelos"][k]
		s.v = d[0]
		s.n = d[1]
		s.uv = d[2]
		s.c0 = d[3]
		s.c1 = d[4]
		s.solido = d[5]
		sueltas[k] = s
	for nombre: String in datos["otras"]:
		var valor: Variant = datos["otras"][nombre]
		if valor is Array:
			(get(nombre) as Array).assign(valor)
		else:
			set(nombre, valor)


static func _simple(valor: Variant) -> bool:
	if valor is Object or valor is Callable:
		return false
	if valor is Array:
		return (valor as Array).all(_simple)
	if valor is Dictionary:
		return (valor as Dictionary).values().all(_simple)
	return true


## Busca tramos de banqueta sin estorbos a los lados de las calles del distrito
func paseos() -> void:
	var lineas := []
	for item: Array in trazo.calles():
		lineas.append([GranPlata.calles.get(item[0], PackedVector2Array()), float(item[2])])
	for nombre in ["Ronda de la Ciudad", "Ronda Real", "Ronda de la Ribera", "Ronda de los Campos", "Calzada del Puente", "Calzada del Norte", "Calzada del Sur", "Calzada del Oriente"]:
		lineas.append([calle(nombre), StreetPlan.CALLE if nombre in ["Ronda de la Ribera", "Ronda de los Campos"] else StreetPlan.AVENIDA])
	var gajos: Array[PackedVector2Array] = []
	for item: Array in lineas:
		var linea: PackedVector2Array = item[0]
		if linea.size() < 2:
			continue
		var total := largo(linea)
		for lado: float in [-1.0, 1.0]:
			var tramo := PackedVector2Array()
			var s := 4.0
			while s < total:
				var q := en(linea, s)
				var p := q[0] - q[1].orthogonal() * lado * (float(item[1]) + 1.3)
				s += 5.0
				if trazo.contiene(p) and not es_agua(p) and not pisa_muro(p) and StreetPlan.street_distance(p) > 7.5 and not ocupado(p, q[1], Vector2(2.7, 0.45)):
					tramo.append(p)
					if tramo.size() < 22:
						continue
				if tramo.size() >= 7:
					gajos.append(tramo)
				tramo = PackedVector2Array()
			if tramo.size() >= 7:
				gajos.append(tramo)
	# Repartidos por todo el distrito, no los primeros que salieron
	var cuantos := mini(gajos.size(), 26 if gajos.size() > 40 else 14)
	for i in cuantos:
		paseantes.append(gajos[i * gajos.size() / cuantos])


# --- Catálogo -----------------------------------------------------------------------------

func cargar() -> bool:
	var bytes := FileAccess.get_file_as_bytes("res://assets/ciudad/%s.bin" % id)
	if bytes.size() < 12 or bytes.slice(0, 4).get_string_from_ascii() != "CIUD":
		push_error("Falta el catálogo del distrito " + id)
		return false
	var cabeza := bytes.decode_u32(4)
	var datos: Dictionary = JSON.parse_string(bytes.slice(12, 12 + cabeza).get_string_from_utf8())
	var crudo := bytes.slice(12 + cabeza, 12 + cabeza + bytes.decode_u32(8)).decompress(int(datos["largo"]), FileAccess.COMPRESSION_DEFLATE)
	for nombre: String in datos["modelos"]:
		var m: Dictionary = datos["modelos"][nombre]
		var niveles := []
		for item: Array in m["niveles"]:
			var a := int(item[0])
			var n := int(item[2])
			niveles.append([crudo.slice(a, a + n * 12).to_vector3_array(), crudo.slice(a + n * 12, a + n * 24).to_vector3_array(),
				crudo.slice(a + n * 24, a + n * 32).to_vector2_array(), crudo.slice(a + n * 32, a + n * 36), crudo.slice(a + n * 36, a + n * 40)])
		m["niveles"] = niveles
		modelos[nombre] = m
	return true


## Nombres de los modelos de uno o varios grupos
func grupo(cuales: Variant) -> Array[String]:
	var lista: Array[String] = []
	for nombre: String in modelos:
		if modelos[nombre]["grupo"] in (cuales if cuales is Array else [cuales]):
			lista.append(nombre)
	return lista


func ancho(nombre: String) -> float:
	return float(modelos[nombre]["planta"][1]) - float(modelos[nombre]["planta"][0])


func fondo(nombre: String) -> float:
	return float(modelos[nombre]["planta"][3]) - float(modelos[nombre]["planta"][2])


## El modelo de la lista que tenga más lejos a otro igual, con algo de azar entre los buenos
func elige(lista: Array, p: Vector2, igual := 60.0) -> String:
	var buenos: Array[String] = []
	var mejor: String = lista[0]
	var lejos := -1.0
	for nombre: String in lista:
		var d := 1.0e6
		for q: Vector2 in _usos.get(nombre, []):
			d = minf(d, q.distance_to(p))
		if d >= igual:
			buenos.append(nombre)
		if d > lejos:
			lejos = d
			mejor = nombre
	return buenos[rng.randi() % buenos.size()] if not buenos.is_empty() else mejor


# --- Poner --------------------------------------------------------------------------------

func suelo(p: Vector2) -> float:
	return CityGrid.ground_y(p.x, p.y) + CityTerrain.COLLISION_LIFT


## Tinte suave para que dos casas del mismo modelo no salgan del mismo color
func tinte() -> Color:
	var c := Color.from_hsv(rng.randf_range(0.04, 0.16), rng.randf_range(0.0, 0.16), rng.randf_range(0.78, 1.0))
	return c.lerp(Color.from_hsv(rng.randf_range(0.45, 0.6), 0.10, 0.92), 0.8 if rng.randf() < 0.18 else 0.0)


## Pone un modelo y regresa si cupo. Opciones:
##   margen     metros libres alrededor (negativo deja que se toquen). -0.3
##   calle      metros entre la orilla de la calzada y la pieza. 1.2
##   igual      distancia mínima a otra del mismo modelo. 34
##   pendiente  desnivel máximo bajo la pieza. 3.0
##   y          altura fija en vez de la del suelo;  hundir: metros que baja
##   escala, tinte
##   forzar     true: sin revisar nada (tú ya viste que cabe)
##   fuera      true: puede salirse de los límites del distrito
##   muros      false: puede acercarse a las murallas
func pon(nombre: String, p: Vector2, frente: Vector2, op := {}) -> bool:
	if not modelos.has(nombre):
		push_error("%s: no hay modelo %s" % [id, nombre])
		return false
	var m: Dictionary = modelos[nombre]
	var f := frente.normalized()
	var u := Vector2(f.y, -f.x)
	var e: float = op.get("escala", 1.0)
	var pl: Array = m["planta"]
	var medio := Vector2(float(pl[1]) - float(pl[0]), float(pl[3]) - float(pl[2])) * 0.5 * e
	var centro := p + u * (float(pl[0]) + float(pl[1])) * 0.5 * e + f * (float(pl[2]) + float(pl[3])) * 0.5 * e
	var alto := -INF
	var bajo := INF
	var enfrente := -INF
	var na := maxi(2, ceili(medio.x * 2.0 / 3.0))
	var nb := maxi(2, ceili(medio.y * 2.0 / 3.0))
	var forzar: bool = op.get("forzar", false)
	if not forzar and _repetida(nombre, p, op.get("igual", 34.0)):
		return _rechaza("repetida")
	for i in na + 1:
		for j in nb + 1:
			if i > 0 and i < na and j > 0 and j < nb:
				continue
			var q := centro + u * medio.x * (2.0 * i / na - 1.0) + f * medio.y * (2.0 * j / nb - 1.0)
			var h := suelo(q)
			alto = maxf(alto, h)
			bajo = minf(bajo, h)
			if j == nb:
				enfrente = maxf(enfrente, h)
			if forzar:
				continue
			if StreetPlan.street_distance(q) < 7.0 + float(op.get("calle", 1.2)):
				return _rechaza("calle")
			if es_agua(q):
				return _rechaza("agua")
			if not op.get("fuera", false) and not trazo.contiene(q):
				return _rechaza("fuera")
			if op.get("muros", true) and pisa_muro(q):
				return _rechaza("muro")
	if not forzar:
		if not op.has("y") and alto - bajo > float(op.get("pendiente", 3.0)):
			return _rechaza("pendiente")
		if ocupado(centro, u, medio + Vector2.ONE * float(op.get("margen", -0.3))):
			return _rechaza("encimada")
	aparta(centro, u, medio)
	var y: float = op.get("y", enfrente) - float(op.get("hundir", 0.0))
	var base := Basis(Vector3(u.x, 0, u.y), Vector3.UP, Vector3(f.x, 0, f.y)).scaled(Vector3.ONE * e)
	puestas.append([nombre, Transform3D(base, Vector3(p.x, y, p.y)), op.get("tinte", tinte())])
	if not _usos.has(nombre):
		_usos[nombre] = []
	(_usos[nombre] as Array).append(p)
	return true


func _rechaza(porque: String) -> bool:
	rechazos[porque] = int(rechazos.get(porque, 0)) + 1
	return false


func _repetida(nombre: String, p: Vector2, lejos: float) -> bool:
	for q: Vector2 in _usos.get(nombre, []):
		if q.distance_to(p) < lejos:
			return true
	return false


static func pisa_muro(p: Vector2) -> bool:
	for k in 3:
		var d := GranPlata.del_muro(k, p)
		if d > -36.0 and d < 96.0:
			return true
	return false


## Aparta un rectángulo para que nada caiga ahí: plazas, patios, fuentes
static func aparta(centro: Vector2, eje: Vector2, medio: Vector2) -> void:
	var r := medio.length()
	for x in range(floori((centro.x - r) / 32.0), floori((centro.x + r) / 32.0) + 1):
		for z in range(floori((centro.y - r) / 32.0), floori((centro.y + r) / 32.0) + 1):
			var k := Vector2i(x, z)
			if not _ocupado.has(k):
				_ocupado[k] = []
			(_ocupado[k] as Array).append([centro, eje.normalized(), medio])


func ocupado(centro: Vector2, eje: Vector2, medio: Vector2) -> bool:
	var u := eje.normalized()
	var r := medio.length()
	for x in range(floori((centro.x - r) / 32.0), floori((centro.x + r) / 32.0) + 1):
		for z in range(floori((centro.y - r) / 32.0), floori((centro.y + r) / 32.0) + 1):
			for otro: Array in _ocupado.get(Vector2i(x, z), []):
				if _chocan(centro, u, medio, otro[0], otro[1], otro[2]):
					return true
	return false


static func _chocan(a: Vector2, u: Vector2, m: Vector2, b: Vector2, w: Vector2, n: Vector2) -> bool:
	var d := b - a
	var v := u.orthogonal()
	var x := w.orthogonal()
	for eje: Vector2 in [u, v, w, x]:
		if absf(d.dot(eje)) >= m.x * absf(u.dot(eje)) + m.y * absf(v.dot(eje)) + n.x * absf(w.dot(eje)) + n.y * absf(x.dot(eje)):
			return false
	return true


# --- Acomodos -----------------------------------------------------------------------------

## Largo recorrido y punto con su dirección a lo largo de una línea
static func largo(linea: PackedVector2Array) -> float:
	var s := 0.0
	for i in range(1, linea.size()):
		s += linea[i - 1].distance_to(linea[i])
	return s


static func en(linea: PackedVector2Array, s: float) -> Array[Vector2]:
	for i in range(1, linea.size()):
		var d := linea[i - 1].distance_to(linea[i])
		if (s <= d or i == linea.size() - 1) and d > 0.0:
			return [linea[i - 1].lerp(linea[i], s / d), (linea[i] - linea[i - 1]) / d]
		s -= d
	return [linea[0], Vector2.RIGHT]


## Casas a un lado de una calle, una tras otra y con la fachada hacia ella. lado: 1 a la derecha del sentido
## de la línea y -1 a la izquierda. Cada elemento de `lista` es un nombre de modelo, o "_" y un número para
## dejar ese hueco. Opciones, además de las de pon():
##   media    del eje de la calle a la fachada (media calzada + banqueta). 7.4
##   desde, hasta   metros sobre la línea
##   azar     true: escoge de la lista en vez de seguirla en orden (la repite hasta acabar la calle)
##   junta    metros entre casas. 0.05      entra: cuánto puede remeterse al azar. 0.5
##   hueco    probabilidad de dejar un hueco (con azar). 0.04
## Regresa cuántas puso.
func hilera(linea: PackedVector2Array, lado: int, lista: Array, op := {}) -> int:
	var fin: float = minf(op.get("hasta", INF), largo(linea))
	var s: float = op.get("desde", 0.0)
	var media: float = op.get("media", 7.4)
	var azar: bool = op.get("azar", false)
	var k := 0
	var van := 0
	var fallas := 0
	while s < fin and (azar or k < lista.size()):
		var item: String = elige(lista, en(linea, s)[0], op.get("lejos", 70.0)) if azar else lista[k]
		if item.begins_with("_"):
			s += float(item.substr(1))
			k += 1
			continue
		if azar and rng.randf() < float(op.get("hueco", 0.04)):
			s += rng.randf_range(2.0, 5.0)
			continue
		var w := ancho(item) * float(op.get("escala", 1.0))
		if s + w > fin + 1.0:
			break
		var q := en(linea, s + w * 0.5)
		var afuera := q[1].orthogonal() * -float(lado)
		var p := q[0] + afuera * (media + rng.randf_range(0.0, op.get("entra", 0.5)))
		if pon(item, p, (-afuera).rotated(rng.randf_range(-0.03, 0.03)), op):
			van += 1
			fallas = 0
			k += 1
			s += w + float(op.get("junta", 0.05))
		else:
			fallas += 1
			s += 1.5
			# En orden, la que no cabe después de avanzar 30 m se salta
			if not azar and fallas > 20:
				k += 1
				fallas = 0
	return van


## Llena lo que quedó libre dentro de un rectángulo con casas en desorden. Opciones, además de las de pon():
##   paso     metros entre intentos. 11     prob: probabilidad de intentar. 0.9
##   mira     Callable(p) -> Vector2 con el frente; si falta, mira a la calle más cercana
##   dentro   Callable(p) -> bool para limitar la zona
func rellena(zona: Rect2, lista: Array, op := {}) -> int:
	var paso: float = op.get("paso", 11.0)
	var van := 0
	var z := zona.position.y
	while z < zona.end.y:
		var x := zona.position.x
		while x < zona.end.x:
			var p := Vector2(x, z) + Vector2(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.45, 0.45)) * paso
			x += paso
			if rng.randf() > float(op.get("prob", 0.9)) or not trazo.contiene(p):
				continue
			if op.has("dentro") and not (op["dentro"] as Callable).call(p):
				continue
			var f: Vector2
			if op.has("mira"):
				f = (op["mira"] as Callable).call(p)
			else:
				f = hacia_calle(p)
			f = f.rotated(rng.randf_range(-0.12, 0.12))
			if pon(elige(lista, p, op.get("lejos", 70.0)), p, f, op):
				van += 1
		z += paso
	return van


## Dirección hacia la calle más cercana
func hacia_calle(p: Vector2) -> Vector2:
	var cerca := StreetPlan.nearest_street(p, 60.0, 0)
	if int(cerca[0]) < 0:
		return Vector2.from_angle(rng.randf() * TAU)
	var e: Vector4 = StreetPlan.segments[int(cerca[0])]
	var q := Geometry2D.get_closest_point_to_segment(p, Vector2(e.x, e.y), Vector2(e.z, e.w))
	return (q - p).normalized() if q.distance_to(p) > 0.1 else Vector2.RIGHT


## Línea de una calle ya trazada, de este distrito o de la isla ("Ronda de la Ciudad", "Calzada del Puente"...)
func calle(nombre: String) -> PackedVector2Array:
	return GranPlata.calles.get(nombre, PackedVector2Array())


## Planta, banca u otro modelo del kit del juego (KitCatalog.has(id) dice si existe)
func mata(kit: String, p: Vector2, escala := 1.0, solido := true, giro := NAN) -> void:
	var a := rng.randf() * TAU if is_nan(giro) else giro
	var t := Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * escala), Vector3(p.x, CityGrid.ground_y(p.x, p.y), p.y))
	kits.add(kit, KitBatch.settle(kit, t), Color(0, 0, 0), solido)


## Árbol sólo si el lugar está libre
func arbol(kit: String, p: Vector2, escala := 1.0) -> bool:
	if StreetPlan.street_distance(p) < 8.6 or es_agua(p) or pisa_muro(p) or ocupado(p, Vector2.RIGHT, Vector2.ONE * 1.2):
		return false
	aparta(p, Vector2.RIGHT, Vector2.ONE * 0.9)
	mata(kit, p, escala)
	return true


# --- Suelos, agua y bardas ------------------------------------------------------------------

func _caja_suelta(p: Vector2) -> Suelta:
	var k := Vector2i((p / CELDA).floor())
	if not sueltas.has(k):
		sueltas[k] = Suelta.new()
	return sueltas[k]


## Triángulos sueltos en coordenadas del mundo, de 3 en 3
func triangulos(v: PackedVector3Array, uv: PackedVector2Array, capa: String, color: Color, clase := Clase.NORMAL, rug := 0.85, solido := false) -> void:
	var k := CAPAS.find(capa)
	for i in range(0, v.size() - 2, 3):
		var medio := (v[i] + v[i + 1] + v[i + 2]) / 3.0
		var caja := _caja_suelta(Vector2(medio.x, medio.z))
		var n := (v[i + 2] - v[i]).cross(v[i + 1] - v[i]).normalized()
		if n.y < -0.01:
			n = -n
		for j in 3:
			caja.v.append(v[i + j])
			caja.n.append(n)
			caja.uv.append(uv[i + j] / (METROS[k] as Vector2))
			caja.c0.append(color.r8 | (color.g8 << 8) | (color.b8 << 16) | (255 << 24))
			caja.c1.append(k | (int(rug * 255.0) << 8) | (clase << 24))
			if solido:
				caja.solido.append(v[i + j])


## Cubre un polígono: plaza, patio, banqueta. Sigue el terreno, o queda plano si se da `y`
func piso(poligono: PackedVector2Array, capa := "losa", color := Color("a8a296"), y := NAN, alza := 0.05, clase := Clase.NORMAL) -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	# Cada piso un poco más arriba que el anterior, para que dos encimados no parpadeen
	_pisos += 1
	var sube := alza + 0.004 * (_pisos % 6)
	var indices := Geometry2D.triangulate_polygon(poligono)
	var cola: Array[PackedVector2Array] = []
	for i in range(0, indices.size(), 3):
		cola.append(PackedVector2Array([poligono[indices[i]], poligono[indices[i + 1]], poligono[indices[i + 2]]]))
	var paso := 4.0 if is_nan(y) else 40.0
	while not cola.is_empty():
		var t: PackedVector2Array = cola.pop_back()
		var mayor := 0
		for i in 3:
			if t[i].distance_to(t[(i + 1) % 3]) > t[mayor].distance_to(t[(mayor + 1) % 3]):
				mayor = i
		var a := t[mayor]
		var b := t[(mayor + 1) % 3]
		var c := t[(mayor + 2) % 3]
		if a.distance_to(b) > paso:
			var m := (a + b) * 0.5
			cola.append(PackedVector2Array([a, m, c]))
			cola.append(PackedVector2Array([m, b, c]))
			continue
		for q: Vector2 in t:
			v.append(Vector3(q.x, (suelo(q) if is_nan(y) else y) + sube, q.y))
			uv.append(q)
	triangulos(v, uv, capa, color, clase, 0.1 if clase == Clase.AGUA else 0.88)


func agua(poligono: PackedVector2Array, y: float, color := Color("24504c")) -> void:
	piso(poligono, "liso", color, y, 0.0, Clase.AGUA)


## Franja a lo largo de una línea, del lado `desde` al `hasta` del eje (positivo a la derecha)
func banda(linea: PackedVector2Array, desde: float, hasta: float, capa := "losa", color := Color("a8a296"), y := NAN, alza := 0.06) -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var total := largo(linea)
	var n := maxi(1, ceili(total / 4.0))
	var filas: Array[PackedVector2Array] = []
	for i in n + 1:
		var q := en(linea, total * i / n)
		var der := -q[1].orthogonal()
		filas.append(PackedVector2Array([q[0] + der * desde, q[0] + der * (desde + hasta) * 0.5, q[0] + der * hasta]))
	var alto := func(p: Vector2) -> Vector3: return Vector3(p.x, (suelo(p) if is_nan(y) else y) + alza, p.y)
	for i in n:
		for j in 2:
			var q := [filas[i][j], filas[i + 1][j], filas[i + 1][j + 1], filas[i][j + 1]]
			var s0 := total * i / n
			var s1 := total * (i + 1) / n
			var o0 := lerpf(desde, hasta, j * 0.5)
			var o1 := lerpf(desde, hasta, (j + 1) * 0.5)
			var t := [Vector2(o0, s0), Vector2(o0, s1), Vector2(o1, s1), Vector2(o1, s0)]
			for c: int in [0, 1, 2, 0, 2, 3]:
				v.append(alto.call(q[c]))
				uv.append(t[c])
	triangulos(v, uv, capa, color)


## Barda, malecón o pretil sólido a lo largo de una línea. `y` es el nivel de arriba; si falta, sube `alto`
## metros sobre el suelo. Baja `hundido` metros más abajo del suelo
func barda(linea: PackedVector2Array, grueso: float, alto: float, capa := "piedra", color := Color("a39c8d"), y := NAN, hundido := 1.5, solido := true) -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var total := largo(linea)
	var n := maxi(1, ceili(total / 5.0))
	var g := grueso * 0.5
	var antes := []
	for i in n + 1:
		var s := total * i / n
		var q := en(linea, s)
		var der := -q[1].orthogonal() * g
		var piso_aqui := suelo(q[0])
		var arriba := piso_aqui + alto if is_nan(y) else y
		var abajo := minf(piso_aqui, arriba - alto) - hundido
		var fila := [Vector3(q[0].x - der.x, abajo, q[0].y - der.y), Vector3(q[0].x - der.x, arriba, q[0].y - der.y),
			Vector3(q[0].x + der.x, arriba, q[0].y + der.y), Vector3(q[0].x + der.x, abajo, q[0].y + der.y), s]
		if i > 0:
			for j in 3:
				var c := [antes[j], fila[j], fila[j + 1], antes[j + 1]]
				var t := [Vector2(antes[4], -(antes[j] as Vector3).y), Vector2(s, -(fila[j] as Vector3).y), Vector2(s, -(fila[j + 1] as Vector3).y), Vector2(antes[4], -(antes[j + 1] as Vector3).y)]
				if j == 1:
					t = [Vector2(antes[4], 0), Vector2(s, 0), Vector2(s, grueso), Vector2(antes[4], grueso)]
				for e: int in [0, 1, 2, 0, 2, 3]:
					v.append(c[e])
					uv.append(t[e])
		if i == 0 or i == n:
			for e: int in [0, 1, 2, 0, 2, 3]:
				v.append(fila[e])
				uv.append(Vector2(0.0 if e < 2 else grueso, -(fila[e] as Vector3).y))
		antes = fila
	triangulos(v, uv, capa, color, Clase.NORMAL, 0.88, solido)


## Luz cálida que se apaga de lejos. Pocas: sólo en plazas y lugares importantes
func farol(mundo: Node3D, p: Vector3, color := Color("ffc58a"), energia := 1.6, alcance := 18.0) -> OmniLight3D:
	var luz := OmniLight3D.new()
	luz.position = p
	luz.light_color = color
	luz.light_energy = energia
	luz.omni_range = alcance
	luz.distance_fade_enabled = true
	luz.distance_fade_begin = 70.0
	luz.distance_fade_length = 25.0
	luz.add_to_group("faroles_ciudad")
	mundo.add_child(luz)
	return luz
