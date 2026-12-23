class_name Helicopteros
extends Node3D
## Los helicópteros que se pueden pilotar: cuáles hay, dónde esperan y cuándo regresan a su lugar.
## Si dejas uno lejos y te alejas lo suficiente para que el mapa descargue esa zona, vuelve solo.

const LOSA: Shader = preload("res://shaders/helipuerto.gdshader")
## Los factores multiplican los números de "helicoptero_cobre" en ajustes.cfg.
## atras: metros que la cabina crece hacia la cola. palas: del rotor principal
const MODELOS := {
	"cobre": {"titulo": "HELICÓPTERO COBRE", "velocidad": 1.0, "subida": 1.0, "giro": 1.0, "palas": 4, "atras": 0.0},
	"obsidiana": {"titulo": "HELICÓPTERO OBSIDIANA", "velocidad": 1.28, "subida": 1.1, "giro": 0.95, "palas": 5, "atras": 0.5},
	"mosco": {"titulo": "HELICÓPTERO MOSCO", "velocidad": 0.72, "subida": 0.9, "giro": 1.45, "palas": 2, "atras": -0.6},
	"canal8": {"titulo": "HELICÓPTERO CANAL 8", "velocidad": 1.1, "subida": 1.05, "giro": 1.1, "palas": 3, "atras": 0.25},
	"gaviota": {"titulo": "HELICÓPTERO GAVIOTA", "velocidad": 0.95, "subida": 1.2, "giro": 0.9, "palas": 5, "atras": 1.4},
	"jaguar": {"titulo": "HELICÓPTERO JAGUAR", "velocidad": 1.15, "subida": 1.25, "giro": 1.0, "palas": 4, "atras": 0.9},
	"mula": {"titulo": "HELICÓPTERO MULA", "velocidad": 0.7, "subida": 0.75, "giro": 0.6, "palas": 3, "atras": 0.0, "doble": true},
}
const LADO_LOSA := 16.0
## Más cerca que esto se mueve con física; más lejos queda quieto, porque el piso puede no estar cargado
const DUERME := 130.0
const SE_VE := 480.0

var player: Node3D
var lista: Array[FlyableHelicopter] = []
var _espera := 0.0
var _hueco := PhysicsShapeQueryParameters3D.new()


func _init(quien: Node3D) -> void:
	player = quien
	name = "Helicopteros"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var caja := BoxShape3D.new()
	caja.size = Vector3(4.0, 2.0, 8.0)
	_hueco.shape = caja
	_hueco.collision_mask = 6
	# Isla principal
	var sur := CityGrid.lift(CityGrid.helipad())
	losa(sur, 0.0, false)
	_pon("cobre", sur + Vector3.UP * 0.05, 0.0)
	if Ensanche.enabled:
		var risco := Ensanche.HELIPUERTO
		_pon("obsidiana", Vector3(risco.x, CityGrid.ground_y(risco.x, risco.y) + 0.7, risco.y), -0.9)
		_pon("mosco", losa(CityGrid.lift(Vector3(-466.0, 0.0, 240.0)), 0.0), 0.6)
	# Isla Plata: la azotea de la Aguja, a la que sube el elevador del mirador, y la playa
	if Isla.enabled:
		_pon("canal8", Vector3(975.0, CityGrid.ground_y(975.0, -25.0) + 126.1, -25.0), PI * 0.5)
		_pon("gaviota", losa(CityGrid.lift(Vector3(1002.0, 0.0, 184.0)), 0.0), PI)
	# Isla Brasa: el círculo de la Base Cuervo y la costa junto al autódromo
	if Volcan.enabled:
		var base := Volcan.site_frame("base")
		_pon("jaguar", base * Vector3(-46.0, 0.14, 4.0), base.basis.get_euler().y - PI * 0.5)
		_pon("mula", losa(CityGrid.lift(Vector3(683.0, 0.0, 1749.0)), 0.0, true, 19.0), 0.0)
	if Cardenillo.enabled:
		var h := Cardenillo.lugar("helipuerto")
		_pon("mosco", Vector3(h.x, CityGrid.ground_y(h.x, h.y) + 0.27, h.y), 0.0)


func _pon(modelo: String, piso: Vector3, giro: float) -> void:
	var heli := FlyableHelicopter.new()
	heli.modelo = modelo
	heli.position = piso + Vector3.UP * (FlyableHelicopter.SKIDS + 0.02)
	heli.rotation.y = giro
	add_child(heli)
	lista.append(heli)


## El que se puede abordar desde ese punto, o null
func al_alcance(punto: Vector3) -> FlyableHelicopter:
	for heli in lista:
		if heli.global_position.distance_squared_to(punto) < 100.0 and heli.alcanza(punto):
			return heli
	return null


func _physics_process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = 0.4
	var aqui := player.global_position
	var descarga := Ajustes.num("helicoptero_cobre", "regresa_a_metros")
	for heli in lista:
		if heli.piloted:
			continue
		var lejos := heli.global_position.distance_to(aqui)
		if heli.wrecked:
			if heli.listo_para_volver() and _lugar_libre(heli):
				heli.regresa()
			continue
		if lejos > descarga and heli.fuera_de_lugar() and not _se_nota(heli.home.origin, aqui) and _lugar_libre(heli):
			heli.regresa()
			lejos = heli.global_position.distance_to(aqui)
		heli.visible = lejos < SE_VE
		heli.descansa(lejos > DUERME)


## Aparecería frente al jugador
func _se_nota(lugar: Vector3, aqui: Vector3) -> bool:
	var camara := get_viewport().get_camera_3d()
	var lejos := lugar.distance_to(aqui)
	return lejos < 30.0 or (lejos < 200.0 and camera_ve(camara, lugar))


func camera_ve(camara: Camera3D, lugar: Vector3) -> bool:
	return camara != null and camara.is_position_in_frustum(lugar)


func _lugar_libre(heli: FlyableHelicopter) -> bool:
	for otro in lista:
		if otro != heli and not otro.wrecked and otro.global_position.distance_to(heli.home.origin) < 12.0:
			return false
	_hueco.transform = heli.home
	_hueco.exclude = [heli.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(_hueco, 1).is_empty()


## Losa con la H. Devuelve el punto donde se posan los patines
func losa(centro: Vector3, giro: float, firme := true, lado := LADO_LOSA) -> Vector3:
	var alto := centro.y
	if firme:
		for i in 5:
			for j in 5:
				alto = maxf(alto, CityGrid.ground_y(centro.x + (i - 2) * lado * 0.25, centro.z + (j - 2) * lado * 0.25))
		alto += 0.08
	else:
		alto += 0.05
	var material := ShaderMaterial.new()
	material.shader = LOSA
	material.set_shader_parameter("lado", lado)
	var caja := BoxMesh.new()
	caja.size = Vector3(lado, 1.6 if firme else 0.05, lado)
	caja.material = material
	var pieza := MeshInstance3D.new()
	pieza.mesh = caja
	pieza.position = Vector3(centro.x, alto - caja.size.y * 0.5, centro.z)
	pieza.rotation.y = giro
	pieza.visibility_range_end = 700.0
	pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pieza)
	if firme:
		var cuerpo := StaticBody3D.new()
		cuerpo.collision_layer = 1
		cuerpo.collision_mask = 0
		var forma := CollisionShape3D.new()
		var bloque := BoxShape3D.new()
		bloque.size = caja.size
		forma.shape = bloque
		cuerpo.add_child(forma)
		pieza.add_child(cuerpo)
	return Vector3(centro.x, alto, centro.z)
