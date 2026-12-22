extends RefCounted
## A whole rig, deck or shipyard is drawn in one surface. Alpha identifies
## material families in the shader, independent of actual opacity.
const FINISH = preload("res://coast/marine.gdshader")
const PLATE := 1.0
const SAIL := .8
const GLASS := .6
const LIGHT := .4
const ROCK := .2
var surface := SurfaceTool.new()
var frame := Transform3D.IDENTITY

func _init() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, kind := PLATE) -> void:
	surface.set_color(Color(color,kind))
	for v: Vector3 in [a,b,c, a,c,d]:
		surface.add_vertex(frame*v)

func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, kind := PLATE) -> void:
	surface.set_color(Color(color,kind))
	for v: Vector3 in [a,b,c]:
		surface.add_vertex(frame*v)

func box(at: Vector3, span: Vector3, color: Color, kind := PLATE, turn := Basis.IDENTITY) -> void:
	var x := turn.x*span.x*.5
	var y := turn.y*span.y*.5
	var z := turn.z*span.z*.5
	quad(at-x+y-z,at+x+y-z,at+x+y+z,at-x+y+z,color,kind)
	quad(at-x-y+z,at+x-y+z,at+x-y-z,at-x-y-z,color,kind)
	quad(at-x-y-z,at+x-y-z,at+x+y-z,at-x+y-z,color,kind)
	quad(at+x-y+z,at-x-y+z,at-x+y+z,at+x+y+z,color,kind)
	quad(at-x-y+z,at-x-y-z,at-x+y-z,at-x+y+z,color,kind)
	quad(at+x-y-z,at+x-y+z,at+x+y+z,at+x+y-z,color,kind)

func spar(a: Vector3, b: Vector3, width: float, color: Color, kind := PLATE) -> void:
	var turn := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	box((a+b)*.5,Vector3(width,a.distance_to(b),width),color,kind,turn)

func instance(parent: Node3D, label: String, shade: ShaderMaterial, shadow := false) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	view.name = label
	var mesh := end()
	view.mesh = mesh
	view.material_override = shade
	if not shadow: view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(view)
	return view

func end() -> ArrayMesh:
	surface.generate_normals()
	return surface.commit()
