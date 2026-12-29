extends SceneTree
## Forward+ solar visibility probe. Draw against black to isolate the lens
## from the sky and test an off-centre disc above and below the optical axis.
const Optics = preload("res://coast/sun_lens.gd")
var errors := 0

func _init() -> void:
    if not RenderingServer.get_rendering_device():
        push_error("Optical test requires a Forward+ display")
        quit(2)
        return
    run.call_deferred()

func check(value: bool, hint: String) -> void:
    if value: return
    push_error(hint)
    errors+=1

func at_source(camera: Camera3D, position: Vector3) -> float:
    await process_frame
    RenderingServer.force_draw(false)
    var shot := root.get_texture().get_image()
    var screen := camera.unproject_position(position)/root.get_visible_rect().size
    var pixel := Vector2i(screen*Vector2(shot.get_size()))
    return shot.get_pixelv(pixel).r

func run() -> void:
    root.world_3d.environment = Environment.new()
    root.world_3d.environment.background_mode = Environment.BG_COLOR
    root.world_3d.environment.background_color = Color.BLACK
    var camera := Camera3D.new()
    root.add_child(camera)
    camera.make_current()
    var lens := Optics.new()
    root.add_child(lens)
    lens.build()
    lens.set_quality(true)
    var wall := MeshInstance3D.new()
    wall.mesh = BoxMesh.new()
    var shade := StandardMaterial3D.new()
    shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    shade.albedo_color = Color.BLACK
    wall.material_override = shade
    root.add_child(wall)
    for source: Vector3 in [Vector3(-3.,2.,-7.),Vector3(1.25,-1.7,-7.)]:
        wall.position = source
        lens.illuminate(source.normalized(),true,false)
        wall.hide()
        var clear := await at_source(camera,source)
        wall.show()
        var hidden := await at_source(camera,source)
        print("Solar disc ",source," clear %.3f covered %.3f"%[clear,hidden])
        check(clear>.48,"Sunlight is missing or projected at the wrong angle")
        check(hidden<.02,"Light leaks through a wall")
    print("OPTICS  |  errors = ",errors)
    quit(1 if errors else 0)
