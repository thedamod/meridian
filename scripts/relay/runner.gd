extends "res://scripts/player.gd"

signal action_sound(kind: String)
var last_hook: Node2D
var hook_lock := 0.0
var pad_hold := 0.0
var ceiling := 20.0
var in_shaft := false
var courier := preload("res://scripts/relay/courier.gd").new()

func _ready() -> void:
	super._ready()
	orbit_input = preload("res://scripts/orbit_steering.gd").new()
	$Camera2D.enabled = false
	$Camera2D.set_physics_process(false)
	# The prototype rig stretches around the centre of the collider on landing.
	$VisualRig.hide()
	$VisualRig.process_mode = Node.PROCESS_MODE_DISABLED
	$ControlCues.hide()
	courier.name = "Courier"
	add_child(courier)
	z_index = 6
	floor_snap_length = 12.0
	death_y = 750

func _physics_process(delta: float) -> void:
	hook_lock = maxf(hook_lock - delta, 0.0)
	var old_state := state
	if engaged_anchor != null and _consume_press("jump"):
		_release_orbit()
	if engaged_anchor != null and (Input.is_action_just_pressed("dash") or _pending_presses.has("dash")) and dash_available:
		engaged_anchor = null
		_update_gravity_frame()
	super._physics_process(delta)
	position.x = clampf(position.x,-392,9992)
	if not in_shaft and position.y <= ceiling:
		position.y = ceiling
		velocity.y = maxf(0, velocity.y)
	if old_state != state:
		if state == State.DASH: action_sound.emit("dash")
		if state == State.HOOK_PULL: action_sound.emit("hook")
		if state == State.AIRBORNE and old_state == State.GROUNDED and velocity.y < -200:
			action_sound.emit("jump")

func _respawn() -> void:
	last_hook = null
	hook_lock = 0.0
	super._respawn()

func _try_jump() -> void:
	if launched_time > 0.0:
		jump_buffer = 0.0
		return
	super._try_jump()

func _toggle_anchor() -> void:
	if engaged_anchor != null:
		_release_orbit()
		return
	super._toggle_anchor()
	if engaged_anchor == null: return
	launched_time = 0.0
	jump_direction_lock = 0.0
	jump_cut = false
	dash_available = true
	anchor_orbit_radius = clampf(position.distance_to(engaged_anchor.position) * 0.78, 162, 184)
	var tangent := _right()
	orbit_input.steer(engaged_anchor, movement_input(), tangent, velocity.dot(tangent), controller_active)
	velocity = tangent * orbit_input.direction * clampf(absf(velocity.dot(tangent)), 255, 460)
	action_sound.emit("lock")

func _apply_run(horizontal: float, delta: float) -> void:
	if engaged_anchor == null:
		super._apply_run(horizontal, delta)
		return
	var tangent := _right()
	var current := velocity.dot(tangent)
	var target: float = orbit_input.direction * (425.0 if horizontal != 0 else 295.0)
	# Fast braking at a reversal, gentle acceleration when coasting.
	var rate := 4900.0 if current * target < 0 else 1750.0
	velocity += tangent * (move_toward(current, target, rate * delta) - current)

func _apply_anchor_assist(delta: float, _horizontal: float) -> void:
	var radius := maxf(30, position.distance_to(engaged_anchor.position))
	var speed := velocity.dot(_right())
	var radial := velocity.dot(gravity_down)
	var acceleration := speed * speed / radius + (radius - anchor_orbit_radius) * 36 - radial * 10
	velocity += gravity_down * acceleration * delta

func exit_velocity() -> Vector2:
	var axis := movement_input()
	var tangent: Vector2 = _right() * orbit_input.direction
	var side := signf(axis.x) if absf(axis.x) > 0.2 else signf(tangent.x)
	if side == 0: side = facing
	return Vector2(side * (395 + maxf(0, tangent.x * side) * 115), -435 + minf(0, tangent.y) * 185)

func _release_orbit() -> void:
	velocity = exit_velocity()
	engaged_anchor = null
	orbit_input.reset()
	_update_gravity_frame()
	launched_time = 0.22
	jump_cut = false
	ground_grace = 0.0
	jump_buffer = 0.0
	surface_detach_time = 0.25
	action_sound.emit("release")

func get_anchor_candidate() -> Node2D:
	# Keyboard aiming never depends on the last place the mouse happened to move.
	if engaged_anchor != null: return engaged_anchor
	if carried != null or state == State.AIM_LAUNCH: return null
	var best: Node2D
	var distance := INF
	for source in get_tree().get_nodes_in_group("gravity_sources"):
		if source.kind != 1 or not source.contains_point(global_position): continue
		var rank := global_position.distance_to(source.global_position)
		if source.charge >= 1: rank += 400
		if rank < distance:
			distance = rank
			best = source
	return best

func get_interaction_candidate(kind: String = "") -> Node2D:
	if kind != "hook": return super.get_interaction_candidate(kind)
	if carried != null or state == State.AIM_LAUNCH: return null
	var best: Node2D
	var score := INF
	var axis := movement_input()
	for hook in get_tree().get_nodes_in_group("hooks"):
		var offset: Vector2 = hook.global_position - global_position
		if hook == hook_target or (hook == last_hook and hook_lock > 0): continue
		if offset.length() < 46: continue
		if offset.length() > hook.range or not _hook_visible(hook): continue
		var rank := offset.length() - axis.dot(offset.normalized()) * 500
		if rank < score:
			best = hook
			score = rank
	return best

func _release_hook(remaining: float) -> void:
	last_hook = hook_target
	hook_lock = 0.38
	super._release_hook(remaining)
	dash_available = true

func start_launch_aim(direction: Vector2, speed: float, pad: Node2D) -> void:
	pad_hold = 0.0
	super.start_launch_aim(direction,speed,pad)

func _update_aim(_delta: float, released: bool = false) -> void:
	if not Input.is_action_pressed("interact"): released = true
	# Keyboard players can tap use for the pad's preset arc, or hold and steer.
	var aim := movement_input()
	if controller_active:
		var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
		if stick.length() > 0.2: aim = stick
	pad_hold += _delta
	aim_direction = aim_pad.direction.normalized() if pad_hold < 0.16 or aim.is_zero_approx() else aim.normalized()
	if released:
		launch(aim_direction, aim_speed)
		action_sound.emit("release")
