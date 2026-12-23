extends Node3D

## Nado del jugador en el mar, el lago, la poza y el río. player.gd le cede el movimiento mientras el
## agua lo cubre: flota y nada, Z acelera, V se sumerge, Espacio sube o trepa a un muelle. Bajo el agua
## se gasta el aire; sin aire baja la vida.

const Controles := preload("res://scripts/controles.gd")
## De los pies a la superficie: flotando, para empezar a nadar y para volver a caminar
const FLOTA := 1.42
const ENTRA := 1.3
const SALE := 1.08
const HONDO := 7.0
const LENTO := 2.7
const RAPIDO := 4.8
## Lo más alto que alcanza a trepar desde el agua
const TREPA := 2.5

var activo := false
var buceando := false
var aire := 1.0
var nivel := -INF

var _p: PlayerController
var _ahogo := 0.0
var _trepa := -1.0
var _desde := Vector3.ZERO
var _hasta := Vector3.ZERO
var _empuja := 0.0
## Segundos topando con una pared sin poder salir; game.gd ofrece la lancha
var contra_pared := 0.0
var _inclina := 0.0
var _brazada := 0.0
var _espuma: CPUParticles3D
var _velo: ColorRect


func preparar(player: PlayerController) -> void:
	_p = player
	name = "Nado"
	_p.add_child(self)
	_espuma = CPUParticles3D.new()
	_espuma.emitting = false
	_espuma.top_level = true
	_espuma.amount = 60
	_espuma.lifetime = 0.7
	_espuma.direction = Vector3.UP
	_espuma.spread = 62.0
	_espuma.initial_velocity_min = 0.5
	_espuma.initial_velocity_max = 1.5
	_espuma.gravity = Vector3(0, -5.0, 0)
	_espuma.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_espuma.emission_sphere_radius = 0.42
	_espuma.scale_amount_min = 0.4
	_espuma.scale_amount_max = 1.0
	_espuma.mesh = _gota()
	add_child(_espuma)
	var capa := CanvasLayer.new()
	capa.layer = 1
	add_child(capa)
	_velo = ColorRect.new()
	_velo.color = Color(0.02, 0.27, 0.34, 0.62)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.hide()
	capa.add_child(_velo)


func reiniciar() -> void:
	activo = false
	buceando = false
	aire = 1.0
	_trepa = -1.0
	contra_pared = 0.0
	_inclina = 0.0
	if _espuma != null:
		_espuma.emitting = false


## Verdadero mientras el agua manda sobre el cuerpo; player.gd ya no lo mueve en ese cuadro
func paso(delta: float) -> bool:
	if _trepa >= 0.0:
		_subir(delta)
		return true
	var at := _p.global_position
	nivel = Isla.water_y(Vector2(at.x, at.z)) if Isla.enabled else -INF
	var hondo := nivel - at.y
	if not activo:
		aire = minf(1.0, aire + delta / 3.0)
		# Muy por debajo del nivel no es agua: es un hueco bajo el lago o alguien que se salió del mapa
		if hondo < ENTRA or hondo > 14.0:
			return false
		_entrar()
	elif hondo < (SALE if _p.is_on_floor() else 0.5):
		_salir()
		return false
	_nadar(delta, at)
	return true


func _entrar() -> void:
	activo = true
	buceando = _p.velocity.y < -9.0
	_p.crouching = false
	_p._knock = Vector3.ZERO
	_p._knock_up = 0.0
	_p._clear_jump()
	_p._bailing = false
	_p._contact.visible = false
	_salpicar(clampf(-_p.velocity.y / 12.0, 0.25, 1.0))


func _salir() -> void:
	activo = false
	buceando = false
	_inclina = 0.0
	_espuma.emitting = false
	_p.visual.rotation.x = 0.0
	_p.visual.position.y = 0.0
	_p._reset_footsteps()


func _nadar(delta: float, at: Vector3) -> void:
	var manda := not _p.controls_locked and not _p.is_dead
	var eje := Controles.stick() if manda and not Input.is_action_pressed("camera_look") else Vector2.ZERO
	var rumbo := _p.camera_rig.movement_direction(eje)
	var prisa := manda and Input.is_action_pressed("sprint") and not _p.exhausted and eje.length() > 0.2
	if prisa:
		_p.stamina = maxf(0.0, _p.stamina - delta / 16.0)
		_p.exhausted = _p.stamina <= 0.0
	else:
		_p.recover_stamina(delta)
	var paso_nado := (RAPIDO if prisa else LENTO) * (0.85 if buceando else 1.0)
	var baja := manda and Input.is_action_pressed("crouch")
	var sube := manda and Input.is_action_pressed("jump")
	var flote := nivel - FLOTA + 0.04 * sin(Time.get_ticks_msec() * 0.0021)
	var vertical := 0.0
	if buceando:
		vertical = 2.4 * (float(sube) - float(baja))
		if not rumbo.is_zero_approx():
			# Nadando de frente, el cuerpo sigue la mirada hacia abajo o hacia arriba
			vertical += sin(_p.camera_rig.global_rotation.x) * paso_nado * maxf(0.0, -eje.y)
		elif not baja and not sube:
			vertical = 0.9
		if at.y < nivel - HONDO:
			vertical = maxf(vertical, 0.0)
		if at.y > flote - 0.06 and vertical >= 0.0:
			buceando = false
			_salpicar(0.3)
	elif baja:
		buceando = true
		vertical = -2.4
	else:
		vertical = clampf((flote - at.y) * 5.0, -3.0, 3.4)
	if _p.is_dead:
		vertical = clampf((nivel - 0.5 - at.y) * 1.5, -1.0, 1.0)
	var plano := Vector3(_p.velocity.x, 0, _p.velocity.z).move_toward(rumbo * paso_nado, (9.0 if not rumbo.is_zero_approx() else 4.0) * delta)
	_p.velocity = Vector3(plano.x, move_toward(_p.velocity.y, vertical, 24.0 * delta), plano.z)
	_p.move_and_slide()
	_respirar(delta)
	var avance := Vector2(plano.x, plano.z).length()
	if not rumbo.is_zero_approx():
		_p.visual.rotation.y = lerp_angle(_p.visual.rotation.y, atan2(-rumbo.x, -rumbo.z), 1.0 - exp(-6.0 * delta))
	_inclina = lerpf(_inclina, clampf(_p.velocity.y / 4.0, -0.9, 0.7) if buceando else 0.0, 1.0 - exp(-5.0 * delta))
	_p.visual.rotation.x = _inclina
	_p.visual.rotation.z = 0.0
	_animar(avance, prisa)
	_asomar(delta, avance)
	_estela(delta, avance)
	# Trepar: con Espacio, o empujando un momento contra la orilla
	_empuja = _empuja + delta if _p.is_on_wall() and not rumbo.is_zero_approx() else 0.0
	contra_pared = contra_pared + delta if _empuja > 0.0 else maxf(0.0, contra_pared - delta * 0.25)
	if manda and not buceando and (sube or _empuja > 0.35):
		_buscar_borde(rumbo if not rumbo.is_zero_approx() else -_p.visual.global_basis.z)


func _respirar(delta: float) -> void:
	if _p.global_position.y + 1.62 > nivel - 0.12:
		aire = minf(1.0, aire + delta / 2.5)
		_ahogo = 0.0
		return
	aire = maxf(0.0, aire - delta / maxf(1.0, Ajustes.num("jugador", "segundos_aire")))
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
		_p._play_animation("Swim", 0.3)
		_p.animator.speed_scale = 1.55 if prisa else 1.0
	else:
		_p._play_animation("SwimIdle", 0.35)
		_p.animator.speed_scale = 1.0


## Los clips de nado dejan el cuerpo a otra altura: se acomoda para que la cabeza salga del agua
func _asomar(delta: float, avance: float) -> void:
	var meta := 0.0
	if not buceando and _p.weapons.arm_pose != null:
		var huesos: Skeleton3D = _p.weapons.arm_pose.get_skeleton()
		var cabeza := huesos.find_bone("Head")
		if cabeza >= 0:
			var y := (huesos.global_transform * huesos.get_bone_global_pose(cabeza)).origin.y
			meta = clampf(_p.visual.position.y + nivel + (0.1 if avance > 0.5 else 0.14) - y, -0.6, 1.6)
	_p.visual.position.y = lerpf(_p.visual.position.y, meta, 1.0 - exp(-(3.0 if not buceando else 2.0) * delta))


func _estela(delta: float, avance: float) -> void:
	_espuma.global_position = Vector3(_p.global_position.x, nivel + 0.03, _p.global_position.z)
	_espuma.emitting = not buceando and avance > 1.0
	if buceando or avance < 1.0:
		return
	_brazada += avance * delta
	if _brazada > 3.4:
		_brazada = 0.0
		Sonidos.chapuzon(_p, 0.16)


func _salpicar(fuerza: float) -> void:
	Sonidos.chapuzon(_p, fuerza)
	var gotas := CPUParticles3D.new()
	gotas.one_shot = true
	gotas.explosiveness = 0.95
	gotas.amount = int(20 + 50 * fuerza)
	gotas.lifetime = 0.9
	gotas.direction = Vector3.UP
	gotas.spread = 38.0
	gotas.initial_velocity_min = 1.5 + 1.5 * fuerza
	gotas.initial_velocity_max = 3.0 + 4.0 * fuerza
	gotas.gravity = Vector3(0, -9.8, 0)
	gotas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	gotas.emission_sphere_radius = 0.4
	gotas.scale_amount_min = 0.5
	gotas.scale_amount_max = 1.4
	gotas.mesh = _gota()
	_p.get_parent().add_child(gotas)
	gotas.global_position = Vector3(_p.global_position.x, nivel + 0.05, _p.global_position.z)
	gotas.finished.connect(gotas.queue_free)
	gotas.emitting = true


static func _gota() -> SphereMesh:
	var gota := SphereMesh.new()
	gota.radius = 0.03
	gota.height = 0.06
	gota.radial_segments = 6
	gota.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.86, 0.96, 0.98, 0.75)
	gota.material = material
	return gota


## La orilla más cercana donde se puede estar de pie, para la lancha. Vector3.INF si no hay
func orilla(de_pie: Callable) -> Vector3:
	var at := Vector2(_p.global_position.x, _p.global_position.z)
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
		var cabe := PhysicsShapeQueryParameters3D.new()
		cabe.shape = _p.body_shape.shape
		cabe.collision_mask = 3
		cabe.exclude = [_p.get_rid()]
		cabe.transform = Transform3D(Basis.IDENTITY, spot + _p.body_shape.position)
		if not space.intersect_shape(cabe, 1).is_empty():
			continue
		_desde = _p.global_position
		_hasta = spot
		_trepa = 0.0
		_p.velocity = Vector3.ZERO
		_p.visual.rotation = Vector3(0, atan2(-frente.x, -frente.z), 0)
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


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	_velo.visible = activo and camera != null and camera.global_position.y < nivel - 0.05
