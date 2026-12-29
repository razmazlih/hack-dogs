extends Node3D
## Fleet facade. Controllers and remote commands share the same physical bodies.
const Boarding = preload("res://vehicles/boarding.gd")
const Parking = preload("res://vehicles/parking.gd")
const RoadEffects = preload("res://vehicles/road_effects.gd")
const StreetAudio = preload("res://vehicles/street_audio.gd")
const Cockpit = preload("res://vehicles/cockpit.gd")
const Courier = preload("res://characters/actor.gd")
const Motorcar = preload("res://vehicles/motorcar.gd")
const PortDrone = preload("res://vehicles/port_drone.gd")
const RoadLoop = preload("res://vehicles/road_loop.gd")
const Pursuit = preload("res://vehicles/pursuit.gd")

const PALETTE := ["e44a20", "e7e9e3", "1e536e", "c6ced3", "53615a", "232f40",
		"9b2237", "dbc5a6", "e8b02f", "c9dae1", "f1efef", "156475"]
const MODELS := ["hatch", "suv", "taxi", "coupe", "hatch", "suv", "suv"]
const DISPLAY_NAMES := {"taxi": "מונית", "coupe": "קופה ספורטיבית", "hatch": "רכב עירוני", "suv": "רכב פנאי"}

var devices: Array[Dictionary] = []
## Optional Weather.sheltered callback. It is queried at the trailing axle.
var under_roof: Callable:
	set(check):
		_effects.under_roof = check
	get:
		return _effects.under_roof
var _cars: Dictionary[String, Motorcar] = {}
var _drones: Dictionary[String, PortDrone] = {}
var _reservations: Dictionary[Vector2i, Motorcar] = {}
var _signals: Dictionary[Vector2i, int] = {}
var _pursuit := Pursuit.new()
var _night := false
var _rain := false
var _blackout := false
var _time := 0.0
var _boarding: Boarding
var _occupied := ""
var _hero: Courier
var _cockpit: Cockpit
var _chart_texture: Texture2D
var _chart_metres := .0
var _in_cabin := false
var _rear_view := preload("res://vehicles/rear_view.gd").new()
var _mirror_enabled := true
var _lighting := preload("res://vehicles/road_lighting.gd").new()
var _effects := RoadEffects.new()
var _audio := StreetAudio.new()


func _ready() -> void:
	add_child(_audio)
	add_child(_effects)
	add_child(_lighting)


func build() -> void:
	if not devices.is_empty():
		return
	# Shared finishes persist if the screen is reloaded in the same process.
	Motorcar.FleetArt.set_probes(_night,false)
	Motorcar.FleetArt.wet_finish(_rain)
	_park("coupe", 0, -72.0, 23.0, PI)
	_park("hatch", 1, -72.0, -39.0, PI)
	_park("suv", 4, 4.03, -22.0, 0.0)
	_park("hatch", 6, -28.0, 70.03, -PI * 0.5)
	_park("coupe", 2, 72.03, 108.0, 0.0)
	_park("suv", 3, 98.0, -70.03, PI * 0.5)
	_drone(Vector3(-84.8, 5.5, 16.0), Color("f6a019"))
	_drone(Vector3(-66, 6.3, -51), Color("d3ece9"))
	_drone(Vector3(14, 7.1, 64), Color("e95325"))
	_drone(Vector3(81, 7.5, -64), Color("d4dadd"))
	_drone(Vector3(135, 9.0, 94), Color("d3fc48"))
	# Overlapping loops serve different neighbourhoods and share junctions.
	_line(RoadLoop.new(-68, -132, 136, 132, true), 5, 0.12)
	_line(RoadLoop.new(-68, -66, 68, 66, false), 5, 0.43)
	_line(RoadLoop.new(-68, 0, 0, 132, true), 3, 0.78)
	_line(RoadLoop.new(0, -132, 136, 0, false), 4, 0.35)
	_line(RoadLoop.new(68, 0, 136, 132, true), 3, 0.53)
	# Append after the original routes so save IDs stay stable. The two
	# loops through the shops run in opposite directions on the main street.
	_park("hatch", 9, -47.8, -4.10, PI * 0.5)
	_park("suv", 3, -41.4, -4.09, PI * 0.5)
	_park("hatch", 7, -21.8, 4.08, -PI * 0.5)
	_park("coupe", 6, 22.5, -4.06, PI * 0.5)
	_park("suv", 5, 46.0, 4.10, -PI * 0.5)
	_park("hatch", 1, 90.3, -4.13, PI * 0.5)
	_park("hatch", 2, -63.87, 44.5, 0.0)
	_park("suv", 7, -45.5, -70.07, PI * 0.5)
	_park("hatch", 9, 131.86, 89.5, PI)
	_line(RoadLoop.new(-68, 0, 136, 66, true), 4, 0.13)
	_line(RoadLoop.new(-68, -66, 136, 0, true), 3, 0.75)


func _zone(p: Vector3) -> String:
	if p.x < -74.0:
		return "שוק המפרץ" if absf(p.z) < 67.0 else "טיילת הדקלים"
	if p.z < -60.0:
		return "המרינה"
	if p.z > 60.0:
		return "רובע המלאכה"
	return "מרכז העסקים" if p.x > 65.0 else "לב העיר"


func _register_car(model: String, paint: int, route: RoadLoop, metres: float, origin: Vector3, yaw: float) -> void:
	var serial := _cars.size()
	var id := "car_%02d" % serial
	var car := Motorcar.new()
	car.name = id
	add_child(car)
	car.position = origin
	car.rotation.y = yaw
	car.setup(model, Color(PALETTE[paint]), serial + 12, route, metres)
	_cars[id] = car
	devices.append({"id": id, "kind": "car", "node": car, "name": DISPLAY_NAMES[model],
		"zone": _zone(car.position), "offset": 0.88 if model == "coupe" else 1.04})


func _park(model: String, paint: int, x: float, z: float, yaw: float) -> void:
	_register_car(model, paint, null, 0.0, Vector3(x, 0, z), yaw)


func _line(route: RoadLoop, count: int, phase: float) -> void:
	for n in count:
		var metres := route.length * (n + phase) / count
		for _attempt in 18:
			var point := route.sample(metres)
			var free := true
			for other: Motorcar in _cars.values():
				if other.position.distance_squared_to(point) < 47.0:
					free = false
					break
			if free:
				break
			metres = fposmod(metres + 9.0, route.length)
		var index := _cars.size()
		_register_car(MODELS[index % MODELS.size()], (index * 5 + 4) % PALETTE.size(),
			route, metres, Vector3.ZERO, 0.0)


func _drone(origin: Vector3, paint: Color) -> void:
	var index := _drones.size()
	var id := "drone_%02d" % index
	var drone := PortDrone.new()
	drone.name = id
	add_child(drone)
	drone.setup(origin, paint, index)
	_drones[id] = drone
	devices.append({"id": id, "kind": "drone", "node": drone, "name": "רחפן נמל",
		"zone": _zone(origin), "offset": 0.0})


func tick(delta: float, target: Vector3, controlled: String, move: Vector2, vertical: float, boost: bool) -> void:
	if delta <= 0.0:
		return
	_time += delta
	var lights := _night or _blackout
	var low_beams := lights or _rain
	var camera := get_viewport().get_camera_3d()
	var eye := camera.global_position if camera else target
	_reservations.clear()
	for id in _cars:
		_cars[id].request_entry(_signals, _reservations, _blackout, id == controlled)
	for id in _cars:
		var car := _cars[id]
		var piloted := id == controlled
		var near := piloted or eye.distance_squared_to(car.global_position) < 32.0 * 32.0
		var skidding := car.skidding
		car.advance(delta, _time, _reservations, near, low_beams, piloted, move, boost)
		if car.skidding and not skidding:
			_audio.play(car, StreetAudio.BRAKES)
	if _cars.has(_occupied):
		_steer_driver(delta, _cars[_occupied])
	for id in _drones:
		_drones[id].advance(delta, _time, target, id == controlled, move, vertical, boost, lights)
	_pursuit.tick(delta, _time, target, low_beams)
	_lighting.tick(_cars, _pursuit.cruiser, controlled, eye, _rain, lights)
	_effects.tick(_time, _cars, controlled, eye, _rain, _night, _pursuit.cruiser)
	_audio.tick(delta, _cars, controlled, eye)


func silence() -> void:
	_audio.silence()
	_rear_view.close()


func remember() -> Dictionary:
	var records := {}
	for id in _cars:
		var car := _cars[id]
		if car.player_car and not car.cruising:
			records[id] = [car.global_position.x, car.global_position.z, car.global_rotation.y]
	return records


func restore(parked: Dictionary) -> void:
	set_occupied("")
	Parking.restore(_cars, parked)


func apply_device(id: String, mode: int) -> void:
	var action := clampi(mode, 0, 3)
	if _cars.has(id):
		_cars[id].mode = action
		if action != 2:
			_cars[id].turbo = 0.0
	if _drones.has(id):
		_drones[id].issue_command(action)


func horn(id: String) -> void:
	if not _cars.has(id):
		return
	_cars[id].horn_elapsed = 0.0
	_audio.play(_cars[id], StreetAudio.HORN)


func boost_car(id: String) -> void:
	if _cars.has(id):
		_cars[id].launch()
		_audio.play(_cars[id], StreetAudio.BURST)


func boost_remaining(id: String) -> float:
	return _cars[id].turbo if _cars.has(id) else 0.0


func pursuit_positions() -> Array[Vector3]:
	var positions: Array[Vector3] = []
	if is_chasing():
		positions.append(_pursuit.cruiser.global_position)
		positions.append(_pursuit.scout.global_position)
	return positions


func disrupt_pursuit(duration: float) -> void:
	_pursuit.disrupt(duration)


func disruption_remaining() -> float:
	return _pursuit.disrupted


func set_signal(crossing: Vector3, mode: int) -> void:
	_signals[Vector2i(roundi(crossing.x), roundi(crossing.z))] = mode


func set_chase(on: bool, pos: Vector3) -> void:
	_pursuit.stop()
	if on:
		_pursuit.start(self, pos)


func is_chasing() -> bool:
	return _pursuit.cruiser != null


func closest_pursuer(pos: Vector3) -> float:
	return _pursuit.nearest(pos)


func set_blackout(on: bool) -> void:
	_blackout = on


func set_rain(on: bool) -> void:
	if _rain and not on:
		_effects.clear_water()
	_rain = on
	Motorcar.FleetArt.wet_finish(on)


func set_night(on: bool, midday := false) -> void:
	_night = on
	Motorcar.FleetArt.set_probes(on,midday)


func speed_of(id: String) -> float:
	if _cars.has(id):
		return absf(_cars[id].speed)
	if _drones.has(id):
		return _drones[id].velocity.length()
	return 0.0


func set_chart(texture: Texture2D, metres: float) -> void:
	# Keep a reference to the city's existing chart until the first boarding.
	_chart_texture = texture
	_chart_metres = metres
	if _cockpit:
		_cockpit.set_chart(texture, metres)


func set_occupied(id: String) -> void:
	if _occupied == id:
		return
	end_boarding()
	if _cars.has(_occupied):
		_cars[_occupied].set_seated(false)
		_cars[_occupied].art.interior.show()
		_cars[_occupied].art.cabin_view(false)
		_rear_view.stop()
		_cockpit.hide()
		_cockpit.reparent(self, false)
		_hero.hide()
		_hero.reparent(self, false)
	_occupied = id
	if _cars.has(id):
		# The courier and detailed dashboard follow only the occupied car.
		if not _hero:
			_hero = Courier.new()
			add_child(_hero)
			_hero.setup(-1)
			_cockpit = Cockpit.new()
			add_child(_cockpit)
			_cockpit.set_chart(_chart_texture, _chart_metres)
		_cars[id].set_seated(true)
		_cars[id].art.seat_hero(_hero)
		_cars[id].art.interior.hide()
		_cars[id].art.cabin_view(_in_cabin)
		_cockpit.install(_cars[id].art)
		_steer_driver(0.0, _cars[id])


func _steer_driver(delta: float, car: Motorcar) -> void:
	var angle := car._steer * 1.74
	if not _boarding:
		_hero.drive(delta, angle)
	_cockpit.apply(angle, car.speed, delta, _in_cabin)
	if _in_cabin and _mirror_enabled:
		var sky_state := int(_rain) + 2*int(Motorcar.FleetArt._phase)
		_rear_view.refresh(delta,self,car.art.shell,_cockpit._mirror,sky_state)


func boarding_spot(id: String) -> Vector3:
	return Boarding.spot(_cars[id]) if _cars.has(id) else Vector3.ZERO


func begin_boarding(id: String, entering: bool, feet: Vector3, yaw: float) -> bool:
	if _boarding or _in_cabin or id != _occupied or not _cars.has(id):
		return false
	if not Boarding.clear(_cars[id]):
		return false
	_boarding = Boarding.new()
	_boarding.start(_cars[id], _hero, _cockpit, entering, feet, yaw)
	return true


func pose_boarding(t: float) -> void:
	if _boarding:
		_boarding.pose(t)


func end_boarding() -> void:
	if _boarding:
		_boarding.finish()
		_boarding = null
		_steer_driver(.0, _cars[_occupied])


func cabin_transform(id: String, look: Vector2 = Vector2.ZERO) -> Transform3D:
	if _cars.has(id):
		return Cockpit.viewpoint(_cars[id].art, look)
	return Transform3D.IDENTITY


func cabin_view(on: bool) -> void:
	_in_cabin = on
	if not on: _rear_view.stop()
	if _cars.has(_occupied):
		_cars[_occupied].art.cabin_view(on)


func set_live_mirror(enabled: bool) -> void:
	_mirror_enabled = enabled
	if not enabled: _rear_view.stop()


func _exit_tree() -> void:
	_rear_view.close()
