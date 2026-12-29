extends RefCounted
## Both ridges, the hillside neighbourhoods and their sea wall share one
## surface. No extra shadow maps or individual nodes at the far shore.
const Hull = preload("res://coast/marine_mesh.gd")
const SUNBLEACHED := Color("d9cfc2")
const OXIDE := Color("8d4436")
const RED := Color("b64933")
const GLASS := Color("2d465b")
const ROCK := Color("79695b")
# The headland mesh is a single unlit pass, with separate weathered finishes
# for windows, red tile, rooftop hardware and the two tree silhouettes.
const TILE := .62
const EAVE := .8
const CANOPY := .46
const QUAY := .27
const LAMP := .54
var m := Hull.new()
var rng: RandomNumberGenerator

func build(parent: Node3D, material: ShaderMaterial, layout: RandomNumberGenerator) -> void:
	rng = layout
	_headland(697.,381.,47.)
	_headland(538.,245.,21.)
	m.instance(parent,"Headlands",material)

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
		_seawall(radius-63.,centre)
		_hillside(ridge,radius-63.,centre,elevation)

func _wall_point(radius: float, centre: float, angle: float) -> Vector3:
	var d := radius-40.-cos(angle*37.)*2.14-sin(angle*19.)*1.81
	return Vector3(-cos(angle)*d,.982+sin(angle*25.)*.103,centre+sin(angle)*d)

func _seawall(radius: float, centre: float) -> void:
	# A continuous apron meets the water in front of the lowest houses.
	# The top is visible from the drone, the rim from the promenade.
	var prev := _wall_point(radius,centre,-.942)
	var inside := prev+Vector3(-cos(-.942),0,sin(-.942))*43.
	for i in range(1,145):
		var angle := lerpf(-.942,1.423,i/144.)
		var p := _wall_point(radius,centre,angle)
		var bank := p+Vector3(-cos(angle),0,sin(angle))*43.
		m.quad(prev,p,p-Vector3.UP*3.,prev-Vector3.UP*3.,ROCK,QUAY)
		m.quad(prev,inside,bank,p,ROCK,QUAY)
		prev=p
		inside=bank

func _hillside(ridge: FastNoiseLite, radius: float, centre: float, elevation: float) -> void:
	var local:=RandomNumberGenerator.new()
	local.seed=747
	for mid: float in [-.81,-.59,-.349,-.192,.146,.49]:
		var length:=local.randf_range(.028,.073)
		for index in range(-2,3):
			var angle := mid+index*length*.53
			var base := _wall_point(radius,centre,angle)
			var x := Vector3(sin(angle),0,cos(angle))
			var bulb := base+Vector3.UP*3.94
			m.quad(base-x*.085,base+x*.085,bulb+x*.07,bulb-x*.07,ROCK,QUAY)
			m.quad(bulb-x*.39,bulb+x*.39,bulb+x*.39+Vector3.UP*.43,bulb-x*.39+Vector3.UP*.43,RED,LAMP)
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
			if i%4==1 or i%7==2:
				_hip_roof(block,turn,width)
			elif i%3==0:
				m.box(block+Vector3.UP*.73,Vector3(2.71,1.48,2.99),wall,Hull.PLATE,turn)
				# A solar collector and the horizontal hot-water tank above it.
				m.box(block+turn*Vector3(1.88,.66,0),Vector3(1.54,.16,2.38),GLASS,EAVE,
					turn*Basis(Vector3.BACK,-.55))
				m.box(block+turn*Vector3(1.44,1.34,0),Vector3(.67,.68,2.47),SUNBLEACHED,EAVE,turn)
			else:
				m.box(block+Vector3.UP*.12,Vector3(6.41,.26,width+.48),SUNBLEACHED,EAVE,turn)
			if floor_height>5. and i%3!=0:
				m.box(block+turn*Vector3(3.48,-2.78,.33),Vector3(1.08,.34,width*.72),SUNBLEACHED,EAVE,turn)
				m.box(block+turn*Vector3(3.46,-.54,.33),Vector3(1.11,.24,width*.76),OXIDE,TILE,turn)
			for j in local.randi_range(1,3):
				var trunk:=top+turn.z*(width*.5+local.randf_range(1.,3.7))+turn.x*1.1
				var tip:=trunk+Vector3.UP*local.randf_range(4.3,10.1)
				var spread:=turn.z*local.randf_range(.577,1.71)
				var skirt:=trunk.lerp(tip,.273)
				if (i+j)%3==0:
					_pine(trunk,tip,turn,spread.length())
				else:
					m.tri(skirt-spread,tip,skirt+spread,Color("324d39"),.38)
					m.tri(skirt+spread,trunk,skirt-spread,Color("324d39"),.38)

func _hip_roof(p: Vector3, turn: Basis, width: float) -> void:
	var x := turn.x*3.26
	var z := turn.z*(width*.5+.28)
	var peak := p+Vector3.UP*1.67
	var ridge := turn.z*maxf(.09,width*.5-2.41)
	m.quad(p-x-z,p-x+z,peak+ridge,peak-ridge,OXIDE,TILE)
	m.quad(p+x+z,p+x-z,peak-ridge,peak+ridge,OXIDE,TILE)
	m.tri(p-x+z,p+x+z,peak+ridge,RED,TILE)
	m.tri(p+x-z,p-x-z,peak-ridge,RED,TILE)

func _pine(base: Vector3, tip: Vector3, turn: Basis, span: float) -> void:
	# The coast is several hundred metres away. A short trunk and two
	# overlapping asymmetrical canopies are enough to break up the roofs.
	var top := base.lerp(tip,.71)
	m.quad(base-turn.z*.19,base+turn.z*.19,top+turn.z*.14,top-turn.z*.14,ROCK,.38)
	for side: int in [-1,1]:
		var origin := top+turn.z*span*side*.66+Vector3.UP*(.22*side)
		var half_width := turn.z*span*1.51
		var height := Vector3.UP*span*(.72+side*.14)
		var twig := origin+half_width
		for i in range(1,8):
			var a := TAU*i/7.
			var next := origin+half_width*cos(a)+height*sin(a)
			m.tri(origin,twig,next,Color("526742"),CANOPY)
			twig=next
