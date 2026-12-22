extends SceneTree
## Sample a walk around the coupe and the live door animation. Use a display,
## --disable-render-loop and -- --qa --out=... to draw only selected frames.
const Contact := [3,35,58,74,96,118,124,132,141,151,164,175,189,199,218,244,254,273,289,312]
var folder := ""
var scene
var failed := false

func _init() -> void:
    if not OS.get_cmdline_user_args().has("--qa"):
        quit(2)
        return
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--out="):
            folder=arg.trim_prefix("--out=")
            DirAccess.make_dir_recursive_absolute(folder)
    _run.call_deferred()

func _run() -> void:
    scene=load("res://app/remote.tscn").instantiate()
    root.add_child(scene)
    scene.player.stand(Vector3(-74.78,.054,22.94))
    scene.camera.yaw=-1.42
    scene.player.actor.rotation.y=-1.42
    scene.camera.pitch=-.21
    scene.controls.set_pad(0)
    var car: Node3D=scene.grid.devices.car_00.node
    var state: int=-1
    var distance:=.0
    var spot: Vector3=scene.fleet.boarding_spot("car_00")
    var previous: Vector3=scene.player.position
    for i in 321:
        if i==7: scene.access.enter("car_00")
        if i==229: scene.access.exit_car()
        if scene.access.phase!=state:
            print("Frame ",i,"   ",scene.mode,"   ",scene.access.Phase.keys()[scene.access.phase],"   ",scene.player.position)
            state=scene.access.phase
        var here: Vector3=scene.player.position
        if scene.mode=="foot" and state==scene.access.Phase.WALK:
            var point:=car.to_local(here)
            _check(absf(point.x)>1.19 or absf(point.z)>2.55,"Route through bodywork")
            _check(previous.distance_to(here)<.142,"Sudden displacement")
            distance+=previous.distance_to(here)
        previous=here
        if i==218:
            _check(scene.mode=="drive" and not scene.access.active(),"Enter the coupe")
            _check(distance>5.5 and here.distance_to(spot)<.3,"Walk to the door")
        if i==318:
            _check(scene.mode=="foot" and here.distance_to(spot)<.15,"Return to the same doorway")
        if not folder.is_empty() and i in Contact:
            RenderingServer.force_draw(false)
            var image:=root.get_texture().get_image()
            _check(image.save_png(folder.path_join("%03d.png"%i))==OK,"Capture")
        await physics_frame
    scene.ready_to_play=false
    scene.sound.silence()
    scene.fleet.silence()
    await scene.sound.drain()
    scene.drain_renderer()
    scene.queue_free()
    await process_frame
    print("DOORS  |  ",snappedf(distance,.01)," metres  |  ", "error" if failed else "OK")
    quit(1 if failed else 0)

func _check(ok: bool, message: String) -> void:
    if not ok and not failed:
        failed=true
        push_error(message)
