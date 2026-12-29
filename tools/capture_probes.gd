extends SceneTree
## Render the environment used in the windows, sunglasses and car clear coat.
## godot --resolution 560x560 --disable-render-loop --fixed-fps 30 \
##   --script res://tools/capture_probes.gd
## Stages .res files and review PNGs under build/probes, without editing art.
const City = preload("res://world/city.gd")
const Coast = preload("res://coast/ambience.gd")
const DEST := "res://build/probes"
const SITES := {"quay":Vector3(-68.,1.36,28.),"avenue":Vector3(0.,1.36,-41.)}
const WIDTH := 1024
const HEIGHT := 512
const DIRECTIONS := [Vector3.RIGHT,Vector3.UP,Vector3.BACK,Vector3.LEFT,Vector3.DOWN,Vector3.FORWARD]
var _axes: Array[Basis] = []
var _focal := 1.

func _init() -> void:
    if not RenderingServer.get_rendering_device() or root.size.x!=root.size.y:
        push_error("Use Forward+ and a square viewport")
        quit(2)
        return
    for direction: Vector3 in DIRECTIONS:
        var up := Vector3.UP if direction.y==0. else Vector3.FORWARD
        _axes.append(Basis.looking_at(direction,up))
    capture.call_deferred()

func capture() -> void:
    DirAccess.make_dir_recursive_absolute(DEST)
    var world := Node3D.new()
    root.add_child(world)
    var sky := Coast.new()
    world.add_child(sky)
    sky.build()
    sky.set_quality(true)
    sky.set_process(false)
    sky._elapsed = 6.5
    sky._process(0.)
    # Each face is a separate view. No temporal history, view-dependent
    # effects, moving traffic, HUD, lens ghosts or foreground characters.
    sky.environment.volumetric_fog_temporal_reprojection_enabled = false
    sky.environment.ssr_enabled = false
    sky.environment.glow_enabled = false
    sky._lens.dof_blur_far_enabled = false
    sky._lens.dof_blur_near_enabled = false
    var city := City.new()
    world.add_child(city)
    city.build()
    var eye := Camera3D.new()
    world.add_child(eye)
    eye.near = .055
    eye.far = 1520.
    eye.fov = 90.5
    _focal = 1./tan(deg_to_rad(eye.fov*.5))
    eye.make_current()
    var args := OS.get_cmdline_user_args()
    for suffix: String in ["","_night","_noon"]:
        sky.set_night(suffix=="_night",suffix=="_noon")
        city.set_night(sky.night,sky.noon)
        sky._optics.hide()
        var first := true
        for name: String in SITES:
            var stem := name+suffix
            if not args.is_empty() and not args.has(stem): continue
            eye.position = SITES[name]
            var faces: Array[Image] = []
            for axis in _axes:
                eye.basis = axis
                await process_frame
                if first:
                    RenderingServer.force_draw(false)
                    await process_frame
                    first=false
                RenderingServer.force_draw(false)
                var face := root.get_texture().get_image()
                faces.append(face)
            var panorama := project(faces)
            var path := DEST.path_join(stem)
            var ok := panorama.save_png(path+".png")
            panorama.generate_mipmaps()
            var map := ImageTexture.create_from_image(panorama)
            if ok!=OK or ResourceSaver.save(map,path+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
                push_error("Write failed for "+stem)
                quit(1)
                return
            print(stem,"  ",panorama.get_size()," at ",Time.get_ticks_msec()," ms")
    preload("res://app/play.gd").drain_renderer()
    quit()

func project(faces: Array[Image]) -> Image:
    var result := Image.create(WIDTH,HEIGHT,false,Image.FORMAT_RGB8)
    var half := faces[0].get_width()*.5
    var inverses: Array[Basis] = []
    for axis in _axes: inverses.append(axis.transposed())
    for y in HEIGHT:
        var lat := (.5-(y+.5)/HEIGHT)*PI
        var h := sin(lat)
        var r := cos(lat)
        for x in WIDTH:
            var az := ((x+.5)/WIDTH-.5)*TAU
            var ray := Vector3(sin(az)*r,h,cos(az)*r)
            var j := ray.abs().max_axis_index()
            if ray[j]<0.: j+=3
            var aim := inverses[j]*ray
            var u := (1.-_focal*aim.x/aim.z)*half-.5
            var v := (1.+_focal*aim.y/aim.z)*half-.5
            var left := floori(u)
            var top := floori(v)
            var face := faces[j]
            var a := face.get_pixel(left,top).lerp(face.get_pixel(left+1,top),u-left)
            var b := face.get_pixel(left,top+1).lerp(face.get_pixel(left+1,top+1),u-left)
            result.set_pixel(x,y,a.lerp(b,v-top))
    return result
