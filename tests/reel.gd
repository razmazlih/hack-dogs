extends SceneTree
## Capture the running game at 24 fps. Use --fixed-fps 24 --write-movie /path/reel.avi
## --resolution 1280x720 --script res://tests/reel.gd -- --qa --exercise-audio
const FPS := 24
const LENGTH := 34 * FPS
const LIA := "person_00"
const MARKET_LINKS := {310: "speaker_-932_55", 331: "lamp_-927_-70", 352: "billboard_-880_-12"}
var game
var failed := false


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
    _record.call_deferred()


func _record() -> void:
    game = load("res://app/remote.tscn").instantiate()
    root.add_child(game)
    game.controls.set_pad(0)
    for frame in LENGTH:
        _direct(frame)
        if frame >= LENGTH - 16:
            AudioServer.set_bus_volume_linear(0, 1. - smoothstep(LENGTH - 16, LENGTH - 4, frame))
        if frame == LENGTH - 4 or failed:
            # Allow the final audio buffer to clear before the engine closes the streams.
            game.sound.silence()
            game.fleet.silence()
        if failed:
            break
        await process_frame
    if DisplayServer.get_name()=="headless": await game.sound.drain()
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


func _direct(frame: int) -> void:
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

    # Scan, read the profile for four seconds and invite Lia to dance.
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
        480:
            game.take_control("car_00", true)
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
    if frame == LENGTH - 1:
        _check(game.mode == "drone" and game.pilot_position().y > 26., "Drone did not clear roofs.")
