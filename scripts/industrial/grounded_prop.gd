@tool
extends Node2D
## The root is the contact point. Padding never participates in placement.
@export var texture: Texture2D:
	set(value):
		texture=value
		_rebuild()
@export var art_scale := 0.5:
	set(value):
		art_scale=value
		_rebuild()
@export var cast_shadow := true
@export var contact_shadow := true
var visible_bounds := Rect2i()
func _ready() -> void: _rebuild()
func _rebuild() -> void:
	if not is_inside_tree() or texture == null: return
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var image := texture.get_image()
	if image.is_compressed(): image.decompress()
	visible_bounds = image.get_used_rect()
	var anchor := Vector2(visible_bounds.position.x+visible_bounds.size.x/2.0,visible_bounds.end.y)
	var sprite := Sprite2D.new()
	sprite.name="Art"
	sprite.texture=texture
	sprite.centered=false
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale=Vector2.ONE*art_scale
	sprite.position=-anchor*art_scale
	add_child(sprite)
	if cast_shadow:
		# Trace actual alpha silhouettes, including plant leaves and open scaffold bays.
		var bitmap := BitMap.new()
		bitmap.create_from_image_alpha(image,0.5)
		for points in bitmap.opaque_to_polygons(Rect2i(Vector2i.ZERO,image.get_size()),2.0):
			var shape := OccluderPolygon2D.new()
			shape.polygon=points
			var caster := LightOccluder2D.new()
			caster.occluder=shape
			caster.position=sprite.position
			caster.scale=sprite.scale
			caster.occluder_light_mask=4
			add_child(caster)
	queue_redraw()
func _draw() -> void:
	if not contact_shadow or texture==null:return
	var half_width := float(visible_bounds.size.x)*art_scale*0.40
	var points := PackedVector2Array()
	for i in range(20):
		var angle := TAU*i/20
		points.append(Vector2(cos(angle)*half_width,sin(angle)*3+1))
	draw_colored_polygon(points,Color(0.015,0.023,0.028,0.8))
