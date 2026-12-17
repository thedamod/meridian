@tool
extends Node2D

@export var enabled := true:
	set(value):
		enabled = value
		queue_redraw()

@export_enum("Directional", "Anchor") var kind := 0:
	set(value):
		kind = value
		queue_redraw()
@export var size := Vector2(260, 180):
	set(value):
		size = value
		queue_redraw()
@export var radius := 220.0:
	set(value):
		radius = value
		queue_redraw()
@export var direction := Vector2.UP
@export var priority := 0
var phase := 0.0

func _ready() -> void:
	add_to_group("gravity_sources")
	z_index = 2 if kind == 1 else -1
	queue_redraw()

func _process(delta: float) -> void:
	if not Engine.is_editor_hint():
		phase = fmod(phase + delta * 35.0, 64.0)
		queue_redraw()

func is_engaged() -> bool:
	if Engine.is_editor_hint() or not enabled or kind != 1 or not is_inside_tree():
		return false
	for player in get_tree().get_nodes_in_group("players"):
		if player.get("engaged_anchor") == self:
			return true
	return false

func contains_point(point: Vector2, margin: float = 0.0) -> bool:
	if not enabled:
		return false
	var local := to_local(point)
	if kind == 1:
		return local.length() <= radius + margin
	return Rect2(-size / 2.0, size).grow(margin).has_point(local)

func direction_at(point: Vector2) -> Vector2:
	if kind == 1:
		return (global_position - point).normalized()
	return direction.rotated(global_rotation).normalized()

# Two block-built chevrons. Integer rectangles keep the icon pixel crisp.
func arrow(at: Vector2, dir: Vector2, _length: float, color: Color) -> void:
	var angle := roundf(dir.angle() / (PI / 2.0)) * (PI / 2.0)
	var forward := Vector2.from_angle(angle).round()
	var side := Vector2(-forward.y, forward.x)
	var pixel := 4.0
	for chevron in 2:
		for step in 4:
			for sign_side in [-1, 1]:
				var point := at + forward * (float(chevron) * -16.0 - float(step) * pixel + 10.0) + side * float(sign_side * step) * pixel
				draw_rect(Rect2(point.round() - Vector2(2, 2), Vector2(4, 4)), color)

func _draw() -> void:
	if not enabled: return
	var pale := Color(0.67, 0.77, 1.0, 0.5) if kind == 1 else Color(0.66, 0.60, 0.82, 0.5)
	pale.a *= 1.0 if enabled else 0.2
	if kind == 1:
		if is_engaged():
			draw_circle(Vector2.ZERO, radius, Color(0.67, 0.77, 1.0, 0.05))
			draw_arc(Vector2.ZERO, radius, 0, TAU, 96, pale, 2.0, true)
			for i in 12:
				var outward := Vector2.from_angle(TAU * i / 12.0)
				arrow(outward * (radius - 30.0 - phase * 0.35), -outward, 24, pale)
		# Contrast against the solid white island makes the anchor visible.
		draw_circle(Vector2.ZERO, 24, Color(0.08, 0.10, 0.10))
		draw_arc(Vector2.ZERO, 19, 0, TAU, 48, pale, 1.5, true)
		draw_polyline(PackedVector2Array([Vector2(-7, -7), Vector2(7, -7), Vector2(7, 7), Vector2(-7, 7), Vector2(-7, -7)]), pale, 1.5, true)
	else:
		draw_rect(Rect2(-size / 2, size), Color(0.66, 0.60, 0.82, 0.08))
		draw_rect(Rect2(-size / 2, size), pale, false, 2)
		var d := direction.normalized()
		if d == Vector2.ZERO:
			return
		for x in range(-1, 2):
			for y in range(-1, 2):
				var p := Vector2(x * size.x / 4.0, y * size.y / 4.0)
				arrow(p + d * floorf((phase - 32.0) / 8.0) * 2.0, d, 27.0, pale)
