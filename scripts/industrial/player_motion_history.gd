class_name IndustrialPlayerMotionHistory
extends Node
## Shared ring of world-space player positions and velocities.  The texture is
## RGBA32F: newest first, with XY position in RG and XY velocity in BA.
const SAMPLE_COUNT := 8
@export var player_path: NodePath
@export_range(0.01, 0.25) var sample_interval := 0.05
var player: CharacterBody2D
var samples: Array[Vector4] = []
var texture: ImageTexture
var _image: Image
var _accumulator := 0.0

func _ready() -> void:
 add_to_group("industrial_motion_history")
 process_physics_priority = 100
 _image = Image.create(SAMPLE_COUNT, 1, false, Image.FORMAT_RGBAF)
 _image.fill(Color(0, 0, 0, 0))
 texture = ImageTexture.create_from_image(_image)

func _physics_process(delta: float) -> void:
 if not is_instance_valid(player):
  player = get_node_or_null(player_path) as CharacterBody2D if not player_path.is_empty() else null
  if not is_instance_valid(player) and get_tree().current_scene:
   player = get_tree().current_scene.get_node_or_null("Player") as CharacterBody2D
 if not is_instance_valid(player):
  if not samples.is_empty():
   samples.clear()
   _upload()
  return
 _accumulator += delta
 if _accumulator < sample_interval: return
 _accumulator = fmod(_accumulator, sample_interval)
 record(player.global_position, player.velocity)

func record(position: Vector2, velocity: Vector2) -> void:
 samples.push_front(Vector4(position.x, position.y, velocity.x, velocity.y))
 if samples.size() > SAMPLE_COUNT: samples.pop_back()
 _upload()

func _upload() -> void:
 if _image == null: return
 _image.fill(Color(0, 0, 0, 0))
 for i in range(samples.size()):
  var sample := samples[i]
  _image.set_pixel(i, 0, Color(sample.x, sample.y, sample.z, sample.w))
 texture.update(_image)
