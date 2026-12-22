extends RefCounted
## Lane centreline sampled in metres. Distances are advanced by actual travel,
## so braking or a closed barrier never pulls a car along a scripted animation.

const LANE := 1.83
const TURN_START := 7.2
# Painted lines sit 9.28 m out. Keep a half-car and a margin before each line.
const STOP_DISTANCE := 11.98
const RELEASE_DISTANCE := STOP_DISTANCE + 9.0

var length := 0.0
var _points := PackedVector3Array()
var _offsets := PackedFloat32Array()
var _stops := PackedFloat32Array()
var _lights: Array[Vector2i] = []
var _axis := PackedInt32Array()
var _turn := PackedInt32Array()
var _direction := PackedInt32Array()


func _init(left: int, top: int, right: int, bottom: int, clockwise: bool) -> void:
	var junctions := PackedVector3Array()
	for x in range(left, right, 68):
		junctions.append(Vector3(x, 0, top))
	for z in range(top, bottom, 66):
		junctions.append(Vector3(right, 0, z))
	for x in range(right, left, -68):
		junctions.append(Vector3(x, 0, bottom))
	for z in range(bottom, top, -66):
		junctions.append(Vector3(left, 0, z))
	if not clockwise:
		junctions.reverse()
	for i in junctions.size():
		var center := junctions[i]
		var incoming := junctions[i - 1].direction_to(center)
		var outgoing := center.direction_to(junctions[(i + 1) % junctions.size()])
		var bend := not incoming.is_equal_approx(outgoing)
		var a := center + incoming.cross(Vector3.UP) * LANE - incoming * TURN_START
		_append(a)
		_stops.append(length + TURN_START - STOP_DISTANCE)
		_lights.append(Vector2i(roundi(center.x), roundi(center.z)))
		_axis.append(0 if absf(incoming.x) > 0.5 else 1)
		_turn.append(-roundi(incoming.cross(outgoing).y))
		_direction.append(roundi(incoming.x + 2.0 * incoming.z))
		if bend:
			var b := center + outgoing.cross(Vector3.UP) * LANE + outgoing * TURN_START
			var control := center + (incoming + outgoing).cross(Vector3.UP) * LANE
			for p in range(1, 17):
				var t := p / 16.0
				_append(a.lerp(control, t).lerp(control.lerp(b, t), t))
	_append(_points[0])


func _append(point: Vector3) -> void:
	if not _points.is_empty():
		length += _points[-1].distance_to(point)
	_points.append(point)
	_offsets.append(length)


func sample(metres: float) -> Vector3:
	var t := fposmod(metres, length)
	var i := clampi(_offsets.bsearch(t), 1, _offsets.size() - 1)
	return _points[i - 1].lerp(_points[i], inverse_lerp(_offsets[i - 1], _offsets[i], t))


## A remote driver may hand back a car that has travelled along its lane.
## Reject off-road and wrong-way positions instead of snapping to a road.
func rejoin(point: Vector3, heading: Vector3) -> float:
	var best := 1.25 * 1.25
	var along := -1.0
	for i in range(1, _points.size()):
		var a := _points[i - 1]
		var b := _points[i]
		if a.direction_to(b).dot(heading) < 0.94:
			continue
		var closest := Geometry3D.get_closest_point_to_segment(point, a, b)
		var squared := closest.distance_squared_to(point)
		if squared < best:
			best = squared
			along = _offsets[i - 1] + a.distance_to(closest)
	return along


func direction(metres: float) -> Vector3:
	return sample(metres - 0.75).direction_to(sample(metres + 0.75))


## A crossing is reserved by the nearest eligible car, until its back axle
## clears it. This prevents opposite left turns blocking each other forever.
func approach(metres: float) -> int:
	var i := _stops.bsearch(metres - RELEASE_DISTANCE)
	return i % _stops.size()


func remaining(metres: float, i: int) -> float:
	return fposmod(_stops[i] - metres + RELEASE_DISTANCE, length) - RELEASE_DISTANCE


func crossing(i: int) -> Vector2i:
	return _lights[i]


func may_enter(i: int, signals: Dictionary, blackout: bool) -> bool:
	var mode: int = signals.get(_lights[i], -1)
	return blackout or mode == -1 or mode == 3 or mode == _axis[i]


## Opposing through lanes can clear together. A left turn still reserves
## the full junction, and crossing traffic never shares that reservation.
func compatible(i: int, other: RefCounted, j: int) -> bool:
	return _direction[i] == -other._direction[j] and _turn[i] >= 0 and other._turn[j] >= 0


func indicator(i: int, distance: float) -> int:
	return _turn[i] if distance < 20.0 and distance > -17.5 else 0


func speed_limit(i: int, distance: float, cruise: float, priority: bool) -> float:
	if not priority and distance >= -1.3:
		return minf(cruise, sqrt(maxf(0.0, distance * 10.5)))
	if _turn[i] != 0:
		return minf(cruise, 6.4 + maxf(0.0, distance * 0.28))
	return cruise
