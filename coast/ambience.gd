extends Node3D
## Coastal light rig, water, sky and off-shore life. All coordinates in metres.

const SUN := Vector3(-.551,.166,-.818)
# Altitude 48 degrees, measured at the solar peak in the HDR panorama.
const HIGH_SUN := Vector3(-.59,.743145,.315686)
const MOON := Vector3(-.512,.375,-.821)
const FOG_HISTORY := .779
const Grade = preload("res://coast/colour_grade.gd")
const DUSK := preload("res://coast/dusk.gdshader")
const TIDE := preload("res://coast/tide.gdshader")
var environment := Environment.new()
var sunlight := DirectionalLight3D.new()
var _bounce := OmniLight3D.new()
var _grade := Grade.new()
var _optics := preload("res://coast/sun_lens.gd").new()
var _lens := CameraAttributesPractical.new()
const Swell = preload("res://coast/swell.gd")
const Port = preload("res://coast/port.gd")
const Yacht = preload("res://coast/yacht.gd")
const Marine = preload("res://coast/marine_mesh.gd")
var _marine := ShaderMaterial.new()
var _distant := ShaderMaterial.new()
var _boats: Array[Node3D] = []
var _ferry := preload("res://coast/ferry.gd").new()
var _flock := preload("res://coast/gulls.gd").new()
var _elapsed := 0.0
var _compat := false
var night := false
var noon := false
var raining := false
var _water_material: ShaderMaterial
var _shore_step := 0

func build() -> void:
    name = "GoldenHour"
    # Globals are shared by all viewports, including the live camera feeds.
    # Reinitialise them when loading a second city in the same process.
    RenderingServer.global_shader_parameter_set(&"harbour_time",_elapsed)
    RenderingServer.global_shader_parameter_set(&"harbour_rain",float(raining))
    _compat = RenderingServer.get_current_rendering_method() == "gl_compatibility"
    var world := WorldEnvironment.new()
    add_child(world)
    world.environment = environment
    world.camera_attributes = _lens
    # Keep nearby people and road signs sharp. Relax the focus at infinity.
    _lens.dof_blur_far_distance = 64.0
    _lens.dof_blur_far_transition = 222.0
    _lens.dof_blur_near_distance = .49
    _lens.dof_blur_near_transition = .35
    _lens.dof_blur_amount = .0105
    var sky_mat := ShaderMaterial.new()
    sky_mat.shader = DUSK
    sky_mat.set_shader_parameter("harbour",preload("res://art/skies/evening_road_01_puresky_2k.hdr"))
    sky_mat.set_shader_parameter("incoming",preload("res://art/skies/industrial_sunset_puresky_2k.hdr"))
    sky_mat.set_shader_parameter("daylight",preload("res://art/skies/kloofendal_48d_partly_cloudy_puresky_2k.hdr"))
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
    environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    environment.tonemap_mode = Environment.TONE_MAPPER_AGX if not _compat else Environment.TONE_MAPPER_FILMIC
    environment.tonemap_white = 5.5
    environment.adjustment_enabled = true
    environment.adjustment_saturation = 1.046
    environment.adjustment_contrast = 1.095
    environment.fog_enabled = true
    environment.fog_aerial_perspective = .31
    environment.fog_sky_affect = .024
    environment.glow_enabled = true
    environment.glow_hdr_threshold = 1.34
    environment.volumetric_fog_anisotropy = .659
    environment.volumetric_fog_ambient_inject = .182
    environment.volumetric_fog_length = 72.
    environment.volumetric_fog_sky_affect = .041
    environment.volumetric_fog_temporal_reprojection_amount = FOG_HISTORY
    environment.ssao_radius = .879
    environment.ssao_intensity = 2.63
    environment.ssao_detail = 1.12
    environment.ssil_intensity = .94
    environment.ssil_radius = 2.8
    environment.ssr_depth_tolerance = .269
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
    sunlight.shadow_enabled = true
    sunlight.shadow_opacity = .97
    sunlight.shadow_normal_bias = .88
    sunlight.shadow_bias = .026
    sunlight.directional_shadow_blend_splits = true
    sunlight.directional_shadow_split_1 = .095
    sunlight.directional_shadow_split_2 = .237
    sunlight.directional_shadow_split_3 = .485
    add_child(_optics)
    _optics.build()
    set_quality(false)
    _make_water()
    _make_sailboats()
    add_child(_ferry)
    _ferry.build(_marine,_water_material)
    add_child(_flock)
    _flock.build()
    _atmosphere()

func set_quality(quality: bool, native: bool = false) -> void:
    var plus := RenderingServer.get_current_rendering_method() == "forward_plus"
    _optics.set_quality(quality and plus)
    if plus and OS.get_name() != "macOS":
        get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if native else Viewport.SCREEN_SPACE_AA_FXAA
    environment.ssr_max_steps = 100 if native else 54
    if plus and RenderingServer.get_rendering_device():
        # Higher resolution shadows and full-size shading buffers for 1:1.
        RenderingServer.directional_shadow_atlas_set_size(8192 if native else 4096,true)
        # Keep the sampling kernel fixed. Swapping its specialization while
        # in the city invalidates cached pipelines for every material.
        RenderingServer.environment_set_ssao_quality(
            RenderingServer.ENV_SSAO_QUALITY_HIGH if native else RenderingServer.ENV_SSAO_QUALITY_MEDIUM,
            not native,.5,2,50.,300.)
        RenderingServer.environment_set_ssil_quality(
            RenderingServer.ENV_SSIL_QUALITY_HIGH if native else RenderingServer.ENV_SSIL_QUALITY_MEDIUM,
            not native,.5,4,50.,300.)
    if plus: get_viewport().use_debanding = quality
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

func set_night(on: bool, midday := false) -> void:
    midday = midday and not on
    if on == night and midday == noon:
        return
    night = on
    noon = midday
    environment.sky.sky_material.set_shader_parameter("noon",noon)
    _water_material.set_shader_parameter("noon",noon)
    _distant.set_shader_parameter("noon",noon)
    environment.sky.sky_material.set_shader_parameter("after_hours",on)
    _water_material.set_shader_parameter("after_hours",on)
    _marine.set_shader_parameter("night",on)
    _distant.set_shader_parameter("night",on)
    _atmosphere()

func set_rain(enabled: bool) -> void:
    if enabled==raining: return
    raining=enabled
    _ferry.storm=enabled
    RenderingServer.global_shader_parameter_set(&"harbour_rain",float(enabled))
    environment.sky.sky_material.set_shader_parameter("raining",enabled)
    _water_material.set_shader_parameter("shower",enabled)
    _distant.set_shader_parameter("shower",enabled)
    _atmosphere()

func _atmosphere() -> void:
    var phase := Grade.phase(night,noon)
    if not _compat and RenderingServer.get_rendering_device():
        environment.adjustment_color_correction = _grade.cube(phase)
        # A clock or weather cut invalidates the previous frame's scattering.
        # Keep the buffers allocated and resume temporal filtering after the cut.
        if environment.volumetric_fog_enabled and environment.volumetric_fog_temporal_reprojection_enabled:
            environment.volumetric_fog_temporal_reprojection_amount = 0.
            if not RenderingServer.frame_post_draw.is_connected(_resume_scattering):
                RenderingServer.frame_post_draw.connect(_resume_scattering,CONNECT_ONE_SHOT)
    var key := (MOON if night else (HIGH_SUN if noon else SUN)).normalized()
    sunlight.look_at(-key,Vector3.UP)
    _optics.illuminate(key,not raining and not night,noon)
    environment.sky.sky_material.set_shader_parameter("sun_dir",key)
    _water_material.set_shader_parameter("key_light",key)
    sunlight.light_angular_distance = 1.28 if raining else (.52 if noon else .626)
    _bounce.light_color = Color("bfdafa") if night else Color("dcecff")
    _bounce.light_energy = 1.18 if night else (.97 if noon else 1.52)
    environment.glow_intensity = .79 if night else .39
    environment.glow_bloom = .021 if night else .0052
    environment.fog_sun_scatter = .043 if raining or night else .111
    environment.ambient_light_sky_contribution = .76 if night else (.81 if noon else .73)
    if night:
        sunlight.light_color = Color("adcaff")
        sunlight.light_energy = .181 if raining else .339
        environment.tonemap_exposure = 1.162
        environment.ambient_light_color = Color("8eadd1")
        environment.ambient_light_energy = .57 if raining else .55
        environment.fog_light_color = Color("3f5275")
        environment.fog_light_energy = .52
        environment.fog_density = .00478 if raining else .00254
        environment.volumetric_fog_albedo = Color("d2deef")
        environment.volumetric_fog_density = .00426 if raining else .00223
    elif noon:
        sunlight.light_color = Color("fff2dd")
        sunlight.light_energy = 1.01 if raining else 3.21
        environment.tonemap_exposure = 1.115 if raining else .974
        environment.ambient_light_color = Color("c1dff8")
        environment.ambient_light_energy = .814 if raining else .704
        environment.fog_light_color = Color("a3b5c9" if raining else "a5c8e0")
        environment.fog_light_energy = .83
        environment.fog_density = .00326 if raining else .00156
        environment.volumetric_fog_albedo = Color("e1efff")
        environment.volumetric_fog_density = .00456 if raining else .00081
    else:
        sunlight.light_color = Color("ffdcbd" if raining else "ffbf8b")
        sunlight.light_energy = 1.06 if raining else 3.11
        environment.tonemap_exposure = 1.09
        environment.ambient_light_color = Color("b0d1f9")
        environment.ambient_light_energy = .86 if raining else .747
        environment.fog_light_color = Color("8babbf" if raining else "bc9c8d")
        environment.fog_light_energy = .735
        environment.fog_density = .00341 if raining else .00191
        environment.volumetric_fog_albedo = Color("d3deea" if raining else "ffe6c7")
        environment.volumetric_fog_density = .00412 if raining else .00134

func _resume_scattering() -> void:
    environment.volumetric_fog_temporal_reprojection_amount = FOG_HISTORY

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
    var ocean := MeshInstance3D.new()
    ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ocean.mesh = preload("res://coast/sea_mesh.gd").create()
    ocean.extra_cull_margin=.47
    ocean.position.y=Swell.SEA_LEVEL
    var material := ShaderMaterial.new()
    _water_material = material
    material.shader = TIDE
    Swell.bind(material)
    material.set_shader_parameter("surface",_noise(902,.041,384))
    material.set_shader_parameter("sand_bed",preload("res://art/materials/damp_beach_sand_diff_1k.jpg"))
    material.set_shader_parameter("local",preload("res://art/world/sand.webp"))
    ocean.material_override = material
    add_child(ocean)

func disturb_surf(at: Vector3, running: bool) -> void:
    # The rings expand in world space and follow the displacement of the water.
    _water_material.set_shader_parameter("step_%d" % _shore_step,
        Vector4(at.x,at.z,_elapsed,1. if running else .71))
    _shore_step=(_shore_step+1)%4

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
    var berths := PackedVector4Array()
    for i in positions.size():
        var loc: Vector3 = positions[i]
        var boat := Yacht.new().build(i).instance(self,"Sloop_"+str(i),_marine,true)
        _boats.append(boat)
        boat.position = Vector3(loc.x,-.55,loc.z)
        boat.rotation.y = loc.y
        boat.scale = Vector3.ONE * (.892 + (i%3)*.167)
        berths.append(Vector4(loc.x,loc.z,boat.basis.x.x,boat.basis.x.z))
    _water_material.set_shader_parameter("berths",berths)

func follow_camera(eye: Camera3D) -> void:
    if eye: _bounce.global_position = eye.global_position+Vector3.UP*1.54-eye.global_basis.x*1.7

func _process(delta: float) -> void:
    _elapsed += delta
    RenderingServer.global_shader_parameter_set(&"harbour_time",_elapsed)
    follow_camera(get_viewport().get_camera_3d())
    for i in _boats.size():
        var boat := _boats[i]
        var heading := boat.rotation.y
        var xz := Vector2(boat.position.x,boat.position.z)
        var tilt := Swell.motion(xz,Vector2(cos(heading),-sin(heading)),_elapsed,raining,boat.scale.x)
        boat.position.y = tilt.y+.059
        boat.rotation = Vector3(tilt.x,heading,tilt.z)
    _flock.tick(_elapsed)
    _ferry.tick(_elapsed)
