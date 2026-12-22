extends MultiMeshInstance3D
## Twelve birds share one model and one draw surface. In bird coordinates the
## beak points along -Z. UV.x selects the articulated parts of the wings.
const WHITE := Color("f0ece2")
const GREY := Color("a2adb3")
const SLATE := Color("38404a")
const GOLD := Color("e2a443")
const COUNT := 12
var _finish := ShaderMaterial.new()
var _surface := SurfaceTool.new()

func build() -> void:
    name = "YellowLeggedGulls"
    _surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    _surface.set_smooth_group(-1)
    _surface.set_uv(Vector2.ZERO)
    _body()
    _surface.set_uv(Vector2.RIGHT)
    for side in [-1.,1.]: _wing(side)
    _surface.generate_normals()
    _surface.index()
    _finish.shader = preload("res://coast/gulls.gdshader")
    material_override = _finish
    var flock := MultiMesh.new()
    flock.transform_format = MultiMesh.TRANSFORM_3D
    flock.use_custom_data = true
    flock.use_colors = true
    flock.mesh = _surface.commit()
    flock.mesh.custom_aabb = AABB(Vector3(-.86,-.75,-.43),Vector3(1.72,1.5,.87))
    flock.instance_count = COUNT
    for i in COUNT:
        flock.set_instance_color(i,Color.WHITE.darkened(.019*(i%4)))
        flock.set_instance_custom_data(i,Color(fposmod(i*1.741,TAU)/TAU,fposmod(i*1.893,1.),0.,1.))
    multimesh = flock
    tick(0.)

func _panel(a: Vector3,b: Vector3,c: Vector3,d: Vector3,dye: Color) -> void:
    _surface.set_color(dye)
    for point: Vector3 in [a,b,c, a,c,d]:
        _surface.add_vertex(point)

func _ring(p: Vector4,i: int) -> Vector3:
    var t := TAU*i/12.
    return Vector3(cos(t)*p.x,sin(t)*p.y+p.z,p.w)

func _body() -> void:
    # Cross sections from the bill, down the throat to the rump.
    var p := [Vector4(.002,.003,.046,-.336),Vector4(.012,.014,.054,-.312),
        Vector4(.015,.017,.055,-.257),Vector4(.037,.038,.058,-.231),
        Vector4(.04,.044,.057,-.198),Vector4(.036,.041,.037,-.167),
        Vector4(.055,.059,.002,-.112),Vector4(.069,.071,-.007,-.037),
        Vector4(.057,.053,.004,.078),Vector4(.027,.024,.017,.179)]
    for j in p.size()-1:
        for i in 12:
            var tone := GOLD if j<2 else (GREY if j>5 and i<=5 else WHITE)
            _panel(_ring(p[j],i),_ring(p[j],i+1),_ring(p[j+1],i+1),_ring(p[j+1],i),tone)
    for signum in [-1.,1.]:
        var eye := Vector3(signum*.038,.069,-.218)
        _panel(eye-Vector3.UP*.006,eye-Vector3.BACK*.007,eye+Vector3.UP*.006,
                eye+Vector3.BACK*.007,Color("1e2021"))
    for i in 8:
        var s := (i-3.5)/3.5
        var start := Vector3(.022*s,.022,.12)
        var end := Vector3(.066*s,.04,.302-.02*s*s)
        _panel(start-Vector3.RIGHT*.005,start+Vector3.RIGHT*.005,
                end+Vector3.RIGHT*.010,end-Vector3.RIGHT*.010,WHITE.darkened(.035*(i%2)))

func _wing(side: float) -> void:
    # x, dihedral, leading edge, distance to trailing edge.
    var cross_sections := [Vector4(.031,.014,-.095,.217),Vector4(.17,.062,-.043,.182),
        Vector4(.32,.087,-.059,.156),Vector4(.413,.099,-.085,.175),
        Vector4(.55,.079,-.014,.127),Vector4(.674,.036,.067,.089),
        Vector4(.741,-.019,.152,.023)]
    var previous := PackedVector3Array()
    for j in cross_sections.size():
        var p: Vector4 = cross_sections[j]
        var current := PackedVector3Array()
        for k in 4:
            var z: float = [0.,.17,.64,1.][k]
            var raised: float = [0.,.023,.009,-.011][k]
            var v := Vector3(p.x*side,p.y+raised*minf(1.,p.w/.16),p.z+p.w*z)
            current.append(v)
            if j==0 or k==0: continue
            var tone := (SLATE if j>4 and k<3 else (WHITE if k==3 else GREY))
            _panel(previous[k-1],current[k-1],v,previous[k],tone)
        if j>0:
            for f in 4:
                var start := previous[2].lerp(current[2],.25*f)
                var finish := previous[3].lerp(current[3],.25*(f+.15))
                var width := (current[3]-previous[3])*.218
                finish += Vector3(.038*side,-.003,.089-.013*j)
                var tone := SLATE if j>=5 else WHITE.darkened(.045*(f%2))
                _panel(start,start+width*1.18,finish+width,finish,tone)
        previous=current

func tick(time: float) -> void:
    _finish.set_shader_parameter("elapsed",fposmod(time,6000.))
    for i in COUNT:
        var t := time*.122 + i*.068
        var radius := 43.+sin(i*23.)*10.
        var position_x := -119.+cos(t)*radius
        var wave := i*1.77+time*.4
        var y := 13.2+sin(wave)*1.31+5.1*cos(t)+cos(i*1.39)*1.69
        var pos := Vector3(position_x,y,-36.+sin(t)*68.+sin(i*5.3)*4.7)
        var yaw := atan2(sin(t)*radius,-cos(t)*68.)
        var bank := -.12+.116*cos(wave)
        var view := Basis.from_euler(Vector3(.044*cos(wave),yaw,bank))
        multimesh.set_instance_transform(i,Transform3D(view.scaled(Vector3.ONE*(.89+i*.017)),pos))
