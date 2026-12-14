extends Node3D
## Armería Cobre: un puesto en el parque más cercano al inicio. Delante hay
## cuatro tapetes en fila; párate en uno a pie y pulsa S para comprar.

const PAD_RADIUS := 1.1
const ITEMS := [
	{"id": "chaleco", "label": "CHALECO", "price": "precio_chaleco", "color": Color("7fb6ff")},
	{"id": "botiquin", "label": "BOTIQUÍN", "price": "precio_botiquin", "color": Color("ff8a7a")},
	{"id": "parque", "label": "PARQUE", "price": "precio_parque", "color": Color("ffd36c")},
	{"id": "rifle", "label": "RIFLE", "price": "precio_rifle", "color": Color("9ce8c9")},
]

var _pads: Array[Vector3] = []
var _material := StandardMaterial3D.new()


func _ready() -> void:
	var best := Vector2.ZERO
	var best_distance := INF
	for center in CityGrid.block_centers():
		if CityGrid.is_park(center) and center.length() < best_distance:
			best_distance = center.length()
			best = center
	if best_distance == INF:
		hide()
		return
	# Sobre el brazo sur del andador, con el puesto al fondo mirando a la fuente
	# Se asienta en el terreno y se inclina con la pendiente de la plaza
	position = CityGrid.lift(Vector3(best.x, 0.0, best.y))
	basis = Basis(Quaternion(Vector3.UP, CityTerrain.normal_at(best.x, best.y + 10.0)))
	_material.vertex_color_use_as_albedo = true
	_build_stall()
	for index in ITEMS.size():
		var item: Dictionary = ITEMS[index]
		var local := Vector3(0.0, 0.0, 5.6 + float(index) * 2.3)
		_pads.append(to_global(local))
		var pad := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = PAD_RADIUS - 0.15
		disc.bottom_radius = PAD_RADIUS - 0.15
		disc.height = 0.04
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = item["color"]
		disc.material = paint
		pad.mesh = disc
		pad.position = local + Vector3.UP * 0.13
		pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pad)
		# Letrero pintado sobre el tapete, legible al caminar desde la fuente hacia el puesto
		var sign := Label3D.new()
		sign.text = "%s\n$%d" % [item["label"], price(index)]
		sign.font = preload("res://assets/fonts/barlow-condensed.ttf")
		sign.font_size = 40
		sign.pixel_size = 0.0075
		sign.outline_size = 0
		sign.modulate = Color("1c2326")
		sign.shaded = false
		sign.visibility_range_end = 45.0
		sign.transform = Transform3D(Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0)), local + Vector3.UP * 0.16)
		add_child(sign)


func _build_stall() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector3(0.0, 0.0, 15.0)
	add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.6, 2.6, 1.2)
	shape.shape = box
	shape.position = Vector3(0.0, 1.3, 0.0)
	body.add_child(shape)
	var parts := [
		[Vector3(3.6, 1.1, 1.2), Vector3(0.0, 0.55, 0.0), Color("3a4a50")],
		[Vector3(3.8, 0.12, 1.4), Vector3(0.0, 1.16, 0.0), Color("c9b48f")],
		[Vector3(0.12, 1.4, 0.12), Vector3(-1.7, 1.9, 0.5), Color("2e2c2a")],
		[Vector3(0.12, 1.4, 0.12), Vector3(1.7, 1.9, 0.5), Color("2e2c2a")],
		[Vector3(3.6, 1.4, 0.1), Vector3(0.0, 1.9, 0.55), Color("2b3a40")],
		[Vector3(4.2, 0.14, 2.0), Vector3(0.0, 2.66, -0.1), Color("1f7a6a")],
	]
	for part: Array in parts:
		var mesh := MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = part[0]
		var paint := StandardMaterial3D.new()
		paint.albedo_color = part[2]
		paint.roughness = 0.8
		cube.material = paint
		mesh.mesh = cube
		mesh.position = part[1]
		body.add_child(mesh)
	var sign := Label3D.new()
	sign.text = "ARMERÍA COBRE"
	sign.font = preload("res://assets/fonts/barlow-condensed.ttf")
	sign.font_size = 64
	sign.pixel_size = 0.009
	sign.outline_size = 8
	sign.modulate = Color("f4ead6")
	sign.position = Vector3(0.0, 3.1, -0.2)
	sign.rotation.y = PI
	sign.visibility_range_end = 90.0
	body.add_child(sign)


func price(index: int) -> int:
	return Ajustes.entero("cartera", ITEMS[index]["price"])


func entrance() -> Vector3:
	return _pads[0] if not _pads.is_empty() else global_position


## Índice del tapete donde está parado el jugador, o -1
func pad_at(point: Vector3) -> int:
	for index in _pads.size():
		var pad := _pads[index]
		if Vector2(point.x - pad.x, point.z - pad.z).length() < PAD_RADIUS and absf(point.y - pad.y) < 1.5:
			return index
	return -1


func prompt(index: int) -> String:
	return "S   COMPRAR %s   $%d" % [ITEMS[index]["label"], price(index)]


## Intenta la compra y devuelve el aviso para el jugador
func buy(index: int, player: PlayerController, wallet, stars: int) -> String:
	if stars > 0:
		return "No atienden con la policía encima"
	var item: Dictionary = ITEMS[index]
	var cost := price(index)
	var weapons := player.weapons
	match String(item["id"]):
		"chaleco":
			if player.armor >= player.max_armor:
				return "Ya traes el chaleco completo"
		"botiquin":
			if player.health >= player.max_health:
				return "Ya tienes la vida completa"
		"parque":
			var missing := false
			for id: String in weapons.ammo.keys():
				if id != "punos" and weapons.ammo[id] < int(weapons.stat(id, "municion_maxima")):
					missing = true
			if not missing:
				return "Tus armas ya están llenas" if weapons.ammo.size() > 1 else "No traes armas que cargar"
		"rifle":
			if weapons.ammo.has("rifle"):
				return "Ya tienes el rifle; el parque lo recarga"
	if not wallet.can_pay(cost):
		return "%s cuesta $%d   ·   Te faltan $%d" % [String(item["label"]).capitalize(), cost, cost - int(wallet.money)]
	wallet.take(cost)
	match String(item["id"]):
		"chaleco":
			player.armor = player.max_armor
		"botiquin":
			player.health = player.max_health
		"parque":
			for id: String in weapons.ammo.keys():
				if id != "punos":
					weapons.ammo[id] = int(weapons.stat(id, "municion_maxima"))
		"rifle":
			weapons.collect("rifle")
	return "%s   ·   -$%d" % [String(item["label"]).capitalize(), cost]
