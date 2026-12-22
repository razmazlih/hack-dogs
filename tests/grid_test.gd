extends SceneTree

const Grid = preload("res://gameplay/signal_grid.gd")
const Cast = preload("res://gameplay/residents.gd")
const Archive = preload("res://gameplay/archive.gd")
var errors := 0

func _init() -> void:
    _run.call_deferred()

func verify(ok: bool, what: String) -> void:
    if not ok:
        push_error(what)
        errors += 1

func _fixture():
    var grid := Grid.new()
    for i in Cast.PEOPLE.size()+10:
        var node := Node3D.new()
        root.add_child(node)
        node.position.x = float(i*4)
        var kind: String = "person" if i < Cast.PEOPLE.size() else Grid.KINDS.keys()[i-Cast.PEOPLE.size()+1]
        var id: String = Cast.id_for(i) if kind == "person" else kind
        grid.register([{"id":id, "kind":kind, "node":node, "name":id}])
    grid.index_cases()
    return grid

func _run() -> void:
    var grid = _fixture()
    verify(grid.clues.size() == 6 and Cast.PEOPLE.size() == 42, "Roster")
    for i in Cast.PEOPLE.size():
        verify(grid.devices.has(Cast.profile(i).contact), "Dangling contact")
    for i in grid.clues.size():
        verify(not grid.resolve(i,0), "Closed case cannot be resolved")
        for id in grid.clues[i]:
            verify(grid.inspect(id) and not grid.inspect(id),"Idempotent discovery")
        for j in 3:
            verify(grid.resolve(i,j) and grid.outcomes[str(i)]==j, "Decision %d/%d" % [i,j])
    verify(Grid.THREADS.size()==Cast.PEOPLE.size(),"One private thread per resident")
    for i in Cast.PEOPLE.size():
        var profile:=Cast.profile(i)
        var source := Cast.id_for(i)
        var thread: Array=Grid.THREADS[i]
        verify(thread.size()==4 and thread[0]!="" and thread[1]!="","Thread "+source)
        for j in 2:
            var branch: Array=thread[j+2]
            var affected: String = grid.reply(source,j)
            verify(branch[0]!="" and branch[1]!="","Both sides of the conversation exist")
            verify(grid.devices.has(affected),"Conversation has an in-game effect")
            verify(affected==(profile.contact if branch[2]=="person" else branch[2]),"Correct contact or prop")
            verify(grid.modes[affected]==branch[3],"Conversation mode")
            verify(grid.replies[source]=={"pick":j,"node":affected},"Record new reply")
    verify(grid.reply("lamp",0)=="" and grid.reply("person_00",2)=="","Invalid reply")
    grid.batch("reset")
    for id in ["lamp","billboard","shutter"]:
        grid.append_link(id,2)
    grid.arm()
    grid.tick(.01,Vector3.ZERO)
    verify(grid.modes.lamp == 2 and grid.modes.billboard == 0,"Respect sequence")
    grid.tick(1.0,Vector3.ZERO)
    verify(grid.modes.billboard == 2 and grid.modes.shutter == 2,"Cross-device execution")
    grid.undo_last()
    verify(grid.modes.lamp == 0 and grid.modes.shutter == 0,"Atomic undo")
    var original: Array = grid.chain.duplicate(true)
    grid.chain.clear()
    grid.append_link("lamp")
    grid.append_link("lamp")
    grid.arm()
    grid.tick(.05,Vector3.ZERO)
    verify(grid.modes.lamp==1,"First link on a repeated target")
    grid.tick(.33,Vector3.ZERO)
    verify(grid.modes.lamp==2,"Second link on the same target")
    grid.undo_last()
    verify(grid.modes.lamp==0,"Undo restores the original state once")
    grid.chain.assign(original)
    for j in [1,2,3]:
        grid.condition = j
        grid.arm()
        grid.tick(.5,Vector3.ZERO)
        verify(grid.modes.lamp==0, "Don't fire too early")
        grid.devices.car.node.position = grid.locate("lamp") if j==3 else Vector3.ZERO
        grid.tick(5.1,grid.locate("lamp"))
        grid.tick(1.0,Vector3.ZERO)
        verify(grid.modes.shutter==2, "Trigger %d" % j)
        grid.undo_last()
    grid.condition = 4
    grid.arm()
    grid.activate("lamp",3)
    grid.tick(1.,Vector3.ZERO)
    verify(grid.modes.lamp==3 and grid.modes.shutter==2 and grid.timers.is_empty(),"Switch fires only once")
    grid.batch("freeze")
    verify(grid.modes.car == 1 and grid.modes.traffic==2, "Halt")
    grid.toggle_power()
    grid.target = "lamp"
    var archive := Archive.new()
    archive.file_path = "user://test_%d.json" % Time.get_ticks_usec()
    verify(archive.write(grid.snapshot(),{},{}),"First snapshot")
    verify(archive.write(grid.snapshot(),{},{}),"Second snapshot")
    var bad := FileAccess.open(archive.file_path, FileAccess.WRITE)
    bad.store_string("{oops")
    bad.close()
    var backup := archive.read()
    verify(backup.has("grid"), "Recover last known good save")
    # Well-formed JSON with invalid nested values should also use the previous file.
    for edit in [{"modes":{"lamp":"off"}},{"chain":[{"id":"camera","mode":[]}]},{"trigger":-5},{"outcomes":{"0":9}},\
                {"replies":{"person_00":{"pick":-1,"node":"lamp"}}},{"replies":{"person_01":"none"}}]:
        var modified: Dictionary = backup.duplicate(true)
        modified.grid.merge(edit,true)
        bad = FileAccess.open(archive.file_path,FileAccess.WRITE)
        bad.store_string(JSON.stringify(modified))
        bad.close()
        verify(archive.read()==backup,"Discard a malformed grid entry")
    verify(not Archive._valid_settings({"keys":{"hack":[]}}),"Invalid custom binding")
    verify(not Archive._valid_progress({"feet":[0.,{},0.]}),"Invalid checkpoint")
    var recovered = _fixture()
    recovered.restore(backup.grid)
    verify(recovered.modes == grid.modes and recovered.target=="lamp" and recovered.blackout,"Device state")
    verify(recovered.replies==grid.replies and recovered.replies.size()==Cast.PEOPLE.size(),"Restore all dialogue branches")
    verify(recovered.outcomes.size()==6 and recovered.chain.size()==3,"Persistent investigation + chain")
    for suffix in ["",".previous"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(archive.file_path)+suffix)
    print("GRID  |  42 biographies · 84 replies · 18 outcomes · 5 triggers · save recovery  |  errors = ",errors)
    quit(1 if errors else 0)
