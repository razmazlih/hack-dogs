extends Node3D
## Ribbons are laid down in world space from the actual lamps and wheel hubs.
## Reusing two dynamic meshes keeps the node count independent of trail length.
const Motorcar = preload("res://vehicles/motorcar.gd")
const TireWake = preload("res://vehicles/tire_wake.gd")
const SPRAY_LIMIT := 6
const AFTERGLOW := .065
const TRACK_LIFE := 5.8
const MAX_MARKS := 116
const GRAIN := preload("res://art/vehicles/finish.res")

class Stamp:
	var left: Vector3
	var right: Vector3
	var time: float
	var width := Vector3.ZERO
	var density := .0

	func _init(a: Vector3, b: Vector3, at: float) -> void:
		left = a
		right = b
		time = at

class Segment:
	var start: Stamp
	var end: Stamp

	func _init(a: Stamp, b: Stamp) -> void:
		start = a
		end = b

var under_roof: Callable
var _spray: Array[TireWake] = []
var _near: Array[Motorcar] = []
var _scores := PackedFloat32Array()
var _water := ShaderMaterial.new()
var _pattern: ArrayMesh
var _smoke: TireWake
var _plume: ShaderMaterial
var _light := ImmediateMesh.new()
var _rubber := ImmediateMesh.new()
var _glow := ShaderMaterial.new()
var _soot := ShaderMaterial.new()
var _tails: Array[Segment] = []
var _marks: Array[Segment] = []
var _last: Dictionary[Motorcar, Stamp] = {}
var _skid: Stamp
var _skidding: Motorcar
var _next_marks := 0.0


func _ready() -> void:
	_glow.shader = preload("res://vehicles/afterglow.gdshader")
	_soot.shader = preload("res://vehicles/tire_scuff.gdshader")
	_soot.set_shader_parameter("grain", GRAIN)
	for mesh: ImmediateMesh in [_light, _rubber]:
		var emitter := MeshInstance3D.new()
		emitter.mesh = mesh
		emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		emitter.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(emitter)


func _tails_for(car: Motorcar, time: float) -> void:
	var point := car.art.tail
	var sample := Stamp.new(car.art.shell.to_global(Vector3(-point.x, point.y, point.z)),
			car.art.shell.to_global(point), time)
	sample.density = .58 if car.art.tail_wash > .0 else .14
	if _last.has(car):
		var prev := _last[car]
		if time - prev.time < 0.012:
			return
		if prev.left.distance_squared_to(sample.left) < 10.0:
			_tails.append(Segment.new(prev, sample))
	_last[car] = sample


func _wheels_for(car: Motorcar, time: float, wet: bool) -> void:
	var left := car.art.wheels[2].global_position
	var right := car.art.wheels[3].global_position
	left.y = 0.021
	right.y = 0.021
	var distance := left.distance_squared_to(_skid.left) if _skidding == car else INF
	if distance < .05:
		return
	var hub := Stamp.new(left, right, time)
	var across := left.direction_to(right)
	hub.width = across * (car.art.radius*.34)
	if distance < 10. and time-_skid.time < .15:
		var slip := smoothstep(.2, 7.6, absf(across.dot(car.velocity)))
		hub.density = (.25+.36*smoothstep(4.,18.,absf(car.speed))+.12*slip)*(.27 if wet else 1.)
		_marks.append(Segment.new(_skid, hub))
		_next_marks = 0.0
	_skid = hub
	_skidding = car


func _strip(mesh: ImmediateMesh, a: Vector3, b: Vector3, wa: Vector3, wb: Vector3,
		strength_a: float, strength_b: float, streak := false) -> void:
	# UV across and along the strip. Both edges reuse the previous width
	# and opacity even as the rear axle swings around during a slide.
	var from := Color(float(streak),.0,.0,strength_a)
	var to := Color(float(streak),.0,.0,strength_b)
	if mesh == _light:
		mesh.surface_set_normal(a.direction_to(b))
	mesh.surface_set_color(from)
	mesh.surface_set_uv(Vector2.ZERO)
	mesh.surface_add_vertex(a-wa)
	mesh.surface_set_uv(Vector2.RIGHT)
	mesh.surface_add_vertex(a+wa)
	mesh.surface_set_color(to)
	mesh.surface_set_uv(Vector2.ONE)
	mesh.surface_add_vertex(b+wb)
	mesh.surface_set_color(from)
	mesh.surface_set_uv(Vector2.ZERO)
	mesh.surface_add_vertex(a-wa)
	mesh.surface_set_color(to)
	mesh.surface_set_uv(Vector2.ONE)
	mesh.surface_add_vertex(b+wb)
	mesh.surface_set_uv(Vector2.DOWN)
	mesh.surface_add_vertex(b-wb)


func _draw_marks(time: float) -> void:
	while not _marks.is_empty() and (_marks.size() > MAX_MARKS or time - _marks[0].end.time > TRACK_LIFE):
		_marks.pop_front()
	_rubber.clear_surfaces()
	if _marks.is_empty():
		return
	_rubber.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _soot)
	for mark in _marks:
		var a := mark.start
		var b := mark.end
		var start := a.density * (1.0 - smoothstep(1.5, TRACK_LIFE, time - a.time))
		var end := b.density * (1.0 - smoothstep(1.5, TRACK_LIFE, time - b.time))
		_strip(_rubber, a.left, b.left, a.width, b.width, start, end)
		_strip(_rubber, a.right, b.right, a.width, b.width, start, end)
	_rubber.surface_end()


func _draw_glow(time: float, piloted: Motorcar) -> void:
	while not _tails.is_empty() and time - _tails[0].end.time > AFTERGLOW:
		_tails.pop_front()
	_light.clear_surfaces()
	if _tails.is_empty():
		return
	_light.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _glow)
	for stroke in _tails:
		var start := 1.-smoothstep(.0, AFTERGLOW, time-stroke.start.time)
		var end := 1.-smoothstep(.0, AFTERGLOW, time-stroke.end.time)
		var wa := Vector3.UP * (.046+.050*start)
		var wb := Vector3.UP * (.046+.050*end)
		start *= stroke.start.density
		end *= stroke.end.density
		_strip(_light, stroke.start.left, stroke.end.left, wa, wb, start, end)
		_strip(_light, stroke.start.right, stroke.end.right, wa, wb, start, end)
	if piloted and piloted.turbo > 0.0 and piloted.speed > 16.0:
		_speed_lines(piloted, time)
	_light.surface_end()


func _speed_lines(car: Motorcar, time: float) -> void:
	var intensity := smoothstep(16.0, 37.0, car.speed)
	var pose := car.global_transform
	for n in 16:
		var phase := fposmod(time * (2.65 + n * 0.059) + n * 0.618, 1.0)
		var side := 1.0 if n % 2 else -1.0
		var x := (2.35 + fposmod(n * 2.91, 2.65)) * side
		var y := 0.29 + fposmod(n * 1.274, 2.76)
		var a := pose * Vector3(x, y, lerpf(-16.0, 4.0, phase))
		var alpha := intensity * sin(phase * PI)
		_strip(_light, a, a + pose.basis.z * (1.2 + 2.2 * alpha),
			Vector3.UP*.029, Vector3.UP*.012, alpha, alpha, true)


func _update_smoke(car: Motorcar, time: float, night: bool) -> void:
	# One short wake at the driven rear axle. Its brightness and drift are
	# derived from measured ground travel, including sideways motion.
	if car and car.speed > 9.:
		if not _smoke:
			_plume = ShaderMaterial.new()
			_plume.shader = preload("res://vehicles/tire_smoke.gdshader")
			_plume.set_shader_parameter("grain", GRAIN)
			_smoke = TireWake.new()
			add_child(_smoke)
			_smoke.setup(TireWake.pattern(_plume, [0,1,2]))
		_smoke.sample(car, time)
	elif not _smoke or not _smoke.car:
		return
	elif time - _smoke.last_sample > TireWake.FADE:
		_smoke.stop()
		return
	_plume.set_shader_parameter("clock", fposmod(time, TireWake.CLOCK_PERIOD))
	_plume.set_shader_parameter("night", night)


func clear_water() -> void:
	for mist in _spray:
		mist.stop()


func _sheltered(car: Motorcar) -> bool:
	if not under_roof.is_valid():
		return false
	var trailing := car.art.wheels[1 if car.speed < .0 else 3].position.z
	return under_roof.call(car.global_position + car.global_basis.z * trailing)


func _candidate(car: Motorcar, eye: Vector3, priority: bool) -> void:
	# The wheel hubs on this flat street grid are one radius above y=0.
	if absf(car.global_position.y) > .055 or car.velocity.length_squared() < 6.25:
		return
	var distance := eye.distance_squared_to(car.global_position)
	if distance > 32. * 32. or _sheltered(car):
		return
	# Prefer the driver, then nearby existing streams to avoid swapping at ties.
	var score := -1. if priority else distance
	for mist in _spray:
		if mist.car == car:
			score *= .80
			break
	var i := _scores.bsearch(score)
	if i >= SPRAY_LIMIT:
		return
	_scores.insert(i, score)
	_near.insert(i, car)
	if _near.size() > SPRAY_LIMIT:
		_near.pop_back()
		_scores.resize(SPRAY_LIMIT)


func _update_water(time: float, night: bool) -> void:
	if not _pattern:
		if _near.is_empty():
			return
		_water.shader = preload("res://vehicles/tire_spray.gdshader")
		_water.set_shader_parameter("grain", GRAIN)
		_pattern = TireWake.pattern(_water)
	_water.set_shader_parameter("clock", fposmod(time, TireWake.CLOCK_PERIOD))
	_water.set_shader_parameter("night", night)
	var free_pool: Array[TireWake] = []
	for mist in _spray:
		if is_instance_valid(mist.car) and _near.has(mist.car):
			mist.sample(mist.car, time)
			_near.erase(mist.car)
		else:
			if (mist.car or mist.visible) and time - mist.last_sample > TireWake.FADE:
				mist.stop()
			if mist.visible:
				free_pool.push_front(mist)
			else:
				free_pool.append(mist)
	for car in _near:
		var mist: TireWake
		if free_pool.is_empty() or (free_pool.back().visible and _spray.size() < SPRAY_LIMIT):
			mist = TireWake.new()
			add_child(mist)
			mist.setup(_pattern)
			_spray.append(mist)
		else:
			mist = free_pool.pop_back()
		mist.sample(car, time)


func tick(time: float, cars: Dictionary, controlled: String, eye: Vector3, rain: bool,
		night := false, cruiser: Motorcar = null) -> void:
	_near.clear()
	_scores.clear()
	var piloted: Motorcar = cars.get(controlled)
	for id in cars:
		var car: Motorcar = cars[id]
		if rain:
			_candidate(car, eye, car == piloted)
		if car.turbo > 0.0 and car.speed > 13.0:
			_tails_for(car, time)
		elif _last.has(car):
			_last.erase(car)
	if rain:
		if cruiser:
			_candidate(cruiser, eye, false)
		_update_water(time, night)
	var sliding: Motorcar
	if piloted and piloted.skidding and absf(piloted.global_position.y) < .055:
		var wet := rain and not _sheltered(piloted)
		_wheels_for(piloted, time, wet)
		if not wet:
			sliding = piloted
	else:
		if _skid:
			_skid.density = .0
		_skidding = null
		_skid = null
	_update_smoke(sliding, time, night)
	if not _marks.is_empty() and _next_marks < time:
		_next_marks = time + 0.085
		_draw_marks(time)
	if not _tails.is_empty():
		_draw_glow(time, piloted)
