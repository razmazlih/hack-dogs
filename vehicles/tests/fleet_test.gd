extends SceneTree
## Run with godot --headless --fixed-fps 60 --script res://vehicles/tests/fleet_test.gd.
## Await physics frames so moving colliders are synchronized in the broad phase.
const Traffic = preload("res://vehicles/traffic.gd")
const SPAWN := Vector3(-88, 0, 24)
const DT := 1.0 / 60.0
var fleet := Traffic.new()
var errors := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, description: String) -> void:
	if not ok:
		errors += 1
		push_error(description)


func _step(count: int, id := "", move := Vector2.ZERO, vertical := 0.0, boost := false) -> void:
	for _n in count:
		await physics_frame
		fleet.tick(DT, SPAWN, id, move, vertical, boost)


func _finishes() -> void:
	var art := fleet._cars["car_00"].art
	var paint := art.shell.get_surface_override_material(art._slots.body) as ShaderMaterial
	var glass := art.shell.get_surface_override_material(art._slots.glass) as ShaderMaterial
	var tire := art.wheels[0].get_surface_override_material(0) as ShaderMaterial
	var day: Texture2D = paint.get_shader_parameter("quay")
	fleet.set_night(true)
	_check(day != paint.get_shader_parameter("quay") and day != glass.get_shader_parameter("quay"),
		"Night street probes replace daytime paint and glass reflections")
	fleet.set_night(false)
	fleet.set_blackout(true)
	_check(day == paint.get_shader_parameter("quay"), "Blackout keeps daylight reflections")
	fleet.set_blackout(false)
	fleet.set_rain(true)
	_check(paint.get_shader_parameter("rain") and glass.get_shader_parameter("rain")
			and tire.get_shader_parameter("rain"), "Weather changes paint, glass and rubber")
	fleet.set_rain(false)
	_check(not glass.get_shader_parameter("rain"), "Rain effects stop with the weather")


func _chassis() -> void:
	var art := fleet._cars["car_00"].art
	var radians := .15
	art.roll(.27, radians, .021, -.008, .015)
	var left := angle_difference(PI, art.wheels[0].rotation.y)
	var right := art.wheels[1].rotation.y
	_check(left > radians and right < radians and right > 0., "Inner wheel turns more sharply")
	var track := art.wheels[1].position.x - art.wheels[0].position.x
	var base := art.wheels[3].position.z - art.wheels[1].position.z
	_check(absf(base/tan(right) - base/tan(left) - track) < .001,
			"Front wheels share the centre of rotation on the rear axle")
	_check(absf(art.wheels[2].rotation.x) < absf(art.wheels[3].rotation.x),
			"Outer wheel travels farther")
	_check(is_equal_approx(art.brakes_fixed[1].rotation.y, right) and
			is_zero_approx(art.brakes_fixed[1].rotation.x), "Front caliper steers without rolling")
	art.roll(-.27, radians, .0, .0, -.015)
	for wheel in art.wheels:
		_check(is_zero_approx(wheel.rotation.x), "Retracing a curve unwinds each wheel")
	for id in ["car_00", "car_01", "car_02"]:
		var body := fleet._cars[id]._suspension
		body.advance(.25, -8., 5.)
		var pose := body.tilt
		_check(pose.x < -.01 and pose.y > .01, "Weight transfers under braking and steering")
		body.reset()
		for i in 15: body.advance(DT, -8., 5.)
		_check(body.tilt.is_equal_approx(pose), "Load response independent of timestep")
		body.advance(.4, 150., -280.)
		_check(body.tilt.length() < .06, "Combined travel limited under impact")
		for i in 120: body.advance(DT, .0, .0)
		_check(body.settled(), "Parked cars return to rest")


func _driving() -> void:
	var car := fleet._cars["car_00"]
	var start := car.position
	var gate := StaticBody3D.new()
	var arm := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.0, 0.17, 0.13)
	arm.shape = shape
	root.add_child(gate)
	gate.add_child(arm)
	gate.position = start + Vector3(0, 1, 14)
	fleet.apply_device("car_00", 2)
	await _step(155)
	_check(car.position.z > start.z + 8.0 and car.position.z < gate.position.z - 2.0,
		"Remote drive should stop before a closed barrier")
	_check(fleet.speed_of("car_00") < 0.5, "The car must stay stopped at the gate")
	gate.queue_free()
	await _step(70)
	_check(car.position.z > start.z + 15.0, "Lifting gate lets the car through")
	fleet.apply_device("car_00", 1)
	await _step(60)
	_check(fleet.speed_of("car_00") < 0.05, "Emergency brake stops the car")
	var stopped := car.position
	fleet.apply_device("car_00", 3)
	await _step(55)
	_check(car.position.z < stopped.z - 2.5, "Reverse hack backs up")
	fleet.apply_device("car_00", 0)
	fleet.set_occupied("car_00")
	_check(fleet._hero.visible and fleet._hero.get_parent() == car.art.shell and not car.art.driver.visible,
		"Occupied car shows the seated courier and hides the original driver")
	fleet.set_rain(true)
	await _step(125, "car_00", Vector2(-0.25, 1.0))
	_check(fleet._effects._spray.size() > 0 and fleet._effects._spray.size() <= 6,
		"Rain tire spray operates in a bounded pool")
	fleet.set_rain(false)
	_check(car.position.x > start.x + 1.0 and fleet.speed_of("car_00") > 9.0,
		"Piloted car changes direction and accelerates")
	await _step(75, "car_00", Vector2.ZERO, 0.0, true)
	_check(fleet.speed_of("car_00") < 0.1, "Handbrake stops the car")
	for mist in fleet._effects._spray:
		_check(not mist.visible, "Dry weather hides all spray")
	fleet.set_occupied("")
	_check(not car.art.driver.visible and not fleet._hero.visible, "Exiting clears the driver's seat")


func _flight() -> void:
	var quad := fleet._drones["drone_00"]
	var start := quad.position
	await _step(45, "drone_00", Vector2(0.55, 1), 1.0, true)
	_check(quad.position.y > start.y + 4.3 and quad.position.distance_to(start) > 8.0,
		"Piloted drone turns, flies forward and climbs")
	fleet.apply_device("drone_00", 1)
	await _step(105)
	_check(fleet.speed_of("drone_00") < 0.1, "Hover damps residual motion")
	fleet.apply_device("drone_00", 2)
	await _step(194)
	_check(quad.position.distance_to(SPAWN) < 8.0, "Follow command reaches target")
	fleet.apply_device("drone_00", 3)
	await _step(173)
	_check(not quad.art.rotors_blur[0].visible, "Blade motion blur stops on landing")
	_check(quad.position.y < 0.32, "Drone settles onto its skids")
	fleet.apply_device("drone_00", 0)
	await _step(80)
	_check(quad.art.rotors_blur[0].visible, "Blade motion blur returns on takeoff")
	_check(quad.position.y > 2.5, "Release command restarts local patrol")


func _power_and_parking() -> void:
	var car := fleet._cars["car_00"]
	car.park_at(Transform3D(Basis.IDENTITY, Vector3(-96, 0, 105)))
	fleet.horn("car_00")
	await _step(3)
	_check(car.art._state.get("indicator_l", false) and car.art._state.get("indicator_r", false),
		"Horn flashes both lights")
	await _step(10)
	_check(not car.art._state.indicator_l, "Two horn pulses have a silent gap")
	await _step(5)
	_check(car.art._state.indicator_l, "Second horn pulse")
	fleet.boost_car("car_00")
	await _step(98, "car_00")
	_check(car.speed > 34.0 and fleet.boost_remaining("car_00") > 1.0,
		"Boost launches a piloted car beyond normal top speed")
	_check(not fleet._effects._tails.is_empty(), "Boost trails follow lamps")
	var spin := car.art._wheel_angles
	await _step(25, "car_00", Vector2.ZERO, 0.0, true)
	_check(fleet.boost_remaining("car_00") == 0.0 and not fleet._effects._marks.is_empty(),
		"Handbrake cancels boost and lays tyre tracks")
	_check(car.art._wheel_angles.z == spin.z and car.art._wheel_angles.w == spin.w
			and car.art._wheel_angles.x != spin.x, "Handbrake locks only the sliding rear tyres")
	var pose := car.global_transform
	var save: Dictionary = JSON.parse_string(JSON.stringify(fleet.remember()))
	_check(save.keys() == ["car_00"], "Do not save unrelated traffic")
	await _step(15, "car_00", Vector2(0.4, 1.0))
	fleet.restore(save)
	_check(car.speed == 0.0 and car.global_transform.is_equal_approx(pose),
		"Reload a moving car at rest, in its original heading")
	# An old parking space may now be occupied by a newly spawned driver.
	var ai := fleet._cars["car_08"]
	var dest := ai.global_position
	fleet.restore({"car_00": [dest.x, dest.z, ai.rotation.y]})
	_check(car.global_position.distance_to(dest) < 0.015 and ai.position.distance_to(dest) > 5.0,
		"Move displaced traffic to a safe point on its route")
	fleet.restore({"car_00": [-110, 0, 1.2], "car_01": [NAN, 0, 0], "car_02": ["x", 3, 1]})
	_check(car.position.distance_to(dest) < 0.015 and fleet.remember().size() == 1,
		"Reject water, nonfinite or malformed positions")
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(12, 2.0, 0.13)
	shape.shape = box
	root.add_child(wall)
	wall.add_child(shape)
	wall.position = Vector3(-96, 1.0, 0)
	await physics_frame
	fleet.restore({"car_00": [-96, 0, 0]})
	_check(car.position.distance_to(dest) < 0.015, "Reject parking inside a wall")
	car.park_at(Transform3D(Basis.IDENTITY, Vector3(-96, 0, 78)))
	fleet.boost_car("car_00")
	await _step(185, "car_00")
	_check(car.position.z >= 2.24 and car.position.z <= 2.64 and absf(car.speed) < 0.1,
		"A thin barrier stops a full-speed boost without tunnelling")
	wall.queue_free()
	var a := fleet._cars["car_01"].position
	var b := fleet._cars["car_02"].position
	fleet.restore({"car_01": [b.x, b.z, 0.0], "car_02": [a.x, a.z, PI]})
	_check(fleet._cars["car_01"].position == b and fleet._cars["car_02"].position == a,
		"Two cars may exchange their original parking spaces")


func _chase() -> void:
	var baseline := fleet.get_child_count()
	fleet.set_blackout(true)
	fleet.set_chase(true, SPAWN)
	_check(fleet.pursuit_positions().size() == 2, "Cruiser and scout are visible to HUD")
	var initial := fleet.closest_pursuer(SPAWN)
	await _step(164)
	_check(fleet.is_chasing() and fleet.closest_pursuer(SPAWN) < initial - 3.0,
		"Patrol closes on a stationary player")
	_check(fleet._pursuit.cruiser.art.headlamp.visible, "Headlights turn on during blackout")
	fleet.disrupt_pursuit(2.5)
	await _step(91)
	_check(fleet.disruption_remaining() > 0.8 and not fleet._pursuit.scout.art.headlamp.visible,
		"Scramble cuts the searchlight")
	_check(absf(fleet._pursuit.cruiser.speed) < 0.1 and fleet._pursuit.scout.velocity.length() < 0.1,
		"Disrupted patrol brakes and hovers")
	await _step(77)
	_check(fleet.disruption_remaining() == 0.0 and fleet._pursuit.scout.art.headlamp.visible,
		"Patrol reacquires the target")
	fleet.set_chase(true, SPAWN)
	fleet.set_chase(false, SPAWN)
	await _step(2)
	_check(not fleet.is_chasing() and is_inf(fleet.closest_pursuer(SPAWN)) and fleet.pursuit_positions().is_empty(),
		"Restart then stop leaves no pursuers")
	_check(fleet.get_child_count() == baseline, "No chase objects leaked")
	fleet.set_blackout(false)


func _junctions() -> void:
	# A northbound hatchback and an opposing left turn approach the same
	# junction. Releasing both at once used to deadlock the crossing.
	await _stop_sound()
	fleet.queue_free()
	await physics_frame
	fleet = Traffic.new()
	root.add_child(fleet)
	var through := Traffic.RoadLoop.new(-68, -132, 136, 132, true)
	var turning := Traffic.RoadLoop.new(-68, -66, 68, 66, false)
	var center := Vector3(-68, 0, 66)
	fleet._register_car("hatch", 0, through, 707.0, Vector3.ZERO, 0.0)
	fleet._register_car("suv", 1, turning, 58.0, Vector3.ZERO, 0.0)
	var a := fleet._cars["car_00"]
	var b := fleet._cars["car_01"]
	fleet.set_night(true)
	fleet.set_signal(center, 2)
	await _step(202)
	_check(a.speed < 0.1 and b.speed < 0.1, "Both drivers obey all-red at night")
	_check(a.art._state.get("beam", false), "Evening lights work without a power outage")
	_check(a.art._state.get("tail", false) and b.art._state.get("tail", false),
		"Brake lights remain on at a red light")
	_check(a.art._state.get("running", false), "Running lights remain on at night")
	_check(a.position.z > 77.6 and b.position.z < 54.4, "Drivers stop before the junction")
	fleet.set_signal(center, 1)
	await _step(67)
	_check((a.speed < 0.1) != (b.speed < 0.1), "One driver yields on opposing turns")
	await _step(381)
	_check(a.position.z < 60.0 and b.position.x > -61.5,
		"Both cars clear the junction after green")
	fleet.apply_device("car_00", 1)
	await _step(65)
	_check(a.speed < 0.1, "Emergency stop also works on moving traffic")
	fleet.apply_device("car_00", 3)
	await _step(55)
	var release := a.global_position
	fleet.apply_device("car_00", 0)
	await _step(173)
	_check(a.cruising and a.global_position.z < release.z - 6.0,
		"Releasing a reversed traffic car resumes its lane")


func _stop_sound() -> void:
	fleet.silence()
	if OS.get_cmdline_user_args().has("--exercise-audio"):
		# Audio mixing runs on wall time even in a fixed-FPS simulation.
		var until := Time.get_ticks_msec() + 160
		while Time.get_ticks_msec() < until:
			await process_frame


func _run() -> void:
	root.add_child(fleet)
	fleet.build()
	fleet.build()
	_check(fleet.devices.size() == fleet._cars.size() + fleet._drones.size(), "Unique vehicle IDs")
	_check(fleet._cars.size() == 42 and fleet._drones.size() == 5, "All street vehicles registered")
	var cruising := 0
	for car: Traffic.Motorcar in fleet._cars.values():
		if car.cruising:
			cruising += 1
		_check(car.art.distant.mesh.get_surface_count() == 4, "Distant traffic surface budget")
	_check(cruising == 27, "27 drivers and 15 curbside cars")
	_finishes()
	_chassis()
	await _driving()
	await _flight()
	await _power_and_parking()
	await _chase()
	await _junctions()
	await _stop_sound()
	print("Fleet test errors: ", errors)
	quit(1 if errors else 0)
