extends RefCounted
## Logical actions shared between a keyboard, a mouse and SDL-backed gamepads.
## Stick directions and analog triggers stay fixed; action bindings are swappable.
const BINDINGS := {
    "scan": [KEY_Q,JOY_BUTTON_LEFT_SHOULDER,"סורק"],
    "hack": [KEY_E,JOY_BUTTON_RIGHT_SHOULDER,"פריצה"],
    "link": [KEY_X,JOY_BUTTON_X,"הוספה לשרשרת"],
    "jump": [KEY_SPACE,JOY_BUTTON_A,"קפיצה וטיפוס"],
    "use": [KEY_F,JOY_BUTTON_Y,"כניסה ויציאה"],
    "back": [KEY_R,JOY_BUTTON_B,"חזרה"],
    "sprint": [KEY_SHIFT,JOY_BUTTON_LEFT_STICK,"ריצה"],
    "phone": [KEY_TAB,JOY_BUTTON_DPAD_UP,"טלפון"],
    "trigger": [KEY_C,JOY_BUTTON_DPAD_DOWN,"הפעלת שרשרת"],
    "previous": [KEY_LEFT,JOY_BUTTON_DPAD_LEFT,"מטרה קודמת"],
    "next": [KEY_RIGHT,JOY_BUTTON_DPAD_RIGHT,"מטרה הבאה"],
    "pause": [KEY_ESCAPE,JOY_BUTTON_START,"השהיה"],
    "chase": [KEY_P,JOY_BUTTON_BACK,"מרדף"],
    "focus": [KEY_G,JOY_BUTTON_RIGHT_STICK,"מיקוד"]
}
const MOTION := {
    "west": [KEY_A, JOY_AXIS_LEFT_X,-1.0],
    "east": [KEY_D, JOY_AXIS_LEFT_X,1.0],
    "north":[KEY_W, JOY_AXIS_LEFT_Y,-1.0],
    "south":[KEY_S, JOY_AXIS_LEFT_Y,1.0],
    "pan_left":[0, JOY_AXIS_RIGHT_X,-1.0],
    "pan_right":[0, JOY_AXIS_RIGHT_X,1.0],
    "pan_up":[0, JOY_AXIS_RIGHT_Y,-1.0],
    "pan_down":[0, JOY_AXIS_RIGHT_Y,1.0],
    "gas":[KEY_W,JOY_AXIS_TRIGGER_RIGHT,1.0],
    "brake":[KEY_S,JOY_AXIS_TRIGGER_LEFT,1.0],
}
const EDITABLE := ["scan","hack","link","jump","use","back","sprint","trigger","focus","chase"]
const XBOX := ["A","B","X","Y","View","Guide","Menu","LS","RS","LB","RB","↑","↓","←","→"]
const SONY := ["×","○","□","△","Share","PS","Options","L3","R3","L1","R1","↑","↓","←","→"]
const DEFAULTS := {
    "sensitivity":1.0,"invert":false,"vibration":true,"deadzone":.19,"toggle_scan":false,
    "quality":true,"native":false,"metrics":false,"motion":true,"volume":.75,"music":.58,"hints":true,"prompts":0,"night":false,"noon":false,"rain":false,
    "pad":{},"keys":{},"subtitles":true,"full_screen":false
}
var options := DEFAULTS.duplicate(true)
var family := "keyboard"
var last_pad := -1
var mouse_change := Vector2.ZERO

func build(restored: Dictionary) -> void:
    for key in DEFAULTS:
        if not restored.has(key):
            continue
        if typeof(DEFAULTS[key]) == typeof(restored[key]):
            options[key] = restored[key]
        elif typeof(DEFAULTS[key]) == TYPE_INT and restored[key] is float:
            options[key] = int(restored[key])
    options.native = options.native and options.quality
    options.noon = options.noon and not options.night
    options.sensitivity = clampf(options.sensitivity,.4,2.4)
    options.deadzone = clampf(options.deadzone,.07,.42)
    options.volume = clampf(options.volume,0,1)
    options.music = clampf(options.music,0,1)
    options.prompts = clampi(int(options.prompts),0,2)
    _build_actions()
    var pads := Input.get_connected_joypads()
    if not pads.is_empty():
        set_pad(pads[0])

func _build_actions() -> void:
    for key in BINDINGS:
        _empty(key)
        _key(key,int(options.keys.get(key,BINDINGS[key][0])))
        var pad := InputEventJoypadButton.new()
        pad.button_index = int(options.pad.get(key,BINDINGS[key][1]))
        pad.device = -1
        InputMap.action_add_event("r_"+key,pad)
    for key in MOTION:
        _empty(key)
        var row: Array = MOTION[key]
        if row[0] != 0:
            _key(key,row[0])
        var stick := InputEventJoypadMotion.new()
        stick.axis = row[1]
        stick.axis_value = row[2]
        stick.device = -1
        InputMap.action_add_event("r_"+key,stick)
    for key in ["scan","hack"]:
        var click := InputEventMouseButton.new()
        click.button_index = MOUSE_BUTTON_RIGHT if key == "scan" else MOUSE_BUTTON_LEFT
        InputMap.action_add_event("r_"+key,click)

func _empty(key: String) -> void:
    var action := "r_"+key
    if InputMap.has_action(action):
        InputMap.action_erase_events(action)
    else:
        InputMap.add_action(action,.18)

func _key(key: String, code: int) -> void:
    var e := InputEventKey.new()
    e.physical_keycode = code
    InputMap.action_add_event("r_"+key,e)

func bind(action: String, e: InputEvent) -> bool:
    if action not in EDITABLE or not e.is_pressed():
        return false
    var pad := e is InputEventJoypadButton
    if not pad and not e is InputEventKey:
        return false
    var code := int(e.button_index if pad else e.physical_keycode)
    if not pad and code in [KEY_ESCAPE,KEY_TAB,KEY_ENTER,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_W,KEY_S,KEY_A,KEY_D,KEY_Z,KEY_M,KEY_F2,KEY_V,0]:
        return false
    if pad and (code<0 or code>=XBOX.size() or code in [JOY_BUTTON_START,JOY_BUTTON_GUIDE,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]):
        return false
    var map: Dictionary = options.pad if pad else options.keys
    var col := 1 if pad else 0
    for current in BINDINGS:
        if int(map.get(current,BINDINGS[current][col])) == code and current != action:
            if current not in EDITABLE:
                return false
            map[current] = int(map.get(action,BINDINGS[action][col]))
            break
    map[action] = code
    _build_actions()
    return true

func reset_bindings() -> void:
    options.keys = {}
    options.pad = {}
    _build_actions()

func set_pad(id: int) -> void:
    last_pad = id
    var label := Input.get_joy_name(id).to_lower()
    var meta := Input.get_joy_info(id)
    family = family_from_name(label+" "+str(meta.get("raw_name","")),int(meta.get("vendor_id",0)))

static func family_from_name(label: String, vendor: int) -> String:
    if vendor == 0x054c:
        return "sony"
    for word in ["dualshock","dualsense","sony","playstation","ps4","ps5","wireless controller"]:
        if label.to_lower().contains(word):
            if not label.to_lower().contains("xbox"):
                return "sony"
    return "xbox"

func observe(event: InputEvent) -> void:
    if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > .32):
        if family == "keyboard" or event.device != last_pad:
            set_pad(event.device)
    elif event is InputEventKey or event is InputEventMouseButton:
        family = "keyboard"
    elif event is InputEventMouseMotion and event.relative.length_squared() > 2.0:
        family = "keyboard"

func key_name(key: String) -> String:
    var code := int(options.keys.get(key,BINDINGS[key][0]))
    match code:
        KEY_SPACE: return "Space"
        KEY_ESCAPE: return "Esc"
        KEY_LEFT: return "←"
        KEY_RIGHT: return "→"
        KEY_UP: return "↑"
        KEY_DOWN: return "↓"
    return OS.get_keycode_string(code)

func glyph(key: String) -> String:
    if not BINDINGS.has(key):
        return key
    if family == "keyboard":
        return key_name(key)
    var index := int(options.pad.get(key,BINDINGS[key][1]))
    var style := ("xbox" if options.prompts==1 else "sony") if options.prompts!=0 else family
    return (SONY if style=="sony" else XBOX)[clampi(index,0,14)]

func motion() -> Vector2:
    return Input.get_vector("r_west","r_east","r_south","r_north",options.deadzone)

func look() -> Vector2:
    return Input.get_vector("r_pan_left","r_pan_right","r_pan_up","r_pan_down",options.deadzone)

func camera_delta(dt: float) -> Vector2:
    var stick := look()
    var step := mouse_change*.0023 + stick*stick.length() * Vector2(3.55,2.19)*dt
    mouse_change = Vector2.ZERO
    step *= float(options.sensitivity)
    if options.invert:
        step.y *= -1
    return step

func triggers() -> float:
    return Input.get_axis("r_brake","r_gas")

func vibrate(strength: float, duration: float) -> void:
    if family != "keyboard" and last_pad >= 0 and options.vibration and last_pad in Input.get_connected_joypads():
        Input.start_joy_vibration(last_pad,strength, strength*.68,duration)

func release() -> void:
    mouse_change = Vector2.ZERO
    for key in BINDINGS.keys() + MOTION.keys():
        Input.action_release("r_"+key)
    if last_pad >= 0:
        Input.stop_joy_vibration(last_pad)
