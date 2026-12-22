extends CharacterBody3D
## Third person foot motor. Yaw is shared with the rig, never read back from the mesh.
const START := Vector3(-88,.045,24)
const WALK := 3.04
const RUN := 7.9
const HEIGHT := 1.79
const RADIUS := .322
var actor
var _shadow: MeshInstance3D
var _body: CollisionShape3D
var _climb_time := 0.0
var _climb_duration := 0.0
var _lip := Vector3.ZERO
var _grip_offset := Vector3.ZERO
var _top_normal := Vector3.UP
var _start := Vector3.ZERO
var _finish := Vector3.ZERO
var _jump_buffer := 0.0
var _grace := 0.0
var _grounded := false
var _ground_pos := START
var stride_speed := 0.0
var driving := false
var state := "ground"
signal landed

func build(visual: Node3D) -> void:
    name = "Courier"
    position = START
    collision_layer = 4
    collision_mask = 1 | 2
    floor_snap_length = .35
    floor_max_angle = deg_to_rad(52)
    safe_margin = .018
    _body = CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = RADIUS
    capsule.height = HEIGHT
    _body.shape = capsule
    _body.position.y = HEIGHT*.5
    add_child(_body)
    actor = visual
    add_child(actor)
    actor.setup(-1)
    _contact_shadow()

func _contact_shadow() -> void:
    var ramp := Gradient.new()
    ramp.offsets = PackedFloat32Array([0.,.49,1.])
    ramp.colors = PackedColorArray([Color(.021,.012,.04,.55), Color(.028,.015,.043,.29), Color(.025,.017,.045,0.)])
    var texture := GradientTexture2D.new()
    texture.gradient = ramp
    texture.fill = GradientTexture2D.FILL_RADIAL
    texture.fill_from = Vector2(.5,.5)
    texture.fill_to = Vector2(1.,.5)
    texture.width = 64
    texture.height = 64
    var mat := StandardMaterial3D.new()
    mat.albedo_texture = texture
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    var foot := PlaneMesh.new()
    foot.size = Vector2(1.23,.95)
    foot.material = mat
    _shadow = MeshInstance3D.new()
    _shadow.mesh = foot
    _shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _shadow.position.y=.021
    add_child(_shadow)

func jump() -> void:
    if not driving and _climb_time <= 0:
        _jump_buffer = .16

func sit() -> void:
    driving = true
    visible = false
    velocity = Vector3.ZERO
    _body.set_deferred("disabled",true)
    _jump_buffer = 0
    _climb_time = 0

func stand(at: Vector3) -> void:
    driving = false
    visible = true
    _body.set_deferred("disabled",false)
    position = at
    velocity = Vector3.ZERO
    _climb_time = 0
    stride_speed = 0
    state = "ground"

func _ray(a: Vector3, b: Vector3) -> Dictionary:
    return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,3,[get_rid()]))

func _free(point: Vector3) -> bool:
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = _body.shape
    query.transform = Transform3D(Basis.IDENTITY,point+Vector3.UP*(HEIGHT*.5+.055))
    query.collision_mask = 3
    query.exclude = [get_rid()]
    return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func exit_at(car: Node3D, preferred := Vector3.INF) -> void:
    if preferred.is_finite():
        var floor_hit := _ray(preferred+Vector3.UP*.84,preferred-Vector3.UP*.62)
        if not floor_hit.is_empty() and floor_hit.normal.y>.65 and _free(floor_hit.position):
            stand(floor_hit.position+Vector3.UP*.026)
            return
    for delta in [Vector3(-1.86,0,0),Vector3(1.86,0,0), Vector3(0,0,3.37),Vector3(0,0,-3.37)]:
        var p: Vector3 = car.global_position + car.global_basis.orthonormalized()*delta
        var hit := _ray(p+Vector3.UP*1.26,p-Vector3.UP*3.24)
        if not hit.is_empty() and hit.normal.y > .65 and _free(hit.position):
            stand(hit.position+Vector3.UP*.045)
            return
    stand(_ground_pos if _free(_ground_pos) else START)

func safe_start(at: Vector3) -> void:
    if at.is_finite() and at.x >= -115 and at.x < 149 and absf(at.z) < 149 and at.y < 80:
        var hit := _ray(at+Vector3.UP*.57,at-Vector3.UP*1.36)
        if not hit.is_empty() and hit.normal.y > .65 and _free(hit.position):
            _ground_pos = hit.position + Vector3.UP*.03
            stand(_ground_pos)
            return
    stand(START)

func last_floor() -> Vector3:
    return _ground_pos

func _mantle(direction: Vector3) -> bool:
    var chest := global_position+Vector3.UP*.65
    var front := _ray(chest,chest+direction*1.39)
    if front.is_empty() or absf(front.normal.y) > .49:
        return false
    var ledge: Vector3 = front.position + direction*.52
    var top := _ray(ledge+Vector3.UP*2.03,ledge-Vector3.UP*.3)
    if top.is_empty() or top.normal.y < .69:
        return false
    # A cabinet may hold a pair of shoes, but not a full stride. Check
    # for support past the toe before committing to the deeper landing.
    var toe: Vector3 = top.position + direction * .316
    var support := _ray(toe + Vector3.UP * .15, toe - Vector3.UP * .15)
    if support.is_empty():
        var center: Vector3 = top.position - direction * .225
        var shallow := _ray(center + Vector3.UP * .12, center - Vector3.UP * .12)
        if not shallow.is_empty() and shallow.normal.y >= .69 and _free(shallow.position):
            top = shallow
    var dest: Vector3 = top.position + Vector3.UP*.044
    if dest.y - global_position.y < .52 or not _free(dest):
        return false
    var lift := Vector3(position.x,dest.y,position.z)
    if not _ray(position+Vector3.UP*1.72,lift+Vector3.UP*1.77).is_empty():
        return false
    if not _ray(lift+Vector3.UP*.4,dest+Vector3.UP*.4).is_empty():
        return false
    # Face the wall, even on a diagonal approach. Project the chest hit
    # onto the top plane, so both hands can stay anchored as the hips rise.
    var outward: Vector3 = front.normal.slide(Vector3.UP).normalized()
    _top_normal = top.normal
    _lip = front.position
    # The roof contact on a car sits inside the door, below the roof crown.
    _grip_offset = Vector3(0, -.023, -.13) if (top.collider.collision_layer & 2) != 0 else Vector3.ZERO
    _lip.y += _top_normal.dot(top.position - _lip) / _top_normal.y
    _start = position
    _finish = dest
    _climb_duration = .625 + .355 * smoothstep(.90, 2.14, dest.y - position.y)
    _climb_time = _climb_duration
    velocity = Vector3.ZERO
    actor.rotation.y = atan2(outward.x, outward.z)
    return true


func _climb(dt: float) -> void:
    _climb_time = maxf(0, _climb_time - dt)
    var t := 1.0 - _climb_time / _climb_duration
    # Close the gap before transferring weight over the planted hands.
    # Keep the camera's movement smooth while the rig crouches and extends.
    var reach := smoothstep(.0, .34, t)
    var across := smoothstep(.35, .98, t)
    var near: Vector3 = _lip + actor.basis.z * .422
    position = _start.lerp(near, reach).lerp(_finish, across)
    var thrust := maxf(0.0, _finish.y - _start.y - .92)
    position.y = lerpf(_start.y + thrust * reach, _finish.y, smoothstep(.21, .96, t))
    _shadow.visible = false
    state = "climb"
    actor.mantle(t, actor.to_local(_start), actor.to_local(_lip),
            actor.to_local(_finish - Vector3.UP * .044), actor.global_basis.inverse() * _top_normal, _grip_offset)
    actor.animate(dt, 0, state, false)


func step(dt: float, stick: Vector2, yaw: float, running: bool, phone: bool, scanning: bool) -> void:
    if driving:
        return
    var heading := Basis(Vector3.UP,yaw)
    var move := heading*Vector3(stick.x,0,-stick.y)
    if _climb_time > 0:
        _climb(dt)
        return
    _grace = .135 if is_on_floor() else maxf(0,_grace-dt)
    if _jump_buffer > 0:
        _jump_buffer -= dt
        var direction: Vector3 = move.normalized() if move.length()>.2 else -actor.basis.z
        if _mantle(direction):
            _jump_buffer = 0
            return
        if _grace > 0.0:
            _jump_buffer = 0
            _grace = 0
            velocity.y = 7.22
    if not is_on_floor():
        velocity.y = maxf(velocity.y-18.*dt,-33.)
    var max_speed := RUN if running else WALK
    var accel := 29.0 if is_on_floor() else 12.0
    velocity.x = move_toward(velocity.x,move.x*max_speed,accel*dt)
    velocity.z = move_toward(velocity.z,move.z*max_speed,accel*dt)
    var wish_yaw: float = actor.rotation.y
    if scanning:
        wish_yaw = yaw
    elif move.length() > .078:
        wish_yaw = atan2(-move.x,-move.z)
    var before_turn: float = actor.rotation.y
    actor.rotation.y = lerp_angle(actor.rotation.y,wish_yaw,1.-exp(-15.*dt))
    var falling_speed := velocity.y
    move_and_slide()
    position.x = clampf(position.x,-115.27,148.8)
    position.z = clampf(position.z,-148.8,148.8)
    if position.y < -4.0 or not position.is_finite():
        stand(_ground_pos)
    if is_on_floor():
        if not _grounded and falling_speed < -5.2:
            landed.emit()
        _ground_pos = position
    _grounded = is_on_floor()
    _shadow.visible = _grounded
    _shadow.rotation.y = actor.rotation.y
    state = "ground" if _grounded else "jump"
    var v := get_real_velocity()
    stride_speed = lerpf(stride_speed,Vector2(v.x,v.z).length(),1.0-exp(-19.0*dt))
    var local: Vector3 = actor.basis.inverse()*v
    var yaw_speed := angle_difference(before_turn,actor.rotation.y)/maxf(.001,dt)
    actor.travel(Vector2(local.x,-local.z).normalized(),yaw_speed)
    actor.animate(dt,stride_speed,state,phone)
