extends Node3D
## Two engine voices follow the nearest moving cars. The main mixer owns the
## player motor. One-shots follow their source and share a fixed voice budget.
const Motorcar = preload("res://vehicles/motorcar.gd")
const MOTOR: AudioStreamOggVorbis = preload("res://audio/motor.ogg")
const HORN: AudioStreamWAV = preload("res://art/vehicles/double_horn.res")
const BURST: AudioStreamWAV = preload("res://art/vehicles/compressor.res")
const BRAKES: AudioStreamWAV = preload("res://art/vehicles/rubber.res")

var _engines: Array[AudioStreamPlayer3D] = []
var _sources: Array[Motorcar] = [null, null]
var _shots: Array[AudioStreamPlayer3D] = []
var _shot_source: Array[Motorcar] = []
var _next := 0
var _countdown := 0.0
var _last_ear := Vector3.ZERO
var _idle_time := 0.0
var _muted := true


func _ready() -> void:
	if AudioServer.get_driver_name() == "Dummy" and not OS.get_cmdline_user_args().has("--exercise-audio"):
		set_process(false)
		return
	_muted = false
	var loop := MOTOR.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	for i in 2:
		var motor := _voice(5.3, 36.0)
		motor.stream = loop
		motor.volume_db = -62.0
		_engines.append(motor)
	for i in 4:
		_shots.append(_voice(6.6, 55.0))
		_shot_source.append(null)


func _voice(size: float, reach: float) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.unit_size = size
	voice.max_distance = reach
	voice.max_db = -6.0
	add_child(voice)
	return voice


func play(car: Motorcar, stream: AudioStreamWAV) -> void:
	if _muted:
		return
	var voice := _shots[_next]
	_shot_source[_next] = car
	_next = (_next + 1) % _shots.size()
	voice.stop()
	voice.stream = stream
	voice.global_position = car.global_position + Vector3.UP * 0.65
	voice.volume_db = -9.0 if stream == HORN else -12.0
	voice.pitch_scale = 0.95 + float(car.name.hash() % 17) * 0.006
	voice.play()


func _assign(cars: Dictionary, controlled: String, ear: Vector3) -> void:
	var first: Motorcar
	var second: Motorcar
	var closest := 1156.0
	var next := 1156.0
	for id in cars:
		if id == controlled:
			continue
		var candidate: Motorcar = cars[id]
		if absf(candidate.speed) < 0.66:
			continue
		var distance := candidate.global_position.distance_squared_to(ear)
		if _sources.has(candidate):
			distance *= 0.82
		if distance < closest:
			second = first
			next = closest
			first = candidate
			closest = distance
		elif distance < next:
			second = candidate
			next = distance
	# Keep existing assignments when the two closest cars trade places.
	if _sources[0] == second or _sources[1] == first:
		var tmp := first
		first = second
		second = tmp
	for i in 2:
		var source := first if i == 0 else second
		if _sources[i] == source:
			continue
		_sources[i] = source
		var voice := _engines[i]
		voice.stop()
		voice.volume_db = -55.0
		if source:
			voice.global_position = source.global_position
			voice.play(0.0 if i == 0 else MOTOR.get_length() * 0.43)


func tick(delta: float, cars: Dictionary, controlled: String, ear: Vector3) -> void:
	if _muted:
		return
	_idle_time = 0.0
	_countdown -= delta
	if _countdown <= 0 or (cars.has(controlled) and _sources.has(cars[controlled])):
		_assign(cars, controlled, ear)
		_countdown = 0.16
	var listener := ((ear - _last_ear) / delta).limit_length(45.0)
	_last_ear = ear
	for i in 2:
		var car := _sources[i]
		if not car:
			continue
		var voice := _engines[i]
		var velocity := car.velocity - listener
		var closing := velocity.dot(car.global_position.direction_to(ear))
		var doppler := 343.0 / (343.0 - clampf(closing, -65.0, 65.0))
		var pitch := (0.71 + minf(1.4, absf(car.speed) * 0.044)) * doppler
		voice.pitch_scale = lerpf(voice.pitch_scale, pitch, 1.0 - exp(-delta * 10.0))
		voice.global_position = car.global_position + Vector3.UP * 0.5
		voice.volume_db = lerpf(voice.volume_db, -19.5, 1.0 - exp(-delta * 8.0))
	for i in _shots.size():
		if _shots[i].playing and is_instance_valid(_shot_source[i]):
			_shots[i].global_position = _shot_source[i].global_position + Vector3.UP * 0.65


func _process(delta: float) -> void:
	# Phone menus pause the fleet simulation but do not pause the SceneTree.
	_idle_time += delta
	if _idle_time > 0.18:
		for voice in _engines:
			voice.volume_db = move_toward(voice.volume_db, -58.0, delta * 135.0)


func silence() -> void:
	_muted = true
	for voice in _engines:
		voice.stop()
		voice.stream = null
	for voice in _shots:
		voice.stop()
		voice.stream = null
