## Isolated look-dev stills. Use a Forward+ display and pass -- --out=DIR.
extends SceneTree

const Actor := preload("res://characters/actor.gd")
const Contact := preload("res://characters/contact.gd")

# Variant, action, elapsed seconds, camera position relative to the centre,
# height above soles at full scale, vertical span, optional phone / gaze.
const POSES := {
    "courier": [-1, "ground", .62, Vector3(.45, .06, -1.), 1.66, .44],
    "back": [-1, "ground", 1.2, Vector3(.17, .14, 1.), 1.40, 1.04, true],
    "neck": [-1, "ground", 1.2, Vector3(.43, .13, 1.), 1.62, .50, true],
    "nape": [-1, "ground", .5, Vector3(.2, .11, 1.), 1.65, .36],
    "badge": [-1, "ground", .5, Vector3(-.4, .02, 1.), 1.26, .67],
    "listen": [0, "sing", .57, Vector3(.64, .13, -1.), 1.58, .61, false, true],
    "steer": [-1, "drive", .34, Vector3(-.08, .42, .66), .98, .57],
    "feet": [-1, "ground", .4, Vector3(.32, .51, 1.), .127, .56],
    "stride": [-1, "ground", .8, Vector3(1., .48, .25), .14, .74],
    "stage": [0, "sing", .7, Vector3(.32, .51, -1.), .127, .56],
    "coat": [-1, "ground", 1.2, Vector3(.18, -.07, -1.), 1.34, 1.17],
    "lia": [0, "ground", .61, Vector3(.28, .02, -1.), 1.66, .36],
    "blink": [0, "ground", 2.77, Vector3(.28, .02, -1.), 1.66, .36],
    "sing": [0, "sing", 1.57, Vector3(.34, .04, -1.), 1.52, 1.04],
    "vocal": [0, "sing", 1.57, Vector3(-.54, .04, -1.), 1.68, .36],
    "open": [0, "sing", .353, Vector3(-.32, .015, -1.), 1.64, .35],
    "grip": [0, "sing", .353, Vector3(1.17, .01, -.41), 1.45, .48],
    "rest": [0, "sing", 8.85, Vector3(.22, .05, -1.), 1.6, .64],
    "yoni": [1, "talk", .61, Vector3(-.35, .02, -1.), 1.66, .36],
    "gili": [2, "ground", .61, Vector3(.22, .02, -1.), 1.66, .36],
    "shades": [4, "ground", .4, Vector3(.23, .01, -1.), 1.63, .46],
    "seller": [30, "talk", .44, Vector3(.40, .07, -1.), 1.56, .69],
    "guest": [3, "ground", .61, Vector3(.22, .02, -1.), 1.66, .36],
}

var folder := ""
var select := PackedStringArray(POSES.keys())


func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--out="):
            folder = arg.trim_prefix("--out=")
        if arg.begins_with("--shots="):
            select = arg.trim_prefix("--shots=").split(",", false)
    if folder == "" or not RenderingServer.get_rendering_device():
        push_error("Run with a Forward+ display and -- --out=DIR")
        quit(2)
        return
    DirAccess.make_dir_recursive_absolute(folder)
    capture.call_deferred()


func capture() -> void:
    var camera := Camera3D.new()
    root.add_child(camera)
    root.msaa_3d = Viewport.MSAA_2X
    var studio := Environment.new()
    studio.background_mode = Environment.BG_COLOR
    studio.background_color = Color("516276")
    studio.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    studio.ambient_light_color = Color("cadbf9")
    studio.ambient_light_energy = .51
    studio.tonemap_mode = Environment.TONE_MAPPER_AGX
    studio.tonemap_exposure = 1.18
    studio.adjustment_enabled = true
    studio.adjustment_contrast = 1.08
    studio.ssao_enabled = true
    studio.ssao_radius = .14
    camera.environment = studio
    lamp(Vector3(-.60, .54, -.86), Color("ffe3c8"), 2.51, true)
    lamp(Vector3(.76, .52, .63), Color("c0ddff"), 1.61, false)
    for shot in select:
        if not POSES.has(shot):
            push_error("Unknown portrait %s" % shot)
            quit(2)
            return
        var pose: Array = POSES[shot]
        Actor.FABRIC.set_shader_parameter(&"raining", shot == "steer")
        var actor := Actor.new()
        root.add_child(actor)
        actor.setup(pose[0])
        var scale_y := actor.get_child(0).scale.y as float
        var focus: Vector3 = Vector3.UP * scale_y * pose[4]
        camera.position = focus + pose[3]
        camera.look_at(focus)
        camera.fov = rad_to_deg(2. * atan(.5 * scale_y * pose[5] / camera.position.distance_to(focus)))
        var speed := 3.2 if shot == "stride" else .0
        for frame in roundi(pose[2] * 60.):
            if pose.size() > 7 and pose[7]: actor.gaze(camera.position)
            actor.animate(1. / 60., speed, pose[1], pose.size() > 6 and pose[6])
        if shot in ["feet", "stride", "stage"]:
            var ground := MeshInstance3D.new()
            var plane := PlaneMesh.new()
            plane.size = Vector2(6., 6.)
            ground.mesh = plane
            ground.position.y = -.014
            actor.add_child(ground)
            actor.add_child(Contact.new(actor))
        for i in 3: await process_frame
        RenderingServer.force_draw(false)
        var file := folder.path_join(shot + ".png")
        if root.get_texture().get_image().save_png(file) != OK:
            push_error("Could not save %s" % file)
            quit(1)
            return
        print(file)
        actor.free()
    quit(0)


func lamp(from: Vector3, colour: Color, strength: float, shadows: bool) -> void:
    var light := DirectionalLight3D.new()
    root.add_child(light)
    light.look_at(-from)
    light.light_color = colour
    light.light_energy = strength
    light.shadow_enabled = shadows
    light.light_angular_distance = 3.6
    light.directional_shadow_max_distance = 4.0
