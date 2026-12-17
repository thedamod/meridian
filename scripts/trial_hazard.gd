@tool
extends Area2D

@export var length := 60.0

func _ready() -> void:
	if not Engine.is_editor_hint():
		body_entered.connect(_hit)
	queue_redraw()

func _hit(body: Node2D) -> void:
	if body.has_method("_respawn"):
		body.call_deferred("_respawn")

func _draw() -> void:
	var color := Color(0.76, 0.45, 0.53)
	var count := maxi(1, int(length / 15.0))
	for i in count:
		var x := -length * 0.5 + i * length / count
		var spike := PackedVector2Array([Vector2(x, 0), Vector2(x + length / count / 2.0, -14), Vector2(x + length / count, 0)])
		draw_colored_polygon(spike, color)
