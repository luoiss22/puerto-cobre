class_name VehicleDefinition
extends Resource

@export var title: String = "COBRE GT"
@export var model: PackedScene
@export var detail_range: float = 0.0
@export var merge_distant := false
@export var collision_size: Vector3 = Vector3(1.95, 1.43, 4.5)
@export var wheel_radius: float = 0.33
@export var top_speed: float = 29.0
@export var acceleration: float = 17.0
@export_range(600.0, 4000.0, 10.0) var mass_kg: float = 1350.0
