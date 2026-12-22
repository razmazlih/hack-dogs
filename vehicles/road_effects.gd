extends Node3D
## Ribbons are laid down in world space from the actual lamps and wheel hubs.
## Reusing two dynamic meshes keeps the node count independent of trail length.
const Motorcar = preload("res://vehicles/motorcar.gd")
const AFTERGLOW := 0.245
const TRACK_LIFE := 5.8
const MAX_MARKS := 116

class Stamp:
	var left: Vector3
	var right: Vector3
	var time: float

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

var _spray: Array[MultiMeshInstance3D] = []
var _drops: MultiMesh
var _light := ImmediateMesh.new()
var _rubber := ImmediateMesh.new()
var _glow: StandardMaterial3D
var _soot: StandardMaterial3D
var _tails: Array[Segment] = []
var _marks: Array[Segment] = []
var _last: Dictionary[Motorcar, Stamp] = {}
var _skid: Stamp
var _skidding: Motorcar
var _next_marks := 0.0


func _ready() -> void:
	_glow = _material(true)
	_soot = _material(false)
	for mesh: ImmediateMesh in [_light, _rubber]:
		var emitter := MeshInstance3D.new()
		emitter.mesh = mesh
		emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(emitter)


func _material(additive: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return material


func _tails_for(car: Motorcar, time: float) -> void:
	var point := car.art.tail
	var sample := Stamp.new(car.art.shell.to_global(Vector3(-point.x, point.y, point.z)),
			car.art.shell.to_global(point), time)
	if _last.has(car):
		var prev := _last[car]
		if time - prev.time < 0.012:
			return
		if prev.left.distance_squared_to(sample.left) < 10.0:
			_tails.append(Segment.new(prev, sample))
	_last[car] = sample


func _wheels_for(car: Motorcar, time: float) -> void:
	var left := car.art.wheels[2].global_position
	var right := car.art.wheels[3].global_position
	left.y = 0.021
	right.y = 0.021
	if _skid and _skidding == car:
		var distance := left.distance_squared_to(_skid.left)
		if distance < 0.05:
			return
		var hub := Stamp.new(left, right, time)
		if distance < 10.0:
			_marks.append(Segment.new(_skid, hub))
			_next_marks = 0.0
		_skid = hub
	else:
		_skid = Stamp.new(left, right, time)
	_skidding = car


func _strip(mesh: ImmediateMesh, a: Vector3, b: Vector3, width: Vector3, color: Color) -> void:
	mesh.surface_set_color(color)
	mesh.surface_add_vertex(a - width)
	mesh.surface_add_vertex(a + width)
	mesh.surface_add_vertex(b + width)
	mesh.surface_add_vertex(a - width)
	mesh.surface_add_vertex(b + width)
	mesh.surface_add_vertex(b - width)


func _draw_marks(time: float) -> void:
	while not _marks.is_empty() and (_marks.size() > MAX_MARKS or time - _marks[0].end.time > TRACK_LIFE):
		_marks.pop_front()
	_rubber.clear_surfaces()
	if _marks.is_empty():
		return
	_rubber.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _soot)
	for mark in _marks:
		var opacity := 0.57 * (1.0 - smoothstep(1.5, TRACK_LIFE, time - mark.end.time))
		var tint := Color(0.027, 0.022, 0.022, opacity)
		var width := mark.end.left.direction_to(mark.end.right) * 0.081
		_strip(_rubber, mark.start.left, mark.end.left, width, tint)
		_strip(_rubber, mark.start.right, mark.end.right, width, tint)
	_rubber.surface_end()


func _draw_glow(time: float, piloted: Motorcar) -> void:
	while not _tails.is_empty() and time - _tails[0].end.time > AFTERGLOW:
		_tails.pop_front()
	_light.clear_surfaces()
	if _tails.is_empty():
		return
	_light.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _glow)
	for stroke in _tails:
		var fraction := 1.0 - (time - stroke.end.time) / AFTERGLOW
		var core := Color(1.0, 0.22, 0.055, 0.84 * fraction)
		var bloom := Color(1.0, 0.014, 0.062, 0.31 * fraction * fraction)
		var radius := Vector3.UP * fraction
		_strip(_light, stroke.start.left, stroke.end.left, radius * 0.027, core)
		_strip(_light, stroke.start.right, stroke.end.right, radius * 0.027, core)
		_strip(_light, stroke.start.left, stroke.end.left, radius * 0.113, bloom)
		_strip(_light, stroke.start.right, stroke.end.right, radius * 0.113, bloom)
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
			Vector3.UP * 0.018, Color(0.49, 0.89, 1.0, 0.48 * alpha))



## Six draw calls at most. The GPU moves the droplets, even while steering.
func _spray_emitter() -> MultiMeshInstance3D:
	if not _drops:
		var quad := QuadMesh.new()
		var shader := ShaderMaterial.new()
		shader.shader = preload("res://vehicles/tire_spray.gdshader")
		quad.material = shader
		_drops = MultiMesh.new()
		_drops.transform_format = MultiMesh.TRANSFORM_3D
		_drops.use_custom_data = true
		_drops.mesh = quad
		_drops.instance_count = 84
		_drops.custom_aabb = AABB(Vector3(-3.0, -0.15, 0.0), Vector3(6.0, 1.4, 0.43))
		var random := RandomNumberGenerator.new()
		random.seed = 8523
		for i in _drops.instance_count:
			_drops.set_instance_transform(i, Transform3D.IDENTITY)
			_drops.set_instance_custom_data(i, Color(float(i % 2), random.randf(),
					random.randf(), random.randf()))
	var emitter := MultiMeshInstance3D.new()
	emitter.multimesh = _drops
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitter.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(emitter)
	_spray.append(emitter)
	return emitter


func _spray_for(car: Motorcar, index: int) -> void:
	var mist := _spray[index] if index < _spray.size() else _spray_emitter()
	var wheel := car.art.wheels[3]
	var pose := car.global_transform
	pose.origin += pose.basis.z * wheel.position.z
	pose.basis = pose.basis.scaled_local(Vector3(wheel.position.x, 1.0, car.speed))
	mist.global_transform = pose
	mist.visible = true


func tick(time: float, cars: Dictionary, controlled: String, eye: Vector3, rain: bool) -> void:
	var count := 0
	var piloted: Motorcar = cars.get(controlled)
	for id in cars:
		var car: Motorcar = cars[id]
		if rain and count < 6 and car.speed > 4.2 and eye.distance_squared_to(car.global_position) < 1024.0:
			_spray_for(car, count)
			count += 1
		if car.turbo > 0.0 and car.speed > 13.0:
			_tails_for(car, time)
		elif _last.has(car):
			_last.erase(car)
	for i in range(count, _spray.size()):
		_spray[i].visible = false
	if piloted and piloted.skidding:
		_wheels_for(piloted, time)
	else:
		_skidding = null
		_skid = null
	if not _marks.is_empty() and _next_marks < time:
		_next_marks = time + 0.085
		_draw_marks(time)
	if not _tails.is_empty():
		_draw_glow(time, piloted)
