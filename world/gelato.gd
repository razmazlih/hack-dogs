extends RefCounted
## Four shared surfaces for all the ice cream counters. The soft products
## take their flavour tint from each instance. Local dimensions are unit size.
const Geometry = preload("res://world/geometry.gd")
const SIDES := 20

static func prepare(g: Geometry) -> void:
	g._meshes["sugar_cone"] = _cone()
	g._meshes["scoop"] = _scoop()
	g._meshes["frozen_pan"] = _pan()
	g._meshes["sorbet"] = _sorbet()

static func _join(st: SurfaceTool, at: int, stride: int, closed := false) -> void:
	var next := at+1
	if closed and next%stride==0: next-=stride
	for k in [at-stride,next-stride,at,at,next-stride,next]: st.add_index(k)

# The last tile on the ticket sheet is a gridded sector of rolled wafer.
# Separate the two seam vertices and keep the point inside the metal stand.
static func _cone() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const PROFILE := [Vector2(.039,0.),Vector2(.46,.872),Vector2(.485,.891),
		Vector2(.50,.935),Vector2(.496,1.)]
	for j in PROFILE.size():
		var p: Vector2 = PROFILE[j]
		for i in SIDES+1:
			var u := float(i)/SIDES
			var a := TAU*u-PI*.5
			st.set_uv(Vector2(u,1.-p.y))
			st.add_vertex(Vector3(cos(a)*p.x,p.y,sin(a)*p.x))
			if j>0 and i<SIDES: _join(st,j*(SIDES+1)+i,SIDES+1)
	st.generate_normals()
	return st.commit()

static func _scoop() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The edge curls out where the scoop releases from the server.
	const PROFILE := [Vector2(.312,-.327),Vector2(.452,-.386),Vector2(.507,-.302),
		Vector2(.456,-.227),Vector2(.487,-.089),Vector2(.484,.079),
		Vector2(.431,.215),Vector2(.328,.355),Vector2(.174,.448)]
	for j in PROFILE.size():
		var p: Vector2 = PROFILE[j]
		for i in SIDES:
			var a := i*TAU/SIDES
			var ripple := sin(a*8.+j*.94)+.61*cos(a*5.-j*1.51)
			var r := p.x*(1.+ripple*(.078 if j<3 else .034))
			var h := p.y+.022*ripple+.029*cos(3.*a+j*.53)
			var shade := (.843 if j<3 else .939)+.053*ripple
			st.set_color(Color(shade,shade,shade))
			st.add_vertex(Vector3(cos(a)*r,h,sin(a)*r))
			var here := j*SIDES+i
			if j>0: _join(st,here,SIDES,true)
			if j==PROFILE.size()-1:
				var next := j*SIDES+(i+1)%SIDES
				for k in [here,next,PROFILE.size()*SIDES]: st.add_index(k)
	st.set_color(Color.WHITE)
	st.add_vertex(Vector3(.026,.497,-.021))
	st.generate_normals()
	return st.commit()

static func _pan() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Radius, height and ambient occlusion along a rolled stainless lip.
	const PROFILE := [Vector3(.411,0.,.37),Vector3(.463,.876,.68),Vector3(.495,.921,.62),
		Vector3(.499,.968,.9),Vector3(.479,1.,1.),Vector3(.446,.985,.86),Vector3(.443,.784,.48)]
	for row in PROFILE.size():
		var p: Vector3 = PROFILE[row]
		for i in SIDES:
			var corner := i/5
			var a := PI*.5*(corner+(i%5)/4.)
			var centre := Vector2(1 if corner in [0,3] else -1,1 if corner<2 else -1)
			var point := centre*(p.x-.111)+Vector2.from_angle(a)*.111
			st.set_color(Color(p.z*.956,p.z*.99,p.z))
			st.add_vertex(Vector3(point.x,p.y,point.y))
			if row>0: _join(st,row*SIDES+i,SIDES,true)
	st.generate_normals()
	return st.commit()

# Soft ridges left by the spatula, pulled forward across a filled pan.
static func _sorbet() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 10
	for j in STEPS+1:
		for i in STEPS+1:
			var u := i*2./STEPS-1.
			var v := j*2./STEPS-1.
			var dome := (1.-pow(u,4))*(1.-pow(v,4))
			var wave := sin(13.*u+4.6*v*v-2.*v)
			var h := .907+dome*(.257+.064*wave+.039*cos(7.*v+u))
			var shade := .771+.177*dome+.046*wave
			st.set_color(Color(shade,shade,shade))
			st.add_vertex(Vector3(.46*u*(1.-.072*pow(v,6)),h,.46*v*(1.-.072*pow(u,6))))
			if j>0 and i<STEPS: _join(st,j*(STEPS+1)+i,STEPS+1)
	st.generate_normals()
	return st.commit()
