extends Node

## Lee ajustes.cfg. Si falta un valor usa el de DEFAULTS

const PATH := "res://ajustes.cfg"
const VIDEO_PATH := "user://puerto_cobre_video.cfg"
const DEFAULTS := {
	"sonido": {
		"volumen_general": 0.8,
		"sirena": 0.55,
		"motor": 0.6,
		"radio": 0.38,
		"disparos": 0.7,
		"explosiones": 0.85,
		"helicoptero": 0.65,
		"golpes": 0.7,
		"claxon": 0.55,
		"choque": 0.68,
		"derrape": 0.42,
		"pasos": 0.22,
	},
	"trafico": {
		"segundos_antes_rodear": 2.5,
		"segundos_antes_reversa": 8.0,
		"segundos_retirar_destruido": 45.0,
		"ceder_a_sirenas": true,
	},
	"peatones": {
		"distancia_reaccion": 28.0,
		"segundos_huida": 6.0,
		"velocidad_huida": 4.5,
	},
	"jugador": {
		"velocidad_correr": 12.5,
		"segundos_abrir_puerta": 0.35,
		"velocidad_agachado": 0.45,
		"segundos_golpe_recibido": 0.45,
		"danio_para_sacudida": 4.0,
		"segundos_subir": 0.95,
		"segundos_bajar": 0.75,
		"prisa_subir_con_estrellas": 1.7,
		"segundos_carrera": 12.0,
		"segundos_recuperacion": 6.0,
		"segundos_aire": 0.0,
		"velocidad_nado": 5.0,
		"velocidad_nado_rapido": 10.0,
		"vida_maxima": 200.0,
		"blindaje_maximo": 150.0,
		"blindaje_inicial": 50.0,
		"multiplicador_danio": 0.5,
		"danio_por_atropello": 3.0,
		"vida_botiquin": 60.0,
		"blindaje_chaleco": 60.0,
	},
	"coches": {
		"vida": 1000.0,
		"danio_por_choque": 10.0,
		"segundos_fuego": 6.0,
		"danio_explosion_dentro": 160.0,
		"multiplicador_danio_balas": 4.0,
		"danio_explosion": 60.0,
		"radio_explosion": 7.0,
	},
	"busqueda": {
		"puntos_robar_coche": 1.0,
		"solo_con_testigos": true,
		"puntos_herir_policia": 2.0,
		"puntos_matar_policia": 7.0,
		"puntos_matar_peaton": 3.0,
		"puntos_golpear_peaton": 1.0,
		"puntos_derribar_helicoptero": 10.0,
		"puntos_disparar_cerca_policia": 1.0,
		"puntos_por_estrella": [0, 2, 6, 13, 23, 36, 52],
		"olvido_por_segundo": 0.05,
		"segundos_para_buscar": 0.75,
		"puntos_atropellar_peaton": 2.0,
		"puntos_atropellar_policia": 6.0,
		"puntos_chocar_patrulla": 1.0,
		"puntos_destruir_patrulla": 8.0,
		"puntos_robar_patrulla": 5.0,
		"segundos_para_perder": 7.0,
		"segundos_extra_por_estrella": 2.0,
		"distancia_vista": 45.0,
		"distancia_vista_helicoptero": 75.0,
		"segundos_para_arresto": 1.6,
	},
	"policia": {
		"patrullas": [0, 1, 1, 2, 3, 4, 5],
		"velocidad_patrulla": 1.0,
		"embestida": [0.0, 0.0, 0.0, 2.0, 5.0, 8.0, 11.0],
		"patrullas_ronda": 1,
		"agentes_por_patrulla": 2,
		"agentes_maximos": 16,
		"distancia_volver_patrulla": 35.0,
		"distancia_tiro_policia": 10.0,
		"distancia_tiro_swat": 17.0,
		"distancia_tiro_ejercito": 22.0,
		"swat_desde": 4,
		"ejercito_desde": 6,
		"disparan_desde": 4,
		"barricada_desde": 4,
		"segundos_entre_barricadas": 80.0,
	},
	"disparos": {
		"policia_vida": 100.0,
		"swat_vida": 160.0,
		"ejercito_vida": 200.0,
		"alcance": 28.0,
		"policia_danio": 5.0,
		"policia_cadencia": 1.0,
		"policia_precision": 0.35,
		"swat_danio": 6.0,
		"swat_cadencia": 0.7,
		"swat_precision": 0.4,
		"ejercito_danio": 6.0,
		"ejercito_cadencia": 0.6,
		"ejercito_precision": 0.35,
	},
	"helicopteros": {
		"vida": 600.0,
		"por_estrellas": [0, 0, 0, 0, 1, 2, 3],
		"velocidad_maxima": 30.0,
		"maximo": 6,
		"disparan_desde": 5,
		"danio": 4.0,
		"cadencia": 0.8,
		"precision": 0.3,
		# Metros sobre el suelo; el vuelo conserva margen sobre los edificios
		"altura": 20.0,
		# Radio base de la órbita en metros
		"radio_orbita": 68.0,
		"subida": 14.0,
	},
	"armas": {
		"municion_infinita": false,
		"apuntado_automatico": true,
		"punos_danio": 15,
		"punos_cadencia": 0.55,
		"punos_alcance": 1.6,
		"punos_dispersion": 0,
		"punos_municion_inicial": 0,
		"punos_municion_maxima": 0,
		"pistola_danio": 28,
		"pistola_cadencia": 0.3,
		"pistola_alcance": 65,
		"pistola_dispersion": 0.3,
		"pistola_municion_inicial": 72,
		"pistola_municion_maxima": 240,
		"subfusil_danio": 18,
		"subfusil_cadencia": 0.085,
		"subfusil_alcance": 60,
		"subfusil_dispersion": 1.5,
		"subfusil_municion_inicial": 120,
		"subfusil_municion_maxima": 600,
		"escopeta_danio": 16,
		"escopeta_cadencia": 0.95,
		"escopeta_alcance": 24,
		"escopeta_dispersion": 6,
		"escopeta_municion_inicial": 24,
		"escopeta_municion_maxima": 96,
		"rifle_danio": 40,
		"rifle_cadencia": 0.12,
		"rifle_alcance": 120,
		"rifle_dispersion": 0.5,
		"rifle_municion_inicial": 90,
		"rifle_municion_maxima": 450,
		"escopeta_perdigones": 8,
	},
	"cartera": {
		"dinero_inicial": 300,
		"costo_taller": 100,
		"costo_taller_con_estrellas": 250,
		"pago_entrega_por_parada": 45,
		"pago_por_metro_salto": 2,
		"premio_carrera": 120,
		"pago_por_metro_derrape": 1.5,
		"precio_chaleco": 80,
		"precio_botiquin": 50,
		"precio_parque": 60,
		"precio_rifle": 450,
		"multa_arresto": 150,
		"cuenta_hospital": 100,
	},
	"vigilante": {
		"segundos_base": 70.0,
		"velocidad_huida": 0.78,
		"vida_para_rendirse": 0.3,
		"premio_base": 90,
		"premio_por_nivel": 45,
		"danio_a_la_patrulla": 0.35,
		"distancia_para_detener": 45.0,
		"reparacion_por_arresto": 0.25,
	},
	"mapa": {
		"armas_en_mapa": 12,
		"manzanas_por_lado": 8,
		"porcentaje_parques": 0.18,
		"semilla": 7,
		"distancia_dibujo": 150.0,
		"colonial": true,
		"ensanche": true,
		"trafico_extra": 18,
		"estacionados_extra": 30,
		"peatones_extra": 40,
		"botiquines": 10,
		"chalecos": 8,
		"segundos_reaparicion_objetos": 45.0,
		"mobiliario_calles": true,
		"feria": true,
		"isla": 1,
		"gran_plata": true,
		"muralla": true,
		"ciudad": true,
		"gente_ciudad": 1.0,
		"estacionados_ciudad": 1.0,
		"volcan": 1,
		"cardenillo": 1,
		"brasa_en_segundo_plano": true,
		"inicio_en_isla": true,
		"inicio_en_caleta": true,
		"inicio_en_helipuerto": true,
	},
	"helicoptero_cobre": {
		"velocidad": 62.0,
		"subida": 15.0,
		"bajada": 26.0,
		# Metros sobre el mar. La policía tampoco pasa de aquí
		"techo": 850.0,
		"regresa_a_metros": 300.0,
	},
}

enum Profile { NORMAL, BALANCED, PERFORMANCE }
const PROFILE_NAMES := ["Normal", "Equilibrado", "Rendimiento"]

var _config := ConfigFile.new()
var profile: int = Profile.BALANCED


func _init() -> void:
	if _config.load(PATH) != OK:
		push_warning("No se pudo leer ajustes.cfg, se usan los valores por defecto")
	var video := ConfigFile.new()
	if video.load(VIDEO_PATH) == OK:
		profile = PROFILE_NAMES.find(video.get_value("video", "perfil", ""))
		if profile < 0:
			# Las partidas anteriores guardaban únicamente la opción de rendimiento.
			profile = Profile.PERFORMANCE if video.get_value("video", "rendimiento", false) == true else Profile.NORMAL


func next_profile() -> void:
	profile = (profile + 1) % PROFILE_NAMES.size()
	var video := ConfigFile.new()
	video.set_value("video", "perfil", PROFILE_NAMES[profile])
	if video.save(VIDEO_PATH) != OK:
		push_warning("El perfil gráfico se aplicará solo durante esta sesión")


func valor(section: String, key: String) -> Variant:
	var fallback: Variant = DEFAULTS.get(section, {}).get(key, 0)
	return _config.get_value(section, key, fallback)


func num(section: String, key: String) -> float:
	return float(valor(section, key))


func entero(section: String, key: String) -> int:
	return int(valor(section, key))


func por_estrella(section: String, key: String, stars: int) -> float:
	var values: Variant = valor(section, key)
	if values is Array and not values.is_empty():
		return float(values[clampi(stars, 0, values.size() - 1)])
	return float(values)
