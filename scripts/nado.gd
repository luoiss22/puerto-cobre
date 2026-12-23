extends Node3D

## Nado del jugador en el mar, el lago, la poza y el río. player.gd le cede el movimiento mientras el
## agua lo cubre: flota y nada de pecho, Z pasa a crol, V se sumerge, Espacio sube o trepa a un muelle.
## Saltar con vuelo desde un muelle o una peña es un clavado. Nadar no cansa. El aire solo se gasta si
## segundos_aire es mayor que 0; sin aire baja la vida. Lo que se ve y se oye del agua está en nado_agua.gd
## y las escaleras de la presa, en nado_escalera.gd.

const Controles := preload("res://scripts/controles.gd")
## De los pies a la superficie: flotando, para empezar a nadar y para volver a caminar
const FLOTA := 1.42
const ENTRA := 1.3
const SALE := 1.08
const HONDO := 7.0
## Metros por segundo que sube o baja con Espacio y V
const VERTICAL := 4.2
## Lo más alto que alcanza a trepar desde el agua
const TREPA := 2.5
## El cuerpo se inclina sobre la cadera, no sobre los pies
const CADERA := Vector3(0, 0.83, 0)

var activo := false
var buceando := false
var aire := 1.0
var nivel := -INF

var _p: PlayerController
var _ahogo := 0.0
## Últimos lugares donde estuvo de pie en seco, y dónde entró al agua: ahí lo regresa la lancha
var _pisadas: Array[Vector3] = []
var _entrada := Vector3.INF
var _piso_seco := true
var _trepa := -1.0
var _desde := Vector3.ZERO
var _hasta := Vector3.ZERO
var _empuja := 0.0
## Segundos topando con una pared sin poder salir; game.gd ofrece la lancha
var contra_pared := 0.0
var _inclina := 0.0
var _brazada := 0.0
## Lo que sube o baja el cuerpo para que la cabeza quede fuera del agua
var _alto := 0.0
var _ladeo := 0.0
var _ciclo := 0.0
## Mientras dura, el clavado sigue de largo bajo el agua
var _impulso := 0.0
var _reposo := 0.0
var clavado := false
## Bajó a propósito, con V. Tras una caída o un clavado se sube solo
var _quiere_bajar := false
## Cuánto frena el agua al caminar por la orilla: 1 en seco
var vadeo := 1.0
var _agua := preload("res://scripts/nado_agua.gd").new()
var escalera := preload("res://scripts/nado_escalera.gd").new()


func preparar(player: PlayerController) -> void:
	_p = player
	name = "Nado"
	# Después de la cámara, para que la vista de abajo no llegue un cuadro tarde
	process_priority = 100
	_p.add_child(self)
	add_child(_agua)


func reiniciar() -> void:
	activo = false
	buceando = false
	aire = 1.0
	_trepa = -1.0
	escalera.activa = false
	contra_pared = 0.0
	vadeo = 1.0
	_impulso = 0.0
	_piso_seco = true
	_enderezar()


## Verdadero mientras el agua manda sobre el cuerpo; player.gd ya no lo mueve en ese cuadro
func paso(delta: float) -> bool:
	if _trepa >= 0.0:
		_subir(delta)
		return true
	if escalera.activa:
		aire = minf(1.0, aire + delta / 3.0)
		_p.recover_stamina(delta)
		if escalera.paso(_p, delta):
			return true
		_salir()
		return false
	var at := _p.global_position
	nivel = Isla.water_y(Vector2(at.x, at.z)) if Isla.enabled else -INF
	var hondo := nivel - at.y
	if not activo:
		aire = minf(1.0, aire + delta / 3.0)
		_vadear(delta, at, hondo)
		if hondo < -0.3 and _p.is_on_floor():
			_piso_seco = true
			if _pisadas.is_empty() or _pisadas[-1].distance_to(at) > 1.5:
				_pisadas.append(at)
				if _pisadas.size() > 8:
					_pisadas.pop_front()
		_prever_clavado(at)
		if _p.is_on_floor() and not _p.controls_locked and not _p.is_dead and _agarrar(_p.camera_rig.movement_direction(Controles.stick()), false, delta):
			return true
		if clavado and hondo > -0.35:
			_entrar()
			_nadar(delta, at)
			return true
		# Muy por debajo del nivel no es agua: es un hueco bajo el lago o alguien que se salió del mapa
		if hondo < ENTRA or hondo > 14.0:
			return false
		_entrar()
	elif _impulso <= 0.0 and hondo < (SALE if _p.is_on_floor() else 0.5):
		_salir()
		return false
	_nadar(delta, at)
	return true


## Empieza a subir por una escalera de la presa
func _agarrar(rumbo: Vector3, sube: bool, delta: float) -> bool:
	if not escalera.agarrar(_p, rumbo, sube, delta):
		return false
	activo = false
	buceando = false
	var giro := _p.visual.rotation.y
	_enderezar()
	_p.visual.rotation.y = giro
	_p._contact.visible = false
	_p.weapons.arm_pose.guardada = true
	return true


func _entrar() -> void:
	activo = true
	# Soltarse de una escalera no cuenta como entrar por otro lado
	if _piso_seco:
		_entrada = _p.global_position
		_piso_seco = false
	buceando = clavado or _p.velocity.y < -9.0
	_impulso = 0.75 if clavado else 0.35 if buceando else 0.0
	vadeo = 1.0
	_quiere_bajar = false
	_p.crouching = false
	_p._knock = Vector3.ZERO
	_p._knock_up = 0.0
	_p._clear_jump()
	_p._bailing = false
	_p._contact.visible = false
	_p.weapons.arm_pose.guardada = true
	# De cabeza se entra limpio; de pie se levanta más agua
	_salpicar(clampf(-_p.velocity.y / 12.0, 0.25, 1.0) * (0.65 if clavado else 1.0))
	clavado = false


func _salir() -> void:
	activo = false
	buceando = false
	_enderezar()
	_p._reset_footsteps()


func _enderezar() -> void:
	clavado = false
	_inclina = 0.0
	_ladeo = 0.0
	_alto = 0.0
	_agua.quieto()
	if _p.weapons != null and _p.weapons.arm_pose != null:
		_p.weapons.arm_pose.guardada = false
	_p.visual.rotation = Vector3(0, _p.visual.rotation.y, 0)
	_p.visual.position = Vector3.ZERO


## En lo bajo el agua frena el paso y deja ondas
func _vadear(delta: float, at: Vector3, hondo: float) -> void:
	vadeo = 1.0
	if hondo < 0.08 or hondo > 2.0 or not _p.is_on_floor():
		return
	vadeo = 1.0 - 0.5 * smoothstep(0.2, 1.2, hondo)
	var avance := Vector2(_p.velocity.x, _p.velocity.z).length()
	_brazada += avance * delta
	if _brazada > 0.75:
		_brazada = 0.0
		var en := Vector3(at.x, nivel, at.z)
		_agua.onda(en, 1.1 + 0.08 * avance, 0.8, 1.3)
		if avance > 3.0:
			_agua.espuma(en, 0.55, 0.8, 1.1)
			Sonidos.chapuzon(_p, 0.07)


## Saltó con vuelo y abajo solo hay agua honda: cae de cabeza
func _prever_clavado(at: Vector3) -> void:
	if _p.is_on_floor() or _p.is_dead or _p._bailing or nivel == -INF:
		if clavado:
			_enderezar()
		return
	if clavado or _p.velocity.y > 1.0 or at.y < nivel + 0.7 or Vector2(_p.velocity.x, _p.velocity.z).length() < 3.0:
		return
	# Adonde va a caer, no donde está
	var cae := (sqrt(maxf(0.0, _p.velocity.y * _p.velocity.y + 36.0 * (at.y - nivel))) + _p.velocity.y) / 18.0
	var en := at + Vector3(_p.velocity.x, 0, _p.velocity.z) * cae
	if Isla.water_y(Vector2(en.x, en.z)) != nivel or CityGrid.ground_y(en.x, en.z) > nivel - 2.6:
		return
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.8, Vector3(en.x, nivel - 2.0, en.z), 1, [_p.get_rid()])
	clavado = _p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## El cuerpo en el aire sigue la caída. player.gd lo llama al final de su cuadro
func posar_clavado(delta: float) -> void:
	var v := _p.velocity
	_inclina = lerpf(_inclina, clampf(atan2(v.y, Vector2(v.x, v.z).length()), -1.25, 0.2), 1.0 - exp(-7.0 * delta))
	_acomodar()


func _acomodar() -> void:
	_p.visual.rotation = Vector3(_inclina, _p.visual.rotation.y, _ladeo)
	_p.visual.position = CADERA - _p.visual.basis * CADERA + Vector3.UP * _alto


func _nadar(delta: float, at: Vector3) -> void:
	var manda := not _p.controls_locked and not _p.is_dead
	var eje := Controles.stick() if manda and not Input.is_action_pressed("camera_look") else Vector2.ZERO
	var rumbo := _p.camera_rig.movement_direction(eje)
	var prisa := manda and Input.is_action_pressed("sprint") and eje.length() > 0.2
	_p.recover_stamina(delta)
	_impulso = maxf(0.0, _impulso - delta)
	# Cada brazada empuja y luego se desliza
	_ciclo = _p.animator.current_animation_position / maxf(0.01, _p.animator.current_animation_length)
	var ritmo := 1.0 + (0.1 * cos(TAU * 2.0 * _ciclo) if prisa else 0.22 * cos(TAU * (_ciclo - 0.3)))
	var paso_nado := Ajustes.num("jugador", "velocidad_nado_rapido" if prisa else "velocidad_nado") * ritmo
	var baja := manda and Input.is_action_pressed("crouch")
	var sube := manda and Input.is_action_pressed("jump")
	var flote := nivel - FLOTA + 0.04 * sin(Time.get_ticks_msec() * 0.0021)
	var vertical := 0.0
	if buceando:
		vertical = VERTICAL * (float(sube) - float(baja))
		if not rumbo.is_zero_approx():
			# Nadando de frente, el cuerpo sigue la mirada hacia abajo o hacia arriba
			# La inclinación normal de la cámara no cuenta: así se avanza parejo sin irse al fondo
			var mira: float = _p.camera_rig.global_rotation.x + 0.15
			mira = signf(mira) * maxf(0.0, absf(mira) - 0.12)
			vertical += sin(mira) * 1.25 * paso_nado * maxf(0.0, -eje.y)
		elif not baja and not sube and Ajustes.num("jugador", "segundos_aire") > 0.0:
			vertical = 1.5
		_quiere_bajar = _quiere_bajar or baja
		if not _quiere_bajar and not sube:
			vertical = 1.8
		if at.y < nivel - HONDO:
			vertical = maxf(vertical, 0.0)
		if _impulso > 0.0:
			vertical = -1.6
			rumbo = Vector3(_p.velocity.x, 0, _p.velocity.z).limit_length(1.0)
		elif at.y > flote - 0.06 and vertical >= 0.0:
			buceando = false
			_salpicar(0.3)
	elif baja:
		buceando = true
		_quiere_bajar = true
		vertical = -VERTICAL
	else:
		vertical = clampf((flote - at.y) * 5.0, -3.0, 3.4)
		# Ya pisa una rampa: se impulsa hacia arriba, porque flotar lo regresaría al agua
		if _p.is_on_floor() and not rumbo.is_zero_approx():
			vertical = 1.8
	if _p.is_dead:
		vertical = clampf((nivel - 0.5 - at.y) * 1.5, -1.0, 1.0)
	var plano := Vector3(_p.velocity.x, 0, _p.velocity.z).move_toward(rumbo * paso_nado, (18.0 if not rumbo.is_zero_approx() else 6.0) * delta)
	_p.velocity = Vector3(plano.x, move_toward(_p.velocity.y, vertical, (17.0 if _impulso > 0.0 else 24.0) * delta), plano.z)
	_p.move_and_slide()
	_respirar(delta)
	var avance := Vector2(plano.x, plano.z).length()
	var gira := 0.0
	if not rumbo.is_zero_approx():
		var antes := _p.visual.rotation.y
		_p.visual.rotation.y = lerp_angle(antes, atan2(-rumbo.x, -rumbo.z), 1.0 - exp(-(5.0 if prisa else 6.0) * delta))
		gira = angle_difference(antes, _p.visual.rotation.y) / delta
	_ladeo = lerpf(_ladeo, clampf(gira * 0.16, -0.55, 0.55) if avance > 1.0 else 0.0, 1.0 - exp(-4.0 * delta))
	var baja_nariz := clampf(atan2(_p.velocity.y, maxf(1.2, avance)), -1.2, 0.9) if buceando else 0.0
	_inclina = lerpf(_inclina, baja_nariz, 1.0 - exp(-(9.0 if _impulso > 0.0 else 5.0) * delta))
	_animar(avance, prisa)
	_asomar(delta, avance, prisa)
	_acomodar()
	_estela(delta, avance, prisa)
	# Trepar: con Espacio, o empujando un momento contra la orilla
	_empuja = _empuja + delta if _p.is_on_wall() and not rumbo.is_zero_approx() else 0.0
	contra_pared = contra_pared + delta if _empuja > 0.0 else maxf(0.0, contra_pared - delta * 0.25)
	if manda and at.y > nivel - 3.0 and _agarrar(rumbo, sube, delta):
		return
	if manda and not buceando and (sube or _empuja > 0.35):
		_buscar_borde(rumbo if not rumbo.is_zero_approx() else -_p.visual.global_basis.z)


func _respirar(delta: float) -> void:
	if _p.global_position.y + 1.62 > nivel - 0.12:
		aire = minf(1.0, aire + delta / 2.5)
		_ahogo = 0.0
		return
	var dura := Ajustes.num("jugador", "segundos_aire")
	if dura <= 0.0:
		aire = 1.0
		return
	aire = maxf(0.0, aire - delta / dura)
	if aire <= 0.0:
		_ahogo -= delta
		if _ahogo <= 0.0:
			_ahogo = 0.6
			_p.apply_damage(28.0)


func _animar(avance: float, prisa: bool) -> void:
	if _p.is_dead:
		_p._play_animation("Death", 0.4)
		return
	if avance > 0.5 or (buceando and absf(_p.velocity.y) > 1.0):
		if _impulso > 0.0 or (buceando and prisa):
			_p._play_animation("Arrow", 0.25)
			_p.animator.speed_scale = 1.5 if prisa else 1.0
		elif prisa:
			_p._play_animation("Crawl", 0.35)
			_p.animator.speed_scale = clampf(avance / Ajustes.num("jugador", "velocidad_nado_rapido"), 0.7, 1.1) * 1.25
		else:
			_p._play_animation("Swim", 0.35)
			_p.animator.speed_scale = 1.2
	else:
		_p._play_animation("SwimIdle", 0.35)
		_p.animator.speed_scale = 1.0


## Los clips de nado dejan el cuerpo a otra altura: se acomoda para que la cabeza salga del agua
func _asomar(delta: float, avance: float, prisa: bool) -> void:
	var meta := 0.0
	if not buceando and _p.weapons.arm_pose != null:
		var y := _hueso("Head").y
		var fuera := 0.14 if avance <= 0.5 else 0.06 if prisa else 0.1
		meta = clampf(_alto + nivel + fuera - y, -0.6, 1.6)
	_alto = lerpf(_alto, meta, 1.0 - exp(-(2.0 if buceando else 12.0 if meta < _alto else 5.0) * delta))


func _hueso(cual: String) -> Vector3:
	var huesos: Skeleton3D = _p.weapons.arm_pose.get_skeleton()
	var b := huesos.find_bone(cual)
	return (huesos.global_transform * huesos.get_bone_global_pose(b)).origin if b >= 0 else _p.global_position


func _a_flote(p: Vector3) -> Vector3:
	return Vector3(p.x, nivel, p.z)


func _estela(delta: float, avance: float, prisa: bool) -> void:
	var pies := _hueso("Foot.L").lerp(_hueso("Foot.R"), 0.5)
	_agua.sigue(_hueso("Head"), pies, nivel, buceando, prisa and avance > 2.0)
	if buceando:
		return
	if avance < 1.0:
		# Flotando mueve el agua a su alrededor
		_reposo -= delta
		if _reposo <= 0.0:
			_reposo = randf_range(0.9, 1.4)
			_agua.onda(_a_flote(_p.global_position), 1.7, 0.7, 2.2)
		return
	# Una mano entra al agua en cada media vuelta del crol; en el nado de pecho, un empujón por vuelta
	var ahora := _p.animator.current_animation_position / maxf(0.01, _p.animator.current_animation_length)
	var golpe := fposmod(ahora * 2.0, 1.0) < fposmod(_ciclo * 2.0, 1.0) if prisa else ahora < _ciclo
	if golpe:
		var mano := _a_flote(_hueso(("Palm.L" if ahora < 0.5 else "Palm.R") if prisa else "Head"))
		_agua.onda(mano, 1.5 if prisa else 2.0, 1.0, 1.6)
		if prisa:
			_agua.espuma(mano, 0.42, 1.0, 1.1)
		Sonidos.chapuzon(_p, 0.2 if prisa else 0.1)
	_brazada += avance * delta
	# Más separada al ir rápido: caben las mismas ondas
	if _brazada > maxf(0.55, avance * 0.1):
		_brazada = 0.0
		_agua.espuma(_a_flote(pies), 0.75 if prisa else 0.42, 1.0 if prisa else 0.55, 3.0 if prisa else 1.6)
		_agua.onda(_a_flote(_p.global_position), 2.6 if prisa else 1.7, 0.45, 2.2)


func _salpicar(fuerza: float) -> void:
	Sonidos.chapuzon(_p, fuerza)
	_agua.chapuzon(_a_flote(_p.global_position), fuerza)


## El pie de la escalera más cercana, si nada en el lago o en la poza de la presa. Vector3.INF si no hay
func salida() -> Vector3:
	return escalera.Salidas.cercana(_p.global_position, nivel)


## Adónde lleva la lancha: a donde estaba parado antes de entrar al agua. Si llegó en coche o en
## helicóptero, a la orilla o al final de la escalera más cercana a donde cayó. Vector3.INF si no hay
func regreso(de_pie: Callable) -> Vector3:
	# La última pisada puede ser el mero filo: primero la anterior
	var orden := _pisadas.duplicate()
	orden.reverse()
	if orden.size() > 1:
		orden.append(orden.pop_front())
	for q: Vector3 in orden:
		if Vector2(q.x - _entrada.x, q.z - _entrada.z).length() < 160.0 and _sigue_libre(q):
			return q + Vector3.UP * 0.1
	var en := _entrada if _entrada != Vector3.INF else _p.global_position
	var cerca := _orilla(en, de_pie)
	for r: PackedVector3Array in escalera.Salidas.recorridos:
		var arriba := r[-1]
		if absf(r[0].y - nivel) < 4.0 and arriba.distance_to(en) < cerca.distance_to(en):
			var spot: Variant = de_pie.call(arriba)
			if spot != null:
				cerca = spot
	return cerca


## Ya estuvo de pie ahí, aunque sea una ladera: basta con que siga habiendo piso y nada lo ocupe
func _sigue_libre(q: Vector3) -> bool:
	var space := _p.get_world_3d().direct_space_state
	if space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.9, q + Vector3.DOWN * 0.6, 1)).is_empty():
		return false
	return space.intersect_shape(_cuerpo_en(q + Vector3.UP * 0.2), 1).is_empty()


func _cuerpo_en(spot: Vector3) -> PhysicsShapeQueryParameters3D:
	var cabe := PhysicsShapeQueryParameters3D.new()
	cabe.shape = _p.body_shape.shape
	cabe.collision_mask = 3
	cabe.exclude = [_p.get_rid()]
	cabe.transform = Transform3D(Basis.IDENTITY, spot + _p.body_shape.position)
	return cabe


func _orilla(en: Vector3, de_pie: Callable) -> Vector3:
	var at := Vector2(en.x, en.z)
	for r in range(12, 1500 if nivel != Presa.LAGO else 420, 14):
		var pasos := clampi(int(TAU * r / 16.0), 12, 72)
		for a in pasos:
			var q := at + Vector2.from_angle(TAU * a / pasos) * r
			var y := CityGrid.ground_y(q.x, q.y)
			if y < nivel + 0.25 or y > nivel + 1.8 or Isla.water_y(q) > y or CityTerrain.normal_at(q.x, q.y).y < 0.9:
				continue
			# Tierra que sigue subiendo suave hacia adentro, no el pie de un acantilado
			var adentro := (q - at).normalized() * 14.0
			var dentro := CityGrid.ground_y(q.x + adentro.x, q.y + adentro.y)
			if dentro < y - 0.5 or dentro > y + 5.0:
				continue
			var spot: Variant = de_pie.call(Vector3(q.x, y, q.y))
			if spot != null:
				return spot
	# El lago está entre peñas: ahí la lancha deja en la explanada de la corona de la presa
	if nivel == Presa.LAGO:
		for k in range(1, 12):
			for radio: float in [0.5, 0.3, 0.7]:
				var q := Presa.polar(lerpf(Presa.ANGULO_CORONA, Presa.PLAZA, k / 12.0), lerpf(Presa.R_PLAZA.x, Presa.R_PLAZA.y, radio))
				var spot: Variant = de_pie.call(Vector3(q.x, Presa.CORONA, q.y))
				if spot != null:
					return spot
	return Vector3.INF


## Un muelle, una barda baja o una roca frente a él: si cabe de pie arriba, se sube
func _buscar_borde(frente: Vector3) -> void:
	frente.y = 0.0
	frente = frente.normalized()
	var space := _p.get_world_3d().direct_space_state
	for lejos: float in [0.75, 1.15, 1.6]:
		var p := _p.global_position + frente * lejos
		var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, nivel + TREPA + 0.1, p.z), Vector3(p.x, nivel - 0.7, p.z), 1)
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
			continue
		var spot: Vector3 = (hit["position"] as Vector3) + Vector3.UP * 0.05
		if not space.intersect_shape(_cuerpo_en(spot), 1).is_empty():
			continue
		_desde = _p.global_position
		_hasta = spot
		_trepa = 0.0
		_p.velocity = Vector3.ZERO
		_p.visual.rotation = Vector3(0, atan2(-frente.x, -frente.z), 0)
		_p.visual.position = Vector3.UP * _alto
		_agua.quieto()
		_salpicar(0.3)
		return


func _subir(delta: float) -> void:
	var tarda := 0.45 + 0.16 * maxf(0.0, _hasta.y - _desde.y)
	_trepa = minf(1.0, _trepa + delta / tarda)
	# Primero hacia arriba, luego hacia adentro
	var alto := smoothstep(0.0, 0.7, _trepa)
	var dentro := smoothstep(0.45, 1.0, _trepa)
	_p.visual.position.y = lerpf(_p.visual.position.y, 0.0, dentro)
	_p.global_position = Vector3(lerpf(_desde.x, _hasta.x, dentro), lerpf(_desde.y, _hasta.y, alto), lerpf(_desde.z, _hasta.z, dentro))
	_p._play_animation("Jump" if _trepa < 0.55 else "Crouch", 0.15)
	_p.animator.speed_scale = 1.0
	if _trepa >= 1.0:
		_trepa = -1.0
		_salir()
		_p.velocity = Vector3.ZERO


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	_agua.mira(camera, nivel, activo or clavado, delta)
