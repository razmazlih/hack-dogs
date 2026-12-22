extends Node3D
## Coastal passenger launch. Local +X is the bow, +Z starboard.
## Independent of the close-in story ferry's berth and excursion route.
const Hull = preload("res://coast/marine_mesh.gd")
const WAKE := preload("res://coast/ferry_wake.gdshader")
const IVORY := Color("f6f3e7")
const STEEL := Color("c7cecd")
const SKY := Color("29b9c7")
const BLUE := Color("005197")
const NAVY := Color("102e44")
const RUBBER := Color("161e24")
const GLASS := Color("274758")
const RESCUE := Color("fc4c19")
const WARM := Color("ffcb8a")
const DECK := Color("aa8d6f")
# Harmonics in XZ. Ease into both turns without laying a straight wake
# across the harbour. Shader reuses these coefficients at earlier phases.
const CENTRE := Vector3(-226.,-.62,-4.)
const FIRST := Vector4(46.,0.,-30.,120.)
const THIRD := Vector4(-4.14,0.,-1.32,5.28)
const RATE := .054
var _launch: MeshInstance3D
var _foam := ShaderMaterial.new()
var _m: Hull

func build(marine: ShaderMaterial) -> void:
	name = "BayLaunch"
	_m = Hull.new()
	_hull()
	_saloon()
	_sundeck()
	_bridge()
	_launch = _m.instance(self,"PassengerDecks",marine,true)
	_m = null
	_foam.shader = WAKE
	_foam.set_shader_parameter("first",FIRST)
	_foam.set_shader_parameter("third",THIRD)
	_foam.set_shader_parameter("grain",marine.get_shader_parameter("salt"))
	_foam.set_shader_parameter("rate",RATE)
	_wash()
	tick(0.)

func tick(elapsed: float) -> void:
	var t := fposmod(elapsed*RATE-.28,TAU)
	var xz := Vector2(FIRST.x,FIRST.y)*cos(t)+Vector2(FIRST.z,FIRST.w)*sin(t)
	xz += Vector2(THIRD.x,THIRD.y)*cos(3*t)+Vector2(THIRD.z,THIRD.w)*sin(3*t)
	var velocity := Vector2(FIRST.z,FIRST.w)*cos(t)-Vector2(FIRST.x,FIRST.y)*sin(t)
	velocity += 3.*(Vector2(THIRD.z,THIRD.w)*cos(3*t)-Vector2(THIRD.x,THIRD.y)*sin(3*t))
	position = CENTRE+Vector3(xz.x,0,xz.y)
	var forward := Vector3(velocity.x,0,velocity.y).normalized()
	var speed := velocity.length()*RATE
	var roll := .018*sin(1.72*elapsed)+.01*cos(.83*elapsed)-.029*(1.-smoothstep(2.8,5.7,speed))
	var trim := .0095*cos(1.53*elapsed)+.005*sin(2.28*elapsed)+.012*smoothstep(2.,7.6,speed)
	_launch.basis = Basis(forward,Vector3.UP,forward.cross(Vector3.UP))*Basis(Vector3.RIGHT,roll)*Basis(Vector3.BACK,trim)
	_launch.position.y = .057*sin(1.21*elapsed)+.028*cos(1.81*elapsed)
	_foam.set_shader_parameter("phase",t)

# Each transverse station gives longitudinal position, sheer, half-beam.
func _hull() -> void:
	var frames := [
		Vector3(-9,1.34,2.51),Vector3(-7.5,1.37,2.81),Vector3(-5.9,1.37,2.9),
		Vector3(3.9,1.37,2.9),Vector3(5.7,1.39,2.74),Vector3(7.,1.51,2.32),
		Vector3(8.2,1.68,1.59),Vector3(9.15,1.82,.71),Vector3(9.67,1.91,.056)]
	for side: int in [-1,1]:
		var last: Array[Vector3]
		for i in frames.size():
			var a: Vector3 = frames[i]*Vector3(1.,1.,side)
			var rake := smoothstep(4.7,9.7,a.x)
			var b := a-Vector3.UP*.29
			var c := Vector3(a.x-.47*rake,.45,a.z*.947)
			var d := Vector3(a.x-.64*rake,.29,a.z*.918)
			var e := Vector3(a.x-.82*rake,-.16,a.z*.842)
			var f := Vector3(a.x-1.4*rake,-.89,a.z*.593)
			var station: Array[Vector3] = [a,b,c,d,e,f]
			if i>0:
				for j in 5:
					_m.quad(last[j],station[j],station[j+1],last[j+1],[IVORY,BLUE,SKY,NAVY,Color("70322c")][j])
				var prev := last[0]
				_m.quad(prev,a,Vector3(a.x,a.y,0),Vector3(prev.x,prev.y,0),DECK)
				_m.spar(last[1],b,.137,RUBBER)
				_rail(prev,a,.93)
			if i==0 or i==frames.size()-1:
				for j in 5:
					_m.quad(station[j],station[j+1],station[j+1]*Vector3(1,1,0),station[j]*Vector3(1,1,0),[IVORY,BLUE,SKY,NAVY,RUBBER][j])
			last = station
		for x: float in [-7.89,-5.94,-3.89,2.89,4.95]:
			_m.spar(Vector3(x,1.81,side*2.85),Vector3(x,.88,side*2.93),.037,DECK)
			_m.spar(Vector3(x,1.05,side*2.93),Vector3(x,.49,side*2.91),.207,RUBBER)
		for x: float in [6.32,7.05]:
			_m.box(Vector3(x,1.69,side*1.41),Vector3(.19,.41,.19),STEEL)
			_m.box(Vector3(x,1.90,side*1.41),Vector3(.36,.086,.24),RUBBER)
		_m.box(Vector3(-8.68,2.26,2.45*side),Vector3(.21,.142,.137),WARM,Hull.LIGHT)
	_rail(Vector3(-9.,1.34,-2.51),Vector3(-9.,1.34,2.51),.93,true)
	_m.box(Vector3(-9.20,.386,0),Vector3(.54,.129,4.33),IVORY)
	# Port and starboard deck lockers and the bow anchor roller.
	for side: int in [-1,1]:
		_m.box(Vector3(-8.412,1.697,side*1.211),Vector3(.681,.644,1.64),IVORY)
		_m.box(Vector3(-8.412,2.061,side*1.211),Vector3(.728,.104,1.67),BLUE)
		_m.box(Vector3(-8.771,1.897,side*1.211),Vector3(.044,.137,.16),STEEL)
		_m.spar(Vector3(7.67,1.63,side*.218),Vector3(9.81,1.99,side*.083),.167,STEEL)
	_m.box(Vector3(7.676,1.761,0),Vector3(.561,.32,.665),NAVY)
	_m.spar(Vector3(7.676,1.863,-.46),Vector3(7.676,1.863,.46),.221,STEEL)

func _rail(a: Vector3, b: Vector3, height: float, first_post := false) -> void:
	var count := ceili(a.distance_to(b)/1.45)
	for i in range(0 if first_post else 1,count+1):
		var base := a.lerp(b,float(i)/count)
		_m.spar(base,base+Vector3.UP*height,.055,STEEL)
	for scale_y: float in [.47,1.]:
		var u := Vector3.UP*height*scale_y
		_m.spar(a+u,b+u,.068 if scale_y==1. else .036,IVORY)

func _ring(p: Vector3) -> void:
	for i in 16:
		var a := Vector3(cos(i*TAU/16.),sin(i*TAU/16.),0)
		var b := Vector3(cos((i+1)*TAU/16.),sin((i+1)*TAU/16.),0)
		_m.spar(p+a*.348,p+b*.348,.139,IVORY if i%4==0 else RESCUE)

func _saloon() -> void:
	# Open aft vestibule, passenger windows under a dark continuous brow.
	_m.box(Vector3(.06,1.738,0),Vector3(11.09,.747,4.82),IVORY)
	_m.box(Vector3(.06,2.748,0),Vector3(11.07,1.284,4.79),GLASS,Hull.GLASS)
	_m.box(Vector3(.06,3.465,0),Vector3(11.08,.185,4.86),NAVY)
	# Leave an open stairwell between the aft rail and saloon.
	for layer in 2:
		var y := 3.626 if layer==0 else 3.761
		var height := .195 if layer==0 else .085
		var tint := IVORY if layer==0 else SKY
		_m.box(Vector3(.102, y,0),Vector3(11.56,height,5.45),tint)
		_m.box(Vector3(-7.275,y,0),Vector3(.17,height,5.45),tint)
		_m.box(Vector3(-6.434,y,-2.123),Vector3(1.512,height,1.204),tint)
		_m.box(Vector3(-6.434,y,2.228),Vector3(1.512,height,.994),tint)
	for side: int in [-1,1]:
		for j in 9:
			var x := -5.43+j*1.37
			_m.spar(Vector3(x,2.10,side*2.40),Vector3(x-.121,3.4,side*2.40),.086,NAVY)
			if j in [0,8]:
				_m.box(Vector3(x,2.79,side*2.419),Vector3(.215,1.47,.12),IVORY)
		_m.box(Vector3(.07,2.08,side*2.412),Vector3(11.09,.086,.079),NAVY)
		_m.box(Vector3(.07,3.064,side*2.411),Vector3(11.07,.036,.067),STEEL)
		_m.box(Vector3(.05,1.67,side*2.416),Vector3(11.08,.237,.041),SKY)
		for j in 3:
			_m.spar(Vector3(-4.94+j*.44,1.4,side*2.472),Vector3(-4.06+j*.44,3.53,side*2.472),.269,BLUE if j!=1 else SKY)
		_m.spar(Vector3(-7.84,1.39,side*2.52),Vector3(-7.21,3.64,side*2.52),.167,IVORY)
		_ring(Vector3(-6.86,1.9,side*2.965))
		_ring(Vector3(4.31,1.92,side*3.004))
		_m.box(Vector3(-6.2,3.521,side*1.59),Vector3(1.21,.064,.21),WARM,Hull.LIGHT)
	for x: float in [-5.48,5.61]:
		for j in range(-2,3):
			_m.box(Vector3(x,2.76,j*1.166),Vector3(.105,1.32,.092),IVORY)
	# Boarding stairs run abeam, just abaft the deckhouse.
	for i in 12:
		_m.box(Vector3(-6.48,1.526+i*.201,-1.61+i*.286),Vector3(1.295,.118,.311),STEEL)
	for x: float in [-7.138,-5.828]:
		var base := Vector3(x,1.365,-1.756)
		var top := Vector3(x,3.732,1.70)
		_m.spar(base,top,.155,NAVY)
		_m.spar(base+Vector3.UP*.94,top+Vector3.UP*.94,.082,IVORY)
		for j in 4:
			var p := base.lerp(top,j/3.)
			_m.spar(p,p+Vector3.UP*.94,.054,STEEL)

func _sundeck() -> void:
	for side: int in [-1,1]:
		_rail(Vector3(-7.32,3.77,side*2.64),Vector3(2.4,3.77,side*2.64),1.)
		for i in 6:
			var x := -4.995+i*.986
			_m.box(Vector3(x,4.14,side*1.173),Vector3(.519,.143,1.58),SKY)
			for seat in 3:
				var z := side*(.65+seat*.531)
				_m.box(Vector3(x-.292,4.436,z),Vector3(.118,.654,.484),BLUE if (i+seat)%4 else SKY,Hull.PLATE,Basis(Vector3.BACK,.174))
			_m.box(Vector3(x,3.92,side*1.173),Vector3(.137,.286,1.27),STEEL)
		for x: float in [-5.131,-2.34,.665]:
			_m.spar(Vector3(x,3.775,2.26*side),Vector3(x+.306,5.827,2.26*side),.074,STEEL)
			_m.spar(Vector3(x+.306,5.827,2.26*side),Vector3(x+.306,6.103,0),.065,IVORY)
		# The awning is taut at each bow, slack between them.
		for j in 12:
			var x := -5.32+j*.55
			var a := Vector3(x,5.93-.123*sin(PI*j/12.),2.46*side)
			var b := Vector3(x+.55,5.93-.123*sin(PI*(j+1)/12.),2.46*side)
			_m.quad(a,b,Vector3(b.x,b.y+.285,0),Vector3(x,a.y+.285,0),SKY,Hull.SAIL)
			_m.quad(a,b,b-Vector3.UP*.125,a-Vector3.UP*.125,BLUE,Hull.SAIL)
		_m.box(Vector3(-2.1,5.846,side*1.57),Vector3(5.6,.064,.094),WARM,Hull.LIGHT)
	_rail(Vector3(-7.32,3.77,-2.64),Vector3(-7.32,3.77,2.64),1.,true)
	_ensign()

func _ensign() -> void:
	var root := Vector3(-7.23,3.767,0)
	_m.spar(root,root+Vector3(-.46,2.644,0),.068,STEEL)
	# Folded blue and white ensign pulling aft in the slipstream.
	var bands: Array[float] = [0.,.104,.247,.753,.896,1.]
	var p := root+Vector3(-.425,2.532,0)
	for i in 4:
		var a := p+Vector3(-.418*i,-.058*i,sin(i*1.9)*.136)
		var b := p+Vector3(-.418*(i+1),-.058*(i+1),sin((i+1)*1.9)*.136)
		for j in 5:
			var h0 := Vector3.DOWN*bands[j]
			var h1 := Vector3.DOWN*bands[j+1]
			_m.quad(a+h0,b+h0,b+h1,a+h1,BLUE if j%2 else IVORY,Hull.SAIL)
	for side: int in [-1,1]:
		var centre := p+Vector3(-.836,-.616,-.083+side*.074)
		for j in 6:
			var a := Vector3.UP.rotated(Vector3.BACK,j*PI/3.)
			var b := Vector3.UP.rotated(Vector3.BACK,(j+2)*PI/3.)
			_m.spar(centre+a*.211,centre+b*.211,.042,BLUE)

func _bridge() -> void:
	_m.box(Vector3(3.674,4.23,0),Vector3(3.66,.93,4.632),IVORY)
	_m.box(Vector3(3.674,4.255,0),Vector3(3.717,.311,4.68),BLUE)
	_m.box(Vector3(3.812,5.992,0),Vector3(4.39,.194,5.126),IVORY)
	_m.box(Vector3(3.812,6.134,0),Vector3(4.427,.105,5.168),BLUE)
	# Reverse-raked forward windshield.
	for side: int in [-1,1]:
		var z := side*2.304
		_m.quad(Vector3(1.85,4.67,z),Vector3(5.484,4.67,z),Vector3(5.83,5.922,z),Vector3(1.85,5.922,z),GLASS,Hull.GLASS)
		for j in 3:
			_m.spar(Vector3(1.85+j*1.216,4.65,z),Vector3(1.85+j*1.216,5.911,z),.097,NAVY)
		_m.box(Vector3(4.93,6.274,side*2.443),Vector3(.292,.197,.217),Color("31ff8b") if side>0 else Color("ff3425"),Hull.LIGHT)
		_m.spar(Vector3(5.51,4.648,z),Vector3(5.858,5.921,z),.133,IVORY)
		for i in 5:
			_m.box(Vector3(1.415,4.872+i*.117,side*2.218),Vector3(.51,.065,.038),NAVY)
		_m.spar(Vector3(2.88,6.14,side*1.19),Vector3(2.98,7.78,0),.106,STEEL)
		_m.spar(Vector3(2.03,6.112,side*1.63),Vector3(2.02,7.784,side*1.64),.043,NAVY)
		_m.box(Vector3(1.415,4.728,side*1.84),Vector3(.628,1.836,.736),IVORY)
		_m.box(Vector3(1.415,5.645,side*1.84),Vector3(.665,.329,.751),NAVY)
	_m.quad(Vector3(5.484,4.67,-2.304),Vector3(5.484,4.67,2.304),Vector3(5.83,5.922,2.304),Vector3(5.83,5.922,-2.304),GLASS,Hull.GLASS)
	_m.box(Vector3(1.85,5.284,0),Vector3(.106,1.252,4.612),IVORY)
	for j in range(-2,3):
		_m.spar(Vector3(5.484,4.67,j*1.15),Vector3(5.83,5.923,j*1.15),.098,NAVY)
	for j in 4:
		var z := -1.72+j*1.15
		_m.spar(Vector3(5.87,5.896,z),Vector3(5.676,5.081,z-.246),.034,RUBBER)
		_m.spar(Vector3(5.634,4.911,z-.314),Vector3(5.805,5.488,z-.113),.049,RUBBER)
	_m.spar(Vector3(2.98,6.14,0),Vector3(2.98,8.475,0),.123,STEEL)
	_m.box(Vector3(3.20,7.04,0),Vector3(.97,.129,2.12),IVORY)
	_m.box(Vector3(3.39,7.26,0),Vector3(.473,.269,.472),STEEL)
	_m.box(Vector3(3.39,7.484,0),Vector3(.26,.182,1.79),IVORY)
	_m.box(Vector3(2.98,8.509,0),Vector3.ONE*.185,IVORY,Hull.LIGHT)

func _wash() -> void:
	# UV.x crosses the wake. Negative UV.y follows the hull in metres,
	# positive values follow the transom's previous positions in seconds.
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns := 25
	for row in 86:
		var age := (row-30)*.61 if row<30 else (row-30)*.16
		for j in columns:
			var across := float(j)/(columns-1)*2.-1.
			sheet.set_uv(Vector2(across,age))
			sheet.add_vertex(Vector3(-age,0,across))
			if row==0 or j==0: continue
			var k := row*columns+j
			for index: int in [k-columns-1,k-1,k,k,k-columns,k-columns-1]:
				sheet.add_index(index)
	# A scattering of droplets uses the same material and draw call.
	var seed_rng := RandomNumberGenerator.new()
	seed_rng.seed = 3591
	for i in 152:
		var key := Vector2(seed_rng.randf_range(.01,1.)*(1 if i%2 else -1),seed_rng.randf())
		for corner in 3:
			sheet.set_uv(key)
			sheet.add_vertex(Vector3(corner,1,0))
			sheet.add_index(86*columns+i*3+corner)
	var crest := MeshInstance3D.new()
	crest.name = "PropellerWash"
	crest.mesh = sheet.commit()
	crest.custom_aabb = AABB(Vector3(-79,-1,-79),Vector3(158,3,158))
	crest.material_override = _foam
	crest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(crest)
