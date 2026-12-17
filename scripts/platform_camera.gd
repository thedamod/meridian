extends Camera2D

@export_group("Follow")
@export var horizontal_follow_speed := 7.0
@export var vertical_follow_speed := 4.5
@export var vertical_dead_zone := 85.0
@export var vertical_framing := 30.0 # Camera looks above the player.
@export var vertical_look_time := 0.2
@export var vertical_look_limit := 110.0
@export_group("Look")
@export var look_ahead_distance := 100.0
@export var look_ahead_speed := 3.5
@export var look_down_distance := 110.0
@export var look_down_delay := 0.35
@export var look_speed := 3.0
var follow_position := Vector2.ZERO
var pixel_step := Vector2(2,2)
var ahead := 0.0
var target_ahead := 0.0
var peek := 0.0
var down_time := 0.0
var target_y := 0.0
var vertical_ahead := 0.0

func _ready() -> void:
	zoom=Vector2.ONE
	pixel_step=Vector2.ONE/zoom
	top_level = true
	ignore_rotation = true
	position_smoothing_enabled = false
	get_window().size_changed.connect(_fit_pixels)
	_fit_pixels()
	snap_to_player()

func snap_to_player() -> void:
	var player := get_parent() as Node2D
	follow_position = player.global_position - Vector2(0, vertical_framing)
	global_position = follow_position.snapped(pixel_step)
	target_y = player.global_position.y
	ahead = 0.0
	target_ahead = 0.0
	peek = 0.0
	down_time = 0.0
	vertical_ahead = 0.0
	reset_smoothing()

func _physics_process(delta: float) -> void:
	var player = get_parent()
	var input_x := Input.get_axis("move_left", "move_right")
	var speed_factor: float = clampf(absf(player.velocity.x) / maxf(player.movement.max_speed, 1.0), 0.0, 1.0)
	if input_x != 0.0 and speed_factor > 0.1:
		target_ahead = signf(player.velocity.x) * look_ahead_distance * speed_factor
	else:
		target_ahead=0.0
	ahead = lerpf(ahead, target_ahead, 1.0 - exp(-look_ahead_speed * delta))
	if Input.is_action_pressed("move_down") and player.is_on_floor():
		down_time += delta
	else:
		down_time = 0.0
	peek = lerpf(peek, look_down_distance if down_time >= look_down_delay else 0.0, 1.0 - exp(-look_speed * delta))
	var desired_vertical: float = clampf(player.velocity.y * vertical_look_time, -vertical_look_limit, vertical_look_limit)
	vertical_ahead = lerpf(vertical_ahead, desired_vertical, 1.0 - exp(-look_ahead_speed * delta))
	var y: float = player.global_position.y
	if player.is_on_floor():
		target_y = y
	elif y < target_y - vertical_dead_zone:
		target_y = y + vertical_dead_zone
	elif y > target_y + vertical_dead_zone:
		target_y = y - vertical_dead_zone
	follow_position.x = lerpf(follow_position.x, player.global_position.x + ahead, 1.0 - exp(-horizontal_follow_speed * delta))
	follow_position.y = lerpf(follow_position.y, target_y - vertical_framing + peek + vertical_ahead, 1.0 - exp(-vertical_follow_speed * delta))

	global_position=follow_position.snapped(pixel_step)

func _fit_pixels() -> void:
	# Expand the visible world with the window; never impose an aspect ratio.
	# Canvas-items stretch keeps text crisp and nearest texture filtering preserves art.
	zoom = Vector2.ONE
	pixel_step = Vector2.ONE
