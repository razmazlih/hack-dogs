extends RefCounted
## Bathing beach. Small props share the city's existing batches, cloth weave
## and distance limits. All placements are deterministic in shoreline metres.
const Geometry = preload("res://world/geometry.gd")
const SLOPE := .079
const SALT := Color("f6eed9")
const OAK := Color("bd885b")
const TIMBER := Color("916347")
const HARDWARE := Color("565351")
const INK := Color("243647")
const MINT := Color("7ebeb2")
const TEAL := Color("146363")
const CORAL := Color("d35639")
const GOLD := Color("eeb14b")
const BLUE := Color("478ba5")
const ROPE := Color("dfc69a")
const DETAIL := 44
var g: Geometry

func _init(builder: Geometry) -> void:
	g = builder
	g._meshes["parasol"] = _canopy()
	g._meshes["sling"] = _sling()
	g._meshes["sheet"] = _sheet()
	var spar := CylinderMesh.new()
	spar.radial_segments = 6
	spar.rings = 0
	spar.height = 1.
	spar.cap_top = false
	spar.cap_bottom = false
	g._meshes["spar"] = spar
	var tub := CylinderMesh.new()
	tub.height = 1.
	tub.top_radius = .5
	tub.bottom_radius = .371
	tub.radial_segments = 18
	tub.rings = 0
	g._meshes["pail"] = tub

# Intersect the vertical through x with the top of the tilted sand box.
static func _shore(x: float, z: float) -> Vector3:
	return Vector3(x,-.605+.2/cos(SLOPE)+(x+112.)*tan(SLOPE),z)

func _on_sand(x: float, z: float, yaw: float) -> void:
	g.push(_shore(x,z))
	g.frame.basis = Basis(Vector3.BACK,SLOPE)*Basis(Vector3.UP,yaw)

func sand() -> void:
	var beach := ShaderMaterial.new()
	beach.shader = Shader.new()
	beach.shader.code = """
shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 point;
void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 p = point.xz;
	vec3 fine = texture(grain,p*.539).rgb;
	vec3 ripples = texture(grain,mat2(vec2(.87,.49),vec2(-.49,.87))*p*.137).rgb;
	float broad = texture(grain,p*.043).r;
	float tide = .158*sin(p.y*1.05)+.201*sin(p.y*2.06+.69)+.08*sin(p.y*4.13);
	float wet = 1.-smoothstep(-114.46,-113.34,p.x+tide+.875*(ripples.r-.82));
	float hue = .468+.46*fine.r+.58*(ripples.r-.84)+.43*(broad-.82);
	vec3 sand = mix(COLOR.rgb,vec3(.775,.611,.423),wet)*hue;
	// A short, partly windblown barefoot trail by the rentals.
	if (p.x < -110.2 && p.x > -112.2 && p.y > 10. && p.y < 30.) {
		float step_no = floor(p.y/.604+.5);
		float centre = step_no*.604;
		float side = mod(step_no,2.)*2.-1.;
		float stride = centre+.052*sin(step_no*4.12);
		float route = -111.22+.46*sin(centre*.48)+.16*cos(centre*.97);
		vec2 foot = p-vec2(route+side*.103,stride);
		foot.x -= foot.y*(.215*cos(centre*.48)+.094*side);
		float heel = length((foot+vec2(.009*side,.067))*vec2(27.,16.));
		float toe = length((foot-vec2(.0,.055))*vec2(18.,12.));
		float curve = min(heel,toe)+.069*(fine.r-.8);
		float edge = 1.-smoothstep(.67,1.35,curve);
		float fade = smoothstep(.801,.926,ripples.r)*smoothstep(10.,14.,p.y)*(1.-smoothstep(25.,29.,p.y));
		sand *= 1.-fade*edge*.182;
		fine.gb += edge*fade*foot*3.66;
	}
	ALBEDO = OUTPUT_IS_SRGB ? sand : pow(max(sand,vec3(.0)),vec3(2.2));
	NORMAL_MAP = vec3(mix(fine.gb,ripples.gb,.29),1.);
	NORMAL_MAP_DEPTH = mix(.696,.183,wet);
	ROUGHNESS = mix(.923,.27,wet);
	SPECULAR = mix(.19,.55,wet);
}
"""
	beach.set_shader_parameter("grain",preload("res://art/world/sand.webp"))
	g.materials["strand"] = beach
	g.solid(Vector3(-112,-.605,0),Vector3(10.3,.4,460),Color("eed6ae"),"strand",Basis(Vector3.BACK,SLOPE))

# Thin tubes meet in a hub or hoof. Their hidden caps can be omitted.
func _spar(a: Vector3, b: Vector3, diameter: float, colour: Color) -> void:
	var align := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	g._add("spar","alloy",a.lerp(b,.5),Vector3(diameter,a.distance_to(b),diameter),colour,align,66)

func rental(i: int, x: float, z: float, tint: Color) -> void:
	var yaw := sin(i*3.3)*.46
	var colour := tint.lerp(SALT,.072+.036*sin(1.14*i))
	# The pin stays plumb, independent of how the sand falls beneath it.
	g.push(Vector3(x,-.19+(x+109.9)*.079,z),yaw)
	g.collider(Vector3.UP*1.2,Vector3(.11,2.4,.11))
	var top := Vector3.UP*(2.473+.074*sin(i*3.71))
	var tilt := Basis(Vector3.BACK,.041+.053*cos(i*.81))
	g.round_post(top*.5-Vector3.UP*.083,.057,top.y+.166,TIMBER,"timber")
	g._add("parasol","cotton",top,Vector3.ONE,colour,tilt,105)
	g.round_post(top+tilt.y*.036,.134,.093,colour,"alloy",tilt,66)
	g.round_post(top-Vector3.UP*.626,.101,.136,HARDWARE,"alloy",Basis.IDENTITY,66)
	g.round_post(Vector3.UP*.99,.074,.078,SALT,"alloy",Basis.IDENTITY,66)
	for rib in 12:
		var a := rib*TAU/12.
		var outer := top+tilt*_gore(a,1.,0.)
		var middle := top+tilt*_gore(a,.466,0.)-Vector3.UP*.028
		var braces := top-Vector3.UP*.621
		_spar(top-Vector3.UP*.041,middle,.021,ROPE)
		_spar(middle,outer-Vector3.UP*.018,.019,ROPE)
		_spar(braces,middle,.016,SALT)
	g.pop()
	_on_sand(x,z,yaw)
	for side: int in [-1,1]:
		var offset := Vector3(.135*sin(i*side),0,side*(.859+.042*cos(i)))
		g.push(offset,.061*side+.053*sin(i*side*3.81))
		var sling := colour if side==1 else SALT
		_lounger(.61+.196*sin(i*2.44+side*.78),sling,i*side)
		g.pop()
	if i in [1,-2,5,8,-9]:
		_cooler(Vector3(-.629,0,-.041),TEAL if i>0 else CORAL)
	elif i in [-4,2,4,11]:
		_sandals(Vector3(-.879,0,.042),GOLD)
	g.shade(Vector3.ZERO,.481,.481,.42)
	g.pop()

func _lounger(recline: float, sling: Color, variant: int) -> void:
	# Bent aluminium rails cradle two slings around an adjustable hinge.
	var pivot := Vector3(.152,.344,0)
	var back := Basis(Vector3.BACK,recline)
	var foot := pivot-Vector3.RIGHT*1.18
	var high := pivot+back.x*.807
	var rail := Color("dfd8be")
	var fastener := Basis(Vector3.RIGHT,PI/2)
	g.shade(Vector3(-.045,0,0),2.51,1.008,.382)
	g._add("sling","cotton",foot,Vector3(1.181,1.,.63),sling,Basis.IDENTITY,66)
	g._add("sling","cotton",pivot,Vector3(.807,.86,.63),sling,back,66)
	for end: Vector3 in [foot,pivot,high]:
		_spar(end+Vector3.FORWARD*.334,end+Vector3.BACK*.334,.039,rail)
	for side: int in [-1,1]:
		var edge := Vector3.BACK*.332*side
		_spar(foot+edge,pivot+edge,.042,rail)
		_spar(pivot+edge,high+edge,.042,rail)
		g.round_post(pivot+edge,.085,.061,HARDWARE,"alloy",fastener,66)
		g.round_post(pivot+edge*1.102,.039,.012,rail,"alloy",fastener,66)
		for leg: int in [-1,1]:
			var heel := Vector3(.788*leg-.033,.027,edge.z*.93)
			var top := Vector3(.599*leg-.051,.333,edge.z)
			_spar(heel,top,.049,rail)
			g.round_post(heel,.074,.076,HARDWARE,"alloy",Basis.IDENTITY,66)
			_spar(heel,Vector3(.511*leg,.027,heel.z),.044,rail)
		_spar(Vector3(.548,.344,edge.z),pivot+back.x*.545+edge,.026,HARDWARE)
		_spar(pivot+edge,Vector3(.575,.344,edge.z),.045,rail)
		_spar(edge+Vector3(-.33,.331,0),edge+Vector3(-.298,.53,0),.035,rail)
		g.box(edge+Vector3(.016,.53,0),Vector3(.66,.034,.066),OAK,"timber",Basis.IDENTITY,66)
		_spar(edge+Vector3(.299,.515,0),edge+Vector3(.317,.344,0),.03,rail)
	for leg: int in [-1,1]:
		var beam := Vector3(.511*leg,.026,0)
		_spar(beam+Vector3.FORWARD*.309,beam+Vector3.BACK*.309,.044,rail)
	if variant%3==1 or variant==-1:
		var pad := high-back.x*.113+back.y*.056
		g._add("post","alloy",pad,Vector3(.148,.482,.125),SALT,back*fastener,66)
		for s in [-1,1]:
			g._add("post","alloy",pad+Vector3.BACK*.188*s,Vector3(.154,.034,.133),TEAL,back*fastener,66)

static func _gore(a: float, r: float, crease: float) -> Vector3:
	var span := r*1.498*(1.-.014*r*crease)
	return Vector3(sin(a)*span,-.167*r-.291*r*r+.037*crease*r,cos(a)*span)

static func _grid(st: SurfaceTool, j: int, i: int, width: int) -> void:
	if i==0 or j==0: return
	var a := (j-1)*width+i-1
	for k in [a,a+1,a+width,a+width,a+1,a+1+width]: st.add_index(k)

static func _finish(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

static func _canopy() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The shared market shader paints a 16-panel weave. Twelve panels
	# around the parasol place each seam exactly over a metal rib.
	for j in 7:
		var radius := clampf(j/4.,.011,1.)
		var hem := maxf(0.,(j-4.)*.5)
		for i in 49:
			var u := i/48.
			var a := TAU*u
			var crest := absf(sin(6.*a))
			var point := _gore(a,radius,crest)
			point.y -= hem*(.112+.091*sqrt(crest))+.004*sin(24.*a)*radius
			point += Vector3(sin(a),0,cos(a))*hem*(.012*sin(12.*a)+.027)
			st.set_uv(Vector2(u*.75,.568*radius+.071*hem))
			st.set_uv2(Vector2(0.,hem*.67))
			st.add_vertex(point)
			_grid(st,j,i,49)
	return _finish(st)

static func _sling() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 6:
		var t := j/5.
		for i in 7:
			var u := 1.-i/6. # Keep the upper fabric face toward the sun.
			var sag := sin(u*PI)*sin(t*PI)
			var crease := .004*sin(t*22.+u*25.)+.003*sin(u*43.)
			st.set_uv(Vector2(t*.292,.28*u))
			st.set_uv2(Vector2(1.,0.))
			st.add_vertex(Vector3(t,.01+sag*(crease-.056),u-.5))
			_grid(st,j,i,7)
	return _finish(st)

func towel(i: int) -> void:
	# Leave the rescue stations and the open shore around them clear.
	if i in [-13,-9,-8,-6,-4,-1,0,4,7,10,12,15]: return
	var z := i*8.92+1.85+.639*sin((i-2)*1.651)
	var x := -112.87+.312*sin((i-2)*4.02)
	_on_sand(x,z,sin(z*.87)*1.14)
	var tint: Color = [TEAL,CORAL,BLUE,GOLD,MINT][absi(i)%5]
	g._add("sheet","cotton",Vector3.ZERO,Vector3(.874+.07*cos(i),1.,1.762+.091*sin(i)),tint,Basis.IDENTITY,82)
	g.shade(Vector3.ZERO,1.217,2.461,.312)
	if i in [2,-5,-12]:
		_sandals(Vector3(.642,0,.021),CORAL)
		_glasses(Vector3(.11,.021,-.336))
	if i in [-7,2,8,13]:
		_bucket(Vector3(-.612,0,.281))
	if i in [-10,-2,6,11]:
		_cooler(Vector3(.738,0,.239),BLUE)
	g.pop()

static func _sheet() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 25:
		var v := j/24.
		for i in 13:
			var u := i/12.
			var w := sin(v*19.+u*5.4)+.64*cos(u*27.+v*5.)
			var fold := sin(u*27.+v*25.+1.97*w)
			var rise := pow(maxf(0.,fold),3.)*.011*absf(u-.4)
			var edge := pow(absf(2.*u-1.),5.)+pow(absf(2.*v-1.),5.)
			var height := .007+.0017*w+.0013*fold+rise+edge*.003*absf(cos(u*9.+v*4.))
			var corner := pow(u*v,9.)
			height += corner*.014
			var x := u-.5+.012*sin(v*13.+u*2.)-.054*corner
			var z := v-.5+.009*sin(u*16.+v*2.)-.019*corner
			st.set_uv(Vector2((v*11.-.995)/16.,u*.474))
			st.set_uv2(Vector2(smoothstep(.114,.214,minf(v,1.-v)),0.))
			st.add_vertex(Vector3(x,height,z))
			_grid(st,j,i,13)
	return _finish(st)

func _cooler(at: Vector3, tint: Color) -> void:
	g.push(at,.099)
	g.shade(Vector3.ZERO,.876,.574,.52)
	g.box(Vector3(0,.149,0),Vector3(.473,.277,.343),tint,"plain",Basis.IDENTITY,66)
	g.box(Vector3(0,.024,0),Vector3(.46,.055,.334),INK,"plain",Basis.IDENTITY,66)
	g.box(Vector3(0,.299,0),Vector3(.493,.056,.362),SALT,"plain",Basis.IDENTITY,66)
	g.box(Vector3(0,.329,0),Vector3(.431,.009,.319),ROPE,"plain",Basis.IDENTITY,DETAIL)
	for s in [-1,1]:
		var p := Vector3(.249*s,.249,0)
		var top := p+Vector3(0,.189,.069)
		g.rod(p,top,.023,SALT,"alloy",DETAIL)
		g.round_post(p,.052,.042,HARDWARE,"alloy",Basis(Vector3.BACK,PI/2),DETAIL)
		g.box(Vector3(0,.272,.18*s),Vector3(.065,.098,.022),HARDWARE,"plain",Basis.IDENTITY,DETAIL)
	g.rod(Vector3(-.25,.438,.069),Vector3(.25,.438,.069),.025,SALT,"alloy",DETAIL)
	g.rod(Vector3(-.079,.438,.069),Vector3(.079,.438,.069),.038,HARDWARE,"alloy",DETAIL)
	var can := Vector3(-.123,.393,-.067)
	g.round_post(can,.073,.121,GOLD,"alloy",Basis.IDENTITY,DETAIL)
	g.round_post(can+Vector3.UP*.062,.069,.007,SALT,"alloy",Basis.IDENTITY,DETAIL)
	g.round_post(can+Vector3(.011,.066,.009),.018,.003,HARDWARE,"alloy",Basis.IDENTITY,DETAIL)
	g.pop()

func _sandals(at: Vector3, tint: Color) -> void:
	for s: int in [-1,1]:
		g.push(at+Vector3(.086*s,0,.044*s),-.32+.264*s)
		g.shade(Vector3.ZERO,.177,.365,.51)
		for j in 3:
			var p := Vector3(.007*j*s,.012,.078*j-.078)
			g._add("post","alloy",p,Vector3(.088+j*.017,.02,.136),INK,Basis.IDENTITY,DETAIL)
			g._add("post","alloy",p+Vector3.UP*.012,Vector3(.087+j*.017,.012,.134),tint,Basis.IDENTITY,DETAIL)
		for side in [-1,1]:
			var tip := Vector3(0,.045,.091)
			var high := Vector3(.038*side,.064,.047)
			g.rod(tip,high,.014,SALT,"alloy",DETAIL)
			g.rod(high,Vector3(side*.049,.021,-.021),.014,SALT,"alloy",DETAIL)
		g.rod(Vector3(0,.021,.091),Vector3(0,.045,.091),.012,SALT,"alloy",DETAIL)
		g.pop()

func _glasses(at: Vector3) -> void:
	g.push(at,.55)
	for s: int in [-1,1]:
		var p := Vector3(s*.034,.01,0.)
		g._add("post","alloy",p,Vector3(.062,.009,.051),TIMBER,Basis.IDENTITY,DETAIL)
		g._add("post","plain",p+Vector3.UP*.004,Vector3(.056,.008,.045),INK,Basis.IDENTITY,DETAIL)
		g.rod(Vector3(.062*s,.012,0),Vector3(-.055*s,.004,.049),.004,INK,"alloy",DETAIL)
	g.rod(Vector3(.014,.011,0),Vector3(-.014,.011,0),.006,TIMBER,"alloy",DETAIL)
	g.pop()

func _bucket(at: Vector3) -> void:
	g.push(at,-.238)
	g.shade(Vector3.ZERO,.435,.396,.403)
	g._add("pail","plain",Vector3.UP*.109,Vector3(.226,.213,.226),GOLD,Basis.IDENTITY,DETAIL)
	g.round_post(Vector3.UP*.218,.234,.016,CORAL,"alloy",Basis.IDENTITY,DETAIL)
	g.round_post(Vector3.UP*.227,.206,.003,TIMBER,"alloy",Basis.IDENTITY,DETAIL)
	g._add("ball","plain",Vector3.UP*.211,Vector3(.192,.069,.18),Color("e4bd87"),Basis.IDENTITY,DETAIL)
	var last := Vector3(.119,.191,0)
	for i in range(1,11):
		var rim := Vector3(.119*cos(i*PI/10),.191+.102*sin(i*PI/10),.061*sin(i*PI/10))
		g.rod(last,rim,.012,TEAL,"alloy",DETAIL)
		last = rim
	var shaft := Vector3(-.085,.177,.057)
	var tip := Vector3(-.204,.013,.085)
	g.rod(shaft,tip,.025,CORAL,"alloy",DETAIL)
	g.box(tip+Vector3(-.028,0,.029),Vector3(.112,.019,.084),TEAL,"plain",Basis(Vector3.UP,.28),DETAIL)
	g.pop()

func station(z: int) -> void:
	g.push(Vector3(-110.32,-.23,z),PI/2)
	var weathered := Color("ddc89f")
	var red := Color("b3432d")
	for x in [-1.69,1.69]:
		for depth in [-1.39,1.39]:
			var foot := Vector3(x,0,depth)
			g.solid(foot+Vector3.UP*1.93,Vector3(.164,4.28,.164),weathered,"timber")
			for y in [.17,1.681]:
				g.box(foot+Vector3.UP*y,Vector3(.187,.148,.188),TEAL,"timber",Basis.IDENTITY,66)
			for d in [-1,1]:
				g.round_post(foot+Vector3(.102*d,1.677,0),.052,.024,HARDWARE,"alloy",Basis(Vector3.BACK,PI/2),66)
		g.rod(Vector3(x,.01,-1.39),Vector3(x,1.97,1.39),.166,weathered,"timber")
		g.box(Vector3(x,1.808,0),Vector3(.169,.142,3.78),TIMBER,"timber")
	g.solid(Vector3(0,1.96,0),Vector3(4.74,.17,3.91),OAK,"deck")
	g.solid(Vector3(0,2.66,0),Vector3(3.36,1.21,2.84),SALT,"timber")
	for i in 4:
		g.push(Vector3.ZERO,PI*.5*i)
		var depth := 1.44 if i%2==0 else 1.697
		var length := 3.36 if i%2==0 else 2.74
		var edge := 1.954 if i%2==0 else 2.361
		var width := 4.744 if i%2==0 else 3.91
		g.face(Vector3(0,3.61,depth),length,.86,4,"window")
		for y in [3.212,4.039]:
			g.box(Vector3(0,y,depth+.039),Vector3(length+.174,.088,.154),TEAL,"timber")
		for j in range(-2,3):
			g.box(Vector3(j*length*.237,3.618,depth+.011),Vector3(.067,.892,.116),SALT,"timber")
		if i!=0:
			for j in 7:
				g.box(Vector3(0,2.087+.161*j,depth-.012),Vector3(length,.152,.064),SALT,"timber",Basis(Vector3.RIGHT,-.061),66)
		# Rails leave the existing landward sign unobstructed.
		g.box(Vector3(0,1.951,edge),Vector3(width,.176,.063),TEAL,"timber")
		if i!=0:
			for k in 5:
				g.box(Vector3((k-2)*(width-.131)*.25,2.444,edge-.041),Vector3(.078,.872,.078),SALT,"timber")
			for y in [2.414,2.861]:
				g.box(Vector3(0,y,edge-.041),Vector3(width-.067,.079,.103),SALT,"timber")
		g.pop()
	g.box(Vector3(0,4.172,0),Vector3(4.58,.224,3.94),red,"timber")
	for k in range(-13,14):
		g.box(Vector3(.17*k,4.294,0),Vector3(.024,.037,3.91),CORAL,"timber",Basis.IDENTITY,95)
	g.box(Vector3(0,4.081,0),Vector3(4.633,.059,3.99),SALT,"timber")
	g.face(Vector3(0,2.71,1.446),3.23,.83,55,"sign")
	g.round_post(Vector3(1.15,5.32,0),.067,2.42,HARDWARE)
	g._add("pennant","cotton",Vector3(1.15,6.11,.01),Vector3(.703,1.247,.673),red,Basis(Vector3.BACK,PI/2),139)
	# The service ladder bolts into the boardwalk-facing deck rim.
	for side in [-1,1]:
		var x: float = -1.802+side*.271
		_spar(Vector3(x,.089,2.373),Vector3(x,2.047,1.979),.057,TEAL)
		_spar(Vector3(x,2.047,1.979),Vector3(x,2.626,1.966),.057,TEAL)
		_spar(Vector3(x,2.626,1.966),Vector3(x,2.617,1.519),.045,TEAL)
	for k in 7:
		var rung := Vector3(-1.802,.289+k*.252,2.333-k*.05)
		_spar(rung+Vector3.RIGHT*.271,rung+Vector3.LEFT*.271,.047,ROPE)
	g.box(Vector3(1.904,2.857,1.904),Vector3(.873,.083,.081),SALT,"timber")
	g.box(Vector3(1.504,2.448,1.904),Vector3(.076,.874,.081),SALT,"timber")
	g.box(Vector3(1.904,2.284,1.904),Vector3(.873,.083,.081),SALT,"timber")
	_ring(Vector3(1.91,2.534,1.948),Basis.IDENTITY)
	_ring(Vector3(-.43,2.569,-1.993),Basis(Vector3.UP,PI))
	g.pop()

func _ring(at: Vector3, basis: Basis) -> void:
	g._add("tyre","plain",at,Vector3(.654,1.281,.654),CORAL,basis*Basis(Vector3.RIGHT,PI/2),95)
	for j in 4:
		var turn := basis*Basis(Vector3.BACK,PI*.5*j+.41)
		g.box(at+turn.y*.302,Vector3(.101,.052,.103),SALT,"plain",turn,95)
