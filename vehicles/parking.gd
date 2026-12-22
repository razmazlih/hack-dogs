extends RefCounted
## Save only player-driven cars. Physics may not have synchronized transforms
## yet on load, so resolve car-to-car conflicts against our proposed poses.
const Motorcar = preload("res://vehicles/motorcar.gd")


static func _overlap(a: Motorcar, first: Transform3D, b: Motorcar, second: Transform3D) -> bool:
	var gap := second.origin - first.origin
	if gap.length_squared() > 27.0:
		return false
	for axis: Vector3 in [first.basis.x, first.basis.z, second.basis.x, second.basis.z]:
		var span_a := a.half_size.x * absf(axis.dot(first.basis.x)) + a.half_size.z * absf(axis.dot(first.basis.z))
		var span_b := b.half_size.x * absf(axis.dot(second.basis.x)) + b.half_size.z * absf(axis.dot(second.basis.z))
		if absf(gap.dot(axis)) > span_a + span_b + 0.035:
			return false
	return true


static func _clear(car: Motorcar, pose: Transform3D, ignored: Array[RID]) -> bool:
	var p := pose.origin
	if p.x < Motorcar.MIN_WORLD.x or p.x > Motorcar.MAX_WORLD.x or absf(p.z) > Motorcar.MAX_WORLD.z:
		return false
	var test := PhysicsShapeQueryParameters3D.new()
	test.shape = car.hull.shape
	test.transform = pose * car.hull.transform
	test.collision_mask = 1 | 2
	test.exclude = ignored
	return car.get_world_3d().direct_space_state.intersect_shape(test, 1).is_empty()


static func _vacate(driver: Motorcar, cars: Dictionary, poses: Dictionary, ignored: Array[RID]) -> float:
	for n in range(1, 21):
		var progress := fposmod(driver.progress + n * 8.0, driver.route.length)
		var heading := driver.route.direction(progress)
		var pose := Transform3D(Basis.looking_at(heading), driver.route.sample(progress))
		var free := true
		for other: Motorcar in cars.values():
			if other != driver and _overlap(driver, pose, other, poses.get(other, other.global_transform)):
				free = false
				break
		if free and _clear(driver, pose, ignored):
			poses[driver] = pose
			return progress
	return -1.0


static func _valid(data: Variant) -> bool:
	if not data is Array or data.size() != 3:
		return false
	for value: Variant in data:
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(value):
			return false
	return true


static func _conflict(car: Motorcar, poses: Dictionary, cars: Dictionary) -> bool:
	for other: Motorcar in cars.values():
		if other == car or (other.cruising and not poses.has(other)):
			continue
		if _overlap(car, poses[car], other, poses.get(other, other.global_transform)):
			return true
	return false


static func restore(cars: Dictionary, records: Dictionary) -> void:
	var ignored: Array[RID] = []
	for car: Motorcar in cars.values():
		ignored.append(car.get_rid())
	var poses := {}
	for id: Variant in records:
		if not cars.has(id) or not _valid(records[id]):
			continue
		var data: Array = records[id]
		var car: Motorcar = cars[id]
		var pose := Transform3D(Basis(Vector3.UP, wrapf(data[2], -PI, PI)), Vector3(data[0], 0, data[1]))
		if _clear(car, pose, ignored):
			poses[car] = pose
	# Validate destinations as a group, including two parked cars which
	# exchanged spaces. Rejecting one destination reoccupies its old space.
	var changed := true
	while changed:
		changed = false
		for car: Motorcar in poses.keys():
			if _conflict(car, poses, cars):
				poses.erase(car)
				changed = true
	var parked := poses.keys()
	var moves := {}
	for driver: Motorcar in cars.values():
		if not driver.cruising or poses.has(driver):
			continue
		for car: Motorcar in parked:
			if _overlap(car, poses[car], driver, driver.global_transform):
				var next := _vacate(driver, cars, poses, ignored)
				if next < 0.0:
					return
				moves[driver] = next
				break
	for driver: Motorcar in moves:
		driver.global_transform = poses[driver]
		driver.progress = moves[driver]
	for car: Motorcar in parked:
		car.park_at(poses[car])
