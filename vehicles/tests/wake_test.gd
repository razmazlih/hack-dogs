extends SceneTree
## Isolated rain and spray regression. Run with --headless --script res://vehicles/tests/wake_test.gd
const Fleet = preload("res://vehicles/traffic.gd")
const DT := 1.0 / 60.0
const DRIVER := "car_07"
var fleet := Fleet.new()
var errors := 0


func _init() -> void:
	_run.call_deferred()


func _check(result: bool, label: String) -> void:
	if not result:
		push_error(label)
		errors += 1


func _streams() -> Array[Node3D]:
	var active: Array[Node3D] = []
	for wake in fleet._effects._spray:
		if wake.visible:
			active.append(wake.car)
	return active


func _drive(frames: int) -> void:
	for i in frames:
		fleet.tick(DT, Vector3.ZERO, DRIVER, Vector2(.13, .54), .0, false)


func _run() -> void:
	root.add_child(fleet)
	for i in 8:
		fleet._register_car("hatch", i, null, 0., Vector3(i * 3.4, 0, 7), .0)
		var car := fleet._cars["car_%02d" % i]
		car.speed = 8.
		car.mode = 2
	var driver := fleet._cars[DRIVER]
	await physics_frame
	_drive(3)
	_check(fleet._effects._spray.is_empty(), "Dry road should allocate no wake meshes")
	fleet.set_rain(true)
	fleet._time = 3.8
	_drive(58)
	_check(_streams().size() == 6 and _streams().has(driver), "Six-car cap with driver priority")
	for wake in fleet._effects._spray:
		_check(wake.multimesh.visible_instance_count == wake.SAMPLES, "Ring buffer must saturate")
	fleet.under_roof = func(point: Vector3) -> bool: return point.x > 20.
	_drive(52)
	_check(not _streams().has(driver), "Shelter should allow the previous wake to dissipate")
	fleet.under_roof = Callable()
	_drive(4)
	_check(_streams().has(driver), "Leaving shelter should restore the wake")
	driver.position.z += 8.
	_drive(1)
	_check(not _streams().has(driver), "Disallow a continuous trail across a teleport")
	_drive(3)
	_check(_streams().has(driver), "Water should resume after movement")
	driver.position.y = .4
	for _step in 50:
		fleet._time += DT
		fleet._effects.tick(fleet._time, fleet._cars, DRIVER, Vector3.ZERO, true)
	_check(not _streams().has(driver), "No fresh spray in the air")
	fleet.set_rain(false)
	_check(_streams().is_empty(), "Dry weather must hide all wakes immediately")
	fleet.silence()
	fleet.queue_free()
	await process_frame
	print("WAKES  |  budget · priority · shelter · teleport · contact · weather  |  errors = ", errors)
	quit(1 if errors else 0)
