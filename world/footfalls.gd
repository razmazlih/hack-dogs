extends MultiMeshInstance3D
## Stamp at the actual ankle and align to the support plane. Only tracks and
## splashes still within their lifetime occupy the shared buffer.
const LIMIT := 36
const LIFETIME := 13.
const MATERIAL := preload("res://world/footfalls.gdshader")
var _shader := ShaderMaterial.new()
var _clock := 0.
var _last := -LIFETIME
var _head := 0
var planted := 0
var last_foot := Vector3.ZERO
var last_sound := ""

func build() -> void:
    name = "Footfalls"
    var data := MultiMesh.new()
    data.transform_format = MultiMesh.TRANSFORM_3D
    data.use_custom_data = true
    data.mesh = _cards()
    data.instance_count = LIMIT
    data.visible_instance_count = 0
    multimesh = data
    _shader.shader = MATERIAL
    _shader.render_priority = -1
    material_override = _shader
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    gi_mode = GeometryInstance3D.GI_MODE_DISABLED
    visible = false

func _cards() -> ArrayMesh:
    # A patch on the floor, plus a small fan of camera-facing drops.
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 12:
        st.set_uv2(Vector2(float(i),.5+.5*sin(i*124.51)))
        st.set_normal(Vector3.UP)
        for pt: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,
                Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
            st.set_uv(pt)
            st.add_vertex(Vector3(pt.x-.5,0.,pt.y-.5))
    var geo := st.commit()
    geo.custom_aabb = AABB(Vector3(-.65,-.1,-.65),Vector3(1.3,.85,1.3))
    return geo

func tick(dt: float) -> void:
    if not visible: return
    _clock += dt
    if _clock-_last > LIFETIME:
        _head = 0
        multimesh.visible_instance_count = 0
        visible = false
    else:
        _shader.set_shader_parameter("elapsed",_clock)

func contact(ankle: Transform3D, right: bool, raining: bool, running: bool) -> String:
    var start := ankle.origin - ankle.basis.z*.068
    var space := get_world_3d().direct_space_state
    var ray := PhysicsRayQueryParameters3D.create(start+Vector3.UP*.17,start-Vector3.UP*.37,3)
    var hit := space.intersect_ray(ray)
    if hit.is_empty() or hit.normal.y<.77: return ""
    var at: Vector3 = hit.position
    var normal: Vector3 = hit.normal
    var sand := at.x < -106.88 and at.y < .01
    var wood := at.x < -102. and not sand and at.y < .015
    var surf := sand and at.x < -114.78
    var wet := surf
    if raining and not sand:
        # Do not splash inside a kiosk or under a bridge.
        ray.from = at+Vector3.UP*.26
        ray.to = at+Vector3.UP*24.
        wet = space.intersect_ray(ray).is_empty()
    last_sound = "splash" if wet else ("gravel" if sand else ("plank" if wood else ""))
    last_foot = at
    planted += 1
    if not wet and not sand: return last_sound
    var rightward := normal.cross(ankle.basis.z).normalized()
    var floor_axes := Basis(rightward,normal,rightward.cross(normal).normalized())
    var lift := .006 if sand else (.025 if absf(at.y)<.08 else .014)
    var frame := Transform3D(floor_axes,at+normal*lift)
    if not visible: _clock = 0.
    _last = _clock
    var sample_data := Color(_clock,1. if right else 0.,1. if wet else 0.,1. if running else 0.)
    multimesh.set_instance_transform(_head,frame)
    multimesh.set_instance_custom_data(_head,sample_data)
    multimesh.visible_instance_count = maxi(multimesh.visible_instance_count,_head+1)
    _head = (_head+1)%LIMIT
    _shader.set_shader_parameter("elapsed",_clock)
    visible = true
    return last_sound
