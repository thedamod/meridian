extends CharacterBody2D
var held := false
func _ready() -> void:
	add_to_group("carryables")
func set_carried(value: bool) -> void:
	held = value
	velocity = Vector2.ZERO
	collision_layer = 0 if held else 2
	collision_mask = 0 if held else 1
func _physics_process(delta: float) -> void:
	if not held:
		velocity.y = minf(velocity.y + 1200.0 * delta, 650.0)
		move_and_slide()
