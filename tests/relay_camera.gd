extends SceneTree
## Test the actual rendered rectangle, including the final Camera2D limits.
var game
var failures := 0
var samples := 0

func _initialize(): call_deferred("run")

func check(ok: bool, message: String) -> void:
	if ok: return
	if failures < 5: push_error(message)
	failures += 1

func sample(ticks: int):
	var camera: Camera2D = game.camera
	var half := camera.get_viewport_rect().size*.5/camera.zoom
	var last := camera.position
	for i in ticks:
		await physics_frame
		camera.force_update_scroll()
		var c := camera.get_screen_center_position()
		check(c.x-half.x > -440 and c.x+half.x < 10040,"Terrain edge visible at "+str(c))
		check(c.y-half.y >= -2490 and c.y+half.y <= 810,"Vertical overrun at "+str(c))
		check(c.distance_to(last)<34,"Camera jump from %s to %s" % [last,c])
		check(c.is_equal_approx(camera.position),"Rendered view disagrees with spring")
		var offset: Vector2 = (c-game.runner.position).abs()
		check(offset.x < half.x-32 and offset.y < half.y-17,"Courier outside frame at "+str(game.runner.position))
		last = c
		samples += 1

func check_scenery():
	var trees := 0
	for site in game.sites:
		var door: Vector2 = site.room.exit
		check(is_equal_approx(door.y,site.landing.height_at(door.x)),site.name+" exit off terrain")
		for foot in site.scenery.roots:
			var attached := false
			for bank in [site.entrance,site.landing]:
				var x: float = bank.to_local(foot).x
				if x >= bank.profile[0].x and x <= bank.profile[-1].x:
					attached = is_equal_approx(foot.y,bank.height_at(foot.x))
			check(attached,site.name+" floating tree at "+str(foot))
			trees += 1
	check(trees>=10,"Missing scenery samples")
	print("Grounded tree samples=",trees)

func run():
	game = load("res://scenes/relay/meridian.tscn").instantiate()
	game.save_enabled = false
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	check_scenery()
	for tier in 3:
		for side in 2:
			var terminal = game.landscape.get_node("Terminal%d_%d" % [tier,side])
			var x := 9610. if side else -10.
			game.load_room(game.Atlas.nearest(Vector2(x,0),tier))
			game.runner.position = Vector2(x,terminal.height_at(x)-20)
			game._snap_camera()
			var move := "move_right" if side else "move_left"
			Input.action_press(move)
			await sample(105)
			Input.action_release(move)
			check(absf(game.runner.position.x - (9992. if side else -392.))<1,"Missed outer boundary")
	# Each vertical ride traverses the join in both directions.
	for i in range(1,game.Atlas.STOPS.size()):
		var stops: Array = game.Atlas.STOPS[i]
		game.load_room(stops[2])
		game.runner.position = stops[0]-Vector2(0,20)
		game._snap_camera()
		for k in [1,0]:
			game._travel(stops[k]-Vector2(0,20),stops[2+k])
			await sample(140)
			check(not game.riding and game.index==stops[2+k],"Incomplete lift ride")
	print("Camera samples=",samples," failures=",failures)
	quit(1 if failures else 0)
