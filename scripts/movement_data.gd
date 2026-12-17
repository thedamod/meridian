class_name MovementData
extends Resource

@export_group("Run")
@export var max_speed: float = 330.0
@export var acceleration: float = 14.0 # Response rate, per second.
@export var deceleration: float = 18.0
@export var turn_acceleration: float = 22.0
@export var air_acceleration_multiplier: float = 0.65
@export var air_deceleration_multiplier: float = 0.5
@export var conserve_air_momentum: bool = true
@export_group("Gravity and jump")
@export var jump_height: float = 110.0
@export var time_to_apex: float = 0.38
@export var gravity_multiplier: float = 1.0 # Increase for a heavier feel.
@export var fall_gravity_multiplier: float = 1.6
@export var fast_fall_gravity_multiplier: float = 2.3
@export var max_fall_speed: float = 650.0
@export var max_fast_fall_speed: float = 850.0
@export var jump_cut_gravity_multiplier: float = 3.0
@export var apex_threshold: float = 40.0
@export var apex_gravity_multiplier: float = 0.8
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12
@export_group("Wall")
@export var wall_coyote_time: float = 0.1
@export var wall_slide_speed: float = 65.0
@export var walkable_jump_reach: float = 90.0 # Free gap from the hitbox edge.
@export var wall_contact_grace: float = 0.1
@export var wall_slide_acceleration: float = 900.0
@export var wall_jump_speed: Vector2 = Vector2(340, 490)
@export var wall_jump_control_time: float = 0.10
@export var wall_jump_control_multiplier: float = 0.8
@export_group("Dash")
@export var launch_air_friction_multiplier: float = 0.2
@export var dash_speed: float = 760.0
@export var dash_duration: float = 0.16
@export var dash_cooldown: float = 0.2
@export var dash_end_speed_multiplier: float = 0.65

@export_group("Anchor")
@export var visual_turn_speed: float = 10.0 # Visual rotation only; gravity and collision are independent.
@export var anchor_attraction: float = 550.0
@export var anchor_steering_acceleration: float = 240.0
@export_range(0.2, 1.0) var anchor_orbit_radius_ratio: float = 0.7
@export var anchor_radial_stiffness: float = 7.0
@export var anchor_radial_damping: float = 2.5
@export var anchor_radial_entry_acceleration: float = 80.0
@export var anchor_radial_entry_turn_speed: float = 35.0
