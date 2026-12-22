extends RefCounted
## Patrol navigation uses ordinary street centres when there isn't a visible
## line through to a target. Failed approaches are temporarily penalised.
const Motorcar = preload("res://vehicles/motorcar.gd")
const PortDrone = preload("res://vehicles/port_drone.gd")
const XS := [-68, 0, 68, 136]
const ZS := [-132, -66, 0, 66, 132]

var cruiser: Motorcar
var scout: PortDrone
var disrupted := 0.0
var _roads := AStar3D.new()
var _path := PackedVector3Array()
var _refresh := 0.0
var _backing := 0.0
var _detour := 0.0
var _avoided := -1


func _init() -> void:
	for z in ZS:
		for x in XS:
			var origin := Vector3(x, 0, z)
			if x != XS[-1]:
				_road(origin, Vector3.RIGHT * 68)
			if z != ZS[-1]:
				_road(origin, Vector3.BACK * 66)


func _road(start: Vector3, length: Vector3) -> void:
	var previous := -1
	for n in range(13):
		var point := start + length * (n / 12.0)
		var id := _roads.get_closest_point(point)
		if id == -1 or _roads.get_point_position(id).distance_squared_to(point) > 0.01:
			id = _roads.get_available_point_id()
			_roads.add_point(id, point)
		if previous != -1:
			_roads.connect_points(previous, id)
		previous = id


func _clear(a: Vector3, b: Vector3) -> bool:
	var space := cruiser.get_world_3d().direct_space_state
	for offset: float in [-0.94, 0.0, 0.94]:
		var lift := Vector3.UP * 0.78 + a.direction_to(b).cross(Vector3.UP) * offset
		var ray := PhysicsRayQueryParameters3D.create(a + lift, b + lift, 1)
		if not space.intersect_ray(ray).is_empty():
			return false
	return true


func start(parent: Node3D, target: Vector3) -> void:
	cruiser = Motorcar.new()
	parent.add_child(cruiser)
	cruiser.setup("patrol", Color("edf2fa"), 97, null, 0.0)
	var ground := Vector3(target.x, 0, target.z)
	var nearest := _roads.get_closest_point(ground)
	var score := INF
	for node in _roads.get_point_ids():
		var point := _roads.get_point_position(node)
		var distance := point.distance_to(ground)
		if distance < 18.0:
			continue
		var cost := absf(distance - 29.0)
		if cost >= score:
			continue
		var approach := _roads.get_point_path(node, nearest)
		var direction := point.direction_to(approach[1] if approach.size() > 1 else ground)
		var pose := Transform3D(Basis.looking_at(direction), point)
		if cruiser.test_move(pose, direction * 4.5, null, 0.1, true):
			continue
		score = cost
		cruiser.global_transform = pose
	if is_inf(score):
		cruiser.global_position = Vector3(-68, 0, -99)
	scout = PortDrone.new()
	parent.add_child(scout)
	var start_position := ground.lerp(cruiser.global_position, 0.58) + Vector3.UP * 12.0
	scout.setup(start_position, Color("236bde"), 3, true)
	# If the target is under a roof, launch from the clear road instead.
	if scout.test_move(scout.global_transform, Vector3.DOWN, null, 0.06, true):
		scout.global_position = cruiser.global_position + Vector3.UP * 9.0
	_refresh = 0.0
	_backing = 0.0


func disrupt(duration: float) -> void:
	if not cruiser or duration <= 0.0:
		return
	disrupted = maxf(disrupted, duration)
	_refresh = 0.0
	_backing = 0.0
	_reset_detour()


func stop() -> void:
	disrupted = 0.0
	if cruiser:
		for body: CharacterBody3D in [cruiser, scout]:
			body.collision_layer = 0
			body.collision_mask = 0
			body.hide()
			body.queue_free()
		cruiser = null
		scout = null
	_reset_detour()


func _reset_detour() -> void:
	if _avoided >= 0:
		_roads.set_point_weight_scale(_avoided, 1.0)
		_avoided = -1
	_detour = 0.0


func _steer_toward(target: Vector3, delta: float) -> Vector3:
	var origin := cruiser.global_position
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 0.27
		if origin.distance_squared_to(target) < 2809.0 and _clear(origin, target):
			_path = PackedVector3Array([target])
		else:
			var a := _roads.get_closest_point(origin)
			var b := _roads.get_closest_point(target)
			_path = _roads.get_point_path(a, b)
			if not _path.is_empty() and _clear(_path[-1], target):
				_path.append(target)
	var lookahead := 5.5 + absf(cruiser.speed) * 0.18
	for point in _path:
		if origin.distance_to(point) > lookahead:
			return point
	return target if _path.is_empty() else _path[-1]


func tick(delta: float, time: float, target: Vector3, night: bool) -> void:
	if not cruiser:
		return
	cruiser.scrambled = disrupted > 0.0
	scout.scrambled = cruiser.scrambled
	if disrupted > 0.0:
		disrupted = maxf(0.0, disrupted - delta)
		cruiser.mode = 1
		cruiser.advance(delta, time, {}, false, night, false, Vector2.ZERO, false)
		cruiser.jammed = 0.0
		scout.advance(delta, time, target, false, Vector2.ZERO, 0.0, false, night)
		return
	cruiser.mode = 0
	var goal := Vector3(target.x, 0.0, target.z)
	var distance := cruiser.global_position.distance_to(goal)
	_detour -= delta
	if _detour <= 0.0:
		_reset_detour()
	if cruiser.jammed > 1.2 and distance > 7.5 and _backing <= 0.0:
		_reset_detour()
		_avoided = _roads.get_closest_point(cruiser.global_position - cruiser.basis.z * 7.0)
		_roads.set_point_weight_scale(_avoided, 65.0)
		_detour = 9.0
		_backing = 1.24
		_refresh = 0.0
		cruiser.jammed = 0.0
	_backing -= delta
	var aim := _steer_toward(goal, delta)
	cruiser.pursue(delta, time, aim, distance, _backing > 0.0, night)
	scout.advance(delta, time, target, false, Vector2.ZERO, 0.0, false, night)


func nearest(point: Vector3) -> float:
	if not cruiser:
		return INF
	return minf(cruiser.global_position.distance_to(point), scout.global_position.distance_to(point))
