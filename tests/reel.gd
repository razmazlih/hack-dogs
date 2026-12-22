extends SceneTree
## Capture the running game at 24 fps. Use --fixed-fps 24 --write-movie /path/reel.avi
## --resolution 1280x720 --script res://tests/reel.gd -- --qa --exercise-audio
const FPS := 24
const MAIN_LENGTH := 34 * FPS
const CHAT_FRAMES := 5 * FPS
const CLIMB_FRAMES := 3 * FPS
const DRIVE_FRAMES := 3 * FPS
const LENGTH := MAIN_LENGTH + CHAT_FRAMES + CLIMB_FRAMES + DRIVE_FRAMES
const LIA := "person_00"
const MARKET_LINKS := {310: "speaker_-932_55", 331: "lamp_-927_-70", 352: "billboard_-880_-12"}
var game
var failed := false
var contact_sheet := ""
const KEYFRAMES := [2,43,83,138,209,276,328,401,462,508,559,590,614,627,644,665,689,710,731,755,811,850,896,952,1060]


func _init() -> void:
    if not OS.get_cmdline_user_args().has("--qa"):
        push_error("Pass --qa after -- to isolate this recording from the save.")
        quit(2)
        return
    if not Engine.get_write_movie_path().is_empty():
        # MovieWriter reads the project overrides after _init, even with --resolution.
        # Match the actual render size in memory to avoid a second scaling pass.
        var size := DisplayServer.window_get_size()
        ProjectSettings.set_setting("display/window/size/window_width_override", size.x)
        ProjectSettings.set_setting("display/window/size/window_height_override", size.y)
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--keyframes="):
            contact_sheet = arg.trim_prefix("--keyframes=")
            DirAccess.make_dir_recursive_absolute(contact_sheet)
    _record.call_deferred()


func _duration() -> int: return LENGTH
func _keys() -> Array: return KEYFRAMES


func _record() -> void:
    var frames := _duration()
    game = load("res://app/remote.tscn").instantiate()
    root.add_child(game)
    game.controls.set_pad(0)
    for frame in frames:
        _direct(frame)
        if frame >= frames - 16:
            AudioServer.set_bus_volume_linear(0, 1. - smoothstep(frames - 16, frames - 4, frame))
        if frame == frames - 4 or failed:
            # Allow the final audio buffer to clear before the engine closes the streams.
            game.sound.silence()
            game.fleet.silence()
        if failed:
            break
        await process_frame
        if not contact_sheet.is_empty() and frame in _keys():
            RenderingServer.force_draw(false)
            var img := root.get_texture().get_image()
            var out := contact_sheet.path_join("%04d.png"%frame)
            _check(img.save_png(out)==OK,"Capture failed")
            print(out,"  ",game.mode,"  ",game.pilot_position())
    game.drain_renderer()
    if DisplayServer.get_name()=="headless":
        game.ready_to_play=false
        await game.sound.drain()
        game.queue_free()
        await process_frame
    print("REEL  |  ",frames," frames at ",FPS," fps · ", "interrupted" if failed else "OK")
    quit(1 if failed else 0)


func _check(ok: bool, message: String) -> void:
    if not ok:
        push_error("Reel interrupted. " + message)
        failed = true


func _button(button: JoyButton, pressed: bool) -> void:
    var event := InputEventJoypadButton.new()
    event.button_index = button
    event.pressed = pressed
    Input.parse_input_event(event)
    Input.flush_buffered_events()


func _tap(button: JoyButton) -> void:
    _button(button, true)
    _button(button, false)


func _axis(axis: JoyAxis, value: float) -> void:
    var event := InputEventJoypadMotion.new()
    event.axis = axis
    event.axis_value = value
    Input.parse_input_event(event)
    Input.flush_buffered_events()


func _target(id: String) -> void:
    # Use the same on-screen list and wraparound as the player's D-pad.
    game.refresh_aim()
    var index: int = game.scanner.candidates.find(id)
    if index < 0:
        _check(false, "Scanner lost sight of " + id)
        return
    game.scanner.cycle(index - game.scanner.candidates.find(game.scanner.aimed))


func _messages(frame: int) -> void:
    match frame:
        0,6:
            _tap(JOY_BUTTON_DPAD_DOWN)
        13:
            _tap(JOY_BUTTON_A)
        16:
            _check(game.phone.page=="thread" and game.phone.arg==LIA, "No conversation")
        45:
            _tap(JOY_BUTTON_DPAD_DOWN)
        58:
            _tap(JOY_BUTTON_A)
        61:
            _check(game.grid.replies.has(LIA) and game.grid.modes.person_01==2, "Reply lost")


func _climb(frame: int) -> void:
    # Cut to the side of the parked car. The mantle uses regular jump input.
    if frame==0:
        game.switch_hour()
        game.player.stand(Vector3(-73.56,.041,23.))
        game.player.actor.rotation.y = -PI*.5
        game.camera.reset()
    game.camera.yaw = lerpf(-.80,-1.84,smoothstep(0.,64.,frame))
    game.camera.pitch = lerpf(-.162,-.372,smoothstep(12.,60.,frame))
    if frame==17: _tap(JOY_BUTTON_A)
    if frame==25: _check(game.player.state=="climb","Vehicle mantle did not start")
    if frame==52: _check(game.player.position.y>1.2,"Could not stand on roof")
    if frame==57: _tap(JOY_BUTTON_Y)


func _ride(frame: int) -> void:
    match frame:
        0:
            _check(game.mode=="drive" and game.remote_id=="car_00","Driver not in car")
            game.switch_rain()
        8:
            _tap(JOY_BUTTON_DPAD_RIGHT)
            _axis(JOY_AXIS_TRIGGER_RIGHT,.29)
        16:
            _check(game.camera.in_cabin and game.coast.raining,"Cabin view unavailable")
        34:
            _axis(JOY_AXIS_RIGHT_X,-.29)
        42:
            _axis(JOY_AXIS_RIGHT_X,0.)
        60:
            _tap(JOY_BUTTON_DPAD_RIGHT)
            game.switch_hour()


func _direct(frame: int) -> void:
    if frame>=228:
        if frame<228+CHAT_FRAMES:
            _messages(frame-228)
            return
        frame -= CHAT_FRAMES
    if frame>=480:
        if frame<480+CLIMB_FRAMES:
            _climb(frame-480)
            return
        frame -= CLIMB_FRAMES
        if frame<480+DRIVE_FRAMES:
            _ride(frame-480)
            return
        frame -= DRIVE_FRAMES
    # Pan from the water into the market, then walk to the singer.
    if frame <= 75:
        var turn := smoothstep(0., 75., frame)
        game.camera.yaw = lerpf(1.24, .106, turn)
        game.camera.pitch = lerpf(-.055, -.097, turn)
        if frame == 0:
            game.camera.follow(0., game.player, false, false)
            game.refresh_aim()
    if frame >= 50 and frame <= 109:
        var pace := smoothstep(50., 61., frame) * (1. - smoothstep(101., 109., frame))
        _axis(JOY_AXIS_LEFT_Y, -.76 * pace)

    # Scan, message the sound engineer and invite Lia to dance.
    match frame:
        112, 256:
            _button(JOY_BUTTON_LEFT_SHOULDER, true)
            _target(LIA)
        156:
            _tap(JOY_BUTTON_Y)
            _button(JOY_BUTTON_LEFT_SHOULDER, false)
        157:
            _check(game.phone.page == "device" and game.phone.arg == LIA, "Missing Lia's profile.")
        252:
            _tap(JOY_BUTTON_START)
        263:
            _button(JOY_BUTTON_RIGHT_SHOULDER, true)
        278:
            _tap(JOY_BUTTON_DPAD_RIGHT)
        300:
            _button(JOY_BUTTON_RIGHT_SHOULDER, false)
        301:
            _check(game.grid.modes[LIA] == 2, "Dance action did not start.")

    if MARKET_LINKS.has(frame):
        _target(MARKET_LINKS[frame])
        _tap(JOY_BUTTON_X)
    match frame:
        375:
            _check(game.grid.chain.size() == 3, "Expected three linked actions.")
            _tap(JOY_BUTTON_DPAD_DOWN)
        391:
            _button(JOY_BUTTON_LEFT_SHOULDER, false)
        398:
            for id in MARKET_LINKS.values():
                _check(game.grid.modes[id] == 1, "Link did not activate " + id)
            game.switch_hour()
        413:
            game.grid.batch("festival")

    if frame >= 392 and frame < 480:
        game.camera.yaw = lerpf(.106, .69, smoothstep(392., 480., frame))
        var pace := smoothstep(397., 410., frame) * (1. - smoothstep(449., 463., frame))
        _axis(JOY_AXIS_LEFT_Y, -.46 * pace)

    # Night drive along the promenade. Cut to a look back before the next junction.
    match frame:
        483:
            _axis(JOY_AXIS_TRIGGER_RIGHT, .99)
        511:
            _tap(JOY_BUTTON_BACK)
        573:
            _check(game.mode == "drive" and game.chasing and game.drive_speed > 15., "Pursuit failed.")
            game.camera.turn(0., Vector2(PI - .06, -.038))
        602:
            _axis(JOY_AXIS_TRIGGER_RIGHT, 0.)
            _tap(JOY_BUTTON_BACK)
            game.switch_rain()
            game.switch_hour()
            game.take_control("drone_00", false)
        606:
            _axis(JOY_AXIS_TRIGGER_RIGHT, 1.)
            _axis(JOY_AXIS_LEFT_Y, -.96)

    # Climb over the roofs, bank toward the sunset and ease off the sticks.
    if frame >= 682 and frame <= 794:
        var bank := smoothstep(682., 705., frame) * (1. - smoothstep(757., 788., frame))
        _axis(JOY_AXIS_LEFT_X, .374 * bank)
        _axis(JOY_AXIS_LEFT_Y, lerpf(-.96, -.28, smoothstep(730., 794., frame)))
        _axis(JOY_AXIS_TRIGGER_RIGHT, 1. - smoothstep(719., 750., frame))
    if frame == MAIN_LENGTH - 1:
        _check(game.mode == "drone" and game.pilot_position().y > 26., "Drone did not clear roofs.")
