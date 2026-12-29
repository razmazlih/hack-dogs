extends SceneTree
## Isolated contact effects. Run with --headless --script res://vehicles/tests/wake_test.gd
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


func _slide(frames: int, wet: bool) -> void:
	var car := fleet._cars[DRIVER]
	for i in frames:
		car.position += car.velocity*DT
		car.rotation.y += .017
		fleet._time += DT
		fleet._effects.tick(fleet._time, fleet._cars, DRIVER, car.position, wet)


func _skids() -> void:
	var car := fleet._cars[DRIVER]
	var fx := fleet._effects
	_check(not fx._smoke, "Normal cruising should allocate no brake smoke")
	car.skidding = true
	car.position = Vector3.ZERO
	car.speed = 21.
	car.velocity = Vector3.FORWARD*car.speed
	_slide(12,false)
	_check(fx._smoke.visible and fx._smoke.multimesh.visible_instance_count == 11,
			"Only dry, fast slides should create smoke at the rear wheels")
	var last := fx._smoke.last_sample
	var dry: float = fx._marks.back().end.density
	_check(fx._marks[1].start == fx._marks[0].end and fx._marks[1].start.width.length() > .1,
			"Both tyre edges meet exactly on turns")
	_slide(8,true)
	_check(fx._smoke.last_sample == last and fx._marks.back().end.density < .5*dry,
			"Water suppresses fresh smoke and reduces rubber deposit")
	var count := fx._marks.size()
	car.position.y = .4
	_slide(49,false)
	_check(not fx._smoke.visible and fx._marks.size() == count, "No marks or fresh smoke in the air")
	fleet._time += fx.TRACK_LIFE
	_slide(1,false)
	_check(fx._marks.is_empty() and fx._rubber.get_surface_count() == 0, "Retire faded tyre marks")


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
	_skids()
	fleet.silence()
	fleet.queue_free()
	await process_frame
	print("WAKES  |  budget · priority · shelter · teleport · contact · skids · weather  |  errors = ", errors)
	quit(1 if errors else 0)
