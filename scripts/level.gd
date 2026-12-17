extends Node2D

func _ready() -> void:
	add_keys("move_left", [KEY_A, KEY_LEFT])
	add_keys("move_right", [KEY_D, KEY_RIGHT])
	add_keys("move_up", [KEY_W, KEY_UP])
	add_keys("move_down", [KEY_S, KEY_DOWN])
	_setup_controller()
	add_keys("jump", [KEY_SPACE, KEY_Z])
	add_keys("dash", [KEY_SHIFT, KEY_X])
	add_keys("interact", [KEY_F])
	add_keys("grapple", [KEY_E])
	add_keys("anchor", [KEY_Q, KEY_L])
	add_keys("adhere", [KEY_C])
	add_keys("reset", [KEY_R])
	add_keys("lab_start", [KEY_1])
	add_keys("lab_tunnel", [KEY_2])
	add_keys("lab_anchor", [KEY_3])
	add_keys("lab_orbit", [KEY_4])
	add_keys("lab_wall", [KEY_5])
	add_keys("lab_pad", [KEY_6])
	add_keys("lab_funnel", [KEY_7])
	add_keys("lab_hook", [KEY_8])
	add_keys("lab_wallwalk", [KEY_9])

func add_keys(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("reset"):
		get_tree().reload_current_scene()

func _setup_controller() -> void:
	for spec in [["move_left",JOY_AXIS_LEFT_X,-1.0],["move_right",JOY_AXIS_LEFT_X,1.0],["move_up",JOY_AXIS_LEFT_Y,-1.0],["move_down",JOY_AXIS_LEFT_Y,1.0],["aim_left",JOY_AXIS_RIGHT_X,-1.0],["aim_right",JOY_AXIS_RIGHT_X,1.0],["aim_up",JOY_AXIS_RIGHT_Y,-1.0],["aim_down",JOY_AXIS_RIGHT_Y,1.0],["grapple",JOY_AXIS_TRIGGER_RIGHT,1.0]]:
		if not InputMap.has_action(spec[0]): InputMap.add_action(spec[0],0.16)
		InputMap.action_set_deadzone(spec[0],0.35 if spec[0]=="grapple" else 0.16)
		var event := InputEventJoypadMotion.new()
		event.device=-1
		event.axis=spec[1]
		event.axis_value=spec[2]
		if not InputMap.action_has_event(spec[0],event): InputMap.action_add_event(spec[0],event)
	for spec in [["move_left",JOY_BUTTON_DPAD_LEFT],["move_right",JOY_BUTTON_DPAD_RIGHT],["move_up",JOY_BUTTON_DPAD_UP],["move_down",JOY_BUTTON_DPAD_DOWN],["jump",JOY_BUTTON_A],["dash",JOY_BUTTON_B],["interact",JOY_BUTTON_Y],["grapple",JOY_BUTTON_X],["anchor",JOY_BUTTON_RIGHT_SHOULDER],["adhere",JOY_BUTTON_LEFT_SHOULDER],["reset",JOY_BUTTON_BACK]]:
		if not InputMap.has_action(spec[0]): InputMap.add_action(spec[0])
		var event := InputEventJoypadButton.new()
		event.device=-1
		event.button_index=spec[1]
		if not InputMap.action_has_event(spec[0],event): InputMap.action_add_event(spec[0],event)
