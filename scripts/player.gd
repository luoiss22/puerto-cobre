class_name PlayerController
extends CharacterBody3D

@export var walk_speed: float = 4.8
@export var run_speed: float = 8.0
@export var acceleration: float = 24.0
@export var jump_speed: float = 6.0

var view_camera: Camera3D
var _clips: Dictionary = {}
var _active_animation: StringName
var _coyote_time: float = 0.0
var _jump_buffer: float = 0.0

@onready var visual: Node3D = $Visual
@onready var body_shape: CollisionShape3D = $CollisionShape3D
@onready var animator: AnimationPlayer = $Visual/Model.find_child("AnimationPlayer", true, false)


func _ready() -> void:
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	for clip in animator.get_animation_list():
		for suffix in ["Idle", "Walk", "Run", "Jump", "RunningJump"]:
			if String(clip).ends_with("Man_" + suffix):
				_clips[suffix] = clip
				if suffix in ["Idle", "Walk", "Run"]:
					animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_play_animation("Idle")


func _physics_process(delta: float) -> void:
	var input_axis := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var forward := -view_camera.global_basis.z
	var right := view_camera.global_basis.x
	forward.y = 0.0
	right.y = 0.0
	var direction := (right.normalized() * input_axis.x - forward.normalized() * input_axis.y)
	var speed := run_speed if Input.is_action_pressed("sprint") else walk_speed
	var grip := acceleration if is_on_floor() else acceleration * 0.45
	velocity.x = move_toward(velocity.x, direction.x * speed, grip * delta)
	velocity.z = move_toward(velocity.z, direction.z * speed, grip * delta)
	_coyote_time = 0.12 if is_on_floor() else maxf(0.0, _coyote_time - delta)
	_jump_buffer = 0.12 if Input.is_action_just_pressed("jump_brake") else maxf(0.0, _jump_buffer - delta)
	if _jump_buffer > 0.0 and _coyote_time > 0.0:
		velocity.y = jump_speed
		_jump_buffer = 0.0
		_coyote_time = 0.0
	elif is_on_floor():
		velocity.y = -0.5
	else:
		var gravity := 18.0
		if velocity.y > 0.0 and not Input.is_action_pressed("jump_brake"):
			gravity *= 2.2
		velocity.y -= gravity * delta
	move_and_slide()
	if direction.length_squared() > 0.01:
		var heading := atan2(-direction.x, -direction.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, heading, 1.0 - exp(-14.0 * delta))
	_update_animation()


func _update_animation() -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor():
		_play_animation("RunningJump" if speed > 3.0 else "Jump")
	elif speed > 5.5:
		_play_animation("Run")
	elif speed > 0.2:
		_play_animation("Walk")
	else:
		_play_animation("Idle")


func _play_animation(suffix: String) -> void:
	var clip: StringName = _clips[suffix]
	if clip != _active_animation:
		animator.play(clip, 0.18)
		_active_animation = clip


func sit_in_vehicle() -> void:
	velocity = Vector3.ZERO
	visible = false
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0


func stand_at(exit_position: Vector3) -> void:
	global_position = exit_position
	velocity = Vector3.ZERO
	_jump_buffer = 0.0
	visible = true
	collision_layer = 4
	collision_mask = 3
	set_physics_process(true)
	reset_physics_interpolation()
