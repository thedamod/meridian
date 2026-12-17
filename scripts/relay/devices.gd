extends Node2D

var room: Dictionary
var runner
var game
var site
var clock := 0.0
const INK := Color("11181b")
const LIGHT := Color("e8f1ec")
const GOLD := Color("ebc791")
const AQUA := Color("89d6c7")

func _process(delta: float) -> void:
	var center: Vector2 = (room.start+room.exit)*.5
	visible = absf(center.x-game.camera.position.x)<1540 and absf(center.y-game.camera.position.y)<960
	if not visible: return
	clock += delta
	queue_redraw()

func _glow(p: Vector2, color: Color, radius: float) -> void:
	for i in 12:
		draw_circle(p,radius*(1-i/12.0),Color(color,.008+i*.002))

func _exit_door(p: Vector2) -> void:
	var lit := AQUA if site.open else GOLD
	# Recessed lift doors part as the runner approaches the threshold.
	var open := smoothstep(235,64,p.distance_to(runner.position)) if site.open else 0.0
	draw_rect(Rect2(p.x-48,p.y-112,96,112),Color("1b2225"))
	draw_rect(Rect2(p.x-40,p.y-98,80,98),INK)
	draw_rect(Rect2(p.x-34,p.y-91,68,91),Color("0a1011"))
	var width := roundf(32-open*30)
	for side in [-1,1]:
		var x: float = p.x-33 if side==-1 else p.x+33-width
		draw_rect(Rect2(x,p.y-91,width,91),Color("323a3e"))
		draw_rect(Rect2(x,p.y-35,width,3),Color("282d30"))
		if not site.open: draw_rect(Rect2(x,p.y-40,width,3),Color(GOLD,.52))
	draw_rect(Rect2(p.x-26,p.y-103,52,4),lit)
	_glow(p-Vector2(0,101),lit,43)
	if site.open:
		var a := p + Vector2(sin(clock*2)*2,-48)
		draw_polyline(PackedVector2Array([a+Vector2(-4,-8),a+Vector2(4,0),a+Vector2(-4,8)]),LIGHT,2)
	else:
		draw_arc(p-Vector2(0,54),6,PI,TAU,14,GOLD,2)
		draw_rect(Rect2(p.x-9,p.y-54,18,13),GOLD)
		draw_rect(Rect2(p.x-1,p.y-50,3,6),INK)

func _gate(p: Vector2) -> void:
	# A physical footing and visible emitter explain the height of the field.
	draw_rect(Rect2(p.x-20,p.y-8,40,14),INK)
	draw_rect(Rect2(p.x-10,p.y-96,20,94),INK)
	draw_rect(Rect2(p.x-14,p.y-100,28,7),GOLD)
	var beam_end: float = site.top-100
	draw_line(p-Vector2(0,100),Vector2(p.x,beam_end),Color(INK,.36),8)
	draw_line(p-Vector2(0,100),Vector2(p.x,beam_end),GOLD,2)
	for i in 14:
		var y := p.y-102-fmod(i*47.+clock*42.,p.y-102.-beam_end)
		draw_line(Vector2(p.x-3,y),Vector2(p.x+3,y),Color(LIGHT,.7),2)

func _draw() -> void:
	if site.index == 14:
		_exit_door(room.exit)
	elif not site.open:
		var pos: Vector2 = room.exit
		_gate(pos)
		draw_rect(Rect2(pos.x-14,pos.y-79,28,33),INK)
		draw_rect(Rect2(pos.x-6,pos.y-69,12,12),GOLD,false,2)
	else:
		var pos: Vector2 = room.exit
		draw_rect(Rect2(pos.x-12,pos.y-6,24,10),INK)
		draw_rect(Rect2(pos.x-6,pos.y-43,12,45),INK)
		draw_rect(Rect2(pos.x-4,pos.y-40,8,8),AQUA)
		_glow(pos-Vector2(0,36),AQUA,35)
	var outdoor: bool = site.index >= 10
	var mark := INK if outdoor else LIGHT
	if not game.shards.has(site.index):
		var p: Vector2 = room.spark + Vector2(0,sin(clock*2.6)*3)
		_glow(p,GOLD,26)
		draw_set_transform(p,PI/4)
		draw_rect(Rect2(-8,-8,16,16),Color(INK,.84))
		draw_rect(Rect2(-7,-7,14,14),GOLD,false,2)
		draw_rect(Rect2(-2,-2,4,4),LIGHT)
		draw_set_transform(Vector2.ZERO)
	for hook in site.hooks:
		var p: Vector2 = hook.position
		var selected: bool = runner.get_hook_candidate() == hook
		if outdoor:
			var base_x := p.x + (66 if site.index == 14 else 94)
			var foot := Vector2(base_x,site.landing.height_at(base_x)+4)
			var joint := Vector2(foot.x,p.y-36)
			draw_line(foot,joint,INK,5)
			draw_line(joint,p-Vector2(0,36),INK,4)
			draw_line(joint+Vector2(0,30),joint-Vector2(30,0),INK,3)
			draw_line(p-Vector2(0,36),p,INK,2)
			draw_rect(Rect2(foot-Vector2(10,12),Vector2(20,12)),INK)
		else:
			draw_line(Vector2(p.x,site.top),p,Color(INK,.78),2)
		draw_rect(Rect2(p-Vector2(12,12),Vector2(24,24)),Color("795f42"))
		draw_rect(Rect2(p-Vector2(9,9),Vector2(18,18)),GOLD,false,2)
		draw_rect(Rect2(p-Vector2(3,3),Vector2(6,6)),LIGHT)
		if selected:
			draw_arc(p,25,0,TAU,40,mark,1.4,true)
	if room.has("cell"):
		var p: Vector2 = site.cell.position
		draw_rect(Rect2(p-Vector2(18,18),Vector2(36,36)),Color("232c2e"))
		draw_rect(Rect2(p-Vector2(17,17),Vector2(34,34)),GOLD,false,2)
		draw_rect(Rect2(p-Vector2(5,5),Vector2(10,10)),GOLD,false,2)
		draw_rect(Rect2(room.plate-Vector2(44,6),Vector2(88,6)),INK)
		draw_rect(Rect2(room.plate-Vector2(40,5),Vector2(80,3)), AQUA if site.open else GOLD)
	if room.has("pad_at"):
		var p: Vector2 = room.pad_at
		draw_rect(Rect2(p-Vector2(48,7),Vector2(96,7)),INK)
		draw_rect(Rect2(p-Vector2(42,7),Vector2(84,3)),AQUA)
		var v := p+Vector2(0,-35+sin(clock*2)*3)
		draw_polyline(PackedVector2Array([v+Vector2(-14,9),v+Vector2(0,-13),v+Vector2(14,9),v+Vector2(-14,9)]),mark,1.8,true)
		draw_arc(p-Vector2(0,20),51,0,TAU,64,Color(mark,.38),1,true)
	if room.has("flow"):
		var path: Curve2D = site.flow.curve
		var rail := Color(mark,.57)
		for side in [-1,1]:
			var points := PackedVector2Array()
			for n in 121:
				var p := path.sample_baked(n/120.0*path.get_baked_length())
				points.append(p+site.flow.direction_at(p).orthogonal()*side*63)
			draw_polyline(points,rail,1.5,true)
		for i in 29:
			var d := fmod(i/29.0 + clock*.46,1)*path.get_baked_length()
			var p := path.sample_baked(d)
			var t: Vector2 = site.flow.direction_at(p)
			var start := p+t.orthogonal()*sin(i*12.8)*44
			draw_line(start,start+t*15,rail,1.6,true)
	if room.has("lift"):
		draw_rect(room.lift,Color("684c8548"))
		draw_rect(room.lift,Color("624e6daa"),false,2)
		for i in 12:
			var p: Vector2 = room.lift.position + Vector2(25+fmod(i*77.7,235),504-fmod(clock*135+i*41,470))
			draw_polyline(PackedVector2Array([p+Vector2(-6,6),p,p+Vector2(6,6)]),Color("4a4157"),2)
