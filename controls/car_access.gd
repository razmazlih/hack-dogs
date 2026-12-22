extends RefCounted
## Coordinates the on-foot approach, hinged door and safe driver hand-off.
## Remote control and save restoration never run a boarding animation.
const Motion := preload("res://vehicles/boarding.gd")
const Car := preload("res://vehicles/motorcar.gd")
const DURATION := 1.31
enum Phase { IDLE, WALK, ENTER, EXIT }
var phase := Phase.IDLE
var elapsed := 0.
var _id := ""
var _waypoints: Array[Vector3] = []
var _origin := Vector3.ZERO
var _feet := Vector3.ZERO
var _car: Car
var game

func setup(g) -> void:
    game=g

func active() -> bool:
    return phase!=Phase.IDLE

func enter(id: String) -> void:
    if active() or game.mode!="foot": return
    _id=id
    _car=game.grid.devices[id].node
    _origin=_car.global_position
    var walker = game.player
    # Give passing traffic time to clear while we approach from the pavement.
    # A permanent obstruction or a moving target still needs the instant hand-off.
    if walker.state!="ground" or absf(walker.position.y-_origin.y)>.31 or not Motion.clear(_car,false):
        game.take_control(_id,true)
        return
    _feet=game.fleet.boarding_spot(_id)
    game.commands.neutral()
    if _feet.distance_squared_to(walker.global_position)<.39*.39 and Motion.clear(_car):
        _sit(true)
        return
    walker.actor.visible=true
    _waypoints=_route(walker.global_position)
    phase=Phase.WALK
    elapsed=0.

func exit_car() -> void:
    if active(): return
    if game.mode!="drive":
        game.release_control()
        return
    _id=game.remote_id
    _car=game.grid.devices[_id].node
    _feet=game.fleet.boarding_spot(_id)
    if game.camera.in_cabin: game.toggle_cabin()
    if _begin(false,_feet,_car.global_rotation.y): return
    game.release_control()

func _route(start: Vector3) -> Array[Vector3]:
    var local:=_car.to_local(start)
    var x:=_car.half_size.x+.665
    var z:=_car.half_size.z+.668
    var waypoints: Array[Vector3]=[]
    if local.x>-_car.half_size.x-.241:
        var behind:=1. if local.z+_car.to_local(_feet).z*.55>=0. else -1.
        if absf(local.z)<z-.28:
            waypoints.append(_car.to_global(Vector3(x,0.,behind*z)))
        waypoints.append(_car.to_global(Vector3(-x,0.,behind*z)))
    waypoints.append(_feet)
    return waypoints

func _begin(entering: bool, feet: Vector3, yaw: float) -> bool:
    if not game.fleet.begin_boarding(_id,entering,feet,yaw): return false
    phase=Phase.ENTER if entering else Phase.EXIT
    elapsed=0.
    game.commands.neutral()
    game.camera.boarding(.0,_car,.0,entering)
    game.toast_until=-1.
    return true

func _sit(animate: bool) -> void:
    var start: Vector3=game.player.position
    var facing: float=game.player.actor.rotation.y
    phase=Phase.IDLE
    _waypoints.clear()
    game.take_control(_id,true)
    if animate: _begin(true,start,facing)

func cancel() -> void:
    if not active(): return
    phase=Phase.IDLE
    game.fleet.end_boarding()
    _waypoints.clear()
    game.commands.neutral()

func skip() -> void:
    if phase==Phase.WALK:
        _sit(false)
    elif phase==Phase.ENTER:
        cancel()
        game.camera.take_view(_id,_car,false)
        game.camera.vehicle(0.,_car,0.)
    elif phase==Phase.EXIT:
        cancel()
        game.release_control(_feet)

func _walk(dt: float) -> void:
    var walker=game.player
    if _car.position.distance_squared_to(_origin)>.16 or elapsed>3.15:
        _sit(false)
        return
    var to: Vector3=_waypoints.front()-walker.global_position
    to.y=0.
    var last:=_waypoints.size()==1
    if last and not Motion.clear(_car):
        # Hold before taking the last step out into the passing lane.
        walker.step(dt,Vector2.ZERO,_car.global_rotation.y,false,false,false)
        game.camera.approach_car(dt,_car,walker)
        return
    if to.length()<(.192 if last else .43):
        _waypoints.pop_front()
        if last: _sit(true)
        return
    var speed:=clampf(to.length()*4.7,1.24 if last else 3.35,4.88)
    var yaw:=atan2(-to.x,-to.z)
    walker.step(dt,Vector2(0,speed/walker.RUN),yaw,true,false,false)
    game.camera.approach_car(dt,_car,walker)

func tick(dt: float) -> void:
    var old:=elapsed/DURATION
    elapsed+=dt
    if phase==Phase.WALK:
        _walk(dt)
        return
    var t:=minf(1.,elapsed/DURATION)
    var entering:=phase==Phase.ENTER
    var latch:=.884 if entering else .922
    if old<.092 and t>=.092:
        game.sound.cue("unlatch",-14.,1.04 if entering else .91)
    if old<latch and t>=latch:
        game.sound.cue("latch",-8.,1. if entering else .94)
        game.controls.vibrate(.23,.083)
    game.fleet.pose_boarding(t)
    game.camera.boarding(dt,_car,t,entering)
    if t>=1.: skip()
