extends SceneTree
## A junction under actual Godot physics. Exercise walking phases and both
## the automatic stopping distance and the driver's narrower collision mask.
const Walks := preload("res://gameplay/crossings.gd")
const Car := preload("res://vehicles/motorcar.gd")
const CROSS := Vector3(-68,0,0)
var errors:=0

func _init() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        push_error(message)
        errors+=1

func run() -> void:
    var walks:=Walks.new()
    var street:=Node3D.new()
    root.add_child(street)
    var walker:=Node3D.new()
    street.add_child(walker)
    var person:={"body":walker,"home":Vector3(-61.,.027,21.),"direction":Vector3.FORWARD,"step":14.64}
    walker.position=person.home+person.direction*person.step
    walks.connect_route(25,person)
    var lane:=walks.route(25)
    var car:=Car.new()
    street.add_child(car)
    car.setup("hatch",Color.RED,8,null,0.)
    car.position=Vector3(-61.,0.,1.83)
    car.rotation.y=PI*.5
    await physics_frame
    walks.set_signal(CROSS,0,12.)
    check(walks.speed(lane,person,1.,1.16)==0.,"Wait on red")
    walks.set_signal(CROSS,1,6.)
    check(walks.speed(lane,person,2.,1.16)==0.,"Too little time to cross")
    walks.set_signal(CROSS,1,INF)
    check(walks.speed(lane,person,3.,1.16)==0.,"Wait for the hatchback")
    car.position=Vector3(-50.,0.,1.83)
    await physics_frame
    check(walks.speed(lane,person,3.21,1.16)>=Walks.MIN_PACE,"Start when clear")
    check(car._forward_clearance(17.)<10.,"Autonomous driver sees the crossing")
    car.request_entry({},{},false,true)
    check(car._forward_clearance(17.)>16.,"Manual steering has no invisible wall")
    walks.set_signal(CROSS,0,INF)
    person.step=19.17
    walker.position=person.home+person.direction*person.step
    await physics_frame
    check(walks.speed(lane,person,5.62,1.16)>=Walks.MIN_PACE,"Finish after the light changes")
    check(car._forward_clearance(17.)<10.,"Driver still sees the actual pedestrian")
    car.request_entry({},{},false,false)
    person.step=27.5
    walker.position=person.home+person.direction*person.step
    await physics_frame
    check(walks.speed(lane,person,10.82,1.16)>0. and lane.count==1,"Reach the far pavement")
    check(car._forward_clearance(17.)>16.,"The car can move again")
    person.sign=-1
    person.step=27.36
    walker.position=person.home+person.direction*person.step
    walks.set_signal(CROSS,2,INF)
    check(walks.speed(lane,person,13.,1.16)>0. and lane.entering,"All-red override allows a crossing")
    walks.retire(25)
    check(walks.route(25)==null and lane.gate.collision_layer==0 and lane.pedestrian.collision_layer==0,
        "Story relocation releases both lanes")
    street.queue_free()
    await process_frame
    print("CROSSING  |  red · changing light · live traffic · player · override · errors = ",errors)
    quit(1 if errors else 0)
