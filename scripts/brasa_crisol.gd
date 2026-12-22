extends Node3D

## El crisol de la torre: cuelga de la corona, gira sobre el eje X y vierte del lado de la pasarela,
## enfrente de quien jala la palanca. La palanca siempre responde. Si nadie la toca, el crisol
## vierte solo cada tanto, y nunca con el jugador junto a la consola.
const Taller := preload("res://scripts/brasa_taller.gd")
const Caldera := preload("res://scripts/brasa_caldera.gd")
const EJE := Vector3(0, Caldera.PIVOT_Y, 0)
const PICO := Vector3(0, 1.42, 3.35)
const ANGULO := 0.86
const VUELCO := 2.1
const VERTIDO := 4.8
const RETORNO := 2.6
const DURACION := VUELCO + VERTIDO + RETORNO
const VELOCIDAD := 1.6
const ESCALA := Caldera.ESCALA
## Segundos entre coladas automáticas y qué tan lejos de la consola debe estar el jugador
const CICLO := 150.0
const RESPETO := 34.0
const ALCANCE := 210.0
const GRAVEDAD := 9.8
const COBRE := Color("c46a38")
const ORO := Caldera.BRASS

var _vaso := MeshInstance3D.new()
var _palanca := MeshInstance3D.new()
var _chorro := MeshInstance3D.new()
var _metal := ShaderMaterial.new()
var _lava: ShaderMaterial
var _reflejo := OmniLight3D.new()
var _chispas := CPUParticles3D.new()
var _polea: AudioStreamPlayer3D
var _vapor: AudioStreamPlayer3D
var _nivel_db := 0.0
var _caida := 0.0
var _tiempo := DURACION
var _espera := CICLO
var _jalon := 1.0
var _otra := false
## Todo lo que gira o cae mira hacia la pasarela
var _lado := Node3D.new()
var _poza: AudioStreamPlayer3D


func construir(marco: Transform3D, lava: ShaderMaterial, altura_lava: float) -> void:
	transform = marco
	_lava = lava
	_vaso.mesh = _recipiente()
	_lado.rotation.y = PI
	add_child(_lado)
	_vaso.position = EJE
	_vaso.scale = Vector3.ONE * ESCALA
	_vaso.visibility_range_end = 620
	_lado.add_child(_vaso)
	var t := Taller.new()
	t.beam("metal", Vector3.ZERO, Vector3.UP * 0.68, 0.094, Taller.HIERRO)
	t.box("luz_roja", Vector3.UP * 0.68, Vector3(0.42, 0.17, 0.17), Color.WHITE, Basis.IDENTITY, false)
	_palanca.mesh = t.commit()
	_palanca.position = Caldera.PANEL + Vector3.UP * 1.13
	_palanca.rotation.x = 0.57
	_palanca.visibility_range_end = 90
	add_child(_palanca)
	# El metal abandona el labio horizontalmente y acelera hasta tocar la poza.
	var boca := EJE + PICO.rotated(Vector3.RIGHT, ANGULO) * ESCALA
	_caida = sqrt(2.0 * (boca.y - altura_lava) / GRAVEDAD)
	var impacto := Vector3(boca.x, altura_lava, boca.z + VELOCIDAD * _caida)
	var mundo := marco * (Basis(Vector3.UP, PI) * impacto)
	_lava.set_shader_parameter("impacto", Vector2(mundo.x, mundo.z))
	var cylinder := CylinderMesh.new()
	cylinder.height = 1.0
	cylinder.top_radius = 1.0
	cylinder.bottom_radius = 1.0
	cylinder.radial_segments = 16
	cylinder.rings = 36
	cylinder.cap_top = false
	cylinder.cap_bottom = false
	_chorro.mesh = cylinder
	_chorro.position = boca
	_chorro.custom_aabb = AABB(Vector3(-2, altura_lava - boca.y - 2, -2), Vector3(4, boca.y - altura_lava + 4, 4 + VELOCIDAD * _caida))
	_metal.shader = preload("res://shaders/brasa_colada.gdshader")
	_metal.set_shader_parameter("grueso", 2.4)
	_metal.set_shader_parameter("alcance", impacto.z - boca.z)
	_metal.set_shader_parameter("desnivel", boca.y - altura_lava)
	_chorro.material_override = _metal
	_chorro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chorro.visible = false
	_lado.add_child(_chorro)
	_reflejo.position = impacto + Vector3.UP * 9
	_reflejo.light_color = Color("ff7c26")
	_reflejo.omni_range = 48.0
	_reflejo.light_energy = 0.0
	_lado.add_child(_reflejo)
	_surtidor(impacto)
	_polea = Sonidos.sonido_crisol(_lado, false)
	if _polea != null:
		_polea.position = EJE
	_poza = Sonidos.sonido_crisol(self, true)
	if _poza != null:
		_poza.position = Vector3(0, altura_lava, 0)
		_poza.volume_db -= 9.0
	_vapor = Sonidos.sonido_crisol(_lado, true)
	if _vapor != null:
		_vapor.position = impacto
		_nivel_db = _vapor.volume_db


func _recipiente() -> ArrayMesh:
	var t := Taller.new()
	t.revolve("corten", Vector3.ZERO, [Vector2(0, -2.46), Vector2(1.45, -2.32), Vector2(2.14, -1.5), Vector2(2.48, 1.32), Vector2(2.67, 1.55), Vector2(2.68, 1.8), Vector2(2.21, 1.8), Vector2(2.19, 1.33)], Color.WHITE, 36, 0, TAU, true)
	var superficie := []
	for i in 36:
		var a := TAU * i / 36.0
		superficie.append(Vector3(cos(a) * 2.23, 1.47, sin(a) * 2.23))
	t.face("luz_lava", superficie, Color.WHITE, Vector3.UP)
	for y: float in [-1.42, -0.99, 0.84, 1.2]:
		var r := 2.21 + (y + 1.42) * 0.125
		t.revolve("metal", Vector3.ZERO, [Vector2(r - 0.14, y), Vector2(r, y), Vector2(r, y + 0.17), Vector2(r - 0.14, y + 0.17)], ORO, 36)
	for i in 18:
		var rot := Basis(Vector3.UP, TAU * i / 18.0)
		t.beam("metal", rot * Vector3(2.23, -1.29, 0), rot * Vector3(2.5, 1.3, 0), 0.16, COBRE)
		t.box("luz_lava", rot * Vector3(2.37, -0.05, 0), Vector3(0.25, 0.52, 0.52), Color.WHITE, rot * Basis(Vector3.RIGHT, PI * 0.25), false)
	# Pico de vaciado y volante visto de frente desde el túnel.
	t.box("luz_lava", Vector3(0, 1.49, 2.72), Vector3(0.94, 0.07, 1.26), Color.WHITE)
	t.box("metal", Vector3(0, 1.34, 2.77), Vector3(1.24, 0.2, 1.16), ORO, Basis.IDENTITY, false)
	for s: float in [-1, 1]:
		t.box("metal", Vector3(0.58 * s, 1.55, 2.78), Vector3(0.13, 0.48, 1.18), COBRE, Basis.IDENTITY, false)
	t.frame = Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(3.86, 0, 0))
	t.revolve("metal", Vector3.ZERO, [Vector2(2.57, -0.18), Vector2(2.89, -0.18), Vector2(2.89, 0.18), Vector2(2.57, 0.18), Vector2(2.57, -0.18)], ORO, 36)
	t.revolve("metal", Vector3.ZERO, [Vector2(0.79, -0.26), Vector2(0.79, 0.25), Vector2(0, 0.25)], Caldera.PATINA, 18)
	for i in 12:
		var a := TAU * i / 12.0
		var d := Vector3(cos(a), 0, sin(a))
		t.beam("metal", d * 0.63, d * 2.75, 0.18, COBRE)
		t.box("luz_ambar", d * 2.72 + Vector3.UP * 0.2, Vector3(0.21, 0.07, 0.21), Color.WHITE, Basis(Vector3.UP, -a))
	t.box("luz_lava", Vector3.UP * 0.28, Vector3(0.69, 0.09, 0.69), Color.WHITE, Basis(Vector3.UP, PI / 4))
	return t.commit()


func _surtidor(impacto: Vector3) -> void:
	var brasa := BoxMesh.new()
	brasa.size = Vector3(0.15, 0.27, 0.15)
	brasa.material = Taller.material("luz_ambar")
	_chispas.mesh = brasa
	_chispas.emitting = false
	_chispas.position = impacto + Vector3.UP * 0.14
	_chispas.amount = 150
	_chispas.lifetime = 2.1
	_chispas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_chispas.emission_sphere_radius = 1.1
	_chispas.direction = Vector3.UP
	_chispas.spread = 49
	_chispas.initial_velocity_min = 7.0
	_chispas.initial_velocity_max = 18.0
	_chispas.gravity = Vector3(0, -12, 0)
	_chispas.scale_amount_min = 0.4
	_chispas.scale_amount_max = 1.65
	_chispas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chispas.visibility_range_end = 260
	_lado.add_child(_chispas)


func activar() -> String:
	_jalon = 0.0
	if _tiempo >= DURACION:
		_verter()
		return "Colada de cobre  ·  El crisol se está volteando"
	if _tiempo > VUELCO + VERTIDO * 0.6:
		_otra = true
		return "Viene otra colada en cuanto se enderece"
	return "Ya está vertiendo"


func _verter() -> void:
	_tiempo = 0.0
	_espera = CICLO
	if _polea != null:
		_polea.play()


func _process(delta: float) -> void:
	if _jalon < 1.0:
		_jalon = minf(_jalon + delta / 1.6, 1.0)
		_palanca.rotation.x = 0.57 - 1.19 * smoothstep(0.0, 0.18, _jalon) * (1.0 - smoothstep(0.55, 1.0, _jalon))
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _poza != null:
		var cerca := cam.global_position.distance_squared_to(global_position) < 110.0 * 110.0
		if cerca != _poza.playing:
			_poza.playing = cerca
	if _tiempo >= DURACION:
		if _otra:
			_otra = false
			_verter()
			return
		_espera -= delta
		if _espera <= 0.0:
			_espera = 2.0
			var mando := global_transform * Caldera.CONTROL
			if cam.global_position.distance_to(global_position) < ALCANCE and cam.global_position.distance_to(mando) > RESPETO:
				_verter()
		return
	_tiempo = minf(_tiempo + delta, DURACION)
	var t := _tiempo - VUELCO
	var vuelco := smoothstep(0.3, VUELCO, _tiempo) * (1.0 - smoothstep(VERTIDO, VERTIDO + RETORNO, t))
	_vaso.rotation.x = ANGULO * vuelco
	# Al enderezarse el vaso, la última porción sigue cayendo por su cuenta.
	_chorro.visible = t > 0 and t < VERTIDO + _caida
	if _chorro.visible:
		_metal.set_shader_parameter("tramo", Vector2(maxf(0, (t - VERTIDO) / _caida), minf(1, t / _caida)))
		_metal.set_shader_parameter("edad", t)
	var golpe := t - _caida
	var brillo := smoothstep(0, 0.2, golpe) * (1.0 - smoothstep(VERTIDO, VERTIDO + 0.9, golpe))
	if _vapor != null:
		if brillo > 0.001:
			_vapor.volume_db = _nivel_db + linear_to_db(brillo)
			if not _vapor.playing:
				_vapor.play()
		elif _vapor.playing:
			_vapor.stop()
	_lava.set_shader_parameter("colada", brillo)
	_chispas.emitting = golpe > 0 and golpe < VERTIDO
	_reflejo.light_energy = (vuelco * 3.0 + brillo * 9.0) * (1.0 + 0.08 * sin(t * 19.0))

