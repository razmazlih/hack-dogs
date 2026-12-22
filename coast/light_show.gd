extends MultiMeshInstance3D
## A timed harbour display. One shared ribbon mesh, one instance per visible
## burst. Sound follows the flash with an acoustic delay for the current ear.
const LIGHTS = preload("res://coast/light_show.gdshader")
const PERIOD := 14.
const CUES := [
    # second, north/south, height, opening speed, colour, style
    [.47, 9., 34., 27., 0, 0], [1.13, -31., 26., 19., 1, 1], [1.42, 44., 28., 21., 2, 0],
    [2.05, -3., 44., 31., 0, 2], [3.94, -54., 34., 21., 4, 0], [4.14, 50., 32., 24., 3, 1],
    [4.69, 17., 26., 21., 2, 0], [5.48, -21., 38., 27., 1, 2],
    [7.61, -28., 20., 17., 0, 0], [7.82, 12., 27., 19., 1, 1], [8.06, 48., 35., 23., 0, 0],
    [9.11, 2., 47., 31., 4, 2], [10.34, -63., 24., 21., 0, 1], [10.47, 62., 23., 20., 0, 1],
    [10.84, -36., 37., 29., 2, 2], [11.24, 36., 35., 29., 1, 2], [11.88, 2., 49., 30., 0, 2]
]
const COLORS := [Color(1.,.521,.105),Color(.046,1.,.784),Color(1.,.066,.157),
    Color(.254,.459,1.),Color(1.,.42,.784)]
const SPARKS := 181
const SEGMENTS := 9
const RISE := 1.38
var active := false
var elapsed := 0.
var sounds := 0
var _water: ShaderMaterial
var _audio
var _pending: Array[Dictionary] = []

func _ribbon(vertices: PackedVector3Array, uv: PackedVector2Array, key: PackedVector2Array,
        indices: PackedInt32Array, axis: Vector3, seed_value: float, pass_id: int) -> void:
    var steps:=SEGMENTS if pass_id<2 else 1
    var base:=vertices.size()
    for i in steps+1:
        for edge in 2:
            vertices.append(axis)
            uv.append(Vector2(i/float(steps),edge))
            key.append(Vector2(seed_value,pass_id))
        if i<steps:
            var k:=base+i*2
            indices.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))

func _spray() -> ArrayMesh:
    var xyz:=PackedVector3Array()
    var uv:=PackedVector2Array()
    var key:=PackedVector2Array()
    var indices:=PackedInt32Array()
    var rng:=RandomNumberGenerator.new()
    rng.seed=543833
    for i in SPARKS:
        var height:=2.*(i+.5)/SPARKS-1.
        var radius:=sqrt(1.-height*height)
        var phase:=i*2.39996323+rng.randf_range(-.072,.072)
        var direction:=Vector3(radius*cos(phase),height,radius*sin(phase))
        _ribbon(xyz,uv,key,indices,direction,rng.randf(),0)
    _ribbon(xyz,uv,key,indices,Vector3.UP,1.,1)
    _ribbon(xyz,uv,key,indices,Vector3.UP,1.,2)
    var arrays: Array=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=xyz
    arrays[Mesh.ARRAY_TEX_UV]=uv
    arrays[Mesh.ARRAY_TEX_UV2]=key
    arrays[Mesh.ARRAY_INDEX]=indices
    var mesh:=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    return mesh

func _prepare() -> void:
    multimesh=MultiMesh.new()
    multimesh.transform_format=MultiMesh.TRANSFORM_3D
    multimesh.use_colors=true
    multimesh.use_custom_data=true
    multimesh.mesh=_spray()
    multimesh.instance_count=CUES.size()
    multimesh.visible_instance_count=0
    var material:=ShaderMaterial.new()
    material.shader=LIGHTS
    material_override=material
    cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    custom_aabb=AABB(Vector3(-280,-16,-130),Vector3(154,116,266))

func start(water: ShaderMaterial, mixer) -> void:
    if not multimesh: _prepare()
    _water=water
    _audio=mixer
    material_override.set_shader_parameter("smoke",water.get_shader_parameter("surface"))
    active=true
    elapsed=0.
    sounds=0
    show()
    tick(.0,Vector3.ZERO)

func stop() -> void:
    active=false
    hide()
    _pending.clear()
    if multimesh: multimesh.visible_instance_count=0
    if _water:
        _water.set_shader_parameter("fire_a",Vector4.ZERO)
        _water.set_shader_parameter("fire_b",Vector4.ZERO)

func tick(dt: float, listener: Vector3) -> void:
    if not active: return
    elapsed+=dt
    var index:=0
    var first:=Vector4.ZERO
    var second:=Vector4.ZERO
    var front:=Color.BLACK
    var rear:=Color.BLACK
    for i in CUES.size():
        var burst: Array=CUES[i]
        var age: float=fposmod(elapsed-burst[0]+RISE,PERIOD)-RISE
        if age>3.14 or elapsed<burst[0]-RISE: continue
        var tint: Color=COLORS[burst[4]]
        var center:=Vector3(-199.+10.*cos(i*1.53),burst[2],burst[1])
        var seed_value:=fposmod(i*.618,1.)
        multimesh.set_instance_transform(index,Transform3D(Basis(Vector3.UP,(seed_value-.5)*.581),center))
        multimesh.set_instance_custom_data(index,Color(age,burst[3],burst[5],seed_value))
        multimesh.set_instance_color(index,tint)
        index+=1
        if age<0: continue
        if floorf((elapsed-burst[0])/PERIOD)>floorf((elapsed-dt-burst[0])/PERIOD):
            var delay:=center.distance_to(listener)/343.
            _pending.append({"time":elapsed-age+delay,"at":center,"pitch":1.42-burst[3]*.017})
        var power: float=pow(1.-smoothstep(.03,2.31,age),2)*(.69+.43*exp(-age*4.7))
        var tone:=Vector4(center.x,center.y,center.z,power)
        if power>first.w:
            second=first
            rear=front
            first=tone
            front=tint
        elif power>second.w:
            second=tone
            rear=tint
    multimesh.visible_instance_count=index
    _water.set_shader_parameter("fire_a",first)
    _water.set_shader_parameter("fire_b",second)
    _water.set_shader_parameter("fire_color_a",Vector3(front.r,front.g,front.b))
    _water.set_shader_parameter("fire_color_b",Vector3(rear.r,rear.g,rear.b))
    for i in range(_pending.size()-1,-1,-1):
        if _pending[i].time<=elapsed:
            var boom: Dictionary=_pending.pop_at(i)
            sounds+=1
            _audio.harbour_boom(boom.at,boom.pitch)
