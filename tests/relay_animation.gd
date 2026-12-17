extends SceneTree
## Sample the rig after real player inputs, including every frame of a full jump.
const Motion = preload("res://scripts/relay/courier_motion.gd")
const S = Motion.State
var rig
var seen := {}
var capture := false

func _initialize(): call_deferred("run")

func sample(ticks: int):
	for tick in ticks:
		await physics_frame
		var state: int = rig.motion.state
		var frame: int = rig.motion.frame
		if not seen.has(state): seen[state] = {}
		if seen[state].has(frame): continue
		seen[state][frame] = true
		if capture:
			await RenderingServer.frame_post_draw
			var centre: Vector2i = rig.get_global_transform_with_canvas().origin.round()
			var view: Image = rig.get_viewport().get_texture().get_image()
			var crop := view.get_region(Rect2i(centre-Vector2i(18,21),Vector2i(36,36)))
			crop.save_png("/tmp/meridian-%s-%02d.png" % [S.keys()[state],frame])

func run():
	capture = "--capture" in OS.get_cmdline_user_args()
	var game = load("res://scenes/relay/meridian.tscn").instantiate()
	game.save_enabled = false
	root.add_child(game)
	current_scene = game
	rig = game.runner.courier
	await sample(300)
	Input.action_press("move_right")
	await sample(35)
	Input.action_release("move_right")
	await sample(14)
	Input.action_press("jump")
	await sample(58)
	Input.action_release("jump")
	await sample(25)
	Input.action_press("jump")
	await sample(12)
	Input.action_release("jump")
	Input.action_press("dash")
	await sample(14)
	Input.action_release("dash")
	var failed := false
	for state in [S.IDLE,S.RUN,S.JUMP,S.FALL,S.DASH,S.LAND]:
		var count: int = seen.get(state,{}).size()
		print(S.keys()[state]," ",count)
		if count != Motion.COUNT[state]:
			push_error("Missing frames from "+S.keys()[state]+": "+str(seen.get(state,{}).keys()))
			failed = true
	quit(1 if failed else 0)
