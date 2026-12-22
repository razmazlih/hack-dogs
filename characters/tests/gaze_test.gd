## godot --headless --script res://characters/tests/gaze_test.gd
extends SceneTree

const Actor := preload("res://characters/actor.gd")
var _failed := false


func _initialize() -> void:
    _run.call_deferred()


func _check(ok: bool, message: String) -> void:
    if not ok and not _failed:
        _failed = true
        push_error(message)


func _run() -> void:
    for hz in [8, 24, 60, 120]:
        for id in [-1, 0, 1, 2, 38]:
            _check_contact(id, hz)
    if not _failed:
        print("Gaze, turn lead and planted stance passed at four update rates.")
    quit(1 if _failed else 0)


func _check_contact(id: int, hz: int) -> void:
    var actor := Actor.new()
    root.add_child(actor)
    actor.setup(id)
    actor.position = Vector3(9, 2, -6)
    actor.rotation.y = 1.28
    var rig := actor.find_child("Skeleton3D", true, false) as Skeleton3D
    var head := rig.find_bone("Head")
    var shoe := rig.find_bone("FootR")
    var planted := rig.get_bone_global_pose(shoe).origin
    var previous := -rig.get_bone_global_pose(head).basis.z
    var origin := actor.eye_position()
    var dt := 1.0 / hz
    for frame in 5 * hz:
        var time := frame * dt
        if time < 2.25:
            actor.gaze(origin + actor.global_basis * Vector3(-1.1, .28, -1.1))
        elif time < 3.0:
            actor.gaze(origin + actor.global_basis * Vector3(1.7, -.28, -1.1))
        elif time < 3.75:
            actor.gaze(origin + actor.global_basis * Vector3.BACK)
        actor.animate(dt, 0., "ground", false)
        var facing := -rig.get_bone_global_pose(head).basis.z
        var yaw := rad_to_deg(atan2(-facing.x, -facing.z))
        _check(absf(yaw) < 60.0 and rad_to_deg(facing.angle_to(previous)) < 225.0 * dt, "Abrupt head turn")
        _check(rig.get_bone_global_pose(shoe).origin.distance_to(planted) < .001, "Planted foot drift")
        if time >= .50 and time < .70:
            _check(yaw > 39.0 and facing.y > .11, "Failed to acquire eye-level target")
        elif time >= 1.92 and time < 2.25:
            _check(yaw < 30., "Failed to break contact")
        elif time >= 2.85 and time < 3.0:
            _check(yaw < -38., "Failed to switch sides")
        elif time >= 3.60:
            _check(absf(yaw) < 14., "Followed a target behind the actor")
        previous = facing
    for turn in [-3., 3.]:
        for i in 20:
            actor.travel(Vector2(0, 1), turn)
            actor.animate(1.0 / 60.0, 1.5, "ground", false)
        var facing := -rig.get_bone_global_pose(head).basis.z
        _check(facing.x * signf(turn) < -.12, "Head should lead the turn")
    actor.free()
