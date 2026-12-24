extends Node3D

## Elevador de coches de la presa, uno en cada punta: sube 226 m del patio de la Carretera de la Presa a la
## calle de la corona. Se entra manejando (o a pie) del lado de la ciudad, se cierran las barreras, sube solo
## y se sale de frente, sobre el puente. La torre es de tools/build_presa.py; aquí van la cabina y las barreras.
## Coordenadas del nodo: x a lo largo de la presa, y la cota del juego, z hacia la ciudad.

const RADIO := 574.5
const MEDIO := Vector2(4.95, 8.6)
const ALTO := 5.4
## Vacía va más rápido, para que ya esté ahí cuando llegas
const VACIA := 9.0
const LEJOS := 420.0
const BARRERA := 1.35

enum Fase { QUIETA, CIERRA, VIAJA, ABRE }

## muralla_elevador.gd los cambia por los suyos
var abajo := Presa.CAMINO + 0.03
var arriba := Presa.CORONA + 0.01
var viaje := 15.0
var lado := 1.0
var _cabina := StaticBody3D.new()
var _fase := Fase.QUIETA
var _reloj := 0.0
var _espera := 0.0
var _arriba := false
var _dura := viaje
var _desde := abajo
var _hasta := abajo
## Ya se usó y falta que salga el jugador para volver a moverse sola
var _usada := false
## Toma por fuera de la torre mientras viaja el jugador, con las caídas de agua atrás
var _toma := Camera3D.new()
var _camara: FollowCameraRig
var _jugador: PlayerController
## Barreras: [nodo, choque, altura cerrada, está cerrada]. Las dos de la cabina, la del patio y la del puente
var _barreras: Array[Array] = []


func build(hacia: float) -> void:
	lado = hacia
	var centro := Presa.polar(lado * Presa.ANGULO_ELEVADOR, RADIO)
	var fuera := (Presa.polar(lado * Presa.ANGULO_ELEVADOR, RADIO - 1.0) - centro).normalized()
	armar(Transform3D(Basis(Vector3(fuera.y, 0.0, -fuera.x), Vector3.UP, Vector3(fuera.x, 0.0, fuera.y)), Vector3(centro.x, 0.0, centro.y)))


func armar(sitio: Transform3D) -> void:
	process_physics_priority = -20
	transform = sitio
	_hacer_cabina()
	_barrera(_cabina, MEDIO.y - 0.25, 0.0, MEDIO.x * 2.0 - 0.5)
	_barrera(_cabina, -MEDIO.y + 0.25, 0.0, MEDIO.x * 2.0 - 0.5)
	_barrera(self, 11.4, abajo, 10.4)
	_barrera(self, -11.0, arriba, 10.2)
	_letreros()
	_toma.fov = 62.0
	_toma.far = 5000.0
	add_child(_toma)
	_colocar(abajo)
	_acomodar(1.0)


func _hacer_cabina() -> void:
	add_child(_cabina)
	var g := GeoBatch.new()
	var cobre := g.material(Color("b4623a"), 0.45, 0.5)
	var blanco := g.material(Color("ebe8e1"))
	var piso := g.material(Color("5b6063"), 0.8, 0.3)
	var luz := g.material(Color("ffdfae"), 0.4, 0.0, 1.5)
	var pon := func(p: Vector3, size: Vector3, tono: String) -> void:
		g.box(size, Transform3D(Basis.IDENTITY, p), tono)
	pon.call(Vector3(0, -0.2, 0), Vector3(MEDIO.x * 2.0, 0.4, MEDIO.y * 2.0), piso)
	pon.call(Vector3(0, -0.6, 0), Vector3(MEDIO.x * 2.0 - 0.8, 0.5, MEDIO.y * 2.0 - 0.8), cobre)
	pon.call(Vector3(0, ALTO + 0.2, 0), Vector3(MEDIO.x * 2.0 + 0.1, 0.4, MEDIO.y * 2.0), cobre)
	pon.call(Vector3(0, ALTO + 0.55, 0), Vector3(MEDIO.x * 1.4, 0.4, MEDIO.y * 1.5), blanco)
	for x: float in [-1.0, 1.0]:
		# Raya amarilla en la orilla del piso, zócalo, pasamanos y postes
		pon.call(Vector3(x * (MEDIO.x - 0.75), 0.004, 0), Vector3(0.18, 0.01, MEDIO.y * 2.0 - 0.6), g.material(Color("e0ae2c")))
		pon.call(Vector3(x * (MEDIO.x - 0.15), 0.35, 0), Vector3(0.3, 0.7, MEDIO.y * 2.0), blanco)
		pon.call(Vector3(x * (MEDIO.x - 0.2), 1.15, 0), Vector3(0.14, 0.12, MEDIO.y * 2.0), cobre)
		for k in 6:
			pon.call(Vector3(x * (MEDIO.x - 0.15), ALTO * 0.5, lerpf(-MEDIO.y + 0.15, MEDIO.y - 0.15, k / 5.0)), Vector3(0.28, ALTO, 0.28), cobre)
		pon.call(Vector3(x * 2.4, ALTO - 0.04, 0), Vector3(0.3, 0.08, MEDIO.y * 1.7), luz)
	g.commit(_cabina, 900.0, true).set_meta("movil", true)
	var vidrio := StandardMaterial3D.new()
	vidrio.albedo_color = Color(0.62, 0.82, 0.84, 0.2)
	vidrio.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vidrio.roughness = 0.08
	vidrio.cull_mode = BaseMaterial3D.CULL_DISABLED
	for x: float in [-1.0, 1.0]:
		var hoja := MeshInstance3D.new()
		var plano := BoxMesh.new()
		plano.size = Vector3(0.05, ALTO - 0.7, MEDIO.y * 2.0 - 0.3)
		hoja.mesh = plano
		hoja.material_override = vidrio
		hoja.position = Vector3(x * (MEDIO.x - 0.12), 0.7 + plano.size.y * 0.5, 0)
		hoja.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hoja.visibility_range_end = 400.0
		hoja.set_meta("movil", true)
		_cabina.add_child(hoja)
	_choque(_cabina, Vector3(0, -0.5, 0), Vector3(MEDIO.x * 2.0, 1.0, MEDIO.y * 2.0))
	# Las paredes no estorban a la cámara (capa 3): detienen coches y gente, pero deja ver hacia adentro
	var paredes := StaticBody3D.new()
	paredes.collision_layer = 4
	_cabina.add_child(paredes)
	for x: float in [-1.0, 1.0]:
		_choque(paredes, Vector3(x * (MEDIO.x - 0.1), ALTO * 0.5, 0), Vector3(0.4, ALTO, MEDIO.y * 2.0))


func _choque(cuerpo: Node3D, p: Vector3, size: Vector3) -> CollisionShape3D:
	var caja := BoxShape3D.new()
	caja.size = size
	var forma := CollisionShape3D.new()
	forma.shape = caja
	forma.position = p
	cuerpo.add_child(forma)
	return forma


## Barrera de cobre y blanco que sale del piso
func _barrera(padre: Node3D, z: float, y: float, ancho: float) -> void:
	var nodo := Node3D.new()
	nodo.position = Vector3(0, y, z)
	padre.add_child(nodo)
	var g := GeoBatch.new()
	var n := 8
	for alto: float in [0.55, 1.1]:
		for k in n:
			g.box(Vector3(ancho / n, 0.2, 0.12), Transform3D(Basis.IDENTITY, Vector3(ancho * ((k + 0.5) / n - 0.5), alto, 0)), g.material(Color("d7422c") if k % 2 else Color("f5f0e2")))
	for x: float in [-0.46, -0.15, 0.15, 0.46]:
		g.box(Vector3(0.12, 1.2, 0.16), Transform3D(Basis.IDENTITY, Vector3(ancho * x, 0.6, 0)), g.material(Color("34373a")))
	g.commit(nodo, 260.0, false).set_meta("movil", true)
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = 4
	cuerpo.position = nodo.position
	padre.add_child(cuerpo)
	_barreras.append([nodo, _choque(cuerpo, Vector3(0, 1.5, 0), Vector3(ancho, 3.0, 0.3)), y, true])


func _letreros() -> void:
	var g := GeoBatch.new()
	var tinta := g.material(Color("f3ead6"), 0.5, 0.0, 0.9)
	for cara: Array in [[12.0, abajo + 9.6, 0.0, "ELEVADOR"], [-11.6, arriba + 7.0, PI, "ELEVADOR"]]:
		var base := Transform3D(Basis(Vector3.UP, cara[2]), Vector3(0, cara[1], cara[0]))
		g.box(Vector3(11.4, 2.0, 0.3), base, g.material(Color("244a47")))
		g.box(Vector3(11.8, 0.16, 0.4), base.translated_local(Vector3(0, 1.05, 0)), g.material(Color("b4623a"), 0.45, 0.5))
		g.box(Vector3(11.8, 0.16, 0.4), base.translated_local(Vector3(0, -1.05, 0)), g.material(Color("b4623a"), 0.45, 0.5))
		g.text(cara[3], 1.7, 0.05, base.translated_local(Vector3(0, 0, 0.18)), tinta)
		for x: float in [-4.6, 4.6]:
			g.box(Vector3(0.3, 0.3, 1.8), base.translated_local(Vector3(x, 0, -1.0)), g.material(Color("34373a")))
	g.commit(self, 700.0, false).set_meta("movil", true)


func _colocar(y: float) -> void:
	_cabina.position.y = y
	# Sin esto el choque del piso se queda un cuadro atrás y el coche se hunde al subir
	_cabina.force_update_transform()
	for hijo in _cabina.get_children():
		if hijo is StaticBody3D:
			(hijo as StaticBody3D).force_update_transform()
	_toma.position = Vector3(lado * 23.0, y + 6.5, 27.0)
	_toma.basis = Basis.looking_at(Vector3(0.0, y + 2.4, 0.0) - _toma.position)
	_anotar(y)


## Deja dicho a qué altura va el piso de la cabina
func _anotar(y: float) -> void:
	Presa.cabinas[0 if lado < 0.0 else 1] = y


## Sube o baja cada barrera: solo está abierto el lado por donde se puede pasar
func _acomodar(paso: float) -> bool:
	var quieta := _fase == Fase.QUIETA or _fase == Fase.ABRE
	var abiertas := [quieta and not _arriba, quieta and _arriba, quieta and not _arriba, quieta and _arriba]
	var listas := true
	for i in _barreras.size():
		var barrera := _barreras[i]
		var nodo: Node3D = barrera[0]
		var meta: float = float(barrera[2]) - (BARRERA if abiertas[i] else 0.0)
		nodo.position.y = move_toward(nodo.position.y, meta, paso)
		if barrera[3] == abiertas[i]:
			barrera[3] = not abiertas[i]
			(barrera[1] as CollisionShape3D).disabled = abiertas[i]
		listas = listas and is_equal_approx(nodo.position.y, meta)
	return listas


## Lo que va dentro de la cabina
func _pasajeros() -> Array[Node3D]:
	var out: Array[Node3D] = []
	var todos := get_tree().get_nodes_in_group("driveable_cars") + get_tree().get_nodes_in_group("pedestrians")
	if is_instance_valid(_jugador) and _jugador.collision_layer != 0:
		todos.append(_jugador)
	for nodo: Node in todos:
		var cuerpo := nodo as Node3D
		if cuerpo == null or not cuerpo.is_inside_tree():
			continue
		var p := to_local(cuerpo.global_position)
		if absf(p.x) < MEDIO.x and absf(p.z) < MEDIO.y and p.y > _cabina.position.y - 1.0 and p.y < _cabina.position.y + ALTO:
			out.append(cuerpo)
	return out


## El jugador ya está bien adentro: a pie, o con el coche parado y la cola librando la barrera de entrada. La
## de enfrente está cerrada, así que hacia allá no puede pasarse
func _listo(quienes: Array[Node3D]) -> bool:
	for cuerpo in quienes:
		var z := to_local(cuerpo.global_position).z * (-1.0 if _arriba else 1.0)
		if cuerpo == _jugador and z < MEDIO.y - 1.4:
			return true
		var coche := cuerpo as DriveableCar
		if coche != null and coche.is_player_driven and coche.ground_speed < 1.2 and z < MEDIO.y - 0.7 - coche.definition.collision_size.z * 0.5:
			return true
	return false


func _del_jugador(quienes: Array[Node3D]) -> bool:
	return quienes.any(func(c: Node3D) -> bool: return c == _jugador or c is DriveableCar and (c as DriveableCar).is_player_driven)


func _physics_process(delta: float) -> void:
	var vista := get_viewport().get_camera_3d()
	if vista == null:
		return
	var lejos := vista.global_position
	if _fase == Fase.QUIETA and Vector2(lejos.x - global_position.x, lejos.z - global_position.z).length() > LEJOS:
		return
	if not is_instance_valid(_jugador):
		_jugador = get_tree().root.find_child("Player", true, false) as PlayerController
		_camara = get_tree().root.find_child("CameraRig", true, false) as FollowCameraRig
	match _fase:
		Fase.QUIETA:
			_acomodar(delta * 2.2)
			var dentro := _pasajeros()
			if _del_jugador(dentro):
				_espera = _espera + delta if _listo(dentro) and not _usada else 0.0
				if _espera > 0.7:
					_salir(viaje)
				return
			_usada = false
			_espera = 0.0
			# Va por el jugador a la calle donde anda
			if dentro.is_empty() and (lejos.y > (abajo + arriba) * 0.5) != _arriba:
				_salir(VACIA)
		Fase.CIERRA:
			if _acomodar(delta * 2.2):
				_fase = Fase.VIAJA
				_reloj = 0.0
				if _dura == viaje and _camara != null and vista == _camara.camera:
					_toma.reset_physics_interpolation()
					_toma.make_current()
		Fase.VIAJA:
			_reloj = minf(_reloj + delta, _dura)
			var t := _reloj / _dura
			var y := lerpf(_desde, _hasta, t * t * t * (t * (t * 6.0 - 15.0) + 10.0))
			var sube := y - _cabina.position.y
			var dentro := _pasajeros()
			_colocar(y)
			for cuerpo in dentro:
				cuerpo.global_position.y += sube
			# Mover la cámara, o ya casi llegar, regresa a la vista de siempre
			if _toma.current and (_reloj > _dura - 1.6 or Input.is_action_just_pressed("camera_look") or Input.is_action_just_pressed("camera_mode")):
				_camara.camera.make_current()
			if _reloj >= _dura:
				_arriba = _hasta > _desde
				_fase = Fase.ABRE
		Fase.ABRE:
			if _acomodar(delta * 2.2):
				_fase = Fase.QUIETA


func _salir(segundos: float) -> void:
	_fase = Fase.CIERRA
	_dura = segundos
	_usada = segundos == viaje
	_espera = 0.0
	_desde = _cabina.position.y
	_hasta = abajo if _arriba else arriba
