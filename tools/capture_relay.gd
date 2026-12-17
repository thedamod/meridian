extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var game = load("res://scenes/relay/meridian.tscn").instantiate()
	game.save_enabled = false
	root.add_child(game)
	current_scene = game
	for arg in OS.get_cmdline_user_args():
		var n := int(arg) if arg.is_valid_int() else 0
		game.runner.set_physics_process(true)
		game.set_physics_process(true)
		game.load_room(n)
		game.hud.flash = 0
		game.runner.courier.angle = 0
		for i in 14: await physics_frame
		if arg == "orbit":
			Input.action_press("move_right")
			for i in 32: await physics_frame
			Input.action_press("anchor")
			await physics_frame
			Input.action_release("anchor")
			for i in 74: await physics_frame
			Input.action_release("move_right")
		if arg in ["shaft","junction","hills"]:
			game.runner.position = {"shaft":Vector2(3780,-297),"junction":Vector2(3730,528),"hills":Vector2(1630,575)}[arg]
			await physics_frame
			game.runner.set_physics_process(false)
			game.set_physics_process(false)
			game.camera.position = game.runner.position - Vector2(0,120)
		elif arg.is_valid_int():
			game.set_physics_process(false)
			game.camera.position = game.Atlas.point(n,Vector2(640,360))
		game.camera.force_update_scroll()
		if arg == "pause": game.set_mode(game.PAUSE)
		if arg == "select": game.set_mode(game.SELECT)
		if arg == "finish": game.set_mode(game.COMPLETE)
		await process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/relay-room-%s.png" % (arg.pad_zeros(2) if arg.is_valid_int() else arg))
	quit()
