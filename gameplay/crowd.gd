extends Node3D
## Short routes through the shopfronts and along the water, plus longer city walks.
const Cast = preload("res://gameplay/residents.gd")
const STOPS := [
    Vector2(-89,16), Vector2(-86,7), Vector2(-90,-10), Vector2(-86,36), Vector2(-90,43),
    Vector2(-89,-42),Vector2(-87,-57),Vector2(-90,-68),Vector2(-87,65),Vector2(-89,32),
    Vector2(-61,-19),Vector2(-29,-7),Vector2(-7,-31),Vector2(-87,109),Vector2(-89,-99),
    Vector2(7,-45),Vector2(32,-59),Vector2(61,-13),Vector2(75,29),Vector2(109,7),
    Vector2(-86,-27),Vector2(-89,-20),Vector2(-61,-47),Vector2(-42,7),Vector2(-7,44),
    Vector2(-61,21),Vector2(-29,59),Vector2(7,38),Vector2(47,7),Vector2(-86,19),
    Vector2(-80.96,21.31),Vector2(-80.96,15.18),Vector2(-80.96,-7.53),
    Vector2(-96.06,-8.4),Vector2(-96.06,6.77),Vector2(-80.96,2.1),
    Vector2(-104.5,12.6),Vector2(-104.5,49),Vector2(-18,7),
    Vector2(-7,13),Vector2(61,23),Vector2(-48,-7)
]
# The yaw faces outwards from each counter. The gap between worktop and
# shelves is narrow, so the people serving here never wander into the display.
const SELLERS := {30:PI*.5,31:PI*.5,32:PI*.5,33:-PI*.5,34:-PI*.5,35:PI*.5}
# Use walkers on separate stretches of pavement so the canopies have
# room to unfold. Hands stay free during phone calls and staged scenes.
const WITH_UMBRELLA := [2,4,6,7,8,10,11,13,14,16,17,18,23,25,26,28,29,36,37,39,41]
var crossings := preload("res://gameplay/crossings.gd").new()
var raining := false
var under_roof: Callable
var devices: Array[Dictionary] = []
var _people: Array[Dictionary] = []
var _modes := {}
var _outcomes := {}
var _shadow: PlaneMesh
var _time := 0.
var _frame := 0
var _last_glance := ""

func build(actor_type: Script) -> void:
    _shadow = _make_shadow()
    for i in Cast.PEOPLE.size():
        var parent := Node3D.new()
        add_child(parent)
        var home: Vector2 = STOPS[i]
        parent.position = Vector3(home.x,.027,home.y)
        parent.name = Cast.id_for(i)
        var actor = actor_type.new()
        parent.add_child(actor)
        actor.setup(i)
        actor.rotation.y = PI+.194 if i==0 else (i*3.052+.29)
        if SELLERS.has(i): actor.rotation.y = SELLERS[i]
        var blob := MeshInstance3D.new()
        blob.mesh = _shadow
        blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        parent.add_child(blob)
        var profile := Cast.profile(i)
        var id := Cast.id_for(i)
        devices.append({"id":id, "kind":"person", "node":parent, "offset":1.39,
            "name":profile.name, "zone":profile.role, "profile":profile})
        _modes[id] = 0
        _people.append({"id":id, "body":parent,"actor":actor, "home":parent.position,
            "direction":_route(home), "sign":1 if i%2==0 else -1,
            "reach":8.+fmod(i*6.7,14.), "wait":float(i%5)*.82, "step":0.,
            "shock":0., "looking":null, "unseen":0.0,"swerve":Vector3.ZERO})
        crossings.connect_route(i,_people[i])

func _route(home: Vector2) -> Vector3:
    if home.x < -75 or home.x in [-61.,-7.,7.,61.,75.,129.]:
        return Vector3.FORWARD
    return Vector3.RIGHT

func _make_shadow() -> PlaneMesh:
    var mesh := PlaneMesh.new()
    mesh.size = Vector2(1.11,.75)
    var mat := StandardMaterial3D.new()
    var gradient := Gradient.new()
    gradient.colors = PackedColorArray([Color(.032,.013,.058,.65),Color(.025,.012,.055,.0)])
    var shade := GradientTexture2D.new()
    shade.gradient = gradient
    shade.width = 32
    shade.height = 32
    shade.fill = GradientTexture2D.FILL_RADIAL
    shade.fill_from = Vector2(.5,.5)
    shade.fill_to = Vector2(1.,.5)
    mat.albedo_texture = shade
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mesh.material = mat
    return mesh

func set_story(i: int, choice: int, site: Node3D) -> void:
    # Use the actual residents, so scanning still reaches the same person on stage or aboard.
    var main_pose: String = Cast.CASES[i].choices[choice][3]
    match i:
        0:
            _place(0,site,Vector3(.07,.375,.284),.06,main_pose)
            _place(1,site,Vector3(-1.23,.024,1.81),2.43,"talk",true)
            _place(2,site,Vector3(1.85,.024,2.02),-2.48,"dance" if choice==0 else "ground")
        1:
            var mark: Vector3 = [Vector3(-2.19,1.26,1.32),Vector3(-1.07,1.26,.03),Vector3(-2.42,1.26,.78)][choice]
            _place(5,site,mark,.1,main_pose)
            _place(6,site,Vector3(-4.58,1.26,1.29) if choice==0 else Vector3(-4.2,1.26,.02),
                .79,"dance" if choice==0 else "ground")
        2:
            _place(10,site,Vector3(-1.79,.025,1.41),1.48,main_pose,choice==0)
            _place(11,site,Vector3(1.98,.025,1.42),-2.16,"talk")
        3:
            _place(15,site,Vector3(-1.13,.025,1.24),1.24,main_pose)
            _place(16,site,Vector3(1.12,.025,1.17),-1.38,"dance" if choice==0 else "talk")
            _place(17,site,Vector3(-2.21,.025,1.49),2.07,"ground")
        4:
            _place(20,site,Vector3(-.92,.025,1.37),1.33,main_pose)
            _place(21,site,Vector3(1.31,.025,1.48),-1.24,"talk")
        5:
            _place(25,site,Vector3(-1.41,.025,1.22),.94,main_pose)
            _place(26,site,Vector3(1.73,.025,1.28),-1.71,"talk" if choice==2 else "dance",choice==2)

func _place(i: int, site: Node3D, at: Vector3, yaw: float, pose: String, device:=false) -> void:
    var p := _people[i]
    p.shock = 0.
    crossings.retire(i)
    p.body.global_position = site.to_global(at)
    p.actor.rotation.y = site.global_rotation.y + PI + yaw
    _outcomes[i] = {"site":site, "at":at, "yaw":PI+yaw, "pose":pose, "device":device}

func apply_device(id: String, mode: int) -> void:
    _modes[id] = mode
    if mode != 0:
        var person: Dictionary = _people[int(id.get_slice("_",1))]
        person.shock = 0.

func notice(at: Vector3, radius := 9.) -> void:
    for p in _people:
        if p.body.position.distance_squared_to(at) < radius*radius:
            p.shock = 1.4+.6*absf(sin(at.x))
            p.looking = at

## Exchange glances only with people in the same physical space. The camera can
## peek around a corner, so scanner visibility alone cannot establish sight.
func meet_eyes(visitor, preferred: String) -> String:
    var origin: Vector3 = visitor.eye_position()
    var forward: Vector3 = -visitor.global_basis.z
    var best := 999.
    var target := ""
    var point := Vector3.ZERO
    for p in _people:
        var body: Node3D = p.body
        if origin.distance_squared_to(body.position)>48.: continue
        var eye: Vector3 = p.actor.eye_position()
        var distance := origin.distance_to(eye)
        if distance<.27 or distance>6.5: continue
        var ray := (eye-origin)/distance
        var score := distance + 2.2*(1.-ray.dot(forward))
        if p.id==preferred: score-=1.48
        if p.id==_last_glance: score-=.74
        var watches := distance < 4.3 and ray.dot(p.actor.global_basis.z) > -.035
        var noticed := score < best and ray.dot(forward) > .09
        if not (watches or noticed): continue
        var query := PhysicsRayQueryParameters3D.create(origin,eye,3)
        if not get_world_3d().direct_space_state.intersect_ray(query).is_empty(): continue
        if watches:
            p.actor.gaze(origin,1.-smoothstep(2.1,4.3,distance))
        if noticed:
            point=eye
            best=score
            target=p.id
    _last_glance=target
    if target!="":
        visitor.gaze(point,1.-smoothstep(3.1,6.5,origin.distance_to(point)))
    return target

func set_signal(centre: Vector3, phase: int, remaining: float) -> void:
    crossings.set_signal(centre,phase,_time+remaining)

func tick(dt: float, camera_position: Vector3, observer: Vector3) -> void:
    _time += dt
    _frame += 1
    for i in _people.size():
        var p := _people[i]
        var body: Node3D = p.body
        var casting: Dictionary = _outcomes.get(i,{})
        if not casting.is_empty():
            body.global_position = casting.site.to_global(casting.at)
            p.actor.rotation.y = casting.site.global_rotation.y + casting.yaw
        var distance := camera_position.distance_squared_to(body.position)
        var draw := distance < 185.*185.
        if body.visible != draw:
            body.visible = draw
        var walking := true
        var cell := false
        var pose := "ground"
        var mode: int = _modes[p.id]
        var look := Vector3.ZERO
        p.shock = maxf(0.,p.shock-dt)
        if mode:
            pose = ["ground","talk","dance","react"][mode]
            cell = mode in [1,3]
            walking = false
        elif not casting.is_empty():
            walking = false
            pose = casting.pose
            cell = casting.device
        elif p.shock>0:
            pose = "react"
            walking = false
            if p.looking is Vector3:
                look = p.looking-body.position
        elif i==0:
            pose = "sing"
            walking = false
            look = Vector3(.17,0,1.)
        elif SELLERS.has(i):
            walking = false
            var face: float = SELLERS[i]
            var person := observer-body.position
            var counter := Vector3.FORWARD.rotated(Vector3.UP,face)
            if person.length_squared()<25. and person.dot(counter)>1.:
                look = counter.lerp(person.normalized(),.57)
                pose = "talk" if fposmod(_time+i,5.3)<2.84 else "serve"
            else:
                var cycle := fposmod(_time+i*1.85,13.7)
                look = counter.rotated(Vector3.UP,.22*sin(cycle*.92))
                pose = "serve" if cycle<8.4 else "ground"
                cell = cycle>10.3
        elif observer.distance_squared_to(body.position)<3.35:
            walking = false
            look = observer-body.position
            if (observer-body.position).length_squared()<.815:
                if look.length_squared()>.001:
                    var offset := -Vector3(look.x,0,look.z).normalized()*.79*dt
                    var proposed := body.position + offset
                    if proposed.distance_squared_to(p.home+p.direction*p.step)<.14:
                        body.position = proposed
        elif p.wait > 0:
            walking = false
            p.wait -= dt
            pose = "talk" if i%3!=2 else "ground"
            cell = i%3==0
            if body.position.x < -83. and body.position.x > -94.:
                # From the lane one may pause to listen to Lia or inspect the goods.
                var stage: Vector3 = _people[0].body.position-body.position
                if stage.length_squared()<125. and i!=29:
                    look = stage
                else:
                    look = Vector3.RIGHT if body.position.x>-88. else Vector3.LEFT
                if not cell: pose = "ground"
        var pace := 0.
        if walking:
            pace = 1.02+fmod(i*.81,.58)
            var crossing := crossings.route(i)
            if crossing: pace=crossings.speed(crossing,p,_time,pace)
            var next: float = p.step+p.sign*dt*pace
            var bounds := Vector2(-p.reach,p.reach)
            if crossing: bounds=crossing.bounds
            # End the neighbouring route on the pavement before the corner.
            if i==10: bounds=Vector2(-6.1,13.95)
            if next<bounds.x or next>bounds.y:
                p.sign *= -1
                p.wait = 2.9+fmod(float(i)*3.89,5.7)
            p.step = next
            look = p.direction*p.sign
            if pace==0.: look=look.rotated(Vector3.UP,.57*sin(_time*2.38+i))
            var dest: Vector3 = p.home+p.direction*next
            var dodge := _pass_people(body,look)
            p.swerve = p.swerve.lerp(dodge,1.-exp(-5.2*dt))
            body.position = body.position.move_toward(dest+p.swerve,pace*dt*1.16)
        var old_yaw: float = p.actor.rotation.y
        if look.length_squared()>.0005:
            p.actor.rotation.y = lerp_angle(p.actor.rotation.y,atan2(-look.x,-look.z),1.-exp(-7.*dt))
        p.unseen += dt
        var every := 1 if distance<846. else (3 if distance<4650. else 9)
        if draw and (_frame+i)%every==0:
            var steer := angle_difference(old_yaw,p.actor.rotation.y)/maxf(dt,.001)
            p.actor.travel(Vector2(0,1),steer)
            var cover := raining and pose=="ground" and not cell and casting.is_empty() and i in WITH_UMBRELLA
            if cover and under_roof.is_valid(): cover = not under_roof.call(body.global_position)
            devices[i].canopy = cover
            p.actor.umbrella(cover)
            p.actor.animate(minf(.17,p.unseen),pace,pose,cell)
            p.unseen=0.

func _pass_people(body: Node3D, heading: Vector3) -> Vector3:
    # Anticipate crossing paths, passing on the right. An approaching pair
    # therefore chooses opposite sides without having to move the other actor.
    var side := heading.cross(Vector3.UP)
    var lateral := 0.
    for p in _people:
        if p.body==body: continue
        var delta: Vector3 = p.body.position-body.position
        if delta.length_squared()>4.4: continue
        var along := delta.dot(heading)
        if along<-.36 or along>1.92: continue
        var gap := delta.dot(side)
        if absf(gap)>.89: continue
        var weight := smoothstep(-.36,.03,along)*(1.-smoothstep(.61,1.92,along))
        var urge := minf(.68,.9-absf(gap))*weight
        if absf(urge)>absf(lateral): lateral = -urge if gap>.045 else urge
    return side*lateral
