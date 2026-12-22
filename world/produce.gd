extends RefCounted
## The same fruit meshes populate the shop counters, hand carts and crate stacks.
const Geometry = preload("res://world/geometry.gd")
const FRUIT = preload("res://world/produce.gdshader")
const PIECES := ["jaffa","tomato","lemon","avocado","apple","loaf"]
const WOOD := Color("ad7644")
const PIN := Color("534c41")
var g: Geometry
var rng := RandomNumberGenerator.new()

func _init(builder: Geometry) -> void:
	g = builder
	rng.seed = 42903
	var mat := ShaderMaterial.new()
	mat.shader = FRUIT
	mat.set_shader_parameter("harvest",preload("res://art/world/market/harvest.webp"))
	mat.set_shader_parameter("peel",preload("res://art/world/market/peel.webp"))
	g.materials["harvest"] = mat
	for i in PIECES.size():
		g._meshes[PIECES[i]] = _food(i)

func _food(kind: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 11 if kind!=5 else 12
	var rings := 8 if kind!=5 else 16
	for j in rings+1:
		var v := j/float(rings)
		var phi := v*PI
		for i in sides+1:
			var u := i/float(sides)
			var a := TAU*u
			var radius := sin(phi)*.5
			var y := cos(phi)*.5
			var bend := .0
			var ribs := .5+.5*cos(a*5.+phi*.24)
			match kind:
				0:
					radius *= 1.+.021*sin(3*a+phi)+.02*ribs
					y *= .94-.06*pow(absf(y*2.),21)
				1:
					radius *= 1.+.056*ribs
					y *= .876-.215*pow(absf(y*2.),8)+.054*ribs*sin(2.*phi)
				2:
					y *= 1.184+.173*pow(absf(y*2.),17)
					radius *= .863+.02*cos(a*4.)
				3:
					radius *= .83-.332*cos(phi)
					y *= 1.44
					bend = .067*(.5+y)*(.5+y)
				4:
					radius *= 1.+.139*cos(phi)+.036*ribs
					y *= 1.01-.32*pow(absf(y*2.),8)+.054*ribs*sin(phi)
				5:
					radius = .484*pow(maxf(.0001,sin(phi)),.29)
					radius *= 1.+.027*cos(a*2.46+phi*3.)
					y = .5-v
					bend = .053*cos(phi*2.)
			var point := Vector3(radius*cos(a)+bend,y,radius*sin(a))
			st.set_uv(Vector2(u,v))
			var shade := .57+.43*smoothstep(.04,.82,1.-v) if kind!=5 else .92+.08*cos(a)
			st.set_uv2(Vector2(kind,shade))
			st.add_vertex(point)
			if j>0 and i>0:
				var n := (j-1)*(sides+1)+i-1
				for k in [n,n+sides+1,n+1,n+1,n+sides+1,n+sides+2]:
					st.add_index(k)
	if kind!=5:
		var crown := [.437,.337,.666,.722,.348][kind] as float
		var sepals := 6 if kind==1 else 4
		var center := Vector3(.083 if kind==3 else 0.,crown,0.)
		var n := (rings+1)*(sides+1)
		for j in sepals:
			var axis := Basis(Vector3.UP,j*TAU/sepals)
			var length := .247 if kind==1 else .119
			for item: Vector3 in [Vector3.UP*.107,Vector3(-.052,.025,0),Vector3(.052,.025,0),Vector3(0,.079,length)]:
				st.set_uv2(Vector2(6,1))
				st.set_uv(Vector2(item.x+.5,item.z+.5))
				st.add_vertex(axis*item+center)
			for k in [n,n+1,n+2,n+2,n+1,n+3]:
				st.add_index(k)
			n += 4
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

func crate(p: Vector3, kind: int) -> void:
	g.push(p)
	g.push(Vector3.ZERO,rng.randf_range(-.063,.063))
	# Preserve the city stream used to select devices, shops and street fixtures.
	for i in 20:
		g.rng.randf_range(-.019,.034)
		g.rng.randf_range(.148,.176)
		g.rng.randf_range(.03,.21)
	var pale := Color("d3ac7a").lerp(Color("a5784a"),rng.randf())
	g.box(Vector3(0,.112,0),Vector3(.831,.212,.645),Color("37291d"),"timber",Basis.IDENTITY,66)
	for side: int in [-1,1]:
		for x in [-.399,.399]:
			g.box(Vector3(x,.15,.319*side),Vector3(.065,.30,.06),pale,"timber",Basis.IDENTITY,66)
		for j in 3:
			var dye := pale.darkened(.053*(j%2)+rng.randf_range(.01,.16))
			var y := .058+j*.098
			g.box(Vector3(0,y,.349*side),Vector3(.876,.082,.024),dye,"timber",Basis(Vector3.BACK,rng.randf_range(-.008,.008)),66)
			g.box(Vector3(.431*side,y,0),Vector3(.024,.084,.725),dye,"timber",Basis.IDENTITY,66)
			g.box(Vector3(.397*side,y,.363),Vector3(.016,.016,.005),PIN,"alloy",Basis.IDENTITY,44)
	# Each pile has a tightly packed lower course and a looser, offset crown.
	for row in 4:
		for col in 5:
			var at := Vector3((col-2)*.157,.259,(row-1.5)*.153)
			_place(kind,at,.154,.895)
	for row in 3:
		for col in 4:
			if (col==0 or col==3) and rng.randf()<.3: continue
			var at := Vector3((col-1.5)*.154,.361,(row-1)*.148)
			_place(kind,at,.149,1.0)
	if kind in [0,2,4]:
		for j in range(3):
			_place(kind,Vector3((j-1)*.156,.451,rng.randf_range(-.07,.075)),.143,1.)
	g.pop()
	if p.y<.1:
		g.collider(Vector3(0,.22,0),Vector3(.88,.44,.718))
		g.shade(Vector3.ZERO,1.49,1.28,.52)
	g.pop()

func _place(kind: int, at: Vector3, diameter: float, light: float) -> void:
	at += Vector3(rng.randf_range(-.011,.011),rng.randf_range(-.013,.013),rng.randf_range(-.012,.012))
	var tint := Color("fff8e4").lerp(Color("f1edae"),rng.randf_range(.0,.42))*rng.randf_range(.83,1.03)*light
	var lean := rng.randf_range(-.91,.91)
	if kind in [2,3]: lean += .832
	var rot := Basis(Vector3.UP,rng.randf_range(-PI,PI))*Basis(Vector3.RIGHT,lean)
	var scale := diameter*rng.randf_range(.872,1.039)
	g._add(PIECES[kind],"harvest",at,Vector3.ONE*scale,tint,rot,66)

func bakery() -> void:
	for i in range(-2,3):
		var x := i*.928
		g.box(Vector3(x,1.05,1.035),Vector3(.889,.077,.768),WOOD,"timber",Basis.IDENTITY,66)
		g.box(Vector3(x,1.091,1.033),Vector3(.836,.013,.736),Color("e0c89c"),"plaster",Basis.IDENTITY,44)
		for side: int in [-1,1]:
			g.box(Vector3(x+.422*side,1.105,1.029),Vector3(.021,.102,.77),WOOD,"timber",Basis.IDENTITY,66)
		if i==0: continue
		for row in range(-1,2):
			var bread := Vector3(x+row*.248,1.193,1.06+rng.randf_range(-.042,.042))
			var yaw := rng.randf_range(-.07,.08)
			var rot := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,PI/2)*Basis(Vector3.UP,PI*.5)
			g._add("loaf","harvest",bread,Vector3(.223,.632,.177),Color.WHITE.darkened(rng.randf_range(.014,.24)),rot,66)
	for side: int in [-1,1]:
		var center := Vector3(side*1.74,.43,2.09)
		g.round_post(center,.63,.86,Color("744727"),"timber")
		for i in 18:
			var turn := Basis(Vector3.UP,i*TAU/18.)
			g.box(center+turn.z*.303,Vector3(.108,.853,.046),WOOD.darkened(rng.randf_range(.01,.24)),"timber",turn,66)
		for y in [.149,.704,.839]:
			g.round_post(Vector3(center.x,y,center.z),.671,.043,PIN,"alloy",Basis.IDENTITY,66)
		for j in 9:
			var dir := Basis(Vector3.UP,2.39*j)
			var upper := center+Vector3.UP*(.756+rng.randf_range(-.112,.127))+dir.z*.297
			g._add("loaf","harvest",upper,Vector3(.136,1.02,.136),Color.WHITE.darkened(rng.randf_range(.01,.29)),dir*Basis(Vector3.RIGHT,.321),66)
		g.collider(Vector3(side*1.74,.55,2.09),Vector3(.64,1.1,.61))
