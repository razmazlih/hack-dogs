extends SceneTree
## Full simulation test. Uses actual InputEvents and the same main scene as the Mac build.
var g
var checked := 0
var problems := 0

func _init() -> void:
    if not OS.get_cmdline_user_args().has("--qa"):
        push_error("Use --qa to isolate the archive.")
        quit(2)
        return
    run.call_deferred()

func check(value: bool, description: String) -> void:
    checked += 1
    if not value:
        push_error(description)
        problems += 1

func frames(n:int=1) -> void:
    for i in n: await physics_frame

func check_probes(suffix: String) -> void:
    var quay: Texture2D = load("res://art/vehicles/quay%s.res"%suffix)
    var avenue: Texture2D = load("res://art/vehicles/avenue%s.res"%suffix)
    var art = g.fleet._cars["car_00"].art
    var paint: ShaderMaterial = art.shell.get_surface_override_material(art._slots.body)
    check(quay!=null and avenue!=null and quay!=avenue,"Different quay and avenue panoramas")
    check(paint.get_shader_parameter("quay")==quay and paint.get_shader_parameter("avenue")==avenue,
        "The clock changes both clear-coat reflections")
    check(g.Actor.FABRIC.get_shader_parameter("quay")==quay,"Sunglasses reflect the current sky")
    for glass in [g.city._windows,g.city._cases]:
        check(glass.get_shader_parameter("street_view")==avenue,"Matching sky on shop windows")

func pad(button: int, pressed: bool) -> void:
    var e:=InputEventJoypadButton.new()
    e.button_index=button
    e.pressed=pressed
    e.device=0
    Input.parse_input_event(e)
    Input.flush_buffered_events()
    await process_frame

func tap(button: int) -> void:
    await pad(button,true)
    await pad(button,false)

func axis(which: JoyAxis, value: float) -> void:
    var e:=InputEventJoypadMotion.new()
    e.axis=which
    e.axis_value=value
    e.device=0
    Input.parse_input_event(e)
    Input.flush_buffered_events()
    await process_frame

func key(code: Key, pressed: bool) -> void:
    var e:=InputEventKey.new()
    e.physical_keycode=code
    e.keycode=code
    e.pressed=pressed
    Input.parse_input_event(e)
    Input.flush_buffered_events()
    await process_frame

func walk_surface(start: Vector3, expected: String) -> void:
    g.player.stand(start)
    g.camera.yaw=0.
    var contacts: int = g.footfalls.planted
    await frames(25)
    await axis(JOY_AXIS_LEFT_Y,-1.)
    await frames(65)
    await axis(JOY_AXIS_LEFT_Y,0.)
    check(g.footfalls.planted-contacts>=2 and g.footfalls.last_sound==expected,
        "Terrain contact at %s expected %s, got %s"%[start,expected,g.footfalls.last_sound])

func _test_chart() -> void:
    const Chart = preload("res://ui/chart.gd")
    var map := Chart.raster(g.city)
    check(map.get_size()==Vector2i(g.chart.texture.get_size()),"Shared radar and phone chart")
    var margin := Rect2(-152.,-152.,304.,304.)
    for id in g.grid.devices:
        check(margin.has_point(g.handset.on_chart(g.grid.locate(id))),"Map pin escaped the frame "+id)
    for sample in [[Vector2(-142.,33.),Chart.SEA],[Vector2(-112.,33.),Chart.FORESHORE],
            [Vector2(2.,33.),Chart.ROAD],[Vector2(-46.,-86.),Chart.ROOF],
            [Vector2(21.,84.),Chart.ROOF],[Vector2(34.,33.),Chart.LAND]]:
        var pixel := Vector2i(Chart.uv(sample[0])*Chart.PIXELS)
        check(map.get_pixelv(pixel).is_equal_approx(sample[1]),"Chart aligns with the city at "+str(sample[0]))

func run() -> void:
    g = load("res://app/remote.tscn").instantiate()
    root.add_child(g)
    await frames(9)
    check(g.ready_to_play and g.grid.devices.size()>=200, "City registration")
    _test_chart()
    check(g.grid.by_kind.person.size()==42 and g.grid.by_kind.car.size()==42, "Cast and vehicles")
    check(g.scanner.aimed=="person_00","Opening selection · "+g.scanner.aimed)
    check(g.player.is_on_floor() and g.player.position.distance_to(g.player.START)<.25,"Spawn on ground")
    check(g.camera.current and not g.arrival.active(),"QA starts on foot")
    g.arrival.start()
    await frames(21)
    check(g.arrival.active() and g.arrival.progress>0. and g.arrival.global_position.distance_to(g.camera.global_position)>12.,
        "Arrival starts over the live harbour")
    await tap(JOY_BUTTON_A)
    await frames(3)
    check(g.camera.current and not g.arrival.active() and g.player.is_on_floor(),"Confirm skips without jumping")
    for i in g.grid.clues.size():
        for id in g.grid.clues[i]:
            check(g.grid.devices.has(id),"Missing clue in world")
    await pad(JOY_BUTTON_LEFT_SHOULDER,true)
    await frames(17)
    check(g.commands.scanning and g.grid.scanned.has("person_00"),"Scan the singer")
    await tap(JOY_BUTTON_Y)
    await pad(JOY_BUTTON_LEFT_SHOULDER,false)
    check(g.phone.page=="device" and g.phone.arg=="person_00","Open profile from scan")
    await tap(JOY_BUTTON_A)
    check(g.phone.arg=="person_01","Follow the SMS")
    await tap(JOY_BUTTON_A)
    check(g.phone.arg=="person_02","Second contact")
    await tap(JOY_BUTTON_DPAD_DOWN)
    await tap(JOY_BUTTON_A)
    check(g.phone.page=="case" and g.grid.progress(0)==3,"Open case from a witness")
    await tap(JOY_BUTTON_A)
    check(not g.phone.is_open() and g.grid.target==g.grid.clues[0][3],"Track a real nearby camera")
    await frames(5)
    await pad(JOY_BUTTON_LEFT_SHOULDER,true)
    await frames(21)
    await pad(JOY_BUTTON_LEFT_SHOULDER,false)
    check(g.grid.progress(0)==4,"Camera completes evidence")
    await tap(JOY_BUTTON_DPAD_UP)
    check(g.phone.page=="home","Phone opened")
    await tap(JOY_BUTTON_DPAD_DOWN)
    await tap(JOY_BUTTON_A)
    await tap(JOY_BUTTON_A)
    check(g.phone.page=="case" and g.phone.arg==0,"Case history")
    await tap(JOY_BUTTON_A)
    check(g.grid.outcomes.get("0",-1)==0,"Resolve first story with controller")
    check(g.story_lens.active() and g.story_lens.current and not g.player.visible,"View physical consequence")
    await tap(JOY_BUTTON_START)
    check(not g.phone.is_open() and not g.story_lens.active() and g.camera.current,"Skip the result")
    g.phone.open("case",0)
    await tap(JOY_BUTTON_A)
    check(g.story_lens.active(),"Replay an outcome without changing it")
    g.story_lens.tick(6.5)
    check(g.player.visible and g.camera.current,"Return from the cinematic")
    g.return_home()
    await frames(4)
    await tap(JOY_BUTTON_X)
    check(g.grid.chain.size()==1,"Link button")
    await tap(JOY_BUTTON_DPAD_RIGHT)
    await tap(JOY_BUTTON_X)
    await tap(JOY_BUTTON_DPAD_RIGHT)
    await tap(JOY_BUTTON_X)
    check(g.grid.chain.size()==3,"Build 3 links")
    # Moving people can replace a departing target between D-pad events.
    # Verify each transition in order, even if two steps address the same device.
    var observed: Array = []
    var collect := func(id, mode): observed.append({"id":id, "mode":mode})
    g.grid.switched.connect(collect)
    await tap(JOY_BUTTON_DPAD_DOWN)
    await frames(60)
    g.grid.switched.disconnect(collect)
    check(g.grid.scheduled.is_empty(),"Chain finished")
    check(observed==g.grid.chain,"Every chained action fired in order")
    var final_modes := {}
    for step in g.grid.chain: final_modes[step.id]=step.mode
    for id in final_modes:
        check(g.grid.modes[id]==final_modes[id],"Final chained state "+str(id))
    await pad(JOY_BUTTON_RIGHT_SHOULDER,true)
    await frames(24)
    check(g.commands.wheel_open,"Long press wheel")
    await axis(JOY_AXIS_RIGHT_X,1.)
    await frames(4)
    check(g.commands.wheel_selection in [1,2],"Analog wheel choice")
    await pad(JOY_BUTTON_RIGHT_SHOULDER,false)
    await axis(JOY_AXIS_RIGHT_X,0.)
    check(not g.commands.wheel_open,"Select on release")
    await tap(JOY_BUTTON_BACK)
    check(g.chasing and g.fleet.is_chasing(),"Optional pursuit")
    check(g.fleet.pursuit_positions().size()==2,"Patrol and aircraft")
    await tap(JOY_BUTTON_DPAD_LEFT)
    check(g.fleet.disruption_remaining()>5.,"Disrupt the patrol from the gamepad")
    await tap(JOY_BUTTON_BACK)
    check(not g.chasing and not g.fleet.is_chasing(),"Instant pursuit cancellation")
    g.return_home()
    await frames(4)
    var start: Vector3 = g.player.position
    await axis(JOY_AXIS_LEFT_Y,-1.)
    await frames(48)
    await axis(JOY_AXIS_LEFT_Y,0.)
    check(g.player.position.distance_to(start)>1.55,"Forward with left stick")
    check(g.footfalls.planted>=1 and g.footfalls.last_sound=="","Shoes strike dry paving")
    check(g.footfalls.last_foot.distance_to(g.player.position)<1.6,"Grounded sole follows walker")
    await tap(JOY_BUTTON_A)
    await frames(11)
    check(g.player.position.y>.35,"Jump")
    await frames(50)
    check(g.player.is_on_floor(),"Land")
    g.player.stand(Vector3(-73.92,.08,23.))
    await frames(5)
    await tap(JOY_BUTTON_Y)
    check(g.access.phase==g.access.Phase.WALK,"Walk from the far side of the coupe")
    for i in 225:
        if g.access.phase!=g.access.Phase.WALK: break
        await frames(1)
    check(g.access.phase==g.access.Phase.ENTER,"Swing door after walking")
    check(g.player.position.distance_to(g.fleet.boarding_spot("car_00"))<.33,
        "Finish approach beside driver's seat")
    await frames(33)
    check(g.fleet._boarding and absf(g.fleet._boarding._leaf.rotation.y)>.69,"Driver door opens")
    check(g.mode=="drive" and not g.player.visible,"Enter parked coupe")
    await tap(JOY_BUTTON_START)
    var held_phase: float = g.access.elapsed
    await frames(6)
    check(g.phone.page=="pause" and g.access.elapsed==held_phase,"Door animation pauses with game")
    await tap(JOY_BUTTON_B)
    await frames(59)
    check(not g.access.active() and not g.fleet._boarding,"Door latches behind driver")
    await tap(JOY_BUTTON_Y)
    check(g.access.phase==g.access.Phase.EXIT,"Stationary exit animates")
    await frames(86)
    check(g.mode=="foot" and g.player.position.distance_to(g.fleet.boarding_spot("car_00"))<.16,
        "Exit returns to planted foot location")
    await tap(JOY_BUTTON_Y)
    await tap(JOY_BUTTON_Y)
    check(g.mode=="drive" and not g.access.active(),"Immediate skip restores controls")
    await tap(JOY_BUTTON_DPAD_RIGHT)
    check(g.camera.in_cabin and g.camera.near<.03,"Cabin via D-pad")
    check(g.camera.position.distance_to(g.pilot_position())<1.8,"Interior follows seat")
    await pad(JOY_BUTTON_LEFT_SHOULDER,true)
    await tap(JOY_BUTTON_DPAD_RIGHT)
    check(g.camera.in_cabin,"Target selection takes priority while scanning")
    await pad(JOY_BUTTON_LEFT_SHOULDER,false)
    await key(KEY_V,true)
    await key(KEY_V,false)
    check(not g.camera.in_cabin and g.camera.near>.04,"Return to chase camera via V")
    await tap(JOY_BUTTON_DPAD_RIGHT)
    var pos: Vector3 = g.pilot_position()
    await axis(JOY_AXIS_TRIGGER_RIGHT,.95)
    await frames(55)
    await axis(JOY_AXIS_TRIGGER_RIGHT,0.)
    check(g.pilot_position().distance_to(pos)>1.,"Throttle")
    await tap(JOY_BUTTON_RIGHT_STICK)
    check(g.fleet._cars[g.remote_id].horn_elapsed<.25,"Horn via R3")
    await tap(JOY_BUTTON_LEFT_STICK)
    check(g.fleet.boost_remaining(g.remote_id)>0.,"Turbo via L3")
    await tap(JOY_BUTTON_Y)
    check(g.mode=="foot" and g.player.visible,"Exit with body restored")
    check(not g.camera.in_cabin and g.camera.near>.04,"Restore outdoor lens after exiting a car")
    check(g.fleet.remember().has("car_00"),"Player parking recorded")
    var feet: Vector3=g.player.position
    g.take_control("drone_00",false)
    await frames(5)
    var above: Vector3 = g.pilot_position()
    await axis(JOY_AXIS_TRIGGER_RIGHT,1.)
    await frames(26)
    await axis(JOY_AXIS_TRIGGER_RIGHT,0.)
    check(g.pilot_position().y>above.y+.35,"Fly using trigger")
    await tap(JOY_BUTTON_B)
    check(g.mode=="foot" and g.player.position.distance_to(feet)<.12,"Return from remote")
    var lens: String = g.grid.clues[0][3]
    g.take_control(lens,false)
    await frames(3)
    check(g.mode=="camera" and g.camera.position.distance_to(g.grid.locate(lens))<1.,"Security camera POV")
    g.grid.activate(lens,3)
    check(g.mode=="foot","Camera disabled while viewing")
    check_probes("")
    g.phone.open("powers")
    var high_sun: int=g.phone.rows.find_custom(func(row):return row.action=="noon")
    check(high_sun>=0,"Noon on phone")
    g.phone.cursor=high_sun
    g.phone.choose()
    check(g.coast.noon and not g.coast.night and g.clock_text().begins_with("12"),"Bright daylight")
    check_probes("_noon")
    var sun_axis: Vector3=g.coast.sunlight.global_basis.z
    var glint: Vector3=g.coast._water_material.get_shader_parameter("key_light")
    check(absf(rad_to_deg(asin(sun_axis.y))-48.)<.1 and sun_axis.dot(glint)>.999,"Match sky and sea to sun")
    g.switch_hour()
    check(not g.coast.noon,"Night excludes daylight")
    check(g.coast.night and g.controls.options.night,"Night ambience")
    check_probes("_night")
    g.switch_rain()
    check(g.coast.raining and g.weather.visible and g.sound._rain,"Local rain enabled")
    check(g.Actor.FABRIC.get_shader_parameter("raining") and g.Actor.FABRIC.get_shader_parameter("night"),
        "Character dampness and phone light follow the district")
    g.weather._roof_map()
    check(g.weather.sheltered(Vector3(-83.,0.,21.3)) and not g.weather.sheltered(Vector3(-87.,0.,21.3)),
        "Canvas protects against a shower only inside the canopy")
    var start_level: float = g.weather.water_level
    check(start_level>0. and start_level<1.,"Rain wets the pores before pooling")
    g.weather.tick(3.,g.camera.position)
    check(g.weather.water_level>start_level and g.weather.water_level<1.,"Puddles are still filling after three seconds")
    g.weather.tick(3.,g.camera.position)
    check(g.weather.water_level==1. and g.city.rain_surfaces.size()==6,"Water level saturates")
    for material in g.city.rain_surfaces:
        check(material.get_shader_parameter("water_level")==1.,"Opaque surface receives rain")
    await walk_surface(Vector3(-88.,.11,23.),"splash")
    check(g.footfalls.visible,"Spray while stepping in rain")
    g.switch_rain()
    check(not g.coast.raining and not g.weather.visible,"Local rain disabled")
    g.weather.tick(16.,g.camera.position)
    var residual: float = g.weather.water_level
    g.weather.tick(0.,g.camera.position)
    check(is_equal_approx(residual,.5) and g.weather.water_level==residual,"Puddles recede and hold in photo mode")
    g.weather.tick(33.,g.camera.position)
    check(g.weather.water_level==0.,"Drainage stops at dry paving")
    await walk_surface(Vector3(-104.5,.11,13.),"plank")
    await walk_surface(Vector3(-111.4,.07,3.),"gravel")
    check(g.footfalls.visible and g.footfalls.multimesh.visible_instance_count>=4,"Sand tracks")
    await walk_surface(Vector3(-115.07,-.39,3.),"splash")
    var wave: Vector4 = g.coast._water_material.get_shader_parameter("step_%d" % ((g.coast._shore_step+3)%4))
    check(wave.w>0. and absf(wave.x-g.footfalls.last_foot.x)<.005 and absf(wave.y-g.footfalls.last_foot.z)<.005,
        "A planted shoe sends a ripple from its contact with the surf")
    g.footfalls.tick(13.3)
    check(not g.footfalls.visible,"Expired tracks")
    g.switch_hour()
    g.grid.toggle_power()
    check(g.grid.blackout,"Block-wide outage")
    g.grid.toggle_power()
    g.grid.batch("festival")
    check(g.grid.modes.person_00==2 and g.grid.modes[g.grid.by_kind.lamp[0]]==2,"City reacts")
    g.grid.batch("reset")
    check(g.active_count()==0,"Undo city effects")
    g.return_home()
    await frames(5)
    await pad(JOY_BUTTON_LEFT_SHOULDER,true)
    g._controller_changed(0,false)
    check(g.phone.page=="pause" and not g.commands.scanning,"Pause on controller loss")
    await pad(JOY_BUTTON_LEFT_SHOULDER,false)
    await key(KEY_ESCAPE,true)
    await key(KEY_ESCAPE,false)
    await key(KEY_W,true)
    await frames(12)
    await key(KEY_W,false)
    check(g.player.position.z<23.9,"Keyboard fallback after pad disconnect")
    check(not g.phone.is_open(),"Resume from pause")
    g.profile("person_00")
    await tap(JOY_BUTTON_DPAD_DOWN)
    await tap(JOY_BUTTON_DPAD_DOWN)
    await tap(JOY_BUTTON_A)
    check(g.phone.page=="thread" and g.phone.rows.size()==2,"A conversation for the scanned resident")
    await tap(JOY_BUTTON_DPAD_DOWN)
    await tap(JOY_BUTTON_A)
    check(g.grid.modes.person_01==2 and g.phone.rows.size()==3,"An answer makes the contact dance")
    await tap(JOY_BUTTON_A)
    check(not g.phone.is_open() and g.grid.target=="person_01","Find the contact on the street")
    g.grid.undo_last()
    check(g.grid.modes.person_01==0,"Undo dialogue effect")
    var still: Vector3 = g.player.position
    var pose: Transform3D = g.camera.global_transform
    await key(KEY_F2,true)
    await key(KEY_F2,false)
    check(g.photo.visible and g.photo.eye.current and not g.hud.visible,"Photo mode has its own camera")
    var afloat: Transform3D=g.deck.global_transform
    await axis(JOY_AXIS_LEFT_Y,-1.)
    await frames(15)
    await axis(JOY_AXIS_LEFT_Y,0.)
    await tap(JOY_BUTTON_DPAD_RIGHT)
    check(still==g.player.position and pose==g.camera.global_transform,"Photo movement leaves the player still")
    check(afloat==g.deck.global_transform,"No drifting ship while composing photo")
    check(g.photo.eye.position.distance_to(pose.origin)>.18 and g.photo.exposure>0.,"Travel and expose")
    g.photo.eye.global_position = Vector3(-248.,4.,18.)
    await frames(4)
    check(g.photo.eye.global_position.x< -247.,"Photo mode covers the offshore route")
    check(g.coast._bounce.global_position.distance_to(g.photo.eye.global_position)<2.4,
        "Moving the viewfinder repositions the sky fill even with time frozen")
    await tap(JOY_BUTTON_Y)
    check(g.photo.eye.global_transform.is_equal_approx(pose) and g.photo.exposure==0.,"Restore framing")
    await tap(JOY_BUTTON_B)
    check(g.hud.visible and g.camera.current and not g.photo.visible,"Return from viewfinder")
    check(g.coast._bounce.global_position.distance_to(g.camera.global_position)<2.4,
        "Leaving the viewfinder restores the sky fill")
    await frames(3)
    check(afloat!=g.deck.global_transform,"Ferry moves after leaving photo mode")
    g.phone.open("powers")
    var jump := -1
    for i in g.phone.rows.size():
        if g.phone.rows[i].action=="control_room": jump=i
    check(jump>=0,"Room shortcut in city controls")
    g.phone.cursor=jump
    g.phone.choose()
    await frames(7)
    var room = g.control_room
    check(room.can_use() and room.channels.size()==g.grid.by_kind.camera.size(),"Front of live display")
    check(g.grid.modes[room.Door]==1 and not g.phone.is_open(),"Garage opens for exit")
    var feed: String = room.id()
    await tap(JOY_BUTTON_DPAD_RIGHT)
    check(room.id()!=feed,"Cycle security feed")
    await tap(JOY_BUTTON_DPAD_LEFT)
    check(room.id()==feed,"Return to market feed")
    if g.grid.blackout: g.grid.toggle_power()
    g.grid.activate(feed,3)
    check(room.offline(),"Disabled camera drops link")
    await tap(JOY_BUTTON_RIGHT_SHOULDER)
    check(not room.offline(),"Reconnect disabled camera")
    g.grid.activate("person_00",0)
    var before_event: Dictionary=g.grid.modes.duplicate()
    await tap(JOY_BUTTON_RIGHT_SHOULDER)
    check(g.grid.modes.person_00==2,"Party reaches Lia")
    check(g.grid.modes.person_14==before_event.person_14,"Party excludes distant residents")
    g.grid.undo_last()
    check(g.grid.modes==before_event,"One step undoes the local broadcast")
    await tap(JOY_BUTTON_Y)
    check(g.mode=="camera" and g.remote_id==feed,"Enter viewed camera")
    await tap(JOY_BUTTON_B)
    check(g.mode=="foot" and room.can_use(),"Back to display")
    await tap(JOY_BUTTON_DPAD_LEFT)
    check(room.at_sea() and room.id()==g.deck.ID,"Wrap from market camera to ferry")
    g.grid.activate(g.deck.ID,0)
    var original_lens: Vector3=room.pose().basis.z
    await tap(JOY_BUTTON_RIGHT_SHOULDER)
    check(g.grid.modes[g.deck.ID]==1 and room.pose().basis.z.dot(original_lens)<.76,"Rotate deck camera")
    var shore: Vector3=g.player.position
    await tap(JOY_BUTTON_Y)
    var aboard: Vector3=g.camera.global_position
    await frames(30)
    check(g.remote_id==g.deck.ID and g.camera.position.distance_to(aboard)>1.,"Live feed follows the sailing ferry")
    var ferry=g.coast._ferry
    var swell: PackedVector4Array = g.coast._water_material.get_shader_parameter("offshore")
    check(swell.size()==3 and swell==ferry._foam.get_shader_parameter("offshore"),"Launch wake follows the sea surface")
    check(ferry._deck and ferry._deck.visible and ferry._deck._cast.size()==4,"Deck uses four moving passenger rigs")
    check(g.road_target().distance_to(shore)<.1 and g.pilot_position().x< -156.,"Pursuit stays on shore")
    check(g.camera.global_position.distance_to(g.deck.global_position)<.21,"Optical centre follows deck")
    check(g.handset.on_chart(g.pilot_position()).x>=-151.,"Offshore pin on chart")
    g.grid.activate(g.deck.ID,3)
    check(g.mode=="foot" and room.offline(),"Return to shore after feed disconnect")
    await tap(JOY_BUTTON_RIGHT_SHOULDER)
    check(not room.offline(),"Restart ferry camera")
    await tap(JOY_BUTTON_DPAD_RIGHT)
    check(room.id()==feed,"Return from ferry to street camera")
    g.return_home()
    g.phone.open("powers")
    var deck_row: int=g.phone.rows.find_custom(func(row):return row.action=="control" and row.value==g.deck.ID)
    check(deck_row>=0,"Direct ferry access")
    g.phone.cursor=deck_row
    g.phone.choose()
    await frames(2)
    check(g.mode=="camera" and g.remote_id==g.deck.ID,"Connect from phone")
    await tap(JOY_BUTTON_B)
    check(g.mode=="foot" and g.player.position.x> -115.,"Return from offshore view")
    await frames(24)
    check(not ferry._deck.visible and ferry._launch.mesh==ferry._outer,"Release deck animation and draw the shore model")
    g.return_home()
    await frames(5)
    check(not room.can_use(),"Room controls released at the market")
    g.phone.open("powers")
    var fireworks: int=g.phone.rows.find_custom(func(row):return row.action=="sky_show")
    check(fireworks>=0,"Sky show trigger in city controls")
    g.phone.cursor=fireworks
    g.phone.choose()
    await frames(52)
    check(g.sky_show.active and g.coast.night and g.player.position.x< -109.,"Show at the beach")
    check(g.sky_show.sounds==1,"Hear the opening burst")
    g.phone.open("powers")
    var paused_show: float=g.sky_show.elapsed
    await frames(4)
    check(paused_show==g.sky_show.elapsed,"Pause display when on the phone")
    g.phone.cursor=fireworks
    g.phone.choose()
    check(not g.sky_show.active and not g.sky_show.visible,"End the show")
    g.return_home()
    for i in range(30,42):
        var local_id: String = "person_%02d"%i
        g.phone.open("device",local_id)
        check(g.phone.rows[1].action=="thread","Standalone business conversation "+local_id)
        g.phone.open("thread",local_id)
        check(g.phone.rows.size()>=2,"Reply options "+local_id)
    g.phone.open("settings")
    g.phone.adjust(1)
    check(g._quality==2 and g.controls.options.native and g.coast.environment.ssr_max_steps==100,"1:1 preset")
    g.phone.adjust(1)
    check(g._quality==0 and not g.controls.options.native and not g.controls.options.quality,"Performance preset")
    g.phone.adjust(1)
    check(g._quality==1 and g.controls.options.quality and g.coast.environment.ssr_max_steps==54,"Restore quality")
    for k in ["home","categories","help","settings","powers","mapping","chain","cases","pause"]:
        g.phone.open(k)
        check(g.phone.rows.size()>0,"Menu "+k)
    for k in g.grid.by_kind:
        g.phone.open("kind",k)
        g.phone.choose()
        check(g.phone.page=="device" and g.phone.rows.size()>0,"Category "+k)
    for i in g.grid.clues.size():
        for clue in g.grid.clues[i]: g.grid.inspect(clue)
        for j in 3:
            check(g.grid.resolve(i,j),"Branch")
            g.phone.open("case",i)
            check(not g.phone.note.is_empty(),"Persistent outcome in handset")
    g.phone.close()
    await frames(7)
    print("PLAY  |  %d controls, physical and story assertions  |  errors = %d" % [checked,problems])
    g.sound.silence()
    g.fleet.silence()
    await g.sound.drain()
    g.queue_free()
    await process_frame
    quit(1 if problems else 0)
