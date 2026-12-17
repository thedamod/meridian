@tool
class_name IndustrialRope
extends Node2D
## Editable decorative rope. Empty points generate a simple hanging chain.
## For custom branches add IndustrialRopePoint resources; each parent_index
## must reference an earlier point. Point 0 is always anchored at the origin.
const Point = preload("res://scripts/industrial/rope/rope_point.gd")
const PIXEL_SHADER = preload("res://shaders/industrial/rope_history.gdshader")

@export var points: Array[IndustrialRopePoint] = []
@export_range(2, 64) var segment_count: int = 12
@export_range(2.0, 128.0) var segment_length: float = 20.0
@export_range(0.0, 100.0) var stiffness: float = 8.0
@export_range(0.0, 20.0) var damping: float = 3.0
@export_range(0.0, 1000.0) var gravity: float = 240.0
@export_range(0.0, 1000.0) var wind_scale: float = 75.0
@export_range(0.0, 4.0) var velocity_scale: float = 0.5
@export_range(1.0, 300.0) var interaction_radius: float = 48.0
@export_range(1.0, 16.0) var width: float = 3.0
@export_range(1.0, 8.0) var pixel_size: float = 2.0
@export var rope_color: Color = Color("111a1e")
@export var player_path: NodePath

var _positions := PackedVector2Array()
var _velocities := PackedVector2Array()
var _rest := PackedVector2Array()
var _parents := PackedInt32Array()
var _lengths := PackedFloat32Array()
var _fixed: Array[bool] = []
var _mesh: MeshInstance2D
var _time := 0.0
var _signature := ""
var _player: Node2D
var _history: Node

func _ready() -> void:
 _mesh = MeshInstance2D.new()
 _mesh.name = "RopeMesh"
 var mat := ShaderMaterial.new()
 mat.shader = PIXEL_SHADER
 _mesh.material = mat
 add_child(_mesh)
 _rebuild()

func _physics_process(delta: float) -> void:
 var signature := _configuration_signature()
 if signature != _signature:
  _rebuild()
 if _positions.size() < 2: return
 if not Engine.is_editor_hint():
  if not is_instance_valid(_history): _history = get_tree().get_first_node_in_group("industrial_motion_history")
  if is_instance_valid(_history) and _history.texture != null:
   (_mesh.material as ShaderMaterial).set_shader_parameter("motion_history", _history.texture)
   (_mesh.material as ShaderMaterial).set_shader_parameter("motion_count", _history.samples.size())
  else:
   (_mesh.material as ShaderMaterial).set_shader_parameter("motion_count", 0)
  if not is_instance_valid(_player):
   _player = get_node_or_null(player_path) as Node2D if not player_path.is_empty() else null
   if not is_instance_valid(_player) and get_tree().current_scene:
    _player = get_tree().current_scene.get_node_or_null("Player") as Node2D
 _step(minf(delta, 1.0 / 30.0))
 _update_mesh()

func _configuration_signature() -> String:
 var s := "%d/%f/" % [segment_count, segment_length]
 for p in points:
  if p == null: s += "null;"
  else: s += "%d,%f,%f,%s;" % [p.parent_index,p.distance,p.desired_angle_degrees,p.fixed]
 return s

func _rebuild() -> void:
 _signature = _configuration_signature()
 _positions.clear()
 _velocities.clear()
 _rest.clear()
 _parents.clear()
 _lengths.clear()
 _fixed.clear()
 var count := points.size() if points.size() > 1 else segment_count + 1
 for i in range(count):
  var p: IndustrialRopePoint = points[i] if points.size() > 1 else null
  var parent := -1 if i == 0 else i - 1
  if p != null and i > 0 and p.parent_index >= 0 and p.parent_index < i:
   parent = p.parent_index
  var length := maxf(1.0, p.distance if p != null else segment_length)
  var angle := deg_to_rad(p.desired_angle_degrees if p != null else 90.0)
  var pos := Vector2.ZERO if parent < 0 else _rest[parent] + Vector2.from_angle(angle) * length
  _positions.append(pos)
  _rest.append(pos)
  _velocities.append(Vector2.ZERO)
  _parents.append(parent)
  _lengths.append(length)
  _fixed.append(i == 0 or (p != null and p.fixed))
 if is_instance_valid(_mesh): _update_mesh()

func _step(delta: float) -> void:
 _time += delta
 var player_local := Vector2(1.0e9, 1.0e9)
 var player_velocity := Vector2.ZERO
 if is_instance_valid(_player):
  player_local = to_local(_player.global_position)
  if _player is CharacterBody2D:
   player_velocity = global_transform.basis_xform_inv(_player.velocity)
 for i in range(1, _positions.size()):
  if _fixed[i]:
   _positions[i] = _rest[i]
   _velocities[i] = Vector2.ZERO
   continue
  var parent := _parents[i]
  var rest_offset := _rest[i] - _rest[parent]
  var force := Vector2(sin(_time * 1.3 + float(i) * 0.48 + global_position.x * 0.009) * wind_scale, gravity)
  force += (_positions[parent] + rest_offset - _positions[i]) * stiffness
  var offset := _positions[i] - player_local
  var dist := offset.length()
  if dist < interaction_radius:
   var influence := 1.0 - dist / interaction_radius
   var outward := offset.normalized() if dist > 0.001 else Vector2.RIGHT
   force += (outward * 450.0 + player_velocity * velocity_scale * 8.0) * influence
  _velocities[i] = (_velocities[i] + force * delta) * exp(-damping * delta)
  _positions[i] += _velocities[i] * delta
 # Constraint projection keeps cords connected; fixed nodes stay fixed.
 for pass_index in range(4):
  for i in range(1, _positions.size()):
   var parent := _parents[i]
   var diff := _positions[i] - _positions[parent]
   var length := diff.length()
   if length < 0.0001: continue
   var correction := diff * ((length - _lengths[i]) / length)
   if _fixed[i] and not _fixed[parent]: _positions[parent] += correction
   elif not _fixed[i] and _fixed[parent]: _positions[i] -= correction
   elif not _fixed[i] and not _fixed[parent]:
    _positions[parent] += correction * 0.5
    _positions[i] -= correction * 0.5

func _update_mesh() -> void:
 if not is_instance_valid(_mesh): return
 var verts := PackedVector3Array()
 var colors := PackedColorArray()
 var uvs := PackedVector2Array()
 var indices := PackedInt32Array()
 for i in range(1, _positions.size()):
  var a := _positions[_parents[i]]
  var b := _positions[i]
  var normal := (b - a).normalized().orthogonal() * width * 0.5
  var start := verts.size()
  for v in [a - normal, a + normal, b - normal, b + normal]:
   verts.append(Vector3(v.x, v.y, 0.0))
   colors.append(rope_color)
  var root_weight := 0.0 if _fixed[_parents[i]] else float(_parents[i]) / float(_positions.size() - 1)
  var tip_weight := 0.0 if _fixed[i] else float(i) / float(_positions.size() - 1)
  uvs.append_array(PackedVector2Array([Vector2(0,root_weight),Vector2(1,root_weight),Vector2(0,tip_weight),Vector2(1,tip_weight)]))
  indices.append_array(PackedInt32Array([start,start+1,start+2,start+1,start+3,start+2]))
 var arrays := []
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX] = verts
 arrays[Mesh.ARRAY_COLOR] = colors
 arrays[Mesh.ARRAY_TEX_UV] = uvs
 arrays[Mesh.ARRAY_INDEX] = indices
 var mesh := ArrayMesh.new()
 if not verts.is_empty(): mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
 _mesh.mesh = mesh
 (_mesh.material as ShaderMaterial).set_shader_parameter("pixel_size", pixel_size)
 (_mesh.material as ShaderMaterial).set_shader_parameter("wind_strength", minf(2.0, wind_scale * 0.015))
