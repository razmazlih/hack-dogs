extends RefCounted
## A low-resolution view past the tailgate, scheduled only while the driver can
## see the centre mirror. The car's paint and wing mirrors retain the cubemaps.
const FEED_MASK := 1
const EXCLUDE_FROM_FEED := 1 << 10
const RATE := 18.0
var _display: SubViewport
var _camera: Camera3D
var _material: ShaderMaterial
var _lighting: Environment
var _until_update := 0.
var _sky := -1

func _make_view(owner: Node, material: ShaderMaterial) -> void:
    _display = SubViewport.new()
    _display.name = "RearView"
    _display.size = Vector2i(336,84)
    _display.disable_3d = false
    _display.gui_disable_input = true
    _display.render_target_update_mode = SubViewport.UPDATE_DISABLED
    _display.positional_shadow_atlas_size = 0
    _display.mesh_lod_threshold = 4.
    owner.add_child(_display)
    _camera = Camera3D.new()
    _camera.fov = 17.
    _camera.near = .055
    _camera.far = 135.
    _camera.cull_mask = FEED_MASK
    _camera.attributes = CameraAttributesPractical.new()
    _display.add_child(_camera)
    _camera.make_current()
    _material = material
    _material.set_shader_parameter("rear_feed",_display.get_texture())

func _apply_light(source: Environment) -> void:
    # Keep the same sky, colour grading and aerial perspective. All screen-space
    # effects and froxel passes are redundant for an 84-pixel-high mirror.
    if not source: return
    _lighting = source.duplicate(false)
    _lighting.ssr_enabled = false
    _lighting.ssao_enabled = false
    _lighting.ssil_enabled = false
    _lighting.glow_enabled = false
    _lighting.volumetric_fog_enabled = false
    _camera.environment = _lighting

func refresh(delta: float, owner: Node, shell: MeshInstance3D, material: ShaderMaterial, sky_state: int) -> void:
    if DisplayServer.get_name()=="headless": return
    if not _display: _make_view(owner,material)
    if _sky!=sky_state:
        _sky = sky_state
        _apply_light(shell.get_world_3d().environment)
    _until_update -= delta
    if _until_update>0.: return
    _until_update = maxf(.0,_until_update+1./RATE)
    var hull := shell.mesh.get_aabb()
    var viewpoint := Vector3(0.,hull.end.y*.871,hull.end.z+.04)
    _camera.global_transform = shell.global_transform.orthonormalized()*Transform3D(
        Basis.from_euler(Vector3(-.044,PI,0.)),viewpoint)
    _display.render_target_update_mode = SubViewport.UPDATE_ONCE
    _material.set_shader_parameter("live_feed",true)

func stop() -> void:
    _until_update = 0.
    if _material: _material.set_shader_parameter("live_feed",false)
    if _display: _display.render_target_update_mode = SubViewport.UPDATE_DISABLED

func close() -> void:
    stop()
    if _material: _material.set_shader_parameter("rear_feed",null)
    _material = null
