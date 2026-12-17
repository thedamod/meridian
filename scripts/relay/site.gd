extends Node2D

const Atlas = preload("res://scripts/relay/atlas.gd")
var game
var runner
var index: int
var room: Dictionary
var top: float
var rings: Array = []
var hooks: Array = []
var flow
var cell
var gate: CollisionShape2D
var open := false
var entrance
var landing
var scenery

func _bank(n: int):
	return game.landscape.get_node("Bank%02d_%d" % [index,n])

func _box(node: Node2D, pos: Vector2, size: Vector2) -> CollisionShape2D:
	node.position = pos
	var hit := CollisionShape2D.new()
	hit.shape = RectangleShape2D.new()
	hit.shape.size = size
	node.add_child(hit)
	add_child(node)
	return hit

func _ready() -> void:
	room = Atlas.site(index)
	top = Atlas.origin(index).y
	runner = game.runner
	entrance = _bank(0)
	landing = _bank(room.ground.size()-1)
	# All mounted devices share their collision bank's actual profile.
	for key in ["start","exit","cell","plate","pad_at"]:
		if key in room:
			var bank = landing if key in ["exit","plate"] else entrance
			room[key].y = bank.height_at(room[key].x)
	open = not (room.has("cell") or room.has("turns")) or index in game.powered
	var bg := preload("res://scripts/relay/scenery.gd").new()
	scenery = bg
	bg.entrance = entrance
	bg.landing = landing
	bg.zone = int(index/5)
	bg.index = index
	bg.runner = runner
	bg.position = Atlas.origin(index)
	bg.scale.x = Atlas.facing(index)
	add_child(bg)
	for spec in room.get("walls",[]):
		var wall := StaticBody2D.new()
		wall.collision_layer = 5
		_box(wall,Vector2(spec[0]+spec[2]*.5,spec[1]+spec[3]*.5),Vector2(spec[2],spec[3]))
		wall.draw.connect(func():
			wall.draw_rect(Rect2(-19,-166,38,710),Color("1e2427"))
			wall.draw_rect(Rect2(14,-166,4,332),Color("93e5d5")))
	for spec in room.get("anchors",[]):
		var ring := preload("res://scripts/relay/anchor.gd").new()
		ring.position = Vector2(spec[0],spec[1])
		ring.outdoor = index >= 10
		ring.kind = 1
		ring.radius = spec[2]
		ring.runner = runner
		ring.needs_charge = room.has("turns")
		if ring.needs_charge and open: ring.charge = 1.0
		ring.powered.connect(_power)
		rings.append(ring)
		add_child(ring)
	for spec in room.get("hooks",[]):
		var pin := preload("res://scripts/hook.gd").new()
		pin.position = Vector2(spec[0],spec[1])
		pin.range = spec[2]
		pin.hide()
		hooks.append(pin)
		add_child(pin)
	for spec in room.get("spikes",[]):
		var teeth := preload("res://scripts/trial_hazard.gd").new()
		teeth.length = spec[2]
		_box(teeth,Vector2(spec[0],spec[1]),Vector2(spec[2],18)).position.y = -6
	if room.has("cell"):
		cell = preload("res://scripts/cube.gd").new()
		cell.set_carried(false)
		_box(cell,room.cell-Vector2(0,18),Vector2(36,36))
		if open: _socket()
	if room.has("pad_at"):
		var pad := preload("res://scripts/launch_pad.gd").new()
		pad.direction = Vector2(.7*Atlas.facing(index),-.714)
		pad.speed = 1200
		pad.hide()
		_box(pad,room.pad_at-Vector2(0,15),Vector2(92,38))
	if room.has("lift"):
		var field := preload("res://scripts/gravity_field.gd").new()
		field.hide()
		field.size = room.lift.size
		field.position = room.lift.get_center()
		add_child(field)
	if room.has("flow"):
		flow = preload("res://scripts/funnel.gd").new()
		flow.curve = Curve2D.new()
		var points: Array = room.flow
		for i in points.size():
			var t: Vector2 = (points[mini(points.size()-1,i+1)] - points[maxi(0,i-1)]) * 0.18
			flow.curve.add_point(points[i],-t,t)
		flow.hide()
		flow.width = 132
		flow.travel_speed = 610
		add_child(flow)
	if not open:
		gate = _box(StaticBody2D.new(),room.exit-Vector2(0,330),Vector2(22,660))
	var devices := preload("res://scripts/relay/devices.gd").new()
	devices.room = room
	devices.runner = runner
	devices.game = game
	devices.site = self
	devices.z_index = 3
	add_child(devices)

func _power() -> void:
	game.audio.play("power")
	if not rings.all(func(ring): return ring.charge >= 1):
		game.hud.say("One ring left")
		return
	open = true
	gate.set_deferred("disabled",true)
	game.powered.append(index)
	game.hud.say("Power restored")
	game.save_run()

func _socket() -> void:
	cell.position = room.plate - Vector2(0,18)
	cell.set_physics_process(false)
	cell.remove_from_group("carryables")

func reset_cell() -> void:
	if not cell or open: return
	if runner.carried == cell: runner.carried = null
	cell.set_carried(false)
	cell.position = room.cell - Vector2(0,18)

func _physics_process(_delta: float) -> void:
	if cell and not open:
		if cell.position.y > top + 745: reset_cell()
		if not cell.held and cell.position.distance_to(room.plate - Vector2(0,18)) < 44:
			_socket()
			_power()
