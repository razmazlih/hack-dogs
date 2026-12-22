## One shared surface, one draw per open umbrella. Metres relative to palm.
extends MeshInstance3D

const FABRIC := preload("res://characters/umbrella.gdshader")
const COLORS := [
    Color("204768"), Color("923843"), Color("21716c"), Color("bc7825"),
    Color("39354d"), Color("455445"), Color("805371"), Color("253140")
]
const PEAK := .835
const RADIUS := .565
const SECTORS := 8
const STEPS := 8
const TRIM := Color("c8b48d")
const STEEL := Color("43484c")
const BRASS := Color("c79555")
const RUBBER := Color("282528")
static var _shared: ArrayMesh
var _material := ShaderMaterial.new()
var _extent := -1.0


func _init(profile: int) -> void:
    if _shared == null:
        _shared = _build()
    mesh = _shared
    _material.shader = FABRIC
    _material.set_shader_parameter("nylon", COLORS[profile % COLORS.size()])
    _material.set_shader_parameter("contrast", .32 if profile % 3 == 1 else .11)
    material_override = _material
    name = "Umbrella"
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
    layers |= 2
    visibility_range_end = 120.0


func deploy(grip: Transform3D, amount: float) -> void:
    transform = grip
    if _extent != amount:
        _extent = amount
        _material.set_shader_parameter("extent", amount)
    if not visible:
        show()


# The scalloped rim falls between tips. Each stretched panel bows between ribs.
static func _panel(i: int, u: float, t: float) -> Vector3:
    var angle := (i + u) * TAU / SECTORS
    var bow := sin(u * PI)
    var radius := t * (RADIUS - .035 * t * bow)
    var drop := .193 * t * t + .011 * t + bow * (.018 * t - .010 * sin(t * PI))
    return Vector3(radius * cos(angle), PEAK - drop, radius * sin(angle))


static func _vertex(st: SurfaceTool, v: Vector3, color: Color, finish: float) -> void:
    # UV.y is the length of each spoke measured from the top button.
    var fold := v.distance_to(Vector3.UP * PEAK) if v.y > .33 else 0.0
    st.set_color(color)
    st.set_uv(Vector2(finish, fold))
    st.add_vertex(v)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
        color: Color, finish: float) -> void:
    for v in [a, b, c]:
        _vertex(st, v, color, finish)
    if a != d:
        for v in [a, c, d]:
            _vertex(st, v, color, finish)


static func _tube(st: SurfaceTool, a: Vector3, b: Vector3, radius: float, color: Color,
        finish := 2.0, sides := 5) -> void:
    var axis := (b - a).normalized()
    var base := Vector3.RIGHT if absf(axis.x) < .85 else Vector3.UP
    var tangent := axis.cross(base).normalized() * radius
    for j in sides:
        var x := tangent.rotated(axis, j * TAU / sides)
        var y := tangent.rotated(axis, (j + 1) * TAU / sides)
        _quad(st, a + x, b + x, b + y, a + y, color, finish)


static func _build() -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in SECTORS:
        var tint := Color.WHITE if i % 2 == 0 else Color(.91, .91, .91)
        for j in STEPS:
            var t := float(j) / STEPS
            var t1 := float(j + 1) / STEPS
            for k in 6:
                var u := k / 6.0
                var u1 := (k + 1) / 6.0
                var a := _panel(i, u, t)
                var b := _panel(i, u, t1)
                var c := _panel(i, u1, t1)
                var d := _panel(i, u1, t)
                _quad(st, a, b, c, d, tint, float(i % 2))
                if j == STEPS - 1:
                    _tube(st, b, c, .0034, TRIM, 3.0)
            var p := _panel(i, 0., t)
            var q := _panel(i, 0., t1)
            _tube(st, p, q, .00165, TRIM, 3.0, 4)
            _tube(st, p + Vector3.DOWN * .006, q + Vector3.DOWN * .006, .0034, STEEL)
        var tip := _panel(i, 0., 1.)
        var radial := Vector3(tip.x, 0, tip.z).normalized()
        _tube(st, tip - radial * .014, tip + radial * .008, .005, BRASS)
        var joint := _panel(i, 0., .46) + Vector3.DOWN * .008
        _tube(st, Vector3.UP * .605, joint, .0029, STEEL)
        _tube(st, joint, joint + Vector3.DOWN * .011, .006, BRASS)
    # Central ferrule, spring runner, tip and leather-covered crook.
    _tube(st, Vector3.UP * .055, Vector3.UP * (PEAK + .032), .006, STEEL, 2., 10)
    for h in [.605, PEAK]:
        _tube(st, Vector3.UP * (h - .022), Vector3.UP * (h + .009), .018, RUBBER, 4., 12)
        _tube(st, Vector3.UP * (h + .006), Vector3.UP * (h + .012), .019, BRASS, 2., 12)
    _tube(st, Vector3.UP * .064, Vector3.DOWN * .084, .0135, RUBBER, 4., 12)
    _tube(st, Vector3.UP * .06, Vector3.UP * .071, .017, BRASS, 2., 12)
    var point := Vector3.DOWN * .082
    for j in 12:
        var a := (j + 1) * PI / 12.
        var next := Vector3(0, -.082 - .036 * sin(a), -.036 * (1.0 - cos(a)))
        var bend := Basis(Vector3.RIGHT, (j + 1) * PI / 12.)
        var previous := Basis(Vector3.RIGHT, j * PI / 12.)
        for k in 8:
            var u := Vector3.RIGHT.rotated(Vector3.UP, k * PI / 4.) * .0135
            var v := Vector3.RIGHT.rotated(Vector3.UP, (k + 1) * PI / 4.) * .0135
            _quad(st, point + previous * u, point + previous * v,
                    next + bend * v, next + bend * u, RUBBER, 4.)
        point = next
    _tube(st, point, point + Vector3.UP * .014, .014, BRASS, 2., 8)
    for end in [point + Vector3.UP * .014, Vector3.UP * .071, Vector3.UP * (PEAK + .012)]:
        var radius := .014 if end.y < 0 else (.017 if end.y < .10 else .019)
        for i in 12:
            _vertex(st, end, BRASS, 2.)
            _vertex(st, end + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12.) * radius, BRASS, 2.)
            _vertex(st, end + Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / 12.) * radius, BRASS, 2.)
    st.index()
    st.generate_normals()
    return st.commit()
