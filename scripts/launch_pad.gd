@tool
extends Area2D
@export var direction := Vector2.UP
@export var speed := 1100.0
func _ready() -> void:
	add_to_group("launch_pads")
	queue_redraw()
func _draw() -> void:
	var pale := Color(0.67, 0.77, 1.0, 0.72)
	var triangle := PackedVector2Array([Vector2(-18, -32), Vector2(18, -32), Vector2(0, -3), Vector2(-18, -32)])
	draw_polyline(triangle, pale, 1.5, true)
	draw_polyline(PackedVector2Array([Vector2(-5, -25), Vector2(5, -25), Vector2(0, -16), Vector2(-5, -25)]), pale, 1.0, true)
func activate(body: Node2D) -> void:
	if body.has_method("start_launch_aim"):
		body.start_launch_aim(direction, speed, self)
