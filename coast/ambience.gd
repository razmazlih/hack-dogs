extends Node3D
## Coastal light rig, water, sky and off-shore life. All coordinates in metres.

const SUN := Vector3(-0.504, 0.173, -0.846)
const DUSK := preload("res://coast/dusk.gdshader")
const TIDE := preload("res://coast/tide.gdshader")
var environment := Environment.new()
var sunlight := DirectionalLight3D.new()
var _bounce := OmniLight3D.new()
var _lens := CameraAttributesPractical.new()
const Port = preload("res://coast/port.gd")
const Yacht = preload("res://coast/yacht.gd")
const Marine = preload("res://coast/marine_mesh.gd")
var _marine := ShaderMaterial.new()
var _distant := ShaderMaterial.new()
var _boats: Array[Node3D] = []
var _flock := Node3D.new()
var _elapsed := 0.0
var _compat := false
var night := false
var raining := false
var _water_material: ShaderMaterial

func build() -> void:
    name = "GoldenHour"
    _compat = RenderingServer.get_current_rendering_method() == "gl_compatibility"
    var world := WorldEnvironment.new()
    add_child(world)
    world.environment = environment
    world.camera_attributes = _lens
    # Keep nearby people and road signs sharp. Relax the focus at infinity.
    _lens.dof_blur_far_distance = 42.0
    _lens.dof_blur_far_transition = 132.0
    _lens.dof_blur_near_distance = .49
    _lens.dof_blur_near_transition = .35
    _lens.dof_blur_amount = .031
    var sky_mat := ShaderMaterial.new()
    sky_mat.shader = DUSK
    sky_mat.set_shader_parameter("harbour",preload("res://art/skies/evening_road_01_puresky_2k.hdr"))
    sky_mat.set_shader_parameter("incoming",preload("res://art/skies/industrial_sunset_puresky_2k.hdr"))
    sky_mat.set_shader_parameter("nightfall",preload("res://art/skies/qwantani_moonrise_puresky_2k.hdr"))
    sky_mat.set_shader_parameter("clouds",preload("res://art/skies/kloofendal_overcast_puresky_2k.hdr"))
    sky_mat.set_shader_parameter("sun_dir", SUN.normalized())
    sky_mat.set_shader_parameter("linear_output", not _compat)
    var sky := Sky.new()
    sky.sky_material = sky_mat
    sky.process_mode = Sky.PROCESS_MODE_QUALITY
    sky.radiance_size = Sky.RADIANCE_SIZE_512 if not _compat else Sky.RADIANCE_SIZE_256
    environment.sky = sky
    environment.background_mode = Environment.BG_SKY
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    environment.ambient_light_sky_contribution = .91
    environment.ambient_light_color = Color("c5cddd")
    environment.ambient_light_energy = .66
    environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    environment.tonemap_mode = Environment.TONE_MAPPER_AGX if not _compat else Environment.TONE_MAPPER_FILMIC
    environment.tonemap_exposure = 1.16
    environment.tonemap_white = 5.5
    environment.adjustment_enabled = true
    environment.adjustment_saturation = .96
    environment.adjustment_contrast = 1.10
    environment.fog_enabled = true
    environment.fog_light_color = Color("ccac92")
    environment.fog_light_energy = .81
    environment.fog_density = .0027
    environment.fog_sun_scatter = .156
    environment.fog_aerial_perspective = .34
    environment.fog_sky_affect = .07
    environment.glow_enabled = true
    environment.glow_intensity = .36
    environment.glow_bloom = .009
    environment.glow_hdr_threshold = 1.23
    environment.volumetric_fog_albedo = Color("fee8d1")
    environment.volumetric_fog_anisotropy = .62
    environment.volumetric_fog_ambient_inject = .24
    environment.volumetric_fog_length = 55.
    environment.volumetric_fog_sky_affect = .11
    environment.volumetric_fog_temporal_reprojection_amount = .82
    environment.ssao_radius = 1.28
    environment.ssao_intensity = 2.5
    environment.ssao_detail = .84
    environment.ssil_intensity = .89
    environment.ssil_radius = 2.5
    environment.ssr_max_steps = 54
    environment.ssr_depth_tolerance = .33
    environment.ssao_horizon = .064
    environment.ssao_power = 1.68
    # Approximate the soft sky and diffuse bounce from the pavement on the
    # foreground cast only. It does not illuminate the pavement or the fog.
    _bounce.name = "SkyFill"
    _bounce.light_cull_mask = 2
    _bounce.light_specular = .23
    _bounce.light_volumetric_fog_energy = 0.
    _bounce.omni_range = 10.5
    _bounce.omni_attenuation = .65
    _bounce.light_size = 1.7
    add_child(_bounce)
    add_child(sunlight)
    sunlight.name = "SettingSun"
    sunlight.look_at(-SUN.normalized(),Vector3.UP)
    sunlight.light_color = Color("ffd1a6")
    sunlight.light_energy = 2.56
    sunlight.light_angular_distance = .69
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
    _atmosphere()

func set_quality(quality: bool) -> void:
    var plus := RenderingServer.get_current_rendering_method() == "forward_plus"
    if plus and OS.get_name() != "macOS":
        get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
    environment.ssao_enabled = plus
    environment.ssil_enabled = plus and quality
    environment.ssr_enabled = plus and quality
    environment.volumetric_fog_enabled = plus and quality
    _lens.dof_blur_near_enabled = plus and quality
    _lens.dof_blur_far_enabled = plus and quality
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
    _marine.set_shader_parameter("night",on)
    _distant.set_shader_parameter("night",on)
    _atmosphere()

func set_rain(enabled: bool) -> void:
    if enabled==raining: return
    raining=enabled
    environment.sky.sky_material.set_shader_parameter("raining",enabled)
    _water_material.set_shader_parameter("shower",enabled)
    _distant.set_shader_parameter("shower",enabled)
    _atmosphere()

func _atmosphere() -> void:
    var on := night
    _bounce.light_color = Color("b6d2f4") if on else Color("deebff")
    _bounce.light_energy = .59 if on else 1.23
    sunlight.light_color = Color("a9c6ff") if on else Color("ffd1a6")
    sunlight.light_energy = (.55 if on else 2.56)*(.52 if raining else 1.)
    sunlight.look_at(-Vector3(-.512,.375,-.821).normalized() if on else -SUN.normalized(),Vector3.UP)
    environment.ambient_light_color = Color("a6bfea") if on else Color("c5cddd")
    environment.ambient_light_sky_contribution = .85 if on else .91
    environment.ambient_light_energy = .78 if on else (.84 if raining else .63)
    environment.fog_light_color = Color("4c638e") if on else Color("a5b6c0" if raining else "ccac92")
    environment.fog_light_energy = .54 if on else .81
    environment.glow_intensity = .83 if on else .36
    environment.glow_bloom = .035 if on else .009
    environment.fog_density = (.0034 if on else .00235)*(1.63 if raining else 1.)
    environment.volumetric_fog_density = .0049 if raining else (.0025 if on else .00145)
    environment.volumetric_fog_albedo = Color("dedfee") if on or raining else Color("ffe7ca")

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
    plane.size = Vector2(1420,2180)
    plane.subdivide_width = 136
    plane.subdivide_depth = 345
    var ocean := MeshInstance3D.new()
    ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ocean.mesh = plane
    ocean.position = Vector3(-825,-.62,0)
    var material := ShaderMaterial.new()
    _water_material = material
    material.shader = TIDE
    material.set_shader_parameter("surface",_noise(902,.041,384))
    material.set_shader_parameter("local",preload("res://art/world/sand.webp"))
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
    _marine.shader = Marine.FINISH
    _marine.set_shader_parameter("salt",preload("res://art/world/sand.webp"))
    _distant.shader = preload("res://coast/headland.gdshader")
    _distant.set_shader_parameter("stone",preload("res://art/world/cement.webp"))
    Port.new().build(self,_marine,_distant)
    # The active ferry route stays open. A moored sloop and five sailing craft
    # occupy different ranges, all with their own aspect to the wind.
    var positions := [Vector3(-191.,.28,-146.),Vector3(-283.,.86,-69.),
        Vector3(-152.,1.17,-11.), Vector3(-170.,1.38,37.),
        Vector3(-236.,-.71,61.),Vector3(-191.,.96,118.)]
    for i in positions.size():
        var loc: Vector3 = positions[i]
        var boat := Yacht.new().build(i).instance(self,"Sloop_"+str(i),_marine,true)
        _boats.append(boat)
        boat.position = Vector3(loc.x,-.55,loc.z)
        boat.rotation.y = loc.y
        boat.scale = Vector3.ONE * (.892 + (i%3)*.167)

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
    var eye := get_viewport().get_camera_3d()
    if eye: _bounce.global_position = eye.global_position+Vector3.UP*1.54-eye.global_basis.x*1.7
    for i in _boats.size():
        var boat := _boats[i]
        boat.position.y = -.54 + .114*sin(_elapsed*1.34+i*2)
        boat.rotation.x = .043*cos(_elapsed*.85+i)
        boat.rotation.z = .021*sin(_elapsed*1.27+i)
    var t := _elapsed*.075
    _flock.position = Vector3(-104+cos(t)*39,19+sin(t*3)*4,-42+sin(t)*56)
    _flock.rotation.y = -t + PI
    for i in _flock.get_child_count():
        var bird := _flock.get_child(i) as Node3D
        var flap := sin(_elapsed * 6.3+i)*maxf(.077,sin(_elapsed*.94+i))*.67
        bird.get_child(0).rotation.z = flap
        bird.get_child(1).rotation.z = -flap
