extends SceneTree
## Check each planted boot against the physics surface, including standing
## past a ledge and moving up the adhesive wall. Optional --capture saves
## native game pixels for a visual check, without resizing the game window.
var game
var runner
var rig
var failed := 0
var samples := 0
var capture := false

func _initialize(): call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if ok: return
	failed += 1
	if failed < 8: push_error(detail+" at "+str(runner.position))

func verify() -> void:
	if not rig.grounded:
		check(not rig.planted.has(true),"Foot pinned in midair")
		return
	check(rig.planted.has(true),"No stance foot")
	for i in 2:
		if not rig.planted[i]: continue
		var foot: Vector2 = rig.to_global(rig.soles[i])
		var query := PhysicsRayQueryParameters2D.create(foot-runner.gravity_down*3,
			foot+runner.gravity_down*3,runner.collision_mask,[runner.get_rid()])
		var hit: Dictionary = runner.get_world_2d().direct_space_state.intersect_ray(query)
		check(not hit.is_empty() and hit.position.distance_to(foot)<.2,"Boot separated from surface")
		samples += 1

func snapshot(label: String) -> void:
	if not capture: return
	await RenderingServer.frame_post_draw
	var centre: Vector2i = runner.get_global_transform_with_canvas().origin.round()
	var view: Image = runner.get_viewport().get_texture().get_image()
	view.get_region(Rect2i(centre-Vector2i(18,21),Vector2i(36,36))).save_png("/tmp/courier-"+label+".png")

func settle(n: int, p: Vector2) -> void:
	game.load_room(n)
	runner.position = p
	game._snap_camera()
	for frame in 24: await physics_frame
	check(rig.grounded and rig.planted.all(func(value):return value),"Idle stance")
	verify()

func run():
	capture = "--capture" in OS.get_cmdline_user_args()
	game = load("res://scenes/relay/meridian.tscn").instantiate()
	game.save_enabled = false
	root.add_child(game)
	current_scene = game
	runner = game.runner
	rig = runner.courier
	await settle(0,Vector2(158,504))
	await snapshot("idle")
	Input.action_press("move_right")
	for i in 14:
		await physics_frame
		verify()
		if i in [2,3,4,5,6,7]: await snapshot("run%d"%i)
	Input.action_release("move_right")
	Input.action_press("jump")
	await physics_frame
	Input.action_release("jump")
	await physics_frame
	check(not rig.grounded,"Jump still grounded")
	await snapshot("jump")
	for i in 55:
		await physics_frame
		verify()
		if rig.grounded:
			await snapshot("land")
			break
	check(rig.grounded,"Landing missed")
	await settle(0,Vector2(460,513))
	await snapshot("ledge")
	Input.action_press("move_right")
	for frame in 8:
		await physics_frame
		verify()
	Input.action_release("move_right")
	check(not rig.grounded,"Walked off edge in a standing pose")
	await settle(0,Vector2(1450,465))
	await snapshot("slope")
	for action in ["move_right","move_left"]:
		Input.action_press(action)
		for i in 24:
			await physics_frame
			verify()
		Input.action_release(action)
	await settle(6,Vector2(6960,-659))
	Input.action_press("move_left")
	Input.action_press("adhere")
	Input.action_press("move_up")
	var wall_frames := 0
	for i in 35:
		await physics_frame
		verify()
		if rig.grounded and absf(runner.gravity_down.x)>.95:
			wall_frames += 1
			if wall_frames == 10: await snapshot("wall")
	for action in ["move_left","adhere","move_up"]: Input.action_release(action)
	check(wall_frames>10,"Wall run not sampled")
	print("Planted boot samples=",samples," wall frames=",wall_frames," failures=",failed)
	quit(1 if failed else 0)
