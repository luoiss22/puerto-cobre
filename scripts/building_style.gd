class_name BuildingStyle
extends Resource

@export var title: String
@export_range(1, 8) var floors: int = 3
@export_range(3, 4) var columns: int = 4
@export_range(3, 4) var depth_columns: int = 4
@export var window_module: StringName = &"ApartmentWindowLarge"
@export var door_module: StringName = &"ApartmentDoor"
@export var cornice_module: StringName = &"ApartmentCornice"
