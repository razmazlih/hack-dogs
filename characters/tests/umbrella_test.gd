## godot --headless --script res://characters/tests/umbrella_test.gd
extends SceneTree

const Actor := preload("res://characters/actor.gd")
const DT := 1.0 / 30.0
var _failed := false
var _clearance := INF
var _shaft := INF
var _coverage := 0.0


func _initialize() -> void:
    _run.call_deferred()


func _check(ok: bool, message: String) -> void:
    if not ok and not _failed:
        push_error(message)
        _failed = true


func _run() -> void:
    for id in [-1, 0, 1, 2, 6, 7, 21, 34, 36, 41]:
        _walk(id)
    print("Umbrella clearance in metres. Shaft %.3f, frame %.3f, crown offset %.3f" % [_shaft, _clearance, _coverage])
    _check(_shaft > .015, "Shaft touched the head")
    _check(_clearance > .01, "A rib touched the hair")
    _check(_coverage < .49, "Crown outside canopy")
    quit(1 if _failed else 0)


func _walk(id: int) -> void:
    var actor := Actor.new()
    root.add_child(actor)
    actor.setup(id)
    var rig := actor.find_child("Skeleton3D", true, false) as Skeleton3D
    var head := rig.find_bone("Head")
    var wrist := rig.find_bone("HandR")
    var points := _head_vertices(rig)
    _check(not points.is_empty(), "No head vertices to measure")
    for frame in 66:
        actor.rotation.y = .12 * frame
        actor.umbrella(true)
        actor.gaze(actor.eye_position() + actor.global_basis * Vector3(1, .08, -1.1))
        var speed := 1.62 if frame > 15 else 0.0
        actor.travel(Vector2(0, 1), 2.4 if frame > 30 else -2.4)
        actor.animate(DT, speed, "ground", false)
        var cover := rig.get_node_or_null("Umbrella") as MeshInstance3D
        if id <= 0:
            _check(cover == null, "Umbrella on courier or performer")
            continue
        if frame < 6:
            continue
        _check(cover != null and cover.visible, "Expected a raised umbrella")
        if cover == null:
            break
        _check(cover.mesh.get_surface_count() == 1, "Split umbrella mesh")
        var handle := rig.get_bone_global_pose(wrist) * Vector3(-.035, -.071, -.007)
        _check(handle.distance_to(cover.position) < .002, "Handle slipped out of grip")
        var pose := cover.transform.affine_inverse() * rig.get_bone_global_pose(head)
        var spread: float = .055 + .945 * cover.material_override.get_shader_parameter("extent")
        var crown := pose * Vector3(0, .195, 0)
        if spread > .999:
            _coverage = maxf(_coverage, Vector2(crown.x, crown.z).length())
        for vertex in points:
            var p := pose * vertex
            var r := Vector2(p.x, p.z).length()
            _shaft = minf(_shaft, r - .006)
            if r > .568 * spread:
                continue
            # Conservative lower envelope of the deploying cloth and inner spokes.
            var t := r / (.53 * spread)
            var drop := lerpf(.61 * t, .20 * t * t + .037 * t, spread * spread)
            var ceiling := minf(.835 - drop, .587 + .58 * r)
            _clearance = minf(_clearance, ceiling - p.y)
    if id > 0:
        var prop := rig.get_node_or_null("Umbrella") as MeshInstance3D
        if prop:
            for frame in 20:
                actor.umbrella(false)
                actor.animate(DT, 1.4, "ground", false)
            _check(not prop.visible, "Umbrella stayed open in shelter")
            for state in ["talk", "react", "drive", "jump", "climb", "ground"]:
                for frame in 25:
                    actor.umbrella(true)
                    actor.animate(DT, 1.4, "ground", false)
                _check(prop.visible, "Failed to reopen umbrella")
                actor.umbrella(true)
                actor.animate(DT, 0., state, state == "ground")
                _check(not prop.visible, "Umbrella interfered with %s" % state)
    actor.free()


## Rigid head samples include the resident's hairstyle, hat and glasses.
func _head_vertices(rig: Skeleton3D) -> PackedVector3Array:
    var body := rig.get_node("Silhouette") as MeshInstance3D
    var arrays := body.mesh.surface_get_arrays(0)
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
    var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
    var points := PackedVector3Array()
    for bind in body.skin.get_bind_count():
        if body.skin.get_bind_name(bind) != &"Head":
            continue
        var local := body.skin.get_bind_pose(bind)
        for i in range(0, vertices.size(), 4):
            if bones[i * 4] == bind and weights[i * 4] > .95:
                points.append(local * vertices[i])
    return points
