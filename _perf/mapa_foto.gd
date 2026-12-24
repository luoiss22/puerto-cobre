extends Node
## Captura del mapa de pausa completo:
##   godot --path . --rendering-driver opengl3 res://_perf/mapa_foto.tscn -- --out=archivo.png
var _main: Node
var _n := 0
var _hud: Node
var _listo := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)


func _process(_delta: float) -> void:
	_n += 1
	if _n == 60:
		_hud = _main.find_children("*", "GameHud", true, false)[0]
		_hud._pause_overlay.show()
		_hud._show_map(true)
		_hud._city_map.zoom = 1.0
		_hud._city_map._clamp_focus()
	if _n > 60 and _hud._city_map._relief != null and _listo < 0:
		_listo = _n
		print("RELIEVE del mapa listo a los %.0f s de abrir" % (Time.get_ticks_msec() / 1000.0))
	if _listo > 0 and _n == _listo + 120:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--out="):
				get_viewport().get_texture().get_image().save_png(a.substr(6))
		get_tree().quit()
