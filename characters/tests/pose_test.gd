## After importing, run godot --headless --script res://characters/tests/pose_test.gd
extends SceneTree

const Actor := preload("res://characters/actor.gd")
const Contact := preload("res://characters/contact.gd")
const STATES := ["ground", "jump", "climb", "drive", "sing", "react", "dance", "talk", "serve", "ground"]
var _failed := false


func _initialize() -> void:
    _run.call_deferred()


func _check(ok: bool, message: String) -> void:
    if not ok and not _failed:
        _failed = true
        push_error(message)


func _run() -> void:
    _check(Actor.CAST.size() == preload("res://gameplay/residents.gd").PEOPLE.size(), "Unexpected cast size")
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
        _check((surface.layers & 3) == 3, "Missing world or bounce light layer on actor %d" % variant)
        _check(rig.find_bone("Device") >= 0, "Missing device on actor %d" % variant)
        for joint in Actor.Motion.JOINTS:
            _check(rig.find_bone(joint) >= 0, "Actor %d lacks joint %s" % [variant, joint])
        if _failed:
            break
        var arrays := surface.mesh.surface_get_arrays(0)
        _check_surfaces(variant, rig, arrays[Mesh.ARRAY_TEX_UV2])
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
            _check_travel(actor, rig)
            _check_sling(actor, rig)
            actor.drive(0., .42)
            _check(surface.get_instance_shader_parameter(&"shelter") == 1., "Rain reached the driver's sleeves")
            actor.animate(0., 0., "ground", false)
            _check(surface.get_instance_shader_parameter(&"shelter") == .0, "Rain stayed off after leaving the car")
        elif variant == 0:
            _check_blink(actor, rig)
            _check_singing(actor, rig, surface)
        if variant in [-1, 0, 38]:
            _check_contact(actor, rig)
        actor.free()
        if _failed:
            break
    if not _failed:
        print("Character checks passed for the courier and all %d residents." % Actor.CAST.size())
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


## During stance the ankle travels opposite the character. Use the skeleton's
## actual shoe positions to check both the direction and pace of the stride.
func _check_travel(actor: Node3D, rig: Skeleton3D) -> void:
    var left := rig.find_bone("FootL")
    var right := rig.find_bone("FootR")
    var neck := rig.find_bone("Neck")
    var hips := rig.find_bone("Hips")
    for heading in [Vector2(0, -1), Vector2.RIGHT, Vector2.LEFT, Vector2(-1, 1).normalized()]:
        var previous := Vector3.ZERO
        var contact_frames := 0
        var distance := 0.0
        for frame in 180:
            actor.travel(heading, 0.0)
            actor.animate(1.0 / 120.0, 3.04, "ground", true)
            var shoe := rig.get_bone_global_pose(right).origin
            var other := rig.get_bone_global_pose(left).origin
            _check(shoe.is_finite() and shoe.x - other.x > .095, "Shoes crossed in motion")
            if frame > 60 and shoe.y < .090 and previous.y < .090:
                var sweep := previous - shoe
                distance += Vector2(sweep.x, -sweep.z).dot(heading)
                contact_frames += 1
            previous = shoe
        _check(contact_frames > 6, "Missing stance phase in direction %s" % heading)
        var speed := distance * 120.0 / maxi(1, contact_frames)
        _check(absf(speed - 3.04) < .4, "Foot slip in direction %s" % heading)

    for turn in [3.0, -3.0]:
        var lean := 0.0
        for frame in 120:
            actor.travel(Vector2(0, 1), turn)
            actor.animate(1.0 / 60.0, 5.0, "ground", false)
            if frame >= 60:
                lean += rig.get_bone_global_pose(neck).origin.x - rig.get_bone_global_pose(hips).origin.x
        _check(lean / 60.0 * signf(turn) < -.015, "Expected lean into the turn")


func _check_sling(actor: Node3D, rig: Skeleton3D) -> void:
    var sling := rig.find_bone("Sling")
    _check(sling >= 0, "Missing shoulder attachment")
    if sling < 0:
        return
    var peak := 0.0
    for frame in 90:
        actor.travel(Vector2(0, 1), 0.)
        actor.animate(1.0 / 60.0, 6.0 if frame < 45 else 0.0, "ground", false)
        peak = maxf(peak, rig.get_bone_pose_rotation(sling).get_angle())
    _check(peak > .01 and peak < .14, "Unexpected sling movement")
    _check(rig.get_bone_pose_rotation(sling).get_angle() < .01, "Sling failed to settle")


func _check_blink(actor: Node3D, rig: Skeleton3D) -> void:
    var left := rig.find_bone("LidL")
    var right := rig.find_bone("LidR")
    _check(left >= 0 and right >= 0, "Missing singer eyelids")
    if left < 0 or right < 0:
        return
    var closed := 0
    for frame in 120:
        actor.animate(1.0 / 30.0, 0.0, "sing", false)
        var angle := rig.get_bone_pose_rotation(left).get_angle()
        _check(is_equal_approx(angle, rig.get_bone_pose_rotation(right).get_angle()), "Uneven blink")
        if angle > .77:
            closed += 1
    _check(closed > 0 and closed < 10, "Unexpected blink timing")


func _check_surfaces(id: int, rig: Skeleton3D, coordinates: PackedVector2Array) -> void:
    var face := false
    var cornea := false
    var lid := false
    var grille := false
    for uv in coordinates:
        match roundi(uv.x * 32.):
            12: face = true
            13: cornea = true
            14: lid = true
            16: grille = true
    var animated := rig.find_bone("LidL") >= 0
    _check(face, "Missing facial atlas on actor %d" % id)
    _check(cornea == animated and lid == animated, "Missing eye geometry on actor %d" % id)
    _check(grille == (id == 0), "Microphone mesh on wrong actor")


func _check_singing(actor: Node3D, rig: Skeleton3D, surface: MeshInstance3D) -> void:
    var head := rig.find_bone("Head")
    var jaw := rig.find_bone("Jaw")
    var mic := rig.find_bone("Mic")
    var opened := .0
    var lips_rounded := .0
    var brow_lift := .0
    var breathe := 0
    for frame in 480:
        var side := -1. if frame % 120 < 60 else 1.
        actor.gaze(actor.eye_position() + Vector3(side * 1.34, .18, -1.))
        actor.animate(1./24., .0, "sing", false)
        var lips := rig.get_bone_global_pose(head) * Actor.Motion.LIPS
        var grille := rig.get_bone_global_pose(mic) * Actor.Motion.MIC_GRILLE
        var distance := grille.distance_to(lips)
        _check(distance > .070 and distance < .116, "Mic left the singer's mouth or touched her face")
        var expression: Vector4 = surface.get_instance_shader_parameter(&"expression")
        var angle := rig.get_bone_pose_rotation(jaw).get_angle()
        opened = maxf(opened, angle)
        lips_rounded = maxf(lips_rounded, expression.w)
        brow_lift = maxf(brow_lift, expression.z)
        if angle < .014 and distance > .10:
            breathe += 1
    _check(breathe > 24 and breathe < 165 and opened > .11, "Missing vocal or breathing phase")
    _check(lips_rounded > .70 and brow_lift > .60, "Missing mouth and brow accents")
    for frame in 12:
        actor.animate(1./30., .0, "talk", true)
    _check(rig.get_bone_pose_scale(mic).x < .01, "Mic should clear the phone")


func _check_contact(actor: Node3D, rig: Skeleton3D) -> void:
    var shadow := Contact.new(actor)
    actor.add_child(shadow)
    actor.rotation.y = .82
    var raised := .0
    var planted := 0
    for frame in 84:
        actor.animate(1. / 60., 3.2, "ground", false)
        shadow.follow(.0)
        var heights: Vector4 = shadow.get_instance_shader_parameter(&"lift")
        var sole: Vector4 = shadow.get_instance_shader_parameter(&"left_sole")
        var heel := rig.get_bone_global_pose(rig.find_bone("FootL")) * Contact.HEEL
        var ball := rig.get_bone_global_pose(rig.find_bone("ToeL")) * Contact.BALL
        var heel_mark := shadow.to_global(Vector3(sole.x, heights.x, sole.y))
        var ball_mark := shadow.to_global(Vector3(sole.z, heights.y, sole.w))
        _check(heel_mark.distance_to(rig.to_global(heel)) < .001, "Lost heel contact")
        _check(ball_mark.distance_to(rig.to_global(ball)) < .001, "Lost toe contact")
        raised = maxf(raised, minf(heights.x, heights.y))
        if minf(heights.z, heights.w) < .01:
            planted += 1
    _check(raised > .11 and planted > 8, "Footprint stayed fixed during the gait")
    shadow.follow(35. * 35.)
    _check(shadow.get_instance_shader_parameter(&"lift") == Vector4.ONE, "Foot detail active at distance")
    shadow.follow(4.)
    _check(shadow.get_instance_shader_parameter(&"lift") != Vector4.ONE, "Lost nearby foot detail")
