extends RefCounted
## Street lights and traffic signals share a single batch of small billboards.
## Only switching a device or an electrical outage updates its colours.
const HAZE := preload("res://world/light_haze.gdshader")
var _positions := PackedVector3Array()
var _sources := PackedColorArray()
var _colours := PackedColorArray()
var _batch := MultiMesh.new()
var _view: MultiMeshInstance3D

func add(at: Vector3, radius: float, facing := Vector3.ZERO) -> int:
    _positions.append(at)
    _sources.append(Color(radius,facing.x,facing.z,facing.length_squared()))
    return _positions.size()-1

func build(root: Node3D) -> void:
    if _view or _positions.is_empty(): return
    _batch.transform_format = MultiMesh.TRANSFORM_3D
    _batch.use_colors = true
    _batch.use_custom_data = true
    _batch.mesh = QuadMesh.new()
    _batch.instance_count = _positions.size()
    _colours.resize(_positions.size())
    _colours.fill(Color.TRANSPARENT)
    for i in _positions.size():
        _batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,_positions[i]))
        _batch.set_instance_color(i,Color.TRANSPARENT)
        _batch.set_instance_custom_data(i,_sources[i])
    _view = MultiMeshInstance3D.new()
    _view.name = "LampScatter"
    _view.multimesh = _batch
    _view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _view.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
    _view.extra_cull_margin = 3.
    var material := ShaderMaterial.new()
    material.shader = HAZE
    material.render_priority = 5
    _view.material_override = material
    root.add_child(_view)
    _positions.clear()
    _sources.clear()

func power(enabled: bool) -> void:
    if _view: _view.visible = enabled

func colour(index: int, value: Color, on: bool) -> void:
    if not _view: return
    var tint := value.srgb_to_linear() if on else Color.TRANSPARENT
    if _colours[index]==tint: return
    _colours[index] = tint
    _batch.set_instance_color(index,tint)
