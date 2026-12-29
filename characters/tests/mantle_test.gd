## godot --headless --fixed-fps 60 --script res://characters/tests/mantle_test.gd
## Run the actual motor and rig over a counter, vehicle hull and street furniture.
extends SceneTree

const Walker := preload("res://controls/walker.gd")
const Actor := preload("res://characters/actor.gd")
const DT := 1.0 / 60.0
var walker := Walker.new()
var rig: Skeleton3D
var failed := false


func _init() -> void:
    _run.call_deferred()


func _check(ok: bool, message: String) -> void:
    if not ok and not failed:
        failed = true
        push_error(message)


func _box(center: Vector3, size: Vector3, layer := 1, slope := .0) -> void:
    var body := StaticBody3D.new()
    var col := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    col.shape = shape
    body.add_child(col)
    body.position = center
    body.rotation.z = slope
    body.collision_layer = layer
    root.add_child(body)


func _point(joint: String) -> Vector3:
    return rig.to_global(rig.get_bone_global_pose(rig.find_bone(joint)).origin)


func _run() -> void:
    _box(Vector3(0, -.10, 0), Vector3(24, .2, 20))
    _box(Vector3(-6, .40, -.48), Vector3(2, .8, .96))
    _box(Vector3(-2, .74, -.93), Vector3(4.53, 1.16, 1.86), 2)
    _box(Vector3(2, .745, -.292), Vector3(1.8, 1.49, .584))
    _box(Vector3(2, 1.501, -.292), Vector3(1.84, .079, .638))
    _box(Vector3(6, 1.026, -.3815), Vector3(1.23, 2.052, .763))
    _box(Vector3(0., .25, -6.), Vector3(3., .2, 2.), 1, .14)
    root.add_child(walker)
    walker.build(Actor.new())
    rig = walker.actor.find_child("Skeleton3D", true, false) as Skeleton3D
    await physics_frame
    _climb(-6, .8, .96, .45, .0)
    _climb(-2, 1.32, 1.86, .83, .0, true)
    _climb(2, 1.5405, .611, .65, .23)
    _climb(6, 2.052, .763, 1.25, -.14)
    walker.stand(Vector3(0, .43, -6))
    walker.actor.rotation.y = .76
    for frame in 20:
        walker.step(DT, Vector2.ZERO, .76, false, false, false)
    var ramp_up := Vector3.UP.rotated(Vector3.BACK, .14)
    _check(walker.is_on_floor() and walker._shadow.global_basis.y.dot(ramp_up) > .999,
            "Ground contact missed the ramp under a turned actor")
    walker.stand(Vector3(0, .013, 5))
    for i in 3:
        walker.step(DT, Vector2.ZERO, 0., false, false, false)
    walker.jump()
    walker.step(DT, Vector2.ZERO, 0., false, false, false)
    _check(not walker._shadow.visible, "Shadow followed the jump")
    _check(walker.velocity.y > 0.0 and walker.state == "jump", "Unobstructed jump suppressed")
    walker.free()
    if not failed:
        print("Mantle contacts passed for four ledges, a ramp and a free jump.")
    quit(1 if failed else 0)


func _climb(x: float, height: float, depth: float, gap: float, yaw: float, car := false) -> void:
    walker.stand(Vector3(x, .013, 0) + Basis(Vector3.UP, yaw).z * gap)
    walker.actor.rotation.y = yaw
    for i in 14:
        walker.step(DT, Vector2.ZERO, yaw, false, false, false)
    walker.jump()
    walker.step(DT, Vector2(0, 1), yaw, false, false, false)
    var duration: float = walker._climb_time
    _check(duration > .60 and duration <= 1., "Missing mantle at height %s" % height)
    var lead := Vector3.ZERO
    var trail := Vector3.ZERO
    for i in range(1, 51):
        walker.step(duration / 50., Vector2.ZERO, yaw, false, false, false)
        _check(not walker._shadow.visible, "Shadow followed the mantle")
        if i >= 16 and i <= 21:
            for side in [-1, 1]:
                var wrist := _point("HandL" if side < 0 else "HandR")
                var target := Vector3(x + .28 * side, height + .032, -.026)
                if car:
                    target += Vector3(0, -.023, -.13)
                _check(wrist.distance_to(target) < .009, "Missed hand plant at %s m" % height)
        if i == 34:
            lead = _point("FootL")
            _check(absf(lead.y - height - .087) < .005, "Leading shoe missed top")
        if i >= 34 and i <= 41:
            _check(_point("FootL").distance_to(lead) < .006, "Leading shoe slipped")
        if i == 44:
            trail = _point("FootR")
            _check(absf(trail.y - height - .087) < .005, "Trailing shoe missed top")
        if i >= 44:
            _check(_point("FootR").distance_to(trail) < .006, "Trailing shoe slipped")
    _check(_point("FootL").z > .195 - depth, "Toe overhang at height %s" % height)
    for i in 4:
        walker.step(DT, Vector2.ZERO, yaw, false, false, false)
    _check(walker._shadow.visible, "Ground shadow missing after landing")
    _check(walker.is_on_floor() and absf(walker.position.y - height) < .03, "Unstable landing")
