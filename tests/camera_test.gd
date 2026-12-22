extends SceneTree
const Mount = preload("res://controls/camera_motion.gd")
var errors:=0

func check(ok: bool, detail: String) -> void:
    if not ok:
        errors+=1
        push_error(detail)

func _init() -> void:
    var reference:=Vector2.ZERO
    for hz: int in [24,30,60,120]:
        var m:=Mount.new()
        var dt:=1./hz
        var peak:=Vector2.ZERO
        m.step(true,7.9)
        for i in hz:
            var value:=m.walk(dt)
            peak=peak.max(value.abs())
            if i+1==hz/6:
                if hz==24: reference=value
                check(reference.distance_to(value)<.000001,"Frame rate independent step")
        check(peak.y>.012 and peak.y<.025 and peak.x<.006,"Step stays comfortable")
        m.step(false,3.)
        check(m.walk(dt).x<0.,"Left ankle changes roll direction")
        m.land()
        var landing:=0.
        for i in hz*2: landing=minf(landing,m.walk(dt).y)
        check(landing<-.03 and landing>-.055 and m.offset==Vector2.ZERO,"Land and settle")
        m.chase(dt,PI-.001,22.)
        check(absf(m.chase(dt,-PI+.001,22.).x)<.002,"No wrap jolt at 180 degrees")
        var corner:=Vector2.ZERO
        for i in hz: corner=m.chase(dt,.86*i*dt,20.+8.*i*dt)
        check(corner.x>.019 and corner.x<=.028 and corner.y<-.003,"Bank under acceleration")
        check(m.chase(dt,1.,0.).y>corner.y,"Braking")
        m.enabled=false
        m.step(true,7.)
        m.land()
        check(m.walk(dt)==Vector2.ZERO and m.chase(dt,2.,55.)==Vector2.ZERO,"Stable setting")
    print("CAMERA  |  contact, landing, turn, braking, stable view  |  errors = ",errors)
    quit(1 if errors else 0)
