extends Camera3D
## A separate camera keeps the original shoulder, drone or vehicle view intact.
const CAST = preload("res://gameplay/residents.gd")
const DURATION := 6.25
var index := -1
var elapsed := 0.
var heading := ""
var result := ""
var scene
var _game_camera: Camera3D
var _avatar: Node3D
var _was_visible := true

func setup(game_camera: Camera3D, avatar: Node3D, footprints) -> void:
    _game_camera = game_camera
    _avatar = avatar
    scene = footprints
    name = "StoryLens"
    current = false
    near = .05
    far = game_camera.far

func active() -> bool:
    return index >= 0

func start(story: int, choice: int) -> void:
    if active():
        stop()
    var narrative: Dictionary = CAST.CASES[story]
    heading = narrative.title + "     /     " + narrative.choices[choice][0]
    result = narrative.choices[choice][1]
    _was_visible = _avatar.visible
    _avatar.visible = false
    index = story
    elapsed = 0.
    _frame()
    make_current()

func _frame() -> void:
    var target: Vector3 = scene.focus_point(index)
    var lens: Vector3 = scene.view_point(index)
    var aim := (target - lens).normalized()
    var t := smoothstep(0.,1.,elapsed/DURATION)
    global_position = lens + aim*(.21*t) + aim.cross(Vector3.UP)*((t-.5)*.3)
    look_at(target,Vector3.UP)
    fov = 54. - 2.*t

func tick(dt: float) -> void:
    elapsed += dt
    if elapsed >= DURATION:
        stop()
    else:
        _frame()

func stop() -> void:
    if not active(): return
    index = -1
    _avatar.visible = _was_visible
    _game_camera.make_current()

func skip_pressed(e: InputEvent) -> bool:
    if not e.is_pressed() or e.is_echo(): return false
    if e is InputEventMouseButton:
        return e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]
    return e is InputEventKey or e is InputEventJoypadButton
