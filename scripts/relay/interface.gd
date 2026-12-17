extends Control
## Shared, resolution-independent menu layer. Never rendered in the pixel viewport.
const BORDER = preload("res://assets/relay/menu/frame.svg")
const PAPER := Color("ededed")
const INK := Color("111111")
const DIM := Color("bdbebd")
const SCREEN := Rect2(0,0,1280,720)
const FACE := preload("res://assets/fonts/Nunito.ttf")
var font := FontVariation.new()
var heading := FontVariation.new()
var selection := 0
var menu_items: Array[String] = []
var boxes: Array[Rect2] = []
var styles: Array[StyleBoxFlat] = []

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for f in [font,heading]:
		f.base_font = FACE
		f.variation_opentype = {"weight": 900 if f == heading else 720}
	for active in [false,true]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(30)
		style.corner_detail = 20
		style.bg_color = PAPER if active else Color("161616eb")
		style.set_border_width_all(1)
		style.border_color = Color("fafafa") if active else Color("515151")
		styles.append(style)

func label(x: float,y: float,message: String,px: int,color := PAPER,centered := false,bold := false) -> void:
	var f := heading if bold else font
	if centered: x -= f.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	draw_string(f,Vector2(x,y).round(),message,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func frame() -> void:
	draw_texture_rect(BORDER,SCREEN,false)

func row(i: int,centered := true) -> void:
	var box := boxes[i]
	var active := selection == i
	draw_style_box(styles[int(active)],box)
	var pos := box.get_center()
	label(pos.x if centered else box.position.x+62,pos.y+7,menu_items[i],21,INK if active else PAPER,centered,true)

func pointer(event: InputEvent) -> int:
	if not (event is InputEventMouseMotion or event is InputEventMouseButton): return -1
	var local: Vector2 = get_global_transform_with_canvas().affine_inverse()*event.position
	for i in boxes.size():
		if boxes[i].has_point(local):
			if selection != i:
				selection = i
				queue_redraw()
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT: return i
	return -1

func menu_step(event: InputEvent) -> int:
	var key: int = event.keycode if event is InputEventKey else 0
	var button: int = event.button_index if event is InputEventJoypadButton else -1
	if key in [KEY_UP,KEY_W] or button == JOY_BUTTON_DPAD_UP: return -1
	if key in [KEY_DOWN,KEY_S] or button == JOY_BUTTON_DPAD_DOWN: return 1
	return 0

func time_text(seconds: float) -> String:
	var total := int(seconds)
	if total >= 3600: return "%d:%02d:%02d" % [total/3600,(total/60)%60,total%60]
	return "%02d:%02d" % [total/60,total%60]
