extends CharacterBody3D
## A kinematic bicycle with controlled sideways slip. Ordinary drivers track
## smooth lane curves, but every wheel metre still comes from a physics sweep.
# Ground pavement ends at x = -107. Keep even the longest diagonal on land.
const MIN_WORLD := Vector3(-104.47, 0.0, -147.5)
const MAX_WORLD := Vector3(147.5, 0.0, 147.5)
const FleetArt = preload("res://vehicles/fleet_art.gd")
const RoadLoop = preload("res://vehicles/road_loop.gd")

var art := FleetArt.new()
var _suspension := preload("res://vehicles/suspension.gd").new()
var hull := CollisionShape3D.new()
var half_size := Vector3.ZERO
var player_car := false
var route: RoadLoop
var progress := 0.0
var speed := 0.0
var mode := 0
var cruising := false
var police := false
var jammed := 0.0
var turbo := 0.0
var horn_elapsed := 1.0
var skidding := false
var scrambled := false
var _cruise := 10.0
var _speed_cap := 21.0
var _thrust := 8.0
var _steer := 0.0
var _slip := 0.0
var _night := false
var _near := false
var _brakes := false
var _collision := KinematicCollision3D.new()
var _indicator_phase := 0.0
var _approach := 0
var _distance := 0.0
var _ready_to_enter := false
var _waiting := 0.0
var _starting := false
var _rank := 0.0
var _cautious := false
var _resume := false
var _merge_offset := Vector3.ZERO


func setup(model: String, paint: Color, serial: int, lane: RoadLoop, start: float) -> void:
	police = model == "patrol"
	route = lane
	cruising = route != null
	progress = start
	_cruise = 8.7 + (serial % 5) * 0.82
	_speed_cap = 26.5 if model == "coupe" else 19.7 if model == "hatch" else 22.3
	_thrust = 11.7 if model == "coupe" else 8.8
	_indicator_phase = float(serial % 5) * 0.13
	collision_layer = 2
	collision_mask = 1 | 2 | 4 | 8 | 16
	safe_margin = 0.008
	var box := BoxShape3D.new()
	match model:
		"coupe":
			box.size = Vector3(1.86, 1.16, 4.53)
		"hatch", "taxi":
			box.size = Vector3(1.68, 1.27, 3.91)
		_:
			box.size = Vector3(1.86, 1.47, 4.60)
	half_size = box.size * 0.5
	hull.position.y = half_size.y + 0.16
	hull.shape = box
	add_child(hull)
	art.car(self, model, paint, serial, cruising or police)
	_suspension.tune(art.model)
	if cruising:
		position = route.sample(progress)
		var heading := route.direction(progress)
		rotation.y = atan2(-heading.x, -heading.z)
		speed = _cruise * 0.37


func set_seated(occupied: bool) -> void:
	if occupied:
		player_car = true
		cruising = false
		_resume = false
	art.driver.visible = not occupied and (cruising or police)
	collision_mask = 1 | 2 | 16 if occupied else 1 | 2 | 4 | 8 | 16


func park_at(pose: Transform3D) -> void:
	global_transform = pose
	cruising = false
	player_car = true
	_resume = false
	_steer = 0.0
	_slip = 0.0
	speed = 0.0
	mode = 0
	turbo = 0.0
	velocity = Vector3.ZERO
	set_seated(false)
	_suspension.reset()
	art.roll(0.0, 0.0, 0.0, 0.0)


func launch() -> void:
	turbo = 3.0


func _forward_clearance(range_m: float, backwards := false) -> float:
	var sweep := basis.z * (range_m if backwards else -range_m)
	if test_move(global_transform, sweep, _collision, 0.018):
		return _collision.get_travel().length()
	return range_m


func request_entry(signals: Dictionary, occupied: Dictionary, blackout: bool, piloted: bool) -> void:
	_ready_to_enter = false
	# Layer four is the autonomous yield zone. The driver's actual contact
	# with a walker on layer five stays enabled in manual and remote modes.
	if get_collision_mask_value(4) == piloted:
		set_collision_mask_value(4, not piloted)
	if piloted:
		player_car = true
	if piloted or turbo > 0.0 or mode in [2, 3]:
		_resume = _resume or cruising
		cruising = false
		return
	if _resume and mode == 0 and speed >= -0.01:
		_resume = false
		var nearest := route.rejoin(global_position, -basis.z)
		if nearest >= 0.0:
			cruising = true
			progress = nearest
			_merge_offset = global_position - route.sample(progress)
	if not cruising or mode != 0:
		return
	_approach = route.approach(progress)
	_distance = route.remaining(progress, _approach)
	_cautious = blackout or signals.get(route.crossing(_approach)) == 3
	if _distance > 28.0 or (_distance >= -1.3 and not route.may_enter(_approach, signals, blackout)):
		return
	var key := route.crossing(_approach)
	_ready_to_enter = true
	# When distances differ by centimetres, grant green to the driver
	# waiting longest. A car past the line always keeps right of way.
	_rank = _distance - minf(5.0, _waiting * 1.5)
	if _starting and _distance < 1.1:
		_rank = -8.0
	if _distance < -1.3:
		_rank = _distance - 30.0
	if not occupied.has(key) or occupied[key]._rank > _rank:
		occupied[key] = self


func _traffic(delta: float, occupied: Dictionary) -> Vector3:
	var lead: CharacterBody3D = occupied.get(route.crossing(_approach))
	var priority := lead == self or _distance > 28.0
	if _ready_to_enter and lead and lead != self:
		priority = route.compatible(_approach, lead.route, lead._approach)
	# Keep a grant through the first few centimetres of acceleration.
	# Otherwise equally patient drivers can alternate braking every tick.
	_starting = priority and _distance >= -1.3 and _distance < 1.1
	if _distance > -1.3 and _distance < 1.1 and speed < 1.5 and not priority:
		_waiting += delta
	elif _distance < -1.3 or _distance > 2.0:
		_waiting = 0.0
	var limit := route.speed_limit(_approach, _distance, _cruise, priority)
	if mode == 1:
		limit = 0.0
	elif _cautious:
		limit = minf(limit, 7.0 + maxf(0.0, _distance * 0.29))
	var clear := _forward_clearance(17.0)
	limit = minf(limit, sqrt(maxf(0.0, clear - 1.28) * 11.0))
	_brakes = _brakes or limit < 0.45 or speed - limit > 0.15
	speed = move_toward(speed, limit, (19.2 if mode == 1 else 8.0 if limit < speed else 3.75) * delta)
	var predicted := progress + speed * delta
	_merge_offset *= exp(-speed * delta * 0.18)
	var heading := route.direction(predicted) - _merge_offset * 0.18
	var yaw := atan2(-heading.x, -heading.z)
	var change := angle_difference(rotation.y, yaw)
	_steer = move_toward(_steer, clampf(change * 22.0, -0.52, 0.52), delta * 3.9)
	rotation.y = rotate_toward(rotation.y, yaw, delta * 2.1)
	return (route.sample(predicted) + _merge_offset - global_position).limit_length(speed * delta * 1.04)


func _driving(delta: float, input: Vector2, handbrake: bool) -> Vector3:
	var throttle := clampf(input.y, -1.0, 1.0)
	if handbrake or throttle < -0.08:
		turbo = 0.0
	if turbo > 0.0:
		throttle = 1.0
	var limit := _speed_cap + 14.0 if turbo > 0.0 else _speed_cap
	var target_speed := throttle * (limit if throttle > 0 else 8.1)
	var braking := speed * throttle < -0.1
	_brakes = _brakes or braking
	var rate := 17.9 if braking else _thrust
	if turbo > 0.0:
		rate = 24.5
	if absf(throttle) < 0.05:
		rate = 2.45 + absf(speed) * 0.155
	if handbrake:
		target_speed = 0.0
		rate = 13.5 if absf(input.x) > 0.2 else 21.0
	speed = move_toward(speed, target_speed, delta * rate)
	# Reduce steering lock at high velocity without reversing the controls.
	var angle := clampf(0.63 - absf(speed) * 0.017, 0.112, 0.63)
	_steer = move_toward(_steer, -input.x * angle, delta * 2.9)
	var turn := clampf(speed * tan(_steer) / 2.64, -1.76, 1.76)
	if handbrake:
		turn *= 1.56
	rotation.y += turn * delta
	var drag := 3.15 if handbrake else 10.2
	_slip = lerpf(_slip, clampf(turn * (0.26 if handbrake else 0.055), -0.68, 0.68),
		1.0 - exp(-drag * delta))
	return (-basis.z).rotated(Vector3.UP, -_slip) * speed * delta


func _override(delta: float) -> Vector3:
	var reverse := mode == 3
	var limit := 0.0
	if turbo > 0:
		# Hacked vehicles retain obstacle detection. At maximum boost a safe
		# braking envelope is over 35 m, longer than the ordinary cruise scan.
		var clear := _forward_clearance(49.0)
		limit = minf(_speed_cap + 14.0, sqrt(maxf(0.0, clear - 0.5) * 35.0))
		if clear < 1.5:
			turbo = 0.0
	elif mode in [2, 3]:
		var clear := _forward_clearance(20.0, reverse)
		limit = minf(8.5 if reverse else 16.5, sqrt(maxf(0.0, clear - 0.31) * 20.0))
		if reverse:
			limit = -limit
	var stop := mode == 1 or absf(limit) < absf(speed)
	var thrust := 24.5 if turbo > 0.0 else _thrust
	speed = move_toward(speed, limit, (19.2 if stop else thrust) * delta)
	_steer = move_toward(_steer, 0.0, delta * 4.0)
	_slip = 0.0
	return -basis.z * speed * delta


func _pursue(delta: float, waypoint: Vector3, distance: float, backing: bool) -> Vector3:
	var offset := waypoint - global_position
	var desired := atan2(-offset.x, -offset.z)
	var difference := angle_difference(rotation.y, desired)
	var limit := minf(22.5, 4.0 + distance * 0.62)
	limit = minf(limit, clampf(21.0 - absf(difference) * 14.5, 5.0, 21.0))
	if distance < 5.8 or (offset.length_squared() < 6.25 and not backing):
		limit = 0.0
	elif backing:
		limit = -5.0
	elif _forward_clearance(4.0) < 1.9:
		limit = minf(limit, 3.4)
	speed = move_toward(speed, limit, delta * (17.4 if speed > limit else 10.9))
	var yaw := clampf(difference, -0.64, 0.64)
	if backing:
		yaw = -0.51 if yaw >= 0.0 else 0.51
	_steer = move_toward(_steer, yaw, delta * 4.7)
	rotation.y += clampf(tan(_steer) * speed / 2.29, -2.05, 2.05) * delta
	return -basis.z * speed * delta


func _integrate(delta: float, time: float, old_speed: float, old_yaw: float,
		motion: Vector3, on_route: bool) -> void:
	var origin := global_position
	var hit := move_and_collide(motion)
	if hit:
		var normal := hit.get_normal()
		if not on_route:
			var sideways := hit.get_remainder().slide(normal)
			sideways.y = 0.0
			move_and_collide(sideways)
		var impact := absf(normal.dot(basis.z))
		if impact > 0.35:
			turbo = 0.0
		speed *= maxf(0.0, 0.93 - impact)
		if absf(speed) < 0.2:
			speed = 0.0
		_slip = 0.0
	global_position = global_position.clamp(MIN_WORLD, MAX_WORLD)
	var travel := global_position - origin
	if motion.length_squared() > 0.0001 and travel.length_squared() < 0.000001:
		speed = 0.0
		turbo = 0.0
	if on_route:
		progress = fposmod(progress + clampf(travel.dot(-basis.z), 0.0, motion.length()), route.length)
	velocity = travel / delta
	if police:
		jammed = jammed + delta if velocity.length_squared() < 0.4 else 0.0
	# Roll from the actual change in heading, including turns in reverse.
	var turn_angle := angle_difference(old_yaw, rotation.y)
	var forward := travel.dot(-basis.z)
	_suspension.advance(delta, (speed - old_speed) / delta, -turn_angle * forward / (delta * delta))
	_brakes = _brakes or (absf(speed) < absf(old_speed) - delta * 4.2)
	art.roll(forward, _steer, _suspension.tilt.y, _suspension.tilt.x, turn_angle, skidding)
	var turn := route.indicator(_approach, _distance) if on_route else 0
	var pulse := horn_elapsed < 0.17 or (horn_elapsed > 0.255 and horn_elapsed < 0.49)
	art.lights(time + _indicator_phase, _brakes, speed < -0.18, mode == 1, _night, _near,
		turn, pulse, scrambled)
	horn_elapsed = minf(1.0, horn_elapsed + delta)
	turbo = maxf(0.0, turbo - delta)


func advance(delta: float, time: float, occupied: Dictionary, near: bool, night: bool,
		piloted: bool, input: Vector2, handbrake: bool) -> void:
	var parked := not piloted and not cruising and mode == 0 and speed == 0.0 and turbo <= 0.0
	# Unoccupied stationary cars can skip shape sweeps and wheel updates.
	# Keep the horn and both indicator pulses responsive while parked.
	if parked and horn_elapsed >= 1.0 and _suspension.settled() and is_zero_approx(_steer):
		art.lights(time, false, false, false, false, false)
		velocity = Vector3.ZERO
		skidding = false
		return
	_near = near
	_night = night and not parked
	_brakes = handbrake if piloted else mode == 1
	skidding = piloted and handbrake and absf(speed) > 4.1
	var old_speed := speed
	var old_yaw := rotation.y
	var on_route := cruising and mode in [0, 1]
	var motion: Vector3
	if piloted:
		motion = _driving(delta, input, handbrake)
	elif on_route:
		motion = _traffic(delta, occupied)
	else:
		motion = _override(delta)
	_integrate(delta, time, old_speed, old_yaw, motion, on_route)


func pursue(delta: float, time: float, point: Vector3, distance: float, backing: bool, night: bool) -> void:
	_near = distance < 44.0
	_night = night
	_brakes = false
	var old_speed := speed
	var old_yaw := rotation.y
	var motion := _pursue(delta, point, distance, backing)
	_integrate(delta, time, old_speed, old_yaw, motion, false)
