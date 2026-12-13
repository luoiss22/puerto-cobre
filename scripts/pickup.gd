class_name Pickup
extends Area3D

## Objetos de vida, blindaje, armas y munición que reaparecen después de tomarlos

var kind: String = "vida"
var _visual: Node3D
var _available: bool = true
var _player: PlayerController
var _on_screen := false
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
	_visual.position.y = 0.36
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
	set_process(false)
	var notifier := VisibleOnScreenNotifier3D.new()
	notifier.aabb = AABB(Vector3(-0.75, 0.0, -0.75), Vector3(1.5, 0.75, 1.5))
	notifier.screen_entered.connect(_set_on_screen.bind(true))
	notifier.screen_exited.connect(_set_on_screen.bind(false))
	add_child(notifier)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	add_to_group("pickups")


func _set_on_screen(value: bool) -> void:
	_on_screen = value
	set_process(_available and (_on_screen or is_instance_valid(_player)))


func _process(delta: float) -> void:
	if _on_screen:
		_age += delta
		_visual.position.y = 0.36 + sin(_age * 2.4) * 0.035
	# Si llegó con la vida llena, puede necesitar el botiquín sin salir del área.
	if is_instance_valid(_player):
		_try_collect()


func _on_body_entered(body: Node3D) -> void:
	if body is PlayerController:
		_player = body
		if _available:
			set_process(true)
			_try_collect()


func _on_body_exited(body: Node3D) -> void:
	if body == _player:
		_player = null
		set_process(_available and _on_screen)


func _try_collect() -> void:
	if not _player.collect(kind):
		return
	_available = false
	_visual.hide()
	set_process(false)
	var delay := Ajustes.num("mapa", "segundos_reaparicion_objetos")
	get_tree().create_timer(maxf(delay, 0.0), false).timeout.connect(_respawn)


func _respawn() -> void:
	_available = true
	_visual.show()
	set_process(_on_screen or is_instance_valid(_player))
