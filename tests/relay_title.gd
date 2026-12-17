extends SceneTree
## Exercise the real title and pause input paths without touching any player slot.
var main
var failures := 0

func _initialize(): call_deferred("run")

func check(ok: bool, message: String):
	if not ok:
		push_error(message)
		failures += 1

func tap(code: Key):
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	for down in [true,false]:
		event.pressed = down
		Input.parse_input_event(event.duplicate())
		Input.flush_buffered_events()

func home():
	tap(KEY_ESCAPE)
	tap(KEY_UP)
	tap(KEY_UP)
	tap(KEY_ENTER)
	await process_frame
	await process_frame
	check(not paused and not main.game and main.page == main.Page.HOME,"Return from pause")
	check(main.get_node("Waterwheel").visible, "Restore title artwork on return")

func run():
	main = load("res://scenes/relay/title.tscn").instantiate()
	for i in main.files.size():
		main.files[i] = "user://test-title-%s-%s.cfg" % [OS.get_process_id(),i]
	root.add_child(main)
	current_scene = main
	await process_frame
	var art: TextureRect = main.get_node("Waterwheel")
	check(art.texture.resource_path == ProjectSettings.get_setting("application/boot_splash/image"), "Shared loader and title artwork")
	check(art.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Pixel art uses nearest filtering")
	check(main.latest == -1 and main.menu_items[0]=="Play","Fresh start menu")
	tap(KEY_ENTER)
	check(main.game and main.game.index==0,"New game")
	check(not art.visible, "Hide title artwork during gameplay")
	main.game.load_room(7)
	main.game._checkpoint(main.game.room.start-Vector2(0,20),7)
	main.game.shards = [1,2,3]
	await home()
	check(main.latest == 0 and main.menu_items[0]=="Continue","Most recent slot")
	var original := FileAccess.get_file_as_string(main.files[0])
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(main.page==main.Page.SAVES and main.slots[0].shards==3,"Slot details")
	tap(KEY_ENTER)
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(main.page==main.Page.REPLACE and main.selection==0,"Cancel by default")
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = main.boxes[1].get_center()
	click.pressed = true
	root.push_input(click,true)
	click.pressed = false
	root.push_input(click,true)
	check(main.game and main.slot==1 and main.game.shards.is_empty(),"Pointer starts second slot")
	await home()
	check(main.latest==1 and original==FileAccess.get_file_as_string(main.files[0]),"Slot isolation")
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	tap(KEY_UP)
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	check(main.game and main.game.index==7 and main.game.shards.size()==3,"Restore original slot")
	await home()
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(main.game and main.game.shards.is_empty() and main.game.index==0,"Confirmed replacement")
	await home()
	for path in main.files:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Title and save slot failures=",failures)
	quit(1 if failures else 0)
