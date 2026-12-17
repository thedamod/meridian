extends "res://scripts/gravity_field.gd"

signal powered
var runner
var outdoor := false
var needs_charge := false
var charge := 0.0
var rotation_total := 0.0
var last_offset := Vector2.ZERO
var clock := 0.0
var reach := 0.0
var binding := 0.0
var lens := ShaderMaterial.new()

func _ready() -> void:
	super._ready()
	z_index = -4
	var disc := ColorRect.new()
	disc.position = -Vector2.ONE * radius
	disc.size = Vector2.ONE * radius * 2
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens.shader = preload("res://shaders/relay_lens.gdshader")
	disc.material = lens
	disc.show_behind_parent = true
	add_child(disc)

func _physics_process(_delta: float) -> void:
	if runner.engaged_anchor != self:
		last_offset = Vector2.ZERO
		if charge < 1:
			rotation_total = 0
			charge = 0
		return
	if not needs_charge or charge >= 1: return
	var offset: Vector2 = runner.position - position
	if last_offset != Vector2.ZERO:
		rotation_total += last_offset.angle_to(offset)
		charge = minf(absf(rotation_total) / TAU, 1.0)
		if charge >= 1: powered.emit()
	last_offset = offset

func _process(delta: float) -> void:
	if position.distance_squared_to(runner.position) > 2300000: return
	clock += delta
	reach = move_toward(reach, 1 if runner.get_anchor_candidate() == self else 0, delta * 9)
	binding = move_toward(binding, 1 if runner.engaged_anchor == self else 0, delta * 6)
	lens.set_shader_parameter("reach", reach)
	lens.set_shader_parameter("engaged", binding)
	queue_redraw()

func _draw() -> void:
	var light := Color("174449") if outdoor else Color("e3eee9")
	var ink := Color("162325")
	var accent := Color("83e4ce") if not outdoor else Color("145856")
	var border := Color(light, .25+.22*reach+.12*binding)
	draw_arc(Vector2.ZERO,radius,0,TAU,180,border,1.25,true)
	var r := 22 + reach*3
	draw_circle(Vector2.ZERO,r,Color(ink,.24))
	draw_arc(Vector2.ZERO,r,0,TAU,60,Color(light,.64+.36*reach),1.7,true)
	draw_arc(Vector2.ZERO,8,0,TAU,24,light,2,true)
	if reach > .05:
		draw_circle(Vector2.ZERO,4,Color(accent,reach))
		if runner.engaged_anchor == self:
			draw_circle(Vector2.ZERO,6,accent)
		elif reach > .6:
			for i in 4:
				var t := Vector2.from_angle(i*PI/2+clock*.52)
				draw_line(t*(r+3),t*(r+8),Color(accent,reach),2,true)
	if needs_charge:
		draw_arc(Vector2.ZERO,33,0,TAU,72,Color(ink,.6),4,true)
		draw_arc(Vector2.ZERO,33,-PI/2,-PI/2+maxf(.025,charge)*TAU,72,Color("edd4a0"),3,true)
