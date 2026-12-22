extends Node
## Tiempo de cuadro en vistas fijas, con el juego corriendo:
##   godot --path . --disable-vsync --resolution 1920x1080 res://_perf/colonial_fps.tscn -- --vistas=archivo.txt
## Cada línea: nombre x alto z  x alto z, como en isla_shots. Imprime FPS promedio y el peor cuadro.

var _vistas := []
var _main: Node
var _cam: Camera3D
var _cuadro := 0
var _i := -1
var _inicio := 0
var _antes := 0
var _peor := 0.0


func _ready() -> void:
	var path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vistas="):
			path = a.substr(9)
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	for line: String in FileAccess.get_file_as_string(path).split("\n", false):
		var n := line.strip_edges().split(" ", false)
		if n.size() >= 7 and not n[0].begins_with("#"):
			_vistas.append(n)
	_cam = Camera3D.new()
	_cam.fov = 68.0
	_cam.far = 4000.0
	add_child(_cam)


func _process(_delta: float) -> void:
	_cuadro += 1
	if _cuadro < 400:
		return
	var k := (_cuadro - 400) % 200
	var now := Time.get_ticks_usec()
	if k == 0:
		if _i >= 0:
			var ms := (now - _inicio) / 120000.0
			print("FPS %s %.0f promedio, %.1f ms, peor %.1f ms" % [_vistas[_i][0], 1000.0 / ms, ms, _peor])
		_i += 1
		if _i >= _vistas.size():
			get_tree().quit()
			return
		var n: PackedStringArray = _vistas[_i]
		var from := Vector3(float(n[1]), float(n[2]), float(n[3]))
		var to := Vector3(float(n[4]), float(n[5]), float(n[6]))
		from.y += CityGrid.ground_y(from.x, from.z)
		to.y += CityGrid.ground_y(to.x, to.z)
		_cam.global_position = from
		_cam.look_at(to)
		_cam.make_current()
	elif k == 80:
		_inicio = now
		_peor = 0.0
	elif k > 80:
		_peor = maxf(_peor, (now - _antes) / 1000.0)
	_antes = now
