extends "res://scripts/level.gd"

const Atlas := preload("res://scripts/relay/atlas.gd")
const ROOMS := Atlas.DATA
const SITE := preload("res://scripts/relay/site.gd")
const BASE_PLAYER := preload("res://scenes/player.tscn")
const RUNNER := preload("res://scripts/relay/runner.gd")
signal return_requested
enum {PLAY, PAUSE, COMPLETE, STORY, SELECT, CONTROLS}
var fresh_run := false
var save_path := "user://meridian.cfg"
var select_from := PAUSE
var mode := PLAY
var story: Dictionary = preload("res://scripts/relay/story.gd").INTRO
var index := 0
var tier := 0
var highest := 0
var room: Dictionary
var elapsed := 0.0
var retries := 0
var shards: Array = []
var powered: Array = []
var visited: Array = []
var crossed: Array = []
var closing := false
var save_enabled := true
var level := Node2D.new()
var camera := Camera2D.new()
var runner
var sites: Array = []
var rings: Array = []
var hooks: Array = []
var hud := preload("res://scripts/relay/hud.gd").new()
var audio := preload("res://scripts/relay/sound.gd").new()
const VIEW_SIZE := Vector2i(800,450)
const PIXEL := Vector2(2,2)
var view_centres := Rect2()
var follow := Vector2.ZERO
var focus_x := 640.0
var camera_velocity := Vector2.ZERO
var ride_tier := 0
var riding := false
var ride_start := Vector2.ZERO
var ride_end := Vector2.ZERO
var ride_time := 0.0
var ride_target := 0
var checkpoint := 0
var checkpoint_pos := Vector2.ZERO
var prompt := ""
var shortcut := false
var nearby_stop := -1
var history
var landscape

func _ready() -> void:
	super._ready()
	add_keys("map",[KEY_M,KEY_TAB])
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	var window := get_window()
	window.title = "Meridian"
	window.content_scale_size = Vector2i(1280,720)
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	add_child(audio)
	var overlay := CanvasLayer.new()
	add_child(overlay)
	hud.game = self
	overlay.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cfg := ConfigFile.new()
	if save_enabled and not fresh_run and cfg.load(save_path) == OK:
		index = clampi(cfg.get_value("run","room",0),0,ROOMS.size()-1)
		highest = clampi(cfg.get_value("run","highest",index),index,ROOMS.size()-1)
		shards = cfg.get_value("run","shards",[])
		retries = cfg.get_value("run","retries",0)
		elapsed = cfg.get_value("run","time",0)
		audio.muted = cfg.get_value("run","mute",false)
		visited = cfg.get_value("run","visited",range(highest+1))
		crossed = cfg.get_value("run","crossed",range(index))
		powered = cfg.get_value("run","powered",range(index))
		shortcut = cfg.get_value("run","shortcut",false)
		checkpoint_pos = cfg.get_value("run","position",Vector2.ZERO)
	_build_world()
	var restored := checkpoint_pos
	load_room(index)
	if restored != Vector2.ZERO:
		_checkpoint(restored,index)
		runner.position = restored
		_snap_camera()
	if cfg.get_value("run","complete",false): set_mode(COMPLETE)

func save_run() -> void:
	if not save_enabled: return
	var cfg := ConfigFile.new()
	var values := {"room":checkpoint,"highest":highest,"shards":shards,"retries":retries,
		"time":elapsed,"mute":audio.muted,"visited":visited,"powered":powered,"crossed":crossed,
		"position":checkpoint_pos,"shortcut":shortcut,
		"complete":mode == COMPLETE or (mode == SELECT and select_from == COMPLETE)}
	for key in values: cfg.set_value("run",key,values[key])
	if cfg.save(save_path) != OK: hud.say("Could not save progress")

func _build_world() -> void:
	var frame := SubViewportContainer.new()
	frame.size = Vector2(VIEW_SIZE)*2
	frame.scale = Vector2(1280,720)/frame.size
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.stretch = true
	frame.stretch_shrink = 2
	add_child(frame)
	var viewport := SubViewport.new()
	viewport.size = VIEW_SIZE
	viewport.disable_3d = true
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	viewport.snap_2d_transforms_to_pixel = true
	frame.add_child(viewport)
	level.name = "Facility"
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	viewport.add_child(level)
	runner = BASE_PLAYER.instantiate()
	runner.set_script(RUNNER)
	runner.movement = preload("res://resources/parkour_movement.tres")
	runner.respawned.connect(_on_retry)
	runner.action_sound.connect(audio.play)
	level.add_child(runner)
	camera.zoom = Vector2(.5,.5)
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	level.add_child(camera)
	camera.make_current()
	history = preload("res://scripts/industrial/player_motion_history.gd").new()
	history.player = runner
	level.add_child(history)
	landscape = preload("res://scenes/relay/landscape.tscn").instantiate()
	level.add_child(landscape)
	_set_camera_bounds()
	for n in ROOMS.size():
		var site := SITE.new()
		site.game = self
		site.index = n
		site.name = ROOMS[n].name
		sites.append(site)
		level.add_child(site)
	var links := preload("res://scripts/relay/links.gd").new()
	links.game = self
	links.landscape = landscape
	level.add_child(links)

func _focus(n: int) -> void:
	index = n
	tier = int(n/5)
	highest = maxi(highest,n)
	room = sites[n].room
	rings = sites[n].rings
	hooks = sites[n].hooks
	runner.death_y = 748 - tier*Atlas.RISE
	runner.ceiling = 20 - tier*Atlas.RISE
	audio.set_zone(tier)
	hud.notice_time = 0
	if n not in visited:
		visited.append(n)
		if story.has(n): set_mode(STORY)

func _checkpoint(p: Vector2,n: int) -> void:
	checkpoint = n
	checkpoint_pos = p
	runner.spawn_position = p

# Initial spawn and developer captures. Walking across the map never calls this.
func load_room(n: int) -> void:
	set_mode(PLAY)
	_focus(n)
	_checkpoint(room.start-Vector2(0,20),n)
	runner.position = checkpoint_pos
	runner.velocity = Vector2.ZERO
	runner.engaged_anchor = null
	runner.gravity_source = null
	runner.hook_target = null
	runner.hook_coasting = false
	runner.contacts_valid = false
	runner.state = runner.State.AIRBORNE
	runner.facing = Atlas.facing(n)
	hud.flash = 1
	_snap_camera()

func _set_camera_bounds() -> void:
	# Use the intersection so changing floors never exposes a shorter bank.
	var west := -INF
	var east := INF
	for floor_index in 3:
		var left = landscape.get_node("Terminal%d_0" % floor_index)
		var right = landscape.get_node("Terminal%d_1" % floor_index)
		west = maxf(west,left.to_global(left.profile[0]).x)
		east = minf(east,right.to_global(right.profile[-1]).x)
	# Inset a single art pixel to allow for the last camera snap.
	var pad := PIXEL.x
	camera.limit_left = ceili(west+pad)
	camera.limit_right = floori(east-pad)
	var half := Vector2(VIEW_SIZE)*.5/camera.zoom
	camera.limit_top = floori(360-2*Atlas.RISE-half.y)
	camera.limit_bottom = ceili(360+half.y)
	var first := Vector2(camera.limit_left,camera.limit_top)+half
	var last := Vector2(camera.limit_right,camera.limit_bottom)-half
	view_centres = Rect2(first,last-first)

func _place_camera() -> void:
	# Clamp the spring itself, including the velocity that could carry it
	# through a limit when a ride ends or the player reverses direction.
	var bounded := follow.clamp(view_centres.position,view_centres.end)
	if bounded.x != follow.x: camera_velocity.x = 0
	if bounded.y != follow.y: camera_velocity.y = 0
	follow = bounded
	camera.position = follow.snapped(PIXEL).clamp(view_centres.position,view_centres.end)

func _snap_camera() -> void:
	focus_x = _frame_x(runner.position.x+Atlas.facing(index)*180)
	camera_velocity = Vector2.ZERO
	follow = Vector2(focus_x,360-tier*Atlas.RISE)
	_place_camera()
	camera.reset_smoothing()

func _on_retry() -> void:
	retries += 1
	audio.play("retry")
	hud.flash = .45
	for site in sites: site.reset_cell()
	_focus(checkpoint)
	_snap_camera.call_deferred()

func can_ride(which: int) -> bool:
	match which:
		1: return 4 in powered
		2: return 5 in powered and 9 in powered and 4 in powered
		3: return shortcut or tier == 2
	return false

func _travel(dest: Vector2,n: int) -> void:
	ride_tier = tier
	ride_start = runner.position
	ride_end = dest
	ride_target = n
	ride_time = 0.0
	riding = true
	runner.velocity = Vector2.ZERO
	runner.courier.on_rail = true
	runner.set_physics_process(false)
	audio.play("door")

func _ride(delta: float) -> void:
	ride_time = minf(1,ride_time+delta*.68)
	var weight := smoothstep(0,1,ride_time)
	runner.position = ride_start.lerp(ride_end,weight)
	if absf(ride_start.x-ride_end.x)>300:
		runner.position.y -= sin(weight*PI)*218
	_update_camera(delta)
	if ride_time < 1: return
	riding = false
	_focus(ride_target)
	_checkpoint(ride_end,index)
	runner.courier.on_rail = false
	runner.set_physics_process(true)
	runner.contacts_valid = false
	runner._pending_presses.clear()
	runner._pending_releases.clear()
	save_run()

func _navigation() -> void:
	nearby_stop = -1
	var use: bool = Input.is_action_just_pressed("interact") or runner._pending_presses.has("interact")
	var button := "Y" if runner.controller_active else "F"
	var p: Vector2 = runner.position
	for i in range(1,Atlas.STOPS.size()):
		var stop: Array = Atlas.STOPS[i]
		for k in 2:
			if p.distance_to(stop[k]) > 89: continue
			nearby_stop = i
			if not can_ride(i):
				prompt = ["","Power the water clock","West lift requires the water clock, generator and flywheel","Opens from the ridge"][i]
				return
			prompt = "%s   %s" % [button,"↑" if k==0 else "↓"]
			if use and not runner.carried and runner.is_on_floor():
				if i == 3: shortcut = true
				_travel(stop[1-k]-Vector2(0,20),stop[3-k])
			return
	if index in crossed and not runner.carried and runner.is_on_floor():
		var near_exit: bool = p.distance_to(room.exit) < 57
		if near_exit or p.distance_to(room.start) < 57:
			if Input.is_action_pressed("move_down"): prompt = "↓ + %s   return rail" % button
			if use and Input.is_action_pressed("move_down"):
				_travel((room.start if near_exit else room.exit)-Vector2(0,20),index)

func _physics_process(delta: float) -> void:
	if mode != PLAY: return
	elapsed += delta
	prompt = ""
	if riding:
		_ride(delta)
		return
	if Input.is_action_just_pressed("reset"):
		runner._respawn()
		return
	var p: Vector2 = runner.position
	runner.in_shaft = absf(p.x-3760) < 238 and tier < 2
	if runner.in_shaft:
		tier = 0 if p.y > -392 else 1
		runner.death_y = 748
	var n := Atlas.nearest(p,tier)
	if n != index: _focus(n)
	if runner.in_shaft: runner.death_y = 748
	_navigation()
	if riding: return
	if runner.is_on_floor() and p.distance_to(room.start)<42 and checkpoint != index:
		_checkpoint(room.start-Vector2(0,20),index)
		save_run()
	if not shards.has(index) and p.distance_to(room.spark)<36:
		shards.append(index)
		audio.play("shard")
		save_run()
	if sites[index].open and absf(p.x-room.exit.x)<43 and absf(p.y-room.exit.y+41)<60:
		if index not in crossed:
			crossed.append(index)
			_checkpoint(room.exit-Vector2(0,20),index)
			save_run()
		if index == 14:
			set_mode(COMPLETE)
			save_run()
	_update_camera(delta)

func _frame_x(x: float) -> float:
	# The opening vista is stable until the player walks past its centre.
	if tier == 0: x = maxf(minf(640+runner.position.x,640),x)
	return clampf(x,view_centres.position.x,view_centres.end.x)

func _update_camera(delta: float) -> void:
	var p: Vector2 = runner.position
	# A dead zone filters footwork and quick reversals. While attached the hub
	# stays framed, independent of the player's instantaneous tangent velocity.
	if runner.engaged_anchor:
		focus_x = runner.engaged_anchor.position.x
	elif runner.in_shaft and not riding:
		focus_x = 3760
	else:
		focus_x = clampf(focus_x,p.x-85,p.x+85)
	var y := 360.0-tier*Atlas.RISE
	if riding:
		y = 360.0-lerpf(ride_tier,int(ride_target/5),smoothstep(0,1,ride_time))*Atlas.RISE
	elif runner.in_shaft:
		y = clampf(p.y-55,-840,360)
	var target := Vector2(_frame_x(focus_x),y)
	# Analytic critically damped spring. Only the final view is pixel snapped.
	var frequency := 9.0
	var offset := follow-target
	var slope := camera_velocity + offset*frequency
	var falloff := exp(-frequency*delta)
	follow = target + (offset+slope*delta)*falloff
	camera_velocity = (camera_velocity-slope*frequency*delta)*falloff
	_place_camera()

func set_mode(value: int) -> void:
	if value == SELECT: select_from = mode
	mode = value
	get_tree().paused = mode != PLAY
	hud.selection = 0
	hud.menu_items.clear()
	if mode == PAUSE:
		hud.menu_items.assign(["Resume","Retry","Map","Sound off" if not audio.muted else "Sound on","Controls"])
	if mode == COMPLETE: hud.menu_items.assign(["Map"])
	if mode in [PAUSE,COMPLETE]:
		if return_requested.has_connections(): hud.menu_items.append("Main menu")
		elif mode == COMPLETE: hud.menu_items.append("New run")
		if not OS.has_feature("web"): hud.menu_items.append("Quit")
	if mode in [CONTROLS,SELECT,STORY]: hud.menu_items.append("Continue" if mode==STORY else "Back")
	hud.layout_menu()
	if mode == PLAY:
		runner._event_held.clear()
		if Input.is_action_pressed("jump"): runner._event_held["jump"] = true
		runner._pending_presses.clear()
		runner._pending_releases.clear()

func _input(event: InputEvent) -> void:
	if closing: return
	var clicked := mode!=PLAY and hud.pointer(event)>=0
	if not clicked and (not event.is_pressed() or event.is_echo()): return
	var key: int = event.keycode if event is InputEventKey else 0
	var button: int = event.button_index if event is InputEventJoypadButton else -1
	if key == KEY_ESCAPE or button == JOY_BUTTON_START or (button == JOY_BUTTON_B and mode != PLAY):
		if mode == CONTROLS:
			set_mode(PAUSE)
			hud.selection = 4
		elif mode == SELECT:
			set_mode(select_from)
		elif mode in [PAUSE, PLAY]:
			set_mode(PLAY if mode == PAUSE else PAUSE)
			save_run()
		return
	if event.is_action_pressed("map") and mode in [PLAY,SELECT]:
		set_mode(select_from if mode == SELECT else SELECT)
		return
	if mode == PLAY: return
	var confirm := clicked or key in [KEY_ENTER,KEY_SPACE] or button == JOY_BUTTON_A
	if confirm: get_viewport().set_input_as_handled()
	if mode in [SELECT,STORY,CONTROLS]:
		if confirm:
			if mode == CONTROLS:
				set_mode(PAUSE)
				hud.selection = 4
			else: set_mode(select_from if mode == SELECT else PLAY)
		return
	var step := hud.menu_step(event)
	if step:
		hud.selection = posmod(hud.selection+step,hud.menu_items.size())
	elif confirm:
		match hud.menu_items[hud.selection]:
			"Resume": set_mode(PLAY)
			"Retry":
				riding = false
				runner.courier.on_rail = false
				runner.set_physics_process(true)
				set_mode(PLAY)
				runner._respawn()
			"Map": set_mode(SELECT)
			"Controls": set_mode(CONTROLS)
			"Main menu":
				closing = true
				return_requested.emit.call_deferred()
				return
			"Sound off","Sound on":
				audio.muted = not audio.muted
				set_mode(PAUSE)
				hud.selection = 3
			"New run":
				elapsed = 0
				retries = 0
				shards.clear()
				crossed.clear()
				visited.clear()
				powered.clear()
				highest = 0
				shortcut = false
				set_mode(PLAY)
				_checkpoint(Vector2.ZERO,0)
				save_run()
				get_tree().reload_current_scene.call_deferred()
				return
			"Quit":
				_close_game()
				return
		save_run()

func _process(_delta: float) -> void:
	pass # The campaign handles retry in the physics tick.

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready(): _close_game()

func _close_game() -> void:
	if closing: return
	closing = true
	save_run()
	get_tree().paused = true
	audio.stop_all()
	# Let the audio mixer release active streams before the scene tree exits.
	await get_tree().create_timer(0.15, true, false, true).timeout
	get_tree().quit()

func _exit_tree() -> void:
	get_tree().auto_accept_quit = true
