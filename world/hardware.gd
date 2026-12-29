extends RefCounted
## Single-surface housings for street equipment. Work along -Z so a camera's
## optical axis coincides with its live feed. Moving heads and status lamps
## remain children of the original devices.
const Geometry = preload("res://world/geometry.gd")
const GRAPHITE := Color("262d30")
const RUBBER := Color("15181a")
const DIAL := Color("485156")
const STEEL := Color("969c9c")
const ENAMEL := Color("dfded5")
var st := SurfaceTool.new()

static func prepare(g: Geometry) -> void:
	var kit = new()
	g._meshes["optic"] = kit._camera()
	g._meshes["pa"] = kit._speaker()
	g._meshes["lantern"] = kit._lantern()
	g._meshes["signal"] = kit._signal()
	g._meshes["reader"] = kit._reader()
	var lens := CylinderMesh.new()
	lens.height = 1.
	lens.radial_segments = 16
	lens.cap_bottom = false
	lens.rings = 0
	g._meshes["lens"] = lens

func _start() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)

func _finish() -> ArrayMesh:
	st.generate_normals()
	st.index()
	return st.commit()

func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, paint: Color) -> void:
	st.set_color(paint)
	for p: Vector3 in [a,b,c,a,c,d]: st.add_vertex(p)

func _case(p: Vector3, size: Vector3, bevel: float, paint: Color) -> void:
	var half := size*.5
	var edge: Array[Vector3] = []
	for side: Vector2 in [Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]:
		if bevel<.008:
			edge.append(Vector3(side.x*half.x,side.y*half.y,0.))
			continue
		var a := Vector3(side.x*(half.x-bevel),side.y*half.y,0.)
		var b := Vector3(side.x*half.x,side.y*(half.y-bevel),0.)
		if side.x*side.y<0.:
			edge.append(a)
			edge.append(b)
		else:
			edge.append(b)
			edge.append(a)
	var front := p+Vector3.FORWARD*half.z
	var back := p+Vector3.BACK*half.z
	for i in edge.size():
		var a := edge[i]
		var b := edge[(i+1)%edge.size()]
		_face(front+a,back+a,back+b,front+b,paint)
		st.set_color(paint)
		for point: Vector3 in [front,front+a,front+b,back,back+b,back+a]:
			st.add_vertex(point)

# Cross-section from the outer flange to the inner cone in (radius, depth).
func _bezel(center: Vector3, profile: Array[Vector2], finish: Array[Color], sides: int) -> void:
	for i in sides:
		var a := Vector3.RIGHT.rotated(Vector3.BACK,TAU*i/sides)
		var b := Vector3.RIGHT.rotated(Vector3.BACK,TAU*(i+1)/sides)
		for j in range(1,profile.size()):
			var lo := center+Vector3.FORWARD*profile[j-1].y
			var hi := center+Vector3.FORWARD*profile[j].y
			var r := profile[j-1].x
			var s := profile[j].x
			_face(lo+a*r,lo+b*r,hi+b*s,hi+a*s,finish[j-1])
		st.set_color(finish.back())
		var cap := center+Vector3.FORWARD*profile[-1].y
		for point: Vector3 in [cap,cap+a*profile[-1].x,cap+b*profile[-1].x]: st.add_vertex(point)

func _camera() -> ArrayMesh:
	_start()
	_case(Vector3.ZERO,Vector3(.319,.241,.456),.041,ENAMEL)
	_case(Vector3(0,0,-.227),Vector3(.302,.228,.029),.039,GRAPHITE)
	_case(Vector3(0,.135,-.046),Vector3(.355,.041,.587),.011,ENAMEL)
	for s: int in [-1,1]:
		_case(Vector3(s*.166,.098,-.048),Vector3(.018,.077,.577),.006,ENAMEL)
		_case(Vector3(s*.161,.029,.055),Vector3(.008,.04,.194),.003,DIAL)
		for j in 4:
			_case(Vector3(s*.16,-.028,.129-j*.037),Vector3(.005,.039,.01),.002,RUBBER)
		_case(Vector3(s*.109,.067,-.244),Vector3(.034,.012,.007),.004,STEEL)
	_bezel(Vector3.ZERO,[Vector2(.093,.241),Vector2(.093,.26),Vector2(.089,.264),
		Vector2(.073,.264),Vector2(.072,.254),Vector2(.064,.306),Vector2(.059,.311),
		Vector2(.043,.307),Vector2(.034,.301),Vector2(.026,.306)],
		[DIAL,STEEL,DIAL,RUBBER,GRAPHITE,STEEL,RUBBER,Color("2a5162"),Color("193942"),Color("132434")],24)
	_case(Vector3(-.023,.018,-.311),Vector3(.022,.008,.004),.003,Color("84a0ab"))
	return _finish()

func _speaker() -> ArrayMesh:
	_start()
	_case(Vector3.ZERO,Vector3(.56,.89,.426),.036,GRAPHITE)
	_case(Vector3(0,0,-.219),Vector3(.527,.85,.034),.029,RUBBER)
	_bezel(Vector3(0,-.108,0),[Vector2(.207,.236),Vector2(.204,.264),Vector2(.194,.268),
		Vector2(.174,.263),Vector2(.158,.277),Vector2(.14,.265),Vector2(.071,.24),
		Vector2(.058,.261),Vector2(.032,.279)], [DIAL,STEEL,GRAPHITE,DIAL,RUBBER,DIAL,RUBBER,GRAPHITE,GRAPHITE],24)
	_bezel(Vector3(0,.239,0),[Vector2(.101,.235),Vector2(.104,.259),Vector2(.091,.269),
		Vector2(.076,.264),Vector2(.048,.242),Vector2(.033,.263)],
		[DIAL,STEEL,GRAPHITE,DIAL,RUBBER,STEEL],18)
	_case(Vector3(0.,-.366,-.243),Vector3(.103,.042,.018),.01,STEEL)
	for s: int in [-1,1]:
		for j in 3:
			_case(Vector3(.281*s,.093+j*.047,.011),Vector3(.007,.023,.171),.003,RUBBER)
		for y in [-.377,.377]:
			_case(Vector3(.21*s,y,-.243),Vector3(.024,.024,.018),.006,DIAL)
	return _finish()

func _lantern() -> ArrayMesh:
	_start()
	_case(Vector3.ZERO,Vector3(.451,1.025,.126),.099,GRAPHITE)
	_case(Vector3(0.,0.,-.066),Vector3(.414,.907,.019),.061,DIAL)
	_case(Vector3(0.,.326,.094),Vector3(.266,.454,.101),.06,DIAL)
	for i in 6:
		_case(Vector3(.054*(i-2.5),-.144,.075),Vector3(.018,.575,.042),.007,GRAPHITE)
	return _finish()

func _signal() -> ArrayMesh:
	_start()
	_case(Vector3.ZERO,Vector3(.408,1.163,.27),.047,GRAPHITE)
	for row in range(-1,2):
		var p := Vector3(0,row*.34,-.135)
		_bezel(p,[Vector2(.156,0.),Vector2(.154,.042),Vector2(.133,.047)],[RUBBER,DIAL,RUBBER],16)
		# Double-sided arched visor, cut back toward the foot of each lens.
		var prev := Vector3.ZERO
		var tip := Vector3.ZERO
		for i in 13:
			var angle := (i/12.-.5)*3.84
			var at := p+Vector3(sin(angle)*.151,cos(angle)*.151,-.013)
			var outer := at+Vector3.FORWARD*(.096+.103*cos(angle))
			if i>0:
				_face(prev,at,outer,tip,GRAPHITE)
				_face(tip,outer,at,prev,RUBBER)
			prev = at
			tip = outer
	return _finish()

# Seven-segment markings on the vending keys and the idle credit display.
# Each bit corresponds to a stroke, clockwise from the top and then the centre.
func _digit(p: Vector3, number: int, unit: float) -> void:
	const MASK := [0x3f,0x06,0x5b,0x4f,0x66,0x6d,0x7d,0x07,0x7f,0x6f]
	const STROKE := [Vector2(0,1),Vector2(.5,.5),Vector2(.5,-.5),Vector2(0,-1),
		Vector2(-.5,-.5),Vector2(-.5,.5),Vector2(0,0)]
	for i in 7:
		if not (MASK[number] & (1<<i)): continue
		var at := p+Vector3(STROKE[i].x,STROKE[i].y,0.)*unit
		var u := Vector3.RIGHT*unit*(.46 if i%3==0 else .092)
		var v := Vector3.UP*unit*(.092 if i%3==0 else .46)
		_face(at-u-v,at-u+v,at+u+v,at+u-v,RUBBER)

func _reader() -> ArrayMesh:
	_start()
	_case(Vector3.ZERO,Vector3(.267,.785,.056),.028,GRAPHITE)
	_case(Vector3(0,.249,.031),Vector3(.204,.109,.01),.011,Color("92b7ac"))
	for x in [-.059,.012,.063]: _digit(Vector3(x,.249,.037),0,.032)
	_case(Vector3(-.025,.219,.037),Vector3(.008,.008,.002),0.,RUBBER)
	_case(Vector3(0,.116,.039),Vector3(.185,.037,.034),.01,STEEL)
	_case(Vector3(0,.116,.057),Vector3(.154,.011,.003),.0,RUBBER)
	for i in 12:
		var key := Vector3(.062*(i%3-1),.013-.071*(i/3),.039)
		var tint := Color("ab4535") if i==9 else Color("297f6c") if i==11 else ENAMEL
		_case(key,Vector3(.049,.047,.028),.008,tint)
		if i!=9 and i!=11: _digit(key+Vector3.BACK*.015,(i+1)%11,.012)
	return _finish()
