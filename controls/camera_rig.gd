extends Camera3D
## Camera position is solved behind the shoulder, shortening against geometry.
var motion := preload("res://controls/camera_motion.gd").new()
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
var in_cabin := false
var cabin_look := Vector2.ZERO
var _first := true

func configure() -> void:
    near = .048
    far = 1520.
    keep_aspect = Camera3D.KEEP_HEIGHT
    current = true
    fov = 62.

func reset() -> void:
    motion.reset()
    yaw = .033
    pitch = -.158
    _first = true

func take_view(id: String, object: Node3D, airborne: bool) -> void:
    motion.reset()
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
    motion.reset()
    _focus = ""
    yaw = _user_yaw
    pitch = _user_pitch
    _manual = 0
    _first = true

func set_cabin(on: bool) -> void:
    motion.reset()
    in_cabin = on
    near = .025 if on else .048
    cabin_look = Vector2.ZERO
    _first = true
    _manual = 0.

func cabin(pose: Transform3D) -> void:
    # Follow suspension and heading in local space. Interpolating a world-space
    # target would let the windshield overtake the camera at high speeds.
    global_transform = pose.orthonormalized()
    yaw = global_rotation.y
    pitch = global_rotation.x
    fov = 70.

func turn(dt: float, movement: Vector2) -> void:
    if movement.length_squared() > .000001:
        _manual = 1.35
    else:
        _manual = maxf(0.,_manual-dt)
    if in_cabin:
        cabin_look = (cabin_look-movement).clamp(Vector2(-.65,-.32),Vector2(.65,.22))
        if _manual<=0.: cabin_look = cabin_look.lerp(Vector2.ZERO,1.-exp(-5.*dt))
        return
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
    var weight:=0. if scan or phone else (1.-_aim)*(1.-_zoom)
    var movement:=motion.walk(dt)*weight
    origin.y = _look_height+movement.y
    var speed := clampf(player.stride_speed/7.9,0,1)
    _move_camera(dt,origin,3.21+.71*speed-1.06*_aim-.97*_zoom,.661+.124*_aim+.17*_zoom,
        54.+9.6*speed-7.*_aim-4.*_zoom,3)
    rotation.z=movement.x
    player.actor.visible = _spacing > .77

func vehicle(dt: float, vehicle_node: Node3D, speed: float) -> void:
    if _manual <= 0 and (_drone or absf(speed) > 1.25):
        yaw = lerp_angle(yaw,vehicle_node.global_rotation.y,1.-exp(-5.8*dt))
        pitch = lerpf(pitch,-.264 if _drone else -.208,1.-exp(-3.*dt))
    var root := vehicle_node.global_position
    root.y += .38 if _drone else 1.49
    _move_camera(dt,root,3.56 if _drone else 6.94,0.,63.+minf(9.0,absf(speed)*.32),1)
    if not _drone:
        var movement:=motion.chase(dt,vehicle_node.global_rotation.y,speed)
        var forward:=cos(angle_difference(vehicle_node.global_rotation.y,yaw))
        rotation.z=movement.x*forward
        rotation.x+=movement.y*forward

func approach_car(dt: float, car: Node3D, walker: Node3D) -> void:
    # Keep both shoes and roof visible when the character passes behind the car.
    var radial:=walker.global_position-car.global_position
    var root:=car.global_position.lerp(walker.global_position,.52)+Vector3.UP*1.27
    if radial.length_squared()>1.:
        yaw=lerp_angle(yaw,atan2(radial.x,radial.z),1.-exp(-7.8*dt))
    pitch=lerpf(pitch,-.312,1.-exp(-6.*dt))
    _move_camera(dt,root,5.55,.18,57.,1)

func boarding(dt: float, car: Node3D, t: float, entering: bool) -> void:
    # Frame the driver's handle. Sweep the camera arm against walls, then
    # settle into the existing chase view as the door catches.
    var finish:=smoothstep(.79,1.,t) if entering else 0.
    var seat:=car.to_global(Vector3(-.78,.859,-.01))
    var root:=seat.lerp(car.global_position+Vector3.UP*1.49,finish)
    var angle:=lerpf(-.997,-.887,t)
    yaw=car.global_rotation.y+angle*(1.-finish)
    pitch=lerpf(-.251,-.197,finish)
    _first=true
    _move_camera(dt,root,lerpf(4.51,6.94,finish),0.,lerpf(43.,63.,finish),1)

func aboard(deck: Node3D, center := false) -> void:
    if center:
        yaw=0.
        pitch=0.
    pitch=clampf(pitch,-1.12,.79)
    global_transform=deck.view(yaw,pitch)
    fov=57.
    _first=false

func cctv(object: Node3D) -> void:
    global_position = object.global_position-object.global_basis.z.normalized()*.45
    pitch = clampf(pitch,-1.39,.07)
    rotation = Vector3(pitch,yaw,0)
    fov = 71.
    _first = false
