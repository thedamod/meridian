@tool
extends Node2D
# Curve points are local; gravity follows the baked tangent through the tube.
@export var curve: Curve2D
@export var width := 75.0
@export var priority := 2
@export var travel_speed := 400.0
@export var centering_speed := 8.0
var kind := 2

func _ready() -> void:
	add_to_group("gravity_sources")
	z_index = -1
	queue_redraw()

func contains_point(point: Vector2, margin: float = 0.0) -> bool:
	if curve == null or curve.point_count < 2:
		return false
	var local := to_local(point)
	return curve.get_closest_point(local).distance_to(local) <= width * 0.5 + margin

func direction_at(point: Vector2) -> Vector2:
	var offset := curve.get_closest_offset(to_local(point))
	var length := curve.get_baked_length()
	var from := curve.sample_baked(maxf(0.0, offset - 4.0))
	var to := curve.sample_baked(minf(length, offset + 4.0))
	return (to - from).rotated(global_rotation).normalized()

func _draw() -> void:
	if curve == null or curve.point_count < 2:
		return
	var points := curve.get_baked_points()
	draw_polyline(points, Color(0.66, 0.60, 0.82, 0.08), width, true)
	draw_polyline(points, Color(0.66, 0.60, 0.82, 0.25), 2.0, true)
	var length := curve.get_baked_length()
	var offset := 25.0
	while offset < length - 15.0:
		var p := curve.sample_baked(offset)
		var d := (curve.sample_baked(minf(length, offset + 3)) - curve.sample_baked(maxf(0, offset - 3))).normalized()
		var side := Vector2(-d.y, d.x)
		for i in 4:
			for sign_side in [-1, 1]:
				var block := (p - d * float(i) * 4.0 + side * float(i * sign_side) * 4.0).round()
				draw_rect(Rect2(block - Vector2(2, 2), Vector2(4, 4)), Color(0.66, 0.60, 0.82, 0.5))
		offset += 70.0
