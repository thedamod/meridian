extends SceneTree

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	# The campaign normally registers movement actions before the camera runs.
	root.add_child(preload("res://scripts/level.gd").new())
	var scene = load("res://scenes/player.tscn").instantiate()
	root.add_child(scene)
	await physics_frame
	var player = scene
	player.set_physics_process(false)
	player.global_position = Vector2(10000, 10000)
	var target := Node2D.new()
	root.add_child(target)
	target.global_position = player.global_position + Vector2(40, 0)
	player.hook_target = target
	player.velocity = Vector2(200, 0)
	player.hook_time = 1.0
	player.state = player.State.HOOK_PULL
	var before: Vector2 = player.global_position
	player._update_hook(0.02)
	assert(player.state == player.State.AIRBORNE)
	assert(player.velocity.is_equal_approx(Vector2(1100, 0)))
	# 12 px to the release radius, then the remaining time at release speed.
	assert(absf(player.global_position.x - before.x - (1100.0 * 0.02)) < 0.01)
	for i in 6: player._apply_run(0.0,1.0/60.0)
	assert(player.velocity.x > 800.0 and player.velocity.x < 1100.0)
	for i in 14: player._apply_run(-1.0,1.0/60.0)
	assert(player.velocity.x < 0.0)
	# Diagonal pulls should pass through the pin even with movement keys up.
	target.global_position = player.global_position + Vector2(24,-32)
	player.hook_target = target
	player.hook_time = 1.0
	player.state = player.State.HOOK_PULL
	player._update_hook(0.02)
	assert(player.velocity.is_equal_approx(Vector2(660,-880)))
	for i in 5:
		player._apply_run(0.0,1./60.)
		player._apply_gravity(0.0,1./60.)
	assert(player.velocity.x>400 and player.velocity.y < -650)
	player.velocity = Vector2(350, -200)
	player.launch(Vector2.UP, 700.0)
	assert(player.velocity.is_equal_approx(Vector2(0, -700)))
	print("Horizontal and diagonal hook carry, coasting, reversal and launch passed")
	quit()
