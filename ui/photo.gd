extends "res://ui/ink.gd"
## A separate camera keeps the player's position, selected vehicle, and gaze intact.
## Game simulation pauses while the player composes a full-resolution local still.
var eye := Camera3D.new()
var lens := CameraAttributesPractical.new()
var guides := true
var exposure := 0.
var focus := 0.
var _capturing := false
var _notice := ""
var _time_left := 0.
var _home := Transform3D.IDENTITY
var _home_fov := 54.
var _velocity := Vector3.ZERO
var _advanced := false
var last_file := ""

func setup(owner_game) -> void:
    super.setup(owner_game)
    hide()
    eye.name = "PhotoCamera"
    eye.near = .041
    eye.far = 1520.
    eye.keep_aspect = Camera3D.KEEP_HEIGHT
    eye.attributes = lens
    game.add_child(eye)
    _advanced = RenderingServer.get_current_rendering_method()=="forward_plus"

func open() -> void:
    if visible or game.story_lens.active(): return
    if game.phone.is_open(): game.phone.close()
    game.commands.neutral()
    _home = game.camera.global_transform
    _home_fov = game.camera.fov
    _notice = ""
    _time_left = 0.
    guides = true
    _reset()
    game.coast.set_process(false)
    game.footprints.set_process(false)
    game.hud.hide()
    eye.make_current()
    show()

func _reset() -> void:
    eye.global_transform = _home
    game.coast.follow_camera(eye)
    eye.fov = _home_fov
    exposure = 0.
    focus = 0.
    _velocity = Vector3.ZERO
    _aperture()

func close() -> void:
    if not visible: return
    hide()
    game.coast.set_process(true)
    game.footprints.set_process(true)
    game.hud.show()
    game.camera.make_current()
    game.coast.follow_camera(game.camera)
    game.commands.neutral()
    if not last_file.is_empty():
        game.notify("התמונה נשמרה   ·   "+last_file.get_file())
        last_file=""

func _aperture() -> void:
    lens.exposure_multiplier = pow(2.,exposure)
    lens.dof_blur_far_enabled = _advanced and focus>0.
    lens.dof_blur_near_enabled = _advanced and focus>0.
    if focus>0.:
        lens.dof_blur_far_distance = focus*1.22+.18
        lens.dof_blur_near_distance = maxf(.05,focus*.79)
        lens.dof_blur_far_transition = maxf(1.6,focus*1.57)
        lens.dof_blur_near_transition = maxf(.35,focus*.67)
        lens.dof_blur_amount = .055

func _step_focus(delta: float) -> void:
    var values := [0.,.6,1.,1.5,2.,2.5,3.,4.,5.,7.,10.,15.,25.,50.,100.]
    focus = values[posmod(values.find(focus)+int(delta),values.size())]
    _aperture()

func handle(e: InputEvent) -> void:
    game.controls.observe(e)
    if e is InputEventMouseMotion:
        game.controls.mouse_change += e.relative
        return
    if e.is_echo() or not e.is_pressed() or _capturing: return
    var key := -1
    var button := -1
    if e is InputEventKey: key=e.physical_keycode
    if e is InputEventJoypadButton: button=e.button_index
    if key in [KEY_ESCAPE,KEY_F2,KEY_BACKSPACE] or button in [JOY_BUTTON_B,JOY_BUTTON_START]:
        close()
    elif key in [KEY_ENTER,KEY_KP_ENTER] or button==JOY_BUTTON_A:
        shutter()
    elif key==KEY_H or button==JOY_BUTTON_X:
        guides=not guides
    elif key==KEY_R or button==JOY_BUTTON_Y:
        _reset()
    elif key in [KEY_LEFT,KEY_RIGHT] or button in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
        var step := -.25 if key==KEY_LEFT or button==JOY_BUTTON_DPAD_LEFT else .25
        exposure=clampf(exposure+step,-2.,2.)
        _aperture()
    elif _advanced and (key in [KEY_UP,KEY_DOWN] or button in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]):
        _step_focus(1 if key==KEY_UP or button==JOY_BUTTON_DPAD_UP else -1)
    elif e is InputEventMouseButton:
        if e.button_index==MOUSE_BUTTON_WHEEL_UP: eye.fov=maxf(19.,eye.fov-3.5)
        if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: eye.fov=minf(91.,eye.fov+3.5)
    queue_redraw()

func tick(dt: float) -> void:
    _time_left = maxf(0.,_time_left-dt)
    if _capturing: return
    var rig = game.controls
    var mouse: Vector2 = rig.camera_delta(dt)
    var speed := clampf(eye.fov/58.,.35,1.3)
    eye.rotation.y = wrapf(eye.rotation.y-mouse.x*speed,-PI,PI)
    eye.rotation.x = clampf(eye.rotation.x-mouse.y*speed,-1.547,1.547)
    var move: Vector2 = rig.motion()
    var pad: int = rig.last_pad if rig.family!="keyboard" else -1
    var lift := float(Input.is_physical_key_pressed(KEY_SPACE))-float(Input.is_key_pressed(KEY_SHIFT))
    var zoom := float(Input.is_physical_key_pressed(KEY_Q))-float(Input.is_physical_key_pressed(KEY_E))
    if pad>=0 and pad in Input.get_connected_joypads():
        lift=Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT)-Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT)
        zoom=float(Input.is_joy_button_pressed(pad,JOY_BUTTON_LEFT_SHOULDER))-float(Input.is_joy_button_pressed(pad,JOY_BUTTON_RIGHT_SHOULDER))
    eye.fov = clampf(eye.fov+zoom*dt*43.,19.,91.)
    var target := eye.basis.x*move.x-eye.basis.z*move.y+Vector3.UP*lift
    _velocity=_velocity.lerp(target.limit_length()*speed*6.75,1.-exp(-15.*dt))
    var pos := eye.global_position
    var next := pos+_velocity*minf(dt,.066)
    # Include the offshore launch route so opening the viewfinder on the
    # upper deck keeps the composition instead of jumping back to the shore.
    next = next.clamp(Vector3(-306.,.04,-153.),Vector3(153.,83.,153.))
    var offset := next-pos
    if offset.length_squared()>.00000001:
        var end := next+offset.normalized()*.115
        var ray := PhysicsRayQueryParameters3D.create(pos,end,1)
        var hit := eye.get_world_3d().direct_space_state.intersect_ray(ray)
        if hit.is_empty():
            eye.global_position=next
        else:
            _velocity=_velocity.slide(hit.normal)
    game.coast.follow_camera(eye)
    queue_redraw()

func shutter() -> void:
    if _capturing or DisplayServer.get_name()=="headless": return
    _capturing=true
    queue_redraw()
    await RenderingServer.frame_post_draw
    if not visible or not is_inside_tree():
        _capturing=false
        return
    var img := get_viewport().get_texture().get_image()
    var stamp := Time.get_datetime_string_from_system().replace(":","-")
    var name_base := "Remote_"+stamp+"_"+str(Time.get_ticks_msec())+".png"
    var qa := OS.get_cmdline_user_args().has("--qa")
    var pictures := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
    var locations := ["user://photos"]
    if not qa and not pictures.is_empty(): locations.push_front(pictures.path_join("Remote"))
    last_file=""
    for folder: String in locations:
        var output := ProjectSettings.globalize_path(folder)
        if DirAccess.make_dir_recursive_absolute(output)!=OK: continue
        var destination := output.path_join(name_base)
        if img.save_png(destination)==OK:
            last_file=destination
            break
    if last_file.is_empty():
        _notice="לא ניתן לשמור תמונה במחשב"
    else:
        _notice="התמונה נשמרה   ·   "+last_file.get_base_dir()
        game.sound.cue("blip",-11.,1.2)
        game.controls.vibrate(.18,.07)
    _time_left=3.2
    _capturing=false
    queue_redraw()

func _draw() -> void:
    if not visible or _capturing: return
    var mid := size*.5
    if _time_left>0.:
        var w := clampf(px(_notice,18)+64.,370.,size.x*.85)
        box(Rect2(mid.x-w*.5,125.,w,47.),DARK,13,LIGHT_EDGE)
        label(_notice,mid.x,148.,18,WHITE,medium,1,w-30.)
    if not guides: return
    for x in [size.x/3.,size.x*2./3.]:
        for y in [size.y/3.,size.y*2./3.]:
            line(Vector2(x-14,y),Vector2(x+14,y),Color(WHITE,.58),1.3)
            line(Vector2(x,y-14),Vector2(x,y+14),Color(WHITE,.58),1.3)
    brackets(mid,size*.47,21.,Color(WHITE,.62),2.)
    var x := size.x-78.
    box(Rect2(x-280,53.,280.,61.),DARK,14,LIGHT_EDGE)
    right("מצב צילום",x-21.,83.,24,WHITE,bold)
    left("REMOTE",x-257.,83.,20,MINT,number)
    var keyboard: bool = game.controls.family=="keyboard"
    var sony: bool = game.controls.options.prompts==2 or (game.controls.options.prompts==0 and game.controls.family=="sony")
    var details := "FOV   %02d°      EV   %+.2f" % [roundi(eye.fov),exposure]
    if _advanced: details+="      "+("∞" if focus==0. else "%.1f m"%focus)
    var ww := px(details,19,number)+46.
    box(Rect2(78.,53.,ww,61.),DARK,14,LIGHT_EDGE)
    left(details,101,83,19,WHITE,number)
    var keys := ["Enter","H","R","Q / E","Space / Shift","Esc"] if keyboard else (
        ["×","□","△","L1 / R1","R2 / L2","○"] if sony else ["A","X","Y","LB / RB","RT / LT","B"])
    var names := ["צילום","ממשק","איפוס","זום","גובה","חזרה"]
    keys.insert(3,"← →")
    names.insert(3,"חשיפה")
    if _advanced:
        keys.insert(3,"↑ ↓")
        names.insert(3,"מיקוד")
    for i in keys.size():
        var w := px(names[i],17,bold)+maxf(30.,px(keys[i],15,number)+17.)+37.
        box(Rect2(x-w,size.y-105.,w,49.),DARK,12,LIGHT_EDGE)
        pill(keys[i],x-w+12,size.y-80.5,INK_2,MINT,15)
        right(names[i],x-14,size.y-80.5,17,WHITE,bold)
        x-=w+9.
