## After importing, run godot --headless --script res://characters/tests/pose_test.gd
extends SceneTree

const Actor := preload("res://characters/actor.gd")
const STATES := ["ground", "jump", "climb", "drive", "sing", "react", "dance", "talk", "ground"]
var _failed := false


func _initialize() -> void:
    _run.call_deferred()


func _check(ok: bool, message: String) -> void:
    if not ok and not _failed:
        _failed = true
        push_error(message)


func _run() -> void:
    _check(Actor.CAST.size() == 30, "Unexpected cast size")
    for variant in range(-1, Actor.CAST.size()):
        var actor := Actor.new()
        root.add_child(actor)
        actor.setup(variant)
        var rig := actor.find_child("Skeleton3D", true, false) as Skeleton3D
        _check(rig != null, "Missing skeleton for actor %d" % variant)
        if _failed:
            break
        var surface := rig.get_node("Silhouette") as MeshInstance3D
        _check(surface.mesh.get_surface_count() == 1, "Split surfaces on actor %d" % variant)
        _check(surface.material_override != null, "Missing material on actor %d" % variant)
        _check(rig.find_bone("Device") >= 0, "Missing device on actor %d" % variant)
        for joint in Actor.Motion.JOINTS:
            _check(rig.find_bone(joint) >= 0, "Actor %d lacks joint %s" % [variant, joint])
        if _failed:
            break
        var arrays := surface.mesh.surface_get_arrays(0)
        var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
        for i in range(0, weights.size(), 4):
            var sum := weights[i] + weights[i + 1] + weights[i + 2] + weights[i + 3]
            if absf(sum - 1.0) > .001 or not is_finite(sum):
                _check(false, "Non-unit skin weights on actor %d" % variant)
                break
        for state in STATES:
            for frame in 13:
                actor.animate(1.0 / 30.0, [0.0, 1.5, 5.0, 8.0][frame % 4], state, frame < 8)
                for i in rig.get_bone_count():
                    if not rig.get_bone_pose(i).is_finite() or not rig.get_bone_pose_rotation(i).is_normalized():
                        _check(false, "Invalid %s pose on actor %d" % [state, variant])
                        break
        if variant < 0:
            _check_shoes(actor, rig, surface.skin, arrays)
        actor.free()
        if _failed:
            break
    if not _failed:
        print("Character checks passed for the courier and all 30 residents.")
    quit(1 if _failed else 0)


## Check the deformed sole geometry, including toe roll, over multiple strides.
func _check_shoes(actor: Node3D, rig: Skeleton3D, skin: Skin, arrays: Array) -> void:
    var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
    var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
    var sole := PackedInt32Array()
    for i in points.size():
        if points[i].y < .025:
            sole.append(i)
    _check(not sole.is_empty(), "Missing courier soles")
    for speed in [0.0, 1.5, 5.0, 8.0]:
        var contacts := 0
        for frame in 100:
            actor.animate(1.0 / 40.0, speed, "ground", false)
            if frame < 20:
                continue
            var transforms: Array[Transform3D] = []
            for i in skin.get_bind_count():
                var joint := rig.find_bone(skin.get_bind_name(i))
                transforms.append(rig.get_bone_global_pose(joint) * skin.get_bind_pose(i))
            var lowest := INF
            for i in sole:
                var y := 0.0
                for slot in 4:
                    var index := i * 4 + slot
                    if weights[index] > 0.0:
                        y += (transforms[bones[index]] * points[i]).y * weights[index]
                lowest = minf(lowest, y)
            _check(lowest > -.015, "Sole penetrates the ground at %s m/s" % speed)
            if lowest < .012:
                contacts += 1
        _check(contacts >= 20, "No regular foot contact at %s m/s" % speed)
