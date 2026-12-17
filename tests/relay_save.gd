extends SceneTree

var failures := 0
var file := "user://test-meridian-%s.cfg" % OS.get_process_id()

func _initialize(): call_deferred("run")

func check(value: bool, detail: String) -> void:
	if not value:
		push_error(detail)
		failures += 1

func load_campaign():
	var game = load("res://scenes/relay/meridian.tscn").instantiate()
	game.save_path = file
	root.add_child(game)
	current_scene = game
	return game

func tap(code: Key):
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	var up = event.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()

func run():
	var game = load_campaign()
	game.load_room(7)
	game.powered = [4,5]
	game.crossed = [0,1,2,3,4,5]
	game.shortcut = true
	game._checkpoint(game.room.exit-Vector2(0,20),7)
	var saved: Vector2 = game.checkpoint_pos
	game.retries = 3
	game.elapsed = 174
	game.shards = [0,1,4]
	game.audio.muted = true
	game.save_run()
	game.free()
	game = load_campaign()
	check(game.index == 7 and game.highest == 7,"Wrong room restored")
	check(game.retries == 3 and game.elapsed == 174 and game.shards == [0,1,4] and game.audio.muted, "Progress lost")
	check(game.sites[4].open and game.sites[5].open and not game.sites[9].open,"Relay state lost")
	check(game.shortcut and game.runner.position == saved and 4 in game.crossed,"Shortcut or checkpoint lost")
	tap(KEY_M)
	check(paused and game.mode == game.SELECT,"Map failed to open")
	tap(KEY_TAB)
	check(not paused and game.index == 7,"Map moved the courier")
	tap(KEY_ESCAPE)
	tap(KEY_DOWN)
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(game.mode == game.SELECT,"Pause map failed")
	tap(KEY_ESCAPE)
	check(game.mode == game.PAUSE,"Map did not return to pause")
	tap(KEY_ESCAPE)
	game.load_room(14)
	game.sites[14].open = true
	game.runner.position = game.room.exit-Vector2(0,20)
	for i in 3: await physics_frame
	check(game.mode==game.COMPLETE, "Observatory did not finish the run")
	game.free()
	game = load_campaign()
	check(game.mode == game.COMPLETE and paused,"Completion not restored")
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)
	check(game.mode == game.COMPLETE,"Map lost completion")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Save and menu failures=",failures)
	quit(1 if failures else 0)
