extends Node2D
func _process(_delta: float) -> void:
	queue_redraw()
func _draw() -> void:
	var player = get_parent()
	if player.state != player.State.AIM_LAUNCH or not is_instance_valid(player.aim_pad):
		return
	var origin: Vector2 = to_local(player.aim_pad.global_position + Vector2(0, -18))
	var dir: Vector2 = player.aim_direction
	var end := origin + dir * 100.0
	var side := Vector2(-dir.y, dir.x)
	var color := Color(0.67, 0.77, 1.0, 0.9)
	draw_arc(origin, 32, 0, TAU, 40, Color(0.67, 0.77, 1.0, 0.45), 1.0, true)
	draw_line(origin + dir * 30, end, color, 2.0)
	draw_line(end, end - dir * 14 + side * 8, color, 1.5)
	draw_line(end, end - dir * 14 - side * 8, color, 1.5)
