extends MultiMeshInstance3D
## Pair the physical low beams on the nearest active vehicles. All tail lights
## share a single ground pass, including the cruiser.
const Car = preload("res://vehicles/motorcar.gd")
const PAIRS := 3
const CAPACITY := 16
var _candidates: Array[Car] = []
var _scores := PackedFloat32Array()
var _used := 0
var _wet := false
var _ambient_factor := 1.0
var _wash := ShaderMaterial.new()


func _ready() -> void:
	_wash.shader = preload("res://vehicles/brake_wash.gdshader")
	_wash.set_shader_parameter("grain", preload("res://art/vehicles/finish.res"))
	_wash.render_priority = -1
	var plane := PlaneMesh.new()
	plane.size = Vector2(4.8, 4.6)
	plane.material = _wash
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = plane
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	top_level = true


func _consider(car: Car, eye: Vector3, priority: bool) -> void:
	var art := car.art
	if not art.beam_request and art.headlamp.visible:
		art.project_beams(false)
	if not art.beam_request and art.tail_wash <= 0.0 and not art.reversing:
		return
	var distance_sq := eye.distance_squared_to(car.global_position)
	if art.beam_request:
		# Keep the assignments stable when two cars are nearly equidistant.
		var score := -1. if priority else distance_sq * (.78 if art.headlamp.visible else 1.)
		var index := _scores.bsearch(score)
		_scores.insert(index, score)
		_candidates.insert(index, car)
	if _used >= CAPACITY or (art.tail_wash <= .0 and not art.reversing):
		return
	var fade := 1.0 - smoothstep(22.*22.,32.*32.,distance_sq)
	if fade <= .0:
		return
	var patch := car.global_transform
	patch.origin += patch.basis.z * (art.tail.z + 1.95)
	patch.origin.y = .022
	multimesh.set_instance_transform(_used, patch)
	multimesh.set_instance_custom_data(_used, Color(art.tail.x, art.tail_wash, float(art.reversing),
		fade * _ambient_factor))
	_used += 1


func tick(cars: Dictionary, cruiser: Car, controlled: String, eye: Vector3, rain: bool,
		night: bool) -> void:
	_ambient_factor = 1.0 if night else .34 if rain else .13
	if _wet != rain:
		_wet = rain
		_wash.set_shader_parameter("rain", rain)
	_candidates.clear()
	_scores.clear()
	_used = 0
	if cruiser:
		_consider(cruiser, eye, true)
	if cars.has(controlled):
		_consider(cars[controlled], eye, true)
	for id in cars:
		if id != controlled:
			_consider(cars[id], eye, false)
	for i in _candidates.size():
		_candidates[i].art.project_beams(i < PAIRS)
	multimesh.visible_instance_count = _used
