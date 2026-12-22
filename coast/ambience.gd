extends Node3D
## Coastal light rig, water, sky and off-shore life. All coordinates in metres.

const SUN := Vector3(-0.504, 0.173, -0.846)
const DUSK := preload("res://coast/dusk.gdshader")
const TIDE := preload("res://coast/tide.gdshader")
var environment := Environment.new()
var sunlight := DirectionalLight3D.new()
var _boats: Array[Node3D] = []
var _flock := Node3D.new()
var _elapsed := 0.0
var _compat := false
var night := false
var _water_material: ShaderMaterial

func build() -> void:
    name = "GoldenHour"
    _compat = RenderingServer.get_current_rendering_method() == "gl_compatibility"
    var world := WorldEnvironment.new()
    add_child(world)
    world.environment = environment
    var sky_mat := ShaderMaterial.new()
    sky_mat.shader = DUSK
    sky_mat.set_shader_parameter("clouds", _noise(421, .013, 512))
    sky_mat.set_shader_parameter("sun_dir", SUN.normalized())
    sky_mat.set_shader_parameter("linear_output", not _compat)
    var sky := Sky.new()
    sky.sky_material = sky_mat
    sky.process_mode = Sky.PROCESS_MODE_QUALITY
    sky.radiance_size = Sky.RADIANCE_SIZE_256
    environment.sky = sky
    environment.background_mode = Environment.BG_SKY
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    environment.ambient_light_sky_contribution = .84
    environment.ambient_light_color = Color("ffdec5")
    environment.ambient_light_energy = .69
    environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.tonemap_exposure = 1.03
    environment.tonemap_white = 5.5
    environment.adjustment_enabled = true
    environment.adjustment_saturation = 1.09
    environment.adjustment_contrast = 1.045
    environment.fog_enabled = true
    environment.fog_light_color = Color("f2c0a5")
    environment.fog_light_energy = .81
    environment.fog_density = .0033
    environment.fog_sun_scatter = .156
    environment.fog_aerial_perspective = .34
    environment.fog_sky_affect = .07
    environment.glow_enabled = true
    environment.glow_intensity = .44
    environment.glow_bloom = .025
    environment.glow_hdr_threshold = 1.23
    environment.ssao_radius = 1.15
    environment.ssao_intensity = 2.38
    environment.ssao_detail = .84
    environment.ssil_intensity = .7
    add_child(sunlight)
    sunlight.name = "SettingSun"
    sunlight.look_at(-SUN.normalized(),Vector3.UP)
    sunlight.light_color = Color("ffcc97")
    sunlight.light_energy = 2.15
    sunlight.light_angular_distance = 1.08
    sunlight.shadow_enabled = true
    sunlight.shadow_opacity = .93
    sunlight.shadow_normal_bias = 1.17
    sunlight.shadow_bias = .026
    sunlight.directional_shadow_blend_splits = true
    sunlight.directional_shadow_split_1 = .095
    sunlight.directional_shadow_split_2 = .237
    sunlight.directional_shadow_split_3 = .485
    set_quality(false)
    _make_water()
    _make_sailboats()
    _make_gulls()

func set_quality(quality: bool) -> void:
    var plus := RenderingServer.get_current_rendering_method() == "forward_plus"
    if plus and OS.get_name() != "macOS":
        get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
    environment.ssao_enabled = plus
    environment.ssil_enabled = plus and quality
    environment.ssr_enabled = plus and quality
    sunlight.directional_shadow_max_distance = 126.0 if quality else 82.0
    if _compat:
        sunlight.directional_shadow_max_distance = 58.0
        sunlight.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS

func set_night(on: bool) -> void:
    if on == night:
        return
    night = on
    environment.sky.sky_material.set_shader_parameter("after_hours",on)
    _water_material.set_shader_parameter("after_hours",on)
    sunlight.light_color = Color("9dbeff") if on else Color("ffcc97")
    sunlight.light_energy = .68 if on else 2.15
    sunlight.look_at(-Vector3(-.512,.375,-.821).normalized() if on else -SUN.normalized(),Vector3.UP)
    environment.ambient_light_color = Color("adc4fe") if on else Color("ffdec5")
    environment.ambient_light_sky_contribution = .69 if on else .84
    environment.ambient_light_energy = .73 if on else .69
    environment.fog_light_color = Color("6377af") if on else Color("f2c0a5")
    environment.fog_light_energy = .54 if on else .81
    environment.glow_intensity = .99 if on else .44
    environment.glow_bloom = .065 if on else .025
    environment.fog_density = .0039 if on else .0033

func _noise(seed_value: int, frequency: float, size_px: int) -> NoiseTexture2D:
    var noise := FastNoiseLite.new()
    noise.seed = seed_value
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.frequency = frequency
    noise.fractal_octaves = 6
    var tex := NoiseTexture2D.new()
    tex.width = size_px
    tex.height = size_px
    tex.noise = noise
    tex.seamless = true
    return tex

func _make_water() -> void:
    var plane := PlaneMesh.new()
    plane.size = Vector2(460,920)
    plane.subdivide_width = 200
    plane.subdivide_depth = 176
    var ocean := MeshInstance3D.new()
    ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ocean.mesh = plane
    ocean.position = Vector3(-345,-.62,0)
    var material := ShaderMaterial.new()
    _water_material = material
    material.shader = TIDE
    material.set_shader_parameter("surface",_noise(902,.039,256))
    ocean.material_override = material
    add_child(ocean)

func _part(parent: Node3D, mesh: Mesh, color: Color, at: Vector3) -> MeshInstance3D:
    var view := MeshInstance3D.new()
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = .55
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    view.mesh = mesh
    view.material_override = mat
    view.position = at
    parent.add_child(view)
    return view

func _sail(parent: Node3D, points: PackedVector3Array, col: Color) -> MeshInstance3D:
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for v in points:
        surface.add_vertex(v)
    surface.generate_normals()
    return _part(parent,surface.commit(),col,Vector3.ZERO)

func _make_sailboats() -> void:
    for i in 9:
        var boat := Node3D.new()
        _boats.append(boat)
        add_child(boat)
        var hull := SphereMesh.new()
        _part(boat,hull,Color("f7ede2"),Vector3.ZERO).scale = Vector3(7.7,.64,1.98)
        _part(boat,hull,Color("1b4764"),Vector3(0,.165,0)).scale = Vector3(7.39,.53,1.923)
        var mast := CylinderMesh.new()
        mast.height = 9.1
        mast.top_radius = .038
        mast.bottom_radius = .068
        _part(boat,mast,Color("51443e"),Vector3(0,4.65,0))
        var col := Color("fcf8e6") if i % 3 != 2 else Color("d87d50")
        _sail(boat,PackedVector3Array([Vector3(0,9.05,0),Vector3(0,1,0),Vector3(-3.54,1.02,.52)]),col)
        _sail(boat,PackedVector3Array([Vector3(.28,8.8,0),Vector3(3.6,.4,0),Vector3(.68,.82,.55)]),Color("fcf2e6"))
        boat.rotation.y = (i*19+3) * .15
        boat.position = Vector3(-157 - (i * 17) % 81,-.55,-180 + i*38.5)
        boat.scale = Vector3.ONE * (.88 + i%3*.31)

func _make_gulls() -> void:
    add_child(_flock)
    for i in 12:
        var gull := Node3D.new()
        _flock.add_child(gull)
        gull.position = Vector3(sin(i*23)*11.9,sin(i*1.5)*3,i*2.39)
        for s in [-1.0,1.0]:
            var mid := Vector3(s*.52,.13,.09)
            var aft := Vector3(s*.47,.115,.24)
            _sail(gull,PackedVector3Array([Vector3.ZERO,mid,aft,
                Vector3.ZERO,aft,Vector3(0,0,.28),mid,Vector3(s*.87,-.031,.33),aft]),Color("d2c2b1"))

func _process(delta: float) -> void:
    _elapsed += delta
    for i in _boats.size():
        var boat := _boats[i]
        boat.position.y = -.54 + .114*sin(_elapsed*1.34+i*2)
        boat.rotation.x = .083*cos(_elapsed*.85+i)
        boat.rotation.z = .031*sin(_elapsed*1.27+i)
    var t := _elapsed*.075
    _flock.position = Vector3(-104+cos(t)*39,19+sin(t*3)*4,-42+sin(t)*56)
    _flock.rotation.y = -t + PI
    for i in _flock.get_child_count():
        var bird := _flock.get_child(i) as Node3D
        var flap := sin(_elapsed * 6.3+i)*maxf(.077,sin(_elapsed*.94+i))*.67
        bird.get_child(0).rotation.z = flap
        bird.get_child(1).rotation.z = -flap
