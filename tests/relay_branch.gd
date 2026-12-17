extends SceneTree
## Start on the lower maintenance way. Use real keys for the whole pin ladder.
var game
var failed := 0

func _initialize(): call_deferred("run")

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	key(code,true)
	key(code,false)

func check(ok: bool, what: String) -> void:
	if not ok:
		push_error(what)
		failed += 1

func run():
	game = load("res://scenes/relay/meridian.tscn").instantiate()
	game.save_enabled = false
	root.add_child(game)
	current_scene = game
	var player = game.runner
	player.position = Vector2(3750,526)
	await physics_frame
	await physics_frame
	key(KEY_W,true)
	var count := 0
	for frame in 230:
		await physics_frame
		var pin = player.get_hook_candidate()
		if player.hook_target == null and pin and pin.position.y < player.position.y-100:
			tap(KEY_E)
			count += 1
		if player.position.y < -903:
			key(KEY_W,false)
			key(KEY_A,true)
			break
	# The final pin now carries the player higher. Observe the landing itself.
	for frame in 96:
		await physics_frame
		if player.is_on_floor() and player.position.x<3596: break
	key(KEY_W,false)
	key(KEY_A,false)
	print("Climb via ",count," pins landed at ",player.position)
	check(count == 5 and game.tier == 1 and player.position.x<3596 and player.is_on_floor(),"Failed shaft climb")
	check(not game.can_ride(2) and not game.can_ride(3),"Unpowered lifts should stay closed")
	game.load_room(13)
	player.position = game.Atlas.STOPS[3][1]-Vector2(0,20)
	for frame in 5: await physics_frame
	tap(KEY_F)
	var ride_samples := 0
	for frame in 96:
		await physics_frame
		if game.riding:
			var rig = player.courier
			if not rig.planted.has(false):
				for sole in rig.soles:
					check(absf(rig.to_global(sole).y-player.global_position.y-17)<.1,"Boot missed lift deck")
				ride_samples += 1
	check(ride_samples>80,"Lift stance was not maintained")
	check(game.shortcut and game.tier == 1 and game.can_ride(3),"Ridge shortcut did not open from above")
	tap(KEY_F)
	for frame in 96: await physics_frame
	check(game.tier == 2 and player.is_on_floor(),"Could not ride the shortcut back up")
	game.load_room(0)
	game.crossed.append(0)
	for frame in 4: await physics_frame
	key(KEY_S,true)
	tap(KEY_F)
	for frame in 96: await physics_frame
	key(KEY_S,false)
	check(player.position.distance_to(game.room.exit)<27,"Cleared route rail failed")
	print("Branch failures=",failed)
	quit(1 if failed else 0)
