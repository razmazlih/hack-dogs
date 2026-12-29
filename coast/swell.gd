extends RefCounted
## Offshore waves in harbour coordinates. Both the sea and the launch wake
## take these same coefficients. The inshore breakers stay on the sand bar.
const SEA_LEVEL := -.62
# Wave vector (rad/m), angular frequency (rad/s), amplitude (m).
const WAVES := [
    Vector4(.434,-.118,2.101,.121),
    Vector4(.268,.135,1.715,.079),
    Vector4(.53,.469,2.635,.041),
]

static func bind(material: ShaderMaterial) -> void:
    material.set_shader_parameter(&"offshore",PackedVector4Array(WAVES))

# Match offshore_swell() in swell.gdshaderinc. Sample at the bow, stern and
# gunwales to filter ripples shorter than the waterline of the boat.
static func surface(p: Vector2, time: float, storm: bool) -> float:
    var height := 0.
    for wave: Vector4 in WAVES:
        var s := sin(wave.x*p.x+wave.y*p.y-time*wave.z)
        height += wave.w*(s+.179*(s*s-.5))
    var fade := 1.-smoothstep(77.,239.,-p.x-115.)
    return SEA_LEVEL+height*fade*(1.46 if storm else 1.)

static func motion(p: Vector2, forward: Vector2, time: float, storm: bool, size: float) -> Vector3:
    var bow := forward*(size*3.72)
    var side := Vector2(-forward.y,forward.x)*(size*1.14)
    var port := surface(p-side,time,storm)
    var starboard := surface(p+side,time,storm)
    var fore := surface(p+bow,time,storm)
    var aft := surface(p-bow,time,storm)
    var height := (fore+aft+port+starboard)*.25
    # Damped roll, height and pitch about the sloop's local X, Y and Z.
    return Vector3((port-starboard)*.282/size,height,(fore-aft)*.107/size)
