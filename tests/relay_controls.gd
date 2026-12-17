extends SceneTree
## Actual key events cover the keyboard mapping, including brief taps between ticks.
var failed := 0
var game
func _initialize(): call_deferred("run")

func check(ok: bool, message: String):
	if not ok:
		push_error(message)
		failed += 1

func key(code: Key, down: bool):
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code: Key):
	key(code,true)
	key(code,false)

func frames(count: int):
	for i in count: await physics_frame

func run():
	game = load("res://scenes/relay/meridian.tscn").instantiate()
	game.save_enabled = false
	root.add_child(game)
	current_scene = game
	var player = game.runner
	var ring = game.rings[0]
	await frames(3)
	key(KEY_D,true)
	await frames(27)
	check(player.get_anchor_candidate() == null,"Test must start outside the ring")
	tap(KEY_L)
	await frames(8)
	check(player.engaged_anchor == ring,"Right hand activation should buffer into range")
	var view = game.camera.get_viewport()
	check(view.size == Vector2i(800,450),"Pixel viewport was resized")
	var center: Vector2 = game.camera.position
	var turn: float = player.orbit_input.direction
	var sweep := 0.0
	var offset: Vector2 = player.position-ring.position
	for i in 260:
		await physics_frame
		check(game.camera.position.distance_to(center)<3,"Camera followed orbital velocity")
		var current: Vector2 = player.position-ring.position
		sweep += offset.angle_to(current)
		offset = current
		if absf(sweep) > TAU and offset.x > 150 and absf(offset.y) < 20: break
	check(absf(sweep) > TAU and offset.x > 150,"D must carry player through full orbit to the side")
	check(player.orbit_input.direction == turn, "Held key reversed during orbit")
	key(KEY_A,true)
	await frames(2)
	key(KEY_D,false)
	await frames(8)
	check(player.orbit_input.direction == -turn and player.velocity.dot(player._right()) * turn < 0, "Opposite key did not reverse at the side")
	key(KEY_A,false)
	await frames(8)
	check(player.velocity.dot(player._right()) * turn < 0, "Coast lost turn")
	key(KEY_D,true)
	await frames(12)
	check(player.orbit_input.direction == turn,"Second reversal failed")
	tap(KEY_Q)
	await frames(3)
	check(player.engaged_anchor == null and player.velocity.y < 0,"Q did not send player upward")
	key(KEY_D,false)
	tap(KEY_R)
	await frames(3)
	check(game.retries == 1 and player.engaged_anchor == null,"Retry did not clear orbit")
	tap(KEY_ESCAPE)
	await frames(2)
	check(paused and game.mode == game.PAUSE,"Escape did not pause")
	var before: float = game.elapsed
	await frames(4)
	check(game.elapsed == before,"Time advanced in pause menu")
	tap(KEY_ESCAPE)
	await frames(2)
	check(not paused,"Escape did not resume")
	game.story = {5:"Test line"}
	game.load_room(5)
	check(paused and game.mode == game.STORY,"Missing story cue")
	tap(KEY_SPACE)
	await frames(3)
	check(not paused and game.runner.is_on_floor(), "Story skip leaked a jump")
	print("Keyboard and menu failures=",failed)
	quit(1 if failed else 0)
