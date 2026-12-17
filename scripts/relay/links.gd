extends Node2D
## The service ways between the main machines, including the open climb.
const Atlas := preload("res://scripts/relay/atlas.gd")
const PIN_PATH := [Vector2(3660,214),Vector2(3850,-89),Vector2(3660,-380),
	Vector2(3840,-659),Vector2(3640,-943)]
const INK := Color("131a1d")
const LIGHT := Color("e7f4f0")
const GOLD := Color("ebc791")
const AQUA := Color("89d6c7")
var game
var landscape
var pins: Array[Node2D] = []
var moving: Array[Node2D] = []
var hardware := Node2D.new()

func _ready() -> void:
	z_index = -28
	# Behind the player, the prop silhouettes and the puzzle indicators.
	var fog := ColorRect.new()
	fog.position = Vector2(-1100,-3000)
	fog.size = Vector2(11800,4200)
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog.z_index = 19
	var fog_material := ShaderMaterial.new()
	fog_material.shader = preload("res://shaders/relay_fog.gdshader")
	fog.material = fog_material
	add_child(fog)
	# The transitions lie outside normal play framing. Shade into the
	# service galleries before the sky, fog and terrain meshes terminate.
	for tier in 2:
		var gallery := ColorRect.new()
		gallery.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gallery.position = Vector2(-500,-440-tier*Atlas.RISE)
		gallery.size = Vector2(10600,350)
		gallery.z_index = 32
		var shading := ShaderMaterial.new()
		shading.shader = preload("res://shaders/relay_gallery.gdshader")
		shading.set_shader_parameter("open_shaft",tier == 0)
		gallery.material = shading
		add_child(gallery)
	hardware.z_index = 33
	hardware.draw.connect(_draw_hardware)
	add_child(hardware)
	for p in PIN_PATH:
		var pin := preload("res://scripts/hook.gd").new()
		pin.range = 440
		pin.position = p
		pin.hide()
		pins.append(pin)
		add_child(pin)
	for n in 15:
		var p := Atlas.point(n,Vector2(200 if n else 275,0))
		var bank := "Bank%02d_0" % n
		if n < 10: _rope(p,bank)
		_plant(p.x+(-41 if n==13 else 32)*Atlas.facing(n),bank,n%2==0)
	for tier in 3:
		for column in 4:
			var link := "Link%d_%d" % [tier,column]
			var p := Vector2(Atlas.STRIDE*column+1430,-Atlas.RISE*tier)
			_plant(p.x,link,true)
			_plant(p.x+55,link,false)
			if tier < 2: _rope(p+Vector2(30,0),link)
			if tier == 2: continue
			var light := ColorRect.new()
			light.position = p-Vector2(150,0)
			light.size = Vector2(800,1200 if tier==1 and column==1 else 900)
			light.mouse_filter = Control.MOUSE_FILTER_IGNORE
			light.z_index = 18
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://shaders/relay_air.gdshader")
			mat.set_shader_parameter("lamp",Vector2(470,-20))
			mat.set_shader_parameter("tilt",-.29)
			mat.set_shader_parameter("power",1.22)
			mat.set_shader_parameter("zone",tier)
			mat.set_shader_parameter("extent",light.size)
			mat.set_shader_parameter("shaft",tier==1 and column==1)
			light.material = mat
			add_child(light)
			lights.append(light)

var lights: Array[ColorRect] = []

func _rope(p: Vector2,bank: String) -> void:
	var rope := preload("res://scripts/industrial/rope/rope.gd").new()
	rope.position = p
	rope.segment_count = 22
	rope.segment_length = (landscape.get_node(bank).height_at(p.x)-p.y-18)/22.0
	rope.interaction_radius = 88
	rope.velocity_scale = 1.2
	rope.width = 4
	rope.z_index = 27
	add_child(rope)
	rope.player_path = rope.get_path_to(game.runner)
	moving.append(rope)

func _plant(x: float,bank: String,fern: bool) -> void:
	var prop := preload("res://scripts/industrial/grounded_prop.gd").new()
	var terrain = landscape.get_node(bank)
	# Keep the root and spread of the foliage on the bank, even at short lips.
	x = terrain.global_position.x + clampf(x-terrain.global_position.x,terrain.profile[0].x+52,terrain.profile[-1].x-52)
	prop.position = Vector2(x,terrain.height_at(x)+6)
	prop.rotation = atan2(terrain.height_at(x+16)-terrain.height_at(x-16),32.)
	prop.texture = preload("res://assets/ruins/cutouts/ferns.png") if fern else preload("res://assets/ruins/cutouts/bramble.png")
	prop.art_scale = .27 if fern else .19
	prop.cast_shadow = false
	prop.z_index = 26
	prop.modulate = Color("91b5bb")
	add_child(prop)
	prop.add_child(preload("res://scripts/industrial/foliage_reaction.gd").new())
	moving.append(prop)

func _process(_delta: float) -> void:
	var p: Vector2 = game.runner.position
	for obj in moving:
		var near := absf(obj.position.x-p.x)<1300 and absf(obj.position.y-p.y)<1120
		if near != obj.visible:
			obj.visible = near
			obj.process_mode = PROCESS_MODE_INHERIT if near else PROCESS_MODE_DISABLED
	for light in lights:
		light.material.set_shader_parameter("actor",p-light.position)
	hardware.queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-1200,-3250,12000,4700),INK)
	for tier in 2:
		draw_set_transform(Vector2.ZERO)
		var y := -tier*Atlas.RISE
		draw_rect(Rect2(-450,y,10500,950),Color("374246"))
		for side in [-440,9610]:
			for i in 4:
				draw_rect(Rect2(side+i*115,y,27,900),Color("293337"))
			for i in 10:
				draw_rect(Rect2(side,y+i*84,434,10),Color("2d363b"))
		for i in range(-6,124):
			var x := i*84
			if tier == 0 and x >= 3528 and x <= 3924: continue
			draw_rect(Rect2(x,y-137,84,138),Color("101417"))
			draw_line(Vector2(x,y-74),Vector2(x+84,y-8),Color("191e21"),9)
			draw_rect(Rect2(x,y-21,84,10),Color("202629"))
		for column in 4:
			draw_set_transform(Vector2.ZERO)
			var x := column*Atlas.STRIDE+1280
			draw_set_transform(Vector2(x,y))
			for i in 6:
				draw_rect(Rect2(i*153,0,46,720),Color("2b3538"))
				draw_rect(Rect2(i*153,0,6,720),Color("303d40"))
			for i in 3:
				var h := 164+i*182
				draw_line(Vector2(0,h),Vector2(800,h),Color("252d31"),16)
				draw_line(Vector2(0,h-42),Vector2(800,h-42),Color("252d31"),4)
				for sx in range(0,820,58):
					draw_rect(Rect2(sx,h-42,5,42),Color("252d31"))
			for side in [0,738]:
				draw_rect(Rect2(side,0,62,720),Color("1c2327"))
				draw_rect(Rect2(side+18,0,12,720),Color("232b2f"))
				draw_rect(Rect2(side+8,90,44,4),AQUA)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(3510,-570,500,570),Color("303a3e"))
	for x in [2450,3924]:
		draw_rect(Rect2(x,-260,1146,250),Color("101417"))
		for y in [-247,-188,-142]:
			draw_rect(Rect2(x,y,1146,16),Color("1d2326"))
	for side in [3508,3930]:
		draw_rect(Rect2(side,-585,78,600),Color("1a2126"))
		for y in range(-540,0,116):
			draw_rect(Rect2(side-5,y,92,12),INK)
			draw_rect(Rect2(side+15,y+12,50,4),Color("86b1b0"))
	for x in [3578,3612,3896,3924]:
		draw_rect(Rect2(x,-1200,12,1640),Color("20292b"))
	for i in 20:
		draw_rect(Rect2(3560,-1130+i*78,400,8),Color("242d31"))
	for i in range(1,Atlas.STOPS.size()):
		var a: Vector2 = Atlas.STOPS[i][0]
		var b: Vector2 = Atlas.STOPS[i][1]
		draw_line(a,b,Color("273236"),144)
		for side in [-62,62]: draw_line(a+Vector2(side,0),b+Vector2(side,0),INK,10)

func _draw_hardware() -> void:
	var active = game.runner.get_hook_candidate()
	for i in pins.size():
		var p := pins[i].position
		var side := -1 if p.x<3760 else 1
		hardware.draw_line(p,Vector2(3760+side*158,p.y),INK,10)
		hardware.draw_rect(Rect2(p-Vector2(13,13),Vector2(26,26)),INK)
		hardware.draw_rect(Rect2(p-Vector2(9,9),Vector2(18,18)),GOLD,false,3)
		hardware.draw_circle(p,4,LIGHT)
		if active == pins[i]:
			hardware.draw_arc(p,26,0,TAU,36,LIGHT,2)
	if game.riding and absf(game.ride_end.y-game.ride_start.y)>600:
		var x: float = game.ride_end.x
		var bottom: float = maxf(game.ride_start.y,game.ride_end.y)
		var top: float = minf(game.ride_start.y,game.ride_end.y)
		hardware.draw_rect(Rect2(x-83,top,166,bottom-top),Color("1e272b"))
		for u in [-74,74]:
			hardware.draw_rect(Rect2(x+u,top,8,bottom-top),INK)
		for y in range(int(top),int(bottom),86):
			hardware.draw_rect(Rect2(x-73,y,146,7),Color("151a1e"))
			hardware.draw_rect(Rect2(x-22,y,44,3),Color("97bdc1"))
	for i in range(1,Atlas.STOPS.size()):
		var tone := AQUA if game.can_ride(i) else GOLD
		for k in 2:
			var p: Vector2 = Atlas.STOPS[i][k]
			var dir := -1 if k==0 else 1
			hardware.draw_rect(Rect2(p.x-76,p.y-124,152,124),Color("192326d9"))
			hardware.draw_rect(Rect2(p.x-76,p.y-124,152,124),INK,false,8)
			hardware.draw_rect(Rect2(p.x-80,p.y-4,160,8),tone)
			var tip := p-Vector2(0,82)
			hardware.draw_polyline([tip+Vector2(-13,-dir*9),tip+Vector2(0,dir*4),tip+Vector2(13,-dir*9)],tone,4)
	if game.riding:
		var p: Vector2 = game.runner.position
		hardware.draw_rect(Rect2(p.x-48,p.y+17,96,10),INK)
		hardware.draw_rect(Rect2(p.x-46,p.y+17,92,3),AQUA)
