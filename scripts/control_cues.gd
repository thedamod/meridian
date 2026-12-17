extends Node2D
# Distinct bitmap prompts for each mechanic, including gamepad shoulders/triggers.
const GLYPHS = {
	"E": ["111","100","110","100","111"], "F": ["111","100","110","100","100"],
	"Q": ["111","101","101","111","001"], "C": ["111","100","100","100","111"],
	"R": ["110","101","110","101","101"], "B": ["110","101","110","101","110"],
	"L": ["100","100","100","100","111"], "T": ["111","010","010","010","010"],
	"Y": ["101","101","010","010","010"]}
func _process(_delta: float) -> void: queue_redraw()
func draw_key(world_point: Vector2, label: String) -> void:
	var center := to_local(world_point).round()
	var width := 12.0 * label.length() + 12
	draw_rect(Rect2(center - Vector2(width / 2 + 2, 12), Vector2(width + 4, 25)), Color("b8c2d6"))
	draw_rect(Rect2(center - Vector2(width / 2, 10), Vector2(width, 21)), Color("242a34"))
	for k in label.length():
		var pixels: Array = GLYPHS[label[k]]
		for y in 5:
			for x in 3:
				if pixels[y][x] == "1": draw_rect(Rect2(center + Vector2(k * 12 + x * 3 - width / 2 + 6, y * 3 - 7), Vector2(3, 3)), Color.WHITE)
func _draw() -> void:
	var player = get_parent()
	var pad: bool = player.controller_active
	if player.state == player.State.AIM_LAUNCH: return
	for launch in get_tree().get_nodes_in_group("launch_pads"):
		if global_position.distance_to(launch.global_position) < 80 and launch.overlaps_body(player):
			draw_key(launch.global_position + Vector2(0, -53), "Y" if pad else "F")
	var hook = player.get_hook_candidate()
	if is_instance_valid(hook): draw_key(hook.global_position + Vector2(0, -40), "RT" if pad else "E")
	var anchor = player.get_anchor_candidate()
	if is_instance_valid(anchor): draw_key(anchor.global_position + Vector2(0, -40), "RB" if pad else "Q")
	if player.on_walkable_surface or player._touching_adhesive():
		draw_key(player.global_position + Vector2(0, -52), "LB" if pad else "C")
	for cube in get_tree().get_nodes_in_group("carryables"):
		if global_position.distance_to(cube.global_position) < 55:
			draw_key(cube.global_position + Vector2(0, -36), "Y" if pad else "F")
