extends Node3D
## Servicios y actividad de Isla Plata. Los locales registran cada punto en coordenadas
## del mundo para que el aviso y la acción usen la misma distancia, incluso en la azotea.

const Wallet := preload("res://scripts/wallet.gd")

var stops: Array[Dictionary] = []
var palms: Array[Vector3] = []
var cars: Array[Dictionary] = []
var lights: Array[OmniLight3D] = []
var night := false
var accents: Array[StandardMaterial3D] = []
var _clubs: Array[AudioStreamPlayer3D] = []
var _day: Environment
var _evening: Environment
var _sun_color: Color
var _sun_energy: float


func finish() -> void:
	# Los elevadores de la ciudad usan el mismo aviso y la misma tecla
	stops.append_array(Moderna.paradas)
	var trees := preload("res://scripts/coastal_palms.gd").new()
	add_child(trees)
	trees.build([], palms)
	for material in accents:
		material.emission_energy_multiplier = 0.38
	var volume := clampf(Ajustes.num("sonido", "radio") * Ajustes.num("sonido", "volumen_general"), 0.0, 1.0)
	if volume > 0 and ResourceLoader.exists("res://assets/radio/neon.wav"):
		var source := load("res://assets/radio/neon.wav") as AudioStreamWAV
		if source == null:
			return
		var loop := source.duplicate() as AudioStreamWAV
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
		for stage: Vector3 in [Vector3(1073, 5, 244), Vector3(1041, 7, -8)]:
			var speaker := AudioStreamPlayer3D.new()
			speaker.stream = loop
			speaker.max_distance = 38
			speaker.position = stage
			speaker.volume_db = linear_to_db(volume) - 3
			add_child(speaker)
			_clubs.append(speaker)


func park(world: Node3D) -> void:
	for info in cars:
		var car := preload("res://scenes/car.tscn").instantiate() as DriveableCar
		car.definition = info.model
		car.transform = info.pose
		world.add_child(car)


func at(pos: Vector3) -> Dictionary:
	if pos.x > 760.0 or Moderna.en_parada(pos) or (Volcan.enabled and Volcan.AREA.has_point(Vector2(pos.x, pos.z))):
		for stop in stops:
			var p: Vector3 = stop.pos
			if absf(p.y - pos.y) < 0.95 and Vector2(p.x - pos.x, p.z - pos.z).length_squared() < 2.9:
				return stop
	return {}


func prompt(pos: Vector3) -> String:
	var stop := at(pos)
	if stop.is_empty():
		return ""
	return "S   " + str(stop.title) + ("   $%d" % stop.price if stop.price > 0 else "")


func use(stop: Dictionary, player: PlayerController, wallet: Wallet, stars: int, camera: FollowCameraRig, standing: Callable) -> String:
	if stop.action == "colada":
		if stop.has("mirar"):
			camera.watch(stop.mirar, 7.5)
		return stop.activar.call()
	if stop.action == "lift":
		var target: Vector3 = stop.destination
		if stars > 0 and target.y > player.global_position.y:
			return "El acceso al mirador está cerrado durante la persecución"
		# El puente de Brasa es angosto. Los destinos alternos siguen su eje.
		var yaw: float = stop.get("yaw", PI * 0.5)
		var forward := Vector3.FORWARD.rotated(Vector3.UP, yaw)
		for dx: float in [0.0, 1.4, -1.4, 2.8, -2.8]:
			var spot: Variant = standing.call(target + forward * dx)
			if spot != null:
				player.stand_at(spot)
				player.visual.rotation.y = yaw
				camera.snap_to_target()
				return stop.title
		return "Hay algo frente al elevador"
	if stop.action == "balance":
		return "Banco del Estrecho   ·   Saldo $%d" % wallet.money
	if not wallet.can_pay(stop.price):
		return "Te faltan $%d" % (stop.price - wallet.money)
	if stop.action == "food":
		if not player.collect("vida"):
			return "Ya tienes la vida al máximo"
	elif stop.action == "armor":
		if not player.collect("blindaje"):
			return "Ya tienes el blindaje al máximo"
	else:
		return ""
	wallet.take(stop.price)
	return "%s   ·   −$%d" % [stop.title, stop.price]


## Reiniciar la partida empieza de día aunque se haya dejado de noche
func _enter_tree() -> void:
	RenderingServer.global_shader_parameter_set("noche", 0.0)


func toggle_night(sky: WorldEnvironment, sun: DirectionalLight3D) -> void:
	if _day == null:
		_day = sky.environment
		_sun_color = sun.light_color
		_sun_energy = sun.light_energy
		_evening = _day.duplicate() as Environment
		_evening.background_energy_multiplier = 0.075
		_evening.fog_light_color = Color("15233c")
		_evening.fog_density = 0.0008
		_evening.ambient_light_color = Color("89a4d3")
		_evening.ambient_light_energy = 0.24
	night = not night
	sky.environment = _evening if night else _day
	sun.light_color = Color("98baff") if night else _sun_color
	sun.light_energy = 0.19 if night else _sun_energy
	for speaker in _clubs:
		if night:
			speaker.play()
		else:
			speaker.stop()
	for material in accents:
		material.emission_energy_multiplier = 1.55 if night else 0.38
	for lamp in lights:
		lamp.visible = night
	RenderingServer.global_shader_parameter_set("noche", 1.0 if night else 0.0)
	get_tree().call_group("torre_cobre", "match_fog")

