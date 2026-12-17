@tool
extends Path2D
## One continuous cross-section. Edit the Curve2D in the 2D editor.
## The collision chain and the top row of the mesh share exactly the same points.
@export var depth := 580.0:
	set(value):
		depth = value
		_rebuild()
@export var exterior := false:
	set(value):
		exterior = value
		_rebuild()
var profile := PackedVector2Array()
var skin: MeshInstance2D
var shape: CollisionPolygon2D

func _ready() -> void:
	var solid := StaticBody2D.new()
	shape = CollisionPolygon2D.new()
	shape.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
	solid.add_child(shape)
	add_child(solid)
	skin = MeshInstance2D.new()
	add_child(skin)
	if curve != null: curve.changed.connect(_rebuild)
	_rebuild()

func _rebuild() -> void:
	if not is_inside_tree() or not is_instance_valid(skin): return
	if curve == null or curve.point_count < 2:
		shape.polygon = PackedVector2Array()
		skin.mesh = null
		return
	profile = curve.tessellate(6,2.5)
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var bottom := profile[0].y + depth
	for p in profile: bottom = maxf(bottom,p.y+depth)
	# Full banks end in the service void, clear of the ceiling below.
	if depth >= 500: bottom = floorf(profile[0].y / 1200.0)*1200.0+960.0
	var outline := profile.duplicate()
	outline.append(Vector2(profile[-1].x,bottom))
	outline.append(Vector2(profile[0].x,bottom))
	shape.polygon = outline
	var length := 0.0
	for i in profile.size():
		var p := profile[i]
		if i:
			length += p.distance_to(profile[i-1])
			var k := (i-1)*2
			indices.append_array(PackedInt32Array([k,k+1,k+2,k+2,k+1,k+3]))
		vertices.append(Vector3(p.x,p.y,0))
		vertices.append(Vector3(p.x,bottom,0))
		uvs.append(Vector2(length,0))
		uvs.append(Vector2(length,bottom-p.y))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	skin.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/relay_ground.gdshader")
	mat.set_shader_parameter("exterior",exterior)
	skin.material = mat

func height_at(world_x: float) -> float:
	var local_x := world_x - global_position.x
	for i in range(1,profile.size()):
		var a := profile[i-1]
		var b := profile[i]
		if local_x <= b.x:
			return global_position.y + lerpf(a.y,b.y,inverse_lerp(a.x,b.x,local_x))
	return global_position.y + profile[-1].y
