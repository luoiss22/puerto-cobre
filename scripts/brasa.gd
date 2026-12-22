extends Node3D

## Levanta Isla Brasa sobre el terreno de scripts/volcan.gd: La Caldera adentro del cráter
## (brasa_caldera.gd), los parajes de afuera (brasa_costa.gd), las casas de Puerto Ceniza y las
## fincas (brasa_casas.gd), y lo que se repite o se mueve: vegetación, zocos, faroles, piedras
## encaladas de la carretera, tráfico, peatones, vapor, aspas y la lava, que sí quema.
##
## Armarla tarda varios segundos y la partida empieza lejos, así que se hace en segundo plano: un
## hilo calcula las mallas mientras ya se juega y entrega cada pieza con `en_turno`; el hilo
## principal las agrega a la escena de a poco. Solo el hilo principal toca nodos y física. El
## suelo, la colisión y las calles de la isla ya están desde el arranque (volcan_mundo.gd).

const Taller := preload("res://scripts/brasa_taller.gd")
const Casas := preload("res://scripts/brasa_casas.gd")
const Caldera := preload("res://scripts/brasa_caldera.gd")
const Laderas := preload("res://scripts/brasa_laderas.gd")
const Anillo := preload("res://scripts/brasa_anillo.gd")
const Sur := preload("res://scripts/brasa_sur.gd")
const Costa := preload("res://scripts/brasa_costa.gd")
const Subida := preload("res://scripts/brasa_subida.gd")
const PENAS := "res://assets/isla_brasa/rocas/"
const CAR_SCENE: PackedScene = preload("res://scenes/car.tscn")
const CARS: Array[VehicleDefinition] = [
	preload("res://assets/vehicles/boxy-off-roader.tres"),
	preload("res://assets/vehicles/compact-cargo-van.tres"),
	preload("res://assets/vehicles/brown-hatchback-car.tres"),
	preload("res://assets/vehicles/blue-sedan-car.tres"),
	preload("res://assets/vehicles/muscle-coupe.tres"),
]
const SECTOR := 128.0

var _barrios := preload("res://scripts/brasa_barrios.gd").new()
var _paseos_altos: Array[PackedVector3Array] = []
var _rng := RandomNumberGenerator.new()
## Reservas de casas, paseos y vegetación por cuadrante.
const CELL := 48.0
var _taken: Dictionary = {}
var _batches := {}
var _rotors: Array[Array] = []
var _steam_mesh: QuadMesh
var _check := 0.0
var _player: Node3D
var _hilo: Thread
var _candado := Mutex.new()
## Pasos que esperan al hilo principal, en orden
var _turnos: Array[Callable] = []
var _cancelado := false
## Verdadero cuando ya no falta nada por agregar
var lista := false
var _rocas: Array[ArrayMesh] = []
## Peñas de la ladera: basalto y tezontle. Aparte, un drago seco
var _penas: Array[ArrayMesh] = []
var _penas_rojas: Array[ArrayMesh] = []
## Las mismas con muy pocas caras, para las piedras chicas
var _guijas: Array[ArrayMesh] = []
var _guijas_rojas: Array[ArrayMesh] = []
var _tronco: ArrayMesh
var _pozos: Array[Vector2] = []
## Lo que los parajes de la subida piden sembrar: [tipo, punto, tamaño]
var _plantas: Array[Array] = []
var _crisol: Node3D
var _botes: Array[Array] = []
var _armas: Array[Array] = []
var _palmas: Array[Vector3] = []
var _troncos: StaticBody3D
## Tiempo por cuadro para agregar piezas, en microsegundos: lejos de la isla y cerca de ella
const PRESUPUESTO := 2500
const PRESUPUESTO_CERCA := 9000
const CERCA := 500.0
## Lejos de la isla, después de un paso pesado (un coche tarda unos 35 ms) se descansa este múltiplo
## de lo que tardó, así los tirones quedan separados y casi no se notan
const DESCANSO := 8
var _hasta := 0


func build() -> void:
	Taller.prepare()
	_cargar_rocas()
	if Ajustes.valor("mapa", "brasa_en_segundo_plano"):
		_hilo = Thread.new()
		_hilo.start(_levantar, Thread.PRIORITY_LOW)
		return
	_levantar()
	_noche()
	call_deferred("_vida")
	lista = true


## Todo lo construido, en orden: las reservas de terreno de un paso las respeta el siguiente
func _levantar() -> void:
	for paso: Callable in [_sur, _caldera, _anillo, _laderas, _parajes, _subida, _plazas, _pueblo, _caserios, _carreteras, _ladera, _vegetacion, _commit]:
		if _cancelado:
			return
		paso.call()
	_taken.clear()
	if _hilo != null:
		en_turno(_noche)
		en_turno(_vida)


## Deja un paso para el hilo principal. Sin hilo se hace en el momento.
func en_turno(paso: Callable) -> void:
	if _hilo == null:
		paso.call()
		return
	_candado.lock()
	_turnos.append(paso)
	_candado.unlock()


func _atender_turnos() -> void:
	var camera := get_viewport().get_camera_3d()
	var near := camera != null and Volcan.AREA.grow(CERCA).has_point(Vector2(camera.global_position.x, camera.global_position.z))
	var start := Time.get_ticks_usec()
	var limit := start + (PRESUPUESTO_CERCA if near else PRESUPUESTO)
	if not near and start < _hasta:
		return
	while Time.get_ticks_usec() < limit:
		_candado.lock()
		var paso: Callable = _turnos.pop_front() if not _turnos.is_empty() else Callable()
		_candado.unlock()
		if not paso.is_valid():
			break
		paso.call()
	var spent := Time.get_ticks_usec() - start
	if spent > PRESUPUESTO * 2:
		_hasta = start + spent * (DESCANSO + 1)
	if _hilo.is_alive():
		return
	_candado.lock()
	var pending := not _turnos.is_empty()
	_candado.unlock()
	if not pending:
		_hilo.wait_to_finish()
		_hilo = null
		lista = true


## Reiniciar la partida o salir a media obra: el hilo para en el siguiente paso. Puede estar
## esperando una respuesta del servidor de dibujo, que solo se atiende desde aquí.
func _exit_tree() -> void:
	_cancelado = true
	if _hilo != null:
		while _hilo.is_alive():
			RenderingServer.force_sync()
			OS.delay_msec(1)
		_hilo.wait_to_finish()
		_hilo = null
	_turnos.clear()
	if _crisol != null and not _crisol.is_inside_tree() and _crisol.get_parent() == null:
		_crisol.free()


func _plazas() -> void:
	for title: String in Volcan.ramales:
		_barrios.barrio(title)
		_raise(_barrios, 420.0)
		var plaza := Volcan.site_frame(title)
		for z in range(30, int(Volcan.ramales[title].fondo) - 6, 5):
			var p := plaza * Vector3(0, 0, z)
			_take(Vector2(p.x, p.z), 4.5)


func _take(p: Vector2, r: float) -> void:
	var lo := Vector2i(((p - Vector2.ONE * r) / CELL).floor())
	var hi := Vector2i(((p + Vector2.ONE * r) / CELL).floor())
	var item := [p, r]
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			var key := Vector2i(x, z)
			if not _taken.has(key):
				_taken[key] = []
			_taken[key].append(item)


func _free(p: Vector2, r: float) -> bool:
	var lo := Vector2i(((p - Vector2.ONE * r) / CELL).floor())
	var hi := Vector2i(((p + Vector2.ONE * r) / CELL).floor())
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			for item: Array in _taken.get(Vector2i(x, z), []):
				var gap := r + float(item[1])
				if p.distance_squared_to(item[0]) < gap * gap:
					return false
	return true


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, CityGrid.ground_y(p.x, p.y), p.y)


## Coloca un paraje en su propia malla y recoge sus luces, vapores y aspas
func _raise(t: Taller, distance: float) -> void:
	t.raise(self, distance)
	for item: Array in t.get("lamps"):
		en_turno(_lamp.bind(item))
	for item: Array in t.get("steam"):
		en_turno(_steam.bind(item))
	t.lamps.clear()
	t.steam.clear()


func _caldera() -> void:
	var c := Caldera.new()
	for part: Array in [[c.poza, 460.0], [c.torre_crisol, 1500.0], [c.pasarela, 420.0], [c.fragua, 620.0], [c.hotel_caldera, 560.0], [c.museo, 400.0],
			[c.mercado, 380.0], [c.teatro, 380.0], [c.cafe, 340.0], [c.elevador, 560.0], [c.plaza, 420.0], [c.tunel, 380.0], [c.observatorio_filo, 900.0]]:
		if _cancelado:
			return
		(part[0] as Callable).call()
		_raise(c, part[1])
	_take(Volcan.VENT, Volcan.RIM_R + 12.0)
	var lava := MeshInstance3D.new()
	var pool := CylinderMesh.new()
	pool.top_radius = Volcan.POZA_R + 0.4
	pool.bottom_radius = pool.top_radius
	pool.height = 0.2
	pool.radial_segments = 56
	lava.mesh = pool
	var heat := ShaderMaterial.new()
	heat.shader = preload("res://shaders/brasa_lava.gdshader")
	lava.material_override = heat
	lava.position = Vector3(Volcan.VENT.x, Volcan.caldera_y() - 5.0, Volcan.VENT.y)
	lava.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crisol = preload("res://scripts/brasa_crisol.gd").new()
	var hub: Transform3D = c.hub
	en_turno(func() -> void:
		add_child(lava)
		add_child(_crisol)
		_crisol.construir(hub, heat, lava.position.y + pool.height * 0.5 - hub.origin.y))
	_barrios.servicios_crater(c, _crisol.activar)
	_raise(_barrios, 220.0)


# --- Lado sur -----------------------------------------------------------------------------

## La Caleta y lo demás del lado contrario al puente. Va primero: ahí empieza la partida
func _sur() -> void:
	var s := Sur.new()
	for name: String in ["caleta", "templo", "base", "panteon", "pozas", "surf", "mirador_lava", "milpa"]:
		var site: Array = Volcan.sites[name]
		_take(site[0], (site[1] as Vector2).length() + 3.0)
	for part: Array in [[s.caleta, 480.0], [s.calles_caleta, 380.0], [s.muelle, 900.0], [s.templo, 900.0], [s.playa, 320.0]]:
		if _cancelado:
			return
		(part[0] as Callable).call()
		_raise(s, part[1])
	for tramo: Array in [[126.4, 536.0, 126.4, 469.0], [121.4, 518.0, 121.2, 466.0], [120.9, 455.0, 120.7, 452.0], [116.6, 488.0, 116.2, 465.0], [132.0, 556.0, 131.4, 474.0], [123.6, 541.0, 124.8, 556.0]]:
		var a := Volcan.rumbo(tramo[0], tramo[1])
		var b := Volcan.rumbo(tramo[2], tramo[3])
		s.escalinata(a, b, 3.4)
		for k in 12:
			_take(a.lerp(b, k / 11.0), 3.2)
	_raise(s, 360.0)
	var deg := 121.0
	while deg < 140.0:
		var a := deg_to_rad(deg)
		_take(Volcan.rumbo(deg, Volcan.shore_radius(a) - 9.0), 8.0)
		_take(Volcan.rumbo(deg, Volcan.shore_radius(a) - 22.0), 8.0)
		deg += 1.0
	_casas_caleta()
	for part: Array in [[s.rio, 1500.0], [s.mirador_lava, 560.0], [s.surf, 340.0], [s.encallado, 1000.0], [s.pista, 800.0], [s.tubo, 800.0], [s.base, 760.0], [s.panteon, 380.0], [s.pozas, 420.0], [s.milpa, 320.0]]:
		if _cancelado:
			return
		(part[0] as Callable).call()
		_raise(s, part[1])
	_parque_eolico(s)
	s.fortin(Volcan.rumbo(94.0, 414.0), deg_to_rad(90.0 - 94.0))
	_raise(s, 700.0)
	_take(Volcan.rumbo(94.0, 414.0), 19.0)
	for item: Array in Sur.recorrer(Volcan.pista, 12.0):
		_take(item[0], 13.0)
	var recta := Sur.recta()
	for x in range(-60, 61, 12):
		for z: float in [16.0, -20.0]:
			var p := recta * Vector3(x, 0, z)
			_take(Vector2(p.x, p.z), 9.0)
	for item: Array in Sur.recorrer(Volcan.tubo, 10.0, 0.17, 0.83):
		_take(item[0], 15.0)
	for item: Array in Sur.recorrer(Volcan.rio, 10.0):
		_take(item[0], 11.0)
	_barrios.walks.append_array(s.walks)
	_barrios.parked.append_array(s.parked)
	_barrios.stops.append_array(s.stops)
	_botes = s.botes
	_armas = s.armas
	_palmas = s.palmas


func _parque_eolico(s: Sur) -> void:
	s.veredas_parque()
	_raise(s, 340.0)
	s.parque()
	_raise(s, 520.0)
	_take(Volcan.sites["parque"][0], 27.0)
	var moldes := {false: s.molde(false), true: s.molde(true)}
	var rotores := []
	var cajas: Array[Array] = []
	for item: Array in Sur.aerogeneradores():
		var p: Vector2 = item[0]
		var mar: bool = item[1]
		var at := Vector3(p.x, Volcan.SEA_Y if mar else CityGrid.ground_y(p.x, p.y), p.y)
		# De cara al viento que entra del mar
		var marco := Transform3D(Basis(Vector3.UP, PI * 0.5), at)
		_add("aerogenerador_mar" if mar else "aerogenerador", moldes[mar], marco, 1800.0)
		cajas.append([Vector3(3.4, Sur.EJE, 3.4), Transform3D(Basis.IDENTITY, at + Vector3(0, Sur.EJE * 0.5, 0))])
		if mar:
			cajas.append([Vector3(7.0, 0.5, 7.0), Transform3D(Basis.IDENTITY, at + Vector3(0, 4.75, 0))])
		rotores.append([marco * Transform3D(Basis(Vector3.RIGHT, -0.07), Vector3(0, Sur.EJE, 3.5)), "aspas_grandes"])
		_take(p, 9.0)
	_solidos(cajas)
	_girar(rotores, {"aspas_grandes": s.rotor()})


## Pone a girar lo que un paraje dejó en `rotors`
func _girar(rotores: Array, mallas: Dictionary) -> void:
	en_turno(func() -> void:
		for item: Array in rotores:
			var node := MeshInstance3D.new()
			node.mesh = mallas[item[1]]
			node.transform = item[0]
			var lento: bool = item[1] == "aspas_grandes"
			node.transform = node.transform * Transform3D(Basis(Vector3.BACK, _rotors.size() * 1.3), Vector3.ZERO) if lento else node.transform
			node.visibility_range_end = 1800.0 if lento else (1600.0 if item[1] == "aspas" else 300.0)
			node.set_meta("movil", true)
			add_child(node)
			var velocidad := 0.85 + 0.03 * (_rotors.size() % 5) if lento else (0.85 + 0.07 * (_rotors.size() % 8) if item[1] == "aspas" else 4.0)
			_rotors.append([node, Vector3.UP if item[1] == "ventilador" else Vector3.BACK, velocidad]))


## Las casas de La Caleta: hileras a los dos lados de sus calles y más casas en la ladera de en medio
func _casas_caleta() -> void:
	var t := Casas.new()
	var torres := Anillo.new()
	var costera := Volcan.ring.slice(113, 133)
	var k := 0
	for fila: Array in [
			[Volcan.caleta_baja, -1.0, 0.18, 0.93, 0.62, 10.4], [costera, 1.0, 0.1, 0.97, 0.45, 10.6], [costera, -1.0, 0.06, 0.97, 0.3, 10.8],
			[Volcan.caleta_alta, 1.0, 0.06, 0.9, 0.2, 10.4], [Volcan.caleta_alta, -1.0, 0.04, 0.9, 0.2, 10.8]]:
		var pasos := Sur.recorrer(fila[0], 1.0, fila[2], fila[3])
		_rng.seed = 60100 + k * 97
		k += 1
		var i := 0
		var n := 0
		while i < pasos.size() and not _cancelado:
			var torre := _rng.randf() < float(fila[4])
			var w := _rng.randf_range(7.6, 10.4) if torre else _rng.randf_range(8.0, 11.5)
			var d := _rng.randf_range(8.5, 10.5)
			var medio := i + int(w * 0.5)
			if medio >= pasos.size():
				break
			var p: Vector2 = pasos[medio][0]
			var afuera := (pasos[medio][1] as Vector2).orthogonal()
			if afuera.dot(p - Volcan.CENTER) < 0.0:
				afuera = -afuera
			afuera *= float(fila[1])
			var frente := p + afuera * (float(fila[5]) + _rng.randf_range(0.0, 0.8))
			var centro := frente + afuera * d * 0.5
			var yaw := atan2(-afuera.x, -afuera.y)
			var semilla := 61000 + k * 1000 + n * 37
			if not _free(centro, minf(w, d) * 0.46):
				i += 2
				continue
			var listo := _torre_caleta(torres, frente, yaw, w, d, semilla, n) if torre else _casa(frente, yaw, w, d, [Casas.CUBOS, Casas.BALCON, Casas.BOVEDAS, Casas.HORNO, Casas.BALCON][n % 5], semilla, t, 7.5)
			if not listo and torre:
				listo = _casa(frente, yaw, w, d, Casas.CUBOS, semilla, t, 7.5)
			if not listo:
				i += 2
				continue
			_take(centro, minf(w, d) * 0.5)
			i += int(w + _rng.randf_range(0.5, 1.6))
			n += 1
			if n % 15 == 0:
				_soltar(t, torres)
		_soltar(t, torres)
	# La ladera entre la costera y la calle de arriba, y la que queda abajo del Camino del Sur
	var n := 0
	for r: float in [446.0, 476.0, 489.0, 502.0, 515.0, 528.0, 541.0, 556.0, 570.0]:
		var deg := 112.6
		while deg < 137.5 and not _cancelado:
			_rng.seed = 62000 + n * 53 + int(r)
			n += 1
			var w := _rng.randf_range(7.6, 10.0)
			var d := _rng.randf_range(7.6, 9.6)
			var out := Vector2.from_angle(deg_to_rad(deg))
			var frente := Volcan.rumbo(deg, r + _rng.randf_range(-2.0, 2.0))
			var centro := frente - out * d * 0.5
			deg += rad_to_deg((w + 1.2) / r)
			if not _free(centro, maxf(w, d) * 0.47):
				continue
			if _casa(frente, atan2(out.x, out.y) + _rng.randf_range(-0.12, 0.12), w, d, [Casas.CUBOS, Casas.HORNO, Casas.CUBOS, Casas.BOVEDAS][n % 4], 63000 + n * 41, t, 6.0):
				_take(centro, maxf(w, d) * 0.48)
			if n % 26 == 0:
				_soltar(t, torres)
	_soltar(t, torres)
	for spot: Array in [[159.4, 548.0], [165.6, 552.0]]:
		var q := Volcan.rumbo(spot[0], spot[1])
		var out := Vector2.from_angle(deg_to_rad(spot[0]))
		if _free(q, 6.0) and _casa(q, atan2(out.x, out.y), 11.0, 9.5, Casas.PATIO, 64000 + int(spot[0]), t):
			_take(q, 8.0)
	_soltar(t, torres)


func _soltar(t: Casas, torres: Anillo) -> void:
	if not t.order.is_empty():
		t.raise(self, 420.0)
	if not torres.order.is_empty():
		_raise(torres, 520.0)


func _torre_caleta(t: Anillo, frente: Vector2, yaw: float, w: float, d: float, semilla: int, i: int) -> bool:
	var basis := Basis(Vector3.UP, yaw)
	var alto := -INF
	var bajo := INF
	for x: float in [-0.5, 0.0, 0.5]:
		for z: float in [0.1, 0.0, -0.5, -1.0]:
			var q := basis * Vector3(x * w, 0, z * d)
			var p := frente + Vector2(q.x, q.z)
			if StreetPlan.street_distance(p) < 8.6 or Volcan.shore(p) < 16.0:
				return false
			var y := CityGrid.ground_y(p.x, p.y)
			alto = maxf(alto, y)
			bajo = minf(bajo, y)
	var paso := basis * Vector3(0, 0, 1.2)
	var piso := CityGrid.ground_y(frente.x + paso.x, frente.y + paso.z) + 0.16
	if alto - bajo > 8.0 or piso - bajo > 6.4:
		return false
	t.rng.seed = semilla
	t.casa_calle(Transform3D(basis, Vector3(frente.x, piso, frente.y)), w, d, 2 + _rng.randi() % 3, i, piso - bajo + 1.0)
	return true


## El centro de La Caldera: manzanas de torres a los dos lados de la ronda, casas puente encima de
## ella y las dos caídas de lava junto a La Fragua
func _anillo() -> void:
	var a := Anillo.new()
	for datos: Array in Anillo.MANZANAS:
		if _cancelado:
			return
		a.manzana(datos)
		_raise(a, 560.0)
	for deg: float in Anillo.PUENTES:
		a.casa_puente(deg)
	_raise(a, 480.0)
	a.plaza_torre()
	_raise(a, 260.0)
	for deg: float in Anillo.CAIDAS:
		a.caida(deg)
		_raise(a, 900.0)


func _laderas() -> void:
	var ladera := Laderas.new()
	for datos: Array in Laderas.CALLES:
		if _cancelado:
			return
		ladera.calle(datos)
		_raise(ladera, 480)
	_paseos_altos = ladera.paseos
	_barrios.pie_de_ladera(ladera)
	_raise(_barrios, 340)
	_barrios.patios(ladera)
	_raise(_barrios, 320)
	ladera.campanario()
	_raise(ladera, 640)
	# Entregar por grupos de manzanas para repartir la carga de malla y colisiones.
	for fila: Array in Laderas.ALTOS:
		var tramos: Array = fila[2]
		for j in tramos.size():
			if _cancelado:
				return
			ladera.altos(fila[0], fila[1], tramos[j])
			if j % 3 == 2 or j == tramos.size() - 1:
				_raise(ladera, 520)


func _parajes() -> void:
	_barrios.lonja()
	_raise(_barrios, 180)
	var c := Costa.new()
	for part: Array in [[c.bienvenida, 420.0], [c.puerto, 420.0], [c.hervideros, 720.0], [c.beneficio, 520.0], [c.azufrera, 480.0], [c.termas, 460.0], [c.faro, 1100.0], [c.burbujas, 460.0]]:
		if _cancelado:
			return
		(part[0] as Callable).call()
		_raise(c, part[1])
	for name: String in Volcan.sites:
		var site: Array = Volcan.sites[name]
		_take(site[0], (site[1] as Vector2).length() + 4.0)
	_take(Volcan.pad_center, Volcan.pad_half.x + 4.0)
	# Capilla en la loma, arriba del pueblo, y gasolinera junto a la subida al cráter
	for spot: Array in [["capilla", 206, 1.0, 26.0, 15.0], ["gasolinera", 8, 1.0, 17.5, 19.0]]:
		var place := _beside(int(spot[1]), float(spot[2]), float(spot[3]))
		c.call(spot[0], place[0], place[1])
		_raise(c, 460.0)
		_take((place[0] as Vector2) - (place[2] as Vector2) * 4.0, spot[4])
	# Pozos de vapor a lo largo de la subida
	var tints := [Color("b4532f"), Color("2f7f86"), Color("d9a24c"), Color("24506e")]
	var k := 0
	for i: int in [17, 25, 33, 42]:
		var a := Volcan.climb[i]
		var dir := (Volcan.climb[i + 1] - a).normalized()
		var p := a + Vector2(-dir.y, dir.x) * (17.0 if k % 2 == 0 else -18.0)
		c.pozo(p, atan2(a.x - p.x, a.y - p.y), tints[k])
		_raise(c, 420.0)
		_take(p, 9.0)
		_pozos.append(p)
		k += 1
	# Aerogeneradores en la costa del poniente, donde pega el viento
	k = 0
	for deg: float in [110.0, 151.0, 163.0, 173.0, 182.0, 191.0]:
		var a := deg_to_rad(deg)
		var p := Volcan.CENTER + Vector2.from_angle(a) * (Volcan.shore_radius(a) - 26.0)
		if not _free(p, 6.0) or StreetPlan.street_distance(p) < 14.0:
			continue
		c.aerogenerador(p, [40.0, 46.0, 43.0, 48.0, 41.0, 45.0][k % 6], -0.9)
		_raise(c, 1600.0)
		_take(p, 7.0)
		k += 1
	var blade: ArrayMesh = c.aspas(19.0)
	var fan: ArrayMesh = c.ventilador()
	var rotors: Array = c.rotors
	_girar(rotors, {"aspas": blade, "ventilador": fan})
	# Lanchas amarradas al muelle y varadas en la arena negra
	var site: Transform3D = Volcan.site_frame("puerto")
	var sizes := {"Boat": 9.0, "BoatWSail": 8.0, "Lifeboat": 7.0}
	for item: Array in [["BoatWSail", 6.2, -44.0, 0.1], ["Boat", -6.0, -36.0, 3.0], ["Lifeboat", 5.8, -62.0, 0.05], ["BoatWSail", -20.5, -72.0, 1.7], ["Boat", 6.0, -78.0, 3.2]]:
		var at := site * Vector3(item[1], 0, item[2])
		en_turno(_boat.bind(item[0], Transform3D(Basis(Vector3.UP, item[3]).scaled(Vector3.ONE * float(sizes[item[0]])), Vector3(at.x, Volcan.SEA_Y - 0.3, at.z))))
	for item: Array in [[-24.0, -26.0, 0.4], [-15.0, -28.0, -0.3], [15.0, -27.0, 0.2], [26.0, -29.0, 2.8]]:
		var at := site * Vector3(item[0], 0, item[1])
		var p := _ground(Vector2(at.x, at.z))
		en_turno(_boat.bind("Boat", Transform3D((Basis(Vector3.UP, item[2]) * Basis(Vector3.FORWARD, 0.1)).scaled(Vector3.ONE * 9.0), p - Vector3(0, 0.3, 0))))


## Parajes, muros, postes y fumarolas del Camino al Cráter
func _subida() -> void:
	var s := Subida.new()
	s.planear(_pozos)
	for part: Array in [[s.ermita, 520.0], [s.tizon_viejo, 520.0], [s.cantera, 560.0], [s.respiro, 520.0]]:
		if _cancelado:
			return
		(part[0] as Callable).call()
		_raise(s, part[1])
	for i in range(16, Volcan.climb.size(), 8):
		s.tramo(i, i + 8)
		if not s.order.is_empty():
			_raise(s, 320.0)
	for item: Array in [[46, 16.0], [51, -15.0], [62, 15.0], [66, 18.0], [79, 14.0], [82, -16.0], [91, 15.0], [94, 20.0], [101, 16.0]]:
		if int(item[0]) >= Volcan.climb.size() - 1:
			continue
		var p: Vector2 = Volcan.junto_subida(int(item[0]), item[1])[0]
		if not _free(p, 3.0) or StreetPlan.street_distance(p) < 11.0:
			continue
		s.fumarola(p, 1.1)
		_take(p, 3.8)
	if not s.order.is_empty():
		_raise(s, 380.0)
	_plantas = s.plantas
	_barrios.walks.append_array(s.walks)
	_barrios.parked.append_array(s.parked)
	_barrios.stops.append_array(s.stops)


func _boat(model: String, xform: Transform3D) -> void:
	var scene := load("res://assets/isla/barcos/%s.glb" % model) as PackedScene
	if scene == null:
		return
	var boat := scene.instantiate() as Node3D
	boat.transform = xform
	for mesh: GeometryInstance3D in boat.find_children("*", "GeometryInstance3D", true, false):
		mesh.visibility_range_end = 320.0
	add_child(boat)


## Punto junto a la Carretera de la Costa: [frente del lote, giro, dirección hacia la calle].
## `side` 1 es tierra adentro y -1 es el lado del mar.
func _beside(index: int, side: float, gap: float) -> Array:
	var ring := Volcan.ring
	var n := ring.size() - 1
	var a := ring[posmod(index, n)]
	var b := ring[posmod(index + 1, n)]
	var mid := (a + b) * 0.5
	var out := (mid - Volcan.CENTER).normalized()
	var along := (b - a).normalized()
	var normal := Vector2(-along.y, along.x)
	if normal.dot(out) > 0.0:
		normal = -normal
	normal *= side
	var p := mid + normal * gap
	return [p, atan2(-normal.x, -normal.y), -normal]


# --- Puerto Ceniza y fincas -----------------------------------------------------------------

func _casa(front: Vector2, yaw: float, w: float, d: float, kind: int, seed_value: int, t: Casas, desnivel := 4.2) -> bool:
	if Volcan.en_parque(front):
		return false
	var basis := Basis(Vector3.UP, yaw)
	var high := -INF
	var low := INF
	for x: float in [-0.5, 0.0, 0.5]:
		for z: float in [0.12, 0.0, -0.5, -1.0]:
			var q := basis * Vector3(x * w, 0, z * d)
			var p := front + Vector2(q.x, q.z)
			if StreetPlan.street_distance(p) < 8.6 or Volcan.shore(p) < 20.0:
				return false
			var y := CityGrid.ground_y(p.x, p.y)
			high = maxf(high, y)
			low = minf(low, y)
	if high - low > desnivel:
		return false
	var step := basis * Vector3(0, 0, 1.4)
	var floor_y := CityGrid.ground_y(front.x + step.x, front.y + step.z) + 0.4
	var frame := Transform3D(basis, Vector3(front.x, floor_y, front.y))
	t.frame = frame
	t.vivienda(seed_value, kind, w, d, func(x: float, z: float) -> float:
		var p := frame * Vector3(x, 0, z)
		return CityGrid.ground_y(p.x, p.z) - floor_y)
	return true


func _pueblo() -> void:
	var t := Casas.new()
	var ring := Volcan.ring
	var n := ring.size() - 1
	var last := -1
	var count := 0
	for side: float in [1.0, -1.0]:
		var i := -27.0
		while i < 14.0 and not _cancelado:
			_rng.seed = 9000 + int(i * 10.0) * 7 + (3 if side > 0.0 else 0)
			var kinds := [Casas.CUBOS, Casas.BOVEDAS, Casas.PATIO, Casas.HORNO, Casas.BALCON, Casas.CUBOS, Casas.BALCON]
			if side < 0.0:
				kinds = [Casas.VARADERO, Casas.CUBOS, Casas.VARADERO, Casas.HORNO, Casas.BOVEDAS]
			var kind: int = kinds[_rng.randi() % kinds.size()]
			if kind == last:
				kind = kinds[(kinds.find(kind) + 1) % kinds.size()]
			var w := _rng.randf_range(8.0, 13.0) if kind != Casas.VARADERO else _rng.randf_range(6.2, 8.2)
			if kind == Casas.PATIO:
				w = _rng.randf_range(12.5, 16.0)
			var d := _rng.randf_range(8.5, 11.5) if kind != Casas.PATIO else _rng.randf_range(13.0, 16.0)
			# Apretadas cerca de la plaza y más sueltas hacia las orillas del pueblo
			var spread := absf(i + 5.0) / 20.0
			var step := (w + _rng.randf_range(0.5, 2.2) + 6.0 * spread * _rng.randf()) / 17.5
			var spot := _along(i + step * 0.5, side, _rng.randf_range(10.4, 12.4 + 3.0 * spread))
			i += step
			var front: Vector2 = spot[0]
			var back: Vector2 = -(spot[2] as Vector2)
			var center := front + back * d * 0.5
			var r := maxf(w, d) * 0.46
			if not _free(center, r * 0.76):
				continue
			if not _casa(front, float(spot[1]) + _rng.randf_range(-0.05, 0.05), w, d, kind, 9100 + count * 71, t):
				continue
			_take(center, r)
			last = kind
			count += 1
			# Una malla por cada cinco casas: se apagan por tramos de calle
			if count % 5 == 0:
				t.raise(self, 340.0)
	if not t.order.is_empty():
		t.raise(self, 340.0)
	_banqueta(t)
	# Segunda hilera en la loma, sin calle: se llega por los huecos entre las casas
	for k in 26:
		_rng.seed = 9900 + k * 13
		var i := -25.0 + k * 1.45
		var w := _rng.randf_range(7.5, 11.0)
		var d := _rng.randf_range(7.5, 10.0)
		var spot := _along(i, 1.0, _rng.randf_range(27.0, 37.0))
		var front: Vector2 = spot[0]
		var center := front - (spot[2] as Vector2) * d * 0.5
		var kind: int = [Casas.CUBOS, Casas.HORNO, Casas.BOVEDAS, Casas.CUBOS][k % 4]
		if _free(center, maxf(w, d) * 0.5) and _casa(front, float(spot[1]) + _rng.randf_range(-0.3, 0.3), w, d, kind, 9950 + k * 37, t):
			_take(center, maxf(w, d) * 0.5)
	if not t.order.is_empty():
		t.raise(self, 380.0)
	# Fincas sueltas alrededor de la isla
	var k := 0
	for item: Array in [[22, 1.0], [31, 1.0], [40, 1.0], [48, 1.0], [70, 1.0], [80, 1.0], [87, -1.0], [128, 1.0], [146, 1.0], [156, 1.0], [170, 1.0], [180, 1.0]]:
		_rng.seed = 9700 + k * 19
		var kind: int = [Casas.PATIO, Casas.BOVEDAS, Casas.HORNO, Casas.CUBOS][k % 4]
		var w := _rng.randf_range(11.0, 16.0)
		var d := _rng.randf_range(11.0, 14.0)
		var spot := _along(float(item[0]), item[1], _rng.randf_range(16.0, 26.0))
		var center := (spot[0] as Vector2) - (spot[2] as Vector2) * d * 0.5
		if _free(center, 9.0) and _casa(spot[0], spot[1], w, d, kind, 9800 + k * 41, t):
			_take(center, 11.0)
			t.raise(self, 340.0)
		k += 1


## Caseríos discontinuos: se deja ver el agua entre grupos y se vuelve a abrir
## el campo delante del faro, las turbinas y las salidas de la colada.
func _caserios() -> void:
	var t := Casas.new()
	var n := Volcan.ring.size() - 1
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 89037
	var k := 0
	var i := 15
	while i < n - 28 and not _cancelado:
		var a := (Volcan.ring[i] - Volcan.CENTER).angle()
		var fish := a > 0.7 and a < 2.4
		var side := -1.0 if fish or rnd.randf() < 0.32 else 1.0
		var kinds := [Casas.HORNO, Casas.BOVEDAS, Casas.CUBOS, Casas.PATIO]
		if fish:
			kinds = [Casas.VARADERO, Casas.BALCON, Casas.CUBOS]
		elif a < 0:
			kinds = [Casas.PATIO, Casas.HORNO, Casas.BALCON]
		var count := rnd.randi_range(2, 5)
		for j in count:
			var front := _along(i + 1.12 * j, side, rnd.randf_range(12, 18))
			var kind: int = kinds[(j + k) % kinds.size()]
			var w := rnd.randf_range(8.2, 11.4) if kind != Casas.PATIO else 14.0
			var d := rnd.randf_range(9, 11) if kind != Casas.PATIO else 14.0
			var center := (front[0] as Vector2) - (front[2] as Vector2) * d * 0.5
			var r := Vector2(w, d).length() * 0.51
			if not _free(center, r):
				continue
			if _casa(front[0], float(front[1]) + rnd.randf_range(-0.13, 0.13), w, d, kind, 41000 + i * 31 + j, t):
				_take(center, r)
		if not t.order.is_empty():
			t.raise(self, 355.0)
		i += count + rnd.randi_range(3, 7)
		k += 1
	# Señales para los dos sentidos en las bocas del desvío.
	for title: String in Volcan.ramales:
		var branch: Dictionary = Volcan.ramales[title]
		for at: float in [float(branch.inicio) - 1.5, float(branch.fin) + 0.5]:
			for side: float in [1.0, -1.0]:
				var spot := _along(at, side, 10.5)
				var p: Vector2 = spot[0]
				if StreetPlan.street_distance(p) > 10.0 and _free(p, 3):
					_barrios.desvio(p, spot[1] + 1.15, title)
					_take(p, 3)
					break
		if not _barrios.order.is_empty():
			_raise(_barrios, 230)
	# Las paradas se buscan por tramos dando preferencia al lado del paisaje.
	var stops := [
		[0, "VISTA AL MALPAÍS"], [1, "LAS TUNAS"], [2, "LA LUZ DEL MAR"],
		[0, "LOS ARCOS"], [1, "EL ANZUELO"], [0, "PUNTA DEL VIENTO"],
		[2, "SAN TELMO"], [1, "LA MILPA"], [0, "LAS AGUJAS"],
	]
	for j in stops.size():
		var at := roundi(lerpf(18, n - 30, float(j) / (stops.size() - 1)))
		for offset: int in [0, 1, -1, 2, -2, 3, -3, 4, -4]:
			var spot := _beside(at + offset, -1.0, 18.0)
			if _parada(spot[0], spot[1], stops[j][0], stops[j][1]):
				break
	for road: PackedVector2Array in [Volcan.climb, Volcan.rim_road, Volcan.coffee_road]:
		var posted := 0
		for j in range(6, road.size() - 3, 2):
			var a := road[j]
			var dir := (road[j + 1] - road[j - 1]).normalized()
			var side := Vector2(-dir.y, dir.x)
			if side.dot(a - Volcan.VENT) < 0:
				side = -side
			var style := 1 if posted == 0 and road != Volcan.rim_road else 0
			var title := "EL CAFETAL" if road == Volcan.coffee_road else "LA SUBIDA"
			if _parada(a + side * 18, atan2(-side.x, -side.y), style, title if style == 1 else "MIRADOR  %02d" % (j + 1)):
				posted += 1
				if posted == 2:
					break


func _parada(p: Vector2, yaw: float, style: int, title: String) -> bool:
	if not _free(p, 10) or Volcan.shore(p) < 18.0:
		return false
	var h := CityGrid.ground_y(p.x, p.y)
	for x in [-7, 0, 7]:
		for z in [-5, 0, 5, 8]:
			var q := p + Vector2(x, z).rotated(-yaw)
			var rise := CityGrid.ground_y(q.x, q.y) - h
			if StreetPlan.street_distance(q) < 9.0 or Volcan.shore(q) < 9.0:
				return false
			if absf(rise) > (1.65 if style == 0 else 0.48):
				return false
	_barrios.parada(p, yaw, style, title)
	_raise(_barrios, 290)
	_take(p, 10)
	return true


## Banqueta de adoquín con cordón de cal a los dos lados de la calle del pueblo
func _banqueta(t: Taller) -> void:
	t.frame = Transform3D.IDENTITY
	for side: float in [1.0, -1.0]:
		for part: Array in [[-27, -14], [-14, 0], [0, 14]]:
			for i in range(int(part[0]) * 4, int(part[1]) * 4):
				var rows := []
				for f: float in [i / 4.0, (i + 1) / 4.0]:
					var row := []
					for gap: float in [5.5, 5.75, 8.7, 9.1]:
						var spot := _along(f, side, gap)
						var p: Vector2 = spot[0]
						row.append(_ground(p) + Vector3(0, 0.17 if gap < 9.0 else -0.35, 0))
					rows.append(row)
				var mid: Vector3 = (rows[0][1] + rows[1][2]) * 0.5
				# Se corta donde entra otra calle, la plaza o la calzada
				var center := (_along((i + 0.5) / 4.0, side, 0.0)[0] as Vector2)
				var blocked := false
				for q: Vector3 in [rows[0][3], rows[1][3], mid]:
					if StreetPlan.street_distance(Vector2(q.x, q.z)) < (8.6 if q != mid else 7.0):
						blocked = true
				if blocked or center == Vector2.INF:
					continue
				for k in 3:
					t.face("aplanado" if k == 0 else "adoquin", [rows[0][k], rows[0][k + 1], rows[1][k + 1], rows[1][k]], Taller.CAL if k == 0 else Color.WHITE, Vector3.UP)
				var curb: Vector3 = rows[0][0]
				var next: Vector3 = rows[1][0]
				var toward := Vector3(center.x, 0, center.y) - Vector3(curb.x, 0, curb.z)
				t.face("aplanado", [curb, next, next - Vector3(0, 0.4, 0), curb - Vector3(0, 0.4, 0)], Taller.CAL, toward)
			t.raise(self, 260.0, false)


func _along(i: float, side: float, gap: float) -> Array:
	var n := Volcan.ring.size() - 1
	var base := floori(i)
	var a := _beside(base, side, gap)
	var b := _beside(base + 1, side, gap)
	var f := i - base
	return [(a[0] as Vector2).lerp(b[0], f), lerp_angle(a[1], b[1], f), ((a[2] as Vector2).lerp(b[2], f)).normalized()]


# --- Lo que se repite ------------------------------------------------------------------------

func _add(key: String, mesh: Mesh, xform: Transform3D, distance: float, shadow := true) -> void:
	var sector := Vector2i(floori(xform.origin.x / SECTOR), floori(xform.origin.z / SECTOR))
	var id := [sector, key]
	if not _batches.has(id):
		_batches[id] = [mesh, [], distance, shadow]
	(_batches[id][1] as Array).append(xform)


## Tronco o poste: una caja delgada que detiene el paso
func _estorbo(p: Vector2, grueso: float, alto: float) -> void:
	var at := _ground(p) + Vector3(0, alto * 0.5, 0)
	en_turno(func() -> void:
		if _troncos == null:
			_troncos = StaticBody3D.new()
			add_child(_troncos)
		var shape := BoxShape3D.new()
		shape.size = Vector3(grueso, alto, grueso)
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = at
		_troncos.add_child(collider))


func _commit() -> void:
	for id: Array in _batches:
		var entry: Array = _batches[id]
		var places: Array = entry[1]
		# Las posiciones van de un jalón: renglones de la matriz 3x4 de cada copia
		var rows := PackedFloat32Array()
		rows.resize(places.size() * 12)
		for i in places.size():
			var x: Transform3D = places[i]
			for k in 3:
				var at := i * 12 + k * 4
				rows[at] = x.basis.x[k]
				rows[at + 1] = x.basis.y[k]
				rows[at + 2] = x.basis.z[k]
				rows[at + 3] = x.origin[k]
		en_turno(_sembrar.bind(entry[0], rows, entry[2], entry[3]))
	_batches.clear()


func _sembrar(mesh: Mesh, rows: PackedFloat32Array, distance: float, shadow: bool) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = rows.size() / 12
	batch.buffer = rows
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.visibility_range_end = distance
	node.visibility_range_end_margin = 12.0
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Piedras encaladas en la orilla del camino, faroles de corten y señales
func _carreteras() -> void:
	var t := Taller.new()
	t.extrude("aplanado", PackedVector2Array([Vector2(-0.5, -0.28), Vector2(0.45, -0.32), Vector2(0.55, 0.2), Vector2(-0.4, 0.33)]), -0.5, 0.62, Taller.CAL, "aplanado", Taller.CAL)
	t.extrude("basalto", PackedVector2Array([Vector2(-0.53, -0.31), Vector2(0.48, -0.35), Vector2(0.58, 0.23), Vector2(-0.43, 0.36)]), -0.6, 0.2, Color.WHITE)
	var stone := t.commit()
	t = Taller.new()
	t.beam("corten", Vector3(0, -0.3, 0), Vector3(0, 5.2, 0), 0.2, Color.WHITE, 0.3)
	t.beam("corten", Vector3(0, 5.2, -0.1), Vector3(0, 5.7, 1.9), 0.18, Color.WHITE, 0.26)
	t.box("luz_ambar", Vector3(0, 5.5, 1.5), Vector3(0.3, 0.08, 1.0), Color.WHITE, Basis(Vector3.RIGHT, -0.24), false)
	t.box("basalto", Vector3(0, 0.15, 0), Vector3(0.7, 0.7, 0.7), Color.WHITE)
	var post := t.commit()
	var mojones: Array[Array] = []
	for road: PackedVector2Array in [Volcan.climb, Volcan.rim_road, Volcan.coffee_road, Volcan.crater_ring]:
		var reach := 6.7 if road != Volcan.crater_ring else 5.9
		for i in range(2, road.size() - 1):
			var a := road[i]
			var b := road[i + 1]
			var dir := (b - a).normalized()
			var side := Vector2(-dir.y, dir.x)
			var pieces := maxi(1, roundi(a.distance_to(b) / 4.4))
			for s: float in [-1.0, 1.0]:
				# Solo del lado del barranco
				var probe := a + side * s * 16.0
				if CityGrid.ground_y(probe.x, probe.y) > CityGrid.ground_y(a.x, a.y) - 0.9:
					continue
				for k in pieces:
					var p := a.lerp(b, float(k) / pieces) + side * s * reach
					if StreetPlan.street_distance(p) < 8.3 or Volcan.in_tunnel(p):
						continue
					var puesto := Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y) + PI * 0.5 + 0.13 * sin(p.x * 3.0)), _ground(p))
					_add("mojon", stone, puesto, 190.0, false)
					mojones.append([Vector3(1.06, 1.1, 0.64), puesto.translated_local(Vector3(0.02, 0.07, 0))])
	_solidos(mojones)
	# Los últimos 250 m antes del túnel van alumbrados
	for i in range(maxi(2, Volcan.climb.size() - 22), Volcan.climb.size() - 2, 2):
		var at := Volcan.junto_subida(i, 7.3)
		var p: Vector2 = at[0]
		var n: Vector2 = at[1]
		if StreetPlan.street_distance(p) < 8.6:
			continue
		_add("farol", post, Transform3D(Basis(Vector3.UP, atan2(-n.x, -n.y)), _ground(p)), 240.0)
		if i % 4 == 0:
			en_turno(_lamp.bind([_ground(p - n * 1.5) + Vector3(0, 5.0, 0), Color("ffc071"), 14.0, 2.0, false]))
	# Faroles: la ronda, el pueblo y el acceso al túnel
	for i in 36:
		var a := (-Volcan.tunnel_dir).rotated(TAU * (i + 0.5) / 36.0)
		var p := Volcan.VENT + a * (Volcan.RONDA_R - 7.2)
		_add("farol", post, Transform3D(Basis(Vector3.UP, atan2(a.x, a.y)), _ground(p)), 240.0)
		_estorbo(p, 0.32, 5.0)
		if i % 3 == 0:
			en_turno(_lamp.bind([_ground(p + a * 1.5) + Vector3(0, 5.0, 0), Color("ffc071"), 13.0, 2.0, false]))
	for i in range(-26, 15, 2):
		for side: float in ([1.0] if i % 4 == 0 else [-1.0]):
			var spot := _beside(i, side, 7.6)
			var p: Vector2 = spot[0]
			if StreetPlan.street_distance(p) > 9.0:
				_add("farol", post, Transform3D(Basis(Vector3.UP, spot[1]), _ground(p)), 240.0)
				_take(p, 0.8)
				if i % 4 == 0:
					en_turno(_lamp.bind([_ground(p) + Vector3(0, 5.0, 0), Color("ffc071"), 13.0, 2.0, false]))


# --- Vegetación ------------------------------------------------------------------------------

func _hojas(t: Taller, at: Vector3, count: int, length: float, wide: float, lift: Vector2, color: Color, tip: Color) -> void:
	for k in count:
		var a := TAU * k * 0.381966
		var f := float(k) / count
		var up := lerpf(lift.x, lift.y, f)
		var dir := Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up))
		var side := Vector3(-sin(a), 0, cos(a))
		var size := length * lerpf(1.0, 0.7, f)
		var mid := at + dir * size * 0.5 + Vector3(0, size * 0.06, 0)
		var end := at + dir * size - Vector3(0, size * 0.1 * (1.0 - f), 0)
		var n := side.cross(dir).normalized()
		if n.y < 0.0:
			n = -n
		var tint := color.lerp(tip, _rng.randf() * 0.6)
		t.face("hoja", [at - side * wide * 0.5, at + side * wide * 0.5, mid + side * wide * 0.42, mid - side * wide * 0.42], tint, n)
		t.face("hoja", [mid - side * wide * 0.42, mid + side * wide * 0.42, end], tint.lightened(0.08), n)


func _agave(tint: Color) -> ArrayMesh:
	var t := Taller.new()
	_hojas(t, Vector3(0, 0.05, 0), 26, 1.25, 0.24, Vector2(0.18, 1.35), tint, Color("b7c49a"))
	return t.commit()


func _drago(seed_value: int) -> ArrayMesh:
	_rng.seed = seed_value
	var t := Taller.new()
	var bark := Color("9a8672")
	var h := _rng.randf_range(2.0, 3.0)
	t.revolve("tablas_viejas", Vector3.ZERO, [Vector2(0.46, -0.4), Vector2(0.32, 0.5), Vector2(0.3, h)], bark, 9)
	var arms := 6
	for k in arms:
		var a := TAU * k / arms + _rng.randf_range(-0.25, 0.25)
		var spread := _rng.randf_range(1.0, 1.6)
		var elbow := Vector3(cos(a) * spread * 0.55, h + 0.75, sin(a) * spread * 0.55)
		var top := Vector3(cos(a) * spread, h + _rng.randf_range(1.5, 2.1), sin(a) * spread)
		t.tube("tablas_viejas", [Vector3(0, h - 0.25, 0), elbow, top], 0.15, bark, 6)
		_hojas(t, top, 20, 1.15, 0.13, Vector2(-0.35, 1.2), Color("5d7a5a"), Color("8a9c6c"))
		for s: float in [-0.6, 0.6]:
			var twig := top + Vector3(cos(a + s) * 0.75, _rng.randf_range(-0.1, 0.35), sin(a + s) * 0.75)
			t.tube("tablas_viejas", [elbow, twig], 0.1, bark, 5)
			_hojas(t, twig, 16, 1.0, 0.12, Vector2(-0.35, 1.2), Color("54715a"), Color("8a9c6c"))
	_hojas(t, Vector3(0, h + 1.9, 0), 22, 1.2, 0.13, Vector2(-0.2, 1.3), Color("5d7a5a"), Color("93a374"))
	return t.commit()


func _nopal(seed_value: int) -> ArrayMesh:
	_rng.seed = seed_value
	var t := Taller.new()
	var stack := [[Vector3(0, 0, 0), Vector3.UP, 0.62, 0]]
	while not stack.is_empty():
		var pad: Array = stack.pop_back()
		var root: Vector3 = pad[0]
		var up: Vector3 = pad[1]
		var size: float = pad[2]
		var level: int = pad[3]
		var face_dir := Vector3(cos(level * 1.3 + root.x * 5.0), 0, sin(level * 1.3 + root.x * 5.0))
		var side := up.cross(face_dir).normalized()
		var n := side.cross(up).normalized()
		var c := root + up * size
		var green := Color("6d8a4e").lightened(_rng.randf() * 0.14)
		var ring := []
		for k in 12:
			var a := TAU * k / 12.0
			ring.append(c + side * cos(a) * size * 0.72 + up * sin(a) * size)
		for s: float in [-1.0, 1.0]:
			for k in 12:
				t.face("hoja", [c + n * s * 0.11, ring[k], ring[(k + 1) % 12]], green, n * s + (ring[k] - c) * 0.4)
		if level >= 3:
			for k in 3:
				t.box("pintura", c + up * size * 0.98 + side * (k - 1) * size * 0.35, Vector3.ONE * 0.12, Color("b8324a"))
			continue
		for k in 2 if level > 0 else 3:
			var lean := (k - (0.5 if level > 0 else 1.0)) * 1.15 + _rng.randf_range(-0.2, 0.2)
			var next := (up * cos(lean) + side * sin(lean)).normalized()
			stack.append([c + next * size * 0.8, next, size * 0.86, level + 1])
	return t.commit()


## Tabaiba: mata redonda de tallos cortos, la que crece donde solo hay ceniza
func _tabaiba(seed_value: int, tint: Color) -> ArrayMesh:
	_rng.seed = seed_value
	var t := Taller.new()
	for k in 8:
		var a := k * 2.4
		var r := 0.0 if k == 0 else _rng.randf_range(0.45, 0.8)
		var at := Vector3(cos(a) * r, _rng.randf_range(0.4, 0.62) - r * 0.3, sin(a) * r)
		var size := _rng.randf_range(0.34, 0.5)
		t.revolve("hoja", at, [Vector2(0.0, -size * 0.8), Vector2(size * 0.75, -size * 0.45), Vector2(size, 0.0), Vector2(size * 0.72, size * 0.5), Vector2(0.0, size * 0.75)], tint.lightened(_rng.randf() * 0.15), 7)
	return t.commit()


func _cafeto() -> ArrayMesh:
	var t := Taller.new()
	for item: Array in [[Vector3(0, 0.5, 0), 0.85, 1.0], [Vector3(0.25, 1.1, 0.1), 0.62, 0.8], [Vector3(-0.2, 1.3, -0.15), 0.5, 0.75]]:
		t.shell("hoja", item[0], item[1], item[2], Color("33552c").lightened(float(item[2]) * 0.06), 9)
	for k in 14:
		var a := k * 2.4
		t.box("pintura", Vector3(cos(a) * 0.72, 0.65 + (k % 5) * 0.22, sin(a) * 0.72) * Vector3(1.0 - (k % 5) * 0.1, 1, 1.0 - (k % 5) * 0.1), Vector3.ONE * 0.09, Color("b5281f"))
	return t.commit()


## Zoco: hoyo de ceniza con media luna de piedra seca que tapa el viento y una parra adentro
func _zoco() -> ArrayMesh:
	var t := Taller.new()
	t.revolve("basalto", Vector3.ZERO, [Vector2(0.0, 0.02), Vector2(2.2, 0.05), Vector2(4.4, 0.16), Vector2(5.4, 0.02), Vector2(5.8, -0.3)], Color(0.42, 0.4, 0.4), 20)
	t.extrude("seco", Taller.sector(-1.75, 1.75, 3.7, 4.35, 14), -0.3, 0.95, Color(0.8, 0.8, 0.82), "seco", Color(0.9, 0.9, 0.9))
	for item: Array in [[Vector3(0.2, 0, 0.1), 1.05, 0.7], [Vector3(-0.7, 0, 0.6), 0.7, 0.5], [Vector3(0.6, 0, -0.7), 0.75, 0.55]]:
		t.shell("hoja", item[0], item[1], item[2], Color("7c9a3e"), 9)
	return t.commit()


## Tajinaste: roseta gris y una espiga roja más alta que una persona. Solo crece arriba
func _tajinaste(tint: Color) -> ArrayMesh:
	var t := Taller.new()
	_hojas(t, Vector3(0, 0.08, 0), 30, 0.85, 0.1, Vector2(0.05, 1.15), Color("8d9c86"), Color("a9b39b"))
	t.revolve("hoja", Vector3.ZERO, [Vector2(0.16, 0.1), Vector2(0.27, 0.5), Vector2(0.25, 1.1)], tint.darkened(0.22), 9)
	t.revolve("hoja", Vector3.ZERO, [Vector2(0.25, 1.1), Vector2(0.18, 1.8), Vector2(0.08, 2.5), Vector2(0.0, 2.75)], tint, 9)
	for k in 34:
		var f := k / 34.0
		var a := k * 2.4
		var r := lerpf(0.29, 0.06, f)
		t.box("hoja", Vector3(cos(a) * r, 0.4 + f * 2.2, sin(a) * r), Vector3(0.1, 0.05, 0.1), tint.lightened(0.28), Basis(Vector3.UP, a), false)
	return t.commit()


## Peñas, tajinastes y dragos secos de la ladera. Hay más roca arriba y sobre las coladas viejas
func _ladera() -> void:
	_rng.seed = 4343
	var spikes := [_tajinaste(Color("b4413a")), _tajinaste(Color("a4483f"))]
	_rng.seed = 4344
	var boxes: Array[Array] = []
	for item: Array in _plantas:
		var p: Vector2 = item[1]
		match String(item[0]):
			"pena": _pena(p, item[2], false, boxes)
			"pena_roja": _pena(p, item[2], true, boxes)
			"tronco": _secar(p, item[2])
			"tajinaste": _plant("tajinaste", spikes, p, item[2], 240.0)
	var tries := 0
	while tries < 9500 and not _cancelado:
		tries += 1
		var p := Volcan.VENT + Vector2.from_angle(_rng.randf() * TAU) * lerpf(Volcan.RIM_R + 16.0, 470.0, sqrt(_rng.randf()))
		if StreetPlan.street_distance(p) < 12.5 or Volcan.lava(p) > 0.4 or not _free(p, 1.8):
			continue
		var y := CityGrid.ground_y(p.x, p.y)
		if y < 15.0 or CityTerrain.normal_at(p.x, p.y).y < 0.68 or Volcan.coffee(p, Volcan.cone(p, false)) > 0.2:
			continue
		var up := smoothstep(20.0, 150.0, y)
		var old := Volcan.vieja(p)
		if old > 0.05 and old < 0.7 and _rng.randf() < 0.05:
			_secar(p, _rng.randf_range(0.8, 1.4))
			continue
		if _rng.randf() > 0.26 + 0.3 * up + 0.4 * old:
			continue
		var red := old < 0.3 and _rng.randf() < smoothstep(70.0, 125.0, y) * 0.75
		var size := 0.4 + pow(_rng.randf(), 2.4) * lerpf(2.0, 2.9, up)
		_pena(p, size, red, boxes)
		for j in _rng.randi() % 4:
			var q := p + Vector2.from_angle(_rng.randf() * TAU) * size * _rng.randf_range(1.2, 2.4)
			if StreetPlan.street_distance(q) > 12.0:
				_pena(q, size * _rng.randf_range(0.2, 0.45), red, boxes)
	# Derrumbes al pie del cerro, a un lado del camino
	for i in range(17, Volcan.climb.size() - 3):
		if sin(i * 2.3) + sin(i * 0.9) < -0.2:
			continue
		var c: Vector2 = Volcan.junto_subida(i + _rng.randf(), _rng.randf_range(11.0, 17.0))[0]
		var red := CityGrid.ground_y(c.x, c.y) > 92.0
		for j in 3 + _rng.randi() % 4:
			var q := c + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.3, 3.4)
			if StreetPlan.street_distance(q) > 11.6 and _free(q, 0.6) and Volcan.lava(q) < 0.4:
				_pena(q, _rng.randf_range(0.2, 0.7) if j > 0 else _rng.randf_range(0.8, 1.5), red, boxes)
	# Tajinastes en manchones junto al camino, de media ladera para arriba
	for road: PackedVector2Array in [Volcan.climb, Volcan.rim_road]:
		for i in range(46 if road == Volcan.climb else 4, road.size() - 1):
			if sin(i * 1.7) + sin(i * 0.61) < 0.1:
				continue
			var dir := (road[i + 1] - road[i]).normalized()
			var c := road[i] + dir.orthogonal() * (1.0 if _rng.randf() < 0.5 else -1.0) * _rng.randf_range(12.0, 24.0)
			for j in 2 + _rng.randi() % 5:
				var q := c + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.4, 4.6)
				if StreetPlan.street_distance(q) > 11.2 and _free(q, 0.8) and Volcan.lava(q) < 0.4:
					_plant("tajinaste", spikes, q, _rng.randf_range(0.7, 1.35), 240.0)
	_solidos(boxes)


## Cuerpos sólidos por grupos de 40 cajas: [medidas, transformación]. Las del mismo tamaño comparten forma
func _solidos(boxes: Array[Array]) -> void:
	for first in range(0, boxes.size(), 40):
		var group := boxes.slice(first, first + 40)
		en_turno(func() -> void:
			var body := StaticBody3D.new()
			var shapes := {}
			for item: Array in group:
				if not shapes.has(item[0]):
					shapes[item[0]] = BoxShape3D.new()
					(shapes[item[0]] as BoxShape3D).size = item[0]
				var shape: BoxShape3D = shapes[item[0]]
				var collider := CollisionShape3D.new()
				collider.shape = shape
				collider.transform = item[1]
				body.add_child(collider)
			add_child(body))


func _pena(p: Vector2, size: float, red: bool, boxes: Array[Array]) -> void:
	var small := size < 0.8
	var list := _penas_rojas if red else _penas
	if small:
		list = _guijas_rojas if red else _guijas
	var k := _rng.randi() % list.size()
	var n := CityTerrain.normal_at(p.x, p.y).lerp(Vector3.UP, 0.4).normalized()
	var turn := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, _rng.randf() * TAU)
	var at := _ground(p)
	var key := ("guija" if small else "pena") + ("_roja" if red else "") + str(k)
	_add(key, list[k], Transform3D(turn.scaled(Vector3.ONE * size), at), 150.0 if small else 260.0, not small)
	# Las que llegan a media llanta detienen a un coche; las más chicas se pisan
	if size > 0.42:
		boxes.append([Vector3(1.5, 1.3, 1.5) * size, Transform3D(turn, at + Vector3.UP * 0.45 * size)])


func _secar(p: Vector2, size: float) -> void:
	_add("tronco", _tronco, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), _ground(p)), 260.0)


func _vegetacion() -> void:
	_rng.seed = 4242
	var agaves := [_agave(Color("7d9c8b")), _agave(Color("8fa663"))]
	var dragos := [_drago(1), _drago(2), _drago(3)]
	var nopales := [_nopal(4), _nopal(5)]
	var bushes := [_tabaiba(6, Color("8a9a4a")), _tabaiba(7, Color("6f8a52")), _tabaiba(8, Color("a08a48"))]
	var cafeto := _cafeto()
	var zoco := _zoco()
	_rng.seed = 4243
	# Dragos de la plaza y del interior del cráter, puestos a mano
	var hub := func(deg: float, r: float) -> Vector2: return Volcan.caldera(deg, r)
	for item: Array in [[12.5, 84.0], [11.5, 98.0], [-13.5, 101.0], [17.0, 54.0], [60.0, 54.0], [84.0, 54.0], [100.0, 53.0], [146.0, 54.0], [166.0, 53.5], [-172.0, 53.5], [-147.0, 54.0], [-92.0, 53.5], [-78.0, 54.0], [-55.0, 54.0], [173.0, 84.0], [-173.0, 84.0]]:
		var at: Vector2 = hub.call(item[0], item[1])
		_plant("drago", dragos, at, 1.15, 260.0)
		_estorbo(at, 0.75, 3.2)
	for k in 34:
		var rumbo := _rng.randf_range(-170.0, 170.0)
		var p: Vector2 = hub.call(rumbo, _rng.randf_range(55.5, 58.0))
		if absf(rumbo) < 22 or (105 < rumbo and rumbo < 141) or (-128 < rumbo and rumbo < -95) or (-51 < rumbo and rumbo < -20):
			continue
		_plant("agave", agaves, p, 1.0, 150.0)
	for item: Array in _plantas:
		if item[0] == "drago":
			_plant("drago", dragos, item[1], item[2], 270.0)
		elif item[0] == "agave":
			_plant("agave", agaves, item[1], item[2], 150.0)
	# Parcelas de viña en abanico con pasillos para la vendimia.
	for row in 15:
		for col in 24:
			if row == 6 or col == 10 or (row < 4 and col > 19):
				continue
			var p := Vector2(640.0 - row * 11.8, 985.0 + col * 11.5 + (row % 2) * 5.7)
			p += Vector2(sin(col * 0.24) * 13.0, cos(row * 0.32) * 6.0)
			var s := Volcan.shore(p)
			if s < 92.0 or s > 250.0 or Volcan.lava(p) > 0.05 or not _free(p, 5.5) or StreetPlan.street_distance(p) < 16.0:
				continue
			var n := CityTerrain.normal_at(p.x, p.y)
			if n.y < 0.985:
				continue
			_add("zoco", zoco, Transform3D(Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, 0.7 + sin(col * 0.9) * 0.15), _ground(p) + Vector3(0, 0.04, 0)), 260.0)
			_take(p, 5.2)
	# Cafetos en hileras por los bancales, cerca del camino
	var placed := 0
	for i in range(18, Volcan.coffee_road.size()):
		var a := Volcan.coffee_road[i]
		for ring in range(-9, 26):
			for j in 4:
				var toward := (Volcan.VENT - a).normalized()
				var p := a + toward * (ring * 3.4) + toward.orthogonal() * (j * 3.1 - 6.0)
				if StreetPlan.street_distance(p) < 10.5 or Volcan.coffee(p, Volcan.cone(p, false)) < 0.2 or not _free(p, 1.0):
					continue
				_add("cafeto", cafeto, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.15)), _ground(p) - Vector3(0, 0.1, 0)), 130.0, false)
				placed += 1
	# Matas en la orilla de los caminos de Punta Barlovento
	for k in 150:
		var tramo: Array = Volcan.punta[_rng.randi() % Volcan.punta.size()]
		var eje := ((tramo[1] as Vector2) - (tramo[0] as Vector2)).normalized()
		var p := (tramo[0] as Vector2).lerp(tramo[1], _rng.randf()) + eje.orthogonal() * _rng.randf_range(2.0, 12.0) * (1.0 if eje.y > 0.5 or _rng.randf() < 0.5 else -1.0)
		if p.x < 880.0 or absf(p.y - Volcan.PUNTA_PASO) < 5.0 or not _free(p, 1.0) or CityGrid.ground_y(p.x, p.y) < Volcan.SEA_Y + 2.2:
			continue
		if k % 4 == 0:
			_plant("agave", agaves, p, _rng.randf_range(0.7, 1.1), 140.0)
		else:
			_plant("tabaiba", bushes, p, _rng.randf_range(0.6, 1.3), 210.0)
	# Monte: dragos sueltos, nopales y agaves. En el malpaís solo agaves y roca
	var rocks := _rocas
	var tries := 0
	var trees := 0
	var sueltas: Array[Array] = []
	var dry := RandomNumberGenerator.new()
	dry.seed = 4245
	while tries < 11000 and not _cancelado:
		tries += 1
		var a := _rng.randf() * TAU
		var p := Volcan.CENTER + Vector2.from_angle(a) * sqrt(_rng.randf()) * 720.0
		var s := Volcan.shore(p)
		if s < 7.0 or StreetPlan.street_distance(p) < 11.0 or not _free(p, 2.4):
			continue
		# Entre los aerogeneradores queda pasto casi limpio
		if Volcan.en_parque(p) and dry.randf() < 0.82:
			continue
		var y := CityGrid.ground_y(p.x, p.y)
		var lava := Volcan.lava(p)
		var n := CityTerrain.normal_at(p.x, p.y)
		if n.y < 0.8:
			continue
		var roll := _rng.randf()
		if lava > 0.4 or s < 24.0:
			if roll < 0.45:
				var k := _rng.randi() % rocks.size()
				var size := _rng.randf_range(0.8, 2.6)
				var turn := Basis(Vector3.UP, _rng.randf() * TAU)
				_add("roca%d" % k, rocks[k], Transform3D(turn.scaled(Vector3.ONE * size), _ground(p) - Vector3(0, 0.35 * size, 0)), 230.0)
				var bulto := (rocks[k] as ArrayMesh).get_aabb()
				sueltas.append([bulto.size * Vector3(0.72, 0.86, 0.72) * size, Transform3D(turn, _ground(p) - Vector3(0, 0.35 * size, 0) + turn * bulto.get_center() * size)])
			elif roll < 0.7:
				_plant("agave", agaves, p, _rng.randf_range(0.7, 1.2), 140.0)
			continue
		if y > 118.0 or Volcan.coffee(p, Volcan.cone(p, false)) > 0.2:
			continue
		# Arriba y sobre las coladas viejas casi no prende nada
		if dry.randf() < maxf(smoothstep(40.0, 118.0, y) * 0.6, Volcan.vieja(p) * 0.9):
			continue
		# El sur deja claros hacia el mar. En el norte los dragos forman bosquetes.
		var grove := sin(p.x * 0.043) + cos(p.y * 0.059)
		var shade := 0.04 if a > 0.7 and a < 2.4 else 0.12
		if a > PI and grove > 0.75:
			shade = 0.31
		if roll < shade and trees < 460:
			_plant("drago", dragos, p, _rng.randf_range(0.8, 1.5), 270.0)
			trees += 1
			_take(p, 2.0)
		elif roll < shade + (0.24 if a > 2.4 and a < 3.6 else 0.1):
			_plant("nopal", nopales, p, _rng.randf_range(0.8, 1.5), 170.0)
		elif roll < 0.4:
			_plant("agave", agaves, p, _rng.randf_range(0.8, 1.5), 140.0)
		elif roll < 0.95:
			# Tabaibas en manchones, no parejas
			for j in 1 + _rng.randi() % 4:
				var q := p + Vector2.from_angle(_rng.randf() * TAU) * j * 1.9
				if StreetPlan.street_distance(q) > 12.0 and _free(q, 1.0):
					_plant("tabaiba", bushes, q, _rng.randf_range(0.7, 1.7), 210.0)
	_solidos(sueltas)
	# Palmeras solo donde hay playa y sombra que buscar
	var palms: Array[Vector3] = []
	var none: Array[Vector2] = []
	for spot: Array in [["puerto", [Vector3(-32, 0, 10), Vector3(-24, 0, 10.5), Vector3(32.0, 0, -9), Vector3(30.0, 0, 5), Vector3(-40, 0, -14), Vector3(41, 0, -12), Vector3(48, 0, -9), Vector3(-48, 0, -10)]],
			["termas", [Vector3(-9, 0, 9), Vector3(14, 0, -34), Vector3(15.5, 0, 12.5), Vector3(-14, 0, -18), Vector3(-15, 0, -34), Vector3(15, 0, 27), Vector3(20, 0, -42), Vector3(18, 0, 43)]]]:
		var frame := Volcan.site_frame(spot[0])
		for q: Vector3 in spot[1]:
			var p := frame * q
			palms.append(Vector3(p.x, -0.08, p.z))
	palms.append_array(_palmas)
	en_turno(func() -> void:
		var coast := preload("res://scripts/coastal_palms.gd").new()
		add_child(coast)
		coast.build(none, palms))


func _plant(key: String, meshes: Array, p: Vector2, size: float, distance: float) -> void:
	var k := _rng.randi() % meshes.size()
	_add(key + str(k), meshes[k], Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), _ground(p) - Vector3(0, 0.06, 0)), distance)


## Abrir escenas importadas se queda en el hilo principal, antes de soltar el otro
func _cargar_rocas() -> void:
	var rock_mat := ShaderMaterial.new()
	rock_mat.shader = preload("res://shaders/isla_triplanar.gdshader")
	rock_mat.set_shader_parameter("surface_tex", load(Taller.SB + "seco_diff.jpg"))
	rock_mat.set_shader_parameter("tile_meters", 5.0)
	rock_mat.set_shader_parameter("roughness_value", 0.95)
	for name: String in ["Rock_Big_1", "Rock_Big_2", "Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]:
		_rocas.append(_rock(name, rock_mat))
	# Las de Poly Haven traen su textura: solo se tiñen de basalto o de tezontle
	for item: Array in [["rock_07", Color(0.78, 0.76, 0.8), Color(1.0, 0.72, 0.62)], ["rock_09", Color(0.8, 0.8, 0.85), Color.BLACK], ["moon_rock_03", Color(0.34, 0.32, 0.34), Color.BLACK],
			["moon_rock_06", Color(0.4, 0.37, 0.38), Color.BLACK], ["moon_rock_02", Color.BLACK, Color(0.6, 0.29, 0.22)], ["moon_rock_04", Color.BLACK, Color(0.5, 0.25, 0.2)]]:
		var mesh := _aligerar(item[0], 300, 2.0)
		var small := _aligerar(item[0], 70, 2.0)
		if item[1] != Color.BLACK:
			_penas.append(_tenir(mesh, item[1]))
			_guijas.append(_tenir(small, item[1]))
		if item[2] != Color.BLACK:
			_penas_rojas.append(_tenir(mesh, item[2]))
			_guijas_rojas.append(_tenir(small, item[2]))
	_tronco = _tenir(_aligerar("dead_quiver_trunk", 900, 3.6), Color(0.62, 0.58, 0.56))


func _tenir(source: ArrayMesh, tint: Color) -> ArrayMesh:
	var mesh := source.duplicate() as ArrayMesh
	var material := mesh.surface_get_material(0).duplicate() as BaseMaterial3D
	material.albedo_color = tint
	# Con pocas caras el brillo de la textura original parpadea
	material.metallic = 0.0
	material.metallic_texture = null
	material.roughness = 0.95
	material.roughness_texture = null
	mesh.surface_set_material(0, material)
	return mesh


## Modelo escaneado con pocas caras. Mide `largo` en su eje mayor, queda centrado y un
## poco enterrado. Se toma el nivel de detalle más ligero que conserve unas `caras` caras.
func _aligerar(id: String, caras: int, largo: float) -> ArrayMesh:
	var root := (load(PENAS + "%s/%s.gltf" % [id, id]) as PackedScene).instantiate()
	var node := root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var pose := Transform3D.IDENTITY
	var up: Node = node
	while up is Node3D and up != root:
		pose = (up as Node3D).transform * pose
		up = up.get_parent()
	var arrays := node.mesh.surface_get_arrays(0)
	var material := node.mesh.surface_get_material(0)
	root.free()
	var importer := ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	importer.generate_lods(60.0, 25.0, [])
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for lod in importer.get_surface_lod_count(0):
		var fewer := importer.get_surface_lod_indices(0, lod)
		if fewer.size() >= caras * 3 and fewer.size() < index.size():
			index = fewer
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var box := AABB(pose * points[index[0]], Vector3.ZERO)
	for i in index:
		box = box.expand(pose * points[i])
	var size := largo / box.get_longest_axis_size()
	var foot := Vector3(box.get_center().x, box.position.y + box.size.y * 0.14, box.get_center().z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in index:
		st.set_normal((pose.basis * normals[i]).normalized())
		st.set_uv(uvs[i])
		st.add_vertex((pose * points[i] - foot) * size)
	st.index()
	st.generate_tangents()
	st.set_material(material)
	return st.commit()


func _rock(name: String, material: Material) -> ArrayMesh:
	var root := (load("res://assets/isla/arboles/%s.gltf" % name) as PackedScene).instantiate()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for s in node.mesh.get_surface_count():
			st.append_from(node.mesh, s, node.transform)
	root.free()
	var plain := ArrayMesh.new()
	# Sin color de vértice: el shader lo multiplica y las rocas originales no lo traen parejo
	var arrays := st.commit_to_arrays()
	var colors := PackedColorArray()
	colors.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	colors.fill(Color(0.62, 0.66, 0.74))
	arrays[Mesh.ARRAY_COLOR] = colors
	plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	plain.surface_set_material(0, material)
	return plain


# --- Luz y vapor -----------------------------------------------------------------------------

var _night_lamps: Array[OmniLight3D] = []

func _lamp(item: Array) -> void:
	var light := OmniLight3D.new()
	light.position = item[0]
	light.light_color = item[1]
	light.omni_range = item[2]
	light.light_energy = item[3]
	light.distance_fade_enabled = true
	light.distance_fade_begin = 150.0 if float(item[2]) > 30.0 else 70.0
	light.distance_fade_length = 30.0
	light.visible = item[4]
	if not item[4]:
		_night_lamps.append(light)
	add_child(light)


func _steam(item: Array) -> void:
	if _steam_mesh == null:
		var fall := Gradient.new()
		fall.set_color(0, Color(1, 1, 1, 0.9))
		fall.set_color(1, Color(1, 1, 1, 0))
		var puff := GradientTexture2D.new()
		puff.gradient = fall
		puff.fill = GradientTexture2D.FILL_RADIAL
		puff.fill_from = Vector2(0.5, 0.5)
		puff.fill_to = Vector2(1.0, 0.5)
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = puff
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		_steam_mesh = QuadMesh.new()
		_steam_mesh.material = m
	var size: float = item[1]
	var rise: float = item[2]
	var tint: Color = item[3]
	var cloud := CPUParticles3D.new()
	cloud.mesh = _steam_mesh
	cloud.position = item[0]
	cloud.amount = 16 if size > 2.5 else 10
	cloud.lifetime = 7.0
	cloud.preprocess = 7.0
	cloud.randomness = 0.4
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cloud.emission_sphere_radius = size * 0.35
	cloud.direction = Vector3(0.22, 1.0, 0.1)
	cloud.spread = 9.0
	cloud.gravity = Vector3(0.25, 0.0, 0.12)
	cloud.initial_velocity_min = rise / 9.0
	cloud.initial_velocity_max = rise / 6.0
	cloud.angle_min = 0.0
	cloud.angle_max = 360.0
	cloud.scale_amount_min = size * 1.3
	cloud.scale_amount_max = size * 2.1
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	cloud.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	fade.colors = PackedColorArray([Color(tint, 0.0), tint, Color(tint, 0.0)])
	cloud.color_ramp = fade
	cloud.visibility_range_end = item[4]
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud)


## Las ventanas y los focos se suman al cambio de noche de Isla Plata (F6)
func _noche() -> void:
	for material in Taller.accents:
		material.emission_energy_multiplier = 0.55
	var plata := get_node_or_null("../../Isla/Plata")
	if plata == null:
		return
	plata.stops.append_array(_barrios.stops)
	for material in Taller.accents:
		(plata.accents as Array[StandardMaterial3D]).append(material)
	for light in _night_lamps:
		(plata.lights as Array[OmniLight3D]).append(light)
	# La isla puede terminar de armarse cuando ya es de noche
	if plata.night:
		for material in Taller.accents:
			material.emission_energy_multiplier = 1.55
		for light in _night_lamps:
			light.visible = true


# --- Vida ------------------------------------------------------------------------------------

func _vida() -> void:
	var world := get_parent().get_parent()
	if world == null or not world.has_method("release_driver"):
		return
	var ring := Volcan.ring.slice(0, Volcan.ring.size() - 1)
	var reverse := ring.duplicate()
	reverse.reverse()
	# De la costa a La Caldera: se sube por el camino, se da la vuelta a la ronda y se baja
	var up := Volcan.climb.duplicate()
	up.append_array(Volcan.tunnel_road.slice(1))
	var down := up.duplicate()
	down.reverse()
	var circle := Volcan.ronda.slice(0, Volcan.ronda.size() - 1)
	circle.reverse()
	var trip := Isla.lane(up, 2.6, false)
	trip.append_array(Isla.lane(circle, 2.6).slice(1))
	trip.append_array(Isla.lane(down, 2.6, false))
	var index := 0
	var trips := [[Isla.lane(ring), 5], [Isla.lane(reverse), 5], [trip, 5], [Isla.there_and_back(Volcan.coffee_road), 2]]
	# Un coche de cada barrio entra por un extremo y vuelve por la costera.
	for title: String in Volcan.ramales:
		var branch: Dictionary = Volcan.ramales[title]
		var tour := (branch.camino as PackedVector2Array).duplicate()
		var coast_length := posmod(int(branch.fin) - int(branch.inicio), ring.size())
		for step in range(1, coast_length):
			tour.append(ring[posmod(int(branch.fin) - step, ring.size())])
		trips.append([Isla.lane(tour, 2.15), 1])
	# Lado sur: vuelta al pueblo, el zigzag, el tubo y tres que no salen de la pista
	var pueblo := Volcan.caleta_baja.duplicate()
	for i in range(130, 120, -1):
		pueblo.append(Volcan.ring[i])
	var parque := Volcan.parque_calle.duplicate()
	var sale := Volcan.ring.find(parque[0])
	for i in range(Volcan.ring.find(parque[parque.size() - 1]) - 1, sale, -1):
		parque.append(Volcan.ring[i])
	trips.append([Isla.lane(parque, 2.15), 1])
	trips.append_array([[Isla.lane(pueblo, 2.15), 2], [Isla.there_and_back(Volcan.caleta_alta), 1], [Isla.there_and_back(Volcan.camino_sur), 2],
		[Isla.there_and_back(Volcan.tubo), 1], [Isla.lane(Volcan.pista.slice(0, Volcan.pista.size() - 1), 1.4), 3]])
	for item: Array in trips:
		var path: PackedVector2Array = item[0]
		var route := PackedVector3Array()
		for at in path:
			route.append(CityGrid.lift(Vector3(at.x, 0.05, at.y)))
		for k in int(item[1]):
			var start := (path.size() * (k * 2 + 1)) / (int(item[1]) * 2 + 1)
			var before := route[(start - 1 + route.size()) % route.size()]
			var dir := route[start] - before
			var middle := before.lerp(route[start], 0.5)
			var model := CARS[index % CARS.size()]
			var pose := Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.z)), CityGrid.lift(Vector3(middle.x, 0.3, middle.z)))
			# Uno por turno: poner un coche es de lo que más pesa en un cuadro
			en_turno(func() -> void:
				var car := CAR_SCENE.instantiate() as DriveableCar
				car.definition = model
				car.traffic_route = route
				car.route_start_index = start
				car.transform = pose
				world.add_child(car))
			index += 1
	for item: Array in _botes:
		en_turno(_boat.bind(item[0], Transform3D(Basis(Vector3.UP, item[2]).scaled(Vector3.ONE * float(item[3])), item[1])))
	for item: Array in _armas:
		en_turno(func() -> void:
			var pickup := Pickup.new()
			pickup.kind = item[0]
			pickup.position = item[1]
			world.add_child(pickup))
	# Estacionados: patio del beneficio, la planta, las termas, el pueblo y La Caldera
	var parked: Array[Transform3D] = _barrios.parked.duplicate()
	for item: Array in [["beneficio", Vector3(-28, 0, -18), 0.1], ["beneficio", Vector3(-31.5, 0, -18), 0.05], ["puerto", Vector3(-3, 0, 10.6), 1.57], ["puerto", Vector3(-27, 0, 8.0), 0.2], ["azufrera", Vector3(-16, 0, 4), 0.6]]:
		var p := Volcan.site_frame(item[0]) * (item[1] as Vector3)
		parked.append(Transform3D(Basis(Vector3.UP, item[2]), Vector3(p.x, 0, p.z)))
	var pad := Transform3D(Basis(Vector3.UP, -Volcan.pad_angle), Vector3(Volcan.pad_center.x, 0, Volcan.pad_center.y))
	for x: float in [12.0, 16.0, 20.0]:
		var p := pad * Vector3(x, 0, 25.0)
		parked.append(Transform3D(Basis(Vector3.UP, -Volcan.pad_angle), p))
	for deg: float in [30.0, 33.5, -22.0, -51.0, -142.0, 152.0]:
		var p := Volcan.caldera(deg, Volcan.RONDA_R + 8.0)
		var out := (p - Volcan.VENT).normalized()
		parked.append(Transform3D(Basis(Vector3.UP, atan2(out.x, out.y) + 0.35), Vector3(p.x, 0, p.y)))
	var lined: Array[Node] = []
	for spot in parked:
		var model := CARS[(index * 2 + 1) % CARS.size()]
		en_turno(func() -> void:
			var car := CAR_SCENE.instantiate() as DriveableCar
			car.definition = model
			car.transform = Transform3D(spot.basis, CityGrid.lift(Vector3(spot.origin.x, 0.3, spot.origin.z)))
			world.add_child(car)
			lined.append(car))
		index += 1
	# En la carga normal la ciudad raya todos los cajones al final; aquí ya pasó ese momento
	if _hilo != null:
		en_turno(func() -> void: world.call("_mark_parking", lined))
	# Gente: plaza y banqueta del pueblo, La Caldera, termas y beneficio
	var walks: Array[PackedVector2Array] = _barrios.walks.duplicate()
	for item: Array in [["puerto", [Vector3(-31, 0, 7), Vector3(20, 0, 9), Vector3(28, 0, -8), Vector3(-1, 0, -9)]], ["termas", [Vector3(-13, 0, -14), Vector3(13, 0, -12), Vector3(14, 0, 12), Vector3(-13, 0, 10)]], ["beneficio", [Vector3(13.5, 0, -19), Vector3(13.5, 0, 18)]]]:
		var path := PackedVector2Array()
		for q: Vector3 in item[1]:
			var p := Volcan.site_frame(item[0]) * q
			path.append(Vector2(p.x, p.z))
		walks.append(path)
	for tramo: Vector2 in [Vector2(14, 52), Vector2(53, 104), Vector2(105, 154), Vector2(-61, -37), Vector2(-155, -137)]:
		var foot := PackedVector2Array()
		for deg in range(int(tramo.x), int(tramo.y), 4):
			foot.append(Volcan.caldera(deg, 131.3))
		for j in range(foot.size() - 2, 0, -1):
			foot.append(foot[j])
		walks.append(foot)
	var garden := PackedVector2Array()
	for deg in range(0, 360, 12):
		garden.append(Volcan.caldera(deg, 48.0))
	var outer := PackedVector2Array()
	for deg in range(-40, -11, 4):
		outer.append(Volcan.caldera(deg, 125.5))
	for j in range(outer.size() - 2, 0, -1):
		outer.append(outer[j])
	walks.append_array([garden, outer])
	# La calle de adentro, entre las torres de la ronda y las del centro
	var inner := PackedVector2Array()
	for deg in range(0, 360, 6):
		inner.append(Volcan.caldera(deg, 86.0))
	inner.append(inner[0])
	walks.append_array([inner, inner])
	# La Caleta: malecón y calle de arriba
	for road: PackedVector2Array in [Volcan.caleta_baja, Volcan.caleta_alta]:
		for lado: float in [-1.0, 1.0]:
			var acera := PackedVector2Array()
			for item: Array in Sur.recorrer(road, 9.0, 0.14, 0.86):
				acera.append((item[0] as Vector2) + (item[1] as Vector2).orthogonal() * lado * 7.0)
			for j in range(acera.size() - 2, 0, -1):
				acera.append(acera[j])
			walks.append(acera)
	var street := PackedVector2Array()
	for i in range(-18, 6, 2):
		street.append(_beside(i, 1.0, 8.6)[0])
	walks.append(street)
	var outfit := 5
	for walk in walks:
		var route := PackedVector3Array()
		for p in walk:
			route.append(Vector3(p.x, CityGrid.ground_y(p.x, p.y) + 0.15, p.y))
		# Un paseo abierto se camina de ida y vuelta
		if walk[0].distance_to(walk[-1]) > 60.0 and walk.size() > 4:
			for i in range(walk.size() - 2, 0, -1):
				route.append(route[i])
		_vecinos(world, route, outfit, 3, false)
		outfit += 3
	for ruta in _paseos_altos:
		_vecinos(world, ruta, outfit, 2, true)
		outfit += 2


func _vecinos(world: Node, ruta: PackedVector3Array, traje: int, cantidad: int, terraza: bool) -> void:
	for k in cantidad:
		en_turno(func() -> void:
			var person := Pedestrian.new()
			person.route = ruta
			person.outfit = traje + k
			person.start_segment = (k * ruta.size()) / cantidad
			person.start_fraction = 0.2 + 0.25 * k
			person.raised_walkway = terraza
			world.add_child(person))


func _process(delta: float) -> void:
	if _hilo != null:
		_atender_turnos()
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	for item: Array in _rotors:
		var node: MeshInstance3D = item[0]
		if camera.global_position.distance_squared_to(node.global_position) < 1690000.0:
			node.rotate_object_local(item[1], float(item[2]) * delta)


## Caer en la poza de lava quema: el coche no aguanta y a pie tampoco se sale
func _physics_process(delta: float) -> void:
	_check -= delta
	if _check > 0.0:
		return
	_check = 0.2
	for node in get_tree().get_nodes_in_group("driveable_cars"):
		var car := node as DriveableCar
		if car != null and not car.is_destroyed and _burning(car.global_position):
			car.apply_damage(car.max_health * 0.5, false)
	if _player == null and get_tree().current_scene != null:
		_player = get_tree().current_scene.find_child("Player", true, false) as Node3D
	if _player != null and _player.has_method("apply_damage") and _burning(_player.global_position):
		_player.apply_damage(45.0)


func _burning(p: Vector3) -> bool:
	var at := Vector2(p.x, p.z)
	if Volcan.rio_distancia(at) < Volcan.RIO_HALF + 0.8 and p.y < CityGrid.ground_y(p.x, p.z) + 1.9 and StreetPlan.street_distance(at) > 10.4:
		return true
	return Vector2(p.x, p.z).distance_squared_to(Volcan.VENT) < Volcan.POZA_R * Volcan.POZA_R and p.y < Volcan.caldera_y() - 3.6
