extends RefCounted
## An unchanged key means "keep turning", even across the poles.
## Resolve new input against the screen tangent only when it has a clear sign.
var direction := 0.0
var last_axis := Vector2.ZERO
var anchor: Node2D
var idle := 0.0

func reset() -> void:
	anchor = null
	idle = 0.0
	direction = 0.0
	last_axis = Vector2.ZERO

func steer(source: Node2D, axis: Vector2, tangent: Vector2, speed: float, analog: bool, delta := 0.0) -> float:
	var projection := axis.dot(tangent)
	if source != anchor:
		reset()
		anchor = source
		if absf(speed) > 55.0:
			direction = signf(speed)
		elif absf(projection) > 0.3:
			direction = signf(projection)
		else:
			direction = -1.0 if axis.x >= 0 else 1.0
		last_axis = axis
	if axis.length_squared() < 0.01:
		idle += delta
		# Brief key overlap or a fast reversal retains the previous binding.
		# After intentionally coasting, let a fresh press pick a screen direction.
		if idle > 0.18: last_axis = Vector2.ZERO
		return 0.0
	idle = 0.0
	var agreement := last_axis.dot(axis)
	if agreement < -0.7:
		direction *= -1.0
		last_axis = axis
	elif agreement < 0.99:
		# Ignore the diagonal overlap between two consecutive key presses.
		if (analog or absf(agreement) < 0.2) and absf(projection) > 0.48:
			direction = signf(projection)
		if analog or absf(agreement) < 0.2:
			last_axis = axis
	return direction * axis.length()
