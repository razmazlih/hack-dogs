extends RefCounted
## The sun-baked roads have two walking strips at ±7 m. Roots, drain covers
## and junction boxes sit in a narrower service strip on the kerb side.
const Geometry = preload("res://world/geometry.gd")
const Planters = preload("res://world/planters.gd")
const Streets = preload("res://world/streets.gd")
const Botany = preload("res://world/botany.gd")
const IRON := Color("474944")
const RUST := Color("785441")
const LEAVES := [Color("c1df9a"), Color("c9e1b8"), Color("d6d786"), Color("c5d9aa"), Color("bed19d")]
var g: Geometry
var rng := RandomNumberGenerator.new()
var trunk := SurfaceTool.new()
var crown := SurfaceTool.new()
var wood_index := 0
var leaf_index := 0

func build(builder: Geometry) -> void:
	g = builder
	Botany._prepare_sprig(g)
	# Two independently grown trees. The repeated mesh has leaf-level
	# variation and the wind shader gets a distinct phase at every position.
	for i in 2:
		rng.seed = 7146 + i*52413
		_grow(i)
	rng.seed = 142703
	for z: int in Streets.ZS:
		for x: int in [-34,34,102]:
			g.push(Vector3(x,0,z))
			for s: int in [-1,1]:
				var sites := [-16.4,2.6,19.7] if s>0 else [-20.4,-5.4,15.6]
				for i in sites.size():
					if (x>0 or z>=66 or z<=-66) and rng.randf()<.35: continue
					_tree(Vector3(sites[i]+rng.randf_range(-.81,.81),0,s*6.094))
				_utility_box(Vector3(6.42*s,0,s*6.0),PI if s<0 else 0)
				_grit(Vector3(-7.1*s,0,5.31*s))
			g.pop()
	for x: int in Streets.XS:
		for z: int in [-99,-33,33,99]:
			g.push(Vector3(x,0,z),PI/2)
			for s: int in [-1,1]:
				if s==1 and x==-68 and z in [-33,33]: continue
				if rng.randf()<.19: continue
				_tree(Vector3(-16.2*s+rng.randf_range(-2.3,1.1),0,s*6.1))
				_grit(Vector3(15.7*s,0,5.29*s))
			g.pop()

func _tree(p: Vector3) -> void:
	g.push(p)
	var form := str(rng.randi_range(0,1))
	var yaw := Basis(Vector3.UP,rng.randf_range(-PI,PI))
	var width := rng.randf_range(.84,1.13)
	var size := Vector3(width,rng.randf_range(.94,1.22),width)
	g._add("fork"+form,"trunk",Vector3.ZERO,size,Color("93846e"),yaw,158)
	g._add("crown"+form,"laurel",Vector3.ZERO,size,LEAVES[rng.randi()%LEAVES.size()],yaw,158)
	g.collider(Vector3(0,1.43,0),Vector3(.34,2.86,.34))
	g.shade(Vector3.ZERO,4.43,4.56,.31)
	g.shade(Vector3.ZERO,1.19,1.3,.58)
	# Recessed metal grating with six slots on either side of the trunk.
	g.box(Vector3(0,-.022,0),Vector3(1.23,.052,.74),Color("433428"),"sand",Basis.IDENTITY,62)
	for sign_x: int in [-1,1]:
		g.box(Vector3(0,.009,.371*sign_x),Vector3(1.25,.034,.04),IRON,"alloy",Basis.IDENTITY,62)
		g.box(Vector3(.61*sign_x,.009,0),Vector3(.04,.034,.75),IRON,"alloy",Basis.IDENTITY,62)
		for n in 6:
			g.box(Vector3(sign_x*(.25+n*.061),.01,0),Vector3(.043,.026,.72),IRON,"alloy",Basis.IDENTITY,62)
	for n in 13:
		var theta := rng.randf_range(0.,TAU)
		var turn := Basis(Vector3.UP,theta)
		var from := turn.z*rng.randf_range(.3,1.84)
		Planters.fallen(g,from+Vector3.UP*.013,Basis(Vector3.UP,rng.randf_range(-PI,PI)),rng.randf_range(.48,.86))
	g.pop()

func _grit(p: Vector3) -> void:
	for i in 8:
		var yaw := Basis(Vector3.UP,rng.randf_range(-PI,PI))
		var q := p+Vector3(rng.randf_range(-3.,3.),.014,rng.randf_range(-.123,.135))
		if i%3==0:
			g._add("grit","cement",q,Vector3(.095,.024,.057),Color("a39b8c"),yaw,44)
		else:
			Planters.fallen(g,q,yaw,rng.randf_range(.54,.78))
	# Two drainage inlets at the level of the gutter.
	g.box(p+Vector3.UP*.006,Vector3(.89,.018,.268),IRON,"alloy",Basis.IDENTITY,62)
	for i in 11:
		g.box(p+Vector3((i-5)*.069,.017,0.),Vector3(.044,.007,.206),Color("201b17"),"plain",Basis.IDENTITY,62)

func _utility_box(p: Vector3, yaw: float) -> void:
	g.push(p,yaw)
	g.shade(Vector3.ZERO,1.38,.923,.38)
	var body := Color("7e8273").lerp(Color("949e8e"),rng.randf())
	g.solid(Vector3(0,.465,0),Vector3(.566,.95,.32),body,"alloy")
	g.box(Vector3(0,.94,0),Vector3(.602,.062,.348),body.lightened(.063),"alloy",Basis.IDENTITY,62)
	g.box(Vector3(0,.49,.166),Vector3(.52,.793,.025),IRON,"alloy",Basis.IDENTITY,62)
	g.box(Vector3(0,.49,.176),Vector3(.496,.76,.022),body,"alloy",Basis.IDENTITY,62)
	g.box(Vector3(.199,.64,.20),Vector3(.036,.096,.041),IRON,"alloy",Basis.IDENTITY,62)
	for n in 6:
		g.box(Vector3(-.068,.18+.032*n,.194),Vector3(.262,.01,.012),IRON,"alloy",Basis.IDENTITY,62)
	for i in rng.randi_range(1,4):
		var tint: Color = [Color("eadbc1"),Color("cfa948"),Color("f4ede7"),Color("42797f")][rng.randi()%4]
		g.box(Vector3(rng.randf_range(-.17,.132),rng.randf_range(.39,.8),.189+i*.002),
			Vector3(.131,.082,.003),tint,"plain",Basis(Vector3.BACK,rng.randf_range(-.52,.52)),44)
	g.pop()

func _grow(i: int) -> void:
	trunk = SurfaceTool.new()
	crown = SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	crown.begin(Mesh.PRIMITIVE_TRIANGLES)
	wood_index = 0
	leaf_index = 0
	# A fluted root and a slightly bent stem split into pollarded branches.
	var start := Vector3(0,-.084,0)
	var end := Vector3(-.069,.352,.034)
	_branch(start,end,.296,.173,12)
	start = end
	end = Vector3(.01,1.667,.012)
	_branch(start,end,.176,.139,12)
	start = end
	end = Vector3(.144,2.563,-.024)
	_branch(start,end,.143,.101,10)
	for j in 7:
		var angle := j*2.399+1.52
		var reach := rng.randf_range(.963,1.397)
		var arm := Vector3(cos(angle),0,sin(angle))
		var side := arm.cross(Vector3.UP)
		var fork := start.lerp(end,.36+.092*j)
		var joint := fork + arm*reach*.49 + Vector3.UP*rng.randf_range(.38,.77)
		var tip := joint + arm*reach*.52 + Vector3.UP*rng.randf_range(.41,.86)
		_branch(fork,joint,.098,.067,7)
		_branch(joint,tip,.078,.041,6)
		for k in 4:
			var radial := arm.rotated(Vector3.UP,(k-1.4)*1.231)
			var seed := joint.lerp(tip,rng.randf_range(.34,1.))
			var spray := tip + radial*rng.randf_range(.39,.82) + Vector3.UP*(.23+.3*k)
			spray += side*rng.randf_range(-.27,.27)
			_branch(seed,spray,.046,.014,5)
			_spray(spray)
	trunk.generate_normals()
	trunk.generate_tangents()
	crown.generate_normals()
	g._meshes["fork"+str(i)] = trunk.commit()
	g._meshes["crown"+str(i)] = crown.commit()

func _branch(a: Vector3, b: Vector3, ra: float, rb: float, sides: int) -> void:
	var orient := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	for n in range(sides+1):
		var t := float(n)/sides
		var radius := orient*Vector3(cos(t*TAU),0,sin(t*TAU))
		var fold := 1.+.083*cos(t*TAU*4.0)
		trunk.set_uv(Vector2(t*2.*ra,a.y))
		trunk.add_vertex(a+radius*fold*ra)
		trunk.set_uv(Vector2(t*2.*ra,b.y))
		trunk.add_vertex(b+radius*fold*rb)
		if n>0:
			for k in [0,2,1,1,2,3]: trunk.add_index(wood_index-2+k)
		wood_index += 2

func _spray(origin: Vector3) -> void:
	var base := clampf(.71+(origin.y-3.)*.18,.66,1.19)
	for i in 15:
		var angle := i*2.4
		var tilt := rng.randf_range(-.58,.92)
		var ray := Vector3(cos(angle),tilt,sin(angle)).normalized()
		var aside := ray.cross(Vector3.UP)
		var length := rng.randf_range(.46,.83)
		var tip := origin+ray*length
		# Terminal twigs and paired compound sprays share one shadow/alpha pass.
		_leaf(origin,tip,aside*.012,Vector2(2.,0.),base*.68,true)
		for j in 7:
			var f := j/8.+.23
			var start := origin.lerp(tip,f)
			var side := 1. if j%2 else -1.
			var facing := (ray*.64 + aside*side*.76 + Vector3.UP*rng.randf_range(-.46,.33)).normalized()
			var width := facing.cross(Vector3.UP).normalized().rotated(facing,rng.randf_range(-1.,1.))
			var tile := Vector2(rng.randi_range(0,2),rng.randi_range(0,2))
			var size := rng.randf_range(.237,.398)
			_leaf(start,start+facing*size,width*size*.39,tile,base*rng.randf_range(.72,1.16),false)

func _leaf(a: Vector3, b: Vector3, side: Vector3, tile: Vector2, shade: float, wood: bool) -> void:
	for j in 2:
		var p := a if j==0 else b
		var light := shade*(.83+.17*j)
		for k: int in [-1,1]:
			var tex := Vector2(2.,0.) if wood else (tile+Vector2(.5+k*.491,.99-j*.98))/3.
			Botany._v(crown,p+k*side,tex,light,clampf((p.y-2.1)*.27,.0,1.))
	Botany._quad(crown,leaf_index)
	leaf_index += 4
