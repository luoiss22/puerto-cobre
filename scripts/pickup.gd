class_name Pickup
extends Area3D

## Objetos de vida, blindaje, armas y munición que reaparecen después de tomarlos

var kind: String = "vida"
var _visual: Node3D
var _available: bool = true
var _respawn_time: float = 0.0
var _age: float = 0.0

var is_available: bool:
	get:
		return _available


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_layer = 0
	collision_mask = 4
	var collider := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	collider.shape = sphere
	collider.position.y = 1.0
	add_child(collider)
	_visual = Node3D.new()
	add_child(_visual)
	var badge := Label3D.new()
	badge.font = preload("res://assets/fonts/barlow-condensed.ttf")
	badge.font_size = 96
	badge.pixel_size = 0.0028
	badge.outline_size = 16
	badge.outline_modulate = Color("10232c")
	badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	badge.visibility_range_end = 30.0
	match kind:
		"vida":
			badge.text = "+"
			badge.modulate = Color("7eefb2")
		"blindaje":
			badge.text = "BLINDAJE"
			badge.pixel_size = 0.0015
			badge.modulate = Color("78caff")
		"municion":
			badge.text = "III"
			badge.modulate = Color("ffe998")
		_:
			badge.text = kind.to_upper()
			badge.modulate = Color("e1b3ff")
			badge.pixel_size = 0.0015
	_visual.add_child(badge)
	body_entered.connect(_on_body_entered)
	add_to_group("pickups")


func _process(delta: float) -> void:
	_age += delta
	if not _available:
		_respawn_time -= delta
		if _respawn_time <= 0.0:
			_available = true
			_visual.visible = true
		return
	_visual.position.y = 0.36 + sin(_age * 2.4) * 0.035
	for body in get_overlapping_bodies():
		_on_body_entered(body)


func _on_body_entered(body: Node3D) -> void:
	if not _available or not body is PlayerController:
		return
	if (body as PlayerController).collect(kind):
		_available = false
		_visual.visible = false
		_respawn_time = Ajustes.num("mapa", "segundos_reaparicion_objetos")
