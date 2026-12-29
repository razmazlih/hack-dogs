extends SceneTree
## The red marker is behind the driver's left shoulder, blue behind the right.
## Check the pixels in the actual cabin, including the shader and its orientation.
var failures := 0
var game
var output := ""

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    if not args.has("--qa") or DisplayServer.get_name()=="headless":
        push_error("Run in a display with -- --qa")
        quit(2)
        return
    for item in args:
        if item.begins_with("--out="):
            output=item.trim_prefix("--out=")
            DirAccess.make_dir_recursive_absolute(output)
    _run.call_deferred()

func verify(ok: bool, message: String) -> void:
    if ok: return
    push_error(message)
    failures+=1

func _marker(car: Node3D, x: float, color: Color) -> MeshInstance3D:
    var cube := MeshInstance3D.new()
    var span := BoxMesh.new()
    span.size = Vector3(.67,.71,.32)
    cube.mesh = span
    var paint := StandardMaterial3D.new()
    paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    paint.albedo_color=color
    cube.material_override = paint
    car.add_child(cube)
    cube.position=Vector3(x,1.1,7.4)
    return cube

func _sample(cockpit: Node3D, suffix: String, red_on_left: bool) -> void:
    for i in 5: await process_frame
    await RenderingServer.frame_post_draw
    var picture := root.get_texture().get_image()
    var mirror: ShaderMaterial = cockpit._mirror
    var center: Vector3 = mirror.get_shader_parameter("center")
    var pixel: Vector2 = game.camera.unproject_position(cockpit.to_global(center))
    pixel *= Vector2(picture.get_size())/root.get_visible_rect().size
    var screen := Rect2i(Vector2i.ZERO,picture.get_size())
    var extent := Vector2i(picture.get_width()*.057,picture.get_height()*.023)
    var rect := screen.intersection(Rect2i(Vector2i(pixel)-extent,extent*2))
    var red_sum := 0.
    var blue_sum := 0.
    var red := 0
    var blue := 0
    for y in range(rect.position.y,rect.end.y):
        for x in range(rect.position.x,rect.end.x):
            var c := picture.get_pixel(x,y)
            if c.r>.42 and c.r>c.g*1.7 and c.r>c.b*2.:
                red+=1
                red_sum+=x
            if c.b>.42 and c.b>c.g*1.7 and c.b>c.r*2.:
                blue+=1
                blue_sum+=x
    if not output.is_empty(): picture.save_png(output.path_join(suffix+".png"))
    var red_x := red_sum/maxi(1,red)
    var blue_x := blue_sum/maxi(1,blue)
    print(suffix,"  mirror centre ",pixel,"  red ",red," / ",red_x,"  blue ",blue," / ",blue_x)
    verify(red>3 and blue>3 and ((red_x+3.<blue_x) if red_on_left else
            (blue_x+3.<red_x)),suffix+" appears horizontally reversed or obscured")

func _run() -> void:
    game = load("res://app/remote.tscn").instantiate()
    root.add_child(game)
    for _n in 3: await physics_frame
    var view = game.fleet._rear_view
    verify(not view._display,"Allocated while on foot")
    game.take_control("car_00",true)
    var car: Node3D = game.grid.devices.car_00.node
    var cab: Node3D = game.fleet._cockpit
    var a := _marker(car,-1.42,Color(1.,0.,0.))
    var b := _marker(car,1.42,Color(0.,0.,1.))
    game.toggle_cabin()
    await _sample(cab,"mirror",true)
    a.position.x=1.42
    b.position.x=-1.42
    await _sample(cab,"swap",false)
    a.queue_free()
    b.queue_free()
    game.controls.options.quality=false
    game.apply_settings()
    verify(not cab._mirror.get_shader_parameter("live_feed"),"Static reflection in performance mode")
    verify(view._display.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Viewport suspended")
    game.controls.options.quality=true
    game.apply_settings()
    var dusk: Environment = view._lighting
    game.switch_noon()
    for i in 3: await process_frame
    var noon: Environment = view._lighting
    verify(game.coast.noon and noon!=dusk and
        noon.adjustment_color_correction==game.coast.environment.adjustment_color_correction,
        "Noon updates the live mirror grade without switching on the night lights")
    verify(cab._mirror.get_shader_parameter("quay")==preload("res://art/vehicles/quay_noon.res"),
        "Noon also updates the fallback panorama")
    game.switch_hour()
    for i in 3: await process_frame
    var night: Environment = view._lighting
    verify(game.coast.night and night!=noon and
        night.adjustment_color_correction==game.coast.environment.adjustment_color_correction,
        "Dry night updates the mirror grade")
    game.switch_rain()
    for i in 5: await process_frame
    # Verify the rendered environment instead of the internal cache key.
    var storm: Environment = view._camera.environment
    verify(cab._mirror.get_shader_parameter("live_feed") and game.coast.raining and storm!=night and
        is_equal_approx(storm.fog_density,game.coast.environment.fog_density) and
        not is_equal_approx(storm.fog_density,night.fog_density) and
        storm.adjustment_color_correction==night.adjustment_color_correction,"Rain and night feed")
    game.release_control()
    verify(not cab._mirror.get_shader_parameter("live_feed"),"Close rear view on exit")
    # Close through the same path as the app, with a feed still attached.
    game.take_control("car_00",true)
    game.toggle_cabin()
    for i in 4: await process_frame
    verify(cab._mirror.get_shader_parameter("live_feed"),"Re-entered driver camera")
    print("REAR VIEW  |  errors = ",failures)
    if failures:
        game.drain_renderer()
        quit(1)
    else:
        game.finish()
