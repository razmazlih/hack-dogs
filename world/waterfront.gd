extends RefCounted

const Geometry = preload("res://world/geometry.gd")
const Devices = preload("res://world/devices.gd")
var g: Geometry
var d: Devices

func build(builder: Geometry, devices: Devices) -> void:
	g = builder
	d = devices
	_prom()
	_market()
	_beach()
	_hall(-22,true)
	_hall(49,false)
	_water_tower()

const TEAL := Color("18594f")
const METAL := Color("34413e")
const CREAM := Color("fae7bc")
const WOOD := Color("a46a3e")
const DARK_WOOD := Color("71462d")
const RED := Color("ce4b34")
const GOLD := Color("ffbd56")
const ORANGE := Color("fc8522")
const LEAF := Color("556a38")

func _prom() -> void:
	# Clear centre promenade and seaside running path.
	g.box(Vector3(-88,-.033,0),Vector3(7.46,.076,370),Color("dbc5a6"),"stone")
	g.box(Vector3(-104.42,-.033,0),Vector3(4.88,.076,370),Color("ae825e"),"deck")
	for x in [-91.37,-84.63,-106.93,-101.97]:
		g.box(Vector3(x,-.02,0),Vector3(.28,.069,370),Color("806755"),"cement")
	for z in range(-146,148,14):
		g.box(Vector3(-88,.008,z),Vector3(6.55,.007,.128),Color("947564"),"stone")
		g.box(Vector3(-88,.008,z+.26),Vector3(6.55,.007,.06),Color("9b7f65"),"stone")
	for i in range(-12,13):
		var z := 16.3+i*13.0
		var p := Vector3(-92.66-absf(sin(i*2.32))*.49,0,z+sin(i*1.53)*1.64)
		g.palm(p,g.rng.randf_range(5.36,7.87),1.18)
		_planter(p)
		if i%2==0: d.lamp(Vector3(-93.8,0,z+2.7),PI/2,false)
		if i%3==1:
			_bench(p + Vector3(-1.2,0,3.22),-PI/2)
	for i in range(-9,10):
		var z := i*16.8+3.45+sin(i*1.35)*3.88
		g.palm(Vector3(-100.66+sin(i*2.64)*.87,0,z),g.rng.randf_range(6.4,9.3),1.11)
		if i%2==0: _bench(Vector3(-100.79,0,z-3),-PI/2)
		if i%3==0: _bin(Vector3(-101.08,0,z+2.16))
	for z in [-139,-109,-79,-48,34,74,104,134]:
		g.palm(Vector3(-82.71,0,z),g.rng.randf_range(6.2,9.4),1.18)
		_planter(Vector3(-82.71,0,z))
		d.lamp(Vector3(-82.57,0,z+3.27),-PI/2,false)
	for z in [-114,-94,-56,33,79,113,139]:
		_bench(Vector3(-82.73,0,z-3.2),-PI/2)
		for side in [-1,1]:
			g.palm(Vector3(-77.05,0,z+side*4.68),g.rng.randf_range(6.6,9.1))

func _planter(p: Vector3) -> void:
	g.push(p)
	g.round_post(Vector3(0,.192,0),1.71,.394,Color("bda887"),"stone")
	g.round_post(Vector3(0,.399,0),1.82,.108,Color("e6d3b0"),"stone")
	g.round_post(Vector3(0,.455,0),1.51,.015,Color("584332"),"cement")
	g.collider(Vector3(0,.235,0),Vector3(1.45,.47,1.45))
	for j in 6:
		var offset := Vector3(sin(j*1.05),0,cos(j*1.05))*.50
		g.shrub(offset+Vector3.UP*.39,.54,Color("e6efb9"))
	g.pop()

func _bench(p: Vector3, yaw: float) -> void:
	g.push(p,yaw)
	for side in [-1,1]:
		g.box(Vector3(.81*side,.236,0),Vector3(.126,.47,.45),METAL,"alloy")
		g.rod(Vector3(.81*side,.23,-.16),Vector3(.81*side,.99,-.34),.06,METAL)
		g.rod(Vector3(.81*side,.64,-.23),Vector3(.81*side,.64,.26),.061,METAL)
		g.rod(Vector3(.81*side,.64,.26),Vector3(.81*side,.25,.20),.056,METAL)
	for i in 4:
		g.box(Vector3(0,.442,-.196+.135*i),Vector3(2.12,.081,.116),WOOD,"timber")
		if i<3:
			g.box(Vector3(0,.612+i*.138,-.234-i*.037),Vector3(2.12,.12,.06),WOOD,"timber",Basis(Vector3.RIGHT,-.23))
	g.collider(Vector3(0,.33,0),Vector3(2.12,.66,.49))
	g.shade(Vector3.ZERO,2.97,1.48,.54)
	g.pop()

func _bin(p: Vector3) -> void:
	g.push(p)
	g.round_post(Vector3(0,.45,0),.58,.90,TEAL)
	g.round_post(Vector3(0,.91,0),.62,.14,METAL)
	g.round_post(Vector3(0,.99,0),.48,.024,Color("191916"))
	for i in 12:
		var turn := Basis(Vector3.UP,i*PI/6)
		g.box(turn.z*.296+Vector3.UP*.45,Vector3(.105,.72,.049),WOOD,"timber",turn,72)
	g.collider(Vector3(0,.48,0),Vector3(.51,.96,.51))
	g.shade(Vector3.ZERO,1.16,1.16)
	g.pop()

func _market() -> void:
	_stall(21.3,true,1,TEAL)
	_stall(14.9,true,2,RED)
	_stall(8.5,true,6,Color("b55424"))
	_stall(1.95,true,3,Color("385a6d"))
	_stall(-7.4,true,9,Color("872a37"))
	_stall(6.81,false,5,Color("a73421"))
	_stall(-8.3,false,4,Color("155579"))
	_stall(-21.6,false,28,Color("da7837"))
	_stall(45.5,false,11,Color("6e3f23"))
	_stall(52,false,27,Color("418f86"))
	for z in [-124,-85,-42,85,116]:
		_stall(z,true,g.pick([5,7,8,11,19,27,57,62]),g.pick([TEAL,RED,Color("ae6b3f")]))
	for z in [-1.5,59.5]:
		_arch(z)
	for i in range(-4,8):
		if i in [-1,0]: continue
		var start := Vector3(-92.44,5.22,i*5.63-1)
		var end := Vector3(-83.56,4.83,i*5.63+4.63)
		if i%2==0:
			start.z += 5.63
			end.z -= 5.63
			if i == -4: end.z -= 1.50
		_garland(start,end,.55 if i in [1,2] else .89,i%3==0)
		# Two runs meet at each upright.
		if i%2==0:
			g.round_post(Vector3(start.x,start.y*.5,start.z),.099,start.y,METAL)
		else:
			g.round_post(Vector3(end.x,end.y*.5,end.z),.098,end.y,METAL)
		if i in [-4,1,7]:
			var last := end if i == -4 else start
			g.round_post(Vector3(last.x,last.y*.5,last.z),.098,last.y,METAL)
	g.rod(Vector3(-83.63,2.28,16.45),Vector3(-83.63,3.0,16.45),.12,METAL)
	g.rod(Vector3(-83.48,3.07,21.50),Vector3(-83.48,2.69,21.50),.118,METAL)
	d.speaker(Vector3(-83.65,2.31,16.45),-PI/2)
	d.camera(Vector3(-83.49,3.07,21.5),-PI/2)
	d.speaker(Vector3(-93.5,2.31,5.5),PI/2)
	_bin(Vector3(-92.88,0,24.44))

func _arch(z: float) -> void:
	g.push(Vector3(-88,0,z))
	for side in [-1,1]:
		var x: float = side*4.13
		g.solid(Vector3(x,.47,0),Vector3(.68,.94,.68),Color("b59977"),"stone")
		g.box(Vector3(x,.96,0),Vector3(.77,.12,.77),CREAM,"stone")
		for j in [-1,1]:
			g.round_post(Vector3(x+j*.15,2.93,0),.155,4.56,TEAL)
		g.collider(Vector3(x,2.8,0),Vector3(.46,4.4,.22))
		for h in [1.05,1.34,2.65,3.52,4.12,4.99]:
			g.box(Vector3(x,h,0),Vector3(.52,.089,.31),Color("b28748"),"alloy")
		g.rod(Vector3(x,2.75,0),Vector3(x*.74,4.34,0),.123,TEAL)
		g.rod(Vector3(x,5.13,0),Vector3(0,5.85,0),.15,TEAL)
		g.ball(Vector3(x,5.32,0),Vector3.ONE*.31,CREAM,"glow")
	g.box(Vector3(0,4.07,0),Vector3(8.63,.17,.24),TEAL,"alloy")
	d.billboard(Vector3(0,4.53,.163),0.0,7.08,0)
	g.face(Vector3(0,4.53,-.084),7.08,1.77,53,"lit_sign",Basis(Vector3.UP,PI))
	for side in [-1,1]:
		for i in 23:
			g.ball(Vector3(i*.31-3.41,4.53+side*.97,.318),Vector3.ONE*.093,CREAM,"glow",77)
	g.pop()

func _garland(start: Vector3, end: Vector3, sag: float, flags: bool) -> void:
	var last := start
	for i in range(1,17):
		var t := float(i)/16
		var p := start.lerp(end,t)-Vector3.UP*sin(PI*t)*sag
		g.rod(last,p,.021,METAL,"plain",96)
		if flags:
			g._add("flag","plain",p,Vector3(.36,.46,.4),g.pick([CREAM,RED,TEAL,GOLD,Color("4699aa")]),Basis(Vector3.UP,-.44),92)
		else:
			g.round_post(p-Vector3.UP*.078,.059,.164,METAL,"plain",Basis.IDENTITY,82)
			g.ball(p-Vector3.UP*.18,Vector3(.131,.164,.131),CREAM,"glow",92)
		last = p

func _stall(z: float, east: bool, tile: int, tint: Color) -> void:
	g.push(Vector3(-80.85 if east else -96.17,0,z),-PI/2 if east else PI/2)
	g.shade(Vector3(0,0,.20),7.59,8.42,.50)
	g.solid(Vector3(0,1.54,-1.49),Vector3(5.24,3.08,1.2),tint,"timber")
	for side in [-1,1]:
		g.solid(Vector3(2.49*side,1.55,.15),Vector3(.19,3.1,2.49),tint.darkened(.2),"timber")
		g.round_post(Vector3(2.57*side,1.36,2.55),.10,2.72,METAL)
		g.collider(Vector3(2.57*side,1.33,2.55),Vector3(.12,2.66,.12))
		g.rod(Vector3(2.52*side,2.39,.86),Vector3(2.55*side,2.73,2.66),.065,METAL)
		g.rod(Vector3(2.51*side,2.25,2.55),Vector3(1.97*side,2.85,2.56),.062,METAL)
		g.box(Vector3(2.49*side,2.68,-.01),Vector3(.23,.78,4.22),tint,"timber")
		g.face(Vector3(2.62*side,2.68,-.01),2.84,.71,tile,"sign",Basis(Vector3.UP,side*PI/2))
	g.solid(Vector3(0,3.09,-.48),Vector3(5.61,.18,3.74),tint,"timber")
	g.box(Vector3(0,3.19,-.47),Vector3(5.76,.058,3.81),METAL,"alloy")
	# Fabric awning with projecting ribs and striped valance.
	for j in 16:
		var x := (j-7.5)*.35
		var band := CREAM if j%2==0 else tint
		if tile in [2,4,6,9]: band = tint.lightened(.05) if j%2==0 else tint
		g.box(Vector3(x,2.955,2.084),Vector3(.35,.072,2.16),band,"plaster",Basis(Vector3.RIGHT,.236))
		g.box(Vector3(x,2.581,3.109),Vector3(.349,.235,.056),band,"plaster")
		if tile in [1,5,7,11,27,28]:
			g.ball(Vector3(x,2.47,3.108),Vector3(.35,.207,.065),band,"plain",70)
		else: g.box(Vector3(x,2.47,3.108),Vector3(.35,.056,.065),CREAM,"plain",Basis.IDENTITY,71)
	if tile in [2,3,9]:
		for side in [-1,1]:
			g.box(Vector3(side*1.44,3.83,-.31),Vector3(3.14,.149,4.25),tint,"timber",Basis(Vector3.BACK,-.376*side))
			g.rod(Vector3(side*2.83,3.25,1.82),Vector3(0,4.41,1.82),.109,CREAM)
		g.box(Vector3(0,3.57,1.87),Vector3(3.47,1.03,.19),DARK_WOOD,"timber")
		g.face(Vector3(0,3.57,1.971),3.36,.91,tile,"lit_sign")
	else:
		g.box(Vector3(0,3.74,2.46),Vector3(4.19,1.052,.191),METAL,"timber")
		for side in [-1,1]:
			g.rod(Vector3(1.78*side,3.09,1.23),Vector3(1.78*side,3.87,2.45),.095,METAL)
		g.face(Vector3(0,3.74,2.562),4.1,1.018,tile,"lit_sign")
	# Service hatch and utility lines break up the rear wall on the port road.
	g.box(Vector3(0,1.66,-2.123),Vector3(2.65,1.52,.146),DARK_WOOD,"timber")
	g.face(Vector3(0,1.66,-2.211),2.42,1.34,8+tile%4,"window",Basis(Vector3.UP,PI))
	g.face(Vector3(-1.88,1.88,-2.114),.88,1.11,0,"mural",Basis(Vector3.UP,PI))
	g.box(Vector3(0,2.52,-2.39),Vector3(2.91,.156,.67),tint,"timber",Basis(Vector3.RIGHT,-.18))
	g.round_post(Vector3(2.23,1.54,-2.21),.132,3.08,METAL)
	for i in 3:
		g.box(Vector3(2.23,.44+i,-2.16),Vector3(.216,.053,.236),CREAM,"alloy",Basis.IDENTITY,76)
	g.box(Vector3(1.71,.97,-2.22),Vector3(.47,.66,.29),Color("847a68"),"alloy",Basis.IDENTITY,82)
	for j in range(-2,3):
		g.rod(Vector3(j,2.83,2.26),Vector3(j,2.47,2.26),.028,METAL,"plain",64)
		g.ball(Vector3(j,2.426,2.26),Vector3(.124,.18,.124),CREAM,"glow",83)
	g.solid(Vector3(0,.48,1.03),Vector3(4.74,.96,.92),DARK_WOOD,"timber")
	for i in 20:
		g.box(Vector3((i-9.5)*.23,.465,1.502),Vector3(.212,.836,.071),WOOD,"timber",Basis.IDENTITY,73)
	g.box(Vector3(0,.966,1.03),Vector3(4.92,.089,1.11),Color("dec19c"),"timber")
	for y in [.66,1.29,1.92]:
		g.box(Vector3(0,y,-.61),Vector3(4.76,.085,.49),WOOD,"timber",Basis.IDENTITY,69)
		for i in 13:
			var c: Color = g.pick([Color("785039"),Color("c76d2d"),tint,Color("46734f"),Color("b7362e")])
			var h := g.rng.randf_range(.19,.38)
			if tile in [2,9,8,57] and y>1.46: continue
			var x := i*.34-2.04
			g.round_post(Vector3(x,y+.041+h/2,-.62),.243,h,c,"glass",Basis.IDENTITY,62)
			g.round_post(Vector3(x,y+.041+h,-.62),.18,.055,GOLD,"alloy",Basis.IDENTITY,56)
	var fruit := tile in [1,5,6,7,28]
	if tile in [8,57]:
		_surf()
	elif tile == 2:
		_bakery()
	elif tile == 9:
		_records()
	elif fruit:
		for i in 5:
			var x := (i-2)*.939
			_crate(Vector3(x,1.01,1.08),i)
			if i%2==0: _crate(Vector3(x,0,2.03),4-i)
			if i%2: g.face(Vector3(x,.762,1.566),.863,.217,48+i%4,"sign",Basis.IDENTITY,65)
			if tile==1 and i in [0,4]:
				for j in 3:
					g.ball(Vector3(x,1.45+.16*j,1.05),Vector3(.23,.184,.24),ORANGE,"plain",55)
	else:
		g.box(Vector3(0,1.051,.96),Vector3(3.36,.08,.81),METAL,"alloy")
		for i in 3:
			g.box(Vector3(i-1,1.33,.64),Vector3(.84,.47,.074),tint,"plaster",Basis.IDENTITY,71)
			g.face(Vector3(i-1,1.33,.682),.76,.192,tile,"sign",Basis.IDENTITY,71)
			for j in 4:
				var p := Vector3(i-1+(j-1.5)*.177,1.226,1.19)
				g.round_post(p,.113,.259,CREAM,"plain",Basis.IDENTITY,63)
				g.round_post(p+Vector3.UP*.134,.126,.04,WOOD,"plain",Basis.IDENTITY,63)
		g.face(Vector3(0,.58,1.561),1.58,.395,50,"sign",Basis.IDENTITY,70)
		if tile in [3,11]:
			g.box(Vector3(-1.86,1.33,.99),Vector3(.71,.54,.65),METAL,"alloy")
			g.box(Vector3(-1.86,1.54,1.346),Vector3(.71,.15,.11),CREAM,"alloy")
			for j in 3:
				g.round_post(Vector3(-2.09+j*.219,1.27,1.37),.113,.149,CREAM,"plain",Basis.IDENTITY,54)
			g.round_post(Vector3(-1.87,1.77,1.02),.29,.35,DARK_WOOD,"glass",Basis.IDENTITY,54)
		_pot(Vector3(1.99,0,2.17),1.17)
	g.face(Vector3(-1.42,2.26,.02),1.36,.34,52,"lit_sign")
	if tile in [1,3,11,19]:
		_menu(Vector3(-2.24,0,3.015),tile)
	if tile in [5,27,28]: _pot(Vector3(-2.15,0,2.91),1.18)
	d.add_light(Vector3(0,2.09,1.39),.82,3.84)
	g.pop()

func _crate(p: Vector3, index: int) -> void:
	g.push(p)
	var color: Color = [ORANGE,Color("a72e20"),Color("ebbe33"),Color("69912e"),Color("9fcb49")][index]
	g.box(Vector3(0,.13,0),Vector3(.89,.255,.72),WOOD,"timber",Basis.IDENTITY,77)
	g.box(Vector3(0,.24,0),Vector3(.824,.051,.644),DARK_WOOD,"timber",Basis.IDENTITY,72)
	for x in [-.405,.405]:
		g.box(Vector3(x,.162,.361),Vector3(.063,.311,.056),Color("d7a476"),"timber",Basis.IDENTITY,58)
	for i in 5:
		for j in 4:
			var point := Vector3((i-2)*.16,.298+g.rng.randf_range(-.019,.034),(j-1.5)*.157)
			g.ball(point,Vector3.ONE*g.rng.randf_range(.148,.176),color.darkened(g.rng.randf_range(.03,.21)),"plain",54)
	if p.y<.1:
		g.collider(Vector3(0,.22,0),Vector3(.88,.44,.718))
		g.shade(Vector3.ZERO,1.49,1.28,.52)
	g.pop()

func _pot(p: Vector3, size: float) -> void:
	g.push(p)
	g.round_post(Vector3.UP*.21*size,.48*size,.42*size,Color("b0603b"),"cement")
	g.round_post(Vector3.UP*.41*size,.53*size,.11*size,Color("d08352"),"cement")
	g.shrub(Vector3.UP*.39*size,size*.85,Color("d7f1b6"))
	g.pop()

func _beach() -> void:
	g.solid(Vector3(-112,-.605,0),Vector3(10.3,.4,460),Color("eed6ae"),"sand",Basis(Vector3.BACK,.079))
	for i in range(-11,12):
		if i in [-6,-3,0,3,7,9]: continue
		var z := i*12.22+sin(i*1.87)*2.49
		var x := -109.83+sin(i*.87)*1.27
		g.push(Vector3(x,-.19+(x+109.9)*.079,z),sin(i*3.3)*.46)
		g.round_post(Vector3.UP*1.21,.071,2.42,DARK_WOOD,"timber")
		var tint: Color = g.pick([RED,TEAL,Color("4380aa"),ORANGE])
		for k in 12:
			g._add("umbrella","plain",Vector3.UP*2.42,Vector3.ONE*1.47,CREAM if k%2==0 else tint,Basis(Vector3.UP,k*PI/6),105)
		g.collider(Vector3.UP*1.2,Vector3(.11,2.4,.11))
		for side in [-1,1]:
			g.box(Vector3(-.19,.354,side*.84),Vector3(1.85,.14,.66),CREAM,"plaster")
			g.box(Vector3(.76,.648,side*.84),Vector3(.92,.13,.66),CREAM,"plaster",Basis(Vector3.BACK,.61))
			for k in [-1,1]:
				g.box(Vector3(k*.66,.185,side*.84),Vector3(.126,.36,.57),WOOD,"timber")
		g.pop()
	for z in [-73,-35,40,87]:
		_lifeguard(z)
	for i in range(-16,17):
		var z := i*8.92+1.85
		g.push(Vector3(-112.87,-.46,z))
		var tilt := Basis(Vector3.BACK,.079)*Basis(Vector3.UP,sin(z*.87)*1.14)
		g.box(Vector3.ZERO,Vector3(.86,.031,1.69),[TEAL,RED,CREAM,GOLD][absi(i)%4],"plaster",tilt,95)
		g.box(tilt.z*.61+Vector3.UP*.021,Vector3(.86,.014,.085),CREAM,"plaster",tilt,95)
		g.pop()
	for z in [-88,-52,-14,14.2,34,64,97]:
		_table(Vector3(-97.46,0,z),sin(z*.38))
		if z==14.2: _table(Vector3(-98.5,0,z+3.34),-.27)

func _hall(z: int, greenhouse: bool) -> void:
	# The low market halls contain a greenhouse and a small music venue.
	g.push(Vector3(-79.9,0,z),-PI/2)
	var facade := Color("c2a67f") if greenhouse else Color("b77855")
	var color := TEAL if greenhouse else Color("6c2f25")
	g.shade(Vector3.ZERO,17.28,10.72,.58)
	g.solid(Vector3(0,1.85,-3.49),Vector3(12.4,3.7,.22),facade,"stone")
	g.solid(Vector3(0,3.87,0),Vector3(12.45,.26,7.23),Color("ccbd9f"),"cement")
	g.box(Vector3(0,.014,0),Vector3(12.29,.026,7.08),Color("987250"),"deck")
	for side in [-1,1]:
		g.solid(Vector3(6.1*side,1.88,0),Vector3(.2,3.76,7.14),facade,"stone")
		g.solid(Vector3(4.26*side,1.87,3.51),Vector3(3.86,3.74,.18),facade,"stone")
		g.face(Vector3(4.32*side,1.74,3.62),2.75,1.83,13 if greenhouse else 15,"window")
		g.box(Vector3(4.32*side,.78,3.698),Vector3(2.95,.137,.36),CREAM,"stone")
		for i in range(-1,2):
			_pot(Vector3(4.28*side+i,0,4.06),.88)
		g.box(Vector3(4.32*side,2.87,3.97),Vector3(3.28,.126,1.27),color,"timber",Basis(Vector3.RIGHT,.19))
		g.box(Vector3(3.41*side,3.67,0),Vector3(2.09,.079,.193),GOLD,"glow")
		d.add_light(Vector3(3.35*side,2.96,0),2.4,6.1)
		g.box(Vector3(4.16*side,3.29,-3.39),Vector3(3.29,.28,.15),color,"timber")
	g.solid(Vector3(0,3.44,3.5),Vector3(4.82,.6,.24),facade,"stone")
	g.box(Vector3(0,3.7,3.8),Vector3(5.01,1.14,.28),color,"timber")
	g.face(Vector3(0,3.7,3.952),4.95,1.098,7 if greenhouse else 59,"lit_sign")
	d.shutter(Vector3(0,0,3.591),4.68,3.15)
	d.camera(Vector3(-5.62,3.23,3.62),.42)
	g.face(Vector3(0,1.81,-3.36),3.12,2.94,0,"mural")
	if greenhouse:
		for side in [-1,1]:
			g.solid(Vector3(4.22*side,.48,-.43),Vector3(1.95,.96,4.01),WOOD,"timber")
			for i in 5:
				for j in [-1,1]:
					var base := Vector3(4.22*side+j*.45,.96,-2.02+.78*i)
					_pot(base,g.rng.randf_range(.69,1.08))
					for k in 5:
						var point := base+Vector3(g.rng.randf_range(-.25,.25),g.rng.randf_range(.92,1.33),g.rng.randf_range(-.19,.19))
						g.rod(base,point,.021,LEAF,"plain",54)
						g.ball(point,Vector3(.126,.111,.126),g.pick([CREAM,Color("ff6f62"),GOLD,Color("cf6fa4")]),"plain",54)
	else:
		for i in [-1,1]:
			g.solid(Vector3(i*4.1,.41,-1.68),Vector3(2.55,.82,1.21),WOOD,"timber")
			d.speaker(Vector3(i*3.9,1.29,-1.68))
			g.ball(Vector3(i*3.9,2.18,-1.68),Vector3.ONE*.45,GOLD,"glow")
		g.solid(Vector3(0,.22,-2.08),Vector3(4.57,.44,1.63),WOOD,"timber")
		g.rod(Vector3(0,.44,-1.46),Vector3(0,2.06,-1.46),.04,METAL)
		g.rod(Vector3(0,2.03,-1.46),Vector3(.17,2.09,-1.64),.09,METAL)
	# Stairs at the south end and a powered cargo lift at the north.
	g.push(Vector3(-7.81,0,.64),-PI/2)
	d.lift(Vector3.ZERO,4.0)
	g.pop()
	_stairs()
	for side in [-1,1]:
		g.solid(Vector3(0,4.29,side*3.53),Vector3(12.31,.58,.167),facade,"stone")
		g.box(Vector3(0,4.6,side*3.53),Vector3(12.48,.081,.227),CREAM,"cement")
	for x in [-3.95,3.95]:
		g.round_post(Vector3(x,5.29,-1.11),.09,2.58,METAL)
		_pot(Vector3(x,4,2.17),1.32)
	# Photographs left by the watchman form a little rooftop gallery.
	var left := Vector3(-3.95,6.45,-1.11)
	var right := Vector3(3.95,6.45,-1.11)
	_garland(left,right,.29,false)
	for i in range(1,10):
		var t := float(i)/10
		var at := left.lerp(right,t)-Vector3.UP*(.49+sin(t*PI)*.29)
		var rot := Basis(Vector3.BACK,g.rng.randf_range(-.16,.16))
		g.box(at,Vector3(.624,.702,.022),Color("f2e6c7"),"plain",rot,69)
		g.face(at+Vector3(0,.034,.015),.552,.533,0,"mural",rot,69)
	g.pop()

func _stairs() -> void:
	# The player traverses a smooth incline over visual treads.
	var start := Vector3(7.14,0,4.76)
	var run := 6.55
	var rise := 4.0
	for i in 24:
		var t := (i+.5)/24.0
		var p := start + Vector3(0,rise*t-.061,-run*t)
		g.box(p,Vector3(1.89,.156,run/24+.034),Color("bcae99"),"cement")
		g.box(p+Vector3(0,.079,.114),Vector3(1.89,.011,.056),METAL,"alloy")
		if i%3==0:
			g.round_post(p+Vector3(.89,.54,0),.06,1.048,METAL)
	var end := start+Vector3(0,rise,-run)
	var angle := atan2(rise,run)
	var ramp := Basis(Vector3.RIGHT,angle)
	var length := start.distance_to(end)
	var center := start.lerp(end,.5)
	var incline := Basis(Vector3.RIGHT,atan2(rise+.13,run))
	g.collider(center+Vector3.UP*.065-incline.y*.087,Vector3(1.91,.18,length+.084),incline)
	for side in [-1,1]:
		g.box(center+Vector3(.76*side,-.21,0),Vector3(.132,.3,length),METAL,"alloy",ramp)
	g.solid(center+Vector3(.89,.983,0),Vector3(.086,.105,length),TEAL,"alloy",ramp)
	g.solid(end+Vector3(0,-.107,-.819),Vector3(1.89,.218,1.718),Color("cdbfa2"),"cement")
	g.solid(end+Vector3(0,.355,-1.649),Vector3(1.89,.71,.107),TEAL,"alloy")

func _bakery() -> void:
	for i in range(-2,3):
		var x := i*.93
		g.box(Vector3(x,1.05,1.02),Vector3(.89,.082,.74),DARK_WOOD,"timber")
		for row in range(-1,2):
			var bread := Vector3(x+row*.239,1.17,1.06)
			g.ball(bread,Vector3(.21,.162,.623),Color("cd752e") if i%2 else Color("e9a54f"),"plain",66)
			for slit in range(-1,2):
				g.ball(bread+Vector3(0,.077,slit*.135),Vector3(.124,.024,.04),Color("f6de9e"),"plain",46)
	for side in [-1,1]:
		g.round_post(Vector3(side*1.74,.43,2.09),.67,.86,DARK_WOOD,"timber")
		for j in 7:
			var offset := Vector3(sin(2.39*j),0,cos(2.39*j))*.16
			g.rod(Vector3(side*1.74,.62,2.09)+offset,Vector3(side*1.74,1.46-.06*(j%3),2.09)+offset*2.25,.141,Color("db8b38"),"timber",63)
		g.collider(Vector3(side*1.74,.55,2.09),Vector3(.64,1.1,.61))

func _records() -> void:
	for i in range(-3,4):
		var x := .61*i
		g.box(Vector3(x,1.124,1.02),Vector3(.56,.23,.51),WOOD,"timber",Basis.IDENTITY,75)
		for j in range(6):
			g.box(Vector3(x,1.345,.864+j*.063),Vector3(.49,.53,.048),[TEAL,GOLD,RED,CREAM][absi(i+j)%4],"plain",Basis(Vector3.RIGHT,-.14),65)
		g.round_post(Vector3(x,1.387,1.24),.352,.046,METAL,"glass",Basis(Vector3.RIGHT,PI/2),72)
		g.round_post(Vector3(x,1.387,1.28),.087,.038,ORANGE,"plain",Basis(Vector3.RIGHT,PI/2),63)

func _menu(p: Vector3, tile: int) -> void:
	g.push(p,.44)
	for j in [-1,1]:
		g.box(Vector3(.387*j,.55,0),Vector3(.074,1.19,.061),WOOD,"timber",Basis(Vector3.RIGHT,-.19),67)
		g.box(Vector3(.387*j,.55,-.23),Vector3(.074,1.19,.061),DARK_WOOD,"timber",Basis(Vector3.RIGHT,.19),67)
	g.box(Vector3(0,.61,.061),Vector3(.81,.97,.057),METAL,"plain",Basis(Vector3.RIGHT,-.19),73)
	g.face(Vector3(0,.91,.064),.76,.19,48 if tile==1 else 50,"sign",Basis(Vector3.RIGHT,-.19),69)
	for j in range(4):
		g.box(Vector3(-.03,.711-j*.117,.096+j*.023),Vector3(.31+j*.056,.023,.031),CREAM,"plain",Basis.IDENTITY,61)
	g.collider(Vector3(0,.52,0),Vector3(.82,1.04,.31))
	g.shade(Vector3.ZERO,1.32,.84,.57)
	g.pop()

func _table(p: Vector3, yaw: float) -> void:
	g.push(p,yaw)
	g.round_post(Vector3(0,.76,0),1.02,.086,WOOD,"timber")
	g.round_post(Vector3.UP*.398,.129,.797,METAL)
	g.round_post(Vector3.UP*.054,.58,.102,METAL)
	g.collider(Vector3.UP*.4,Vector3(.96,.8,.96))
	g.shade(Vector3.ZERO,2.31,2.31,.38)
	for side in [-1,1]:
		g.push(Vector3(.43*side,0,.84*side),(.48 if side==1 else PI+.3))
		for x in [-.22,.22]:
			g.rod(Vector3(x,0,-.19),Vector3(x,.491,.194),.046,METAL,"alloy",63)
			g.rod(Vector3(x,0,.19),Vector3(x,.948,.286),.046,METAL,"alloy",63)
		g.box(Vector3.UP*.466,Vector3(.53,.07,.489),TEAL,"timber")
		g.box(Vector3(0,.819,.253),Vector3(.55,.224,.064),TEAL,"timber",Basis(Vector3.RIGHT,.22))
		g.collider(Vector3.UP*.43,Vector3(.52,.86,.54))
		g.pop()
	g.round_post(Vector3(.22,.888,.106),.138,.175,CREAM,"plain",Basis.IDENTITY,62)
	g.pop()

func _lifeguard(z: int) -> void:
	g.push(Vector3(-110.32,-.23,z),PI/2)
	for x in [-1.69,1.69]:
		for depth in [-1.39,1.39]:
			g.solid(Vector3(x,1.93,depth),Vector3(.164,4.28,.164),CREAM,"timber")
		g.rod(Vector3(x,.01,-1.39),Vector3(x,1.97,1.39),.166,CREAM,"timber")
	g.solid(Vector3(0,1.96,0),Vector3(4.74,.17,3.91),WOOD,"deck")
	g.solid(Vector3(0,2.66,0),Vector3(3.36,1.21,2.84),CREAM,"timber")
	for i in 4:
		g.push(Vector3.ZERO,PI*.5*i)
		g.face(Vector3(0,3.61,1.44 if i%2==0 else 1.697),3.36 if i%2==0 else 2.74,.86,4,"window")
		g.pop()
	g.box(Vector3(0,4.19,0),Vector3(4.58,.225,3.94),RED,"timber")
	g.face(Vector3(0,2.71,1.446),3.23,.83,55,"sign")
	g.round_post(Vector3(1.15,5.32,0),.074,2.42,METAL)
	g._add("flag","plain",Vector3(1.15,6.17,.01),Vector3(.66,1.16,.52),RED,Basis(Vector3.BACK,PI/2),139)
	g.pop()

func _water_tower() -> void:
	# The disused municipal reservoir is visible over the market entrance.
	g.push(Vector3(-79.16,0,-55.5))
	var limestone := Color("d5bc98")
	var tiles := Color("467477")
	for i in 6:
		var b := Basis(Vector3.UP,i*PI/3)
		g.push(b.z*2.11,i*PI/3)
		g.solid(Vector3.UP*6.02,Vector3(.53,12.04,.61),limestone,"stone")
		g.solid(Vector3.UP*.53,Vector3(.81,1.06,.84),Color("bca77c"),"stone")
		g.shade(Vector3.ZERO,1.68,1.68)
		g.pop()
		var n := Basis(Vector3.UP,(i+1)*PI/3)
		for y in [4.2,8.4]:
			g.rod(b.z*2.11+Vector3.UP*y,n.z*2.11+Vector3.UP*y,.51,limestone,"stone")
	g.round_post(Vector3.UP*6,.326,12,METAL)
	for y in [1.49,4.41,8.27]:
		g.round_post(Vector3.UP*y,.58,.18,Color("8d5244"))
	g.round_post(Vector3.UP*11.94,5.41,.84,limestone,"stone")
	g.round_post(Vector3.UP*14.85,6.12,5.22,limestone,"plaster")
	for y in [12.42,17.26]:
		g.round_post(Vector3.UP*y,6.26,.65,tiles,"stone")
		g.round_post(Vector3.UP*(y+.25),6.48,.13,CREAM,"cement")
	g.round_post(Vector3.UP*17.71,6.62,.37,limestone,"cement")
	g.round_post(Vector3.UP*18.07,4.76,.48,tiles,"stone")
	g.round_post(Vector3.UP*19.81,.092,3.44,METAL)
	g.ball(Vector3.UP*21.58,Vector3.ONE*.25,GOLD,"glow")
	for i in 4:
		g.push(Vector3.UP*14.84,i*PI/2)
		var center := Vector3.BACK*3.12
		g.round_post(center,3.04,.344,METAL,"alloy",Basis(Vector3.RIGHT,PI/2))
		g.round_post(center+Vector3.BACK*.184,2.72,.089,CREAM,"plaster",Basis(Vector3.RIGHT,PI/2))
		for k in 12:
			var turn := Basis(Vector3.BACK,k*PI/6)
			g.box(center+Vector3.BACK*.264+turn.y*1.16,Vector3(.097,.241,.088),METAL,"alloy",turn)
		for h in [3.45,2.41]:
			var turn := Basis(Vector3.BACK,h)
			var hand := .74 if h>3 else 1.01
			g.box(center+Vector3.BACK*.328+turn.y*(hand/2),Vector3(.116,hand,.115),METAL,"alloy",turn)
		g.pop()
	g.pop()

func _surf() -> void:
	for j in range(-2,3):
		var p := Vector3(.811*j,1.23,2.15)
		var lean := Basis(Vector3.RIGHT,-.172)*Basis(Vector3.BACK,j*.06)
		g._add("ball","plain",p,Vector3(.637,2.46,.139),[CREAM,TEAL,RED,GOLD,Color("72b8cd")][j+2],lean,79)
		g.box(p+lean.z*.068,Vector3(.041,1.30,.019),DARK_WOOD,"timber",lean,64)
		for i in [-1,1]:
			g.box(p+lean.z*.071+lean.y*i*.53,Vector3(.489,.117,.013),METAL,"plain",lean,65)
	g.collider(Vector3(0,1.06,2.15),Vector3(4.02,2.12,.37))
