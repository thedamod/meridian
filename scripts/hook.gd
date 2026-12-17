@tool
extends Node2D
@export var range := 360.0
func _ready() -> void:
	add_to_group("hooks")
	queue_redraw()
func _draw() -> void:
	var color := Color(0.66, 0.60, 0.82, 0.7)
	draw_arc(Vector2.ZERO, range, 0, TAU, 80, Color(0.66, 0.60, 0.82, 0.07), 1.0, true)
	draw_polyline(PackedVector2Array([Vector2(0, -17), Vector2(13, 0), Vector2(0, 17), Vector2(-13, 0), Vector2(0, -17)]), color, 1.5, true)
	draw_polyline(PackedVector2Array([Vector2(0, -6), Vector2(5, 0), Vector2(0, 6), Vector2(-5, 0), Vector2(0, -6)]), color, 1.0, true)
