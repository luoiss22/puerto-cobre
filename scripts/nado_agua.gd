extends Node3D

## Lo que el nadador le hace al agua: ondas, espuma, gotas, burbujas y la vista y el sonido de abajo.
## Lo maneja nado.gd. Todas las ondas y la espuma van en una sola malla.

const CUANTAS := 72
var _malla := MultiMesh.new()
## Por onda: posición, edad, vida, radio al nacer, radio al morir, tipo, semilla, fuerza
var _ondas: Array[Dictionary] = []
var _turno := 0
var _velo := MeshInstance3D.new()
var _vista := ShaderMaterial.new()
var _burbujas: CPUParticles3D
var _motas: CPUParticles3D
var _patada: CPUParticles3D
var _sol: DirectionalLight3D
var _grave := AudioEffectLowPassFilter.new()
var _apagado := false
var _fondo := preload("res://scripts/nado_fondo.gd").new()


func _init() -> void:
	name = "Agua"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true


func _ready() -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2(2, 2)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/nado_onda.gdshader")
	plano.material = material
	_malla.transform_format = MultiMesh.TRANSFORM_3D
	_malla.use_custom_data = true
	_malla.mesh = plano
	_malla.instance_count = CUANTAS
	_malla.visible_instance_count = 0
	var ondas := MultiMeshInstance3D.new()
	ondas.multimesh = _malla
	ondas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ondas.custom_aabb = AABB(Vector3.ONE * -3000.0, Vector3.ONE * 6000.0)
	add_child(ondas)
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(2, 2)
	_vista.shader = preload("res://shaders/nado_velo.gdshader")
	_vista.render_priority = 127
	cuadro.material = _vista
	_velo.mesh = cuadro
	_velo.extra_cull_margin = 16384.0
	_velo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_velo.hide()
	add_child(_velo)
	_burbujas = _particulas(26, 1.5, 0.022, Color(0.8, 0.96, 1.0, 0.55))
	_burbujas.gravity = Vector3(0, 2.6, 0)
	_burbujas.spread = 40.0
	_burbujas.initial_velocity_min = 0.1
	_burbujas.initial_velocity_max = 0.5
	_burbujas.damping_min = 0.6
	_burbujas.damping_max = 1.2
	_burbujas.emission_sphere_radius = 0.12
	# Motas suspendidas: dan idea de velocidad cuando no hay fondo cerca
	_motas = _particulas(70, 5.0, 0.012, Color(0.75, 0.9, 0.85, 0.35))
	_motas.gravity = Vector3(0, 0.02, 0)
	_motas.initial_velocity_max = 0.12
	_motas.emission_sphere_radius = 7.0
	_patada = _particulas(44, 0.55, 0.02, Color(0.9, 0.97, 0.98, 0.8))
	_patada.gravity = Vector3(0, -7.0, 0)
	_patada.spread = 50.0
	_patada.initial_velocity_min = 0.6
	_patada.initial_velocity_max = 1.9
	_patada.emission_sphere_radius = 0.2
	add_child(_fondo)
	_grave.cutoff_hz = 620.0
	# El mar transparente se pinta antes que ondas, vidrios y humo, para no taparlos
	material.render_priority = 1
	for mar: MeshInstance3D in get_tree().root.find_children("Mar", "MeshInstance3D", true, false):
		if mar.material_override != null:
			mar.material_override.render_priority = -20
	_sol = get_tree().root.find_child("Sun", true, false) as DirectionalLight3D


func _exit_tree() -> void:
	_sordo(false)


func _particulas(cuantas: int, vida: float, radio: float, color: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = cuantas
	p.lifetime = vida
	p.direction = Vector3.UP
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.2
	p.mesh = gota(radio, color)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


static func gota(radio: float, color: Color) -> SphereMesh:
	var malla := SphereMesh.new()
	malla.radius = radio
	malla.height = radio * 2.0
	malla.radial_segments = 6
	malla.rings = 3
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	material.roughness = 0.2
	malla.material = material
	return malla


func onda(en: Vector3, radio := 1.6, fuerza := 1.0, vida := 1.8) -> void:
	_nace(en, 0.15, radio, 0.0, fuerza, vida)


func espuma(en: Vector3, radio := 0.7, fuerza := 1.0, vida := 2.2) -> void:
	_nace(en, radio * 0.45, radio, 1.0, fuerza, vida)


func _nace(en: Vector3, de: float, a: float, tipo: float, fuerza: float, vida: float) -> void:
	var nueva := {"p": en, "t": 0.0, "vida": vida, "de": de, "a": a, "tipo": tipo, "azar": randf(), "fuerza": fuerza}
	if _ondas.size() < CUANTAS:
		_ondas.append(nueva)
	else:
		_turno = (_turno + 1) % CUANTAS
		_ondas[_turno] = nueva


## Chapuzón: corona de gotas, espuma y ondas grandes. `fuerza` de 0 a 1
func chapuzon(en: Vector3, fuerza: float) -> void:
	for k in 1 + int(fuerza * 2.9):
		_nace(en, 0.1 + 0.25 * k, 1.4 + fuerza * (2.2 + 1.5 * k), 0.0, 0.7 + 0.5 * fuerza, 1.5 + 0.5 * k)
	for k in 2 + int(fuerza * 5.0):
		var d := Vector2.from_angle(randf() * TAU) * randf() * 0.9 * fuerza
		espuma(en + Vector3(d.x, 0, d.y), 0.5 + 0.9 * fuerza, 1.0, 1.6 + 1.6 * fuerza)
	var gotas := _particulas(int(24 + 90 * fuerza), 0.75 + 0.45 * fuerza, 0.026, Color(0.88, 0.97, 0.98, 0.85))
	gotas.one_shot = true
	gotas.explosiveness = 0.94
	gotas.spread = 34.0
	gotas.initial_velocity_min = 1.0 + 1.5 * fuerza
	gotas.initial_velocity_max = 2.4 + 5.0 * fuerza
	gotas.gravity = Vector3(0, -9.8, 0)
	gotas.emission_sphere_radius = 0.2 + 0.3 * fuerza
	gotas.global_position = en
	gotas.finished.connect(gotas.queue_free)
	gotas.emitting = true


## Lo que se repite en cada cuadro mientras nada
func sigue(boca: Vector3, pies: Vector3, nivel: float, buceando: bool, prisa: bool) -> void:
	_burbujas.global_position = boca
	_burbujas.emitting = buceando and boca.y < nivel - 0.25
	# Que no salgan burbujas al aire
	_burbujas.lifetime = clampf(sqrt(maxf(0.05, nivel - boca.y) / 1.3), 0.3, 1.5)
	_patada.global_position = Vector3(pies.x, nivel + 0.02, pies.z)
	_patada.emitting = prisa and not buceando


func quieto() -> void:
	_burbujas.emitting = false
	_patada.emitting = false


## Vista y sonido de abajo según dónde esté la cámara
func mira(camera: Camera3D, nivel: float, nada: bool, delta: float) -> void:
	var cerca := nada and camera != null and camera.global_position.y < nivel + 0.5
	var abajo := cerca and camera.global_position.y < nivel - 0.02
	_velo.visible = cerca
	_motas.emitting = abajo
	_motas.visible = abajo
	_sordo(abajo)
	# El fondo también se ve desde arriba, a través del agua
	if camera != null:
		_fondo.sigue(camera.global_position, delta)
	if not cerca:
		return
	_motas.global_position = camera.global_position - camera.global_basis.z * 4.0
	_vista.set_shader_parameter("nivel", nivel)
	_vista.set_shader_parameter("luz", clampf(_sol.light_energy / 1.2, 0.1, 1.0) if is_instance_valid(_sol) else 1.0)


func _sordo(si: bool) -> void:
	if si == _apagado:
		return
	_apagado = si
	if si:
		AudioServer.add_bus_effect(0, _grave)
		return
	for k in range(AudioServer.get_bus_effect_count(0) - 1, -1, -1):
		if AudioServer.get_bus_effect(0, k) == _grave:
			AudioServer.remove_bus_effect(0, k)


func _process(delta: float) -> void:
	var k := 0
	while k < _ondas.size():
		_ondas[k]["t"] += delta
		if _ondas[k]["t"] >= _ondas[k]["vida"]:
			_ondas[k] = _ondas[-1]
			_ondas.pop_back()
			continue
		k += 1
	_malla.visible_instance_count = _ondas.size()
	for i in _ondas.size():
		var o := _ondas[i]
		var edad: float = o["t"] / o["vida"]
		var radio := lerpf(o["de"], o["a"], sqrt(edad))
		# Alturas apenas distintas para que no parpadeen entre sí
		var en: Vector3 = o["p"] + Vector3.UP * (0.015 + 0.0004 * i)
		_malla.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(radio, 1, radio)), en))
		_malla.set_instance_custom_data(i, Color(edad, o["tipo"], o["azar"], o["fuerza"]))
