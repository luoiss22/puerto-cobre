class_name Sonidos
extends RefCounted

## Efectos de assets/sonidos/ (los prepara tools/build_sonidos.py). Un sonido puede tener varias
## tomas, <nombre>_1, <nombre>_2...: se alternan sin repetir la anterior. Si falta el archivo se
## sintetiza uno sencillo, que se guarda y se comparte entre reproductores.

const SAMPLE_RATE := 22050
const SHOT_POOL_SIZE := 8

const CARPETA := "res://assets/sonidos/"
const BUCLES := ["sirena", "motor", "helicoptero", "derrape", "hervor"]

static var _streams: Dictionary[String, AudioStreamWAV] = {}
static var _tomas: Dictionary[String, Array] = {}
static var _ultima: Dictionary[String, int] = {}
static var _rng := RandomNumberGenerator.new()


static func prewarm() -> void:
	for kind: String in ["sirena", "motor", "explosiones", "helicoptero", "golpes", "claxon", "choque", "derrape"]:
		if _volume(kind) > 0.0:
			_stream(kind)
	if _volume("disparos") > 0.0:
		for arma: String in ["pistola", "subfusil", "escopeta", "rifle"]:
			_stream("disparo_" + arma)
	if _volume("pasos") > 0.0:
		for surface: String in ["paso_pavimento", "paso_pasto", "paso_tierra"]:
			_stream(surface)


static func _settings() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Ajustes")


static func _volume(kind: String) -> float:
	var settings := _settings()
	var master := clampf(float(settings.num("sonido", "volumen_general")), 0.0, 1.0)
	return master * clampf(float(settings.num("sonido", kind)), 0.0, 1.0)


static func _create_spatial(parent: Node, kind: String, unit_size: float, channel := "") -> AudioStreamPlayer3D:
	var volume := _volume(kind if channel.is_empty() else channel)
	if volume <= 0.0:
		return null
	var player := AudioStreamPlayer3D.new()
	player.name = "Sonido_" + kind
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.stream = _stream(kind)
	player.volume_db = linear_to_db(volume)
	player.max_db = 0.0
	player.unit_size = unit_size
	player.max_distance = unit_size * 8.0
	parent.add_child(player)
	return player


## La palanca y la colada comparten el volumen de efectos de impacto.
static func sonido_crisol(parent: Node3D, vapor: bool) -> AudioStreamPlayer3D:
	return _create_spatial(parent, "hervor" if vapor else "polea", 14.0, "golpes")


static func start_loop(parent: Node3D, kind: String, unit_size: float) -> AudioStreamPlayer3D:
	var player := _create_spatial(parent, kind, unit_size)
	if player != null:
		player.play(_rng.randf_range(0.0, player.stream.get_length()))
	return player


static func play_shot(parent: Node3D, at: Vector3, pool: Array[AudioStreamPlayer3D], arma := "pistola") -> void:
	var volume := _volume("disparos")
	if volume <= 0.0:
		return
	var player: AudioStreamPlayer3D
	if pool.size() < SHOT_POOL_SIZE:
		player = _create_spatial(parent, "disparo_" + arma, 22.0, "disparos")
		player.top_level = true
	else:
		player = pool.pop_front()
		player.stop()
		player.stream = _stream("disparo_" + arma)
	pool.append(player)
	player.global_position = at
	player.reset_physics_interpolation()
	player.volume_db = linear_to_db(volume)
	player.pitch_scale = _rng.randf_range(0.94, 1.06)
	player.play()


static func play_explosion(parent: Node, at: Vector3) -> void:
	var player := _create_spatial(parent, "explosiones", 40.0)
	if player == null:
		return
	player.top_level = true
	player.global_position = at
	player.reset_physics_interpolation()
	player.finished.connect(player.queue_free)
	player.play()


static func create_tires(parent: Node3D) -> AudioStreamPlayer3D:
	return _create_spatial(parent, "derrape", 9.0)


static func play_crash(parent: Node3D, speed: float) -> void:
	var player := _create_spatial(parent, "choque", 12.0)
	if player == null:
		return
	player.volume_db += linear_to_db(clampf(speed / 22.0, 0.24, 1.0))
	player.pitch_scale = clampf(1.12 - speed * 0.009, 0.78, 1.05)
	player.finished.connect(player.queue_free)
	player.play()


## Entrar al agua o dar una brazada, según la fuerza
static func chapuzon(parent: Node3D, fuerza: float) -> void:
	var player := _create_spatial(parent, "chapuzon", 12.0, "golpes")
	if player == null:
		return
	player.volume_db += linear_to_db(clampf(fuerza, 0.05, 1.0))
	player.pitch_scale = _rng.randf_range(0.9, 1.1) * lerpf(1.5, 0.85, clampf(fuerza, 0.0, 1.0))
	player.finished.connect(player.queue_free)
	player.play()


static func play_horn(parent: Node3D) -> void:
	var player := _create_spatial(parent, "claxon", 18.0)
	if player != null:
		player.finished.connect(player.queue_free)
		player.play()


static func play_hit(parent: Node, player: AudioStreamPlayer) -> AudioStreamPlayer:
	var volume := _volume("golpes")
	if volume <= 0.0:
		return player
	if player == null:
		player = AudioStreamPlayer.new()
		player.name = "Sonido_golpes"
		player.process_mode = Node.PROCESS_MODE_PAUSABLE
		parent.add_child(player)
	player.stream = _stream("golpes")
	player.pitch_scale = _rng.randf_range(0.93, 1.07)
	player.volume_db = linear_to_db(volume)
	player.play()
	return player


static func play_step(parent: Node, player: AudioStreamPlayer, ground: int, strength: float = 1.0, landing: bool = false) -> AudioStreamPlayer:
	var volume := _volume("pasos") * clampf(strength, 0.0, 1.0)
	if volume <= 0.0:
		return player
	if player == null:
		player = AudioStreamPlayer.new()
		player.name = "Sonido_pasos"
		player.process_mode = Node.PROCESS_MODE_PAUSABLE
		parent.add_child(player)
	var kind := "paso_pavimento"
	if ground == CityGrid.Ground.GRASS:
		kind = "paso_pasto"
	elif ground == CityGrid.Ground.DIRT:
		kind = "paso_tierra"
	player.stream = _stream(kind)
	player.volume_db = linear_to_db(volume)
	player.pitch_scale = _rng.randf_range(0.93, 1.07) * (0.83 if landing else 1.0)
	player.play()
	return player


## Una toma grabada de este sonido, distinta de la última que se oyó
static func _stream(kind: String) -> AudioStreamWAV:
	if not _tomas.has(kind):
		_tomas[kind] = _cargar(kind)
	var tomas: Array = _tomas[kind]
	if tomas.is_empty():
		return _sintetizar(kind)
	var k := _rng.randi() % tomas.size()
	if tomas.size() > 1 and k == int(_ultima.get(kind, -1)):
		k = (k + 1) % tomas.size()
	_ultima[kind] = k
	return tomas[k]


static func _cargar(kind: String) -> Array:
	var found := []
	var paths := [CARPETA + kind + ".wav"]
	for n in range(1, 10):
		paths.append(CARPETA + "%s_%d.wav" % [kind, n])
	for path: String in paths:
		if not ResourceLoader.exists(path):
			continue
		var stream := load(path) as AudioStreamWAV
		if stream == null:
			continue
		if kind in BUCLES:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		found.append(stream)
	return found


static func _sintetizar(kind: String) -> AudioStreamWAV:
	if _streams.has(kind):
		return _streams[kind]
	var duration := 1.0
	var looped := false
	match kind:
		"sirena":
			duration = 4.0
			looped = true
		"motor", "helicoptero", "derrape", "hervor":
			looped = true
		"polea":
			duration = 1.7
		"disparo_pistola", "disparo_subfusil", "disparo_escopeta", "disparo_rifle":
			duration = 0.22
		"explosiones":
			duration = 1.8
		"claxon":
			duration = 0.35
		"chapuzon":
			duration = 0.9
		"choque":
			duration = 0.47
		"golpes":
			duration = 0.1
		"paso_pavimento", "paso_pasto", "paso_tierra":
			duration = 0.14
	var frame_count := roundi(duration * SAMPLE_RATE)
	var pcm := PackedByteArray()
	pcm.resize(frame_count * 2)
	var noise_rng := RandomNumberGenerator.new()
	noise_rng.seed = hash(kind)
	var filtered_noise := 0.0
	for frame in range(frame_count):
		var time := float(frame) / SAMPLE_RATE
		var noise := noise_rng.randf_range(-1.0, 1.0)
		filtered_noise = lerpf(filtered_noise, noise, 0.22)
		var sample := 0.0
		match kind:
			"sirena":
				# Barrido de 480 a 1120 Hz, con fase continua al cerrar el loop
				var phase := TAU * 800.0 * time + 320.0 * duration * (1.0 - cos(TAU * time / duration))
				sample = 0.32 * (sin(phase) + 0.3 * sin(phase * 2.0) + 0.12 * sin(phase * 3.0))
			"motor":
				var phase := TAU * 48.0 * time + 0.2 * sin(TAU * 8.0 * time)
				sample = 0.24 * sin(phase) + 0.12 * sin(phase * 2.0) + 0.07 * sin(phase * 3.0) + 0.04 * sin(phase * 5.0)
			"helicoptero":
				var pulse := pow(0.5 + 0.5 * cos(TAU * 12.0 * time), 6.0)
				var seam := minf(1.0, minf(time, duration - time) / 0.01)
				sample = pulse * (0.42 * sin(TAU * 48.0 * time) + 0.18 * sin(TAU * 96.0 * time) + 0.3 * filtered_noise * seam)
			"disparo_pistola", "disparo_subfusil", "disparo_escopeta", "disparo_rifle":
				var phase := TAU * (180.0 * time - 240.0 * time * time)
				sample = (0.65 * noise * exp(-time * 42.0) + 0.35 * sin(phase) * exp(-time * 25.0))
			"explosiones":
				var phase := TAU * (38.0 * time + 14.0 * (1.0 - exp(-time * 8.0)))
				sample = 0.6 * sin(phase) * exp(-time * 4.0) + 0.9 * filtered_noise * exp(-time * 2.8) + 0.2 * noise * exp(-time * 25.0)
			"chapuzon":
				# Golpe de agua y burbujas que se apagan
				sample = (0.75 * filtered_noise + 0.12 * noise) * (1.0 - exp(-time * 60.0)) * exp(-time * 6.5)
				sample += 0.12 * sin(TAU * (260.0 + 90.0 * sin(TAU * 11.0 * time)) * time) * exp(-time * 9.0)
			"claxon":
				sample = 0.28 * sin(TAU * 370.0 * time) + 0.22 * sin(TAU * 466.0 * time)
			"derrape":
				var phase := TAU * 698.0 * time + 3.8 * sin(TAU * 7.0 * time) + 1.6 * sin(TAU * 19.0 * time)
				var seam := clampf(minf(time, duration - time) * 120.0, 0.0, 1.0)
				sample = 0.14 * sin(phase) + 0.07 * sin(phase * 2.0) + 0.06 * sin(TAU * 917.0 * time)
				sample += (0.25 * filtered_noise + 0.055 * noise) * seam
			"choque":
				var thud := sin(TAU * (55.0 * time + 1.8 * (1.0 - exp(-time * 35.0))))
				var rattle := sin(TAU * 323.0 * time) + sin(TAU * 517.0 * time)
				sample = (thud * 0.54 + filtered_noise * 0.8) * exp(-time * 16.0)
				sample += (rattle * 0.09 + noise * 0.16) * exp(-time * 9.0)
			"golpes":
				sample = (0.55 * sin(TAU * 125.0 * time) + 0.5 * filtered_noise) * exp(-time * 38.0)
			"polea":
				# Golpe de bronce seguido del trinquete al recoger la cadena.
				var ring := sin(TAU * 246.0 * time) + 0.52 * sin(TAU * 643.0 * time) + 0.27 * sin(TAU * 1133.0 * time)
				var tooth := fposmod(time, 0.14)
				sample = 0.26 * ring * exp(-time * 2.8)
				sample += (0.35 * filtered_noise + 0.16 * sin(TAU * 154.0 * tooth)) * exp(-tooth * 48.0) * minf(1.0, tooth * 600.0)
			"hervor":
				var seam := minf(1.0, minf(time, duration - time) / 0.012)
				var bubble := 0.62 + 0.21 * sin(TAU * time * 3.0) + 0.14 * sin(TAU * time * 7.0)
				sample = (0.07 * noise + filtered_noise * 0.91 + 0.088 * sin(TAU * 57.0 * time)) * bubble * seam
			"paso_pavimento":
				sample = (0.42 * sin(TAU * 105.0 * time) + 0.32 * filtered_noise + 0.12 * noise) * exp(-time * 32.0)
			"paso_pasto":
				sample = 0.2 * sin(TAU * 75.0 * time) * exp(-time * 30.0) + (0.23 * filtered_noise + 0.09 * noise) * exp(-time * 20.0)
			"paso_tierra":
				sample = (0.3 * sin(TAU * 85.0 * time) + 0.42 * filtered_noise + 0.07 * noise) * exp(-time * 25.0)
		if not looped:
			# Ataque breve y salida a cero para evitar chasquidos digitales
			sample *= minf(1.0, time / 0.001) * minf(1.0, (duration - time) / 0.015)
		pcm.encode_s16(frame * 2, roundi(clampf(sample, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = pcm
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = frame_count
	_streams[kind] = stream
	return stream
