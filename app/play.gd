extends Node3D
## Composition root. The city, pilots and phone share one local signal grid.
const Actor = preload("res://characters/actor.gd")
const District = preload("res://world/city.gd")
const Coast = preload("res://coast/ambience.gd")
const Probes = preload("res://coast/street_probes.gd")
const Fleet = preload("res://vehicles/traffic.gd")
const People = preload("res://gameplay/crowd.gd")
const Grid = preload("res://gameplay/signal_grid.gd")
const Archive = preload("res://gameplay/archive.gd")
const Scanner = preload("res://gameplay/scanner.gd")
const Walker = preload("res://controls/walker.gd")
const Lens = preload("res://controls/camera_rig.gd")
const Controls = preload("res://controls/input_rig.gd")
const Commands = preload("res://controls/commands.gd")
const Mixer = preload("res://audio/mixer.gd")
const Handset = preload("res://ui/handset.gd")
const Phone = preload("res://ui/phone.gd")
const HUD = preload("res://ui/hud.gd")

var city := District.new()
var coast := Coast.new()
var deck := preload("res://coast/deck_camera.gd").new()
var weather := preload("res://world/weather.gd").new()
var fleet := Fleet.new()
var crowd := People.new()
var street_life := preload("res://world/street_life.gd").new()
var footfalls := preload("res://world/footfalls.gd").new()
var grid := Grid.new()
var archive := Archive.new()
var scanner := Scanner.new(grid)
var player := Walker.new()
var camera := Lens.new()
var arrival := preload("res://app/arrival.gd").new()
var access := preload("res://controls/car_access.gd").new()
var controls := Controls.new()
var commands := Commands.new()
var sound := Mixer.new()
var chart := preload("res://ui/chart.gd").new()
var handset := Handset.new()
var phone := Phone.new()
var hud := HUD.new()
var photo := preload("res://ui/photo.gd").new()
var footprints := preload("res://world/footprints.gd").new()
var sky_show := preload("res://coast/light_show.gd").new()
var control_room := preload("res://app/control_room.gd").new()
var story_lens := preload("res://app/story_lens.gd").new()
var elapsed := 0.
var chasing := false
var chase_duration := 0.
var pursuit_distance := INF
var remote_id := ""
var mode := "foot"
var drive_speed := 0.
var toast := ""
var toast_until := -1.0
var close_car := ""
var flash: Array[Dictionary] = []
var ready_to_play := false
var save_stamp := -1000.
var _dirty_at := -1.
var _play_time := .0
var _last_traffic_phase := -1
var _restore_pos: Variant = null
var _garage_pending: Dictionary = {}
var _seat_pending := ""
var _loading := true
var _interactive := true
var _window_mode := -1
var _quality := -1
var _resolution := preload("res://app/render_scale.gd").new()
var _save_enabled := true
var _signal_state := {}
var _last_move := -1001.
var _closing := false

func _ready() -> void:
    get_tree().auto_accept_quit = false
    _interactive = DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().has("--qa")
    _save_enabled = not OS.get_cmdline_user_args().has("--qa") or archive.file_path != Archive.DEFAULT_PATH
    var data := archive.read() if _save_enabled else {}
    controls.build(data.get("settings",{}))
    commands.setup(self)
    access.setup(self)
    add_child(coast)
    coast.process_priority=-1
    coast.build()
    add_child(sky_show)
    add_child(city)
    city.build()
    chart.build(city)
    add_child(weather)
    weather.build(city.rain_surfaces)
    add_child(fleet)
    fleet.build()
    fleet.set_chart(chart.texture,chart.METRES)
    add_child(street_life)
    street_life.build()
    street_life.watch_cars(fleet.devices)
    add_child(crowd)
    crowd.build(Actor)
    crowd.under_roof = weather.sheltered
    fleet.under_roof = weather.sheltered
    add_child(player)
    player.build(Actor.new())
    add_child(camera)
    camera.configure()
    add_child(arrival)
    arrival.setup(camera)
    var anchors: Array = []
    for i in Grid.Residents.CASES.size():
        anchors.append(crowd.devices[i*5].node.global_position)
    add_child(footprints)
    footprints.build(anchors,coast._water_material)
    add_child(story_lens)
    story_lens.setup(camera,player,footprints)
    add_child(sound)
    sound.build(crowd.devices[0].node.position+Vector3.UP*1.44,controls.options)
    add_child(footfalls)
    footfalls.build()
    player.actor.foot_planted.connect(_step_on_ground)
    player.landed.connect(_land)
    grid.register(city.devices)
    grid.register(fleet.devices)
    grid.register(crowd.devices)
    grid.register([deck.mount(coast._ferry)])
    grid.index_cases()
    add_child(control_room)
    control_room.setup(self)
    grid.switched.connect(_apply_device)
    grid.pulse.connect(_pulse)
    grid.dirty.connect(mark_dirty)
    grid.message.connect(notify)
    grid.power_changed.connect(_dark)
    grid.story_resolved.connect(_story)
    scanner.found.connect(_discovered)
    _restore(data)
    _traffic_phase()
    var canvas := CanvasLayer.new()
    add_child(canvas)
    phone.setup(self)
    canvas.add_child(handset)
    handset.setup(self)
    canvas.add_child(hud)
    hud.setup(self)
    canvas.add_child(photo)
    photo.setup(self)
    apply_settings()
    camera.follow(0.,player,false,false)
    Input.joy_connection_changed.connect(_controller_changed)
    if _interactive: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    save_stamp = -1.
    _loading = false
    ready_to_play = true
    refresh_aim()
    if _interactive and data.is_empty() and controls.options.motion:
        arrival.start()
    print("REMOTE | %d linked · %d people · %d cases" % [grid.devices.size(),crowd.devices.size(),grid.clues.size()])

func _restore(data: Dictionary) -> void:
    grid.restore(data.get("grid",{}))
    var progress = data.get("progress",{})
    if not progress is Dictionary: return
    if progress.get("parked",{}) is Dictionary:
        _garage_pending = progress.get("parked",{})
        _seat_pending = str(progress.get("in_car",""))
    var pos = progress.get("feet",[])
    if pos is Array and pos.size()==3:
        _restore_pos=Vector3(float(pos[0]),float(pos[1]),float(pos[2]))
        camera.yaw=wrapf(float(progress.get("yaw",0.)),-PI,PI)
        player.actor.rotation.y=camera.yaw
    _play_time = maxf(0.,float(progress.get("time",0.)))

func apply_settings() -> void:
    var settings := controls.options
    sound.levels(settings)
    camera.motion.enabled=settings.motion
    coast.set_night(settings.night,settings.noon)
    city.set_night(coast.night,coast.noon)
    coast.set_rain(settings.rain)
    weather.set_rain(settings.rain)
    crowd.raining=settings.rain
    footprints.storm=settings.rain
    Actor.FABRIC.set_shader_parameter("raining",settings.rain)
    Actor.FABRIC.set_shader_parameter("night",settings.night)
    Actor.FABRIC.set_shader_parameter("quay",Probes.QUAY[Probes.Grade.phase(coast.night,coast.noon)])
    fleet.set_night(coast.night,coast.noon)
    fleet.set_rain(settings.rain)
    var quality := bool(settings.quality)
    var native := quality and bool(settings.native)
    var profile := 2 if native else int(quality)
    if _quality!=profile:
        _quality=profile
        coast.set_quality(quality, native)
        fleet.set_live_mirror(quality)
        if _interactive: Engine.max_fps=30 if quality else 60
        if OS.get_name()=="macOS" or native:
            _resolution.configure(get_window(),quality,native)
        elif get_window().use_taa:
            get_window().use_taa=false
    if _interactive and _window_mode!=int(settings.full_screen):
        _window_mode=int(settings.full_screen)
        if not _loading or settings.full_screen:
            DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.full_screen else DisplayServer.WINDOW_MODE_WINDOWED)
    if not _loading: mark_dirty()

func _step_on_ground(ankle: Transform3D, right: bool) -> void:
    if not player.is_on_floor() or player.driving: return
    var running: bool = player.stride_speed>4.
    if mode=="foot" and not access.active():
        camera.motion.step(right,player.stride_speed)
    var surface := footfalls.contact(ankle,right,coast.raining,running)
    if surface=="splash" and footfalls.last_foot.x<-114.65:
        coast.disturb_surf(footfalls.last_foot,running)
    sound.step(running,surface)

func _land() -> void:
    if mode=="foot": camera.motion.land()
    sound.step(true)
    controls.vibrate(.2,.105)

func _controller_changed(device: int, connected: bool) -> void:
    if connected:
        controls.set_pad(device)
        notify("שלט מחובר  ·  "+Input.get_joy_name(device))
    elif controls.last_pad==device:
        if photo.visible: photo.close()
        controls.release()
        controls.family="keyboard"
        controls.last_pad=-1
        commands.neutral()
        var others := Input.get_connected_joypads()
        if not others.is_empty(): controls.set_pad(others[0])
        if not phone.is_open(): phone.open("pause")
        notify("השלט נותק. אפשר להמשיך עם מקלדת ועכבר")

func _notification(what: int) -> void:
    if not ready_to_play: return
    if what==NOTIFICATION_WM_CLOSE_REQUEST:
        finish()
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and _interactive:
        if photo.visible: photo.close()
        controls.release()
        commands.neutral()
        if not phone.is_open(): phone.open("pause")
        save_game()

func _input(e: InputEvent) -> void:
    if not ready_to_play: return
    if arrival.active():
        if not arrival.skip_pressed(e): return
        arrival.stop()
        controls.observe(e)
        # Space, confirm and clicks skip without also jumping or firing a hack.
        if e is InputEventMouseButton or e.is_action_pressed("r_jump") or e.is_action_pressed("ui_accept"):
            return
    if photo.visible:
        photo.handle(e)
        return
    if story_lens.active() and not phone.is_open():
        if story_lens.skip_pressed(e):
            controls.observe(e)
            story_lens.stop()
            commands.neutral()
        return
    commands.receive(e)

func ui_focus(open: bool) -> void:
    if open: arrival.stop()
    commands.neutral()
    if _interactive: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
    if open:
        sound.cue("toggle",-16.)
    else:
        refresh_aim()

func return_home() -> void:
    access.cancel()
    story_lens.stop()
    if remote_id!="": release_control()
    if chasing: toggle_chase()
    player.stand(Walker.START)
    player.actor.rotation.y=0.
    camera.reset()
    notify("חזרה לשוק המפרץ")
    mark_dirty()

func toggle_show() -> void:
    if sky_show.active:
        sky_show.stop()
        notify("מופע הזיקוקים הסתיים")
        return
    if remote_id!="": release_control()
    if not coast.night: switch_hour()
    commands.neutral()
    player.safe_start(Vector3(-111.4,.07,3.1))
    player.actor.rotation.y=PI*.5
    camera.reset()
    camera.yaw=PI*.5
    camera.pitch=.257
    camera.follow(0.,player,false,false)
    sky_show.start(coast._water_material,sound)
    notify("מופע הזיקוקים  ·  חוף גלים")
    mark_dirty()

func switch_noon() -> void:
    controls.options.noon = not coast.noon
    controls.options.night = false
    apply_settings()
    sound.cue("power",-12.,1.21)
    notify("נמל גלים  ·  שמש צהריים" if coast.noon else "נמל גלים  ·  שקיעה")

func switch_hour() -> void:
    controls.options.noon = false
    controls.options.night = not controls.options.night
    apply_settings()
    sound.cue("power",-12.,1.21)
    notify("נמל גלים  ·  אורות הלילה" if coast.night else "נמל גלים  ·  שקיעה")

func switch_rain() -> void:
    controls.options.rain = not controls.options.rain
    apply_settings()
    sound.cue("toggle",-13.,.87)
    notify("גשם מעל נמל גלים" if coast.raining else "הגשם פסק")

func area() -> String:
    if remote_id==deck.ID: return "מעבורת המפרץ"
    return city.area_name(pilot_position())

func road_target() -> Vector3:
    # Police and escort drones stay with the agent on shore.
    return player.global_position if remote_id==deck.ID else pilot_position()

func pilot_position() -> Vector3:
    if not remote_id.is_empty():
        return grid.devices[remote_id].node.global_position
    return player.global_position

func clock_text() -> String:
    var minutes := (22 if coast.night else (12 if coast.noon else 19))*60+7+int(_play_time/60.)%46
    return "%02d:%02d" % [floori(minutes/60.),minutes%60]

func active_count() -> int:
    var count:=0
    for m in grid.modes.values():
        if m!=0: count+=1
    return count

func profile(id: String) -> void:
    if not grid.devices.has(id): return
    grid.inspect(id)
    phone.open("device",id)

func focus_pin() -> void:
    var id := grid.target
    if id=="":
        notify("הסימון הוסר")
        return
    camera.face(grid.locate(id),pilot_position()+Vector3.UP*1.52)
    scanner.watch(id)
    mark_dirty()
    notify("סומן  ·  "+grid.devices[id].name)

func take_control(id: String, enter: bool) -> void:
    if not grid.devices.has(id): return
    var dev: Dictionary = grid.devices[id]
    if dev.kind not in ["camera","car","drone"]: return
    access.cancel()
    if remote_id!="": release_control()
    grid.inspect(id)
    commands.neutral()
    if dev.kind=="camera" and grid.modes[id]==3:
        grid.activate(id,0,false)
    remote_id = id
    mode = "drive" if enter else str(dev.kind)
    if enter:
        fleet.set_occupied(id)
        player.sit()
    camera.take_view(id,dev.node,mode=="drone")
    if id==deck.ID:
        deck.prepare_feed()
        camera.aboard(deck,true)
    controls.vibrate(.32,.15)
    sound.cue("scan",-13.,1.5)
    notify("על ההגה" if enter else "מחובר מרחוק  ·  "+dev.name)
    mark_dirty()

func toggle_cabin() -> void:
    if mode!="drive": return
    camera.set_cabin(not camera.in_cabin)
    fleet.cabin_view(camera.in_cabin)
    if camera.in_cabin:
        camera.cabin(fleet.cabin_transform(remote_id))
    else:
        camera.yaw = grid.devices[remote_id].node.global_rotation.y
        camera.pitch = -.197
    sound.cue("toggle",-18.,1.2)

func release_control(exit_point := Vector3.INF) -> void:
    access.cancel()
    if remote_id=="": return
    var dev: Dictionary = grid.devices[remote_id]
    if mode=="drive":
        if camera.in_cabin:
            fleet.cabin_view(false)
            camera.set_cabin(false)
        fleet.set_occupied("")
        player.exit_at(dev.node,exit_point)
        player.actor.rotation.y=dev.node.global_rotation.y
    var old_yaw := camera.yaw
    camera.return_view()
    if mode=="drive": camera.yaw=old_yaw
    remote_id=""
    mode="foot"
    drive_speed=0
    commands.neutral()
    # The very next input may refer to the wall screen back on shore.
    # Reframe immediately so it cannot target a stale remote viewpoint.
    camera.follow(0.,player,false,false)
    sound.cue("toggle",-15.,.85)
    mark_dirty()

func horn(id: String) -> void:
    fleet.horn(id)
    crowd.notice(grid.locate(id),14.)
    controls.vibrate(.23,.1)
    if controls.options.subtitles:
        hud.caption("צופר רכב")

func boost(id: String) -> void:
    fleet.boost_car(id)
    sound.cue("power",-12.,1.41)
    controls.vibrate(.47,.18)
    notify("האצת טורבו")

func scramble() -> void:
    if not chasing: return
    fleet.disrupt_pursuit(6.)
    sound.cue("scan",-9.,.67)
    controls.vibrate(.48,.19)
    notify("שידורי הסיירת שובשו לשש שניות")

func toggle_chase() -> void:
    chasing=not chasing
    chase_duration=0.
    fleet.set_chase(chasing,road_target())
    controls.vibrate(.46,.18)
    notify("סיירת הנמל בעקבותיך. אפשר לעצור בכל רגע" if chasing else "המרדף הופסק  ·  חזרה לשוטטות")

func refresh_aim() -> void:
    if camera.is_inside_tree():
        scanner.survey(0.,camera,get_viewport().get_visible_rect().size,commands.scanning,remote_id,true)

func _apply_device(id: String, value: int) -> void:
    var dev: Dictionary = grid.devices[id]
    match str(dev.kind):
        "person": crowd.apply_device(id,value)
        "car","drone": fleet.apply_device(id,value)
        "traffic":
            _signal_state[id]=value
            if value==0: _signal_state.erase(id)
            _change_light(dev,value)
        _:
            if id==deck.ID: deck.pan(value)
            else: city.apply_device(id,value)
            if dev.kind=="camera" and id==remote_id:
                if value==3: release_control()
                elif id==deck.ID: camera.aboard(deck,true)
                else: camera.yaw=dev.node.global_rotation.y
    if not _loading:
        if dev.kind in ["speaker","shutter","barrier","billboard"] and value>0:
            crowd.notice(grid.locate(id))
        if controls.options.subtitles and dev.kind=="person" and value==1:
            hud.caption("טלפון מצלצל")
    if dev.kind=="speaker" or not _loading:
        sound.device(id,dev.kind,value,grid.locate(id))

func _traffic_phase() -> void:
    var phase := int(_play_time/9.)
    if phase==_last_traffic_phase: return
    _last_traffic_phase=phase
    var j := 0
    for id in grid.by_kind.get("traffic",[]):
        if not _signal_state.has(id):
            _change_light(grid.devices[id],(j+phase)%2)
        j+=1

func _change_light(dev: Dictionary, value: int) -> void:
    city.apply_device(dev.id,value)
    var phase:=3 if grid.blackout else value
    fleet.set_signal(dev.crossing,phase)
    var left:=INF if _signal_state.has(dev.id) or grid.blackout else 9.-fmod(_play_time,9.)
    crowd.set_signal(dev.crossing,phase,left)

func _dark(on: bool) -> void:
    city.set_blackout(on)
    fleet.set_blackout(on)
    _last_traffic_phase=-1
    _traffic_phase()
    for id in _signal_state:
        _change_light(grid.devices[id],_signal_state[id])
    if not _loading:
        sound.cue("power")
        controls.vibrate(.54,.28)
        crowd.notice(player.position,27.)

func _story(index: int, choice: int) -> void:
    footprints.resolve(index,choice)
    crowd.set_story(index,choice,footprints.stage_node(index))
    if index==0: sound.place_singer(grid.locate("person_00"))
    if not _loading:
        sound.cue("link",-8.,.85)
        controls.vibrate(.3,.24)

func replay(index: int) -> void:
    if not grid.outcomes.has(str(index)): return
    if phone.is_open(): phone.close()
    toast_until = -1.
    commands.neutral()
    story_lens.start(index,int(grid.outcomes[str(index)]))

func _discovered(id: String) -> void:
    controls.vibrate(.16,.061)
    sound.cue("blip",-15.)
    for i in grid.clues.size():
        if id in grid.clues[i]:
            notify(Grid.Residents.CASES[i].title+"   ·   %d / 4" % grid.progress(i))

func _pulse(id: String) -> void:
    flash.append({"id":id,"at":elapsed})
    if flash.size()>21: flash.pop_front()
    sound.cue("link",-14.,.9+float(flash.size())*.07)
    controls.vibrate(.28,.105)

func notify(message: String) -> void:
    toast=message
    toast_until=elapsed+(4.15 if message.length()>42 else 2.38)

func mark_dirty() -> void:
    if _dirty_at<0: _dirty_at=elapsed+.46

func save_game(manual:=false) -> void:
    if not ready_to_play or not _save_enabled: return
    var p := player.last_floor()
    var ok := archive.write(grid.snapshot(),controls.options,{"feet":[p.x,p.y,p.z],
        "yaw":camera.yaw if remote_id=="" else player.actor.rotation.y,"time":_play_time,
        "parked":fleet.remember(), "in_car":remote_id if mode=="drive" else ""})
    _dirty_at=-1.
    if ok:
        save_stamp=elapsed
        if manual: notify("המשחק נשמר במחשב")
    else:
        notify("השמירה לא הצליחה. יש לבדוק את המקום הפנוי")

static func _queue_tail() -> void:
    pass

static func drain_renderer() -> void:
    if not RenderingServer.get_rendering_device(): return
    # Godot 4.7.2 can enter PRE_EXIT_LANGUAGES with pipeline builds still
    # queued, leaving idle workers asleep. Submit the low-priority marker
    # after the final render commands and wait until it clears the FIFO.
    RenderingServer.force_sync()
    var marker:=WorkerThreadPool.add_task(_queue_tail,false,"Remote last frame")
    WorkerThreadPool.wait_for_task_completion(marker)

func finish() -> void:
    if _closing: return
    _closing = true
    access.cancel()
    save_game()
    ready_to_play = false
    sound.silence()
    fleet.silence()
    control_room.close()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await sound.drain()
    # Flush the detached camera textures before destroying their viewports.
    if DisplayServer.get_name()!="headless":
        get_window().disable_3d=true
        await get_tree().process_frame
        await get_tree().process_frame
        drain_renderer()
    get_tree().quit()

func _physics_process(dt: float) -> void:
    if not ready_to_play: return
    if photo.visible: return
    if not _garage_pending.is_empty():
        fleet.restore(_garage_pending)
        for id in fleet.remember():
            grid.modes[id] = 0
        _garage_pending = {}
    if _restore_pos!=null:
        player.safe_start(_restore_pos)
        _restore_pos=null
    if not _seat_pending.is_empty():
        if fleet.remember().has(_seat_pending):
            take_control(_seat_pending,true)
        _seat_pending=""
    if phone.is_open():
        if phone.page not in ["pause","settings","help","mapping"] and not player.driving:
            player.actor.animate(dt,0.,"ground",true)
            if mode=="foot":
                camera.follow(dt,player,false,true)
        return
    if story_lens.active():
        crowd.tick(dt,story_lens.global_position,pilot_position())
        street_life.tick(dt,pilot_position(),story_lens.global_position)
        return
    if commands.wheel_open:
        dt*=.18
    _play_time+=dt
    sky_show.tick(dt,camera.global_position)
    footfalls.tick(dt)
    _traffic_phase()
    var stick := Vector2.ZERO if arrival.active() else controls.motion()
    var car := mode in ["car","drive"]
    var movement := Vector2(stick.x,commands.driving_pedals()) if car else stick
    var up := 0.
    if mode=="drone":
        up=commands.driving_pedals() if controls.family!="keyboard" else Input.get_axis("r_sprint","r_jump")
    var brake := Input.is_action_pressed("r_jump") if car else Input.is_action_pressed("r_sprint")
    if access.active():
        fleet.tick(dt,pilot_position(),remote_id,Vector2.ZERO,0.,mode=="drive")
        access.tick(dt)
    else:
        fleet.tick(dt,road_target(),remote_id,movement,up,brake)
        _navigate(dt,stick)
    _simulate(dt,stick)

func _navigate(dt: float, stick: Vector2) -> void:
    if not commands.wheel_open and not arrival.active():
        camera.turn(dt,controls.camera_delta(dt))
    if mode=="foot" and not commands.scanning and not commands.wheel_open:
        crowd.meet_eyes(player.actor,scanner.aimed)
    if not player.driving:
        var sprint := commands.run_latched or Input.is_action_pressed("r_sprint")
        player.step(dt,stick if remote_id=="" else Vector2.ZERO,camera.yaw,sprint,
            commands.scanning or remote_id!="" or commands.wheel_open,commands.scanning)
    if mode=="foot":
        camera.follow(dt,player,commands.scanning,false)
        close_car=grid.nearest("car",player.global_position,4.25)
    elif mode=="camera":
        if remote_id==deck.ID: camera.aboard(deck)
        else: camera.cctv(grid.devices[remote_id].node)
    else:
        drive_speed=fleet.speed_of(remote_id)
        if camera.in_cabin:
            camera.cabin(fleet.cabin_transform(remote_id,camera.cabin_look))
        else:
            camera.vehicle(dt,grid.devices[remote_id].node,drive_speed)

func _simulate(dt: float, stick: Vector2) -> void:
    var pos := pilot_position()
    if chasing:
        chase_duration+=dt
        pursuit_distance=fleet.closest_pursuer(road_target())
    grid.tick(dt,pos)
    var eye := arrival.global_position if arrival.active() else camera.global_position
    crowd.tick(dt,eye,pos)
    street_life.tick(dt,pos,eye)
    if stick.length_squared()>.04: _last_move=elapsed
    if _last_move>save_stamp and elapsed-save_stamp>18.:
        mark_dirty()

func _process(dt: float) -> void:
    if not ready_to_play: return
    if photo.visible:
        photo.tick(dt)
        control_room.tick(dt,photo.eye,true)
        weather.tick(0.,photo.eye.global_position)
        return
    if remote_id==deck.ID: camera.aboard(deck)
    elapsed+=dt
    while not flash.is_empty() and elapsed-flash[0].at>1.2:
        flash.pop_front()
    if arrival.active():
        arrival.tick(dt)
    elif phone.is_open():
        phone.stick(dt)
    elif story_lens.active():
        story_lens.tick(dt)
        if not story_lens.active(): commands.neutral()
    elif not access.active():
        commands.tick(dt)
        if not commands.wheel_open:
            scanner.survey(dt,camera,get_viewport().get_visible_rect().size,commands.scanning,remote_id)
    if _dirty_at>0 and elapsed>_dirty_at:
        save_game()
    var eye: Camera3D=arrival if arrival.active() else (story_lens if story_lens.active() else camera)
    control_room.tick(dt,eye,phone.is_open())
    var singing: bool = grid.modes["person_00"]==0
    var listening_at := eye.global_position
    weather.tick(dt,listening_at,camera.in_cabin and not story_lens.active())
    sound.mix_frame(dt,listening_at,grid.blackout,singing,chasing,INF if fleet.disruption_remaining()>0. else pursuit_distance,
        mode in ["car","drive"],drive_speed,mode=="drone",phone.is_open())
    hud.queue_redraw()
    handset.queue_redraw()
