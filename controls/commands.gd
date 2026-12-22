extends RefCounted
## Converts events into intent. Gameplay remaps never disable menu navigation.
var game
var rig
var scanner
var scanning := false
var run_latched := false
var wheel_open := false
var wheel_selection := 0
var wheel_target := ""
var _hold := -1.
var _cursor := Vector2.ZERO
var _neutral := false

func setup(g) -> void:
    game = g
    rig = g.controls
    scanner = g.scanner

func cancel() -> void:
    scanning = false
    _hold = -1.
    wheel_open = false
    wheel_target = ""
    run_latched = false
    _cursor = Vector2.ZERO
    rig.mouse_change = Vector2.ZERO
    scanner.release()

func neutral() -> void:
    cancel()
    _neutral = true

func driving_pedals() -> float:
    if _neutral:
        if absf(rig.triggers())<.1:
            _neutral=false
        return 0.
    return rig.triggers()

func _scan(state: bool) -> void:
    scanning = state
    if state:
        game.sound.cue("scan",-16.)
        game.refresh_aim()
    else:
        scanner.release()

func _can_use(id: String) -> bool:
    return id!="" and game.grid.devices.has(id)

func receive(e: InputEvent) -> void:
    rig.observe(e)
    if game.phone.is_open():
        if not game.handset.handle_mouse(e):
            game.phone.handle(e)
        return
    if game.access.active():
        if e.is_pressed() and not e.is_echo():
            if e.is_action_pressed("r_pause"):
                game.phone.open("pause")
            elif e.is_action_pressed("r_back") and game.access.phase==game.access.Phase.WALK:
                game.access.cancel()
            elif e.is_action_pressed("r_use") or e.is_action_pressed("r_back"):
                game.access.skip()
        return
    if e is InputEventMouseMotion:
        if wheel_open:
            _cursor = (_cursor+e.relative*.012).limit_length()
        elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
            rig.mouse_change += e.relative
        return
    if e.is_echo(): return
    if e.is_action_released("r_scan") and not rig.options.toggle_scan:
        _scan(false)
    if e.is_action_released("r_hack") and _hold>=0.:
        _release_hack()
        return
    if not e.is_pressed(): return
    if e.is_action_pressed("r_pause"):
        if wheel_open: cancel()
        else: game.phone.open("pause")
        return
    if e.is_action_pressed("r_back"):
        if scanning or wheel_open: cancel()
        elif game.remote_id!="": game.access.exit_car()
        else: game.grid.undo_last()
        return
    if wheel_open:
        if e.is_action_pressed("r_jump"):
            _release_hack()
        elif e.is_action_pressed("r_next") or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_WHEEL_DOWN):
            wheel_selection = (wheel_selection+1)%6
        elif e.is_action_pressed("r_previous") or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_WHEEL_UP):
            wheel_selection = posmod(wheel_selection-1,6)
        return
    if game.control_room.receive(e): return
    if e.is_action_pressed("r_phone"):
        game.phone.open()
    elif e.is_action_pressed("r_chase"):
        game.toggle_chase()
    elif game.mode in ["car","drive"] and not scanning and e.is_action_pressed("r_sprint"):
        game.boost(game.remote_id)
    elif game.mode in ["car","drive"] and not scanning and e.is_action_pressed("r_focus"):
        game.horn(game.remote_id)
    elif game.mode=="drive" and not scanning and (e.is_action_pressed("r_next") or
            (e is InputEventKey and e.physical_keycode==KEY_V)):
        game.toggle_cabin()
    elif game.chasing and not scanning and e.is_action_pressed("r_previous"):
        game.scramble()
    elif e.is_action_pressed("r_scan"):
        _scan(not scanning if rig.options.toggle_scan else true)
    elif e.is_action_pressed("r_hack"):
        game.refresh_aim()
        wheel_target = scanner.aimed
        if _can_use(wheel_target):
            _hold=0.
        else:
            game.phone.open("categories")
    elif e.is_action_pressed("r_use"):
        if scanning and _can_use(scanner.aimed):
            game.profile(scanner.aimed)
        elif game.remote_id!="":
            game.access.exit_car()
        else:
            var car: String = game.grid.nearest("car",game.player.global_position,4.25)
            if car!="":
                game.access.enter(car)
            elif _can_use(scanner.aimed):
                game.profile(scanner.aimed)
            else:
                game.notify("יש להתקרב לרכב או לסרוק מטרה")
    elif e.is_action_pressed("r_link"):
        if _can_use(scanner.aimed):
            game.grid.append_link(scanner.aimed)
            game.sound.cue("link")
        else:
            game.phone.open("chain")
    elif e.is_action_pressed("r_trigger"):
        if not game.grid.arm(): game.phone.open("chain")
    elif e.is_action_pressed("r_jump") and game.remote_id=="":
        game.player.jump()
    elif e.is_action_pressed("r_sprint") and e is InputEventJoypadButton:
        run_latched=not run_latched
    elif e.is_action_pressed("r_focus"):
        if game.grid.target!="":
            game.focus_pin()
        elif _can_use(scanner.aimed):
            game.grid.target = scanner.aimed
            game.focus_pin()
        else:
            game.phone.open("categories")
    elif e.is_action_pressed("r_next") or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_WHEEL_DOWN):
        game.refresh_aim()
        scanner.cycle(1)
    elif e.is_action_pressed("r_previous") or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_WHEEL_UP):
        game.refresh_aim()
        scanner.cycle(-1)
    elif e is InputEventKey:
        match e.physical_keycode:
            KEY_F2: game.photo.open()
            KEY_Z: game.grid.undo_last()
            KEY_M: game.phone.open("categories")
            KEY_H: game.phone.open("help")

func _release_hack() -> void:
    var id := wheel_target
    var held := wheel_open
    _hold = -1.
    wheel_target = ""
    wheel_open = false
    if not _can_use(id): return
    if not held:
        game.grid.quick(id)
        return
    match wheel_selection:
        0,1,2: game.grid.activate(id,wheel_selection+1)
        3: game.grid.activate(id,0)
        4: game.grid.append_link(id)
        5:
            if game.grid.devices[id].kind in ["car","drone","camera"]:
                game.take_control(id,false)
            else:
                game.profile(id)

func tick(dt: float) -> void:
    if _hold>=0.:
        _hold += dt
        if _hold>=.28 and not wheel_open:
            wheel_open=true
            wheel_selection = 0
            game.sound.cue("blip",-12.)
            _cursor=Vector2.ZERO
    if wheel_open:
        var stick: Vector2 = rig.look()
        if stick.length()>.52: _cursor=stick
        if _cursor.length()>.34:
            var chosen := posmod(roundi((_cursor.angle()+PI*.5)/(TAU/6.)),6)
            if chosen!=wheel_selection: game.sound.cue("blip",-17.)
            wheel_selection=chosen
