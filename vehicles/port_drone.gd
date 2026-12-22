extends CharacterBody3D

const FleetArt = preload("res://vehicles/fleet_art.gd")
const CEILING := 44.0
const LANDING := 0.269
var art := FleetArt.new()
var mode := 0
var patrol := false
var scrambled := false
var home := Vector3.ZERO
var _phase := 0.0
var _orbit := true
var _climb_for := 0.0
var _grounded := false
var _avoidance := Vector3.ZERO


func setup(origin: Vector3, color: Color, index: int, police := false) -> void:
	home = origin
	position = origin
	_phase = float(index) * 1.87
	patrol = police
	collision_layer = 2
	collision_mask = 1 | 2 | 4
	safe_margin = 0.006
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.height = 0.5
	cylinder.radius = 0.534
	shape.shape = cylinder
	add_child(shape)
	art.drone(self, color, police)


func issue_command(action: int) -> void:
	mode = action
	if mode == 0 and not _orbit:
		# Resume an inspection circuit where the operator left us.
		home = global_position
		home.y = maxf(4.25, home.y)
	_orbit = mode == 0


func _auto_velocity(delta: float, time: float, target: Vector3) -> Vector3:
	var goal := global_position
	var pace := 6.0
	if patrol or mode == 2:
		var orbit := time * 0.43 + _phase
		var radius := 6.3 if patrol else 3.5
		var altitude := 7.2 if patrol else 4.1
		goal = target + Vector3(cos(orbit) * radius, altitude, sin(orbit) * radius)
		pace = 30.0 if patrol else 19.0
	elif mode == 3:
		return Vector3.DOWN * minf(3.5, maxf(0.0, global_position.y - LANDING) * 4.5)
	elif mode == 0 and _orbit:
		var orbit := time * 0.27 + _phase
		goal = home + Vector3(3.35 * cos(orbit), 0.37 * sin(orbit * 2.64), 3.35 * sin(orbit))
	else:
		return Vector3.ZERO
	var direction := (target if patrol or mode == 2 else goal) - global_position
	if Vector2(direction.x, direction.z).length() > 0.3:
		rotation.y = rotate_toward(rotation.y, atan2(-direction.x, -direction.z), delta * 2.3)
	# Gain height after touching an awning or a facade, then settle back into orbit.
	if _climb_for > 0.0:
		_climb_for -= delta
		goal.y = maxf(goal.y, global_position.y + 6.0)
		goal += _avoidance * 4.0
	return ((goal - global_position) * 1.85).limit_length(pace)


func advance(delta: float, time: float, target: Vector3, piloted: bool,
		move: Vector2, vertical: float, turbo: bool, night: bool) -> void:
	var wanted: Vector3
	if scrambled:
		wanted = Vector3.ZERO
	elif piloted:
		_orbit = false
		rotation.y -= move.x * delta * 2.76
		wanted = -basis.z * move.y * (22.0 if turbo else 10.2)
		wanted.y = vertical * (11.0 if turbo else 6.2)
	else:
		wanted = _auto_velocity(delta, time, target)
	velocity = velocity.lerp(wanted, 1.0 - exp(-delta * (6.4 if piloted else 4.2)))
	var contact := move_and_collide(velocity * delta)
	_grounded = global_position.y <= LANDING + 0.012
	if contact:
		var normal := contact.get_normal()
		_grounded = normal.y > 0.65
		if not piloted and not _grounded and normal.y > -0.5:
			_climb_for = 0.8
			_avoidance = normal.cross(Vector3.UP)
		velocity = velocity.slide(normal)
		move_and_collide(contact.get_remainder().slide(normal))
	var limited := global_position.clamp(Vector3(-115, LANDING, -149), Vector3(149, CEILING, 149))
	for axis in 3:
		if limited[axis] != global_position[axis]:
			velocity[axis] = 0.0
	global_position = limited
	if patrol and not scrambled:
		var focus := target + Vector3.UP * 0.65
		var gaze := art.headlamp.global_position.direction_to(focus)
		if not gaze.is_zero_approx():
			art.headlamp.look_at(focus, Vector3.FORWARD if absf(gaze.y) > 0.995 else Vector3.UP)
	art.fly(delta, time + _phase, basis.inverse() * velocity, patrol and not scrambled, _grounded,
		night and not scrambled and (piloted or global_position.distance_squared_to(target) < 400.0))
