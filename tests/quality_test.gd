extends SceneTree
## Verify live viewport transitions, including the first resize after enabling
## native resolution. Use a Forward+ display and optionally pass --out=DIR.
var errors := 0
var folder := ""

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    if not args.has("--qa") or not RenderingServer.get_rendering_device():
        push_error("Run with a Forward+ display and -- --qa")
        quit(2)
        return
    for arg in args:
        if arg.begins_with("--out="):
            folder=arg.trim_prefix("--out=")
            DirAccess.make_dir_recursive_absolute(folder)
    play.call_deferred()

func check(condition: bool, message: String) -> void:
    if not condition:
        push_error(message)
        errors+=1

func play() -> void:
    var game = load("res://app/remote.tscn").instantiate()
    root.add_child(game)
    for i in 4: await process_frame
    var sunset: Texture3D = game.coast.environment.adjustment_color_correction
    check(sunset!=null and sunset.get_width()==game.coast.Grade.SIZE,"Sunset grading cube is active")
    game.coast.set_night(false,true)
    var day: Texture3D = game.coast.environment.adjustment_color_correction
    game.coast.set_night(true)
    check(not game.coast._optics.visible,"Night hides the daylight optics")
    var network = game.city._network
    var lamp: String = game.grid.by_kind.lamp[0]
    var index: int = network._parts[lamp].halo
    for mode in [1,2,3,0]:
        game.city.apply_device(lamp,mode)
        var bulb: Color = network._haze._batch.get_instance_color(index)
        check(bulb.is_equal_approx(network._haze._colours[index]),"Lamp halo reaches the renderer")
        check((bulb.a>0.)==(mode!=1),"Switched-off lamps cast no glow")
    var night: Texture3D = game.coast.environment.adjustment_color_correction
    check(day!=null and night!=null and day!=night and day!=sunset and night!=sunset,
        "Each light phase has a distinct grade")
    game.coast.set_night(false)
    game.coast.set_rain(true)
    check(not game.coast._optics.visible,"Cloud cover hides the solar disk")
    game.coast.set_rain(false)
    check(sunset==game.coast.environment.adjustment_color_correction,"Sunset cube is cached across transitions")
    var initial := root.size
    for profile in [2,0,1,2]:
        print("Switch to ",profile," at ",Time.get_ticks_msec())
        game.controls.options.quality = profile != 0
        game.controls.options.native = profile == 2
        game.apply_settings()
        if profile==2: root.size = initial - Vector2i(16,9)
        else: root.size = initial
        for i in 5: await process_frame
        print("Ready: ",profile," at ",Time.get_ticks_msec())
        check(root.use_taa==(profile==2),"Independent TAA for native resolution")
        check(game.coast.environment.ssr_enabled==(profile!=0),"Quality reflections")
        check(game.coast._optics.visible==(profile!=0),"Sunlight optics follow quality settings")
        if profile==2:
            check(is_equal_approx(root.scaling_3d_scale,1.),"Native resolution after resize")
        if folder!="":
            await RenderingServer.frame_post_draw
            var picture:=root.get_texture().get_image()
            check(picture.get_size()==root.size,"Image matches window")
            check(picture.save_png(folder.path_join("preset%d.png"%profile))==OK,"Save preset")
    print("PRESETS  |  four live changes  |  errors = ",errors)
    if errors==0:
        game.finish()
    else:
        quit(1)
