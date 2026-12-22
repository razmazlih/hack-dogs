extends SceneTree
## Exercise the ordinary graphical boot path twice, using a throwaway save.
## The headless and --qa paths skip the opening and cannot cover this case.
var path: String
var failures:=0

func _init() -> void:
    var args:=OS.get_cmdline_user_args()
    if DisplayServer.get_name()=="headless" or args.has("--qa") or not args.has("--test-launch"):
        push_error("Use a graphical display and -- --test-launch")
        quit(2)
        return
    path="user://arrival_test_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
    test.call_deferred()

func check(ok: bool, reason: String) -> void:
    if ok: return
    failures+=1
    push_error(reason)

func launch():
    var scene=load("res://app/remote.tscn").instantiate()
    scene.archive.file_path=path
    root.add_child(scene)
    for i in 8: await physics_frame
    check(scene.ready_to_play and scene._interactive,"Real graphical start")
    return scene

func unload(scene) -> void:
    scene.ready_to_play=false
    scene.sound.silence()
    scene.fleet.silence()
    scene.control_room.close()
    await scene.sound.drain()
    scene.queue_free()
    await process_frame
    await process_frame

func key(code: Key, down: bool) -> void:
    var e:=InputEventKey.new()
    e.physical_keycode=code
    e.keycode=code
    e.pressed=down
    Input.parse_input_event(e)
    Input.flush_buffered_events()
    await physics_frame

func test() -> void:
    var game=await launch()
    check(game.arrival.active(),"Show the shot on first launch")
    var noise:=InputEventJoypadMotion.new()
    noise.axis=JOY_AXIS_RIGHT_X
    noise.axis_value=.091
    Input.parse_input_event(noise)
    Input.flush_buffered_events()
    await process_frame
    check(game.arrival.active(),"Ignore idle stick drift")
    await key(KEY_SPACE,true)
    await key(KEY_SPACE,false)
    check(game.camera.current and game.player.is_on_floor(),"Space skips without jumping")
    game.arrival.start()
    await key(KEY_W,true)
    for i in 18: await physics_frame
    await key(KEY_W,false)
    check(game.camera.current and game.player.position.z<game.player.START.z-.22,"Movement skips and keeps walking")
    game.arrival.start()
    await key(KEY_ESCAPE,true)
    await key(KEY_ESCAPE,false)
    check(game.camera.current and game.phone.page=="pause","Pause from the opening")
    game.phone.close()
    game.save_game()
    check(FileAccess.file_exists(path),"Save for the second launch")
    await unload(game)
    game=await launch()
    check(game.camera.current and not game.arrival.active(),"Never replay the opening over a saved game")
    var controls=game.controls
    controls.release()
    controls=null
    await unload(game)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    for extra in ["",".previous",".new"]:
        if FileAccess.file_exists(path+extra):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path+extra))
    print("LAUNCH  |  new save · dead zone · keyboard · pause · continue · errors = ",failures)
    quit(1 if failures else 0)
