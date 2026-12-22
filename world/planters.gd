extends RefCounted
## Succulents, trailing ivy and leaf litter. All use local random streams and
## leave the promenade's walking strip and the stall colliders unchanged.
const Geometry = preload("res://world/geometry.gd")
const EARTH := Color("503823")
const CLAY := Color("a95530")
const IRON := Color("463b31")
var g: Geometry
var rng := RandomNumberGenerator.new()

func _init(builder: Geometry) -> void:
	g = builder
	rng.seed = 812011
	_leaves("ivy",preload("res://art/world/market/LeafSet017_Color.jpg"),preload("res://art/world/market/LeafSet017_Opacity.jpg"),.018)
	_leaves("dry",preload("res://art/world/market/LeafSet011_Color.jpg"),preload("res://art/world/market/LeafSet011_Opacity.jpg"),.00016)
	g._meshes["ivy"] = _ivy()
	g._meshes["fallen"] = _fall()
	g._meshes["stoneware"] = _pot(false)
	g._meshes["clay"] = _pot(true)
	var soil := CylinderMesh.new()
	soil.radial_segments = 23
	soil.rings = 0
	soil.height = 1.
	g._meshes["soil"] = soil
	var pebble := SphereMesh.new()
	pebble.radial_segments = 5
	pebble.rings = 1
	pebble.radius = .5
	pebble.height = 1.
	g._meshes["grit"] = pebble

func _leaves(key: String, color: Texture2D, alpha: Texture2D, breeze: float) -> void:
	var mat: ShaderMaterial = g.materials["shrub"].duplicate()
	mat.set_shader_parameter("leaves",color)
	mat.set_shader_parameter("mask",alpha)
	mat.set_shader_parameter("separate_mask",true)
	mat.set_shader_parameter("breeze",breeze)
	g.materials[key] = mat

func planter() -> void:
	g._add("stoneware","cement",Vector3.ZERO,Vector3(1.817,.479,1.817),Color("c4ae89"),Basis.IDENTITY,117)
	g._add("soil","sand",Vector3.UP*.40,Vector3(1.521,.081,1.521),EARTH,Basis.IDENTITY,117)
	for i in 16:
		var turn := Basis(Vector3.UP,i*2.399)
		var at := turn.z*rng.randf_range(.326,.729)+Vector3.UP*.443
		var size := rng.randf_range(.036,.127)
		g._add("grit","cement",at,Vector3(1.1,.49,.9)*size,Color("976a3f")*rng.randf_range(.623,1.21),turn,44)
	for j in range(3):
		var turn := Basis(Vector3.UP,j*2.41+rng.randf_range(-.53,.51))
		var origin := turn.z*.891+Vector3.UP*.495
		var joint := turn.z*.769+Vector3.UP*.49
		g.rod(turn.z*.598+Vector3.UP*.411,joint,.016,Color("4b5f2f"),"plain",44)
		g.rod(joint,origin,.014,Color("4b5f2f"),"plain",44)
		g._add("ivy","ivy",origin,Vector3(.67,.417,.481),Color("abc58c"),turn,44)
	for i in 13:
		var turn := Basis(Vector3.UP,rng.randf_range(-PI,PI))
		var reach := rng.randf_range(.85,1.74)
		var at := turn.z*reach+Vector3.UP*.014
		fallen(g,at,turn*Basis(Vector3.UP,sin(i*1.212)*2.71),rng.randf_range(.571,1.24))
		if i%4==0:
			g._add("grit","cement",at,Vector3(.084,.023,.051),Color("ae9977"),turn,44)
	for i in 2:
		var turn := Basis(Vector3.UP,1.07+i*3.329)
		var origin := turn.z*.598+Vector3.UP*.423
		_flowers(origin,turn,Color("d63776") if i==1 else Color("fba27d"))

func pot(size: float) -> void:
	g._add("clay","cement",Vector3.ZERO,Vector3(.54,.467,.54)*size,CLAY.lightened(rng.randf_range(.02,.21)),Basis.IDENTITY,85)
	g._add("soil","sand",Vector3.UP*.401*size,Vector3(.455,.044,.455)*size,EARTH,Basis.IDENTITY,66)
	if rng.randf()>.31:
		g._add("ivy","ivy",Vector3(0,.46,.25)*size,Vector3(.471,.374,.462)*size,Color("e3f2c0"),Basis.IDENTITY,44)
	if rng.randf()>.42:
		_flowers(Vector3(0,.467,.089)*size,Basis(Vector3.UP,.43),Color("f56eaf"))

func basket(tile: int) -> void:
	if tile not in [1,2,3,5,7,11,27]: return
	var sign_x := -1 if tile%2==0 else 1
	var origin := Vector3(sign_x*2.182,1.886,2.152)
	g.rod(origin+Vector3.UP*.812,origin+Vector3(0,.868,.108),.02,IRON,"alloy",66)
	for i in 3:
		var edge := Basis(Vector3.UP,i*2.094).z*.266
		g.rod(origin+edge+Vector3.UP*.186,origin+Vector3.UP*.812,.012,IRON,"alloy",44)
	g._add("clay","cement",origin,Vector3(.53,.237,.53),CLAY.lightened(.22),Basis.IDENTITY,66)
	g._add("soil","sand",origin+Vector3.UP*.197,Vector3(.455,.039,.455),EARTH,Basis.IDENTITY,66)
	g.shrub(origin+Vector3.UP*.177,.451,Color("e5f2c7"))
	for side in [-1,1]:
		var turn := Basis(Vector3.UP,side*.91)
		g._add("ivy","ivy",origin+turn.z*.246+Vector3.UP*.23,Vector3(.471,.63,.419),Color("ccdbb3"),turn,66)
	_flowers(origin+Vector3.UP*.201,Basis.IDENTITY,Color("fb658a") if tile%2==1 else Color("ffc978"))

func _flowers(origin: Vector3, turn: Basis, tint: Color) -> void:
	var top := origin+turn*Vector3(.039,.389,.152)
	g.rod(origin,top,.009,Color("5e7839"),"plain",44)
	for i in 5:
		var at := top+turn*Vector3(.079*sin(i*2.41),.057*cos(i*4.1),.043*cos(i*2.41))
		g.rod(top-Vector3.UP*.117,at,.007,Color("65783e"),"plain",44)
		var angle := Basis(Vector3.FORWARD,i*2.41)
		g._add("grit","plain",at,Vector3(.083,.071,.079),tint.lightened(.082*i),angle,44)
		g._add("grit","plain",at+turn.z*.031,Vector3(.036,.031,.031),Color("ffd886"),angle,44)

static func fallen(builder: Geometry, p: Vector3, turn: Basis, scale: float) -> void:
	builder._add("fallen","dry",p,Vector3(.126,.028,.264)*scale,Color("c4bc9d"),turn,48)

static func _uv(st: SurfaceTool, at: Vector3, uv: Vector2, sway: float) -> void:
	st.set_uv(uv)
	st.set_uv2(Vector2(.89+sway*.146,sway))
	st.add_vertex(at)

static func _quad(st: SurfaceTool, n: int, stride := 2) -> void:
	for i in [n,n+1,n+stride,n+stride,n+1,n+stride+1]: st.add_index(i)

static func _fall() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 3:
		var t := j*.5
		for edge: int in [-1,1]:
			_uv(st,Vector3(.5*edge,.54*absf(t-.5)+.143*edge+.14,t-.5),Vector2(.5+.115*edge,.527-.517*t),t)
		if j>0: _quad(st,j*2-2)
	st.generate_normals()
	return st.commit()

static func _ivy() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for branch in 3:
		var prev := Vector3.ZERO
		var length := .683+.24*cos(branch*2.599)
		for j in 8:
			var t := (j+1)/8.
			var root := Vector3((branch-1)*t*.238+.031*sin(t*7.42),-length*t,.141*t+.046*sin(t*4.213))
			for at: Vector3 in [prev,root]:
				for edge in [-1,1]:
					_uv(st,at+Vector3.RIGHT*edge*.009,Vector2(2.,.1),t)
			_quad(st,n)
			n += 4
			var turn := Basis(Vector3.BACK,(.63 if j%2 else -.63)+.16*sin(j*2.2+branch))*Basis(Vector3.UP,sin(t*3.72+branch)*.633)
			var cell := Vector2((j+branch)%2,(j*5+branch)%3)
			for k in 3:
				var u := k*.5
				for edge: int in [-1,1]:
					var point := root+turn*Vector3(edge*.148,-u*.234,.098*sin(u*1.24))
					var uv := (cell+Vector2(.50+.478*edge,.963-u*.91))/Vector2(2.,3.)
					_uv(st,point,uv,t)
				if k>0: _quad(st,n-2)
				n += 2
			prev = root
	st.generate_normals()
	return st.commit()

static func _pot(taper: bool) -> ArrayMesh:
	var points := [
		Vector2(.407,.0),Vector2(.454,.057),Vector2(.458,.651),
		Vector2(.486,.689),Vector2(.489,.862),Vector2(.484,.964),
		Vector2(.426,1.),Vector2(.414,.961),Vector2(.414,.846)]
	if taper:
		points[0].x=.309
		points[1].x=.322
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const DIVISIONS := 24
	for j in points.size():
		for i in DIVISIONS+1:
			var turn := TAU*i/DIVISIONS
			var p := Vector3(cos(turn)*points[j].x,points[j].y,sin(turn)*points[j].x)
			st.set_uv(Vector2(float(i)/DIVISIONS,j/8.))
			st.add_vertex(p)
			if j>0 and i>0: _quad(st,(j-1)*(DIVISIONS+1)+i-1,DIVISIONS+1)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()
