extends RefCounted
## The sun-baked roads have two walking strips at ±7 m. Roots, drain covers
## and junction boxes sit in a narrower service strip on the kerb side.
const Geometry = preload("res://world/geometry.gd")
const Planters = preload("res://world/planters.gd")
const Streets = preload("res://world/streets.gd")
const Botany = preload("res://world/botany.gd")
const IRON := Color("474944")
const RUST := Color("785441")
const LEAVES := [Color("d5db9d"), Color("dadac3"), Color("e3d89a"), Color("d3d7b4"), Color("e5e3c4")]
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
	g._meshes["shoots"] = _shoots()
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
	var bark := Color("907e62") if form=="1" else Color("a09077")
	g._add("fork"+form,"trunk",Vector3.ZERO,size,bark,yaw,158)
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
	if sin(p.x*.091+p.z)>.03:
		g._add("shoots","laurel",Vector3.ZERO,Vector3.ONE,Color("d0c47d"),Basis.IDENTITY,44)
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
	# A lean from the sea and irregular forks give the two shared trees
	# different silhouettes. The low limbs remain above the pavement.
	var bias := 1. if i==0 else -1.
	var split := Vector3(.098*bias,1.935,-.047)
	var leader := Vector3(-.127*bias,3.004+.3*i,.173)
	_branch(Vector3(0,-.084,0),Vector3(.021,.314,.027),.251,.161,12)
	_branch(Vector3(.021,.282,.027),Vector3(-.047*bias,1.102,.039),.17,.154,12)
	_branch(Vector3(-.047*bias,1.052,.039),split,.163,.135,12)
	_branch(split-Vector3.UP*.061,leader,.146,.067,10)
	for j in 5:
		var angle := j*2.399+rng.randf_range(-.356,.356)
		var reach := (1.17+.419*(1-i))*rng.randf_range(.73,1.136)
		var arm := Vector3(cos(angle),0,sin(angle))
		var side := arm.cross(Vector3.UP)
		var fork := split.lerp(leader,.23*j)
		var elbow := fork + arm*reach*.389+side*rng.randf_range(-.137,.139)
		elbow.y += rng.randf_range(.346,.572)
		var tip := fork+arm*reach+Vector3.UP*rng.randf_range(1.08,1.674)+side*rng.randf_range(-.28,.28)
		_branch(fork-arm*.044,elbow,.105-j*.007,.068,8)
		_branch(elbow-arm*.036,tip,.077,.034,7)
		for k in 5:
			var outward := arm.rotated(Vector3.UP,(-1. if k%2 else 1.)*rng.randf_range(.69,1.74))
			var seed := elbow.lerp(tip,.319+.161*k)
			var junction := seed+outward*rng.randf_range(.24,.43)+Vector3.UP*rng.randf_range(.16,.46)
			var spray := junction+outward*rng.randf_range(.118,.339)+Vector3.UP*rng.randf_range(.16,.64)
			spray += side*rng.randf_range(-.161,.161)
			_branch(seed,junction,.041,.027,6)
			_branch(junction,spray,.027,.011,5)
			_spray(junction,spray)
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

func _spray(joint: Vector3, end: Vector3) -> void:
	var base := clampf(.82+(end.y-3.)*.11,.78,1.14)
	var phase := rng.randf_range(-PI,PI)
	for i in 11:
		var angle := i*2.4+phase
		var tilt := rng.randf_range(-.67,.96)
		var ray := Vector3(cos(angle),tilt,sin(angle)).normalized()
		var aside := ray.cross(Vector3.UP)
		var origin := joint.lerp(end,.136+.085*i)
		var tip := origin+ray*rng.randf_range(.501,.951)
		# Twigs anchor to the rigid bough. Their leaf bases inherit the
		# deflection along the wood and their tips can flutter freely.
		_leaf(origin,tip,aside*.009,Vector2(2.,-1.),base*.68,0.,.73)
		for j in 7:
			var f := j/8.+.23
			var start := origin.lerp(tip,f)
			var side := 1. if j%2 else -1.
			var facing := (ray*.64+aside*side*.76+Vector3.UP*rng.randf_range(-.47,.36)).normalized()
			var width := facing.cross(Vector3.UP).normalized().rotated(facing,rng.randf_range(-1.,1.))
			var tile := Vector2(rng.randi_range(0,2),rng.randi_range(0,2))
			var size := rng.randf_range(.203,.336)
			var shade := base*rng.randf_range(.74,1.15)
			_leaf(start,start+facing*size,width*size*.39,tile,shade,.73*f,.73*f+.242)

func _leaf(a: Vector3, b: Vector3, side: Vector3, tile: Vector2, shade: float, root: float, tip: float) -> void:
	for j in 2:
		var p := a if j==0 else b
		var light := shade*(.83+.17*j)
		var edge := side if j==0 else side.rotated((b-a).normalized(),.27)
		for k: int in [-1,1]:
			var tex := Vector2(2.,0.) if tile.y<0. else (tile+Vector2(.5+k*.491,.99-j*.98))/3.
			Botany._v(crown,p+k*edge,tex,light,root if j==0 else tip)
	Botany._quad(crown,leaf_index)
	leaf_index += 4

func _shoots() -> ArrayMesh:
	crown = SurfaceTool.new()
	crown.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaf_index = 0
	for i in 27:
		var angle := TAU*i/27.
		var base := Vector3(cos(angle)*.195,.009,sin(angle)*.286)
		var tip := base*rng.randf_range(1.07,1.39)+Vector3.UP*rng.randf_range(.068,.21)
		var edge := Vector3(-sin(angle),0.,cos(angle))*rng.randf_range(.027,.052)
		_leaf(base,tip,edge,Vector2(i%3,(i/3)%3),.94,0.,.47)
	crown.generate_normals()
	return crown.commit()
