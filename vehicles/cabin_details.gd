extends RefCounted
## Close-range additions to the authored cabin. Installed once per interior.
const Wipers = preload("res://vehicles/wipers.gd")
const LAYER := preload("res://vehicles/rear_view.gd").EXCLUDE_FROM_FEED
const TRAVEL := PI * 1.448
const START := PI * 1.224
const MAX_RPM := 10000.
const MAX_KMH := 200.


static func _install(parent: Node3D, title: String, tool: SurfaceTool, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = title
	part.mesh = tool.commit()
	part.layers = LAYER
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.visibility_range_end = 5.
	parent.add_child(part)


static func dial_marks(parent: Node3D) -> void:
	# Share a single drawing pass for the type on both analog instruments.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var text := TextMesh.new()
	text.font = preload("res://ui/fonts/SpaceGrotesk.ttf")
	text.font_size = 44
	text.curve_step = 2.5
	text.depth = .0
	for side in [-1.,1.]:
		for i in range(0,11,2):
			var theta := START - TRAVEL * float(i)/10.
			var at := Vector3(side*.113 + .037*cos(theta), .037*sin(theta), .030)
			text.pixel_size = (.018 if side < .0 else .0142) / 44.
			text.text = str(i if side < .0 else i*20)
			tool.append_from(text,0,Transform3D(Basis.IDENTITY,at))
		text.text = "rpm × 1000" if side < .0 else "km/h"
		text.pixel_size = .009/44.
		tool.append_from(text,0,Transform3D(Basis.IDENTITY,Vector3(side*.113,-.031,.030)))
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color("bee0ed")
	_install(parent,"Scale",tool,ink)


static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	# Face the lining inwards, away from the exterior bodywork.
	var normal := (c-a).cross(b-a).normalized()
	var reverse := normal.dot(Vector3(0.,1.,.0) - a) < .0
	tool.set_normal(-normal if reverse else normal)
	tool.set_color(tint)
	for point in ([a,d,c,a,c,b] if reverse else [a,b,c,a,c,d]):
		tool.add_vertex(point)


static func _edge(model: String, x: float, t: float) -> Vector3:
	# Follow the same curved section as both blades in wiper.gdshader.
	var pane: Vector4 = Wipers.PANES[model][0]
	var profile: Vector3 = Wipers.PANES[model][1]
	var crown := 1. - x*x
	var wave := sin(PI*t)
	var bottom := profile.x + profile.y*crown
	var top := profile.z - .071*pow(absf(x),3.)
	return Vector3(x * (lerpf(pane.z,pane.w,t)+.021*wave),
		lerpf(bottom,top,t) + (.014+.009*crown)*wave,
		pane.x + pane.y*t - .026*crown*wave)


static func headliner(parent: Node3D, model: String, fabric: Material) -> void:
	# Bridge the gap between the one-sided roof shell and the curved glass.
	# A narrow rubber seal sits in front of the recessed, padded lining.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seal := Color("0e1016")
	var padding := Color("282b32")
	var a := _edge(model,-.94,.918)
	for i in range(1,17):
		var b := _edge(model, -.94 + 1.88*float(i)/16.,.918)
		var step := Vector3(.0,-.004,.013)
		var tuck := Vector3(.0,.003,.056)
		_quad(tool, a, b, b+step, a+step, seal)
		_quad(tool, a+step, b+step, b+tuck, a+tuck, Color("191d24"))
		_quad(tool, a+tuck, b+tuck, Vector3(b.x,b.y+.013,.35),
				Vector3(a.x,a.y+.013,.35), padding)
		a = b
	for side in [-1.,1.]:
		a = _edge(model,side*.935,.066)
		for i in range(1,9):
			var b := _edge(model,side*.935,.066+.852*float(i)/8.)
			var lip := Vector3(side*.002,-.004,.012)
			var trim := Vector3(side*.021,-.024,.071)
			_quad(tool,a,b,b+lip,a+lip,seal)
			_quad(tool,a+lip,b+lip,b+trim,a+trim,padding)
			a = b
	_install(parent,"Headliner",tool,fabric)
