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
	await _step(125, "car_00", Vector2(-0.25, 1.0))
	_check(car.position.x > start.x + 1.0 and fleet.speed_of("car_00") > 9.0,
		"Piloted car changes direction and accelerates")
	await _step(75, "car_00", Vector2.ZERO, 0.0, true)
	_check(fleet.speed_of("car_00") < 0.1, "Handbrake stops the car")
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
	_check(quad.position.y < 0.32, "Drone settles onto its skids")
	fleet.apply_device("drone_00", 0)
	await _step(80)
	_check(quad.position.y > 2.5, "Release command restarts local patrol")


func _chase() -> void:
	fleet.set_blackout(true)
	fleet.set_chase(true, SPAWN)
	var initial := fleet.closest_pursuer(SPAWN)
	await _step(164)
	_check(fleet.is_chasing() and fleet.closest_pursuer(SPAWN) < initial - 3.0,
		"Patrol closes on a stationary player")
	_check(fleet._pursuit.cruiser.art.headlamp.visible, "Headlights turn on during blackout")
	fleet.set_chase(true, SPAWN)
	fleet.set_chase(false, SPAWN)
	await _step(2)
	_check(not fleet.is_chasing() and is_inf(fleet.closest_pursuer(SPAWN)),
		"Restart then stop leaves no pursuers")
	_check(fleet.get_child_count() == fleet.devices.size() + 1, "No chase objects leaked")
	fleet.set_blackout(false)


func _junctions() -> void:
	# A northbound hatchback and an opposing left turn approach the same
	# junction. Releasing both at once used to deadlock the crossing.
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
	fleet.set_signal(center, 2)
	await _step(202)
	_check(a.speed < 0.1 and b.speed < 0.1, "Both drivers obey all-red")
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


func _run() -> void:
	root.add_child(fleet)
	fleet.build()
	fleet.build()
	_check(fleet.devices.size() == fleet._cars.size() + fleet._drones.size(), "Unique vehicle IDs")
	await _driving()
	await _flight()
	await _chase()
	await _junctions()
	print("Fleet test errors: ", errors)
	quit(1 if errors else 0)
