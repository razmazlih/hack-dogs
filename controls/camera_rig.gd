extends Camera3D
## Camera position is solved behind the shoulder, shortening against geometry.
var yaw := .033
var pitch := -.158
var _manual := 0.0
var _focus := ""
var _user_yaw := yaw
var _user_pitch := pitch
var _look_height := 1.58
var _spacing := 3.69
var _aim := 0.0
var _zoom := 0.0
var _drone := false
var _first := true

func configure() -> void:
    near = .048
    far = 1520.
    keep_aspect = Camera3D.KEEP_HEIGHT
    current = true
    fov = 62.

func reset() -> void:
    yaw = .033
    pitch = -.158
    _first = true

func take_view(id: String, object: Node3D, airborne: bool) -> void:
    if _focus.is_empty():
        _user_yaw = yaw
        _user_pitch = pitch
    _focus = id
    _drone = airborne
    _manual = 0
    yaw = object.global_rotation.y
    pitch = -.277 if airborne else -.197
    _first = true

func return_view() -> void:
    _focus = ""
    yaw = _user_yaw
    pitch = _user_pitch
    _manual = 0
    _first = true

func turn(dt: float, movement: Vector2) -> void:
    if movement.length_squared() > .000001:
        _manual = 1.35
    else:
        _manual = maxf(0.,_manual-dt)
    yaw = wrapf(yaw-movement.x,-PI,PI)
    pitch = clampf(pitch-movement.y,-1.2,.81)

func face(point: Vector3, origin: Vector3) -> void:
    var d := point-origin
    yaw = atan2(-d.x,-d.z)
    pitch = clampf(atan2(d.y,Vector2(d.x,d.z).length()),-.99,.58)
    _manual = 1.5

func _move_camera(dt: float, origin: Vector3, reach: float, offset: float, wanted_fov: float, mask: int) -> void:
    rotation = Vector3(pitch,yaw,0)
    var dest := origin+basis.x*offset+basis.z*reach
    var sweep := dest-origin
    var max_dist := sweep.length()
    if max_dist > .01:
        # Sample either side to avoid clipping through thin posts or walls.
        for k in [-.11,0.,.11]:
            var margin: Vector3 = basis.x*k
            var query := PhysicsRayQueryParameters3D.create(origin+margin,dest+margin,mask)
            var hit := get_world_3d().direct_space_state.intersect_ray(query)
            if not hit.is_empty():
                max_dist = minf(max_dist,maxf(.09,(origin+margin).distance_to(hit.position)-.18))
    _spacing = max_dist if _first or max_dist < _spacing else lerpf(_spacing,max_dist,1.-exp(-8.*dt))
    global_position = origin + sweep.normalized()*_spacing
    fov = wanted_fov if _first else lerpf(fov,wanted_fov,1.-exp(-9.*dt))
    _first = false

func follow(dt: float, player, scan: bool, phone: bool) -> void:
    _aim = lerpf(_aim,1. if scan else 0.,1.-exp(-9.*dt))
    _zoom = lerpf(_zoom,1. if phone else 0.,1.-exp(-8.*dt))
    var h: float = player.global_position.y+1.56
    _look_height = h if _first or absf(_look_height-h)>2. else lerpf(_look_height,h,1.-exp(-19.*dt))
    var origin: Vector3 = player.global_position
    origin.y = _look_height
    var speed := clampf(player.stride_speed/7.9,0,1)
    _move_camera(dt,origin,3.21+.71*speed-1.06*_aim-.97*_zoom,.661+.124*_aim+.17*_zoom,
        54.+9.6*speed-7.*_aim-4.*_zoom,3)
    player.actor.visible = _spacing > .77

func vehicle(dt: float, vehicle_node: Node3D, speed: float) -> void:
    if _manual <= 0 and (_drone or absf(speed) > 1.25):
        yaw = lerp_angle(yaw,vehicle_node.global_rotation.y,1.-exp(-5.8*dt))
        pitch = lerpf(pitch,-.264 if _drone else -.208,1.-exp(-3.*dt))
    var root := vehicle_node.global_position
    root.y += .38 if _drone else 1.49
    _move_camera(dt,root,3.56 if _drone else 6.94,0.,63.+minf(9.0,absf(speed)*.32),1)

func cctv(object: Node3D) -> void:
    global_position = object.global_position-object.global_basis.z.normalized()*.45
    pitch = clampf(pitch,-1.39,.07)
    rotation = Vector3(pitch,yaw,0)
    fov = 71.
    _first = false
