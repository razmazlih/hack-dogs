## godot --headless --script res://characters/tests/body_test.gd
extends SceneTree

const Actor := preload("res://characters/actor.gd")
var _failed := false


func _initialize() -> void:
    _run.call_deferred()


func _check(ok: bool, message: String) -> void:
    if not ok and not _failed:
        push_error(message)
        _failed = true


func _run() -> void:
    for id in [-1, 1, 2, 3, 13, 32]:
        _pause(id, 60)
    for hz in [8, 24, 120]:
        _pause(-1, hz)
    for cue in ["phone", "gaze", "step", "umbrella", "talk", "climb"]:
        _interrupt(cue)
    if not _failed:
        print("Planted weight transfers, prop reaches, sling rebound and idle interruptions passed.")
    quit(1 if _failed else 0)


func _pause(id: int, hz: int) -> void:
    var actor := Actor.new()
    root.add_child(actor)
    actor.setup(id)
    var rig := actor.find_child("Skeleton3D", true, false) as Skeleton3D
    var hip := rig.find_bone("Hips")
    var head := rig.find_bone("Head")
    var elbow := rig.find_bone("ElbowR" if id in [1, 13, 32] else "ElbowL")
    var wrist := rig.find_bone("HandR" if id in [1, 13, 32] else "HandL")
    var soles := [rig.find_bone("FootL"), rig.find_bone("FootR")]
    var start := [rig.get_bone_global_pose(soles[0]), rig.get_bone_global_pose(soles[1])]
    var previous := rig.get_bone_global_pose(wrist)
    var forearm := rig.get_bone_global_pose(elbow).basis.get_rotation_quaternion()
    var low := INF
    var high := -INF
    var contacts := 0
    var rebound := 0.0
    var dt := 1.0 / hz
    for frame in 16 * hz:
        actor.animate(dt, 0., "ground", false)
        for i in 2:
            var shoe := rig.get_bone_global_pose(soles[i])
            _check(shoe.origin.distance_to(start[i].origin) < .001, "Idle foot slide on actor %d" % id)
            _check(shoe.basis.y.dot(start[i].basis.y) > .99999, "Heel lifted during weight shift")
        var x := rig.get_bone_global_pose(hip).origin.x
        low = minf(low, x)
        high = maxf(high, x)
        var hand := rig.get_bone_global_pose(wrist)
        var arm := rig.get_bone_global_pose(elbow).basis.get_rotation_quaternion()
        _check(hand.origin.distance_to(previous.origin) < 3.4 * dt, "Abrupt wrist travel on actor %d" % id)
        _check(arm.angle_to(forearm) < 17.0 * dt, "Forearm flipped on actor %d" % id)
        previous = hand
        forearm = arm
        if id == -1:
            rebound = maxf(rebound, rig.get_bone_pose_rotation(rig.find_bone("Sling")).get_angle())
            var grip := hand * Vector3(.03, -.09, .0)
            var buckle := rig.get_bone_global_pose(rig.find_bone("Chest")) * Vector3(.045, .106, -.195)
            contacts += int(grip.distance_to(buckle) < .046)
        elif id == 2:
            var eyes := rig.get_bone_global_pose(head) * Vector3(0., .07, -.07)
            contacts += int(hand.origin.y > 1.27 and -hand.basis.x.dot((eyes - hand.origin).normalized()) > .9)
        elif id != 3:
            var ear := rig.get_bone_global_pose(head) * Vector3(.095, .073, -.035)
            contacts += int(hand.origin.distance_to(ear) < .18)
    _check(high - low > .05 and high - low < .08, "Missing or exaggerated shift in balance")
    if id != 3:
        _check(contacts * dt > .23 and contacts * dt < 1.5, "Incorrect reach time on actor %d" % id)
    if id < 0:
        _check(rebound > .024 and rebound < .080, "Unexpected pack response to the strap")
        _check(rig.get_bone_pose_rotation(rig.find_bone("Sling")).get_angle() < .001, "Sling did not settle")
    actor.free()


func _interrupt(cue: String) -> void:
    var actor := Actor.new()
    root.add_child(actor)
    var id := 1 if cue in ["umbrella", "phone"] else -1
    actor.setup(2 if cue == "gaze" else id)
    var dt := 1.0 / 30.0
    for frame in 450:
        actor.animate(dt, 0., "ground", false)
        if actor._motion._lift == 1.0:
            break
    _check(actor._motion._lift == 1.0, "No gesture for %s" % cue)
    var state := cue if cue in ["talk", "climb"] else "ground"
    var rig := actor.find_child("Skeleton3D", true, false) as Skeleton3D
    var head := rig.find_bone("Head")
    var previous := -rig.get_bone_global_pose(head).basis.z
    for frame in 24:
        if cue == "gaze":
            actor.gaze(actor.eye_position() + Vector3(1.6, .4, -.9))
        actor.umbrella(cue == "umbrella")
        actor.animate(dt, 1.5 if cue == "step" else 0., state, cue == "phone")
        if cue == "gaze":
            var facing := -rig.get_bone_global_pose(head).basis.z
            _check(rad_to_deg(previous.angle_to(facing)) < 225.0 * dt, "Head snapped up from watch")
            if frame >= 18:
                _check(facing.x > .65, "Failed to acquire new focus")
            previous = facing
        if frame >= 14:
            _check(actor._motion._lift == 0.0, "Gesture persisted through %s" % cue)
    actor.free()
