## Local joint authoring for Remote's shared rig. Distances are metres.
## Locomotion keeps the root stationary. The game's controller moves the actor.
extends RefCounted

# All GLBs share a hierarchy. Resolve by name once, independent of importer order.
const JOINTS := [
    "Hips", "Spine", "Chest", "Neck", "Head", "Jaw",
    "ArmL", "ElbowL", "HandL", "FingersL", "ArmR", "ElbowR", "HandR", "FingersR",
    "ThighL", "CalfL", "FootL", "ToeL", "ThighR", "CalfR", "FootR", "ToeR",
    "GripL", "GripR", "ThumbL", "ThumbR"
]
const HIPS := 0
const SPINE := 1
const CHEST := 2
const NECK := 3
const HEAD := 4
const JAW := 5
const LEFT_ARM := 6
const RIGHT_ARM := 10
const LEFT_LEG := 14
const RIGHT_LEG := 18
const LEFT_GRIP := 22
const RIGHT_GRIP := 23
const LEFT_THUMB := 24
const RIGHT_THUMB := 25
const DEG := PI / 180.0

const Portrait := preload("res://characters/portrait.gd")
const Umbrella := preload("res://characters/umbrella.gd")
var _surface: MeshInstance3D
var _screen_lit := false
var _profile := -1
var _wants_cover := false
var _opening := 0.0
var _cover: Umbrella
var _rig: Skeleton3D
var _index := PackedInt32Array()
var _rest := PackedVector3Array()
var _rotation: Array[Quaternion] = []
var _previous: Array[Quaternion] = []
var _root := Vector3.ZERO
var _old_root := Vector3.ZERO
var _state := ""
var _clock := 0.0
var _phase := 0.0
var _blend := 1.0
var _elapsed := 0.0
var _climb := -1.0
var _launch := Vector3.ZERO
var _lip := Vector3.ZERO
var _landing := Vector3.ZERO
var _plane := Vector3.UP
var _grip_offset := Vector3.ZERO
var _speed := 0.0
var foot_index := -1
var _phone := 0.0
var _turning_from_screen := false
var _heading := Vector2(0.0, 1.0)
var _target_heading := _heading
var _turn := 0.0
var _target_turn := 0.0
var _device := -1
var _mic := -1
var _portrait: Portrait
var _residual := Vector2.ZERO
var _voice := Vector3.ZERO
var _blink_period := 0.0
var _sling := -1
var _swing := Vector3.ZERO
var _swing_rate := Vector3.ZERO
var _trailing_speed := 0.0
var _effort := Vector3.ZERO
var _surge := 0.0

enum Gesture { NONE, STRAP, WATCH, GLASSES, HEADSET, STRETCH, LOOK }
var _gesture := Gesture.NONE
var _gesture_time := 0.0
var _withdrawing := false
var _next_gesture := 0.0
var _pause_count := 0
var _still := 0.0
var _lift := 0.0
var _tug := 0.0

# In seated rig coordinates. Shared with the car's wheel hub.
const WHEEL_CENTER := Vector3(0.0, .908, -.403)
const WHEEL_TILT := -.254
var steering_angle := 0.0

var _singer := false
var _lead := 1.0
const EYES := Vector3(0, 1.677, -.094)
var _focus := Vector3.ZERO
var _interest := 0.0
var _contact := 0.0
var _dwell := 1.0
var _intent := Vector2.ZERO
var _aim := Vector2.ZERO
var _shoulder := 0.0


func _init(skeleton: Skeleton3D, variant: int) -> void:
    _rig = skeleton
    _surface = skeleton.get_node("Silhouette")
    _profile = variant
    _singer = variant == 0
    _lead = -1.0 if variant >= 0 and variant % 3 == 1 else 1.0
    _clock = maxf(variant, 0) * 1.947
    # Stagger first actions in groups that spawned together.
    _next_gesture = 5.8 if variant < 0 else _clock + 2.1 + fposmod(variant * 7.41, 12.0)
    _phase = fposmod(_clock, 1.0)
    for joint in JOINTS:
        var b := _rig.find_bone(joint)
        _index.append(b)
        _rest.append(_rig.get_bone_rest(b).origin)
        _rotation.append(Quaternion.IDENTITY)
    _device = _rig.find_bone("Device")
    _mic = _rig.find_bone("Mic")
    _sling = _rig.find_bone("Sling")
    if _rig.find_bone("LidL") >= 0 and _rig.find_bone("LidR") >= 0:
        _portrait = Portrait.new(_rig, _surface, variant)
    _dwell = 1.10 + .36 * sin(variant * 2.43)
    _blink_period = 3.82 + .72 * sin(variant * 1.14)


func travel(local_dir: Vector2, yaw_speed: float) -> void:
    # Keep the last heading while braking. Reorient freely once the feet are still.
    if not local_dir.is_zero_approx():
        _target_heading = local_dir
        if _speed < .25:
            _heading = local_dir
    _target_turn = clampf(yaw_speed * .32, -1.0, 1.0)


func gaze(world_point: Vector3, weight: float) -> void:
    if not world_point.is_finite() or not is_finite(weight):
        _interest = 0.0
        return
    if _focus.distance_squared_to(world_point) > .49:
        _contact = 0.0 # Start a fresh glance when attention switches between people.
    _focus = world_point
    _interest = clampf(weight, 0.0, 1.0)


## Add only the part of the turn missing from this frame's authored pose.
## Return pitch and yaw in degrees. Fade peripheral targets before they pass.
func _glance(delta: float) -> Vector2:
    var to_face := _rig.to_local(_focus) - EYES
    var range_xz := Vector2(to_face.x, to_face.z).length()
    var yaw := atan2(-to_face.x, -to_face.z) / DEG
    var weight := _interest * smoothstep(.21, .55, range_xz) * (1.0 - smoothstep(56., 95., absf(yaw)))
    weight *= 1.0 - smoothstep(1.65, 4.3, _speed)
    if weight < .001:
        _contact = 0.0
        return Vector2.ZERO
    _contact += delta
    # Look up, acknowledge, then occasionally look away. Talkers stay engaged
    # longer, while a working vendor soon returns attention to the counter.
    var phase := fposmod(_contact, _blink_period + .47)
    var hold := _dwell
    if _state == "talk":
        hold *= 1.38
    elif _state == "serve":
        hold *= .64
    var release := smoothstep(hold, hold + .38, phase) * (1.0 - smoothstep(2.68, 3.18, phase))
    var pitch := atan2(to_face.y, range_xz) / DEG
    var target := Vector2(clampf(pitch, -18., 16.), clampf(yaw, -53., 53.))
    target.x -= release * 6.0
    target.y = lerpf(target.y, _lead * 9.0, release * .67)
    var body := _rotation[HIPS] * _rotation[SPINE] * _rotation[CHEST]
    var facing := (body * _rotation[NECK] * _rotation[HEAD]) * Vector3.FORWARD
    var base := Vector2(asin(clampf(facing.y, -1., 1.)), atan2(-facing.x, -facing.z)) / DEG
    weight *= smoothstep(.04, .14 * _dwell, _contact)
    if _state == "serve":
        weight *= .68 * (1.0 - release)
    return (target - base) * weight


func _attention(delta: float) -> void:
    var desired := Vector2.ZERO
    if _interest > 0.0 and _phone == 0.0:
        desired = _glance(delta)
    else:
        _contact = 0.0
    var turn := _target_turn if _state == "ground" and _phone == 0.0 else 0.0
    if absf(turn) > .001:
        # Lead with the head as a turn starts, before the torso banks.
        desired.y += 15.0 * turn * (1.0 - smoothstep(.0, .25, _contact))
    elif desired.is_zero_approx() and _aim.is_zero_approx() and _intent.is_zero_approx() and absf(_shoulder) < .01:
        return
    var gaze_target := desired
    if _state == "sing":
        # Keep the singer facing the audience, even with a passer-by at the edge.
        desired = desired.clamp(Vector2(-9., -19.), Vector2(9., 19.))
    # Damp changes of target and cap angular speed even on an abrupt reversal.
    var rate := 2.1 if absf(turn) > .15 and _contact == 0.0 else 1.0
    _intent = _intent.lerp(desired, 1.0 - exp(-delta * 17. * rate))
    # Leave room for the head to unwind its own tilt as a glance takes
    # over. Looking up from a watch needs the most recovery.
    var limit := 185.0
    if _contact > 0.0 and _gesture != Gesture.NONE:
        match _gesture:
            Gesture.WATCH: limit = 92.0
            Gesture.LOOK: limit = 128.0
            _: limit = 166.0
    _aim = _aim.move_toward(_aim.lerp(_intent, 1.0 - exp(-delta * 14. * rate)), limit * delta)
    _residual = gaze_target - _aim
    _shoulder = lerpf(_shoulder, _aim.y * .16, 1.0 - exp(-delta * 7.))
    var available := 1.0 - _phone * _phone
    var follow := _shoulder * available if _state == "ground" else 0.0
    var yaw := _aim.y * available - follow
    var pitch := _aim.x * available
    _rotation[CHEST] *= _angles(0, follow)
    _rotation[NECK] *= _angles(pitch * .33, yaw * .39)
    _rotation[HEAD] *= _angles(pitch * .67, yaw * .61, -yaw * .045)


## Schedule small actions only after a continuous pause. Never start a gesture
## halfway through, even when distance culling has skipped several updates.
func _settle(delta: float) -> void:
    var available := _speed < .18 and absf(_target_turn) < .12 and _contact == .0
    available = available and _phone == .0 and not _wants_cover and _opening == .0
    _still = _still + delta if available else 0.0
    var step := delta
    if _gesture == Gesture.NONE:
        if _still < 1.23 + .61 * _dwell or _clock < _next_gesture:
            return
        _gesture = _choose_gesture()
        _gesture_time = 0.0
        _withdrawing = false
        _next_gesture = _clock + 19.0 + 6.0 * sin(_clock * .41)
        step = minf(delta, .125)
    _gesture_time += step
    # A phone, a new focus or the first step shortens the return arc.
    _withdrawing = _withdrawing or not available
    var raising := not _withdrawing and _gesture_time < 1.24
    var rate := 1.73 if raising else (2.54 if _withdrawing else 1.52)
    _lift = move_toward(_lift, float(raising), step * rate)
    if _lift == 0.0:
        _gesture = Gesture.NONE
        return
    var weight := smoothstep(.0, .84, _lift)
    var touch := smoothstep(.47, 1., _lift)
    var beat := smoothstep(.66, .91, _gesture_time) * (1.0 - smoothstep(.99, 1.29, _gesture_time)) * touch
    match _gesture:
        Gesture.STRAP:
            # Sweep the left hand across the shell, pinch the webbing above
            # the buckle and give it a short downward tug. The pack follows.
            _tug = beat
            _rotation[CHEST] *= _angles(-2.5 * weight, -4.6 * weight, 3.3 * beat)
            _rotation[HEAD] *= _angles(-6.0 * weight, -4.0 * touch)
            var palm := Basis(Vector3.BACK, Vector3.LEFT, Vector3.DOWN).get_rotation_quaternion()
            var wrist := Vector3(-.027, .079, -.241) + Vector3(-.018, -.021, -.003) * beat
            _reach_prop(LEFT_ARM, wrist, _angles(0, 7, 29) * palm, 11.0 + 6.0 * beat, weight, touch)
        Gesture.GLASSES, Gesture.HEADSET:
            # Solve from the current head transform so the hand follows a nod.
            _rotation[HEAD] *= _angles(-4.5 * weight, 0, -3.4 * touch)
            var head := _rotation[NECK] * _rotation[HEAD]
            var temple := Vector3(.123, -.041 + beat * .011, -.149)
            var palm := _angles(188, -5, -5)
            if _gesture == Gesture.HEADSET:
                temple = Vector3(.172 - .007 * beat, -.046, -.059)
                palm = _angles(194, -5, 4 if _profile == 32 else 10)
            var wrist := _rest[NECK] + _rotation[NECK] * _rest[HEAD] + head * temple
            _reach_prop(RIGHT_ARM, wrist, head * palm, 6., weight, touch)
        Gesture.WATCH:
            _rotation[NECK] *= _angles(-14.0 * weight, 4.0 * weight)
            _rotation[HEAD] *= _angles(-19.0 * weight, 6.0 * weight, 3.6 * touch)
            # Turn the outside of the left wrist toward the eyes.
            var palm := Basis(Vector3(-.11, -.79, -.60), Vector3(-.77, -.31, .56), Vector3(-.62, .53, -.58))
            var wrist := Vector3(-.065, .104 + .012 * beat, -.34)
            _reach_prop(LEFT_ARM, wrist, palm.orthonormalized().get_rotation_quaternion(), 14., weight, touch)
        Gesture.LOOK:
            # Notice something out of the corner of the eye. The head goes
            # first and only the last few degrees come from the shoulders.
            var glance := smoothstep(.05, .68, _lift)
            _rotation[HEAD] *= _angles(-2.4 * beat, 11.0 * glance * _lead, -1.5 * weight * _lead)
            _rotation[NECK] *= _angles(1.7 * glance, 4.3 * weight * _lead)
            _rotation[CHEST] *= _angles(0., 3.5 * touch * _lead)
        Gesture.STRETCH:
            var arm := RIGHT_ARM if _lead > .0 else LEFT_ARM
            _rotation[CHEST] *= _angles(1.5 * weight, -2.3 * weight * _lead, 2.4 * touch * _lead)
            _rotation[HEAD] *= _angles(2.8 * touch, 4.2 * weight * _lead, -5.1 * touch * _lead)
            _rotation[arm] *= _angles(-5.0 * weight, 0, 3.2 * touch * _lead)
            _rotation[arm + 1] *= _angles(10.0 * touch)
            _rotation[arm + 2] *= _angles(-7.0 * touch, 8.0 * _lead * weight)
            _rotation[arm + 3] *= _angles(0, 0, -(14.0 * touch + 9.0 * beat) * _lead)


func _choose_gesture() -> Gesture:
    _pause_count += 1
    if _profile < 0:
        match _pause_count % 3:
            1: return Gesture.STRAP
            2: return Gesture.WATCH
            _: return Gesture.LOOK
    if _pause_count % 2 == 0:
        return Gesture.STRETCH
    match _profile:
        1, 27, 32:
            return Gesture.HEADSET
        4, 7, 11, 12, 13, 26, 28, 34, 37, 39:
            return Gesture.GLASSES
        2, 5, 8, 15, 16, 18, 24, 25, 38, 40:
            return Gesture.WATCH
    return Gesture.LOOK


## Chest-space reach. Take the right hand high toward the temple and the
## left across the body, clearing the jacket on both the lift and release.
func _reach_prop(arm: int, goal: Vector3, hand: Quaternion, curl: float, weight: float, touch: float) -> void:
    var high := arm == RIGHT_ARM
    var side := 1.0 if high else -1.0
    var arm_pose := _rotation.slice(arm, arm + 4)
    var outside := Vector3(.24, .084, -.34) if high else Vector3(-.205, -.051, -.35)
    var target := outside.lerp(goal, touch)
    var pole := Vector3(.78, -1., -.14) if high else Vector3(-.49, -1., -.45)
    var orientation := _angles(93, 12 * side).slerp(hand, smoothstep(.08, .96, _lift))
    _reach(arm, Quaternion.IDENTITY, target - _rest[arm], pole, orientation, true)
    _rotation[arm + 3] = _angles(0, 0, -side * curl)
    for i in 4:
        _rotation[arm + i] = arm_pose[i].slerp(_rotation[arm + i], weight)


func animate(delta: float, speed: float, state: String, phone: bool) -> void:
    if _state != state:
        if state == "drive" or _state == "drive":
            # A steering wheel is close to the cabin camera. Keep rain off
            # the driver's hands and sleeves until the door is open.
            _surface.set_instance_shader_parameter(&"shelter", float(state == "drive"))
        _elapsed = 0.0
        _blend = 1.0 if _state == "" or state == "drive" or _state == "drive" else 0.0
        _previous = _rotation.duplicate()
        _old_root = _root
        _state = state
        _gesture = Gesture.NONE
        _lift = 0.0
        _still = 0.0
        _trailing_speed = _speed
        _effort = Vector3.ZERO
    _tug = 0.0
    foot_index = -1
    _elapsed += delta
    _clock += delta
    _speed = lerpf(_speed, clampf(speed, 0.0, 9.0), 1.0 - exp(-delta * 16.0))
    var using_device := phone and state in ["ground", "talk", "react"]
    var following := _phone > 0. or using_device or _turning_from_screen
    var old_neck := _rotation[NECK]
    var old_face := _face_direction() if following else Quaternion.IDENTITY
    _phone = move_toward(_phone, float(using_device), delta * 5.2)
    _root = _rest[HIPS]
    _rotation.fill(Quaternion.IDENTITY)
    match state:
        "jump", "climb":
            if state == "climb" and _climb >= 0.0:
                _mantle(_climb)
                _climb = -1.0
            else:
                _airborne()
        "drive":
            _seat()
        "sing", "talk", "serve", "react", "dance":
            _performance(state)
        _:
            _locomotion(delta)
    _residual = Vector2.ZERO
    if state in ["ground", "talk", "serve", "sing"]:
        _attention(delta)
    else:
        _intent = Vector2.ZERO
        _aim = Vector2.ZERO
        _contact = 0.0
        _shoulder = 0.0
    if state == "ground":
        _settle(delta)
    if state == "sing":
        _lift_mic()
    _interest = 0.0
    if _wants_cover or _opening > 0.0:
        var previous := _opening
        _hold_umbrella(delta)
        if previous != _opening and state != "drive":
            _surface.set_instance_shader_parameter(&"shelter", smoothstep(.44, .855, _opening))
        _wants_cover = false
    if _phone > 0.0 and state in ["ground", "talk", "react"]:
        _use_device()
    for i in 2:
        var sign_side := 1.0 if i == 1 else -1.0
        var fingers := RIGHT_ARM + 3 if i == 1 else LEFT_ARM + 3
        var curl := _rotation[fingers].get_angle() / DEG
        _rotation[LEFT_GRIP + i] = _angles(0, 0, -sign_side * (6.0 + curl * .44))
        _rotation[LEFT_THUMB + i] = _angles(0, 0, sign_side * (6.0 + curl * .26))
        if state == "climb":
            _rotation[LEFT_GRIP + i] = _angles(0, 0, sign_side * 16.0)
            _rotation[LEFT_THUMB + i] = _angles(0, 0, sign_side * 32.0)
    if _singer and state == "sing":
        _rotation[RIGHT_GRIP] = _angles(0., 0., -17.1)
        _rotation[RIGHT_THUMB] = _angles(0., 0., -15.)
    if _opening > 0.0:
        _rotation[RIGHT_THUMB] = _rotation[RIGHT_THUMB].slerp(_angles(0, 0, -2), smoothstep(0., .44, _opening))
    if _phone > 0.0:
        _rotation[RIGHT_GRIP] = _rotation[RIGHT_GRIP].slerp(_angles(0, 0, 8), _phone)
        _rotation[RIGHT_THUMB] = _rotation[RIGHT_THUMB].slerp(_angles(0, 0, 18 + 3 * sin(_clock * 6)), _phone)
    if _blend < 1.0:
        _blend = minf(_blend + delta * 6.5, 1.0)
        var t := smoothstep(0.0, 1.0, _blend)
        for i in _rotation.size():
            _rotation[i] = _previous[i].slerp(_rotation[i], t)
        _root = _old_root.lerp(_root, t)
    if following:
        _turning_from_screen = false
        if state in ["ground", "talk", "sing", "react", "serve"]:
            _turn_to_screen(delta, old_neck, old_face)
    _rig.set_bone_pose_position(_index[HIPS], _root)
    for i in _rotation.size():
        _rig.set_bone_pose_rotation(_index[i], _rotation[i])
    if _mic >= 0:
        _rig.set_bone_pose_scale(_mic, Vector3.ONE * maxf(.001, 1.0 - smoothstep(.0, .36, _phone)))
    if _portrait:
        _portrait.update(delta, _clock, _blink_period, state, _elapsed, _residual, _phone, _face_direction(), _voice)
    if _sling >= 0:
        # The webbing is secured over the right shoulder. Let the free lower
        # end trail chest rotation, with a short rebound after each footfall.
        var load := Vector3.ZERO
        if state == "ground":
            var jog := smoothstep(.15, 5.5, _speed)
            var cycle := TAU * _phase
            load.x = -jog * (1.1 + sin(cycle * 2.0 - 1.83) * 1.4)
            load.y = jog * sin(cycle - .73) * 2.2
            load.z = jog * (cos(cycle - 1.4) * 2.45 + _turn * 1.55)
            load.x -= 1.6 * _surge + .9 * _tug
            load.z += 2.8 * _tug
        # Damped spring with an exact step even at low animation update rates.
        var offset := _swing - load
        var decay := exp(-delta * 14.0)
        var c := cos(18.0 * delta)
        var s := sin(18.0 * delta) / 18.0
        _swing = load + decay * (offset * c + (_swing_rate + 14.0 * offset) * s)
        _swing_rate = decay * (_swing_rate * c - (14.0 * _swing_rate + 520.0 * offset) * s)
        _rig.set_bone_pose_rotation(_sling, Quaternion.from_euler(_swing * DEG))
    if _device >= 0:
        var raised := smoothstep(.40, .84, _phone)
        _rig.set_bone_pose_scale(_device, Vector3.ONE * maxf(.001, raised))
        if _profile < 0 and (raised > 0.0 or _screen_lit):
            # The one skinned surface includes the screen and the hand around it.
            _screen_lit = raised > 0.0 and state == "ground"
            var phone_light := Vector4.ZERO
            if _screen_lit:
                var p := _rig.get_bone_global_pose(_device).origin
                phone_light = Vector4(p.x, p.y, p.z, raised)
            _surface.set_instance_shader_parameter("phone", phone_light)


static func _angles(pitch: float, yaw := 0.0, roll := 0.0) -> Quaternion:
    return Quaternion.from_euler(Vector3(pitch, yaw, roll) * DEG)


## Geometric two-link solution with an explicit bend direction. Feet and hands
## retain their requested orientation, independent of knee and elbow flexion.
func _reach(first: int, parent: Quaternion, target: Vector3, pole: Vector3,
        end_basis: Quaternion, match_twist := false) -> void:
    var upper := _rest[first + 1]
    var lower := _rest[first + 2]
    var a := upper.length()
    var b := lower.length()
    var axis := target.normalized()
    var distance := clampf(target.length(), absf(a - b) + .002, a + b - .0005)
    var along := (a * a - b * b + distance * distance) / (2.0 * distance)
    var bend := pole.slide(axis).normalized()
    var joint := axis * along + bend * sqrt(maxf(0.0, a * a - along * along))
    var first_pose := Quaternion(upper.normalized(), joint.normalized())
    # Near the face, a straight-up forearm is almost opposite the rest pose.
    # Solve twist from the palm instead to avoid a sudden half turn. This
    # also rolls the cuff with the hand when bringing a watch into view.
    var direction := (axis * distance - joint).normalized()
    var next_pose: Quaternion
    if match_twist:
        next_pose = Quaternion(end_basis * lower.normalized(), direction) * end_basis
    else:
        next_pose = Quaternion(lower.normalized(), direction)
    _rotation[first] = parent.inverse() * first_pose
    _rotation[first + 1] = first_pose.inverse() * next_pose
    _rotation[first + 2] = next_pose.inverse() * end_basis


func _foot(first: int, ankle: Vector3, pitch := 0.0, toe := 0.0, yaw := 0.0) -> void:
    var side := -1.0 if first == LEFT_LEG else 1.0
    var hip := _root + _rotation[HIPS] * _rest[first]
    _reach(first, _rotation[HIPS], ankle - hip, Vector3(.065 * side - yaw * .015, 0, -1),
            _angles(pitch, yaw - side * 5.0))
    _rotation[first + 3] = _angles(toe)


func _locomotion(delta: float) -> void:
    # Cartesian damping lets a reversal pass through a short stride without a spin.
    if _heading != _target_heading:
        _heading = _heading.lerp(_target_heading, 1.0 - exp(-delta * 16.0))
    if _turn != _target_turn:
        _turn = lerpf(_turn, _target_turn, 1.0 - exp(-delta * 8.0))
    var moving := smoothstep(.01, .82, _speed)
    var strafe := absf(_heading.x) * moving
    var backward := maxf(-_heading.y, 0.0) * moving
    var run := smoothstep(1.8, 3.9, _speed)
    var sprint := smoothstep(4.0, 7.8, _speed)
    var cadence := lerpf(.71 + .176 * minf(_speed, 2.5), 1.23 + .072 * _speed, run)
    cadence *= 1.0 + .60 * strafe + .12 * backward
    var before := fposmod(_phase-.027,1.)
    _phase = fposmod(_phase + cadence * minf(1.0, _speed / .38) * delta, 1.0)
    var after := fposmod(_phase-.027,1.)
    if _speed>.62 and _blend>.45:
        if after<before: foot_index = RIGHT_LEG+2
        elif before<.5 and after>=.5: foot_index = LEFT_LEG+2
    var cycle := _phase * TAU
    var breath := sin(_clock * 2.12)
    var stride := _speed / cadence
    # Shorten contact on a lateral shuffle. The foot still sweeps at ground speed.
    var reach := lerpf(.79, .887, run) - .17 * backward
    reach = minf(reach, lerpf(.290, .346, run) / maxf(.001, strafe))
    var contact := minf(lerpf(.61, .36, run), reach / maxf(.001, stride))
    var span := stride * contact
    # Let footwork respond first. Give the torso and arms a few frames
    # to find the new rhythm when stepping off, changing pace or stopping.
    _effort = _effort.lerp(Vector3(moving, run, sprint), 1.0 - exp(-delta * 18.0))
    var idle := 1.0 - _effort.x
    var swing := cos(cycle - .31) * _effort.x * (_heading.y + .26 * strafe)
    var sway := sin(cycle) * _effort.x + .56 * strafe * cos(cycle)
    var bounce := cos(2.0 * cycle)
    # Shift the load from one planted foot to the other, with a long hold
    # on each side and a small dip as the opposite knee takes the weight.
    var shift := fposmod(_clock, 10.8 + _blink_period)
    var transfer := smoothstep(3.35, 4.47, shift) * (1.0 - smoothstep(8.36, 9.39, shift))
    var support := _lead * (1.0 - 2.0 * transfer)
    var weight_shift := idle * (.032 * support + .003 * sin(_clock * 1.08))
    # A small lag between speed and effort gives acceleration and braking
    # opposite effects on the upper body, without changing stride or contact.
    _trailing_speed = lerpf(_trailing_speed, _speed, 1.0 - exp(-delta * 5.7))
    _surge = clampf((_speed - _trailing_speed) * .34, -1., 1.) * _heading.y * (1.0 - _phone)
    var height := lerpf(.947 + .002 * breath, .921 - .025 * bounce, moving)
    height = lerpf(height, .905 - .065 * cos(2.0 * cycle - 1.48), run)
    # Shift weight into a turn. Counter-rotate the neck to keep the phone in view.
    var bank := _turn * moving * (3.0 + 5.0 * run) * _heading.y
    var lean := bank - _heading.x * moving * (2.0 + 2.5 * run)
    height -= .046 * strafe + .025 * backward
    height -= idle * .004 * (1.0 - support * support)
    _root = Vector3(weight_shift + sway * lerpf(.028, .013, run) - bank * .002, height, .008 * idle)
    var twist := swing * (8.0 + 4.0 * run) + idle * (4.5 * _lead + 2.0 * support + 1.25 * breath)
    var hip_yaw := -_heading.x * moving * 14.0
    _rotation[HIPS] = _angles(0, twist + hip_yaw, 2.0 * sway + 78.0 * weight_shift)
    var drive := _effort.y * maxf(_heading.y, -.42)
    _rotation[SPINE] = _angles(-2.0 - drive * 7.0 - 2.8 * _surge, -twist - hip_yaw * .65, -sway * 2.0 + lean * .65)
    _rotation[CHEST] = _angles(-1.0 - drive * 6.0 - 1.6 * _surge - _effort.z * 7.0 * drive + .7 * breath,
            -twist * .87 - hip_yaw * .35, sway * (2.4 + run) - 137.0 * weight_shift + lean * .35)
    _rotation[NECK] = _angles(1.0 + drive * 5.0 + 2.6 * _surge, twist * .4, -lean * .36)
    _rotation[HEAD] = _angles(2.0 + drive * 5.0 + _effort.z * 4.0 * drive - .7 * breath,
            twist * .40 + idle * (2.2 * sin(_clock * .69) - 1.5 * _lead),
            -sway * 2.0 - lean * .24)
    _step(LEFT_LEG, fposmod(_phase + .5, 1.0), contact, span, moving, run, sprint)
    _step(RIGHT_LEG, _phase, contact, span, moving, run, sprint)
    for arm in [LEFT_ARM, RIGHT_ARM]:
        var side := 1.0 if arm == RIGHT_ARM else -1.0
        var wave := swing * side
        var pitch := -7.0 - 11.0 * _effort.y - (18.0 + _effort.y * 17.0 + _effort.z * 6.0) * wave
        var bend := 9.0 + 5.5 * _effort.x + _effort.y * 46.0 + _effort.z * 7.0 - wave * (6.0 + _effort.y * 17.0)
        pitch += idle * (side * (4.0 * _lead + 2.0 * support) + 1.4 * breath) - 4.1 * _surge
        bend += idle * (2.5 - 3.0 * side * _lead)
        _rotation[arm] = _angles(pitch, side * (3.0 + 8.0 * _effort.y),
                side * (5.0 + 1.7 * _effort.y + 9.0 * strafe + breath * .45 - idle * side * _lead * .5))
        _rotation[arm + 1] = _angles(bend, side * 4.0, -2.1 * side)
        _rotation[arm + 2] = _angles(-4.0 + 3.0 * wave, side * 3.0, side * 1.0)
        _rotation[arm + 3] = _angles(0, 0, -side * (5.0 + _effort.y * 26.0))


func _step(leg: int, t: float, contact: float, span: float, moving: float,
        run: float, sprint: float) -> void:
    var side := 1.0 if leg == RIGHT_LEG else -1.0
    var lateral := absf(_heading.x) * moving
    var forward := _heading.y
    var front := -span * lerpf(.5, lerpf(.43, .36, run), maxf(0., forward))
    var back := front + span
    # Backpedal on the ball of the foot, then lift the toe as the leg swings back.
    var touchdown := lerpf(14.0, 5.0, run) * moving * forward
    var push := lerpf(32.0, 49.0, run) * moving * forward
    if forward < 0.0:
        touchdown = (23.0 + 8.0 * run) * moving * forward
        push = 12.0 * moving * forward
    var along: float
    var lift := 0.0
    var pitch: float
    if t <= contact:
        var u := t / contact
        along = lerpf(front, back, u)
        pitch = touchdown * (1.0 - smoothstep(0.0, .26, u)) - push * smoothstep(.58, 1.0, u)
    else:
        var u := (t - contact) / (1.0 - contact)
        along = lerpf(back, front, smoothstep(.14, .93, u)) + (.038 - .025 * lateral) * moving * sin(u * TAU)
        lift = sin(u * PI) * moving * (.065 + run * .297 + sprint * .128) * (1.12 - .69 * u)
        lift *= 1.0 - .47 * lateral - .26 * maxf(-forward, 0.0)
        pitch = lerpf(-push, touchdown, smoothstep(.25, .93, u)) - run * 16.0 * sin(PI * u) * absf(forward)
    # Offset the lanes so the trailing foot never passes through the leading shoe.
    var width := lerpf(.119, .068, moving) + .028 * lateral
    width += absf(_heading.x) * span * lerpf(.15, .50, moving)
    var x := side * width - _heading.x * along
    var z := forward * along + side * .076 * (1.0 - moving) * _lead
    # Roll about the supporting heel or ball, preserving contact while the ankle rises.
    var pivot := .050 if pitch > 0.0 else -.138 - .012 * smoothstep(32.0, 49.0, -pitch)
    var theta := pitch * DEG
    var y := .087 * cos(theta) + pivot * sin(theta) + lift
    var roll := pivot * (1.0 - cos(theta)) + .087 * sin(theta)
    var yaw := -_heading.x * moving * (11.0 + side * _heading.x * 8.0)
    if not is_zero_approx(yaw):
        var angle := (yaw - side * 5.0) * DEG
        x += roll * sin(angle)
        roll *= cos(angle)
    z += roll
    _foot(leg, Vector3(x, y, z), pitch, maxf(0.0, -pitch * .69), yaw)


func shoe_pose() -> Transform3D:
    return _rig.global_transform * _rig.get_bone_global_pose(_index[foot_index])


func umbrella(enabled: bool) -> void:
    _wants_cover = enabled and _profile > 0


## Raise the hand before opening the canopy. Keep the handle rigid in the fist,
## even while the shoulders twist independently with a footfall or a glance.
func _hold_umbrella(delta: float) -> void:
    if _state != "ground" or _phone > .0 or _speed > 2.35:
        _opening = 0.0
        if _cover != null:
            _cover.hide()
        return
    _opening = move_toward(_opening, float(_wants_cover), delta * 2.02)
    if _opening < .44 and _cover != null:
        _cover.hide()
    if _opening == 0.0:
        return
    var arm := RIGHT_ARM
    var spine := _rotation[HIPS] * _rotation[SPINE]
    var chest := spine * _rotation[CHEST]
    var pivot := _root + _rotation[HIPS] * _rest[SPINE] + spine * _rest[CHEST]
    var shoulder := pivot + chest * _rest[arm]
    var stride := sin(_phase * TAU - .55) * smoothstep(.05, 1.35, _speed)
    # Lean into the rain's world-space drift, with less sway than the free arm.
    var wind := _rig.global_basis.inverse() * Vector3(-1.68, 0, -.72)
    var axis := Vector3(-.185 + stride * .024, 1., .155 + .024 * sin(_clock * 1.33))
    axis += wind * (.030 + .014 * sin(_clock * 2.08))
    var extent := smoothstep(.44, .855, _opening)
    # Push the folded rim out past the face before the shaft tilts back.
    var away := 1.0 - smoothstep(.675, 1.0, _opening)
    axis += away * Vector3(.158, 0, -.293)
    var stem := Quaternion(Vector3.UP, axis.normalized())
    var hand := stem * _angles(99, 18)
    var palm := pivot + Vector3(.203 + .014 * stride, .106 + .008 * stride, -.332)
    palm += away * Vector3(.06, .132, -.12)
    palm.y += sin(away * PI) * .043
    var wrist := palm - hand * Vector3(-.035, -.071, -.007)
    var free_arm := _rotation.slice(arm, arm + 4) if _opening < .44 else []
    _reach(arm, chest, wrist - shoulder, Vector3(.37, -1., .14), hand)
    _rotation[arm + 3] = _angles(0, 0, -39)
    if _opening < .44:
        var lift := smoothstep(0., .44, _opening)
        for i in 4:
            _rotation[arm + i] = free_arm[i].slerp(_rotation[arm + i], lift)
    elif _blend >= 1.0:
        if _cover == null:
            _cover = Umbrella.new(_profile)
            _rig.add_child(_cover)
        _cover.deploy(Transform3D(Basis(stem), palm), extent)


func _face_direction() -> Quaternion:
    return _rotation[HIPS] * _rotation[SPINE] * _rotation[CHEST] * _rotation[NECK] * _rotation[HEAD]


## A person on the left may be looking over their shoulder when the phone
## comes up on their right. Limit the combined turn, including a pose blend.
func _turn_to_screen(delta: float, old_neck: Quaternion, old_face: Quaternion) -> void:
    var chest := _rotation[HIPS] * _rotation[SPINE] * _rotation[CHEST]
    var next := chest * _rotation[NECK] * _rotation[HEAD]
    var arc := old_face.angle_to(next)
    var limit := delta * 204. * DEG
    if arc <= limit or arc < .001:
        return
    _turning_from_screen = true
    var weight := limit / arc
    _rotation[NECK] = old_neck.slerp(_rotation[NECK], weight)
    _rotation[HEAD] = (chest * _rotation[NECK]).inverse() * old_face.slerp(next, weight)
    if _state == "sing" and _blend == 1.:
        _lift_mic()


func _use_device() -> void:
    # Chest-space reach, so the device stays in the palm even during the sprint cycle.
    # Share the turn between neck and head. Leave the last few degrees to
    # the eyes. When running the user needs to see the route ahead as well.
    var read := _phone * (1. - .59 * smoothstep(1.6, 5., _speed))
    var scan := sin(_clock * 2.21)
    _rotation[NECK] = _rotation[NECK].slerp(_angles(-7., -12., -1.), read)
    _rotation[HEAD] = _rotation[HEAD].slerp(_angles(-15. + .61 * scan, -23., -2.), read)
    var from := _rotation.slice(RIGHT_ARM, RIGHT_ARM + 4)
    var wrist := Vector3(.418, .193 + .026 * smoothstep(2, 5, _speed), -.265)
    _reach(RIGHT_ARM, Quaternion.IDENTITY, wrist - _rest[RIGHT_ARM],
            Vector3(.48, -1, .18), _angles(67.65709, -15.42644, -35.20426))
    _rotation[RIGHT_ARM + 3] = _angles(0, 0, -4)
    for i in 4:
        _rotation[RIGHT_ARM + i] = from[i].slerp(_rotation[RIGHT_ARM + i], _phone)


func _seat() -> void:
    _root.y = .551
    var lean := steering_angle * 1.24
    _rotation[SPINE] = _angles(6.0, lean, lean)
    _rotation[CHEST] = _angles(-3.0 + .42 * sin(_clock * 2.57), lean, -.54 * lean)
    _rotation[NECK] = _angles(0.0, lean * 1.3)
    _rotation[HEAD] = _angles(-3.0, lean * 6.0 + 1.5 * sin(_clock * .8), -lean)
    var chest := _rotation[SPINE] * _rotation[CHEST]
    var pivot := _root + _rest[SPINE] + _rotation[SPINE] * _rest[CHEST]
    var wheel := Quaternion(Vector3.RIGHT, WHEEL_TILT) * Quaternion(Vector3.BACK, steering_angle)
    for leg in [LEFT_LEG, RIGHT_LEG]:
        var side := 1.0 if leg == RIGHT_LEG else -1.0
        _foot(leg, Vector3(side * .136, .13, -.64), 19)
        var arm := RIGHT_ARM if leg == RIGHT_LEG else LEFT_ARM
        var shoulder := pivot + chest * _rest[arm]
        # Keep the wrist one palm's length behind the rim. The two-bone
        # solver bends each elbow independently as the hand crosses the top.
        var wrist := WHEEL_CENTER + wheel * Vector3(side * .204, .018, .068)
        _reach(arm, chest, wrist - shoulder, Vector3(.49 * side, -1, .22),
                wheel * _angles(99.0, side * 8.0))
        _rotation[arm + 3] = _angles(0, 0, -side * 64.0)


## Targets follow the moving character origin, keeping the grips fixed on the ledge.
func mantle(t: float, launch: Vector3, edge: Vector3, landing: Vector3,
        normal: Vector3, grip_offset: Vector3) -> void:
    _climb = t
    _launch = launch
    _lip = edge
    _landing = landing
    _plane = normal
    _grip_offset = grip_offset


func _mantle(t: float) -> void:
    var high := smoothstep(.82, 2.10, _lip.y - _launch.y)
    var takeoff := smoothstep(0.0, .32, t)
    var press := smoothstep(.27 - high * .074, .66, t)
    var stand := smoothstep(.60, 1.0, t)
    var tuck := smoothstep(.19, .55, t) * (1.0 - stand)
    # Jump to a tall ledge, squat to catch a low one. Transfer weight first
    # to the right arm, then over the leading left shoe as the hips clear.
    var catch := _lip.y + .019 - high * .423
    _root.y = lerpf(_launch.y + .94, catch, takeoff)
    _root.y = lerpf(_root.y, _lip.y + .412, press)
    _root.y = lerpf(_root.y, _landing.y + .94, stand)
    _root.x = .042 * takeoff - .103 * tuck - .021 * stand
    _rotation[HIPS] = _angles(-13.0 * tuck, -12.0 * tuck, 5.0 * tuck)
    var lean := lerpf(46.0, 20.0, high) * (1.0 - tuck) * (1.0 - stand)
    _rotation[SPINE] = _angles(-.48 * lean - 25.0 * tuck, 7.0 * tuck)
    _rotation[CHEST] = _angles(-.52 * lean - 30.0 * tuck, 9.0 * tuck, -7.0 * tuck)
    _rotation[NECK] = _angles(.25 * lean + 12.0 * tuck)
    _rotation[HEAD] = _angles(.53 * lean + 22.0 * tuck + 7.0 * high * (1.0 - press))
    var spine := _rotation[HIPS] * _rotation[SPINE]
    var chest := spine * _rotation[CHEST]
    var pivot := _root + _rotation[HIPS] * _rest[SPINE] + spine * _rest[CHEST]
    _brace(LEFT_ARM, t, chest, pivot)
    _brace(RIGHT_ARM, t, chest, pivot)
    _climb_step(LEFT_LEG, t)
    _climb_step(RIGHT_LEG, t)


func _brace(arm: int, t: float, chest: Quaternion, pivot: Vector3) -> void:
    var side := -1.0 if arm == LEFT_ARM else 1.0
    var release := .432 if arm == LEFT_ARM else .482
    var lift := smoothstep(release, release + .21, t)
    var settle := smoothstep(.65, 1.0, t)
    var shoulder := pivot + chest * _rest[arm]
    var wrist := _lip + Vector3(.28 * side, 0, -.026)
    wrist.y += (_plane.dot(_lip - wrist) + .032) / _plane.y
    wrist += _grip_offset
    var reach := smoothstep(.13, .28, t)
    wrist.x = lerpf(shoulder.x + .12 * side, wrist.x, reach)
    wrist.z = lerpf(maxf(_lip.z + .23, shoulder.z - .31), wrist.z, reach)
    wrist.y += .145 * (1.0 - smoothstep(.17, .30, t))
    wrist.y = lerpf(shoulder.y - .43, wrist.y, smoothstep(.0, .225, t))
    var swing := shoulder + Vector3(.193 * side, -.234 - side * .059, -.237 + .114 * side)
    swing = swing.lerp(shoulder + Vector3(.136 * side, -.528, -.014), settle)
    wrist = wrist.lerp(swing, lift)
    var palm := Basis(Vector3.UP * side, Vector3.BACK, Vector3.RIGHT * side)
    var hand := Quaternion(Vector3.UP, _plane) * palm.get_rotation_quaternion()
    # Pronate the wrist so thumb and fingertips share the load.
    hand *= _angles(0, -side * 20.0)
    hand = hand.slerp(_angles(lerpf(53.0 - side * 16.0, 3.0, settle), 0, side * 6.0), lift)
    _reach(arm, chest, wrist - shoulder, Vector3(.95 * side, -.15, 1), hand)
    _rotation[arm + 3] = _angles(0, 0, side * (17.0 - lift * 21.0))


func _climb_step(leg: int, t: float) -> void:
    var leading := leg == LEFT_LEG
    var side := -1.0 if leading else 1.0
    var takeoff := smoothstep(.02 if leading else .072, .36, t)
    var lift := smoothstep(.343 if leading else .475, .555 if leading else .73, t)
    var sweep := smoothstep(.48 if leading else .662, .64 if leading else .84, t)
    var plant := smoothstep(.572 if leading else .76, .648 if leading else .85, t)
    var settle := smoothstep(.84, 1.0, t)
    var start := _launch + Vector3(.114 * side, .087, side * .076)
    var brace := _lip + Vector3(.16 * side, -.556, .285 if leading else .173)
    brace.y = maxf(brace.y, _launch.y + .18)
    var ankle := start.lerp(brace, takeoff)
    ankle.y = lerpf(ankle.y, _lip.y + .137, lift)
    ankle.z = lerpf(ankle.z, _lip.z + (.295 if leading else .361), lift)
    var inset := minf(.217, (_lip.z - _landing.z) * .41)
    var support := _landing + Vector3(.119 * side, 0, inset if leading else .076)
    support.y += (_plane.dot(_landing - support) + .087) / _plane.y
    ankle.x = lerpf(ankle.x, support.x, sweep)
    ankle.z = lerpf(ankle.z, support.z, sweep)
    ankle.y = lerpf(ankle.y, support.y, plant)
    ankle = ankle.lerp(_landing + Vector3(.119 * side, .087, side * .076), settle)
    if leading:
        ankle.y += .051 * sin(PI * settle)
    var hip := _root + _rotation[HIPS] * _rest[leg]
    var tucked := takeoff * (1.0 - smoothstep(.63, .92, t))
    # Keep clearance through the tuck. The pole is mostly lateral until
    # the knee clears the wall, then swings forward as the shoe plants.
    if leading:
        ankle.y = minf(ankle.y, hip.y - .177)
    var clear := 1.0 - smoothstep(.47 if leading else .61, .63 if leading else .79, t)
    var knee := Vector3(side * (.07 + (1.0 + clear) * tucked), .68 * tucked, -1)
    var pitch := (-35.0 if leading else -21.0) * takeoff * (1.0 - lift)
    var shoe := _angles(pitch, -side * (5 + 14 * tucked))
    shoe = Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP, _plane), plant * (1.0 - settle)) * shoe
    _reach(leg, _rotation[HIPS], ankle - hip, knee, shoe)


func _airborne() -> void:
    var t := smoothstep(.02, .51, _elapsed)
    _rotation[SPINE] = _angles(-10.0)
    _rotation[CHEST] = _angles(-7.0, -8.0 + t * 13.0)
    _rotation[HEAD] = _angles(20.0 - 11.0 * t)
    _rotation[LEFT_ARM] = _angles(47.0 - 86.0 * t, 0, -29.0 - t * 13.0)
    _rotation[RIGHT_ARM] = _angles(-59.0 + 93.0 * t, 0, 26.0 + t * 11.0)
    _rotation[LEFT_ARM + 1] = _angles(41.0 - t * 29.0)
    _rotation[RIGHT_ARM + 1] = _angles(31.0 - t * 13.0)
    _foot(RIGHT_LEG, Vector3(.15, .386 - t * .20, -.162 + t * .194), -11)
    _foot(LEFT_LEG, Vector3(-.126, .27 - t * .138, .44 - t * .49), -52.0 + t * 43.0)


## Hold the microphone by its barrel. Solve after the glance so that its
## grille follows the mouth even while the singer acknowledges the player.
const MIC_GRILLE := Vector3(-.04235, -.06426, -.11714)
const LIPS := Vector3(.0, .026, -.114)


func _lift_mic() -> void:
    var head := _rotation[NECK] * _rotation[HEAD]
    var lips := _rest[NECK] + _rotation[NECK] * _rest[HEAD] + head * LIPS
    var away := 1. - smoothstep(.0, .46, _voice.x)
    var phrase := sin(_clock * TAU / 2.5)
    var angle := _angles(139. + 3.5 * phrase - 4. * away, 6., -5. * phrase)
    var gap := Vector3(.014, -.029 - .024 * away, -.073 - .019 * away)
    var wrist := lips + head * gap - angle * MIC_GRILLE
    _reach(RIGHT_ARM, Quaternion.IDENTITY, wrist - _rest[RIGHT_ARM],
            Vector3(.57, -1., .18), angle, true)
    _rotation[RIGHT_ARM + 3] = _angles(0, 0, -49.3)


func _performance(state: String) -> void:
    var beat := sin(_clock * 5.2)
    var sway := sin(_clock * 2.6)
    var phrase := sin(_clock * 1.7)
    var syllable := absf(sin(_clock * 10.7) * .57 + sin(_clock * 6.4) * .43)
    var left := Vector3(-.133, .087, -.065)
    var right := Vector3(.128, .087, .04)
    _root = Vector3(.016 * sway, .94 + .007 * beat, 0)
    _rotation[HIPS] = _angles(0, -5.0 * sway, -2.0 * sway)
    _rotation[SPINE] = _angles(-2.0, 5.0 * sway, 1.5 * sway)
    _rotation[CHEST] = _angles(1.0, 8.0 * sway, 3.0 * sway)
    _rotation[HEAD] = _angles(1.0 + 2.0 * beat, -7.0 * sway, 5.0 * phrase)
    _rotation[LEFT_ARM] = _angles(-7, 12, -7)
    _rotation[RIGHT_ARM] = _angles(-6, -13, 7)
    _rotation[LEFT_ARM + 1] = _angles(15, -6)
    _rotation[RIGHT_ARM + 1] = _angles(16, 7)
    match state:
        "sing":
            _voice = Portrait.singing(_clock)
            _root.x *= 2.3
            _rotation[HEAD] = _angles(1. + 4. * phrase + 3. * _voice.x, -4. * sway, 3. * beat)
            _rotation[JAW] = _angles(-.35 - 8.5 * _voice.x)
            _rotation[LEFT_ARM] = _angles(12. + 10. * phrase, -9., -16. - 8. * sway)
            _rotation[LEFT_ARM + 1] = _angles(34. + 21. * phrase + 14. * _voice.x, -19. * beat)
            _rotation[LEFT_ARM + 2] = _angles(13. * sway, 17., -21.)
            _rotation[LEFT_ARM + 3] = _angles(0., 0., 12. + 8. * phrase)
        "serve":
            # Lean into the counter with one hand while the other sorts the stock.
            var reach := .5 + .5 * sin(_clock * 1.88)
            _root.x += .029 * sway
            _rotation[SPINE] = _angles(-7.0 - reach * 4., 9.0 * sway, 3.0 * sway)
            _rotation[CHEST] = _angles(-3., 5.0 - reach * 14., 0.)
            _rotation[HEAD] = _angles(-12. + 8. * phrase, -12. * sway, 2.5 * phrase)
            _rotation[RIGHT_ARM] = _angles(24. + reach * 16., -8., 12.)
            _rotation[RIGHT_ARM + 1] = _angles(52. + reach * 12., 19. + 8. * sway)
            _rotation[RIGHT_ARM + 2] = _angles(-24. + 7. * beat, 4., 44.)
            _rotation[LEFT_ARM] = _angles(20. + 6. * sway, 7., -12.)
            _rotation[LEFT_ARM + 1] = _angles(44. + 9. * phrase, -14.)
            _rotation[LEFT_ARM + 2] = _angles(-13., 5., -34.)
        "talk":
            _rotation[JAW] = _angles(-5.5 * syllable)
            _rotation[LEFT_ARM] = _angles(1.0 + 11.0 * beat, 0, -16)
            _rotation[LEFT_ARM + 1] = _angles(57.0 + 22.0 * sway, -9.0)
            _rotation[RIGHT_ARM + 1] = _angles(21.0 + 11.0 * beat)
        "react":
            var flinch := 1.0 - smoothstep(.15, .92, _elapsed)
            _root.y -= .069 * flinch
            _rotation[SPINE] = _angles(6.0 + 9.0 * flinch, 12)
            _rotation[CHEST] = _angles(5.0, -21.0, 7.0)
            _rotation[HEAD] = _angles(-8.0, 15.0 * sway, -7.0)
            _rotation[LEFT_ARM] = _angles(6.0 + 31.0 * flinch, -15.0, -30.0)
            _rotation[RIGHT_ARM] = _angles(8.0 + 25.0 * flinch, 10.0, 24.0)
            _rotation[LEFT_ARM + 1] = _angles(43.0 + 19.0 * flinch)
            _rotation[RIGHT_ARM + 1] = _angles(61.0 + 29.0 * flinch)
        "dance":
            _root.x = .076 * sway
            _root.y = .877 + .052 * beat
            _rotation[HIPS] = _angles(0, -16.0 * sway, 4.0 * sway)
            _rotation[CHEST] = _angles(-4.0, 22.0 * sway, 7.0 * sway)
            _rotation[LEFT_ARM] = _angles(44.0 + 39.0 * sway, 0, -47.0 - 22.0 * beat)
            _rotation[RIGHT_ARM] = _angles(47.0 - 42.0 * sway, 0, 49.0 + 21.0 * beat)
            _rotation[LEFT_ARM + 1] = _angles(57.0 + 26.0 * beat, sin(_clock * 3.1) * 19.0)
            _rotation[RIGHT_ARM + 1] = _angles(57.0 - 26.0 * beat)
            left.x -= .052
            right.x += .052
            left.y += .053 * maxf(0.0, sway) ** 3
            right.y += .053 * maxf(0.0, -sway) ** 3
    if _singer:
        _rotation[RIGHT_ARM + 3] = _angles(0, 0, -46)
    _foot(LEFT_LEG, left)
    _foot(RIGHT_LEG, right)
