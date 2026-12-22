extends "res://coast/marine_mesh.gd"
## The indoor view has its own static hardware batch and one instanced seat
## surface. Measurements and aisle offsets match the offshore silhouette.
const VINYL := .9
const CHROME := .7
const RUBBER := .5
const TREAD := .3
const CANVAS := .19
const WOOD := .1
const INK := Color("172936")
const IVORY := Color("dfddd0")
const STEEL := Color("bac1c2")
const AZURE := Color("205974")
const OAK := Color("a06e48")
const GASKET := Color("282725")
const ORANGE := Color("dd5426")

func deck() -> void:
	_floor()
	_rails()
	_canvas()
	_wheelhouse()
	_tote()

func _sew(a: PackedVector3Array, b: PackedVector3Array, color: Color, family: float) -> void:
	for j in a.size():
		var k := (j+1)%a.size()
		quad(a[j],a[k],b[k],b[j],color,family)

func _tube(path: Array[Vector3], radius: float, shade: Color, family: float, normal: Vector3, n := 7) -> void:
	var last: PackedVector3Array
	surface.set_smooth_group(1)
	for i in path.size():
		var tangent := (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		var r := tangent.cross(normal).normalized()
		var t := r.cross(tangent)
		var next := PackedVector3Array()
		for j in n:
			var angle := TAU*j/n
			next.append(path[i]+radius*(r*cos(angle)+t*sin(angle)))
		if i: _sew(last,next,shade,family)
		last = next
	surface.set_smooth_group(-1)

func _bar(a: Vector3, b: Vector3, radius: float, dye := STEEL, family := CHROME, n := 8) -> void:
	var norm := Vector3.RIGHT if absf((a-b).normalized().x)<.94 else Vector3.UP
	_tube([a,b],radius,dye,family,norm,n)

# Bevelled horizontal sections. The long sides bow out slightly, with a
# rolled edge and narrowing shoulders under the stainless grab handle.
func _shell(sections: Array[Vector4], dye: Color) -> void:
	var last: PackedVector3Array
	for i in sections.size():
		var row := sections[i]
		var c := Vector3(row.x,row.y,0)
		var d := row.z
		var w := row.w
		var bevel := minf(.033,d*.47)
		var points := PackedVector3Array()
		for sign_x: int in [1,-1]:
			for p: Vector2 in [
				Vector2(d-bevel,-w),Vector2(d-bevel*.28,-w+bevel*.28),
				Vector2(d,-w+bevel),Vector2(d*1.1,0),Vector2(d,w-bevel),Vector2(d-bevel*.28,w-bevel*.28)
			]:
				points.append(c+sign_x*Vector3(p.x,0,p.y))
		if i:
			surface.set_smooth_group(2)
			_sew(last,points,dye,VINYL)
			surface.set_smooth_group(-1)
		if i==0 or i==sections.size()-1:
			for j in points.size():
				var next := (j+1)%points.size()
				if i==0: tri(c,points[next],points[j],dye,VINYL)
				else: tri(c,points[j],points[next],dye,VINYL)
		last = points

func chairs(parent: Node3D, material: ShaderMaterial) -> void:
	_shell([Vector4(-.029,4.089,.211,.205),Vector4(-.016,4.11,.233,.239),
		Vector4(.0,4.178,.248,.244),Vector4(.006,4.213,.231,.225),
		Vector4(.006,4.224,.184,.18)],Color("e9ece7"))
	_shell([Vector4(-.229,4.122,.039,.196),Vector4(-.242,4.192,.059,.239),
		Vector4(-.254,4.308,.068,.246),Vector4(-.305,4.523,.054,.231),
		Vector4(-.318,4.586,.051,.207),Vector4(-.318,4.61,.038,.167),
		Vector4(-.317,4.616,.022,.104)],Color.WHITE)
	var tube: Array[Vector3] = []
	for p: Vector2 in [Vector2(-.147,.0),Vector2(-.147,.091),Vector2(-.139,.121),
		Vector2(-.109,.135),Vector2(.109,.135),Vector2(.139,.121),Vector2(.147,.091),Vector2(.147,.0)]:
		tube.append(Vector3(-.316-p.y*.19,4.574+p.y,p.x))
	_tube(tube,.0175,STEEL,CHROME,Vector3.RIGHT,9)
	_bar(tube[3],tube[4],.021,INK,RUBBER,9)
	for s: int in [-1,1]:
		_bar(Vector3(-.321,4.588,s*.147),Vector3(-.325,4.618,s*.147),.024,GASKET,RUBBER)
		_bar(Vector3(-.311,4.254,s*.156),Vector3(-.319,4.254,s*.156),.009)
	# Row and lining variation, without a separate draw for every chair.
	var chairs_mesh := MultiMesh.new()
	chairs_mesh.transform_format = MultiMesh.TRANSFORM_3D
	chairs_mesh.use_colors = true
	chairs_mesh.use_custom_data = true
	chairs_mesh.mesh = end()
	chairs_mesh.instance_count = 36
	var dyes := [Color("336782"),Color("36747f"),Color("2c5c77"),Color("347880"),Color("2f657e")]
	var index := 0
	for s: int in [-1,1]:
		for row in 6:
			for seat in 3:
				var p := Vector3(-4.995+.986*row,0,s*(.65+seat*.531))
				chairs_mesh.set_instance_transform(index,Transform3D(Basis.IDENTITY,p))
				chairs_mesh.set_instance_color(index,Color.WHITE)
				chairs_mesh.set_instance_custom_data(index,dyes[(2*row*row+seat*row+3*seat+2*s+5)%5])
				index+=1
	var batch := MultiMeshInstance3D.new()
	batch.name = "Upholstery"
	batch.multimesh = chairs_mesh
	batch.material_override = material
	parent.add_child(batch)

func _floor() -> void:
	box(Vector3(-2.018,3.805,0),Vector3(7.31,.024,5.416),Color("96948a"),TREAD)
	for s: int in [-1,1]:
		box(Vector3(-2.024,3.821,.385*s),Vector3(7.275,.007,.033),Color("cb963e"),RUBBER)
		box(Vector3(-2.022,3.819,2.481*s),Vector3(7.267,.009,.051),STEEL,CHROME)
		box(Vector3(-2.017,3.856,s*2.671),Vector3(7.285,.086,.063),INK,RUBBER)
		for j in 6:
			var x := -4.995+j*.986
			for z in [.39,1.969]:
				var rest := Vector3(x,4.334,s*z)
				_tube([rest+Vector3(-.137,-.238,0),rest+Vector3(-.137,.017,0),
					rest+Vector3(-.082,.054,0),rest+Vector3(.168,.054,0)],.018,STEEL,CHROME,Vector3.BACK,6)
				_bar(rest+Vector3(-.089,.054,0),rest+Vector3(.173,.054,0),.029,INK,RUBBER)
				box(rest+Vector3(.045,.064,0),Vector3(.286,.038,.057),INK,RUBBER)
			box(Vector3(x,4.074,s*1.18),Vector3(.09,.073,1.531),INK,RUBBER)
			for step in [.704,1.654]:
				var foot := Vector3(x,3.817,s*step)
				box(foot+Vector3.UP*.014,Vector3(.362,.028,.092),GASKET,RUBBER)
				_bar(foot+Vector3.UP*.028,foot+Vector3.UP*.286,.042)
				_bar(foot+Vector3(-.147,.023,0),foot+Vector3(.164,.246,0),.021)
				_bar(foot+Vector3(-.156,.216,0),foot+Vector3(.156,.216,0),.031,INK,RUBBER)
				_bar(foot+Vector3(-.188,.235,0),foot+Vector3(-.291,.487,0),.022)
	# Non-slip stair nosings and the coaming round the opening.
	for j in 4:
		box(Vector3(-6.47,3.762-j*.201,1.406-j*.286),Vector3(1.263,.011,.046),INK,RUBBER)
	for x: float in [-7.104,-5.833]:
		box(Vector3(x,3.842,.087),Vector3(.082,.098,3.278),STEEL,CHROME)

func _rails() -> void:
	for s: int in [-1,1]:
		var z := 2.632*s
		for i in 8:
			var p := Vector3(-7.274+1.277*i,3.767,z)
			_bar(p,p+Vector3.UP*.988,.023)
			_bar(p,p+Vector3.UP*.091,.043,GASKET,RUBBER)
			_bar(p+Vector3.UP*.087,p+Vector3.UP*.218,.031)
			_bar(p+Vector3.UP*.638,p+Vector3.UP*.708,.031)
			_bar(p+Vector3.UP*.903,p+Vector3.UP*.976,.03)
		_bar(Vector3(-7.274,4.746,z),Vector3(1.74,4.746,z),.033,STEEL,CHROME,12)
		_bar(Vector3(-7.274,4.765,z),Vector3(1.74,4.765,z),.034,OAK,WOOD,12)
		for i in 3:
			var y := 3.998+.223*i
			_bar(Vector3(-7.277,y,z),Vector3(1.77,y,z),.014 if i==2 else .009)
		for j in 3:
			var x := -5.137+j*3.128
			var base := Vector3(x,3.818,2.303*s)
			var joint := Vector3(x+.101,5.918,2.303*s)
			_bar(base,joint,.03,STEEL,CHROME,10)
			_bar(base,base.lerp(joint,.07),.047)
			_bar(base.lerp(joint,.887),joint,.036,INK,RUBBER)
			_bar(base.lerp(joint,.746),joint+Vector3(.0,.03,-.412*s),.015)
			_bar(joint+Vector3(.0,-.015,.0),Vector3(x+.101,6.122,0),.028)
			for h: float in [.178,.666,.811]:
				var p := base.lerp(joint,h)
				_bar(p,p+Vector3.UP*.023,.036,INK,RUBBER)
		_bar(Vector3(-5.286,5.891,s*2.303),Vector3(1.526,5.891,s*2.303),.026)
		box(Vector3(-5.289,5.893,s*2.303),Vector3(.028,.057,.057),INK,RUBBER)
	_bar(Vector3(-7.274,4.766,-2.644),Vector3(-7.274,4.766,2.644),.035,OAK,WOOD)
	for z: float in [-1.312,0.,1.312]:
		_bar(Vector3(-7.274,3.76,z),Vector3(-7.274,4.755,z),.025)
	for y: float in [3.998,4.221,4.444]:
		_bar(Vector3(-7.274,y,-2.646),Vector3(-7.274,y,2.646),.012)

func _shade(x: float, z: float) -> Vector3:
	var t := (x+5.036)/3.128
	var v := absf(z)/2.443
	var sag := -.046*pow(sin(PI*t),2.)-.036*sin(PI*v)
	var frame_height := 5.993+.226*(1.-v)
	var wrinkle := .009*sin(z*11.37+1.614*x)*(.13+.87*v)
	return Vector3(x,frame_height+sag+wrinkle,z)

func _canvas() -> void:
	for side: int in [-1,1]:
		for j in 23:
			var a := -5.36+j*.298
			var b := a+.298
			for k in 12:
				var z0 := k*.204*side
				var z1 := (k+1)*.204*side
				quad(_shade(a,z0),_shade(b,z0),_shade(b,z1),_shade(a,z1),Color("42707c"),SAIL)
			var p := _shade(a,2.448*side)
			var q := _shade(b,2.448*side)
			quad(p,q,q-Vector3.UP*.138,p-Vector3.UP*.138,AZURE,SAIL)
			_bar(p-Vector3.UP*.134,q-Vector3.UP*.134,.012,IVORY,SAIL,5)
		for j in 4:
			var x := -4.434+1.513*j
			var z := side*1.891
			box(Vector3(x,5.887,z),Vector3(1.196,.057,.191),INK,RUBBER)
			box(Vector3(x,5.858,z),Vector3(1.145,.058,.148),STEEL)
			box(Vector3(x,5.821,z),Vector3(1.083,.029,.118),Color("ffdda6"),LIGHT)
			_bar(Vector3(x-.502,5.907,z),Vector3(x-.502,6.046,z),.012)
			_bar(Vector3(x+.502,5.907,z),Vector3(x+.502,6.046,z),.012)
		_bar(Vector3(-5.36,5.908,side*1.891),Vector3(1.53,5.908,side*1.891),.015,INK,RUBBER)
	_bar(Vector3(-5.359,6.19,0),Vector3(1.494,6.19,0),.031)

func _wheelhouse() -> void:
	var cream := Color("c5bcaa")
	box(Vector3(1.752,4.852,0),Vector3(.061,2.124,3.211),cream)
	box(Vector3(1.673,4.806,0),Vector3(.14,2.034,.932),INK,RUBBER)
	box(Vector3(1.581,4.806,0),Vector3(.067,1.988,.894),Color("a2a7a1"))
	box(Vector3(1.542,4.866,.321),Vector3(.04,.239,.081),GASKET,RUBBER)
	_bar(Vector3(1.536,4.924,.318),Vector3(1.413,4.924,.318),.023)
	_bar(Vector3(1.414,4.924,.318),Vector3(1.414,4.924,.137),.018)
	_pane(1.55,5.353,0,.644,.804)
	for side: int in [-1,1]:
		_pane(1.712,5.468,side*.976,.746,.591)
		for n in 4:
			var x := 1.065
			var y := 4.962+n*.081
			box(Vector3(x,y,side*1.852),Vector3(.117,.05,.571),INK,RUBBER,Basis(Vector3.BACK,.517))
	for h: float in [4.043,4.777,5.621]:
		box(Vector3(1.546,h,-.428),Vector3(.029,.083,.094),STEEL,CHROME)
		_bar(Vector3(1.527,h-.064,-.443),Vector3(1.527,h+.064,-.443),.019)
	var ring := Vector3(1.608,4.648,-.928)
	for i in 16:
		var p := ring+Vector3(0,cos(i*PI/8.),sin(i*PI/8.))*.315
		var q := ring+Vector3(0,cos((i+1)*PI/8.),sin((i+1)*PI/8.))*.315
		var middle := ring+Vector3(0,cos((i+.5)*PI/8.),sin((i+.5)*PI/8.))*.315
		_tube([p,middle,q],.071,IVORY if i%4==0 else ORANGE,RUBBER,Vector3.RIGHT,10)
		var r := (p-ring).normalized()
		var v := (q-ring).normalized()
		_bar(ring+r*.421,ring+v*.421,.009,IVORY,SAIL,5)
		if i%4==0:
			_bar(middle,middle+(middle-ring).normalized()*.109,.019,IVORY,SAIL)
	box(Vector3(1.652,4.528,.997),Vector3(.163,.925,.607),Color("8e3729"))
	box(Vector3(1.547,4.516,.994),Vector3(.061,.862,.548),ORANGE)
	box(Vector3(1.508,4.627,.998),Vector3(.019,.307,.315),INK,RUBBER)
	box(Vector3(1.491,4.627,.998),Vector3(.022,.19,.043),IVORY)
	box(Vector3(1.489,4.627,.998),Vector3(.022,.043,.19),IVORY)
	for h: float in [3.942,4.015,4.088,4.161]:
		box(Vector3(1.536,h,0),Vector3(.039,.026,.535),INK,RUBBER)

func _pane(x: float, y: float, z: float, w: float, h: float) -> void:
	box(Vector3(x,y,z),Vector3(.081,h+.069,w+.066),STEEL,CHROME)
	box(Vector3(x-.04,y,z),Vector3(.04,h+.019,w+.019),INK,RUBBER)
	box(Vector3(x-.064,y,z),Vector3(.021,h,w),Color("203d4e"),GLASS)
	box(Vector3(x-.085,y+h*.341,z),Vector3(.023,.032,w),INK,RUBBER)
	for side: int in [-1,1]:
		_bar(Vector3(x-.083,y-h*.396,z+side*w*.49),Vector3(x-.083,y+h*.468,z+side*w*.49),.019)

# A striped canvas shopping bag on the empty seat, sagging between handles.
func _tote() -> void:
	frame = Transform3D(Basis(Vector3.UP,-.268),Vector3(-4.934,4.215,-1.204))
	var old: PackedVector3Array
	for level in 7:
		var t := level/6.
		var section := PackedVector3Array()
		for j in 18:
			var a := j*TAU/18.
			var fade := 1.-.413*t*t
			var w := (.01*sin(a*6.+t*3.)+.092)*cos(a)*fade
			var h := t*(.332+.077*absf(sin(a*2.))-.041*cos(a*3.))
			section.append(Vector3(w-.031*t,h,sin(a)*(.189+.026*t)))
		if level:
			_sew(old,section,Color("dcc191"),CANVAS)
		old = section
	for j in 18:
		tri(Vector3(-.03,.283,0),old[j],old[(j+1)%18],Color("493629"),RUBBER)
	for s: int in [-1,1]:
		var fabric := Color("733e2a")
		var path: Array[Vector3] = [Vector3(s*.079-.017,.249,-.119),
			Vector3(s*.044-.026,.415,-.119),Vector3(s*.041-.044,.532,-.091),
			Vector3(s*.042-.048,.551,.019),Vector3(s*.043-.047,.491,.10),
			Vector3(s*.063-.018,.246,.116)]
		_tube(path,.011,fabric,RUBBER,Vector3.RIGHT,5)
	frame = Transform3D.IDENTITY
