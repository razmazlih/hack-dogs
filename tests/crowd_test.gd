extends SceneTree
## Sample two minutes on a real district. Cheap stand-ins only replace skinning.
const District := preload("res://world/city.gd")
const Crowd := preload("res://gameplay/crowd.gd")
const Residents := preload("res://gameplay/residents.gd")
class StandIn:
    extends Node3D
    var state := ""
    var glances := 0
    var covered := false
    func umbrella(up: bool) -> void: covered=up
    func setup(_id: int) -> void: pass
    func eye_position() -> Vector3: return global_position+Vector3.UP*1.65
    func gaze(_at: Vector3, _weight: float) -> void: glances+=1
    func travel(_direction: Vector2, _yaw_speed: float) -> void: pass
    func animate(_dt: float, _speed: float, pose: String, _phone: bool) -> void:
        state = pose

var broken := {}

func _init() -> void:
    _run.call_deferred()

func _check(ok: bool, key: String, description: String = "") -> void:
    if not ok and not broken.has(key):
        broken[key]=true
        push_error(key+" "+description)

func _run() -> void:
    var district := District.new()
    root.add_child(district)
    district.build()
    var people := Crowd.new()
    root.add_child(people)
    people.build(StandIn)
    await physics_frame
    var probe := PhysicsShapeQueryParameters3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius=.235
    capsule.height=1.63
    probe.shape=capsule
    probe.collision_mask=1
    var state := root.world_3d.direct_space_state
    _check(people.devices.size()==Residents.PEOPLE.size(),"Every resident is registered")
    var visitor := StandIn.new()
    root.add_child(visitor)
    var seller = people._people[31].actor
    visitor.global_position = seller.global_position+Vector3.LEFT*2.6
    visitor.rotation.y = -PI*.5
    _check(people.meet_eyes(visitor, "person_31")=="person_31" and seller.glances==1,
        "Baker and shopper notice each other")
    visitor.rotation.y = PI*.5
    _check(people.meet_eyes(visitor,"person_31")!="person_31", "No backward look")
    visitor.rotation.y=-PI*.5
    var screen := StaticBody3D.new()
    var panel := CollisionShape3D.new()
    panel.shape=BoxShape3D.new()
    panel.shape.size=Vector3(.12,2.8,1.86)
    screen.add_child(panel)
    root.add_child(screen)
    screen.position=visitor.position+Vector3(1.,1.41,0.)
    var looks: int=seller.glances
    await physics_frame
    _check(people.meet_eyes(visitor,"person_31")!="person_31" and seller.glances==looks,
        "Sight line blocked by wall")
    screen.queue_free()
    visitor.queue_free()
    await physics_frame
    var shopper = people._people[29].actor
    var market := Vector3(-86.,1.5,19.)
    people.raining = true
    people.tick(.02, market, market)
    _check(people.devices[29].canopy and shopper.covered and not seller.covered and not people._people[0].actor.covered,
        "Street umbrellas for walkers")
    people.under_roof = func(_pt: Vector3) -> bool: return true
    people.tick(.02,market,market)
    _check(not shopper.covered,"Sheltered under canvas")
    people.under_roof = Callable()
    people.apply_device("person_29",1)
    people.tick(.02,market,market)
    _check(not shopper.covered,"Free a hand for calls")
    people.apply_device("person_29",0)
    people.raining = false
    people.tick(.02,market,market)
    _check(not shopper.covered,"Fold umbrella at end of shower")
    var working := {}
    var traveled := {}
    for step in 1200:
        people.tick(.1,Vector3(-86.,1.5,4.),Vector3(-88.,.03,24.))
        if step%4: continue
        for i in people.devices.size():
            var body: Node3D = people.devices[i].node
            var feet := body.position
            var home: Vector2 = Crowd.STOPS[i]
            var offset := Vector2(feet.x,feet.z).distance_to(home)
            if Crowd.SELLERS.has(i):
                _check(offset<.05,"Left counter "+body.name)
                if people._people[i].actor.state=="serve": working[i]=true
            elif i>0 and offset>4.: traveled[i]=true
            probe.transform = Transform3D(Basis.IDENTITY,feet+Vector3.UP*.89)
            var hits := state.intersect_shape(probe,1)
            if not hits.is_empty():
                _check(false,"Scenery at "+body.name,str(feet)+" "+str(hits[0].collider.name))
            for j in i:
                var other: Node3D = people.devices[j].node
                if feet.distance_squared_to(other.position)<.42*.42:
                    _check(false,"Crowd overlap between %s and %s"%[body.name,other.name],str(feet))
    _check(working.size()==Crowd.SELLERS.size(),"Shopkeepers serving")
    _check(traveled.size()+working.size()+1==people.devices.size(),"Walking routes",str(traveled))
    people.apply_device("person_31",2)
    people.tick(.12,Vector3(-84.,2.,15.),Vector3.ZERO)
    _check(people._people[31].actor.state=="dance","Override bakery work with an invitation")
    people.apply_device("person_31",0)
    people.tick(.12,Vector3(-84.,2.,15.),Vector3.ZERO)
    _check(people._people[31].actor.state!="dance","Resume serving")
    print("CROWD  |  %d walkers · %d sellers · 120 seconds · %d errors"%[traveled.size(),working.size(),broken.size()])
    people.queue_free()
    district.queue_free()
    await process_frame
    quit(1 if not broken.is_empty() else 0)
