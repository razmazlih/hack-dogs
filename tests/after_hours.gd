extends "reel.gd"
## The real opening, a tracking shot of the ferry, then the player's deck
## camera, wet market, drive, control room and fireworks. One continuous world.
var bay: Camera3D
const OPENING := 6*FPS
# At the following boarding request a southbound hatchback is passing the door.
const DECK := 2*FPS

func _duration() -> int: return OPENING+DECK+27*FPS
func _keys() -> Array:
    var result := [2,20,42,61,80,92,101,109,117,129,137,143,205,220,238,250]
    for key in [2,32,59,68,94,124,139,160,181,191,199,207,214,223,240,272,295,
        323,350,371,395,415,446,470,498,516,543,567,596,619,637]:
        result.append(key+OPENING+(DECK if key>=60 else 0))
    return result

func _direct(frame: int) -> void:
    if frame==0:
        game.controls.options.prompts=2
        game.arrival.start()
    if frame<OPENING: return
    if frame==OPENING:
        _check(not game.arrival.active() and game.camera.current,"Arrival did not release the camera")
        game.switch_noon()
    var aboard := frame-OPENING-60
    if aboard<0:
        _port(frame-OPENING)
        return
    if aboard==0:
        game.take_control(game.deck.ID,false)
        game.camera.make_current()
        bay.queue_free()
        game.hud.show()
        game.toast_until=-2.
    if aboard<DECK:
        _axis(JOY_AXIS_RIGHT_X,-.28*sin(PI*aboard/DECK))
        return
    if aboard==DECK:
        _check(game.mode=="camera" and game.remote_id==game.deck.ID,"Deck feed unavailable")
        _axis(JOY_AXIS_RIGHT_X,0.)
        game.release_control()
    _port(frame-OPENING-DECK)

func _port(frame: int) -> void:
    if frame==0:
        game.coast._elapsed=3.58
        game.coast._ferry.tick(game.coast._elapsed)
        bay=Camera3D.new()
        game.add_child(bay)
        bay.fov=24.
        bay.make_current()
        game.hud.hide()
    if frame<60:
        var t:=float(frame)/60.
        var centre: Vector3=game.coast._ferry.global_position
        var relative:=Vector3(29.,8.15,-21.).lerp(Vector3(31.,4.52,-8.),t)
        bay.global_position=centre+relative
        bay.look_at(centre+Vector3.UP*2.21,Vector3.UP)
        return
    match frame:
        60:
            game.switch_rain()
            game.player.stand(Vector3(-87.24,.027,23.95))
            game.camera.yaw=-.205
            game.camera.pitch=-.067
            game.player.actor.rotation.y=game.camera.yaw
            game.camera.follow(0.,game.player,false,false)
            game.toast_until=-2.
        95:
            _check(game.coast.raining and game.crowd.raining,"Rain did not reach the street")
        135:
            game.switch_hour()
            game.player.stand(Vector3(-74.78,.054,22.94))
            game.camera.reset()
            game.camera.yaw=-1.42
            game.player.actor.rotation.y=-1.42
            game.camera.pitch=-.21
            game.camera.follow(0.,game.player,false,false)
            game.toast_until=-2.
        139:
            var coupe=game.grid.devices.car_00.node
            _check(not game.access.Motion.clear(coupe) and game.access.Motion.clear(coupe,false),
                "Expected traffic beside the driver door")
            _tap(JOY_BUTTON_Y)
        148:
            _check(game.access.active(),"Driver's door approach not active")
        199:
            _check(game.access.phase==game.access.Phase.ENTER,"No door swing after passing traffic")
        224:
            _check(game.mode=="drive" and game.remote_id=="car_00","Not seated in coupe")
        229:
            _tap(JOY_BUTTON_DPAD_RIGHT)
        234:
            _check(game.camera.in_cabin,"Missing cabin")
            _axis(JOY_AXIS_TRIGGER_RIGHT,.49)
        261:
            _axis(JOY_AXIS_RIGHT_X,-.28)
        270:
            _axis(JOY_AXIS_RIGHT_X,0.)
        297:
            _tap(JOY_BUTTON_DPAD_RIGHT)
            _axis(JOY_AXIS_TRIGGER_RIGHT,.88)
        329:
            _axis(JOY_AXIS_TRIGGER_RIGHT,0.)
            _axis(JOY_AXIS_TRIGGER_LEFT,.98)
        353:
            _axis(JOY_AXIS_TRIGGER_LEFT,0.)
        355:
            game.switch_rain()
            game.control_room.visit()
            game.toast_until=-2.
        379:
            _check(game.control_room.can_use(),"Control room outside reach")
            _tap(JOY_BUTTON_DPAD_RIGHT)
        401:
            _tap(JOY_BUTTON_DPAD_LEFT)
        422:
            _tap(JOY_BUTTON_RIGHT_SHOULDER)
        456:
            _check(game.grid.modes.person_00==2,"Broadcast did not reach the stage")
            _tap(JOY_BUTTON_Y)
        465:
            _check(game.mode=="camera","Unable to enter security feed")
        528:
            game.toggle_show()
            game.sky_show.elapsed=8.51
            game.coast._elapsed=1.18
            game.toast_until=-2.
        618:
            _check(game.sky_show.active and game.sky_show.sounds>2,"No harbour display")
    if frame>=71 and frame<=130:
        var speed:=smoothstep(71.,82.,frame)*(1.-smoothstep(115.,130.,frame))
        _axis(JOY_AXIS_LEFT_Y,-.48*speed)
        game.camera.yaw=lerpf(-.205,.19,smoothstep(71.,130.,frame))
    if frame>=465 and frame<=517:
        _axis(JOY_AXIS_RIGHT_X,-.108*sin(PI*(frame-465.)/52.))
    if frame>=528:
        game.camera.pitch=lerpf(.189,.275,smoothstep(528.,634.,frame))
