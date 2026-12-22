extends Camera3D
## A single continuous shot, from the harbour rail to the player's live shoulder.
## Shore fixtures bracket the dolly at z=27.15 and z=30.94. Keep the lens in
## that gap as it descends under the string lights.
const LENGTH := 5.85
const RAIL := Vector3(-103.6,3.61,30.76)
var progress := 0.
var _player_view: Camera3D

func setup(view: Camera3D) -> void:
    _player_view=view
    near=view.near
    far=view.far
    keep_aspect=view.keep_aspect

func active() -> bool:
    return current

func start() -> void:
    progress=0.
    tick(0.)
    make_current()

func stop() -> void:
    if current: _player_view.make_current()

func tick(dt: float) -> void:
    # Avoid skipping the harbour if first-use shaders cause a long frame.
    progress=minf(1.,progress+minf(dt,.066)/LENGTH)
    if progress>=1.:
        stop()
        return
    var dolly := smoothstep(-.08,1.,progress)
    var pan := smoothstep(.065,.875,progress)
    var drop := smoothstep(.04,.96,progress)
    var eye := _player_view.global_position
    var at := RAIL.lerp(eye,dolly)
    at.y=lerpf(RAIL.y,eye.y,drop)
    at.z+=.22*sin(dolly*PI)
    global_position=at
    var goal := _player_view.global_rotation
    global_rotation=Vector3(lerpf(-.10,goal.x,drop)-.066*sin(pan*PI),
        lerp_angle(1.27,goal.y,pan),goal.z*pan)
    fov=lerpf(48.,_player_view.fov,drop)

func skip_pressed(e: InputEvent) -> bool:
    if e is InputEventJoypadMotion:
        return absf(e.axis_value)>.31
    if e is InputEventMouseMotion: return false
    return e.is_pressed() and not e.is_echo() and (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton)
