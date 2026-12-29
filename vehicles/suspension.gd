extends RefCounted
## Visual body motion only. The road wheels and collision hull stay on the road.
## Components are pitch (nose up) and roll (roof towards the left), in radians.

const DAMPING := .68
const G := 9.81
var tilt := Vector2.ZERO
var _velocity := Vector2.ZERO
var _omega: float
var _angles_per_g: Vector2


func tune(model: String) -> void:
	# Ride frequency in Hz and attitude at 1 g. Stiffer springs on the coupe.
	match model:
		"coupe":
			_omega = TAU * 2.24
			_angles_per_g = Vector2(.016, .029)
		"hatch":
			_omega = TAU * 1.82
			_angles_per_g = Vector2(.020, .036)
		_:
			_omega = TAU * 1.58
			_angles_per_g = Vector2(.023, .042)
	reset()


func reset() -> void:
	tilt = Vector2.ZERO
	_velocity = Vector2.ZERO


func settled() -> bool:
	return tilt == Vector2.ZERO and _velocity == Vector2.ZERO


func advance(delta: float, longitudinal: float, lateral: float) -> void:
	if delta <= 0.0:
		return
	# Limit the combined wheel travel under simultaneous braking and cornering.
	var load := Vector2(longitudinal, lateral).limit_length(1.3 * G)
	var target := load * _angles_per_g / G
	# Closed-form underdamped spring for a constant load over this tick.
	# Remains stable on a missed frame and settles after an emergency stop.
	var decay := _omega * DAMPING
	var rate := _omega * sqrt(1.0 - DAMPING * DAMPING)
	var damp := exp(-decay * delta)
	var c := damp * cos(rate * delta)
	var s := damp * sin(rate * delta) / rate
	var diff := tilt - target
	tilt = target + diff * (c + decay * s) + _velocity * s
	_velocity = _velocity * (c - decay * s) - diff * (_omega * _omega * s)
	if load.is_zero_approx() and tilt.length_squared() < 1e-10 and _velocity.length_squared() < 1e-8:
		reset()
