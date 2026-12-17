extends Node2D
func _process(_delta: float) -> void:
	queue_redraw()
func _draw() -> void:
	var player = get_parent()
	if player.state == player.State.HOOK_PULL and is_instance_valid(player.hook_target):
		var end: Vector2 = to_local(player.hook_target.global_position)
		draw_line(Vector2.ZERO, end, Color(0.67, 0.77, 1.0, 0.9), 2.0, true)
