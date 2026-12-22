extends SceneTree
## Multiple actual scene loads against an isolated save, including the fallback file.
var errors := 0
var path := ""
var loaded

func _init() -> void:
    if not OS.get_cmdline_user_args().has("--qa"):
        quit(2)
        return
    path = "user://resume_qa_%d.json" % Time.get_ticks_usec()
    run.call_deferred()

func verify(ok: bool, reason: String) -> void:
    if not ok:
        push_error(reason)
        errors+=1

func launch() -> void:
    loaded = load("res://app/remote.tscn").instantiate()
    loaded.archive.file_path = path
    root.add_child(loaded)
    for n in 7: await physics_frame
    verify(loaded.ready_to_play and loaded._save_enabled,"Load isolated game instance")

func unload() -> void:
    loaded.sound.silence()
    loaded.fleet.silence()
    await loaded.sound.drain()
    loaded.queue_free()
    await process_frame
    await process_frame

func run() -> void:
    await launch()
    var grid = loaded.grid
    for i in grid.clues.size():
        for clue in grid.clues[i]: grid.inspect(clue)
        grid.resolve(i,i%3)
    grid.append_link("drone_01",2)
    grid.append_link("person_29",2)
    grid.condition = 4
    grid.target = "person_22"
    grid.activate("person_24",1)
    grid.toggle_power()
    loaded.switch_hour()
    loaded.controls.options.volume = .4
    loaded.controls.options.toggle_scan = true
    var key := InputEventJoypadButton.new()
    key.button_index = JOY_BUTTON_Y
    key.pressed = true
    verify(loaded.controls.bind("link",key),"Swap two buttons")
    loaded.player.stand(Vector3(-88,.05,-52))
    for n in 9: await physics_frame
    var saved_at: Vector3 = loaded.player.last_floor()
    loaded.save_game()
    var path_bytes := FileAccess.get_file_as_string(path)
    verify(path_bytes.length()>400,"Persistent snapshot on disk")
    grid=null
    await unload()
    await launch()
    verify(loaded.player.position.distance_to(saved_at)<.25,"Return to safe ground")
    verify(loaded.coast.night and loaded.grid.blackout,"Night and block power")
    verify(loaded.controls.options.toggle_scan and is_equal_approx(loaded.controls.options.volume,.4),"Settings")
    verify(key.is_action_pressed("r_link") and not key.is_action_pressed("r_use"),"Persisted button map")
    verify(loaded.grid.chain.size()==2 and loaded.grid.condition==4 and loaded.grid.target=="person_22","Planner and marker")
    verify(loaded.grid.modes.person_24==1,"Active human state")
    for i in 6:
        verify(loaded.grid.outcomes[str(i)]==i%3 and loaded.footprints._choices[i]==i%3,"Outcome restored")
        var pos: Vector3 = loaded.grid.locate(loaded.grid.clues[i][0])
        verify(pos.distance_to(loaded.footprints.focus_point(i))<7.,"Lead at their new location")
    loaded.take_control("car_00",true)
    for n in 5: await physics_frame
    loaded.save_game()
    await unload()
    await launch()
    verify(loaded.mode=="drive" and loaded.remote_id=="car_00" and not loaded.player.visible,"Resume from the driver's seat")
    loaded.release_control()
    verify(loaded.player.visible,"Restore walking body")
    await unload()
    var file := FileAccess.open(path,FileAccess.WRITE)
    file.store_string("{\"version\":1,\"settings\":{},\"grid\":{\"chain\":[false]}}")
    file.close()
    await launch()
    verify(loaded.grid.outcomes.size()==6 and loaded.coast.night,"Recover previous scene from malformed JSON values")
    await unload()
    for suffix in ["",".previous",".new"]:
        if FileAccess.file_exists(path+suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
    print("RESUME  |  4 boots · cases · people · car · controls · fallback  |  errors = ",errors)
    quit(1 if errors else 0)
