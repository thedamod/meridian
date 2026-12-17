extends Node
var sprite: Sprite2D
var player: Node2D
var response := 0.0
var history: Node
func _ready() -> void:
	sprite=get_parent().get_node("Art")
	var holder=get_parent()
	var mat := ShaderMaterial.new()
	mat.shader=load("res://shaders/industrial/foliage_history.gdshader")
	mat.set_shader_parameter("rooted_y",float(holder.visible_bounds.end.y))
	mat.set_shader_parameter("canopy_height",float(holder.visible_bounds.size.y))
	mat.set_shader_parameter("breeze_phase",fposmod(holder.global_position.x,TAU))
	sprite.material=mat
	player=get_tree().current_scene.get_node_or_null("Player") if get_tree().current_scene else null
func _process(delta: float) -> void:
	if not is_instance_valid(history): history=get_tree().get_first_node_in_group("industrial_motion_history")
	if is_instance_valid(history) and history.texture != null:
		sprite.material.set_shader_parameter("motion_history",history.texture)
		sprite.material.set_shader_parameter("motion_count",history.samples.size())
	else:
		sprite.material.set_shader_parameter("motion_count",0)
	if not is_instance_valid(player):
		var root=get_parent()
		while root.get_parent() and not root.has_node("Player"):root=root.get_parent()
		player=root.get_node_or_null("Player")
	if not is_instance_valid(player):return
	var local := sprite.to_local(player.global_position)
	var holder=get_parent()
	var box := Rect2(holder.visible_bounds).grow(40)
	var force := 0.0
	if box.has_point(local):
		force=clampf(player.velocity.dot(sprite.global_transform.x.normalized())*0.20,-32,32)
	response=lerpf(response,force,1-exp(-delta*(16.0 if force!=0 else 4.5)))
	sprite.material.set_shader_parameter("bend",response)
