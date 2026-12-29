## Small, local movements on the shared face mesh. Animation time is supplied
## by the actor. Pausing the game also freezes gaze, eyelids and expression.
extends RefCounted

var _rig: Skeleton3D
var _surface: MeshInstance3D
var _left: int
var _right: int
var _phase: float
var _eyes := Vector2.ZERO
var _features := Vector2.ZERO
var _last_lid := 0.0
var _last_expression := Vector4.INF


func _init(rig: Skeleton3D, surface: MeshInstance3D, variant: int) -> void:
    _rig = rig
    _surface = surface
    _left = rig.find_bone("LidL")
    _right = rig.find_bone("LidR")
    _phase = float(variant) * 2.156


## The local singer loop has eight four-beat bars at 96 BPM. Three attacks
## per bar with room for a breath in bar four. X opens the jaw, Y rounds
## the lips and Z accents the brow. No audio readback on the animation thread.
static func singing(time: float) -> Vector3:
    var beat := fposmod(time * 1.6, 32.)
    var bar := floori(beat * .25)
    var t := fposmod(beat, 4.)
    var note := 0 if t < 1.52 else (1 if t < 2.51 else 2)
    var start := 0. if note == 0 else (1.52 if note == 1 else 2.51)
    var length := .77 if note == 1 else 1.38
    var age := t - start
    var gate := smoothstep(0., .19, age) * (1. - smoothstep(length - .22, length + .09, age))
    if bar == 3 and note > 0:
        gate = 0.
    var accent := .64 + .14 * cos(float(bar * 3 + note) * 2.40) + .12 * sin(age * 5.3)
    var rounding := .5 + .47 * sin(float(bar + 1) * 4.21 - float(note) * 2.9)
    var lift := gate * (.35 + .41 * cos(float(bar) * 3.2 + float(note)))
    return Vector3(accent * gate, rounding * gate, lift)


## Eye movements briefly lead the shoulders and neck. Clamp excursions to the
## opening of the eyelids. Between long looks, hold a point for a short dwell.
func update(dt: float, clock: float, period: float, mode: String, elapsed: float,
        residual: Vector2, phone: float, head: Quaternion, voice: Vector3) -> void:
    var hold := floorf(clock * 1.36 + .12 * sin(clock * 4.8))
    var flick := Vector2(.074 * sin(hold * 2.37 + _phase), .044 * sin(hold * 4.51 + _phase))
    var desired := Vector2(residual.y * .038, residual.x * .036)
    var pose := Vector2.ZERO
    match mode:
        "sing":
            pose = Vector2(voice.z, voice.y)
            flick.x *= 2.3
        "talk":
            pose = Vector2(.41 * sin(clock * 4.56), .5 + .47 * sin(clock * 9.7))
        "react":
            pose.x = 1. - smoothstep(.21, .67, elapsed)
        "serve":
            desired.y -= .26
    desired = (desired + flick).clamp(Vector2(-.59, -.42), Vector2(.59, .36))
    desired = desired.lerp(Vector2(-.415, -.396) + .46 * flick, phone)
    _eyes = _eyes.move_toward(desired, dt * 9.2)
    _features = _features.lerp(pose, 1. - exp(-dt * 21.))
    if _features.length_squared() < .00001:
        _features = Vector2.ZERO
    var expression := Vector4(_eyes.x, _eyes.y, _features.x, _features.y)
    if not expression.is_equal_approx(_last_expression):
        _last_expression = expression
        _surface.set_instance_shader_parameter(&"expression", expression)
    if not _features.is_zero_approx():
        _surface.set_instance_shader_parameter(&"face_rotation", Vector4(head.x, head.y, head.z, head.w))

    # The upper lid follows vertical gaze, then closes faster than it opens.
    var phase := fposmod(clock + 1.14, period)
    var blink := smoothstep(.0, .076, phase) * (1.0 - smoothstep(.108, .23, phase))
    var lid := lerpf(-.061 + .27 * _eyes.y + .048 * _features.x, -.92, blink)
    if absf(lid - _last_lid) < .0001:
        return
    _last_lid = lid
    var pivot := Quaternion(Vector3.RIGHT, lid)
    var curvature := Vector3.ONE + Vector3(.05, .16, .128) * blink
    _rig.set_bone_pose_rotation(_left, pivot)
    _rig.set_bone_pose_rotation(_right, pivot)
    _rig.set_bone_pose_scale(_left, curvature)
    _rig.set_bone_pose_scale(_right, curvature)
