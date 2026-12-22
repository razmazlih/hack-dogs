extends RefCounted
## Sagging cotton canopies and pennants. UV2 carries the weave style and loose hem.
const Geometry = preload("res://world/geometry.gd")
const CLOTH = preload("res://world/awning.gdshader")
const STEEL := Color("514842")
const BRASS := Color("b69661")
var g: Geometry

func _init(builder: Geometry) -> void:
	g = builder
	var mat := ShaderMaterial.new()
	mat.shader = CLOTH
	mat.set_shader_parameter("twill",preload("res://art/world/market/Fabric001_NormalGL.jpg"))
	mat.set_shader_parameter("mottling",preload("res://art/world/sand.webp"))
	g.materials["cotton"] = mat
	g._meshes["pennant"] = _pennant()
	g._meshes["scallop"] = _awning(true)
	g._meshes["canvas"] = _awning(false)

func pennant(p: Vector3, wire: Vector3, hue: Color) -> void:
	var angle := atan2(-wire.z,wire.x)
	var tilt := atan2(wire.y,Vector2(wire.x,wire.z).length())
	var turn := Basis(Vector3.UP,angle)*Basis(Vector3.BACK,tilt)
	turn *= Basis(Vector3.RIGHT,.27*sin(p.x*1.55+p.z*.73))
	g._add("pennant","cotton",p-wire*.5,Vector3(.367,.45+.047*sin(p.x*2.3),.44),hue,turn,92)

func canopy(tile: int, hue: Color) -> void:
	var name := "canvas" if tile in [2,4,6,9] else "scallop"
	g._add(name,"cotton",Vector3.ZERO,Vector3.ONE,hue,Basis.IDENTITY,102)
	# Dull rollers, warm attachment collars and narrow stitched tie-down straps.
	g.rod(Vector3(-2.862,2.637,3.043),Vector3(2.862,2.637,3.043),.057,STEEL,"alloy",66)
	for side: int in [-1,1]:
		g.rod(Vector3(2.572*side,2.603,2.5),Vector3(2.803*side,2.633,3.042),.046,STEEL,"alloy",66)
		for i in 3:
			g.round_post(Vector3(2.57*side,2.526-.115*i,2.55),.123,.047,BRASS,"alloy",Basis.IDENTITY,66)
		g.rod(Vector3(2.804*side,2.632,3.041),Vector3(2.804*side,3.188,1.104),.034,BRASS,"alloy",66)
		g.rod(Vector3(2.713*side,2.62,3.061),Vector3(2.565*side,2.31,2.55),.014,Color("ccaa7b"),"plain",44)

static func _grid(st: SurfaceTool, index: int, width: int) -> void:
	for v in [index,index+1,index+width,index+width,index+1,index+width+1]: st.add_index(v)

static func _awning(scalloped: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLS := 112
	for j in 14:
		var t := minf(j/8.,1.)
		var hem := maxf(j-8.,0.)/5.
		for i in COLS+1:
			var u := float(i)/COLS
			var a := sin(u*PI*16.)
			var crease := sin(u*PI*34.+t*1.22+.48*cos(u*PI*9.))
			var sag := .042*sin(PI*u)+.016*sin(6.*PI*u+t*2.)
			var flap := .292+.016*sin(PI*6.*u)
			if scalloped: flap += .079*sqrt(absf(a))
			var x := (u-.5)*5.6
			var y := 3.248-.541*t-.047*sin(t*PI)-sag
			y += (.014*a+.036*crease)*sin(t*PI)-flap*hem
			var z := .976+2.138*t+.021*sin(PI*hem)
			z += hem*(.045*crease+.024*sin(PI*76.*u+hem)-.016)
			st.set_uv(Vector2(u,.831*t+.169*hem))
			st.set_uv2(Vector2(.0 if scalloped else 1.,hem))
			st.add_vertex(Vector3(x,y,z))
			if j>0 and i>0: _grid(st,(j-1)*(COLS+1)+i-1,COLS+1)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

static func _pennant() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 6:
		var t := j*.20
		for i in 4:
			var u := i/3.
			var x := (.5-u)*(1.-t*.988)
			st.set_uv(Vector2(u,t))
			st.set_uv2(Vector2(2.,t))
			st.add_vertex(Vector3(x,-t,.134*t*sin(t*6.3+u)))
			if i>0 and j>0: _grid(st,(j-1)*4+i-1,4)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()
