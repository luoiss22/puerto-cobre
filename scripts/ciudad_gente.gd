extends Node

## La gente y los coches estacionados de los distritos. Son miles de lugares, así que sólo existen los que
## están cerca de la cámara: se van creando de a poco conforme avanzas y se quitan al alejarte. El reparto lo
## hace ciudad_vida.gd.

const Vida := preload("res://scripts/ciudad_vida.gd")
const Obra := preload("res://scripts/ciudad_obra.gd")
const CAR_SCENE: PackedScene = preload("res://scenes/car.tscn")
const CELDA := 48.0
const VE_GENTE := 125.0
const QUITA_GENTE := 165.0
const VE_COCHES := 140.0
const QUITA_COCHES := 190.0
## Más cerca de esto nadie aparece a la vista
const SIN_BROTAR := 48.0

class Lugar:
	var p := Vector3.ZERO
	## Camina por la ruta; si está vacía, se queda en `p` viendo hacia `mira`
	var ruta := PackedVector3Array()
	var tramo := 0
	var mira := 0.0
	var hace := 0
	var ropa := 0
	var modelo: VehicleDefinition
	var nodo: Node3D
	## No vuelve antes de este momento, en milisegundos
	var hasta := 0
	## De las otras islas: su ruta se revisa contra las colisiones la primera vez, y cuántas veces no cupo
	var revisa := false
	var fallas := 0
	## Desde cuándo no avanza quien debería ir caminando, y dónde
	var quieto := 0
	var sitio := Vector3.ZERO
	## Coche en una calle angosta: sólo si por ahí no pasa el tráfico
	var angosta := false

var lugares: Array[Lugar] = []
var _celdas := {}
## Los que ya tienen turno para aparecer: uno por cuadro, para que el juego no dé tirones
var _cola: Array[Lugar] = []
var _vivos: Array[Lugar] = []
var _reloj := 0.0
## Cuántas personas y cuántos coches estacionados puede haber a la vez
var _tope := [0, 0]
## Al llegar de golpe a otro lugar (al aparecer, o en un viaje) la gente ya estaba ahí
var _llego := 0.0
var _ojo_antes := Vector3.INF
## Los cuerpos se cargan una vez: el primero de cada uno tarda diez veces más
var _cuerpos: Array[Resource] = []
## Ropa y modelos de coche ya cargados, para no repetir la búsqueda
var _azar := RandomNumberGenerator.new()
var _modelos := {}
var _tanta := 1.0
var _tantos := 1.0
## Cuadros de 6 m por donde pasa el tráfico, y los coches que ya se anotaron
var _paso := {}
var _anotados := {}
var _piso := PhysicsRayQueryParameters3D.new()
var _hueco := PhysicsShapeQueryParameters3D.new()
var _hueco_coche := PhysicsShapeQueryParameters3D.new()


func build(obras: Array) -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var tanta := Ajustes.num("mapa", "gente_ciudad")
	var tantos := Ajustes.num("mapa", "estacionados_ciudad")
	var perfil := 0.6 if Ajustes.profile == Ajustes.Profile.PERFORMANCE else 1.0
	_tope = [roundi(72.0 * minf(tanta, 2.0) * perfil), roundi(20.0 * minf(tantos, 2.0) * perfil)]
	for quien in Pedestrian.GENTE:
		_cuerpos.append(load("res://assets/gente/%s.glb" % quien))
	var azar := RandomNumberGenerator.new()
	azar.seed = 77
	for obra: Obra in obras:
		var c: Dictionary = Vida.CARACTER.get(obra.id, Vida.CARACTER["relojes"])
		var ropa: Array = c["ropa"]
		var viste := func() -> int:
			# Los múltiplos de 28 no cambian el cuerpo, pero sí la estatura, el paso y si platica
			return (ropa[azar.randi() % ropa.size()] if not ropa.is_empty() else azar.randi() % 28) + 28 * (azar.randi() % 9)
		for i in obra.paseantes.size():
			var linea := obra.paseantes[i]
			var ruta := PackedVector3Array()
			for q in linea:
				ruta.append(Vector3(q.x, obra.suelo(q) + 0.06, q.y))
			for k in range(linea.size() - 2, 0, -1):
				ruta.append(ruta[k])
			var n := obra.cuantos[i]
			var giro := azar.randf()
			for k in n:
				if azar.randf() > tanta:
					continue
				var g := Lugar.new()
				g.ruta = ruta
				g.tramo = int(fposmod(giro + float(k) / n, 1.0) * ruta.size()) % ruta.size()
				g.p = ruta[g.tramo]
				g.ropa = viste.call()
				_mete(g)
		for item: Array in obra.parados:
			if azar.randf() > tanta:
				continue
			var g := Lugar.new()
			var q: Vector2 = item[0]
			g.p = Vector3(q.x, obra.suelo(q) + 0.06 if is_nan(item[3]) else float(item[3]), q.y)
			g.mira = -float(item[1]) - PI * 0.5
			g.hace = item[2]
			g.ropa = viste.call()
			_mete(g)
		var modelos: Array = c["modelos"]
		for item: Array in obra.estacionados:
			if azar.randf() > tantos:
				continue
			var g := Lugar.new()
			var q: Vector2 = item[0]
			g.p = CityGrid.lift(Vector3(q.x, 0.3, q.y))
			g.mira = -float(item[1]) - PI * 0.5
			g.modelo = load("res://assets/vehicles/%s.tres" % modelos[azar.randi() % modelos.size()])
			_mete(g)
	_piso.collision_mask = 1
	var cuerpo := CapsuleShape3D.new()
	cuerpo.radius = 0.28
	cuerpo.height = 1.3
	_hueco.shape = cuerpo
	_hueco.collision_mask = 7
	_hueco_coche.collision_mask = 7


## La gente y los estacionados de Puerto Cobre y las otras islas (islas_vida.gd). Va al final de la carga, cuando
## las bancas ya están puestas
func islas() -> void:
	_tanta = Ajustes.num("mapa", "gente_ciudad")
	_tantos = Ajustes.num("mapa", "estacionados_ciudad")
	_azar.seed = 991
	preload("res://scripts/islas_vida.gd").reparte(self)


func _viste(ropa: Array) -> int:
	return (ropa[_azar.randi() % ropa.size()] if not ropa.is_empty() else _azar.randi() % 28) + 28 * (_azar.randi() % 9)


## Alguien en su lugar, viendo hacia `angulo` (en el plano X, Z)
func para(p: Vector3, angulo: float, hace: int, ropa: Array) -> void:
	if _azar.randf() > _tanta:
		return
	var g := Lugar.new()
	g.p = p
	g.mira = -angulo - PI * 0.5
	g.hace = hace
	g.ropa = _viste(ropa)
	g.revisa = true
	_mete(g)


## Alguien que va y viene por una línea a la orilla de la calle
func camina(linea: PackedVector2Array, donde: int, ropa: Array) -> void:
	if _azar.randf() > _tanta:
		return
	var g := Lugar.new()
	for q in linea:
		g.ruta.append(Vector3(q.x, CityGrid.ground_y(q.x, q.y) + 0.15, q.y))
	g.tramo = donde
	g.p = g.ruta[donde]
	g.ropa = _viste(ropa)
	g.revisa = true
	_mete(g)


func estaciona(q: Vector2, angulo: float, modelos: Array, angosta: bool) -> void:
	if _azar.randf() > _tantos:
		return
	var id: String = modelos[_azar.randi() % modelos.size()]
	if not _modelos.has(id):
		_modelos[id] = load("res://assets/vehicles/%s.tres" % id)
	var g := Lugar.new()
	g.p = CityGrid.lift(Vector3(q.x, 0.3, q.y))
	g.mira = -angulo - PI * 0.5
	g.modelo = _modelos[id]
	g.revisa = true
	g.angosta = angosta
	_mete(g)


## Anota por dónde pasan los coches que circulan. Isla Brasa pone los suyos ya empezada la partida
func _anota_trafico() -> void:
	for c in get_tree().get_nodes_in_group("driveable_cars"):
		var car := c as DriveableCar
		if car == null or car.traffic_route.is_empty() or _anotados.has(car.get_instance_id()):
			continue
		_anotados[car.get_instance_id()] = true
		var ruta := car.traffic_route
		for i in ruta.size():
			var a := ruta[i]
			var b := ruta[(i + 1) % ruta.size()]
			var n := maxi(1, ceili(a.distance_to(b) / 4.0))
			for k in n:
				var p := a.lerp(b, float(k) / n)
				_paso[Vector2i(floori(p.x / 6.0), floori(p.z / 6.0))] = true


func _pasa_trafico(p: Vector3) -> bool:
	for x in [-3.0, 3.0]:
		for z in [-3.0, 3.0]:
			if _paso.has(Vector2i(floori((p.x + x) / 6.0), floori((p.z + z) / 6.0))):
				return true
	return false


## Recorta la ruta a lo que se puede andar de verdad alrededor de donde empieza. Falso si no queda nada
func _anda(g: Lugar) -> bool:
	var espacio := get_tree().root.world_3d.direct_space_state
	var cabe := func(i: int) -> bool:
		var p := g.ruta[i]
		_piso.from = p + Vector3.UP * 1.6
		_piso.to = p + Vector3.DOWN * 1.2
		var toca := espacio.intersect_ray(_piso)
		if toca.is_empty() or (toca["normal"] as Vector3).y < 0.75:
			return false
		g.ruta[i] = (toca["position"] as Vector3) + Vector3.UP * 0.05
		_hueco.collision_mask = 1
		_hueco.transform = Transform3D(Basis.IDENTITY, g.ruta[i] + Vector3.UP)
		var libre := espacio.intersect_shape(_hueco, 1).is_empty()
		_hueco.collision_mask = 7
		return libre
	var sigue := func(i: int, antes: int) -> bool:
		if not cabe.call(i) or absf(g.ruta[i].y - g.ruta[antes].y) > 1.3:
			return false
		# Nada en medio, entre un punto y el otro
		_piso.from = g.ruta[antes] + Vector3.UP * 0.9
		_piso.to = g.ruta[i] + Vector3.UP * 0.9
		return espacio.intersect_ray(_piso).is_empty()
	if not cabe.call(g.tramo):
		return false
	var a := g.tramo
	var b := g.tramo
	while a > 0 and sigue.call(a - 1, a):
		a -= 1
	while b < g.ruta.size() - 1 and sigue.call(b + 1, b):
		b += 1
	if b - a < 3:
		return false
	var ida := g.ruta.slice(a, b + 1)
	g.tramo -= a
	for k in range(ida.size() - 2, 0, -1):
		ida.append(ida[k])
	g.ruta = ida
	g.p = ida[g.tramo]
	return true


func _mete(g: Lugar) -> void:
	lugares.append(g)
	var k := Vector2i(floori(g.p.x / CELDA), floori(g.p.z / CELDA))
	if not _celdas.has(k):
		_celdas[k] = []
	(_celdas[k] as Array).append(g)


func _physics_process(delta: float) -> void:
	_reloj -= delta
	if not _cola.is_empty():
		var g: Lugar = _cola.pop_front()
		if not _crea(g):
			# Lo que no cabe una vez casi nunca cabe después: se intenta cada vez menos
			g.hasta = Time.get_ticks_msec() + 4000 * (1 << g.fallas)
			g.fallas = mini(g.fallas + 1, 9)
		return
	if _reloj > 0.0:
		return
	_reloj = 0.2
	var camara := get_viewport().get_camera_3d()
	if camara == null or lugares.is_empty():
		return
	var ojo := camara.global_position
	_quita(ojo)
	if _ojo_antes.distance_to(ojo) > 90.0:
		_llego = 2.5
	_llego -= 0.2
	_ojo_antes = ojo
	_anota_trafico()
	var ahora := Time.get_ticks_msec()
	var hay := [0, 0]
	for g in _vivos:
		hay[1 if g.modelo else 0] += 1
	var faltan: Array[Array] = []
	var x0 := floori((ojo.x - VE_COCHES) / CELDA)
	var z0 := floori((ojo.z - VE_COCHES) / CELDA)
	var n := ceili(VE_COCHES * 2.0 / CELDA) + 1
	for x in n:
		for z in n:
			for g: Lugar in _celdas.get(Vector2i(x0 + x, z0 + z), []):
				if g.nodo != null or g.hasta > ahora:
					continue
				var es := 1 if g.modelo else 0
				var d := ojo.distance_to(g.p)
				if d > (VE_COCHES if es else VE_GENTE):
					continue
				faltan.append([d, g])
	# Primero lo más cercano. Al llegar de golpe a un lugar vacío se llena más aprisa
	faltan.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var quedan := [8, 4] if _llego > 0.0 else [2, 1]
	for item in faltan:
		var g: Lugar = item[1]
		var es := 1 if g.modelo else 0
		if quedan[es] <= 0 or not (_llego > 0.0 or _a_escondidas(camara, g.p, item[0], 75.0 if es else SIN_BROTAR)):
			continue
		if hay[es] >= _tope[es] and not _cede(camara, ojo, item[0] + 35.0, es):
			quedan[es] = 0
			continue
		quedan[es] -= 1
		hay[es] += 1
		_cola.append(g)


## Lejos, fuera de cuadro o detrás de una pared
func _a_escondidas(camara: Camera3D, p: Vector3, d: float, lejos: float) -> bool:
	if d > lejos or not camara.is_position_in_frustum(p + Vector3.UP):
		return true
	_piso.from = camara.global_position
	_piso.to = p + Vector3.UP * 1.5
	return not get_tree().root.world_3d.direct_space_state.intersect_ray(_piso).is_empty()


## Con el cupo lleno, el más lejano le deja su lugar a uno cercano
func _cede(camara: Camera3D, ojo: Vector3, desde: float, es: int) -> bool:
	var cual := -1
	for i in _vivos.size():
		var g := _vivos[i]
		if (1 if g.modelo else 0) != es:
			continue
		var d := g.nodo.global_position.distance_to(ojo)
		if d > desde and (d > 90.0 or not camara.is_position_in_frustum(g.nodo.global_position + Vector3.UP)):
			desde = d
			cual = i
	if cual < 0:
		return false
	_vivos[cual].nodo.queue_free()
	_vivos[cual].nodo = null
	_vivos.remove_at(cual)
	return true


func _quita(ojo: Vector3) -> void:
	for i in range(_vivos.size() - 1, -1, -1):
		var g := _vivos[i]
		if not is_instance_valid(g.nodo) or g.nodo.is_queued_for_deletion():
			g.nodo = null
			g.hasta = Time.get_ticks_msec() + 60000
			_vivos.remove_at(i)
			continue
		var d := g.nodo.global_position.distance_to(ojo)
		if g.modelo:
			var car := g.nodo as DriveableCar
			if car.is_player_driven or car.global_position.distance_to(g.p) > 8.0:
				# Se lo llevaron: ya es un coche como cualquiera, y su lugar tarda en ocuparse
				g.nodo = null
				g.hasta = Time.get_ticks_msec() + 180000
				_vivos.remove_at(i)
			elif d > QUITA_COCHES:
				car.queue_free()
				g.nodo = null
				_vivos.remove_at(i)
		elif d > QUITA_GENTE or _varado(g, d):
			if d <= QUITA_GENTE:
				g.hasta = Time.get_ticks_msec() + 600000
			g.nodo.queue_free()
			g.nodo = null
			_vivos.remove_at(i)


## Alguien que topó con algo y lleva 12 segundos sin avanzar: se retira cuando nadie lo ve
func _varado(g: Lugar, d: float) -> bool:
	if g.ruta.is_empty():
		return false
	var ahora := Time.get_ticks_msec()
	if g.nodo.global_position.distance_squared_to(g.sitio) > 1.0:
		g.sitio = g.nodo.global_position
		g.quieto = ahora
	return ahora - g.quieto > 12000 and d > 12.0 and not (g.nodo as Pedestrian).is_down and _a_escondidas(get_viewport().get_camera_3d(), g.nodo.global_position, d, VE_GENTE)


func _crea(g: Lugar) -> bool:
	var espacio := get_tree().root.world_3d.direct_space_state
	if g.angosta and _pasa_trafico(g.p):
		return false
	if g.revisa and not g.ruta.is_empty():
		if not _anda(g):
			return false
		g.revisa = false
	_piso.from = g.p + Vector3.UP * 1.6
	_piso.to = g.p + Vector3.DOWN * 1.6
	var toca := espacio.intersect_ray(_piso)
	if toca.is_empty():
		return false
	if g.modelo:
		var tam := g.modelo.collision_size
		var caja := BoxShape3D.new()
		caja.size = Vector3(tam.x, tam.y * 0.6, tam.z)
		_hueco_coche.shape = caja
		_hueco_coche.transform = Transform3D(Basis(Vector3.UP, g.mira), (toca["position"] as Vector3) + Vector3.UP * (0.45 + tam.y * 0.5))
		if not espacio.intersect_shape(_hueco_coche, 1).is_empty():
			return false
		var car := CAR_SCENE.instantiate() as DriveableCar
		car.definition = g.modelo
		car.transform = Transform3D(Basis(Vector3.UP, g.mira), g.p)
		get_parent().add_child(car)
		g.nodo = car
		_vivos.append(g)
		return true
	var sentado := g.hace == Vida.SENTADO
	if not sentado:
		_hueco.transform = Transform3D(Basis.IDENTITY, (toca["position"] as Vector3) + Vector3.UP * 1.0)
		if not espacio.intersect_shape(_hueco, 1).is_empty():
			return false
	var persona := Pedestrian.new()
	persona.outfit = g.ropa
	persona.raised_walkway = true
	if g.ruta.is_empty():
		var pie := g.p if sentado else (toca["position"] as Vector3)
		persona.parada = [&"ual/Idle", &"ual/Idle_Talking", &"ual/Sitting_Talking" if g.ropa % 2 else &"ual/Sitting_Idle", &"ual/Dance", &"ual/Interact"][g.hace]
		persona.rumbo = g.mira
		# Por si tiene que correr: de ida y vuelta hacia donde ve
		var frente := Vector3(-sin(g.mira), 0.0, -cos(g.mira))
		persona.route = PackedVector3Array([pie, pie + frente * (8.0 if sentado else -8.0)])
	else:
		persona.route = g.ruta
		persona.start_segment = g.tramo
	get_parent().add_child(persona)
	g.nodo = persona
	g.sitio = persona.global_position
	g.quieto = Time.get_ticks_msec()
	_vivos.append(g)
	return true
