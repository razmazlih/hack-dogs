extends SceneTree
## Fast, deterministic pass through two full programmes at three frame rates.
const Display := preload("res://coast/light_show.gd")
const WATER = preload("res://coast/tide.gdshader")
var errors:=0
var reports:=0
var first:=0.
var clock:=0.

func _init() -> void:
    run.call_deferred()

func harbour_boom(_at: Vector3, _pitch: float) -> void:
    reports+=1
    if reports==1: first=clock

func check(ok: bool, hint: String) -> void:
    if not ok:
        if errors<5: push_error(hint)
        errors+=1

func run() -> void:
    var water:=ShaderMaterial.new()
    water.shader=WATER
    for fps in [24,30,60]:
        reports=0
        first=.0
        var show:=Display.new()
        root.add_child(show)
        var ear:=Vector3(-112.,1.57,3.)
        check(not show.multimesh,"Allocate resources on request")
        show.start(water,self)
        var peak:=0
        var dt:=1./float(fps)
        for frame in 28*fps:
            clock=(frame+1)*dt
            show.tick(dt,ear)
            var count:=show.multimesh.visible_instance_count
            peak=maxi(peak,count)
            check(count>=1 and count<=show.CUES.size(),"Invalid cue count")
            var a: Vector4=water.get_shader_parameter("fire_a")
            var b: Vector4=water.get_shader_parameter("fire_b")
            check(a.w>=b.w and a.w<1.15 and b.w>=0.,"Invalid reflections")
        var arrival:=.47 + ear.distance_to(Vector3(-189.,34.,9.))/343.
        check(first>=arrival and first<=arrival+dt+.0001,"Sound delay")
        check(reports==show.CUES.size()*2,"Audio reports: "+str(reports))
        check(peak>=6 and peak<=10,"Concurrent burst limit")
        show.stop()
        check(not show.visible and not show.active and show.multimesh.visible_instance_count==0,
            "Stopped show remains active")
        check(water.get_shader_parameter("fire_a")==Vector4.ZERO,"Residual light on water")
        show.free()
    print("HARBOUR LIGHTS  |  24, 30, 60 Hz · 2 cycles each · ",errors," errors")
    quit(1 if errors else 0)
