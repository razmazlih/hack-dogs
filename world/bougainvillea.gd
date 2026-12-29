extends RefCounted
## A flowering spray grows up, arcs over a rim and trails down. Each bract
## folds around the tip of the same branch as its leaves. All planters and
## stall trellises instance one small, deterministic mesh.
const Botany = preload("res://world/botany.gd")
const Geometry = preload("res://world/geometry.gd")
const VINE := Color("62422d")
const BLOOM := Color("e6507d")
const CORAL := Color("ff7758")
const PALE := Color("ffe3cd")
var g: Geometry

func _init(builder: Geometry) -> void:
	g = builder
	Botany._prepare_sprig(g)
	var leaves: ShaderMaterial = g.materials["laurel"].duplicate()
	leaves.set_shader_parameter("flowering",true)
	g.materials["bracts"] = leaves
	g._meshes["vine"] = _spray()

func spray(at: Vector3, turn: Basis, pigment: Color, scale: float) -> void:
	g._add("vine","bracts",at,Vector3.ONE*scale,pigment,turn,66)

func climb(tile: int) -> void:
	if tile not in [1,2,3,5,11,27,28]: return
	# Grow along one existing post. The far side of the counter, camera,
	# speakers and upper shop signs remain open to the street.
	var side := -1. if tile in [5,11,28] else 1.
	var hue := CORAL if tile in [1,3,28] else PALE if tile==27 else BLOOM
	var p := Vector3(2.57*side,0.,2.55)
	var pot := p+Vector3(side*.239,0.,-.083)
	g._add("clay","cement",pot,Vector3(.404,.459,.404),Color("a35337"),Basis.IDENTITY,66)
	g._add("soil","sand",pot+Vector3.UP*.39,Vector3(.331,.035,.331),Color("4b3421"),Basis.IDENTITY,66)
	g.shade(pot,.82,.82,.55)
	var last := pot+Vector3.UP*.386
	for i in 9:
		var theta := side*i*1.189+.183*tile
		var turn := Basis(Vector3.UP,theta)
		var at := p+turn.z*.087+Vector3.UP*(.51+.259*i)
		g.rod(last,at,.025,VINE,"plain",44)
		if i!=3 or tile%2==1: spray(at,turn,hue,.63+.183*sin(theta))
		last = at
	var edge := Vector3(2.67*side,2.48,3.097)
	g.rod(last,edge,.023,VINE,"plain",44)
	var width := 2 if tile in [1,2] else 4
	for i in width:
		var tip := edge+Vector3(-side*.262*i,-.018,.042)
		g.rod(last if i>0 else edge,tip,.021,VINE,"plain",44)
		spray(tip,Basis(Vector3.UP,side*.48-.66*sin(i*4.49)),hue,.97-.091*i)
		last = tip

static func _blade(st: SurfaceTool, n: int, origin: Vector3, out: Vector3, reach: float,
		cell: Vector2, strength: float, sway: float) -> int:
	var width := out.cross(Vector3.UP).normalized()
	for step in 3:
		var t := step*.5
		var center := origin+reach*(out*t-Vector3.UP*.24*t*t)
		for edge: int in [-1,1]:
			var at := center+width*edge*reach*.417
			var uv := (cell+Vector2(.5+edge*.487,.986-.966*t))/3.
			# Negative values mark the coloured, papery bracts.
			Botany._v(st,at,uv,strength*(.72+.28*t),sway+.092*t)
		if step>0: Botany._quad(st,n-2)
		n += 2
	return n

static func _spray() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8241
	var n := 0
	for stem in 4:
		var prev := Vector3.ZERO
		for i in 9:
			var t := (i+1)/9.
			var x := (.106*(stem-1.5)+.039*sin(11.*t+stem))*t
			var y := (1.12+.134*sin(stem*2.75))*t-(1.22+.089*stem)*t*t
			var z := .351*sin(1.59*t)+.056*sin(6.26*t+stem)*t
			var at := Vector3(x,y,z)
			for point: Vector3 in [prev,at]:
				for edge: int in [-1,1]:
					Botany._v(st,point+Vector3.RIGHT*edge*.008,Vector2(2.,0.),.72,t)
			Botany._quad(st,n)
			n += 4
			prev = at
			var angle := (i+stem*9)*2.39996
			var out := Vector3(cos(angle),.38+.45*cos(angle*2.1),sin(angle)).normalized()
			var tile := Vector2(rng.randi()%3,rng.randi()%3)
			n = _blade(st,n,at,out,rng.randf_range(.127,.218),tile,rng.randf_range(.68,1.09),t)
			if i<2 or (i+stem)%3==0: continue
			for j in 3:
				var f := angle+j*TAU/3.
				var petal := Vector3(cos(f),.61+.72*cos(f*.81),.58+sin(f)).normalized()
				n = _blade(st,n,at,petal,rng.randf_range(.074,.118),tile,-rng.randf_range(.87,1.21),t)
	st.generate_normals()
	return st.commit()
