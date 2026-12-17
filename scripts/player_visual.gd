extends Node2D

var landing := 0.0
var was_grounded := false
var dust_clock := 0.0
var particles: Array[Dictionary] = []

func _process(delta: float) -> void:
	var player = get_parent()
	var target_rotation: float = player.gravity_down.angle() - PI / 2.0
	rotation = lerp_angle(rotation, target_rotation, 1.0 - exp(-player.movement.visual_turn_speed * delta))
	var grounded: bool = player.is_on_floor()
	if grounded and not was_grounded:
		landing = 1.0
		burst(player, 7)
	was_grounded = grounded
	landing = move_toward(landing, 0.0, delta * 5.0)
	var desired := Vector2.ONE
	if player.state == player.State.DASH:
		var dash_local: Vector2 = player.dash_direction.rotated(-global_rotation)
		desired = Vector2(1.35, 0.72) if absf(dash_local.x) > absf(dash_local.y) else Vector2(0.75, 1.35)
	elif landing > 0:
		desired = Vector2(1.0 + 0.25 * landing, 1.0 - 0.25 * landing)
	elif not grounded and player.velocity.dot(player.gravity_down) < -40:
		desired = Vector2(0.84, 1.22)
	scale = scale.lerp(desired, minf(delta * 14.0, 1.0))
	dust_clock -= delta
	if grounded and absf(player.velocity.dot(player._right())) > 80 and dust_clock <= 0:
		burst(player, 2)
		dust_clock = 0.12
	for particle in particles:
		particle.pos += particle.vel * delta
		particle.life -= delta
	particles = particles.filter(func(p): return p.life > 0.0)
	queue_redraw()

func burst(player: Node2D, count: int) -> void:
	for i in count:
		var dir: Vector2 = -player.gravity_down * randf_range(15.0, 65.0) + player._right() * randf_range(-55.0, 55.0)
		particles.append({"pos": player.global_position + player.gravity_down * 19.0, "vel": dir, "life": randf_range(0.22, 0.4)})

func _draw() -> void:
	# Store dust in world space so it stays behind while the player moves.
	for particle in particles:
		var pos: Vector2 = to_local(particle.pos)
		draw_rect(Rect2(pos.round() - Vector2(2, 2), Vector2(4, 4)), Color(0.75, 0.9, 1.0, clampf(particle.life * 3.0, 0.0, 1.0)))
