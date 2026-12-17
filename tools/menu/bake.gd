extends SceneTree
## Rebuild the shared loader and title art with godot --headless --script tools/menu/bake.gd

const Courier := preload("res://scripts/relay/courier.gd")
const Devices := preload("res://scripts/relay/devices.gd")
const SIZE := Vector2i(320, 180)
const SOURCE := "res://tools/menu/"
const OUTPUT := "res://assets/relay/menu/waterwheel.png"
const PALETTE := {
	"k": Courier.INK, "c": Courier.LINEN, "d": Courier.DENIM,
	"s": Courier.FOLD, "f": Courier.COLLAR, "a": Color("78858a"),
	"h": Courier.HAIR, "H": Courier.HAIR_EDGE, "w": Courier.LIGHT,
	"P": Courier.SKIN, "S": Courier.SHADE, "G": Devices.GOLD, "m": Devices.AQUA,
	"t": Color("203432"), "e": Color("a5b2aa"),
}

# The spillway's dark steel, fog and skylight. Keep the warm tones on the courier.
const RAMP := [Color("090b0d"), Color("171c20"), Color("303b41"), Color("424c51"),
	Color("566b72"), Color("728a8f"), Color("99b2b1"), Color("c2d5d1"), Color("dfeff3")]


func _initialize() -> void:
	var background := Image.new()
	var overlay := Image.new()
	var source := FileAccess.get_file_as_bytes("res://assets/relay/aqueduct.png")
	if background.load_png_from_buffer(source) != OK or overlay.load(SOURCE + "foreground.svg") != OK:
		quit(1)
		return
	# Frame the wheel in the right third. Composite every layer on one grid.
	var width := roundi(float(background.get_width()) / background.get_height() * SIZE.y)
	background.resize(width, SIZE.y, Image.INTERPOLATE_NEAREST)
	var frame := background.get_region(Rect2i(32, 0, SIZE.x, SIZE.y))
	frame.convert(Image.FORMAT_RGBA8)
	overlay.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_NEAREST)
	frame.blend_rect(overlay, Rect2i(Vector2i.ZERO, SIZE), Vector2i.ZERO)
	for y in SIZE.y:
		for x in SIZE.x:
			var c := frame.get_pixel(x, y)
			var luma := c.r * .299 + c.g * .587 + c.b * .114
			var uv := (Vector2(x, y) + Vector2(.5, .5)) / Vector2(SIZE)
			var radius := ((uv - Vector2(.64, .48)) * Vector2(1.15, 1.52)).length()
			var shade := 1.0 - .64 * smoothstep(.48, 1.17, radius)
			var value := clampf((luma * shade - .04) * 8.6, 0, RAMP.size() - 1)
			var index := mini(floori(value), RAMP.size() - 2)
			var tone: Color = RAMP[index].lerp(RAMP[index + 1], snappedf(value - index, 0.125))
			frame.set_pixel(x, y, tone)

	var rows := FileAccess.get_file_as_string(SOURCE + "courier.txt").strip_edges().split("\n")
	for y in rows.size():
		for x in rows[y].length():
			var key := rows[y][x]
			if key != ".":
				frame.set_pixel(153 + x, 87 + y, PALETTE[key])
	frame.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	frame.convert(Image.FORMAT_RGB8)
	quit(frame.save_png(OUTPUT))
