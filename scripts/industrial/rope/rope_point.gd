@tool
class_name IndustrialRopePoint
extends Resource
## A point refers to an earlier point, making a chain or a branching cable.
@export var parent_index: int = -1
@export_range(1.0, 256.0, 1.0, "or_greater") var distance: float = 24.0
## Direction from parent in degrees: 90 hangs down in Godot coordinates.
@export_range(-180.0, 180.0, 1.0) var desired_angle_degrees: float = 90.0
@export var fixed: bool = false
