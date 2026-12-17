extends CharacterBody2D

# Contact-based states own movement behavior; grace and input timers live on the
# player so they survive transitions between states.
signal respawned

enum State { GROUNDED, AIRBORNE, WALL_SLIDE, DASH, AIM_LAUNCH, HOOK_PULL }
@export var movement: MovementData
@export var death_y := 1300.0
var state: State = State.AIRBORNE
var ground_grace := 0.0
var adhesive_jump_lock := 0.0
var ground_jump_down := Vector2.DOWN
var jump_direction := Vector2.DOWN
var jump_direction_lock := 0.0
var wall_grace := 0.0
var wall_direction := 0.0
var wall_contact_left := 0.0
var aim_pad: Node2D
var aim_direction := Vector2.UP
var aim_speed := 850.0
var hook_target: Node2D
var hook_time := 0.0
var hook_coasting := false
var funnel_offset := 0.0
var funnel_lateral := 0.0
var funnel_cooldown := 0.0
var active_funnel: Node2D
var jump_buffer := 0.0
var wall_lock := 0.0
var dash_left := 0.0
var dash_cooldown := 0.0
var dash_available := true
var dash_direction := Vector2.RIGHT
var facing := 1.0
var jump_cut := false
var gravity_down := Vector2.DOWN
var engaged_anchor: Node2D
var orbit_input: RefCounted
var anchor_buffer := 0.0
var gravity_source: Node2D
var contacts_valid := true
var surface_detach_time := 0.0
var on_walkable_surface := false
var surface_jump_active := false
var surface_jump_down := Vector2.DOWN
var anchor_orbit_radius := 0.0
var carried: Node2D
var launched_time := 0.0
var controller_active := false
var controller_aim := Vector2.RIGHT
var spawn_position := Vector2(100, 360)

var cursor_screen_position := Vector2.ZERO
var has_cursor_event := false
# Preserve short button/trigger edges until the next physics tick. Rendering and
# input can run between physics frames, especially on lower frame-rate devices.
var _pending_presses: Dictionary = {}
var _pending_releases: Dictionary = {}
var _event_held: Dictionary = {}

func screen_to_world(direction: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_2d()
	var angle := camera.global_rotation if camera != null and not camera.ignore_rotation else 0.0
	return direction.rotated(angle)

func movement_input() -> Vector2:
	return screen_to_world(Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.16))

func _input(event: InputEvent) -> void:
	for action in ["grapple", "anchor", "interact", "jump", "dash"]:
		if event.is_action_pressed(action) and not event.is_echo():
			if not _event_held.get(action, false): _pending_presses[action] = true
			_event_held[action] = true
		elif event.is_action_released(action):
			_pending_releases[action] = true
			_event_held[action] = false
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.16):
		controller_active = true
	elif event is InputEventKey or event is InputEventMouseMotion:
		controller_active = false
	if event is InputEventMouseMotion:
		cursor_screen_position = event.position
		has_cursor_event = true

func _cursor_world_position() -> Vector2:
	if controller_active:
		var aim := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down", 0.16)
		if aim.length() > 0.1:
			controller_aim = aim.normalized()
		return global_position + screen_to_world(controller_aim) * 300.0
	if has_cursor_event:
		return get_canvas_transform().affine_inverse() * cursor_screen_position
	return get_global_mouse_position()

func _consume_press(action: String) -> bool:
	var queued := _pending_presses.has(action)
	_pending_presses.erase(action)
	return queued or (not _event_held.has(action) and Input.is_action_just_pressed(action))

func _consume_release(action: String) -> bool:
	var queued := _pending_releases.has(action)
	_pending_releases.erase(action)
	return queued or (not _event_held.has(action) and Input.is_action_just_released(action))

func _physics_process(delta: float) -> void:
	surface_detach_time = maxf(0.0, surface_detach_time - delta)
	_update_gravity_frame(delta)
	# Each mechanic has its own action. Grapple wins simultaneous presses,
	# and explicit anchor input can transfer away from an active grapple.
	var grapple_pressed := _consume_press("grapple")
	var anchor_pressed := _consume_press("anchor")
	var use_pressed := _consume_press("interact")
	var use_released := _consume_release("interact")
	var jump_pressed := _consume_press("jump")
	var jump_released := _consume_release("jump")
	var dash_pressed := _consume_press("dash")
	anchor_buffer = maxf(0.0, anchor_buffer - delta)
	if state != State.AIM_LAUNCH:
		if grapple_pressed:
			anchor_buffer = 0.0
			_try_hook()
		elif anchor_pressed or anchor_buffer > 0.0:
			if engaged_anchor != null or get_anchor_candidate() != null:
				anchor_buffer = 0.0
				_toggle_anchor()
			elif anchor_pressed:
				anchor_buffer = 0.16
		elif use_pressed and state != State.HOOK_PULL:
			_interact()
	funnel_cooldown = maxf(0.0, funnel_cooldown - delta)
	if state == State.AIM_LAUNCH:
		_update_aim(delta, use_released)
		return
	if state == State.HOOK_PULL:
		_update_hook(delta)
		return
	if gravity_source != null and gravity_source.kind == 2 and funnel_cooldown <= 0.0 and state != State.DASH:
		_update_funnel(delta)
		return
	active_funnel = null
	var requested := movement_input()
	var horizontal := requested.dot(_right())
	var vertical := requested.dot(gravity_down)
	if orbit_input != null and engaged_anchor != null:
		horizontal = orbit_input.steer(engaged_anchor, requested, _right(), velocity.dot(_right()), controller_active, delta)
	elif orbit_input != null:
		orbit_input.reset()
	if horizontal != 0:
		facing = signf(horizontal)
	_update_timers(delta)
	if contacts_valid and is_on_floor() and velocity.dot(gravity_down) >= 0.0:
		ground_grace = movement.coyote_time
		ground_jump_down = gravity_down
		# Do not refill a dash until its movement has finished.
		if state != State.DASH:
			dash_available = true
	if contacts_valid and wall_lock <= 0.0:
		var sensed_wall := _sense_wall(horizontal)
		if sensed_wall != 0.0:
			wall_direction = sensed_wall
			wall_contact_left = movement.wall_contact_grace
			wall_grace = movement.wall_coyote_time
	if jump_pressed:
		jump_buffer = movement.jump_buffer_time
	if jump_released and launched_time <= 0.0 and velocity.dot(gravity_down) < 0:
		jump_cut = true

	if state != State.DASH and dash_pressed and dash_available and dash_cooldown <= 0.0:
		dash_direction = requested.normalized()
		if dash_direction == Vector2.ZERO:
			dash_direction = _right() * facing
		_transition(State.DASH)

	if state != State.DASH:
		_try_jump()
		# A jump deliberately changes to airborne before the next collision update.
		if velocity.dot(gravity_down) >= 0.0 or state != State.AIRBORNE:
			_update_contact_state(horizontal)

	match state:
		State.GROUNDED, State.AIRBORNE:
			_apply_run(horizontal, delta)
			_apply_gravity(vertical, delta)
		State.WALL_SLIDE:
			_apply_run(horizontal, delta)
			_apply_gravity(vertical, delta)
			var down_speed := velocity.dot(gravity_down)
			if down_speed > 0.0:
				velocity += gravity_down * (move_toward(down_speed, movement.wall_slide_speed, movement.wall_slide_acceleration * delta) - down_speed)
		State.DASH:
			velocity = dash_direction * movement.dash_speed
			dash_left = maxf(dash_left - delta, 0.0)

	if state != State.DASH and gravity_source != null and gravity_source.kind == 1:
		_apply_anchor_assist(delta, horizontal)
	move_and_slide()
	contacts_valid = true
	if state == State.DASH and dash_left <= 0.0:
		velocity *= movement.dash_end_speed_multiplier
		_transition(State.AIRBORNE)
	if carried != null:
		carried.global_position = global_position - gravity_down * 32.0
	if global_position.y > death_y:
		_respawn()

func _transition(next: State) -> void:
	if state == next:
		return
	state = next
	if state != State.AIRBORNE: hook_coasting = false
	match state:
		State.DASH:
			dash_left = maxf(movement.dash_duration, 0.001)
			dash_available = false
			dash_cooldown = movement.dash_cooldown
			ground_grace = 0.0
			wall_grace = 0.0

func _update_contact_state(horizontal: float) -> void:
	if not contacts_valid:
		_transition(State.AIRBORNE)
	elif is_on_floor():
		_transition(State.GROUNDED)
	elif wall_contact_left > 0.0 and signf(horizontal) == wall_direction and absf(horizontal) > 0.1 and velocity.dot(gravity_down) >= 0 and wall_lock <= 0.0:
		_transition(State.WALL_SLIDE)
	else:
		_transition(State.AIRBORNE)

func _update_timers(delta: float) -> void:
	adhesive_jump_lock = maxf(adhesive_jump_lock - delta, 0.0)
	if on_walkable_surface or _touching_adhesive():
		adhesive_jump_lock = maxf(movement.coyote_time, movement.wall_coyote_time) + movement.jump_buffer_time
	ground_grace = maxf(ground_grace - delta, 0.0)
	wall_grace = maxf(wall_grace - delta, 0.0)
	wall_contact_left = maxf(wall_contact_left - delta, 0.0)
	jump_buffer = maxf(jump_buffer - delta, 0.0)
	wall_lock = maxf(wall_lock - delta, 0.0)
	dash_cooldown = maxf(dash_cooldown - delta, 0.0)
	launched_time = maxf(launched_time - delta, 0.0)
	jump_direction_lock = maxf(jump_direction_lock - delta, 0.0)

func _try_jump() -> void:
	if jump_buffer <= 0.0:
		return
	if is_instance_valid(engaged_anchor):
		# Do not let a buffered press fire when the player later disengages.
		jump_buffer = 0.0
		return
	if on_walkable_surface and absf(gravity_down.dot(Vector2.DOWN)) < 0.7:
		# Push outward from an adhered wall and upward along it.
		var tangent := _right()
		if tangent.y > 0.0: tangent = -tangent
		velocity = -gravity_down * movement.wall_jump_speed.x + tangent * movement.wall_jump_speed.y
		surface_detach_time = 0.3
		on_walkable_surface = false
		ground_grace = 0.0
		wall_grace = 0.0
		wall_lock = movement.wall_jump_control_time
		jump_buffer = 0.0
		_transition(State.AIRBORNE)
		return
	if on_walkable_surface or _touching_adhesive() or adhesive_jump_lock > 0.0:
		ground_grace = 0.0
		wall_grace = 0.0
		jump_buffer = 0.0
		return
	if ground_grace > 0.0:
		var detach_from_surface := on_walkable_surface
		var base_gravity := 2.0 * movement.jump_height / pow(maxf(movement.time_to_apex, 0.01), 2)
		var jump_speed := sqrt(2.0 * base_gravity * movement.gravity_multiplier * movement.jump_height)
		velocity += ground_jump_down * (-jump_speed - velocity.dot(ground_jump_down))
		jump_direction = ground_jump_down
		jump_direction_lock = 0.0 if detach_from_surface else 0.18
		if detach_from_surface:
			surface_jump_active = true
			surface_jump_down = ground_jump_down
			on_walkable_surface = false
		ground_grace = 0.0
	elif wall_grace > 0.0:
		velocity = _right() * -wall_direction * movement.wall_jump_speed.x - gravity_down * movement.wall_jump_speed.y
		wall_grace = 0.0
		wall_lock = movement.wall_jump_control_time
		jump_direction = gravity_down
		jump_direction_lock = 0.12
		wall_contact_left = 0.0
	else:
		return
	jump_buffer = 0.0
	jump_cut = not Input.is_action_pressed("jump")
	_transition(State.AIRBORNE)

func _apply_run(horizontal: float, delta: float) -> void:
	# Carry the pull past the pin. Air drag bleeds off excess speed, while
	# opposite input brakes harder and gravity still acts on the vertical arc.
	if hook_coasting:
		if gravity_source != null or on_walkable_surface or is_on_floor() and contacts_valid:
			hook_coasting = false
		else:
			var tangent := _right()
			var along := velocity.dot(tangent)
			var target := horizontal * movement.max_speed
			var rate := 5400.0 if along*target < 0 else 2600.0
			if is_zero_approx(horizontal) and absf(along)<movement.max_speed: rate = 920.0
			var coast := move_toward(along,target,rate*delta)
			velocity += tangent*(coast-along)
			if is_equal_approx(coast,target): hook_coasting = false
			return
	# Scripted launches and the brief wall-jump separation are explicit impulses.
	# Ordinary locomotion has immediate steering and no tangential coasting.
	if wall_lock > 0.0 or launched_time > 0.0:
		return
	if gravity_source != null and gravity_source.kind == 1 and (not contacts_valid or not is_on_floor()):
		var tangent := _right()
		var target := horizontal * movement.max_speed
		if absf(horizontal) > 0.01:
			var speed := velocity.dot(tangent)
			velocity += tangent * (move_toward(speed, target, movement.anchor_steering_acceleration * delta) - speed)
		return
	velocity += _right() * (horizontal * movement.max_speed - velocity.dot(_right()))

func _apply_gravity(vertical: float, delta: float) -> void:
	if gravity_source != null and gravity_source.kind == 1 and launched_time <= 0.0:
		return
	var gravity := 2.0 * movement.jump_height / pow(maxf(movement.time_to_apex, 0.01), 2) * movement.gravity_multiplier
	var fall_limit := movement.max_fall_speed
	var down_speed := velocity.dot(gravity_down)
	if launched_time > 0.0 and down_speed < 0:
		gravity *= 0.72
	elif down_speed > 0:
		gravity *= movement.fast_fall_gravity_multiplier if vertical > 0 else movement.fall_gravity_multiplier
		if vertical > 0:
			fall_limit = movement.max_fast_fall_speed
	elif jump_cut:
		gravity *= movement.jump_cut_gravity_multiplier
	elif absf(down_speed) < movement.apex_threshold and state != State.GROUNDED:
		gravity *= movement.apex_gravity_multiplier
	velocity += gravity_down * (minf(down_speed + gravity * delta, fall_limit) - down_speed)

func _respawn() -> void:
	hook_coasting = false
	if orbit_input != null: orbit_input.reset()
	anchor_buffer = 0.0
	_pending_presses.clear()
	_pending_releases.clear()
	respawned.emit()
	global_position = spawn_position
	velocity = Vector2.ZERO
	ground_grace = 0.0
	adhesive_jump_lock = 0.0
	wall_grace = 0.0
	wall_contact_left = 0.0
	jump_buffer = 0.0
	wall_lock = 0.0
	dash_left = 0.0
	dash_cooldown = 0.0
	dash_available = true
	jump_cut = false
	launched_time = 0.0
	anchor_orbit_radius = 0.0
	funnel_cooldown = 0.0
	surface_detach_time = 0.0
	surface_jump_active = false
	on_walkable_surface = false
	active_funnel = null
	hook_target = null
	aim_pad = null
	gravity_source = null
	engaged_anchor = null
	gravity_down = Vector2.DOWN
	ground_jump_down = Vector2.DOWN
	jump_direction_lock = 0.0
	up_direction = Vector2.UP
	contacts_valid = false
	_transition(State.AIRBORNE)
	reset_physics_interpolation()
	if is_inside_tree():
		$Camera2D.snap_to_player()

# Gravity providers are selected by priority, then distance for stable overlaps.
func _update_gravity_frame(_delta: float = 1.0) -> void:
	var best: Node2D = null
	if is_instance_valid(engaged_anchor) and not engaged_anchor.contains_point(global_position):
		engaged_anchor = null
	for source in get_tree().get_nodes_in_group("gravity_sources"):
		if source.kind == 1 and source != engaged_anchor:
			continue
		if not source.contains_point(global_position, 20.0 if source == gravity_source else 0.0):
			continue
		if best == null or source == engaged_anchor or (best != engaged_anchor and source.priority > best.priority) or (source.priority == best.priority and global_position.distance_squared_to(source.global_position) < global_position.distance_squared_to(best.global_position)):
			best = source
	if gravity_source != best:
		contacts_valid = false
		wall_grace = 0.0
		wall_contact_left = 0.0
		anchor_orbit_radius = maxf(30.0, global_position.distance_to(best.global_position) * movement.anchor_orbit_radius_ratio) if best != null and best.kind == 1 else 0.0
	gravity_source = best
	var next_down: Vector2 = Vector2.DOWN if best == null else best.direction_at(global_position)
	on_walkable_surface = false
	if best != null:
		surface_jump_active = false
	if not Input.is_action_pressed("adhere"):
		surface_jump_active = false
	if surface_jump_active and best == null and Input.is_action_pressed("adhere"):
		var nearby := _surface_jump_normal()
		if nearby != Vector2.ZERO:
			next_down = -nearby
			surface_jump_down = next_down
			if contacts_valid and is_on_floor() and velocity.dot(next_down) >= 0.0:
				surface_jump_active = false
				on_walkable_surface = true
		else:
			surface_jump_active = false
			surface_detach_time = 0.35
			next_down = Vector2.DOWN
	elif best == null and surface_detach_time <= 0.0 and Input.is_action_pressed("adhere"):
		var normal := _walkable_normal()
		if normal != Vector2.ZERO:
			next_down = -normal
			on_walkable_surface = true
	if best != null and best.kind == 1 and global_position.distance_to(best.global_position) < 30.0:
		next_down = gravity_down
	if jump_direction_lock > 0.0 and (best == null or best.kind != 1):
		next_down = jump_direction
	if next_down.length_squared() > 0.001:
		gravity_down = next_down.normalized()
	up_direction = -gravity_down

func _right() -> Vector2:
	return Vector2(gravity_down.y, -gravity_down.x)

func launch(direction: Vector2, speed: float) -> void:
	hook_coasting = false
	velocity = direction.normalized() * speed
	ground_grace = 0.0
	wall_grace = 0.0
	jump_cut = false
	launched_time = 0.55
	_transition(State.AIRBORNE)

func _apply_anchor_assist(_delta: float, _horizontal: float) -> void:
	if launched_time <= 0.0:
		var radius := maxf(30.0, global_position.distance_to(gravity_source.global_position))
		var tangent_speed := velocity.dot(_right())
		# A directly radial moving entry otherwise has no angular momentum and
		# falls straight through the centre. Give it a small consistent turn.
		if absf(_horizontal) < 0.01 and velocity.length() > 30.0 and absf(tangent_speed) < movement.anchor_radial_entry_turn_speed:
			velocity += _right() * (signf(tangent_speed) if absf(tangent_speed) > 0.1 else facing) * movement.anchor_radial_entry_acceleration * _delta
			tangent_speed = velocity.dot(_right())
		var inward_speed := velocity.dot(gravity_down)
		# The centripetal term balances the outward effect of tangential motion;
		# the damped radial spring keeps an orbit near its engagement radius.
		var inward_accel := tangent_speed * tangent_speed / radius
		inward_accel += (radius - anchor_orbit_radius) * movement.anchor_radial_stiffness - inward_speed * movement.anchor_radial_damping
		velocity += gravity_down * clampf(inward_accel, -movement.anchor_attraction, movement.anchor_attraction * 4.0) * _delta

func _touching_adhesive() -> bool:
	for i in get_slide_collision_count():
		var collider = get_slide_collision(i).get_collider()
		if collider is CollisionObject2D and collider.collision_layer & 4:
			return true
	return false

func _interact() -> void:
	if carried != null:
		carried.set_carried(false)
		carried = null
		return
	for pad in get_tree().get_nodes_in_group("launch_pads"):
		if global_position.distance_to(pad.global_position) < 80.0 and pad.overlaps_body(self):
			pad.activate(self)
			return
	var nearest: Node2D = null
	var distance := 55.0
	for cube in get_tree().get_nodes_in_group("carryables"):
		var d := global_position.distance_to(cube.global_position)
		if d < distance:
			distance = d
			nearest = cube
	if nearest != null:
		carried = nearest
		carried.set_carried(true)

# Probe both sides in the gravity frame; contact grace masks one-frame edge gaps.
func _sense_wall(horizontal: float) -> float:
	if horizontal == 0.0:
		return 0.0
	var side := _right() * signf(horizontal)
	var space := get_world_2d().direct_space_state
	for offset in [-8.0, 8.0]:
		var start: Vector2 = global_position + gravity_down * float(offset)
		var query := PhysicsRayQueryParameters2D.create(start, start + side * 27.0, collision_mask, [get_rid()])
		var hit := space.intersect_ray(query)
		if not hit.is_empty() and absf((hit.normal as Vector2).dot(gravity_down)) < 0.65:
			return signf(horizontal)
	return 0.0

func start_launch_aim(direction: Vector2, speed: float, pad: Node2D) -> void:
	if state == State.AIM_LAUNCH or state == State.HOOK_PULL:
		return
	aim_direction = direction.normalized()
	aim_speed = speed
	aim_pad = pad
	velocity = Vector2.ZERO
	ground_grace = 0.0
	wall_grace = 0.0
	_transition(State.AIM_LAUNCH)

func _update_aim(_delta: float, released: bool = false) -> void:
	if not is_instance_valid(aim_pad):
		_transition(State.AIRBORNE)
		return
	var cursor := _cursor_world_position() - aim_pad.global_position
	if cursor.length() > 8.0:
		aim_direction = cursor.normalized()
	if released:
		launch(aim_direction, aim_speed)

func _hook_visible(hook: Node2D) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, hook.global_position, collision_mask, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func get_hook_candidate() -> Node2D:
	if state == State.HOOK_PULL and is_instance_valid(hook_target): return hook_target
	return get_interaction_candidate("hook")

func get_anchor_candidate() -> Node2D:
	return get_interaction_candidate("anchor")

func get_interaction_candidate(kind: String = "") -> Node2D:
	if state == State.AIM_LAUNCH or carried != null: return null
	var nearest: Node2D = null
	var cursor := _cursor_world_position()
	var best_score := INF
	var targets: Array = []
	if kind != "anchor": targets.append_array(get_tree().get_nodes_in_group("hooks"))
	if kind != "hook": targets.append_array(get_tree().get_nodes_in_group("gravity_sources"))
	for target in targets:
		var is_anchor: bool = target.is_in_group("gravity_sources")
		if is_anchor and (target.kind != 1 or not target.enabled): continue
		var reach: float = target.radius if is_anchor else target.range
		if global_position.distance_to(target.global_position) > reach: continue
		if not is_anchor and not _hook_visible(target): continue
		var score: float = target.global_position.distance_to(cursor)
		if controller_active:
			# Rank by stick direction, not distance from an arbitrary 300px cursor.
			var direction: Vector2 = (target.global_position - global_position).normalized()
			var aimed := screen_to_world(controller_aim).normalized()
			score = (1.0 - direction.dot(aimed)) * 2000.0 + global_position.distance_to(target.global_position) * 0.02
			# The hook just reached must not trap stick aim when the next hook
			# lies along the same direction. Keep it as a fallback target only.
			if not is_anchor and global_position.distance_to(target.global_position) < 60.0:
				score += 500.0
		if score < best_score:
			best_score = score
			nearest = target
	return nearest

func _toggle_anchor() -> void:
	var nearest := get_anchor_candidate()
	# A second press always allows disengagement, even if the aim moved away.
	if is_instance_valid(engaged_anchor):
		engaged_anchor = null if nearest == null or nearest == engaged_anchor else nearest
	elif nearest != null:
		engaged_anchor = nearest
	else: return
	surface_detach_time = 0.35
	on_walkable_surface = false
	surface_jump_active = false
	ground_grace = 0.0
	wall_grace = 0.0
	wall_contact_left = 0.0
	contacts_valid = false
	hook_target = null
	_transition(State.AIRBORNE)
	_update_gravity_frame()

func _try_hook() -> void:
	var nearest := get_interaction_candidate("hook")
	if nearest == null: return
	engaged_anchor = null
	gravity_source = null
	on_walkable_surface = false
	surface_jump_active = false
	surface_detach_time = 0.35
	hook_target = nearest
	contacts_valid = false
	jump_cut = false
	launched_time = 0.0
	velocity = global_position.direction_to(nearest.global_position)*1100.0
	hook_time = maxf(0.3, global_position.distance_to(nearest.global_position) / 1100.0 + 0.2)
	ground_grace = 0.0
	wall_grace = 0.0
	_transition(State.HOOK_PULL)

func _update_hook(delta: float) -> void:
	if not is_instance_valid(hook_target):
		_transition(State.AIRBORNE)
		return
	var difference := hook_target.global_position - global_position
	if difference.length() <= 28.0 or hook_time <= 0.0:
		_release_hook(delta)
		return
	velocity = difference.normalized() * 1100.0
	var step := minf(difference.length() - 28.0, velocity.length() * delta)
	var collision := move_and_collide(difference.normalized() * step)
	hook_time -= delta
	if collision != null:
		velocity = velocity.slide(collision.get_normal()).limit_length(movement.max_speed)
		hook_target = null
		_transition(State.AIRBORNE)
	elif step >= difference.length() - 28.0:
		# Spend the rest of this physics tick moving with the released velocity.
		# Waiting until the next tick creates a visible stop at every hook.
		_release_hook(maxf(0.0, delta - step / 1100.0))

func _release_hook(remaining: float) -> void:
	# Keep the full incoming velocity through the release frame.
	hook_coasting = true
	contacts_valid = false
	hook_target = null
	_transition(State.AIRBORNE)
	if remaining > 0.0:
		var collision := move_and_collide(velocity * remaining)
		if collision != null:
			velocity = velocity.slide(collision.get_normal())

# In a funnel, advance along the baked curve and gently damp lateral offset.
# A collision can interrupt travel; no position is teleported through geometry.
func _update_funnel(delta: float) -> void:
	var funnel = gravity_source
	if active_funnel != funnel:
		active_funnel = funnel
		funnel_offset = funnel.curve.get_closest_offset(funnel.to_local(global_position))
		var closest: Vector2 = funnel.to_global(funnel.curve.sample_baked(funnel_offset))
		var tangent: Vector2 = funnel.direction_at(global_position)
		funnel_lateral = (global_position - closest).dot(Vector2(-tangent.y, tangent.x))
		ground_grace = 0.0
		wall_grace = 0.0
		_transition(State.AIRBORNE)
	var length: float = funnel.curve.get_baked_length()
	funnel_offset = minf(length, funnel_offset + funnel.travel_speed * delta)
	var center: Vector2 = funnel.to_global(funnel.curve.sample_baked(funnel_offset))
	var tangent: Vector2 = funnel.direction_at(center)
	var normal := Vector2(-tangent.y, tangent.x)
	var steer := movement_input().dot(normal)
	var limit: float = maxf(0.0, funnel.width * 0.25)
	var desired_lateral: float = steer * limit
	funnel_lateral = lerpf(funnel_lateral, desired_lateral, 1.0 - exp(-funnel.centering_speed * delta))
	var target: Vector2 = center + normal * funnel_lateral
	var motion: Vector2 = target - global_position
	velocity = motion / maxf(delta, 0.001)
	var collision := move_and_collide(motion)
	if collision != null or funnel_offset >= length - 0.1:
		velocity = tangent * funnel.travel_speed
		funnel_cooldown = 0.5
		active_funnel = null

# Only layer 3 marks an adhesive walkable surface. Nearby compatible normals
# let contact follow curves while preventing attachment to a wall's back face.
func _walkable_normal() -> Vector2:
	var space := get_world_2d().direct_space_state
	var best_normal := Vector2.ZERO
	var best_distance := 10000.0
	for angle in [-PI / 2, -1.35, -0.9, -0.45, 0.0, 0.45, 0.9, 1.35, PI / 2]:
		var ray_direction := gravity_down.rotated(float(angle))
		var query := PhysicsRayQueryParameters2D.create(global_position, global_position + ray_direction * 35.0, 4, [get_rid()])
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var normal: Vector2 = hit.normal
		if velocity.dot(-normal) < -35.0:
			continue
		var distance: float = global_position.distance_squared_to(hit.position)
		if distance < best_distance:
			best_distance = distance
			best_normal = normal
	return best_normal

# A short hop remains attached while the marked surface is within reach.
# Longer jumps leave the ray range and return to ordinary downward gravity.
func _surface_jump_normal() -> Vector2:
	var space := get_world_2d().direct_space_state
	for angle in [0.0, -0.35, 0.35]:
		var direction := surface_jump_down.rotated(float(angle))
		# Reach measures the free gap from the upright hitbox, not its center.
		# Otherwise the same hop detaches sooner from a ceiling than a wall.
		var half_size: Vector2 = ($CollisionShape2D.shape as RectangleShape2D).size * 0.5
		var support := absf(direction.x) * half_size.x + absf(direction.y) * half_size.y
		var query := PhysicsRayQueryParameters2D.create(global_position, global_position + direction * (movement.walkable_jump_reach + support), 4, [get_rid()])
		var hit := space.intersect_ray(query)
		if not hit.is_empty() and (hit.normal as Vector2).dot(-surface_jump_down) > 0.3:
			return hit.normal
	return Vector2.ZERO

func _ready() -> void:
	add_to_group("players")
