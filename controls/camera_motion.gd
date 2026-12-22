extends RefCounted
## Motion of the camera mount, independent of user aim. The two axes of
## a step are shoulder roll in radians and vertical displacement in metres.
const FADE := 10.5
const WAVE := 16.5
var offset := Vector2.ZERO
var _velocity := Vector2.ZERO
var _bank := 0.
var _pitch := 0.
var _speed := 0.
var _yaw := 0.
var _tracking := false
var enabled := true:
    set(on):
        if enabled!=on: reset()
        enabled=on

func reset() -> void:
    offset=Vector2.ZERO
    _velocity=Vector2.ZERO
    _bank=0.
    _pitch=0.
    _tracking=false

func step(right: bool, speed: float) -> void:
    if not enabled: return
    var pace:=smoothstep(0.,7.9,speed)
    var kick:=lerpf(.06,.154,pace)
    _velocity.x=clampf(_velocity.x+(kick if right else -kick),-.25,.25)
    _velocity.y=maxf(-.802,_velocity.y-lerpf(.22,.626,pace))

func land() -> void:
    if enabled: _velocity.y=-1.57

func walk(dt: float) -> Vector2:
    if not enabled or (offset==Vector2.ZERO and _velocity==Vector2.ZERO):
        return Vector2.ZERO
    # Exact damped harmonic response. Contact timing comes from the rig's
    # planted ankle, so changes of gait don't desynchronise the camera.
    var u:=exp(-FADE*dt)
    var c:=cos(WAVE*dt)
    var s:=sin(WAVE*dt)/WAVE
    var old:=offset
    offset=u*(c*old+s*(_velocity+FADE*old))
    _velocity=u*(c*_velocity-s*(FADE*_velocity+(FADE*FADE+WAVE*WAVE)*old))
    if _velocity.length_squared()+offset.length_squared()<.00000001:
        _velocity=Vector2.ZERO
        offset=Vector2.ZERO
    return offset

func chase(dt: float, yaw: float, speed: float) -> Vector2:
    if not enabled: return Vector2.ZERO
    if not _tracking or dt<=0.:
        _tracking=true
        _speed=speed
        _yaw=yaw
        _bank=0.
        _pitch=0.
        return Vector2.ZERO
    # A camera suspended behind the car follows the change in heading,
    # while accelerating and braking have opposing effects on the horizon.
    var lateral:=speed*angle_difference(_yaw,yaw)/dt
    var longitudinal:=(speed-_speed)/dt
    _yaw=yaw
    _speed=speed
    _bank=lerpf(_bank,clampf(lateral*.0023,-.028,.028),1.-exp(-5.45*dt))
    _pitch=lerpf(_pitch,clampf(-longitudinal*.00079,-.012,.012),1.-exp(-6.7*dt))
    return Vector2(_bank,_pitch)
