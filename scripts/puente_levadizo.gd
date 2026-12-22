extends Node3D

## Puente levadizo de la costera sobre el canal de la marina. Dos hojas con avenida, ciclovía y
## andador. Se levanta solo cuando no hay coches ni gente cerca, baja plumas con choque y deja
## pasar una lancha que entra o sale de la dársena.

const GIRO := 1.08
const PIVOTE := 11.2
const LARGO := PIVOTE
const ESPERA := 75.0
const LEJOS := 640.0

enum Fase { ABAJO, PLUMAS, SUBE, CRUCE, BAJA }

var _hojas: Array[AnimatableBody3D] = []
var _plumas: Array[Node3D] = []
var _topes: Array[CollisionShape3D] = []
var _lancha: MeshInstance3D
var _fase := Fase.ABAJO
var _reloj := 20.0
var _abierto := 0.0
var _sale := true
var _rumbo := 1.0
var _luces: Array[MeshInstance3D] = []
var _rojo := StandardMaterial3D.new()


func build() -> void:
	position = Vector3(Costa.PUENTE_X, 0.0, Costa.CANAL_Z)
	_rojo.albedo_color = Color("7a1d16")
	_rojo.emission = Color("ff3b26")
	for lado: float in [-1.0, 1.0]:
		_hoja(lado)
	_torres()
	for lado: float in [-1.0, 1.0]:
		var tope := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(Costa.PUENTE_HALF * 2.0, 2.4, 0.5)
		tope.shape = caja
		tope.position = Vector3(0, 1.2, lado * 16.4)
		tope.disabled = true
		var body := StaticBody3D.new()
		body.add_child(tope)
		add_child(body)
		_topes.append(tope)
	_lancha = MeshInstance3D.new()
	_lancha.mesh = KitCatalog.mesh("barco_028")
	_lancha.material_override = KitCatalog.material("barco_028")
	_lancha.visible = false
	_lancha.set_meta("movil", true)
	add_child(_lancha)


func _caja(g: GeoBatch, p: Vector3, size: Vector3, color: String, solid := false) -> void:
	g.box(size, Transform3D(Basis.IDENTITY, p), g.material(Color(color)), solid)


## Hoja con el origen en su eje de giro; se extiende hacia el centro del canal
func _hoja(lado: float) -> void:
	var hoja := AnimatableBody3D.new()
	hoja.sync_to_physics = false
	hoja.position = Vector3(0, 0.04, lado * PIVOTE)
	add_child(hoja)
	_hojas.append(hoja)
	var g := GeoBatch.new()
	var medio := -lado * LARGO * 0.5
	var ancho := Costa.PUENTE_HALF * 2.0
	_caja(g, Vector3(0, -0.22, medio), Vector3(ancho, 0.44, LARGO - 0.05), "7d8a8c")
	# Avenida al poniente, ciclovía y andador al oriente
	_caja(g, Vector3(-3.5, 0.012, medio), Vector3(14.6, 0.03, LARGO - 0.05), "3a4549")
	for x: float in [-0.18, 0.18]:
		_caja(g, Vector3(-3.5 + x, 0.03, medio), Vector3(0.12, 0.02, LARGO - 0.05), "e6c786")
	_caja(g, Vector3(8.7, 0.012, medio), Vector3(3.2, 0.03, LARGO - 0.05), "a8503a")
	_caja(g, Vector3(6.0, 0.35, medio), Vector3(0.35, 0.7, LARGO - 0.05), "e0ae2c")
	for x: float in [-ancho * 0.5 + 0.15, ancho * 0.5 - 0.15]:
		for y: float in [0.55, 1.05]:
			_caja(g, Vector3(x, y, medio), Vector3(0.1, 0.09, LARGO - 0.1), "f0e8d2")
		for k in 6:
			_caja(g, Vector3(x, 0.55, -lado * (0.6 + k * 2.0)), Vector3(0.12, 1.1, 0.12), "f0e8d2")
	for x: float in [-9.0, -4.0, 1.0, 6.0, 10.0]:
		_caja(g, Vector3(x, -0.62, medio), Vector3(0.4, 0.5, LARGO - 0.6), "2b5a61")
	g.commit(hoja, 420.0, true).set_meta("movil", true)
	for pieza: Array in [[Vector3(ancho, 0.44, LARGO - 0.02), Vector3(0, -0.22, medio)],
			[Vector3(0.3, 1.2, LARGO), Vector3(-ancho * 0.5 + 0.15, 0.6, medio)], [Vector3(0.3, 1.2, LARGO), Vector3(ancho * 0.5 - 0.15, 0.6, medio)],
			[Vector3(0.35, 0.7, LARGO), Vector3(6.0, 0.35, medio)]]:
		var caja := BoxShape3D.new()
		caja.size = pieza[0]
		var choque := CollisionShape3D.new()
		choque.shape = caja
		choque.position = pieza[1]
		hoja.add_child(choque)


func _torres() -> void:
	var g := GeoBatch.new()
	for lado: float in [-1.0, 1.0]:
		# Estribo entre la calle y el eje de giro
		_caja(g, Vector3(0, -0.2, lado * 12.4), Vector3(24, 0.46, 2.5), "8c8a82", true)
		_caja(g, Vector3(-3.5, 0.04, lado * 12.4), Vector3(14.6, 0.03, 2.5), "3a4549")
		for x: float in [-13.4, 13.4]:
			_caja(g, Vector3(x, 3.6, lado * 12.6), Vector3(2.4, 7.6, 2.4), "ede1bc", true)
			_caja(g, Vector3(x, 7.6, lado * 12.6), Vector3(2.9, 0.4, 2.9), "b4502e")
			g.prism(Vector3(2.9, 1.6, 2.9), Transform3D(Basis.IDENTITY, Vector3(x, 8.6, lado * 12.6)), g.material(Color("b4502e")))
			for y: float in [3.0, 5.6]:
				_caja(g, Vector3(x, y, lado * 13.82), Vector3(1.1, 1.2, 0.06), "244254")
				_caja(g, Vector3(x, y, lado * 11.38), Vector3(1.1, 1.2, 0.06), "244254")
			var foco := MeshInstance3D.new()
			var esfera := SphereMesh.new()
			esfera.radius = 0.24
			esfera.height = 0.48
			foco.mesh = esfera
			foco.material_override = _rojo
			foco.position = Vector3(x, 2.6, lado * 13.95)
			add_child(foco)
			_luces.append(foco)
		# Pluma que gira desde la torre del poniente y cubre los dos carriles
		var pluma := Node3D.new()
		pluma.position = Vector3(-11.6, 1.1, lado * 14.4)
		pluma.rotation.z = PI * 0.47
		add_child(pluma)
		_plumas.append(pluma)
		var p := GeoBatch.new()
		for i in 8:
			_caja(p, Vector3(1.0 + i * 1.9, 0, 0), Vector3(1.9, 0.18, 0.12), "d7422c" if i % 2 else "f5f0e2")
		_caja(p, Vector3(-0.5, 0, 0), Vector3(1.4, 0.5, 0.4), "2a3338")
		p.commit(pluma, 260.0, true).set_meta("movil", true)
		_caja(g, Vector3(-11.6, 0.6, lado * 14.4), Vector3(0.5, 1.2, 0.5), "2a3338", true)
	g.text("PUENTE DE LA MARINA", 0.62, 0.04, Transform3D(Basis(Vector3.UP, PI), Vector3(13.4, 6.9, -13.9)).scaled_local(Vector3(0.38, 0.8, 1.0)), g.material(Color("244254")))
	g.commit(self, 460.0, true)


func _libre() -> bool:
	for grupo: String in ["driveable_cars", "pedestrians"]:
		for node in get_tree().get_nodes_in_group(grupo):
			var item := node as Node3D
			if item == null or not item.visible:
				continue
			var d := item.global_position - global_position
			if absf(d.x) < 15.0 and absf(d.z) < (30.0 if grupo == "driveable_cars" else 19.0) and absf(d.y) < 6.0:
				return false
	var player := get_tree().current_scene.find_child("Player", true, false) as Node3D
	if player != null:
		var d := player.global_position - global_position
		if absf(d.x) < 14.0 and absf(d.z) < 18.0 and absf(d.y) < 5.0:
			return false
	return true


func _physics_process(delta: float) -> void:
	if _hojas.is_empty():
		return
	var camera := get_viewport().get_camera_3d()
	if _fase == Fase.ABAJO and (camera == null or camera.global_position.distance_to(global_position) > LEJOS):
		return
	_reloj -= delta
	match _fase:
		Fase.ABAJO:
			if _reloj <= 0.0:
				if _libre():
					_fase = Fase.PLUMAS
					_reloj = 2.4
					for tope in _topes:
						tope.set_deferred("disabled", false)
					_rojo.emission_enabled = true
				else:
					_reloj = 2.0
		Fase.PLUMAS:
			_mover_plumas(1.0 - _reloj / 2.4)
			if _reloj <= 0.0:
				_fase = Fase.SUBE
				_rumbo = 1.0 if _sale else -1.0
				_lancha.visible = true
				_lancha.position = Vector3(-46.0 if _sale else 190.0, Isla.SEA_Y - 0.3, 0)
		Fase.SUBE:
			_abierto = minf(1.0, _abierto + delta / 5.0)
			_inclinar()
			if _abierto >= 1.0:
				_fase = Fase.CRUCE
		Fase.CRUCE:
			if _lancha.position.x * _rumbo > 24.0:
				_fase = Fase.BAJA
		Fase.BAJA:
			_abierto = maxf(0.0, _abierto - delta / 5.0)
			_inclinar()
			_mover_plumas(clampf(_abierto * 3.0, 0.0, 1.0))
			if _abierto <= 0.0:
				_fase = Fase.ABAJO
				_reloj = ESPERA
				_sale = not _sale
				for tope in _topes:
					tope.set_deferred("disabled", true)
				_rojo.emission_enabled = false
	_navegar(delta)


func _mover_plumas(t: float) -> void:
	for pluma in _plumas:
		pluma.rotation.z = lerpf(PI * 0.47, 0.0, smoothstep(0.0, 1.0, t))


func _inclinar() -> void:
	var angulo := GIRO * smoothstep(0.0, 1.0, _abierto)
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		_hojas[i].rotation.x = angulo * lado


## La lancha espera a que las hojas estén arriba, cruza y se pierde en mar abierto o en la dársena
func _navegar(delta: float) -> void:
	if not _lancha.visible:
		return
	var x := _lancha.position.x
	var espera := _fase == Fase.SUBE and _abierto < 0.8 and x * _rumbo > -24.0
	if not espera:
		x += _rumbo * 6.5 * delta
	if x > 200.0 or x < -47.0:
		_lancha.visible = false
	_lancha.position = Vector3(x, Isla.SEA_Y - 0.3 + 0.08 * sin(Time.get_ticks_msec() * 0.0016), 0)
	_lancha.rotation = Vector3(0, _rumbo * PI * 0.5, 0.04 * sin(Time.get_ticks_msec() * 0.0011))
