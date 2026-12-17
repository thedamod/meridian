extends Node2D
## Distant structures, moving service deck, and foreground silhouettes are
## separate planes. The lighting pass ends before the gameplay symbols.
const LIGHTS := [
	Vector3(492,60,-0.58), Vector3(923,-34,-0.68), Vector3(326,64,0.46),
	Vector3(1040,38,-0.48), Vector3(745,-26,-0.28), Vector3(658,51,-0.62),
	Vector3(489,10,0.36), Vector3(906,40,-0.68), Vector3(370,-20,0.56),
	Vector3(902,33,-0.49)
]
var zone: int
var index: int
var runner
var room: Dictionary
var entrance
var landing
var fixtures := Node2D.new()
var roots: Array[Vector2] = []
var deck := Node2D.new()
var foreground := Node2D.new()
var mat := ShaderMaterial.new()
var scroll := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	room = preload("res://scripts/relay/rooms.gd").ROOMS[index]
	z_index = -24
	deck.z_index = 5
	deck.draw.connect(_deck)
	add_child(deck)
	fixtures.z_index = 21
	fixtures.draw.connect(_fixtures)
	add_child(fixtures)
	foreground.z_index = 32
	foreground.draw.connect(_foreground)
	add_child(foreground)
	if zone == 2: return
	var air := ColorRect.new()
	air.size = Vector2(1280,900)
	mat.set_shader_parameter("extent",air.size)
	air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	air.z_index = 14
	mat.shader = preload("res://shaders/relay_air.gdshader")
	var source: Vector3 = LIGHTS[index%10]
	mat.set_shader_parameter("lamp",Vector2(source.x,source.y))
	mat.set_shader_parameter("tilt",source.z)
	mat.set_shader_parameter("power",1.12 if index in [0,3,5,7] else 0.72)
	mat.set_shader_parameter("zone",zone)
	mat.set_shader_parameter("seed",float(index))
	air.material = mat
	add_child(air)
	# The lens must sample the lit background, not the unlit source texture.
	if index == 0:
		var snapshot := BackBufferCopy.new()
		snapshot.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
		snapshot.z_index = 16
		add_child(snapshot)

func _process(delta: float) -> void:
	if zone < 2: mat.set_shader_parameter("actor",to_local(runner.position))
	scroll = lerpf(scroll,clampf(to_local(runner.position).x - room.start.x,-400,1360)*0.036,1.0-exp(-delta*4))
	deck.position.x = -roundf(scroll/3)*3
	foreground.position.x = roundf(scroll/4)*3

func _draw() -> void:
	rng.seed = 1423 + index
	if zone == 2:
		if index == 10: _highlands()
		return
	var sky := Color("424c51") if zone == 0 else Color("414c4c")
	var steel := sky.darkened(0.18)
	var shadow := sky.darkened(0.38)
	draw_rect(Rect2(0,0,1280,960), sky)
	for x in range(-75 + (index%4)*36,1290,179):
		draw_rect(Rect2(x,0,20,720),sky.darkened(.075))
		draw_rect(Rect2(x+20,0,5,720),sky.lightened(.025))
	for y in [121,406,620]:
		draw_rect(Rect2(0,y,1280,18),sky.darkened(.1))
		draw_rect(Rect2(0,y,1280,4),sky.darkened(.04))
	for x in range(30+index*11,1350,318):
		var w := rng.randi_range(50,106)
		draw_rect(Rect2(x,0,w,720),steel)
		draw_rect(Rect2(x,0,12,720),sky.darkened(.11))
		draw_rect(Rect2(x-8,125,w+16,13),shadow)
	var variant := index % 5
	if variant in [0,3]:
		var x := 916 if index == 0 else 258
		_reservoir(Vector2(x,272),166,shadow,steel)
		_reservoir(Vector2(x-347 if x > 500 else x+422,302),110,steel,sky)
	elif variant in [2,4]:
		var center := Vector2(259 if index == 2 else 889,337)
		_rotor(center,248,steel,shadow)
		for i in 4:
			_pipe(Vector2(0,169+i*52),Vector2(1280,169+i*52),22,Color(shadow,.43))
	else:
		for i in 4:
			var x := 62 + 369*i
			draw_rect(Rect2(x,92,168,660),shadow)
			draw_rect(Rect2(x+12,92,142,660),steel)
			for n in 6:
				draw_rect(Rect2(x-8,135+n*108,184,13),shadow)
			for n in 3:
				draw_rect(Rect2(x+34+n*34,120,18,70),sky.lightened(.12))
	if zone == 1:
		for i in 3:
			var y := 160 + 57*i
			_pipe(Vector2(0,y),Vector2(148+i*62,y),33,shadow)
			_pipe(Vector2(148+i*62,y),Vector2(148+i*62,720),33,shadow)
			draw_circle(Vector2(148+i*62,y),17,shadow)
	var light: Vector3 = LIGHTS[index]
	draw_rect(Rect2(0,0,1280,maxi(0,int(light.y)-10)),Color("1b2023"))
	if light.y > 0:
		draw_rect(Rect2(light.x-74,light.y-15,148,16),Color("202529"))
		draw_rect(Rect2(light.x-46,light.y-1,92,6),Color("dfeff3"))

func _reservoir(p: Vector2, r: int, ink: Color, rim: Color) -> void:
	draw_rect(Rect2(p.x-26,-20,52,p.y),ink)
	draw_circle(p,r,ink)
	draw_rect(Rect2(p.x-r,p.y,r*2,580),ink)
	draw_arc(p,r-19,PI,1.49*PI,44,ink.lerp(rim,.58),9)
	draw_rect(Rect2(p.x-r+14,p.y,10,512),ink.lerp(rim,.58))
	for y in [0,32,188]:
		draw_rect(Rect2(p.x-r-6,p.y+y,r*2+12,14),ink.darkened(.19))
		draw_rect(Rect2(p.x-r+5,p.y+y,r*2-10,3),ink.lightened(.04))
	for n in 6:
		draw_rect(Rect2(p.x-39,p.y-50+n*5,78,2),ink.darkened(.22))

func _rotor(p: Vector2, r: float, steel: Color, dark: Color) -> void:
	draw_circle(p,r,dark)
	draw_circle(p,r-18,steel)
	for i in 11:
		var a := i * TAU / 11 + 0.28
		var t := Vector2.from_angle(a)
		draw_colored_polygon(PackedVector2Array([p+t*52,p+t.rotated(.11)*r*.85,p+t.rotated(.45)*r*.84,p+t.rotated(.32)*62]),dark)
	draw_circle(p,73,dark)
	draw_circle(p,55,steel)
	draw_circle(p,33,dark)

func _pipe(a: Vector2,b: Vector2,w: float,c: Color) -> void:
	draw_line(a,b,c,w)
	var t := (b-a).normalized()
	for i in range(28,int(a.distance_to(b)),136):
		draw_line(a+t*i,a+t*(i+10),c.darkened(.17),w+8)

func _highlands() -> void:
	draw_rect(Rect2(-1100,-530,11800,1500),Color("e2e5e1"))
	for i in 27:
		var c := Color("f6f7f4")
		var p := Vector2(rng.randi_range(-900,10000),rng.randi_range(-48,290))
		for j in 13:
			var r := rng.randi_range(22,67)
			draw_circle(p+Vector2(j*29,-r*.4),r,c)
		draw_rect(Rect2(p.x,p.y,406,34),c)
	for layer in 3:
		var color := Color(["c6cdc7","a5b2aa","7d9186"][layer])
		var phase := rng.randf_range(0,TAU)
		for x in range(-1100,10700,4):
			var y := 278+layer*106+78*sin(x*.004+phase)+27*sin(x*.009+layer)
			y += rng.randi_range(-3,3)*(1+layer)
			draw_rect(Rect2(x,int(y),4,970-y),color)
			if layer==2 and x%28==0:
				# A distant treeline follows each hill, including across connectors.
				var h := 16.+11.*sin(x*.017)+rng.randf_range(0,17)
				draw_circle(Vector2(x,y-h*.32),h*.59,color)
				draw_circle(Vector2(x+7,y-h*.79),h*.32,color)
		if layer == 0:
			for j in 16:
				var x := 190 + 630*j + rng.randi_range(-90,90)
				var p := Vector2(x,110+rng.randi_range(0,139))
				var rim := Color("b2beb7")
				draw_rect(Rect2(p.x-15,p.y,30,630),rim)
				draw_set_transform(p,-.51+(j%4)*.18)
				draw_arc(Vector2(0,-136),164,.73,2.41,60,rim,16)
				draw_line(Vector2(0,24),Vector2(0,-90),rim,6)
				draw_line(Vector2(-93,-3),Vector2(0,-90),rim,3)
				draw_line(Vector2(93,-3),Vector2(0,-90),rim,3)
				draw_circle(Vector2(0,-90),8,rim)
				draw_set_transform(Vector2.ZERO)

func _deck() -> void:
	rng.seed = 873 + index
	var ink := Color("202629")
	if zone < 2:
		var x := 250 + (index*173)%704
		var y := 236 + (index*89)%192
		var left := -60 if index%2 == 0 else x
		var right := x if index%2 == 0 else 1380
		var c := ink.lightened(.035)
		deck.draw_rect(Rect2(left,y,right-left,15),c)
		for j in range(left,right,45):
			deck.draw_rect(Rect2(j,y-73,5,79),c)
			deck.draw_line(Vector2(j,y+15),Vector2(j-42,y+58),c,5)
		for v in [-74,-41,54]:
			deck.draw_rect(Rect2(left,y+v,right-left,5),c)
		for i in 3:
			var at := rng.randi_range(95,1200)
			deck.draw_rect(Rect2(at,-10,5,338),c)
			deck.draw_rect(Rect2(at-4,317,13,18),c)
		for i in 2:
			var at := 42 if i == 0 else 1285
			deck.draw_rect(Rect2(at-32,0,64,720),Color("171c20"))
			deck.draw_rect(Rect2(at+18,0,6,720),ink)
			for h in range(50,690,160):
				deck.draw_rect(Rect2(at-43,h,86,15),Color("191d21"))

# Ground props stay in terrain space, independent of the moving backdrop.
func _ground(bank, x: float) -> Vector2:
	var world_x := to_global(Vector2(x,0)).x
	return to_local(Vector2(world_x,bank.height_at(world_x)))

func _fixtures() -> void:
	rng.seed = 317+index
	roots.clear()
	var ink := Color("252b2a")
	var edge := absf(entrance.profile[-1].x-entrance.profile[0].x)
	var width := absf(landing.profile[-1].x-landing.profile[0].x)
	if zone < 2 or index == 11:
		var last := _ground(entrance,10)
		for x in range(10,int(edge)-38,48):
			var foot := _ground(entrance,x)
			for h in [48,25]:
				fixtures.draw_line(last-Vector2(0,h),foot-Vector2(0,h),ink,3)
			fixtures.draw_line(foot-Vector2(0,48),foot+Vector2(0,4),ink,4)
			last = foot
	if zone == 1:
		for base in [_ground(entrance,47),_ground(landing,1232)]:
			fixtures.draw_rect(Rect2(base-Vector2(32,115),Vector2(64,122)),ink)
			for i in 6:
				fixtures.draw_rect(Rect2(base+Vector2(-19,-92+i*7),Vector2(38,3)),Color("141a1d"))
		return
	if zone == 0:
		_tree(_ground(entrance,48),96,Color("203432"))
		if index%2==0: _tree(_ground(landing,1280-width*.56),72,Color("203431"))
		return
	# Leave room around the arrival, the relay and the arcing hook support.
	_tree(_ground(entrance,42),rng.randi_range(121,179),Color("303d37"))
	if index in [10,11,12]:
		_tree(_ground(landing,1280-width+38),rng.randi_range(112,160),Color("3c4940"))
	if index in [10,12,13]:
		_tree(_ground(landing,1264),rng.randi_range(160,205),Color("26322e"))

func _tree(base: Vector2,height: int,c: Color) -> void:
	roots.append(to_global(base))
	base.y += 6
	var wood := Color("232925")
	var crown := base - Vector2(0,height*.67)
	fixtures.draw_line(base,crown,wood,maxf(5,height*.07))
	for i in 9:
		var branch := crown + Vector2(rng.randf_range(-.29,.29),rng.randf_range(-.26,.15))*height
		fixtures.draw_line(crown+Vector2(0,height*.18),branch,wood,maxf(3,height*.026))
		var leaf := c.lightened(rng.randf_range(.0,.064))
		var radius := rng.randf_range(.093,.205)*height
		fixtures.draw_circle(branch,radius,leaf)
		for n in 24:
			var at := branch + Vector2.from_angle(rng.randf()*TAU) * radius
			fixtures.draw_rect(Rect2(at,Vector2(6,5)),leaf)

func _foreground() -> void:
	rng.seed = 287+index
	if zone == 2: return
	var ink := Color("0c0e10")
	for side in 2:
		foreground.draw_set_transform(Vector2(side*1280,0),0,Vector2(1-2*side,1))
		var width := 150+rng.randi_range(0,210)
		foreground.draw_rect(Rect2(-80,-100,width,137),ink)
		foreground.draw_rect(Rect2(-80,32,width*.62,38),ink)
		for i in 3:
			var a := rng.randi_range(30,width-100)
			var length := rng.randi_range(70,212)
			var points := PackedVector2Array()
			for j in 43:
				var t := j/42.0
				var dx := sin(t*4)*6 if i else t*66
				var dy := t*length if i else sin(PI*t)*length*.78
				points.append(Vector2(a+dx,22+dy).snapped(Vector2(2,2)))
			foreground.draw_polyline(points,ink,2)
