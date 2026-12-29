extends RefCounted
## Calibrated sRGB means let one survey supply several hand-tinted wall and floor finishes.
## Entry format: source, physical repeat (metres), sRGB reference, normal strength, depth (m).
const LIBRARY := {
    "stone":["PavingStones111_2K-JPG", Vector2(4.64,2.32),Vector3(.485,.496,.495),.86,.025],
    "pavers":["PavingStones001_1K-JPG", Vector2(2.92,2.60),Vector3(.491,.49,.481),.81,.015],
    "asphalt":["Asphalt015_2K-JPG",Vector2(4.9,4.9),Vector3(.446,.448,.453),.87,.006],
    "plaster":["PaintedPlaster006_1K-JPG",Vector2(3.39,3.39),Vector3(.776,.768,.751),.54,0.],
    "cement":["Concrete017_1K-JPG",Vector2(2.6,2.6),Vector3(.404,.424,.430),.79,0.],
    "timber":["Wood019_1K-JPG",Vector2(1.62,1.62),Vector3(.554,.406,.261),.61,0.],
    "deck":["Planks023A_1K-JPG",Vector2(2.61,2.61),Vector3(.349,.31,.273),.83,0.],
    "trunk":["Bark012_1K-JPG",Vector2(1.55,1.55),Vector3(.541,.476,.316),.88,0.]
}

static func setup(material: ShaderMaterial, key: String) -> void:
    material.set_shader_parameter("marking",key=="paint")
    material.set_shader_parameter("boardwalk",key=="deck")
    if not LIBRARY.has(key): return
    var config: Array = LIBRARY[key]
    var path := "res://art/materials/" + str(config[0])
    material.set_shader_parameter("detailed",true)
    material.set_shader_parameter("road",key=="asphalt")
    material.set_shader_parameter("bark",key=="trunk")
    material.set_shader_parameter("blocks",key=="stone")
    material.set_shader_parameter("repeat_size",config[1])
    material.set_shader_parameter("reference",config[2])
    material.set_shader_parameter("relief",config[3])
    material.set_shader_parameter("depth",config[4])
    material.set_shader_parameter("paint",load(path+"_Color.jpg"))
    material.set_shader_parameter("normal_gl",load(path+"_NormalGL.jpg"))
    material.set_shader_parameter("microsurface",load(path+"_Roughness.jpg"))
    if config[4]>0.:
        material.set_shader_parameter("elevation",load(path+"_Displacement.jpg"))
    if key=="stone":
        material.set_shader_parameter("contact",load(path+"_AmbientOcclusion.jpg"))
