extends "res://scripts/relay/interface.gd"
var game
var flash := 0.0
var notice := ""
var notice_time := 0.0

func say(message: String) -> void:
	notice = message
	notice_time = 1.35

func _process(delta: float) -> void:
	flash = maxf(0,flash - delta * 2.85)
	if game.mode == game.PLAY: notice_time = maxf(0,notice_time-delta)
	queue_redraw()

func layout_menu() -> void:
	boxes.clear()
	for i in menu_items.size():
		if game.mode in [game.SELECT,game.CONTROLS,game.STORY]:
			boxes.append(Rect2(545,608,190,54))
		else:
			var top := 189 if game.mode==game.PAUSE else 317
			boxes.append(Rect2(494,top+i*62,292,50))

func _draw() -> void:
	if game.runner == null: return
	var pad: bool = game.runner.controller_active
	if game.mode == game.PLAY:
		var prompt: String = notice if notice_time>0 else game.prompt
		if prompt!="":
			var w := font.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+40
			draw_style_box(styles[0],Rect2(640-w*.5,637,w,42))
			label(640,664,prompt,17,PAPER,true)
	elif game.mode != game.PLAY:
		draw_rect(SCREEN,Color("0b0b0be8"))
		frame()
		match game.mode:
			game.SELECT: _draw_map()
			game.CONTROLS: _controls(pad)
			game.STORY:
				var lines: PackedStringArray = game.story[game.index].split("\n")
				for i in lines.size(): label(640,300+i*32,lines[i],22,PAPER,true)
			game.PAUSE,game.COMPLETE:
				var done: bool = game.mode==game.COMPLETE
				label(640,203 if done else 107,"Observatory reached" if done else game.room.name,44,PAPER,true,true)
				label(640,251 if done else 148,"%d / 15 shards     ·     %s" % [game.shards.size(),time_text(game.elapsed)],19,DIM,true)
		for i in boxes.size(): row(i)
	if flash > 0: draw_rect(SCREEN,Color(INK,flash))

func _controls(pad: bool) -> void:
	label(640,117,"Controls",42,PAPER,true,true)
	var actions := ["Move","Jump","Dash","Orbit","Grapple","Wall","Use","Retry","Map","Return rail"]
	var keys := ["Stick","A","B","RB","X","LB","Y","Back","Pause menu","Down + Y"] if pad else ["WASD","Space","Shift","Q / L","E","C","F","R","M / Tab","S + F"]
	for i in actions.size():
		var x := 257+int(i/5)*420
		var y := 207+61*(i%5)
		label(x,y,actions[i],20,DIM)
		label(x+233,y,keys[i],21,PAPER,true,true)
		draw_line(Vector2(x,y+18),Vector2(x+325,y+18),Color("363636"),1)
	label(640,540,game.room.get("pad",game.room.hint) if pad else game.room.hint,18,DIM,true)

const Atlas := preload("res://scripts/relay/atlas.gd")
func _map_point(x: float,tier: int) -> Vector2:
	return Vector2(640+(x-4800)*.098,490-tier*133)

func _draw_map() -> void:
	label(640,74,game.room.name,34,PAPER,true)
	var dim := Color("595b59")
	for tier in 3:
		var left := _map_point(-240,tier)
		var right := _map_point(9840,tier)
		draw_line(left,right,dim,3)
		label(146,int(left.y)-36,["SPILLWAY","MACHINE HALL","RIDGE"][tier],15,PAPER)
	for i in Atlas.STOPS.size():
		var stops: Array = Atlas.STOPS[i]
		var a := _map_point(stops[0].x,int(stops[2]/5))
		var b := _map_point(stops[1].x,int(stops[3]/5))
		var c := PAPER if i==0 or game.can_ride(i) else Color("9dad9f")
		if i == 0: draw_dashed_line(a,b,c,3,7)
		else: draw_line(a,b,c,3)
		for tip in [a,b]:
			draw_rect(Rect2(tip-Vector2(5,5),Vector2(10,10)),c)
		label(int(a.x),int(a.y)-62,["PINS","EAST","WEST","LINK"][i],13,c,true)
	for n in Atlas.DATA.size():
		var tier := int(n/5)
		var p := _map_point(Atlas.point(n,Vector2(640,0)).x,tier)
		var c := PAPER if n in game.visited else dim
		if n in game.crossed: draw_line(p-Vector2(64,0),p+Vector2(64,0),PAPER,5)
		draw_circle(p,10,INK)
		draw_arc(p,8,0,TAU,20,c,3)
		if n in game.shards: draw_circle(p,4,Color("9dad9f"))
		if n in game.visited: label(int(p.x),int(p.y)+35,Atlas.DATA[n].name,13,c,true)
		if not game.sites[n].open:
			draw_rect(Rect2(p+Vector2(54*Atlas.facing(n)-3,-9),Vector2(6,18)),Color("9dad9f"))
	var here := _map_point(game.runner.position.x,game.tier)
	draw_colored_polygon([here-Vector2(0,12),here+Vector2(-9,-27),here+Vector2(9,-27)],PAPER)
	draw_line(Vector2(527,574),Vector2(554,574),PAPER,4)
	label(566,580,"Open",16,DIM)
	draw_circle(Vector2(664,574),5,Color("9dad9f"))
	label(680,580,"Shard",16,DIM)
