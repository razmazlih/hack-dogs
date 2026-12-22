extends RefCounted
## Each path follows the centre of a painted zebra crossing. Distances are
## signed metres along the resident's existing walkway, measured from home.
const ROUTES := {
    17:[Vector2i(68,0),-23.,17.5], 22:[Vector2i(-68,-66),-9.8,30.5],
    25:[Vector2i(-68,0),-17.,31.], 39:[Vector2i(0,0),-10.45,22.6],
    41:[Vector2i(-68,0),-27.2,12.]
}
const KERB := 6.38
const MIN_PACE := 1.78
const YIELD_ZONE := 8
const PERSON := 16
var _signals: Dictionary[Vector2i,Vector2] = {}
var _lanes := {}

class Lane:
    var intersection: Vector2i
    var axis: int
    var mid: float
    var bounds: Vector2
    var gate: StaticBody3D
    var pedestrian: StaticBody3D
    var clear: PhysicsShapeQueryParameters3D
    var ahead: PhysicsShapeQueryParameters3D
    var last_check := 0.
    var entering := false
    var count := 0

func set_signal(centre: Vector3, phase: int, until: float) -> void:
    _signals[Vector2i(roundi(centre.x),roundi(centre.z))]=Vector2(phase,until)

func _block(parent: Node3D, label: String, at: Vector3, layer: int, shape: Shape3D) -> StaticBody3D:
    var block:=StaticBody3D.new()
    block.name=label
    block.collision_layer=layer
    block.collision_mask=0
    block.position=at
    parent.add_child(block)
    var hit:=CollisionShape3D.new()
    hit.shape=shape
    block.add_child(hit)
    return block

func _probe(span: Vector3, centre: Vector3) -> PhysicsShapeQueryParameters3D:
    var box:=BoxShape3D.new()
    box.size=span
    var probe:=PhysicsShapeQueryParameters3D.new()
    probe.collision_mask=2
    probe.shape=box
    probe.transform=Transform3D(Basis.IDENTITY,centre)
    return probe

func connect_route(index: int, person: Dictionary) -> void:
    if not ROUTES.has(index): return
    var spec: Array=ROUTES[index]
    var lane:=Lane.new()
    lane.intersection=spec[0]
    lane.bounds=Vector2(spec[1],spec[2])
    var heading: Vector3=person.direction
    lane.axis=0 if heading.x!=0 else 1
    var centre:=Vector3(lane.intersection.x,0.,lane.intersection.y)
    lane.mid=(centre-person.home).dot(heading)
    person.sign=signi(int(lane.mid))
    var mark: Vector3=person.home+heading*lane.mid+Vector3.UP*.81
    var shape:=BoxShape3D.new()
    shape.size=Vector3(10.74,1.25,1.74) if lane.axis==0 else Vector3(1.74,1.25,10.74)
    # Autonomous traffic reserves a stopping gap across the zebra. The
    # piloted vehicle interacts with the pedestrian capsule only.
    lane.gate=_block(person.body.get_parent(),"Yield_%02d"%index,mark,0,shape)
    var capsule:=CapsuleShape3D.new()
    capsule.radius=.337
    capsule.height=1.67
    lane.pedestrian=_block(person.body,"StreetContact",Vector3.UP*.86,PERSON,capsule)
    lane.clear=_probe(shape.size+Vector3(1.2,0.,1.2),mark)
    lane.ahead=_probe(Vector3(.81,1.39,.81),mark)
    _lanes[index]=lane

func retire(index: int) -> void:
    if not _lanes.has(index): return
    var lane: Lane=_lanes[index]
    lane.gate.collision_layer=0
    lane.pedestrian.collision_layer=0
    _lanes.erase(index)

func route(index: int) -> Lane: return _lanes.get(index)

func speed(lane: Lane, person: Dictionary, now: float, cruise: float) -> float:
    var along: float=(person.step-lane.mid)*person.sign
    if lane.entering and along>=KERB:
        lane.gate.collision_layer=0
        lane.entering=false
        lane.count+=1
    if along>=KERB or along< -KERB-1.1: return cruise
    var pace:=maxf(cruise,MIN_PACE+.16*absf(sin(lane.mid)))
    if not lane.entering:
        if along< -KERB: return minf(cruise,(-KERB-along)*9.+.14)
        var light: Vector2=_signals.get(lane.intersection,Vector2(3,INF))
        if light.x<2. and light.x!=lane.axis: return 0.
        if light.y-now < (KERB-along)/pace+.15 or now<lane.last_check: return 0.
        lane.last_check=now+.15
        if not lane.gate.get_world_3d().direct_space_state.intersect_shape(lane.clear,1).is_empty():
            return 0.
        lane.entering=true
        lane.gate.collision_layer=YIELD_ZONE
    # Keep walking if the light changes after stepping off the kerb. A
    # manually parked car on the way, however, should never be walked through.
    var next: Vector3=person.body.global_position+Vector3.UP*.8+person.direction*person.sign*.344
    lane.ahead.transform=Transform3D(Basis.IDENTITY,next)
    if not lane.gate.get_world_3d().direct_space_state.intersect_shape(lane.ahead,1).is_empty():
        return 0.
    return pace
