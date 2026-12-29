extends MeshInstance3D
## Optical scatter in the main view. A small batch of projected apertures
## follows the sun. No full-screen colour copy or CPU visibility query.
const OPTICS := preload("res://coast/sun_lens.gdshader")
const MAIN_VIEW := 1<<16
var _optics := ShaderMaterial.new()
var _enabled := false
var _clear := false

func build() -> void:
    name = "SolarOptics"
    _optics.shader = OPTICS
    _optics.render_priority = 96
    material_override = _optics
    var cards := SurfaceTool.new()
    cards.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 5:
        for point in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),
                Vector2(-1,-1),Vector2(1,1),Vector2(-1,1)]:
            cards.add_vertex(Vector3(point.x,point.y,i))
    mesh = cards.commit()
    layers = MAIN_VIEW
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    gi_mode = GeometryInstance3D.GI_MODE_DISABLED
    # The vertex stage works in clip space for any of the playable cameras.
    custom_aabb = AABB(Vector3(-496.,-92.,-284.),Vector3(780.,356.,568.))
    ignore_occlusion_culling = true
    visible = false

func set_quality(enabled: bool) -> void:
    _enabled = enabled
    visible = enabled and _clear

func illuminate(direction: Vector3, clear: bool, noon: bool) -> void:
    _clear = clear
    _optics.set_shader_parameter(&"sun_dir",direction)
    _optics.set_shader_parameter(&"high_sun",noon)
    visible = _enabled and clear
