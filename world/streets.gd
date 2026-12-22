extends RefCounted

const Geometry = preload("res://world/geometry.gd")
const Devices = preload("res://world/devices.gd")
const XS := [-68,0,68,136]
const ZS := [-132,-66,0,66,132]
const ASPHALT := Color("686766")
const CURB := Color("b9b1a3")
const PAINT := Color("eeeada")
const RED := Color("a42f22")
const YELLOW := Color("f5b52d")
const STEEL := Color("404546")
var g: Geometry
var d: Devices

func build(builder: Geometry, devices: Devices) -> void:
	g = builder
	d = devices
	# All kerbs have flush physics. Road markings sit a few mm above the asphalt.
	g.collider(Vector3(26.5,-.54,0),Vector3(267,1.08,340))
	g.box(Vector3(42,-.29,0),Vector3(298,.51,490),Color("c7beb0"),"pavers")
	g.box(Vector3(-90.25,-.076,0),Vector3(33.5,.15,470),Color("d0c4ae"),"pavers")
	for i in XS.size():
		var x: int = XS[i]
		g.push(Vector3(x,0,0))
		g.box(Vector3(0,-.15,0),Vector3(11,.3,447),ASPHALT,"asphalt")
		for j in range(-3,3):
			_lane(j*66+33,66)
		g.pop()
		for j in ZS.size():
			d.traffic(Vector3(x,0,ZS[j]),i,j)
	for z: int in ZS:
		for x: int in [-34,34,102,170]:
			g.push(Vector3(x,0,z),PI/2)
			g.box(Vector3(0,-.161,0),Vector3(11,.32,57),ASPHALT,"asphalt")
			_lane(0,68)
			g.pop()
	for x: int in XS:
		for j in range(-2,2):
			var z := 33+j*66
			d.lamp(Vector3(x+5.87,0,z-9),-PI/2)
			d.lamp(Vector3(x-5.87,0,z+13),PI/2)
			if x!=-68:
				_tree(Vector3(x-8.92,0,z-3.5))
			_tree(Vector3(x+8.84,0,z+3.5))
	for z: int in ZS:
		for x: int in [-34,34,102]:
			d.lamp(Vector3(x+10,0,z-5.87),0.0)
			g.push(Vector3(x-2,0,z+8.87),PI)
			_stop()
			g.pop()

func _lane(z: int, span: int) -> void:
	g.push(Vector3(0,0,z))
	for k in range(-4,5):
		g.box(Vector3(0,.003,k*4.7),Vector3(.124,.009,2.08),PAINT,"paint")
	for side: int in [-1,1]:
		g.box(Vector3(side*5.07,.003,0),Vector3(.12,.009,span-17.4),YELLOW,"paint")
		g.box(Vector3(side*5.61,-.022,0),Vector3(.22,.118,span-11.2),CURB,"cement")
		for end: int in [-1,1]:
			for j in 9:
				var c := RED if j%2==0 else PAINT
				g.box(Vector3(side*5.58,.028,end*(span/2-6.31-1.16*j)),Vector3(.19,.032,1.158),c,"paint",Basis.IDENTITY,108)
		for j in range(-6,7):
			g.box(Vector3(j*.765,.005,side*(span/2-7)),Vector3(.404,.009,2.56),PAINT,"paint")
		g.box(Vector3(-2.68*side,.005,side*(span/2-9.28)),Vector3(4.76,.009,.29),PAINT,"paint")
		# Sewage grates flush with the road.
		g.box(Vector3(4.86*side,.004,side*13.5),Vector3(.48,.019,.81),STEEL,"alloy",Basis.IDENTITY,80)
		for k in range(-2,3):
			g.box(Vector3(4.86*side,.015,side*13.5+k*.135),Vector3(.41,.01,.044),Color("171914"),"plain",Basis.IDENTITY,80)
	g.round_post(Vector3(-1.06,.004,6.3),.84,.016,STEEL,"alloy",Basis.IDENTITY,92)
	g.round_post(Vector3(-1.06,.013,6.3),.72,.009,Color("5d615b"),"cement",Basis.IDENTITY,92)
	g.pop()

func _tree(p: Vector3) -> void:
	g.push(p)
	g.box(Vector3(0,.028,0),Vector3(1.56,.13,1.56),CURB,"stone")
	g.box(Vector3(0,.091,0),Vector3(1.37,.015,1.37),Color("584634"),"cement")
	g.round_post(Vector3(0,1.39,0),.254,2.89,Color("756044"),"trunk")
	g.collider(Vector3(0,1.48,0),Vector3(.37,2.96,.37))
	g.shade(Vector3.ZERO,3.75,3.75,.31)
	for i in 7:
		var b := Vector3(sin(i*2.4),0,cos(i*2.4)) * g.rng.randf_range(.60,1.31)
		b.y = g.rng.randf_range(2.75,3.85)
		g.rod(Vector3(0,1.96,0), b,.113,Color("72553a"),"trunk",108)
		g.shrub(b-Vector3.UP*.48,g.rng.randf_range(1.72,2.45),g.pick([Color("99b56b"),Color("a8b783"),Color("c3d693")]))
	g.pop()

func _stop() -> void:
	g.shade(Vector3.ZERO,6,3,.44)
	g.solid(Vector3(0,2.81,0),Vector3(4.92,.14,1.62),STEEL,"alloy")
	g.box(Vector3(0,2.77,.8),Vector3(4.91,.21,.082),Color("6b998c"),"alloy")
	for side in [-1,1]:
		g.solid(Vector3(2.23*side,1.36,-.56),Vector3(.126,2.74,.126),STEEL,"alloy")
		g.box(Vector3(1.12*side,.22,0),Vector3(.1,.48,.47),STEEL,"alloy")
	g.solid(Vector3(0,.49,0),Vector3(3.61,.12,.52),Color("8e613f"),"timber")
	for y in [.76,.95,1.14]:
		g.box(Vector3(0,y,-.23),Vector3(3.62,.131,.084),Color("a57949"),"timber")
	g.face(Vector3(-2.16,1.57,0),1.23,1.55,0,"mural",Basis(Vector3.UP,PI/2))
	g.face(Vector3(-2.24,1.57,0),1.23,1.55,0,"mural",Basis(Vector3.UP,-PI/2))
	g.collider(Vector3(-2.18,1.37,0),Vector3(.14,2.74,1.28))
	g.box(Vector3(2.2,2.14,.13),Vector3(.54,.38,.095),YELLOW,"alloy")
