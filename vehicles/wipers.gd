extends MeshInstance3D
## A single mesh for both blades and linkages. Only the wet cabin draws it.
const Art = preload("res://vehicles/fleet_art.gd")
# Glass endpoints measured in the model's local frame.
const PANES := {
	"coupe": [Vector4(-1.130, .920, .8828, .785), Vector3(.8945, .049, 1.315)],
	"hatch": [Vector4(-1.198, .801, .8007, .738), Vector3(.9132, .049, 1.459)],
	"suv": [Vector4(-1.265, .780, .8701, .808), Vector3(1.0669, .035, 1.687)]
}
var _blades := ShaderMaterial.new()
var _glass: ShaderMaterial
var _phase := 0.0
var _film_clock := 0.0
var _airflow := 0.0


func _ready() -> void:
	hide()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# A raised cowl lip and short spindle caps keep the pivots grounded.
	# Y above .40 marks stationary hardware, decoded in wiper.gdshader.
	_strip(tool, 0., -.066, 1.786, .504, .009, .034, .021)
	for side in [0.0, 2.0]:
		var cap := CylinderMesh.new()
		cap.height = .049
		cap.top_radius = .022
		cap.bottom_radius = .024
		cap.radial_segments = 10
		cap.rings = 0
		tool.append_from(cap, 0, Transform3D(Basis(Vector3.RIGHT, -PI * .5),
				Vector3(0.0, .50, side - .023)))
		# Flat rubber strip, spring spine, central clip and drive arm.
		_strip(tool, side, .064, .78, .0, .009, .012, .011)
		_strip(tool, side, .106, .744, .001, .016, .008, .007)
		_strip(tool, side, .341, .442, .0, .023, .025, .022)
		_strip(tool, side, .0, .401, -.007, .027, .011, .009)
	mesh = tool.commit()
	_blades.shader = preload("res://vehicles/wiper.gdshader")
	material_override = _blades
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-.94, .83, -1.4), Vector3(1.88, .91, 1.36))


func _strip(tool: SurfaceTool, side: float, lo: float, hi: float, y: float,
		depth: float, width: float, thickness: float) -> void:
	var strip := BoxMesh.new()
	strip.size = Vector3(hi - lo, width, thickness)
	strip.subdivide_width = ceili((hi - lo) * 18.0)
	var center := Vector3((lo + hi) * .5, y, side - depth)
	tool.append_from(strip, 0, Transform3D(Basis.IDENTITY, center))


func fit(model: String) -> void:
	_glass = Art._finish("inside")
	_glass.set_shader_parameter("windscreen", PANES[model][0])
	_blades.set_shader_parameter("windscreen", PANES[model][0])
	_blades.set_shader_parameter("height_profile", PANES[model][1])
	_phase = 0.0
	_film_clock = 0.0
	_airflow = 0.0


func advance(delta: float, wet: bool, speed: float) -> void:
	if not wet:
		if visible:
			hide()
			_phase = 0.0
			_airflow = 0.0
		return
	if not visible:
		show()
	_phase = fmod(_phase + delta, 2.58)
	_film_clock += delta
	_airflow = lerpf(_airflow, clampf(speed / 24., -.35, 1.), 1. - exp(-delta * 1.6))
	_glass.set_shader_parameter("film_clock", _film_clock)
	_glass.set_shader_parameter("airflow", _airflow)
	_blades.set_shader_parameter("phase", _phase)
	_glass.set_shader_parameter("phase", _phase)
