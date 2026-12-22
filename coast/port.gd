extends RefCounted
## Inaccessible coast across the bay. A working container port to the north
## and a smaller stone mole to the south leave a clear channel for the ferry.
const Hull = preload("res://coast/marine_mesh.gd")
const SUNBLEACHED := Color("d9cfc2")
const HULL := Color("192637")
const OXIDE := Color("8d4436")
const RED := Color("b64933")
const GOLD := Color("ffb969")
const GLASS := Color("2d465b")
const STEEL := Color("716e67")
const ROCK := Color("79695b")
const CARGO := [Color("823624"),Color("b8523a"),Color("365a68"),Color("275a58"),Color("afa990"),Color("ad702e"),Color("3d4957")]
var m: Hull
var rng := RandomNumberGenerator.new()

func build(parent: Node3D, material: ShaderMaterial, distant: ShaderMaterial) -> void:
	rng.seed = 150517
	m = Hull.new()
	_headland(697.,381.,47.)
	_headland(538.,245.,21.)
	m.instance(parent,"Headlands",distant)
	m = Hull.new()
	var heading := Basis(Vector3.UP,-1.496)
	m.frame = Transform3D(heading,Vector3(-352,0,-145))
	m.box(Vector3(0,-1,24),Vector3(251,5.8,53),ROCK,Hull.ROCK)
	m.box(Vector3(0,1.76,-2.52),Vector3(251,.48,1.49),SUNBLEACHED)
	for j in 38:
		var x := -119.+6.3*j
		var decks := rng.randi_range(1,5)
		for level in decks:
			_container(Vector3(x,3.25+level*2.64,22.),false)
		if j%3==1:
			_pole(Vector3(x,1.99,16.),16.)
	for j in 6:
		var gap := -100.+j*37.
		for s: int in [-1,1]:
			var p := Vector3(gap,2.,42.+s*9.7)
			m.box(p+Vector3.UP*4.05,Vector3(33.8,8.10,19.4),STEEL)
			m.box(p+Vector3.UP*8.51,Vector3(34.,.47,20.),SUNBLEACHED,Hull.PLATE,Basis(Vector3.RIGHT,.092*s))
		_crane(gap,rng.randf_range(.86,1.14), j in [1,4])
	_freighter()
	m.instance(parent,"ContainerTerminal",material)
	m = Hull.new()
	m.frame = Transform3D(Basis(Vector3.UP,-.24),Vector3(-192,0,173))
	_mole()
	_lantern(Vector3(-46.,1.52,0))
	m.instance(parent,"Breakwater",material)

func _headland(radius: float, centre: float, elevation: float) -> void:
	var ridge := FastNoiseLite.new()
	ridge.seed = int(centre)
	ridge.frequency = .0077
	ridge.fractal_octaves = 6
	var strips := 590
	for layer in 4:
		var r := radius - layer*21.0
		var old_a: Vector3
		var old_b: Vector3
		for i in range(strips+1):
			var t := float(i)/strips
			var angle := lerpf(-.94,1.42,t)
			var dir := Vector3(-cos(angle),0,sin(angle))
			var p := dir*r + Vector3(0,0,centre)
			var n := ridge.get_noise_2d(p.x,p.z)
			var w := (n*.675+.77)*pow(maxf(0.,sin(t*PI)),1.23)
			var a := p + Vector3.UP*(w*elevation*(1.-.194*layer)-1.9)
			var b := p-Vector3.UP*8-dir*32.
			if i:
				var rock := Color("6e6970").lerp(Color("333b43"),.235*layer)
				m.quad(old_b,old_a,a,b,rock,Hull.ROCK)
				if layer==3 and rng.randf()<.093 and w>.29:
					var height := rng.randf_range(2.73,5.96)
					m.box(p-dir*31.+Vector3.UP*(height*.5),Vector3(rng.randf_range(5.,13.),height,6.),SUNBLEACHED)
			old_a = a
			old_b = b

	# Terraces follow the nearer ridgeline, between the two industrial piers.
	# Keep their randomness separate from the container terminal's layout.
	if radius<600.:
		_hillside(ridge,radius-63.,centre,elevation)

func _hillside(ridge: FastNoiseLite, radius: float, centre: float, elevation: float) -> void:
	var local:=RandomNumberGenerator.new()
	local.seed=747
	for mid: float in [-.81,-.59,-.349,-.192,.146,.49]:
		var length:=local.randf_range(.028,.073)
		for i in 14:
			var angle:=mid+local.randf_range(-length,length)
			var dir:=Vector3(-cos(angle),0.,sin(angle))
			var p:=dir*radius+Vector3(0,0,centre)
			var t:=inverse_lerp(-.94,1.42,angle)
			var w:=(ridge.get_noise_2d(p.x,p.z)*.675+.77)*pow(maxf(0.,sin(t*PI)),1.23)
			var rise:=maxf(.2,w*elevation*.418-1.9)
			var back:=local.randf_range(.14,.98)
			var top:=p-dir*back*30.+Vector3.UP*(rise*(1.-back))
			var floor_height:=local.randi_range(1,3)*2.96
			var turn:=Basis(Vector3.UP,angle+local.randf_range(-.17,.17))
			var width:=local.randf_range(5.4,9.5)
			var wall:=Color("b8987d").lerp(SUNBLEACHED,local.randf())
			var block:=top+Vector3.UP*floor_height
			m.box(block-Vector3.UP*(block.y*.5+.5),Vector3(6.,block.y+1.,width),wall,Hull.PLATE,turn)
			if i%3==0:
				m.box(block+Vector3.UP*.73,Vector3(2.71,1.48,2.99),wall,Hull.PLATE,turn)
			for j in local.randi_range(1,3):
				var trunk:=top+turn.z*(width*.5+local.randf_range(1.,3.7))+turn.x*1.1
				var tip:=trunk+Vector3.UP*local.randf_range(4.3,10.1)
				var spread:=turn.z*local.randf_range(.577,1.71)
				var skirt:=trunk.lerp(tip,.273)
				m.tri(skirt-spread,tip,skirt+spread,Color("324d39"),.38)
				m.tri(skirt+spread,trunk,skirt-spread,Color("324d39"),.38)

func _pole(p: Vector3, height: float) -> void:
	m.spar(p,p+Vector3.UP*height,.19,STEEL)
	m.box(p+Vector3.UP*height,Vector3(2.11,.473,.526),GOLD,Hull.LIGHT)

func _container(p: Vector3, seam: bool) -> void:
	var color: Color = CARGO[rng.randi()%CARGO.size()]
	m.box(p,Vector3(6.09,2.56,2.41),color)
	if seam:
		m.box(p+Vector3(-2.81,0,-1.216),Vector3(.105,2.53,.09),color.darkened(.36))
		m.box(p+Vector3(.08,.89,-1.223),Vector3(4.86,.084,.09),color.lightened(.16))
		if rng.randf()<.28: m.box(p+Vector3(-1.237,.26,-1.219),Vector3(1.72,.34,.056),SUNBLEACHED)

func _crane(x: float, scale: float, resting: bool) -> void:
	var saved := m.frame
	m.frame = saved * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale),Vector3(x,2.,.6))
	for s: int in [-1,1]:
		var xx := s*6.3
		m.spar(Vector3(xx,0,0),Vector3(s*2.5,20.,1.),1.26,RED)
		m.spar(Vector3(xx,0,12),Vector3(s*2.5,20.,11),1.,RED)
		m.spar(Vector3(xx,8.,0),Vector3(xx,8.,12.),.64,RED)
		m.spar(Vector3(s*2.3,19.83,1.),Vector3(s*2.3,32.,1.),.813,RED)
		m.spar(Vector3(s*2.3,32.,1.),Vector3(s*2.3,20.,11.),.57,RED)
		m.spar(Vector3(s*2.3,32.,1.),Vector3(s*2.3,21.,19.),.122,HULL)
		var luff := .924 if resting else .0
		var hinge := Vector3(s*1.98,20.15,.1)
		var tip := hinge+Vector3(0,sin(luff)*38,-cos(luff)*38)
		m.spar(hinge,tip,.64,RED)
		m.spar(hinge+Vector3.UP*1.3,tip+Vector3.UP*1.3,.42,RED)
		for k in 12:
			var a := hinge.lerp(tip,k/12.)
			var b := hinge.lerp(tip,(k+1)/12.)
			m.spar(a+Vector3.UP*(1.28 if k%2 else 0.),b+Vector3.UP*(0. if k%2 else 1.28),.18,RED)
		m.spar(Vector3(s*2.3,32.,1.),tip,.102,HULL)
		m.spar(Vector3(s*2.3,32.,1.),hinge.lerp(tip,.56),.111,HULL)
		m.box(tip,Vector3(.32,.32,.32),Color("fb4f33"),Hull.LIGHT)
	m.box(Vector3(0,20.,9.),Vector3(5.6,1.76,22.),RED)
	m.box(Vector3(0,22.7,14.),Vector3(6.6,3.5,9.1),SUNBLEACHED)
	m.box(Vector3(0,32.,1.),Vector3(5.5,.67,.85),RED)
	m.box(Vector3(0,32.47,1.),Vector3(.45,.37,.44),Color("ff4e31"),Hull.LIGHT)
	if not resting:
		var z := rng.randf_range(-25.,-9.)
		for side in [-1,1]:
			m.spar(Vector3(side*1.8,20.,z),Vector3(side*1.8,16.1,z),.092,HULL)
		m.box(Vector3(0,15.7,z),Vector3(5.41,.973,1.5),Color("b58434"))
	m.frame = saved

func _freighter() -> void:
	# Container feeder at berth. Main deck, flared bow, seven bays and bridge.
	var saved := m.frame
	m.frame = saved * Transform3D(Basis.IDENTITY,Vector3(16,0,-15.))
	m.box(Vector3(-5,1.68,0),Vector3(88,6.18,19.),HULL)
	m.box(Vector3(-5,.019,0),Vector3(88.2,1.5,19.13),OXIDE)
	for s: int in [-1,1]:
		m.quad(Vector3(39,-.44,9.5*s),Vector3(39,4.763,9.5*s),Vector3(59,6.27,.12*s),Vector3(50.,-.57,.16*s),HULL)
		m.quad(Vector3(39,-.54,9.54*s),Vector3(39,.77,9.54*s),Vector3(51.84,.87,.12*s),Vector3(50.,-.57,.16*s),OXIDE)
		m.tri(Vector3(39,4.762,9.5*s),Vector3(59,6.27,.12*s),Vector3(39,4.76,0),STEEL)
		m.box(Vector3(-5,4.917,s*9.365),Vector3(88.,.38,.31),SUNBLEACHED)
		m.spar(Vector3(39.,4.966,9.42*s),Vector3(59.,6.316,s*.126),.31,SUNBLEACHED)
	for j in 11:
		for z in 5:
			for level in rng.randi_range(2,4):
				_container(Vector3(-26.+j*6.267,6.13+level*2.63,-6.41+z*3.22),z==0)
	m.box(Vector3(-37.,10.,0),Vector3(10.,11.43,13.6),SUNBLEACHED)
	m.box(Vector3(-36.,16.,0),Vector3(7.3,2.56,18.7),SUNBLEACHED)
	m.box(Vector3(-36.,16.41,0),Vector3(7.4,.97,18.73),GLASS,Hull.GLASS)
	m.box(Vector3(-36.,17.424,0),Vector3(7.7,.269,19.45),HULL)
	m.box(Vector3(-43.,12.,0),Vector3(3.77,10.,4.31),OXIDE)
	m.box(Vector3(-43.,16.754,0),Vector3(3.99,1.07,4.37),HULL)
	for h in 3:
		for j in 5:
			m.box(Vector3(-40.+1.53*j,7.58+2.31*h,-6.81),Vector3(.61,.748,.139),GLASS,Hull.GLASS)
	_pole(Vector3(-35.,17.551,0),4.)
	_pole(Vector3(52.,5.53,0),6.1)
	m.frame=saved

func _mole() -> void:
	m.box(Vector3(29.,-.61,0),Vector3(159.,3.21,6.),ROCK,Hull.ROCK)
	for i in 167:
		var at := Vector3(-50.+i*.96,rng.randf_range(.0,.43),rng.randf_range(-3.,-1.11))
		var turn := Basis(Vector3.UP,rng.randf_range(-PI,PI))*Basis(Vector3.RIGHT,rng.randf_range(-1.,1.))
		m.box(at,Vector3(2.88,2.4,2.04),ROCK*rng.randf_range(.48,1.02),Hull.ROCK,turn)

func _lantern(p: Vector3) -> void:
	for n in 4:
		m.box(p+Vector3.UP*(.88+1.62*n),Vector3.ONE*1.92,RED if n%2==1 else SUNBLEACHED)
	m.box(p+Vector3.UP*6.91,Vector3(2.97,.28,2.97),HULL)
	m.box(p+Vector3.UP*7.755,Vector3(1.516,1.54,1.516),GOLD,Hull.LIGHT)
	m.box(p+Vector3.UP*8.61,Vector3(1.974,.23,1.975),HULL)
	m.spar(p+Vector3.UP*8.61,p+Vector3.UP*10.18,.071,HULL)
	m.box(p+Vector3.UP*10.18,Vector3.ONE*.307,RED,Hull.LIGHT)
