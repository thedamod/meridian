extends "res://scripts/relay/interface.gd"
const LOGO := preload("res://assets/relay/menu/wordmark.svg")
const CAMPAIGN := preload("res://scenes/relay/meridian.tscn")
const DATA := preload("res://scripts/relay/rooms.gd").ROOMS
enum Page { HOME, SAVES, SLOT, REPLACE }
# The first slot reads the original save in place.
var files := ["user://meridian.cfg","user://meridian-2.cfg","user://meridian-3.cfg"]
var slots: Array[Dictionary] = []
var page := Page.HOME
var slot := 0
var latest := -1
var game
var changing := false

func _ready() -> void:
	super._ready()
	process_mode = PROCESS_MODE_ALWAYS
	get_window().title = "Meridian"
	get_window().content_scale_size = Vector2i(1280,720)
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	_read_saves()
	_page(Page.HOME)

func _read_saves() -> void:
	slots.clear()
	latest = -1
	var newest := -1
	for i in files.size():
		var cfg := ConfigFile.new()
		var info := {}
		if FileAccess.file_exists(files[i]):
			if cfg.load(files[i]) != OK or not cfg.has_section_key("run","room"):
				info = {"name":"Unavailable","broken":true}
			else:
				var n := clampi(cfg.get_value("run","room",0),0,DATA.size()-1)
				var stamp := FileAccess.get_modified_time(files[i])
				if stamp > newest or (stamp == newest and i == slot):
					latest = i
					newest = stamp
				info = {"name":DATA[n].name,"shards":cfg.get_value("run","shards",[]).size(),
					"time":time_text(cfg.get_value("run","time",0.0)),
					"complete":cfg.get_value("run","complete",false)}
		slots.append(info)

func _page(next: Page,focus := 0) -> void:
	page = next
	selection = focus
	boxes.clear()
	match page:
		Page.HOME:
			menu_items.assign(["Continue" if latest>=0 else "Play","Saves"])
			if not OS.has_feature("web"): menu_items.append("Quit")
		Page.SAVES:
			menu_items.clear()
			for info in slots: menu_items.append(info.get("name","New game"))
			menu_items.append("Back")
		Page.SLOT:
			menu_items.assign(["Continue","New game","Back"])
		Page.REPLACE:
			menu_items.assign(["Cancel","Replace save"])
	for i in menu_items.size():
		if page == Page.SAVES:
			boxes.append(Rect2(118,220+i*91,435,77) if i<3 else Rect2(118,510,158,54))
		else:
			boxes.append(Rect2(118,313+i*73,310,59))
	queue_redraw()

func _draw() -> void:
	if game: return
	frame()
	match page:
		Page.HOME:
			draw_texture_rect(LOGO,Rect2(116,163,429,96),false)
		Page.SAVES:
			label(118,177,"Saves",56,PAPER,false,true)
		Page.SLOT:
			label(118,216,slots[slot].name,42,PAPER,false,true)
			label(120,256,"Slot %d    ·    %s" % [slot+1,slots[slot].time],19,DIM)
		Page.REPLACE:
			label(118,210,"Replace slot %d?" % (slot+1),44,PAPER,false,true)
			label(120,254,slots[slot].name+"   ·   "+slots[slot].time,20,DIM)
	for i in boxes.size():
		if page == Page.SAVES and i<3:
			_slot_row(i)
		else:
			row(i,page!=Page.HOME)
			if page == Page.HOME: _icon(i)

func _icon(i: int) -> void:
	var box := boxes[i]
	var c := INK if selection == i else PAPER
	var p := Vector2(box.position.x+34,box.get_center().y)
	draw_set_transform(p)
	match i:
		0: draw_colored_polygon([Vector2(-6,-9),Vector2(9,0),Vector2(-6,9)],c)
		1: draw_polyline([Vector2(-7,9),Vector2(-7,-8),Vector2(7,-8),Vector2(7,9),Vector2(0,4),Vector2(-7,9)],c,2,true)
		2:
			draw_arc(Vector2(0,1),9,-1.02,PI+1.02,32,c,2.3,true)
			draw_line(Vector2(0,-11),Vector2(0,0),c,2.3,true)
	if selection == i:
		draw_polyline([Vector2(240,-5),Vector2(245,0),Vector2(240,5)],c,2.3,true)
	draw_set_transform(Vector2.ZERO)

func _slot_row(i: int) -> void:
	var box := boxes[i]
	var y := box.get_center().y
	var c := INK if selection == i else PAPER
	var data := slots[i]
	draw_style_box(styles[int(selection==i)],box)
	draw_circle(Vector2(158,y),17,Color(c,.1))
	if data.get("complete",false):
		draw_polyline([Vector2(151,y),Vector2(156,y+5),Vector2(165,y-5)],c,2.4,true)
	else:
		label(158,y+6,str(i+1),17,c,true,true)
	label(194,y+7,menu_items[i],20,c,false,true)
	if data.has("time"):
		label(499,y+6,data.time,16,c,true)
		label(426,y+6,"%d/15"%data.shards,15,c,true)
		draw_polyline([Vector2(391,y-6),Vector2(396,y),Vector2(391,y+6),Vector2(386,y),Vector2(391,y-6)],c,1.6,true)
	elif data.is_empty():
		draw_line(Vector2(502,y),Vector2(518,y),c,2,true)
		draw_line(Vector2(510,y-8),Vector2(510,y+8),c,2,true)

func _input(event: InputEvent) -> void:
	if game or changing: return
	if pointer(event)>=0:
		get_viewport().set_input_as_handled()
		_choose()
		return
	if not event.is_pressed() or event.is_echo(): return
	var step := menu_step(event)
	if step:
		selection = posmod(selection+step,boxes.size())
		queue_redraw()
	elif event.is_action_pressed("ui_cancel"):
		_back()
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_choose()

func _back() -> void:
	match page:
		Page.REPLACE: _page(Page.SLOT,1)
		Page.SLOT: _page(Page.SAVES,slot)
		Page.SAVES: _page(Page.HOME,1)

func _choose() -> void:
	match page:
		Page.HOME:
			if selection == 0:
				if latest >= 0: _play(latest,false)
				elif slots[0].is_empty(): _play(0,true)
				else: _page(Page.SAVES)
			elif selection == 1: _page(Page.SAVES,maxi(0,latest))
			else: get_tree().quit()
		Page.SAVES:
			if selection == 3: _back()
			elif not slots[selection].get("broken",false):
				slot = selection
				if slots[slot].is_empty(): _play(slot,true)
				else: _page(Page.SLOT)
		Page.SLOT:
			if selection == 0: _play(slot,false)
			elif selection == 1: _page(Page.REPLACE)
			else: _back()
		Page.REPLACE:
			if selection == 0: _back()
			else: _play(slot,true)

func _play(which: int,fresh: bool) -> void:
	slot = which
	$Waterwheel.hide()
	game = CAMPAIGN.instantiate()
	game.save_path = files[slot]
	game.fresh_run = fresh
	game.return_requested.connect(_return_home)
	add_child(game)
	if fresh: game.save_run()
	queue_redraw()

func _return_home() -> void:
	changing = true
	game.save_run()
	game.audio.stop_all()
	remove_child(game)
	game.queue_free()
	game = null
	$Waterwheel.show()
	get_tree().paused = false
	_read_saves()
	_page(Page.HOME)
	changing = false
