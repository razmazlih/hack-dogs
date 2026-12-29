extends RefCounted
## Godot samples its 3D colour correction in display space after tone mapping.
## One small cached cube per time of day, shared across the game's viewports.
enum Light { SUNSET, NOON, NIGHT }
const SIZE := 24
const LUMA := Vector3(.2126,.7152,.0722)
var _cubes: Dictionary[int,ImageTexture3D] = {}

static func phase(night: bool, noon: bool) -> Light:
    return Light.NIGHT if night else (Light.NOON if noon else Light.SUNSET)

func cube(phase: Light) -> ImageTexture3D:
    if _cubes.has(phase): return _cubes[phase]
    var slices: Array[Image] = []
    for z in SIZE:
        var plane := Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
        for y in SIZE:
            for x in SIZE:
                # Coordinates are sampled at texel centres in the renderer.
                var input := (Vector3(x,y,z)+Vector3.ONE*.5)/SIZE
                var rgb := grade(input,phase)
                plane.set_pixel(x,y,Color(rgb.x,rgb.y,rgb.z))
        slices.append(plane)
    var table := ImageTexture3D.new()
    var status := table.create(Image.FORMAT_RGBA8,SIZE,SIZE,SIZE,false,slices)
    if status != OK: return null
    _cubes[phase] = table
    return table

static func grade(rgb: Vector3, phase: Light) -> Vector3:
    var luma := rgb.dot(LUMA)
    var chroma := rgb-Vector3.ONE*luma
    var shade := (1.-smoothstep(.16,.56,luma))*smoothstep(0.,.21,luma)
    var light := smoothstep(.42,.90,luma)*(1.-smoothstep(.86,1.,luma))
    var warmth := maxf(0.,rgb.x-rgb.z)
    var color := rgb
    # Protect already saturated signs and skin from the midtone boost.
    var vibrance := 1.-smoothstep(.12,.57,chroma.length())
    color += chroma*vibrance*(.19 if phase==Light.SUNSET else .118)
    if phase==Light.SUNSET:
        color += Vector3(-.021,.009,.028)*shade*(1.-smoothstep(.08,.28,warmth))
        color += Vector3(.027,.002,-.022)*light
    elif phase==Light.NOON:
        color += Vector3(-.017,.008,.019)*shade
        color += Vector3(.011,.002,-.013)*light
    else:
        color += Vector3(-.011,.012,.017)*shade
        color += Vector3(.017,.006,-.012)*light
    return color.clampf(0.,1.)
