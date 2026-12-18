extends Node

var _held_car = null
var lineup: Lineup = null
# Recorrido automático headless: aprieta acciones en orden y registra estado.
var main: Node
var t := 0.0
var step := 0
var plan: Array = []
var held := {}
var log_every := 1.0
var next_log := 0.0

var to_release: Array = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_INHERIT
	add_child(main)
	var script := "basic"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--plan="): script = a.substr(7)
	plan = _plans()[script]
	Eventos.crimen.connect(func(tipo: String, at: Vector3) -> void: print("BOT crimen ", tipo, " en ", at.snapped(Vector3.ONE)))
	Eventos.coche_destruido.connect(func(c: Node3D) -> void: print("BOT coche destruido ", c.name))

var last_notice := ""
var last_big := ""
func _watch_notice() -> void:
	var hud = main.get("hud")
	if hud == null: return
	var l = hud.get("_notice")
	if l and l.text != last_notice:
		last_notice = l.text
		if last_notice != "": print("BOT aviso: ", last_notice)
	var big = hud.get("_big")
	if big and big.text != last_big:
		last_big = big.text
		if last_big != "": print("BOT grande: ", last_big)

func _plans() -> Dictionary:
	return {
		"route": [
			[2.0, "tap", "interact"], [2.0, "log", "subido"],
			[0.0, "route", "240"], [20.0, "log", "20s"],
			[0.0, "tap", "wanted_up"], [0.0, "tap", "wanted_up"], [0.0, "tap", "wanted_up"], [0.0, "every", "2"],
			[30.0, "log", "150s 3 estrellas"], [30.0, "log", "180s"], [30.0, "log", "210s"], [31.0, "log", "240s"],
			[1.0, "quit", ""],
		],
		"escape": [
			[2.0, "tap", "interact"], [0.5, "tap", "wanted_up"], [0.3, "tap", "wanted_up"], [0.3, "tap", "wanted_up"], [0.3, "tap", "wanted_up"],
			[1.0, "route", "240"], [0.0, "every", "2"], [90.0, "log", "fin"], [1.0, "quit", ""],
		],
		"perder": [
			[2.0, "tap", "interact"], [2.0, "warp", "en:2.7,-180,0,1"], [0.3, "tap", "wanted_up"], [0.3, "tap", "wanted_up"], [0.3, "tap", "wanted_up"], [0.3, "tap", "wanted_up"],
			[0.0, "every", "1"], [10.0, "log", "antes"], [0.0, "warp", "en:158.7,150,0,1"], [40.0, "log", "fin"], [1.0, "quit", ""],
		],
		"subir": [
			[2.0, "every", "0.25"], [0.0, "tap", "interact"], [2.5, "log", "dentro"], [0.0, "tap", "interact"], [1.5, "log", "fuera"],
			[0.0, "every", "0.5"], [0.0, "stop_traffic", ""], [2.5, "every", "0.25"], [0.0, "near_traffic", ""], [0.5, "tap", "interact"], [3.5, "log", "robado"],
			[0.0, "tap", "interact"], [1.5, "log", "fuera2"], [0.0, "tap", "wanted_up"], [0.5, "every", "0.15"], [0.0, "tap", "interact"], [1.5, "log", "con estrella"], [0.5, "quit", ""],
		],
		"conducirshot": [
			[2.5, "tap", "interact"], [2.0, "shot", "volante_atras"], [0.0, "hold", "accelerate"], [0.0, "hold", "move_left"], [1.2, "shot", "volante_giro"], [0.0, "release", "move_left"], [2.0, "release", "accelerate"], [0.0, "hold", "look_back"], [0.6, "shot", "volante_frente"], [1.0, "quit", ""],
		],
		"steer": [[3.0, "dbg_steer", ""], [0.5, "quit", ""]],
		"robarshot": [
			[2.0, "stop_traffic", ""], [2.5, "near_traffic", ""], [0.5, "tap", "interact"], [0.5, "shot", "robar_sentando"], [2.5, "shot", "robar_atras"], [0.0, "hold", "look_back"], [0.6, "shot", "robar_frente"], [1.0, "quit", ""],
		],
		"paisajeshot": [
			[3.0, "camat", "park0:9,3.5,9,0,1.2,0"], [1.0, "shot", "p_parque"], [0.0, "camat", "park1:-7,2.2,12,0,0.8,6"], [1.0, "shot", "p_carrito"],
			[0.0, "camat", "park1:5,1.8,-7,0,0.6,-11"], [1.0, "shot", "p_bancas"], [0.0, "camat", "malecon:-12,3,16,-2,0.6,26"], [1.0, "shot", "p_malecon"],
			[0.0, "camat", "malecon:-6,9,-30,70,2,-70"], [1.0, "shot", "p_bahia"], [0.0, "camat", "malecon:-6,4,-16,8,0,-30"], [1.0, "shot", "p_muelle"],
			[0.0, "camat", "norte:3,2,30,0,4,5"], [1.0, "shot", "p_letrero"], [0.5, "quit", ""],
		],
		"muestrashot": [
			[3.0, "muestra", ""], [1.0, "camat", "muestra:-1,2.2,9,-1,1.5,-2"], [1.0, "shot", "m_tienda"],
			[0.0, "camat", "muestra:-10,2.0,7,-12,1.2,0"], [1.0, "shot", "m_esquina"],
			[0.0, "camat", "muestra:-3,1.8,12,-3,6,-1"], [1.0, "shot", "m_postes"],
			[0.0, "camat", "muestra:6,1.9,8,8.5,1.2,0"], [1.0, "shot", "m_cochera"],
			[0.0, "camat", "playa:7,2.6,-5,0.5,0.4,0.5"], [1.0, "shot", "m_playa"],
			[0.0, "camat", "muestra2:-6,2.0,9,-6,1.6,-2"], [1.0, "shot", "m_tortilleria"],
			[0.0, "camat", "muestra2:-2,1.7,5.5,-4,1.0,0"], [1.0, "shot", "m_puesto"],
			[0.0, "camat", "muestra2:-14,1.6,9,-8,0.6,1"], [1.0, "shot", "m_tope"],
			[0.0, "camat", "muestra2:7,1.8,7,5,1.0,1"], [1.0, "shot", "m_contenedor"],
			[0.0, "camat", "muestra2:-2,11,10,-6,4,-5"], [1.0, "shot", "m_tinacos"], [0.5, "quit", ""],
		],
		"fixshot": [
			[4.0, "camat", "fxcerrado:-7,2.2,8,1,1.6,-1"], [1.0, "shot", "f_cerrado"], [0.0, "camat", "fxlocal:6,2.5,9,-1,2.5,-2"], [1.0, "shot", "f_local"],
			[0.0, "camat", "fxtaller:-7,2.4,8,1,1.4,-1"], [1.0, "shot", "f_taller"], [0.0, "camat", "fxpuesto:-4,1.9,5,0,1.0,0"], [1.0, "shot", "f_puesto"],
			[0.0, "camat", "fxbarda_local:-6,2.2,6,0,1.6,-3"], [1.0, "shot", "f_barda"], [0.0, "camat", "fxzaguan:5,2,6,0,1.4,-3"], [1.0, "shot", "f_zaguan"],
			[0.0, "camat", "fxlocal:-24,6,13,6,7,0"], [1.0, "shot", "f_postes"], [0.0, "camat", "fxobra:-5,2,6,1,0.5,1.5"], [1.0, "shot", "f_obra"],
			[0.0, "camat", "fxtelefono:-3,1.8,4,0,1.3,0"], [1.0, "shot", "f_telefono"], [0.0, "camat", "fxlocal:10,30,30,0,6,-10"], [1.0, "shot", "f_azoteas"],
			[0.0, "camat", "fxpicnic:-4,2,6,0,0.4,0"], [1.0, "shot", "f_playa"], [0.0, "camat", "abs:120,330,620,0,0,-40"], [2.0, "shot", "f_ciudad"], [0.5, "quit", ""],
		],
		"fixshot2": [
			[4.0, "camat", "fxlocal:10,30,30,0,6,-10"], [1.0, "shot", "f_azoteas"], [0.0, "camat", "fxpicnic:-4,2,6,0,0.4,0"], [1.0, "shot", "f_playa"],
			[0.0, "camat", "abs:120,330,620,0,0,-40"], [2.0, "shot", "f_ciudad"], [0.5, "quit", ""],
		],
		"iconoshot": [
			[3.0, "camat", "abs:6,10,30,-60,8,26"], [1.0, "shot", "i_zocalo"], [0.0, "camat", "abs:-14,3,34,-26,2.5,26"], [1.0, "shot", "i_kiosco"],
			[0.0, "camat", "abs:-40,2.5,26,-66,9,26"], [1.0, "shot", "i_parroquia"], [0.0, "camat", "abs:-20,3,50,-26,4,66"], [1.0, "shot", "i_mercado"],
			[0.0, "camat", "abs:40,60,90,-40,0,30"], [1.0, "shot", "i_aereo"], [0.5, "quit", ""],
		],
		"ualshot": [
			[2.5, "cam", "3.1416"], [0.8, "shot", "ual_parado"], [0.0, "tap", "crouch"], [0.8, "shot", "ual_agachado"],
			[0.0, "hold", "move_right"], [0.9, "shot", "ual_agachado_camina"], [0.0, "release", "move_right"], [0.0, "tap", "crouch"],
			[0.6, "tap", "quick_punch"], [0.16, "shot", "ual_jab"], [1.0, "hurt", "12"], [0.15, "shot", "ual_golpe"],
			[0.8, "hold", "move_right"], [1.0, "shot", "ual_camina"], [0.0, "hold", "sprint"], [1.2, "shot", "ual_trota"],
			[0.0, "release", "sprint"], [0.0, "release", "move_right"], [0.0, "tap", "jump"], [0.25, "shot", "ual_salto"], [1.0, "quit", ""],
		],
		"personajes": [
			[2.0, "lineup", ""], [0.5, "pose", "golpe"], [0.5, "shot", "pj_golpe"], [0.0, "pose", "agachado"], [0.5, "shot", "pj_agachado"],
			[0.0, "pose", "conducir"], [0.5, "shot", "pj_conducir"], [0.0, "pose", "pistola"], [0.5, "shot", "pj_pistola"],
			[0.0, "pose", "muerte"], [0.5, "shot", "pj_muerte"], [0.0, "pose", "correr"], [0.5, "shot", "pj_correr"], [1.0, "quit", ""],
		],
		"subirshot": [
			[2.5, "tap", "interact"], [0.25, "shot", "subir_camina"], [0.3, "shot", "subir_sienta"], [2.0, "tap", "interact"], [0.25, "shot", "bajar_parado"], [1.0, "quit", ""],
		],
		"sirena": [
			[2.0, "tap", "interact"], [2.0, "log", "subido"],
			[0.0, "route", "150"], [0.0, "tap", "wanted_up"], [0.0, "tap", "wanted_up"], [0.0, "tap", "wanted_up"], [0.0, "every", "2"],
			[150.0, "log", "fin"], [1.0, "quit", ""],
		],
		"hudshot": [
			[2.0, "tap", "interact"], [2.0, "tap", "wanted_up"], [0.3, "tap", "wanted_up"], [0.0, "warp", "dentro"], [6.0, "shot", "hud_dinero"], [1.0, "quit", ""],
		],
		"carrera": [
			[2.0, "tap", "interact"], [2.0, "warp", "carrera"], [0.5, "log", "en la salida"], [0.0, "every", "2"], [4.0, "race", "120"], [120.0, "log", "fin"], [1.0, "quit", ""],
		],
		"carrerashot": [
			[2.0, "tap", "interact"], [0.0, "call", "_toggle_pause"], [0.2, "hudcall", "_toggle_map"], [0.5, "shot", "mapa_bandera"], [0.0, "hudcall", "_toggle_map"], [0.0, "call", "_toggle_pause"],
			[0.5, "warp", "carrera"], [1.2, "shot", "carrera_cuenta"], [1.0, "quit", ""],
		],
		"records": [
			[2.0, "call", "_toggle_pause"], [0.2, "hudprint", "_records"], [0.5, "quit", ""],
		],
		"derrape": [
			[2.0, "tap", "interact"], [2.0, "warp", "rampa"], [0.0, "every", "0.1"], [0.5, "hold", "accelerate"], [2.0, "hold", "handbrake"], [0.0, "hold", "move_right"],
			[0.35, "release", "handbrake"], [0.9, "release", "move_right"], [0.0, "hold", "move_left"], [0.4, "release", "move_left"], [0.0, "release", "accelerate"], [2.5, "log", "fin"], [1.0, "quit", ""],
		],
		"derrape2": [
			[2.0, "tap", "interact"], [2.0, "warp", "carrera2"], [0.0, "every", "0.1"], [0.3, "hold", "accelerate"], [2.4, "hold", "handbrake"], [0.0, "hold", "move_right"],
			[0.45, "release", "handbrake"], [0.6, "release", "move_right"], [1.5, "release", "accelerate"], [2.5, "log", "fin"], [1.0, "quit", ""],
		],
		"armeria": [
			[2.0, "pad", "0"], [0.5, "log", "en chaleco"], [0.0, "tap", "interact"], [0.5, "pad", "1"], [0.3, "tap", "interact"],
			[0.5, "pad", "2"], [0.3, "tap", "interact"], [0.5, "pad", "3"], [0.3, "tap", "interact"], [0.5, "pad", "0"], [0.3, "tap", "interact"], [0.5, "log", "fin"], [0.5, "quit", ""],
		],
		"armeriashot": [
			[2.0, "pad", "0"], [0.0, "cam", "0"], [1.5, "shot", "armeria_a"], [0.0, "cam", "3.1416"], [1.5, "shot", "armeria_b"], [0.5, "quit", ""],
		],
		"vigilante": [
			[2.0, "tap", "interact"], [2.0, "policar", ""], [0.5, "every", "1"], [0.0, "tap", "activity"], [0.5, "vigil", "240"], [240.0, "log", "fin"], [1.0, "quit", ""],
		],
		"vigilanteshot": [
			[2.0, "tap", "interact"], [2.0, "policar", ""], [0.5, "tap", "activity"], [0.5, "vigil", "60"], [5.0, "shot", "vigilante_a"], [3.0, "shot", "vigilante_b"],
			[0.0, "call", "_toggle_pause"], [0.2, "hudcall", "_toggle_map"], [0.5, "shot", "vigilante_mapa"], [1.0, "quit", ""],
		],
		"barricada": [
			[2.0, "tap", "interact"], [2.0, "warp", "en:2.7,-200,0,1"], [0.0, "tap", "wanted_up"], [0.3, "tap", "wanted_up"], [0.3, "tap", "wanted_up"], [0.0, "wset", "_roadblock_timer=0"],
			[0.0, "every", "0.5"], [0.0, "hold", "accelerate"], [9.0, "release", "accelerate"], [4.0, "log", "fin"], [1.0, "quit", ""],
		],
		"barricadashot": [
			[2.0, "tap", "interact"], [2.0, "warp", "en:2.7,-200,0,1"], [0.0, "tap", "wanted_up"], [0.3, "tap", "wanted_up"], [0.3, "tap", "wanted_up"], [0.0, "wset", "_roadblock_timer=0"],
			[0.0, "hold", "accelerate"], [4.0, "shot", "barricada_a"], [1.2, "shot", "barricada_b"], [1.0, "quit", ""],
		],
		"malecon": [
			[2.0, "tap", "interact"], [2.0, "warp", "en:80,-105.7,1,0"], [0.0, "every", "0.5"], [0.5, "hold", "accelerate"], [6.0, "release", "accelerate"], [3.0, "log", "fin"], [1.0, "quit", ""],
		],
		"rampa": [
			[2.0, "tap", "interact"], [2.0, "warp", "rampa"], [0.5, "every", "0.1"], [0.0, "hold", "accelerate"],
			[6.0, "release", "accelerate"], [0.0, "hold", "reverse"], [2.0, "release", "reverse"], [0.0, "every", "1"], [1.0, "log", "fin"], [1.0, "quit", ""],
		],
		"rampashot": [
			[2.0, "tap", "interact"], [2.0, "warp", "rampa"], [1.5, "shot", "rampa_antes"], [0.0, "hold", "accelerate"],
			[3.3, "shot", "rampa_aire1"], [0.35, "shot", "rampa_aire2"], [3.0, "release", "accelerate"], [1.0, "quit", ""],
		],
		"paint": [
			[2.0, "tap", "interact"], [2.0, "log", "subido"],
			[0.0, "tap", "wanted_up"], [0.2, "tap", "wanted_up"], [0.5, "log", "2 estrellas"],
			[0.0, "warp", "dentro"], [0.0, "every", "0.5"], [4.0, "log", "tras el taller"],
			[0.0, "every", "0"], [0.0, "hold", "reverse"], [1.5, "release", "reverse"], [1.0, "log", "saliendo"],
			[0.0, "warp", "dentro"], [1.0, "log", "otra vez dentro (enfriamiento)"],
			[1.0, "quit", ""],
		],
		"paintshot": [
			[2.0, "tap", "interact"], [1.0, "warp", "lejos"], [0.0, "cam", "3.1416"], [1.5, "shot", "taller_frente"],
			[0.0, "warp", "dentro"], [0.3, "warp", "dentro"], [1.2, "shot", "taller_cerrado"], [2.2, "shot", "taller_listo"],
			[0.0, "hold", "reverse"], [1.6, "release", "reverse"], [1.2, "shot", "taller_pintado"],
			[0.5, "quit", ""],
		],
		"ronda": [
			[2.0, "tap", "interact"], [2.0, "log", "subido"], [0.0, "every", "5"],
			[0.0, "route", "150"], [150.0, "log", "fin"], [1.0, "quit", ""],
		],
		"testigos": [
			[2.0, "tap", "interact"], [3.0, "log", "subido"],
			[0.0, "crime", "robar_coche"], [1.0, "log", "robo sin testigos"],
			[0.0, "crime", "golpear_peaton"], [1.0, "log", "golpe sin testigos"],
			[0.0, "crime", "matar_peaton"], [1.0, "log", "muerte sin testigos"],
			[0.0, "crime", "atropellar_peaton"], [1.0, "log", "atropello sin testigos"],
			[0.0, "warp", "policia"], [0.5, "crime", "robar_coche"], [1.0, "log", "robo junto a patrulla"],
			[0.0, "crime", "matar_peaton"], [1.0, "log", "muerte junto a patrulla"],
			[1.0, "quit", ""],
		],
		"entrega": [
			[2.0, "tap", "interact"], [2.0, "log", "subido"], [0.0, "tap", "activity"], [0.0, "every", "3"],
			[0.0, "deliver", "420"], [420.0, "log", "fin"], [1.0, "quit", ""],
		],
		"fuego": [
			[2.0, "tap", "interact"], [2.0, "log", "subido"], [0.0, "damage", "1200"], [0.0, "every", "1"],
			[7.0, "log", "tras fuego"], [0.0, "every", "0"], [1.0, "quit", ""],
		],
		"calleshot": [
			[3.0, "shot", "calle_a"], [0.0, "cam", "1.5708"], [1.2, "shot", "calle_b"],
			[0.0, "cam", "3.1416"], [1.2, "shot", "calle_c"], [0.0, "tap", "interact"], [2.0, "auto", "20"], [12.0, "shot", "calle_d"],
			[0.5, "quit", ""],
		],
		"props": [
			[2.0, "tap", "interact"], [2.0, "count", ""], [0.0, "warp", "mobiliario"], [0.2, "count", ""],
			[0.0, "hold", "accelerate"], [2.5, "release", "accelerate"], [0.5, "count", ""], [0.0, "log", "tras tumbar"],
			[0.0, "warp", "mobiliario"], [0.0, "hold", "accelerate"], [0.5, "release", "accelerate"], [0.0, "hold", "reverse"], [0.4, "release", "reverse"], [0.0, "damage", "1200"], [7.0, "count", ""], [0.0, "log", "tras explosión"],
			[1.0, "quit", ""],
		],
		"propsshot": [
			[2.0, "tap", "interact"], [2.0, "warp", "mobiliario"], [1.5, "shot", "props_antes"],
			[0.0, "hold", "accelerate"], [1.3, "shot", "props_golpe"], [0.6, "release", "accelerate"], [0.0, "hold", "reverse"], [0.8, "shot", "props_despues"],
			[0.5, "quit", ""],
		],
		"taxi": [
			[2.0, "taxi_enter", ""], [1.0, "tap", "interact"], [3.0, "log", "en el taxi"], [0.0, "every", "3"],
			[0.0, "taxi", "200"], [200.0, "log", "fin"], [1.0, "quit", ""],
		],
		"mapshot": [
			[3.0, "call", "_toggle_pause"], [0.5, "shot", "pausa"], [0.0, "hudcall", "_toggle_map"], [0.5, "shot", "pausa_mapa"], [0.2, "quit", ""],
		],
		"fuegoshot": [
			[2.0, "tap", "interact"], [1.5, "damage", "1200"], [1.5, "shot", "fuego"], [1.0, "quit", ""],
		],
		"drive": [
			[2.0, "tap", "interact"], [2.0, "log", "subido"],
			[0.0, "time0", ""], [0.0, "hold", "accelerate"], [12.0, "log", "recta"],
			[0.0, "release", "accelerate"], [0.0, "hold", "reverse"], [3.0, "log", "frenando"], [0.0, "release", "reverse"],
			[0.0, "auto", "90"], [30.0, "log", "manejo 30s"], [30.0, "log", "manejo 60s"], [31.0, "log", "manejo 90s"],
			[0.0, "tap", "wanted_up"], [0.0, "tap", "wanted_up"], [0.0, "tap", "wanted_up"],
			[0.0, "auto", "60"], [20.0, "log", "persecución 20s"], [20.0, "log", "persecución 40s"], [21.0, "log", "persecución 60s"],
			[0.0, "tap", "recover"], [2.0, "log", "recover"],
			[0.0, "tap", "camera_mode"], [0.5, "tap", "camera_mode"], [0.5, "tap", "camera_mode"],
			[0.0, "tap", "toggle_profile"], [1.0, "tap", "toggle_profile"],
			[1.0, "quit", ""],
		],
		"basic": [
			[2.0, "log", "inicio"],
			[0.0, "hold", "move_forward"], [2.0, "release", "move_forward"],
			[0.0, "hold", "move_back"], [2.0, "release", "move_back"],
			[0.0, "tap", "interact"], [3.0, "log", "tras subir"],
			[0.0, "hold", "accelerate"], [5.0, "log", "acelerando"],
			[0.0, "hold", "move_left"], [1.5, "release", "move_left"],
			[0.0, "hold", "handbrake"], [1.0, "release", "handbrake"],
			[0.0, "hold", "move_right"], [1.5, "release", "move_right"],
			[3.0, "release", "accelerate"],
			[0.0, "hold", "reverse"], [4.0, "release", "reverse"],
			[2.0, "log", "frenado"],
			[0.0, "tap", "activity"], [2.0, "log", "entrega"],
			[0.0, "hold", "accelerate"], [8.0, "release", "accelerate"],
			[0.0, "tap", "activity"],
			[0.0, "tap", "horn"], [0.5, "tap", "radio_next"], [1.0, "tap", "radio_next"],
			[3.0, "tap", "interact"], [3.0, "log", "a pie"],
			[0.0, "tap", "weapon_2"], [0.5, "hold", "fire"], [2.0, "release", "fire"],
			[0.0, "tap", "wanted_up"], [0.2, "tap", "wanted_up"], [0.2, "tap", "wanted_up"],
			[0.0, "hold", "sprint"], [0.0, "hold", "move_forward"], [10.0, "log", "huyendo"],
			[0.0, "hold", "jump"], [0.3, "release", "jump"],
			[10.0, "log", "persecución"],
			[0.0, "release", "move_forward"], [0.0, "release", "sprint"],
			[0.0, "tap", "weapon_1"], [0.0, "hold", "fire"], [3.0, "release", "fire"],
			[15.0, "log", "esperando policía"],
			[0.0, "tap", "wanted_up"], [0.0, "tap", "wanted_up"], [20.0, "log", "5 estrellas"],
			[0.0, "tap", "pause"], [1.0, "tap", "pause"], [1.0, "log", "fin"],
			[0.0, "quit", ""],
		],
	}

## Mueve el coche del jugador frente al taller de pintura ("entrada") o dentro ("dentro")
func _warp(where: String) -> void:
	var car = _car()
	var shop: Node3D = main.get("_paint_shop")
	if car == null or shop == null: return
	if where == "mobiliario":
		var best: Node3D = null
		for prop: Node3D in get_tree().get_nodes_in_group("breakable_props"):
			if best == null or prop.global_position.distance_to(car.global_position) < best.global_position.distance_to(car.global_position):
				best = prop
		if best == null: return
		var along: Vector3 = best.global_basis.x
		car.global_transform = Transform3D(Basis.looking_at(along, Vector3.UP), best.global_position - along * 9.0 + Vector3.UP * 0.4)
		car.velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		var rig = main.get("camera_rig")
		if rig: rig.set("_yaw", atan2(-along.x, -along.z))
		return
	if where.begins_with("en:"):
		var v := where.substr(3).split_floats(",")
		var fwd := Vector3(v[2], 0.0, v[3]).normalized()
		car.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), Vector3(v[0], 0.3, v[1]))
		car.velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		return
	if where == "carrera2":
		var race2: Node3D = main.get("_race")
		car.global_transform = Transform3D(Basis.looking_at(Vector3.LEFT, Vector3.UP), race2.global_position + Vector3.RIGHT * 40.0 + Vector3.UP * 0.3)
		car.velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		return
	if where == "carrera":
		var race: Node3D = main.get("_race")
		car.global_transform = Transform3D(Basis.looking_at(Vector3.LEFT, Vector3.UP), race.global_position + Vector3.RIGHT * 2.0 + Vector3.UP * 0.3)
		car.velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		var rig = main.get("camera_rig")
		if rig: rig.set("_yaw", atan2(1.0, 0.0))
		return
	if where == "rampa":
		var ramps := get_tree().get_nodes_in_group("stunt_ramps")
		if ramps.is_empty(): return
		var ramp: Node3D = ramps[0]
		var ahead: Vector3 = -ramp.global_basis.z
		car.global_transform = Transform3D(ramp.global_basis, ramp.global_position - ahead * 45.0 + Vector3.UP * 0.3)
		car.velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		var rig = main.get("camera_rig")
		if rig: rig.set("_yaw", atan2(-ahead.x, -ahead.z))
		return
	if where == "policia":
		var cops := get_tree().get_nodes_in_group("police_cars")
		if cops.is_empty(): return
		var cop: Node3D = cops[0]
		car.global_transform = Transform3D(cop.global_basis, cop.global_position + cop.global_basis.z * 12.0 + Vector3.UP * 0.3)
		car.velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		return
	var local := Vector3(0, 0.3, 5.0)
	if where == "entrada": local = Vector3(0, 0.3, -6.0)
	elif where == "lejos": local = Vector3(4.0, 0.3, -16.0)
	car.global_transform = Transform3D(Basis(Vector3.UP, PI), shop.to_global(local))
	car.velocity = Vector3.ZERO
	car.reset_physics_interpolation()

func _press(action: String, on: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = on
	e.strength = 1.0
	Input.parse_input_event(e)
	if on: Input.action_press(action)
	else: Input.action_release(action)

var autodrive := 0.0
var stuck := 0.0
var unstick := 0.0
var turn_timer := 0.0
var turn_dir := 0.0
var stuck_events := 0
var max_kmh := 0.0
var accel_t := -1.0
var t100 := -1.0
var timing := false

func _car() -> Node:
	return main.get("_current_vehicle")

func _auto(delta: float) -> void:
	var car = _car()
	if car == null: return
	var kmh: float = absf(car.signed_speed) * 3.6
	max_kmh = maxf(max_kmh, kmh)
	if timing:
		accel_t += delta
		if t100 < 0.0 and kmh >= 100.0: t100 = accel_t; print("BOT 0-100 km/h en %.2f s" % t100)
	if autodrive <= 0.0:
		if unstick > 0.0 and route > 0.0:
			unstick -= delta
			if unstick <= 0.0: Input.action_release("reverse")
		return
	autodrive -= delta
	if unstick > 0.0:
		unstick -= delta
		if unstick <= 0.0:
			_press("reverse", false); _press("move_left", false)
			if autodrive > 0.0: _press("accelerate", true)
		if autodrive > 0.0: return
	turn_timer -= delta
	if turn_timer <= 0.0:
		turn_timer = randf_range(1.0, 4.0)
		_press("move_left", false); _press("move_right", false)
		turn_dir = [0, 0, -1, 1].pick_random()
		if turn_dir < 0: _press("move_left", true)
		elif turn_dir > 0: _press("move_right", true)
	if kmh < 3.0: stuck += delta
	else: stuck = 0.0
	if stuck > 2.0:
		stuck = 0.0; stuck_events += 1
		print("BOT atascado en ", car.global_position.snapped(Vector3.ONE * 0.1))
		_press("accelerate", false); _press("reverse", true); _press("move_left", true); unstick = 1.5
	if autodrive <= 0.0:
		for a in ["accelerate", "reverse", "move_left", "move_right"]: _press(a, false)
		print("BOT fin manejo: atascos=%d max=%.0f km/h" % [stuck_events, max_kmh])

var every := 0.0
var deliver := 0.0
var restart_in := 3.0
var route := 0.0
var node := Vector2.ZERO
var prev_node := Vector2.ZERO
var route_nodes := 0

func _pick_next(car: Node3D) -> void:
	var lim := CityGrid.half_extent()
	var opts: Array[Vector2] = []
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var n: Vector2 = node + d * CityGrid.PITCH
		if absf(n.x) <= lim + 0.1 and absf(n.y) <= lim + 0.1 and not n.is_equal_approx(prev_node):
			opts.append(n)
	prev_node = node
	node = opts.pick_random()

var job := "_delivery"
var taxi_shot := false
var shots_on := false

func _enter_taxi() -> void:
	var p: Node3D = main.get("player")
	var best: Node3D = null
	for c in get_tree().get_nodes_in_group("driveable_cars"):
		if c.definition.title == "TAXI COBRE" and c.police_kind == "" and (best == null or c.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position)):
			best = c
	if best == null:
		print("BOT no hay taxi"); return
	best.traffic_route = PackedVector3Array()
	best.velocity = Vector3.ZERO
	p.call("stand_at", best.global_position + best.global_basis.x * 2.3 + Vector3.UP * 0.2)
	print("BOT taxi en ", best.global_position.snapped(Vector3.ONE * 0.1))

func _deliver_drive(delta: float) -> void:
	var car = _car()
	if car == null or deliver <= 0.0: return
	deliver -= delta
	var d: Node3D = main.get(job)
	if not d.active:
		for a in ["accelerate", "reverse", "move_left", "move_right"]: Input.action_release(a)
		if job == "_race": return
		restart_in -= delta
		if restart_in <= 0.0:
			restart_in = 3.0
			_press("activity", true); to_release.append("activity")
		return
	if job == "_vigilante" and unstick > 0.0:
		unstick -= delta
		if unstick <= 0.0: Input.action_release("reverse"); Input.action_release("move_left")
		return
	var p: Vector3 = car.global_position
	var goal: Vector3 = d.global_position
	if job == "_race": goal = d.next_gate()
	if job == "_vigilante":
		goal = d.suspect_position()
		if goal == Vector3.INF: goal = p
	var halt := false
	if job == "_taxi":
		var pas = d.get("_passenger")
		halt = d.phase == 2
		if halt and d.get("_boarding_time") > 1.2 and not taxi_shot and shots_on:
			taxi_shot = true
			get_viewport().get_texture().get_image().save_png("/home/user/shots/bot_taxi_sube.png")
	var target := CityGrid.pursuit_waypoint(p, goal)
	if p.distance_to(goal) < 40.0: target = goal
	var to := target - p; to.y = 0
	var fwd: Vector3 = -car.global_basis.z; fwd.y = 0
	var ang := fwd.normalized().signed_angle_to(to.normalized(), Vector3.UP)
	var steer := clampf(ang * 2.5, -1.0, 1.0)
	Input.action_release("move_left"); Input.action_release("move_right")
	if steer > 0.05: Input.action_press("move_left", steer)
	elif steer < -0.05: Input.action_press("move_right", -steer)
	var kmh: float = car.signed_speed * 3.6
	var dist := p.distance_to(goal)
	var want := 80.0
	if absf(ang) > 0.6: want = 25.0
	if to.length() < 25.0 and target != goal: want = 35.0
	if dist < 30.0: want = clampf(dist * 1.2, 0.0, 30.0)
	if dist < 5.0 or halt: want = 0.0
	if job == "_race": want = maxf(want, 30.0) if absf(ang) < 0.6 else 25.0
	if job == "_vigilante": want = 0.0 if dist < 1.0 else (95.0 if absf(ang) < 0.6 or dist < 20.0 else 28.0)
	if job == "_vigilante" and want > 5.0:
		stuck = stuck + delta if kmh < 3.0 else 0.0
		if stuck > 1.5:
			stuck = 0.0; stuck_events += 1
			Input.action_release("accelerate"); Input.action_press("reverse"); Input.action_press("move_left"); unstick = 1.3
			return
	if kmh < want - 4.0: Input.action_release("reverse"); Input.action_press("accelerate")
	elif kmh > want + 4.0: Input.action_release("accelerate"); Input.action_press("reverse")
	else: Input.action_release("accelerate"); Input.action_release("reverse")

func _route(delta: float) -> void:
	var car = _car()
	if car == null or route <= 0.0: return
	route -= delta
	var p: Vector3 = car.global_position
	if route_nodes == 0:
		var ahead: Vector3 = p - car.global_basis.z * 30.0
		node = Vector2(CityGrid.nearest_road(ahead.x), CityGrid.nearest_road(ahead.z)); prev_node = node + Vector2(999, 999)
		route_nodes = 1
	var target := Vector3(node.x, 0, node.y)
	var to := target - p; to.y = 0
	if to.length() < 6.0:
		_pick_next(car); route_nodes += 1
		return
	var fwd: Vector3 = -car.global_basis.z; fwd.y = 0
	var ang := fwd.normalized().signed_angle_to(to.normalized(), Vector3.UP)
	var steer := clampf(ang * 2.5, -1.0, 1.0)
	Input.action_release("move_left"); Input.action_release("move_right")
	if steer > 0.05: Input.action_press("move_left", steer)
	elif steer < -0.05: Input.action_press("move_right", -steer)
	var kmh: float = car.signed_speed * 3.6
	var want := 85.0 if to.length() > 30.0 else 35.0
	if absf(ang) > 0.6: want = 25.0
	if unstick > 0.0: return
	if kmh < want - 5.0: Input.action_release("reverse"); Input.action_press("accelerate")
	elif kmh > want + 10.0: Input.action_release("accelerate"); Input.action_press("reverse")
	else: Input.action_release("accelerate"); Input.action_release("reverse")
	if kmh < 3.0: stuck += delta
	else: stuck = 0.0
	if stuck > 2.5:
		stuck = 0.0; stuck_events += 1
		print("BOT atascado (ruta) en ", p.snapped(Vector3.ONE * 0.1), " hp=", car.health)
		Input.action_release("accelerate"); Input.action_press("reverse"); unstick = 1.2
	if route <= 0.0:
		for a in ["accelerate", "reverse", "move_left", "move_right"]: Input.action_release(a)
		print("BOT fin ruta: cruces=%d atascos=%d max=%.0f km/h hp=%.0f" % [route_nodes, stuck_events, max_kmh, car.health])

func _state() -> String:
	var g := main
	var car = _car()
	var s0 := ""
	if car: s0 = "car=%s kmh=%.0f gear=%d hp=%.0f pos=%s " % [car.definition.title, car.signed_speed * 3.6, car.gear, car.health, car.global_position.snapped(Vector3.ONE * 0.1)]
	var p: Node3D = main.find_child("Player", true, false)
	var s := ""
	if p:
		s += "player=%s " % [p.global_position.snapped(Vector3.ONE * 0.1)]
		for prop in ["health", "driving", "current_car", "vehicle", "_car"]:
			if prop in p: s += "%s=%s " % [prop, str(p.get(prop))]
	var ws := get_tree().get_first_node_in_group("wanted")
	for n in ["Wanted", "WantedSystem"]:
		var w := main.find_child(n, true, false)
		if w and "stars" in w: s += "stars=%d " % w.stars
	s += "peds=%d cars=%d police=%d " % [get_tree().get_nodes_in_group("pedestrians").size(), get_tree().get_nodes_in_group("driveable_cars").size(), get_tree().get_nodes_in_group("police_cars").size()]
	var near := INF
	for pc in get_tree().get_nodes_in_group("police_cars"):
		var ref: Node3D = car if car else p
		if ref: near = minf(near, (pc as Node3D).global_position.distance_to(ref.global_position))
	s += "policia_cerca=%.0f " % near
	for n in main.find_children("*", "WantedSystem", true, false):
		s += "stars=%d arrest=%.2f " % [n.stars, n.arrest_progress]
	if car and car.get("burning"): s += "ARDE "
	var dl = main.get("_delivery")
	if dl and dl.active: s += "entrega=%d/%d quedan=%.0fs " % [dl._step + 1, dl._stops.size(), dl.remaining]
	var tx = main.get("_taxi")
	if tx and tx.active:
		s += "taxi=fase%d viajes=%d $%d quedan=%.0fs " % [tx.phase, tx.fares, tx.earned, tx.remaining]
		var pas = tx.get("_passenger")
		if pas and car: s += "pasajero=%s cara=%s dist=%.1f " % [pas.global_position.snapped(Vector3.ONE * 0.1), pas.errand_face, pas.global_position.distance_to(car.global_position)]
	var rc = main.get("_race")
	if rc and rc.active: s += "carrera=%s " % str(rc.status(_car().global_position if _car() else Vector3.ZERO)).replace(" ", "")
	var vg = main.get("_vigilante")
	if vg and vg.active:
		s += "vigil=%s " % str(vg.status(_car().global_position if _car() else Vector3.ZERO)).replace(" ", "")
		var sus = vg.get("_suspect")
		if sus and is_instance_valid(sus) and car:
			var away: Vector3 = sus.global_position - car.global_position; away.y = 0
			s += "sus_kmh=%.0f sus_huye=%.2f sus_vida=%.0f meta=%s wp=%s ff=%s floor=%s rest=%s pos=%s " % [sus.signed_speed * 3.6, (-sus.global_basis.z).dot(away.normalized()), sus.health, sus.get("_flee_target").snapped(Vector3.ONE), sus.get("_waypoint").snapped(Vector3.ONE), is_instance_valid(sus.flee_from), sus.is_on_floor(), sus.get("stopping_for_entry"), sus.global_position.snapped(Vector3.ONE)]
	var hud = main.get("hud")
	if hud: s += "barrio=%s " % str(hud.get("_district_name")).replace(" ", "_")
	var orillados := 0
	for c in get_tree().get_nodes_in_group("driveable_cars"):
		if float(c.get("_pull_over")) > 0.5: orillados += 1
	s += "orillados=%d " % orillados
	for n in main.find_children("*", "WantedSystem", true, false):
		var rb: Array = n.get("_roadblock")
		s += "barricada=%d busca=%s sin_ver=%.1f puntos=%.1f " % [rb.size(), "si" if n.is_searching() else "no", float(n.get("unseen_time")), float(n.get("points"))]
		for h in get_tree().get_nodes_in_group("police_helis"):
			var flat := Vector2(h.global_position.x - (car.global_position.x if car else 0.0), h.global_position.z - (car.global_position.z if car else 0.0)).length()
			s += "heli(%.0fm%s) " % [flat, " busca" if h.get("searching") else ""]
		for pc in get_tree().get_nodes_in_group("police_cars"):
			s += "pc%s%s " % [pc.global_position.snapped(Vector3.ONE), "D" if pc.deployed else ""]
	if car: s += "drift=%.1f/%.1f " % [float(car.get("_drift_time")), float(car.get("_drift_score"))]
	var wallet = main.get("_wallet")
	if wallet: s += "dinero=%d " % int(wallet.get("money"))
	var entry = main.get("_entry")
	if entry: s += "entrada=%s pvis=%s ppos=%s " % [entry.get("mode"), main.get("player").visible, main.get("player").global_position.snapped(Vector3.ONE * 0.1)]
	s += "fps=%d" % Engine.get_frames_per_second()
	return s0 + s

func _process(delta: float) -> void:
	for a in to_release: _press(a, false)
	to_release.clear()
	t += delta
	_auto(delta)
	_route(delta)
	_deliver_drive(delta)
	_watch_notice()
	if every > 0.0:
		next_log -= delta
		if next_log <= 0.0:
			next_log = every
			print("BOT t=%.0f %s" % [Time.get_ticks_msec() / 1000.0, _state()])
	while step < plan.size() and t >= plan[step][0]:
		var st: Array = plan[step]
		t -= st[0]
		match st[1]:
			"hold": _press(st[2], true)
			"release": _press(st[2], false)
			"tap": _press(st[2], true); to_release.append(st[2])
			"every": every = float(st[2])
			"warp": _warp(str(st[2]))
			"count": print("BOT mobiliario en pie: ", get_tree().get_nodes_in_group("breakable_props").size())
			"damage": _car().apply_damage(float(st[2]))
			"hurt": main.get("player").apply_damage(float(st[2]))
			"crime":
				var ref: Node3D = _car() if _car() else main.get("player")
				Eventos.crimen.emit(str(st[2]), ref.global_position)
			"shot": get_viewport().get_texture().get_image().save_png("/home/user/shots/bot_%s.png" % st[2])
			"cam": main.get("camera_rig").set("_yaw", float(st[2]))
			"camat": _cam_at(str(st[2]))
			"muestra": _muestra()
			"lineup":
				var lu := Lineup.new()
				main.add_child(lu)
				var pl: Node3D = main.get("player")
				lu.global_position = pl.global_position + Vector3(2.8, 0, -9)
				for c in main.find_children("*", "CanvasLayer", true, false): c.visible = false
				lu.build()
				lineup = lu
			"pose": lineup.pose(str(st[2]))
			"route": route = float(st[2]); route_nodes = 0
			"deliver": deliver = float(st[2]); job = "_delivery"
			"race": deliver = float(st[2]); job = "_race"
			"taxi": deliver = float(st[2]); job = "_taxi"; shots_on = DisplayServer.get_name() != "headless"
			"wset":
				var kv := str(st[2]).split("=")
				for n in main.find_children("*", "WantedSystem", true, false): n.set(kv[0], float(kv[1]))
			"vigil": deliver = float(st[2]); job = "_vigilante"
			"policar":
				var pc = _car(); pc.make_police("policia"); pc.police_kind = ""; pc.remove_from_group("police_cars"); pc.call("_set_player_siren", false)
			"taxi_enter": _enter_taxi()
			"dbg_steer":
				var seen := {}
				for c in get_tree().get_nodes_in_group("driveable_cars"):
					if seen.has(c.definition.title): continue
					seen[c.definition.title] = true
					var info := []
					for m in c.find_children("*", "MeshInstance3D", true, false):
						var nm := String(m.name).to_lower()
						if "steer" in nm or "asiento" in nm or "volante" in nm or "seat" in nm:
							info.append("%s %s" % [m.name, c.to_local(m.global_transform * m.get_aabb().get_center()).snapped(Vector3.ONE * 0.01)])
					var body := AABB()
					var first := true
					for m in c.find_children("*", "MeshInstance3D", true, false):
						var a: AABB = m.global_transform * m.get_aabb()
						a.position = c.to_local(a.position)
						if first: body = a; first = false
						else: body = body.merge(a)
					print("BOT steer ", c.definition.title, " size=", c.definition.collision_size, " body=", body, " ", info)
			"stop_traffic":
				var pl = main.get("player")
				var bd := INF
				_held_car = null
				for c in get_tree().get_nodes_in_group("driveable_cars"):
					if c.police_kind == "" and not c.traffic_route.is_empty():
						var d: float = c.global_position.distance_to(pl.global_position)
						if d < bd:
							bd = d; _held_car = c
				if _held_car:
					_held_car.stopping_for_entry = true
					print("BOT parando trafico a ", snapped(bd, 1.0), "m")
			"near_traffic":
				var pl = main.get("player")
				var best = _held_car
				if best and is_instance_valid(best):
					pl.global_position = best.to_global(Vector3(-best.definition.collision_size.x * 0.5 - 1.4, 0.0, 0.0)) + Vector3.UP * 0.3
					pl.reset_physics_interpolation()
					print("BOT junto a trafico kmh=", snapped(best.ground_speed * 3.6, 1.0), " ocupado=", best.has_method("has_driver"))
			"call": main.call(str(st[2]))
			"pad": var arm = main.get("_armory"); var pl = main.get("player"); pl.global_position = arm.get("_pads")[int(st[2])] + Vector3.UP * 0.2; pl.reset_physics_interpolation()
			"hudprint": print("BOT hud ", str(st[2]), ": ", main.get("hud").get(str(st[2])).text)
			"hudcall": main.get("hud").call(str(st[2]))
			"auto": autodrive = float(st[2]); _press("accelerate", true)
			"time0": timing = true; accel_t = 0.0; t100 = -1.0
			"log": print("BOT [", st[2], "] ", _state())
			"quit": get_tree().quit(); return
		step += 1


## Cámara libre para fotos de la ciudad: "base:dx,dy,dz,tx,ty,tz" con base park0..park3, malecon u origen
func _muestra() -> void:
	var show: Node3D = preload("res://scripts/fixture_showcase.gd").new()
	show.name = "Muestra"
	add_child(show)
	var pick := Vector2.ZERO
	var best := INF
	for c in CityGrid.block_centers():
		if CityGrid.is_park(c) or c.length() < 30.0:
			continue
		if c.length() < best:
			best = c.length()
			pick = c
	show.build_all(pick)
	print("BOT muestra en ", pick)


func _cam_at(spec: String) -> void:
	var parts := spec.split(":")
	var base := Vector3.ZERO
	if parts[0].begins_with("park"):
		var world := main.find_child("World", true, false)
		var parks: Array = world.get("_parks") if world else []
		var index := int(parts[0].substr(4))
		if index < parks.size():
			base = Vector3(parks[index].x, 0.0, parks[index].y)
	elif parts[0] == "malecon":
		base = Vector3(CityGrid.border(), 0.0, 0.0)
	elif parts[0] == "norte":
		base = Vector3(0.0, 0.0, -CityGrid.border())
	elif parts[0] in ["muestra", "muestra2", "playa"]:
		var show: Node3D = get_node_or_null("Muestra")
		var f: Transform3D = show.get("frame2") if parts[0] == "muestra2" else (show.get("frame") if parts[0] == "muestra" else show.get("beach"))
		var w := parts[1].split_floats(",")
		var cam_m := get_viewport().get_camera_3d()
		var fc: Camera3D = get_node_or_null("FreeCam")
		if fc == null:
			fc = Camera3D.new()
			fc.name = "FreeCam"
			fc.fov = 60.0
			add_child(fc)
		fc.global_position = f * Vector3(w[0], w[1], w[2])
		fc.look_at(f * Vector3(w[3], w[4], w[5]))
		fc.make_current()
		print("BOT camat ", spec, " previa=", cam_m)
		return
	var v := parts[1].split_floats(",")
	if parts[0].begins_with("fx"):
		# Coordenadas en el marco de la fachada: x a lo largo, y arriba, z hacia la calle
		var fx = main.find_child("CityFixtures", true, false)
		var t: Transform3D = fx.showcase.get(parts[0].substr(2), Transform3D.IDENTITY) if fx else Transform3D.IDENTITY
		var p := t * Vector3(v[0], v[1], v[2])
		var q := t * Vector3(v[3], v[4], v[5])
		v = PackedFloat64Array([p.x, p.y, p.z, q.x, q.y, q.z])
		print("BOT fx ", parts[0], " en ", t.origin)
	var cam := get_viewport().get_camera_3d()
	var free_cam: Camera3D = get_node_or_null("FreeCam")
	if free_cam == null:
		free_cam = Camera3D.new()
		free_cam.name = "FreeCam"
		free_cam.fov = 60.0
		add_child(free_cam)
	free_cam.global_position = base + Vector3(v[0], v[1], v[2])
	free_cam.look_at(base + Vector3(v[3], v[4], v[5]))
	free_cam.make_current()
	print("BOT camat ", spec, " base=", base, " previa=", cam)
