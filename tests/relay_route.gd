extends SceneTree
## Drive the continuous map with actions, never by moving the body or assigning velocity.
const Atlas = preload("res://scripts/relay/atlas.gd")
var game
var player
var stage := 0
var trace := false
var collect := false
var failures := 0
var frame := 0
var pressed: Array[String] = []

func _initialize(): call_deferred("run")

func tap(action: String) -> void:
	Input.action_press(action)
	pressed.append(action)

func next(action: String) -> void:
	tap(action)
	stage += 1

func release() -> void:
	for action in ["move_right","move_left","move_up","move_down","adhere","jump","grapple","anchor","interact","dash"]:
		Input.action_release(action)
	pressed.clear()

func play(n: int) -> void:
	if game.riding: return
	var local := Atlas.local(n,player.position)
	var x := local.x
	var y := local.y
	var forward := "move_left" if Atlas.facing(n)<0 else "move_right"
	if n in [4,9] and game.nearby_stop>0 and not game.riding and stage < 10:
		Input.action_release(forward)
		tap("interact")
		stage = 10
		return
	var ring = player.engaged_anchor
	var grounded: bool = player.is_on_floor()
	match n:
		0,2,4,12:
			if stage == 0 and player.get_anchor_candidate() != null: next("anchor")
			elif stage == 1 and ring:
				if n == 0 and (not collect or n in game.shards) and x > 686 and y > 400: next("jump")
				if n == 2 and (not collect or n in game.shards) and x > 710 and y < 305: next("jump")
				if n == 4 and ring.charge >= 1 and player.get_hook_candidate(): next("grapple")
				if n == 12 and ring.charge >= 1 and x > 540 and y < 351: next("jump")
			elif n == 12 and stage == 2 and player.get_anchor_candidate() == game.rings[1]: next("anchor")
			elif n == 12 and stage == 3 and ring and ring.charge >= 1 and x > 975 and y < 304: next("jump")

		1:
			if stage == 0 and x >= 241:
				Input.action_press("jump")
				stage += 1
			elif stage == 1 and grounded and x > 430:
				Input.action_release("jump")
				stage += 1
			elif stage == 2 and x >= 474:
				Input.action_press("jump")
				stage += 1
			elif stage == 3 and x >= 594:
				Input.action_press("move_up")
				next("dash")
			elif stage == 4 and player.state != player.State.DASH and x > 665:
				Input.action_release("move_up")
				stage += 1
		3:
			if stage < 2 and player.get_interaction_candidate("hook") == game.hooks[stage]: next("grapple")
		5,11:
			if stage == 0 and x >= Atlas.DATA[n].cell.x - 26: next("interact")
			elif stage == 1 and x >= (274 if n==11 else 571):
				Input.action_press("jump")
				stage += 1
			elif n == 11 and stage == 2 and x > 410:
				next("dash")
			elif n == 11 and stage == 3 and x > 525 and grounded:
				Input.action_release("jump")
				stage += 1
			elif n == 11 and stage == 4 and x >= 624:
				Input.action_press("jump")
				stage += 1
			elif n == 11 and stage == 5 and x > 745:
				next("dash")
			elif stage in [2,6] and x >= Atlas.DATA[n].plate.x - 15: next("interact")
		6:
			if stage == 0 and x > 552:
				Input.action_press("adhere")
				Input.action_press("move_up")
				stage += 1
			elif stage == 1 and y < 219:
				Input.action_release("adhere")
				Input.action_release("move_up")
				stage += 1
			elif stage == 2 and x > 781:
				Input.action_press("jump")
				stage += 1
		7,13:
			if stage == 0 and x > Atlas.DATA[n].pad_at.x-12:
				Input.action_release(forward)
				next("interact")
			elif stage == 1 and player.launched_time > 0:
				Input.action_press(forward)
				stage += 1
			elif n == 7 and stage == 2 and x > 1445:
				Input.action_press("jump")
				stage += 1
			elif n == 7 and stage == 3 and x > 1560: next("dash")
			elif n == 13 and stage == 2 and x > 473 and player.get_anchor_candidate(): next("anchor")
			elif n == 13 and stage == 3 and ring and ring.charge >= 1 and player.get_hook_candidate(): next("grapple")
		9:
			if stage == 0 and player.get_hook_candidate(): next("grapple")
			elif stage == 1 and player.get_anchor_candidate(): next("anchor")
			elif stage == 2 and ring and ring.charge >= 1 and x > 802 and y < 255: next("jump")
		10:
			if stage == 0 and x > 488:
				Input.action_release(forward)
				stage += 1
			elif stage == 1 and y < 267:
				Input.action_press(forward)
				stage += 1
			elif stage == 2 and x > 647: next("dash")
		14:
			if stage == 0 and player.get_anchor_candidate() and x > 560: next("anchor")
			elif stage == 1 and ring and ring.charge >= 1 and player.get_hook_candidate(): next("grapple")

func run():
	game = load("res://scenes/relay/meridian.tscn").instantiate()
	game.save_enabled = false
	var args := OS.get_cmdline_user_args()
	var movie := "--record" in args
	if movie:
		args.remove_at(args.find("--record"))
		game.audio.recording = true
		root.mode = Window.MODE_FULLSCREEN
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	root.add_child(game)
	current_scene = game
	if movie:
		for i in 60: await physics_frame
		print("Recording at ",root.size," fullscreen=",root.mode == Window.MODE_FULLSCREEN," audio=",AudioServer.get_driver_name())
	collect = "--collect" in args
	var tested := 0
	trace = args.size() > int(collect)
	for n in game.ROOMS.size():
		if trace and str(n) not in args: continue
		tested += 1
		release()
		if game.index != n:
			if not trace: break
			game.load_room(n)
			if n==9: game.powered.assign([4,5])
		player = game.runner
		var last_view: Vector2 = game.camera.position
		var before: int = game.retries
		stage = 0
		var closest := INF
		var near := Vector2.ZERO
		Input.action_press("move_left" if Atlas.facing(n)<0 else "move_right")
		for tick in 950:
			await physics_frame
			if game.index != n or game.mode == game.COMPLETE: break
			for action in pressed: Input.action_release(action)
			pressed.clear()
			if game.retries > before: break
			if game.camera.position.distance_to(last_view)>34 or absf(game.camera.position.x-player.position.x)>766 or absf(game.camera.position.y-player.position.y)>432:
				push_error("Camera discontinuity at %s from %s to %s" % [player.position,last_view,game.camera.position])
				failures += 1
				break
			last_view = game.camera.position
			frame = tick
			play(n)
			var gap: float = player.position.distance_to(game.room.spark)
			if gap < closest:
				closest = gap
				near = player.position
			if trace and (tick%10 == 0 or not pressed.is_empty()):
				print(n," ",tick," stage ",stage," ",player.position," v ",player.velocity," held ",player.carried != null," ring ",player.engaged_anchor!=null," open ",game.sites[n].open)
		if game.index == n+1 or game.mode == game.COMPLETE:
			print("PASS ",n," ",game.ROOMS[n].name, " in ",frame," frames, shard ", int(closest),"px away at ",near)
		else:
			failures += 1
			print("FAIL ",n," ",game.ROOMS[n].name," frame ",frame," stage ",stage," ",player.position," retries ",game.retries-before," unlocked ",game.sites[n].open)
	if (not trace and tested != 15) or tested == 0 or (collect and game.shards.size() != tested):
		failures += 1
	print("Rooms tested=",tested," failures=",failures," shards=",game.shards)
	release()
	if movie and not failures:
		for i in 150: await physics_frame
	if movie:
		game.audio.stop_all()
		for i in 10: await physics_frame
	quit(1 if failures else 0)
