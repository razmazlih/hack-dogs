extends RefCounted
## Local meshes are shared by the city's batches. Only the palm's legacy stream
## advances the city RNG. New detail uses independent seeds so saves keep their IDs.

static func palm(g, p: Vector3, height: float, scale: float) -> void:
	if not g._meshes.has("rachis"):
		g._meshes["rachis"] = _frond()
		g._meshes["date_bark"] = _trunk()
		var scar := SphereMesh.new()
		scar.radius = .5
		scar.height = 1.
		scar.radial_segments = 5
		scar.rings = 1
		g._meshes["leaf_scar"] = scar
	var bend := Vector3(g.rng.randf_range(-.85,.85),0,g.rng.randf_range(-.85,.85))
	var color: Color = Color("8d7257") * g.rng.randf_range(.78,1.10)
	var crown := p+Vector3.UP*height+bend
	var axis := Basis(Vector3.RIGHT,Vector3.UP+bend/height,Vector3.BACK)
	g._add("date_bark","trunk",p,Vector3(.493*scale,height,.493*scale),color,axis,0)
	g.collider(p+Vector3.UP*1.5,Vector3(.48*scale,3,.48*scale))
	g.shade(p,2.4,2.4,.59)
	var phase := p.z*.781+p.x*.019
	g.ball(crown-Vector3.UP*.249,Vector3(.84,1.23,.84)*scale,Color("5a3823"),"trunk")
	for i in 23:
		var t := float(i)/22.
		var length: float = scale*(3.44-1.51*absf(t-.42))*g.rng.randf_range(.88,1.14)
		var turn := Basis(Vector3.UP,i*2.40+phase)*Basis(Vector3.RIGHT,.955-t*2.016+g.rng.randf_range(-.11,.11))
		turn *= Basis(Vector3.BACK,g.rng.randf_range(-.46,.46))
		var tint := Color("bc8145") if i<3 else Color("bae6b2").lerp(Color("ffffe1"),t)
		var root := crown+turn.z*.164+Vector3.UP*(t-.46)*.413
		g._add("rachis","palm",root,Vector3(1.15,1.,1.)*length,tint,turn,0)
	# Dry basal fronds and overlapping diamond-shaped leaf scars.
	for i in 5:
		var turn := Basis(Vector3.UP,i*2.4+phase)*Basis(Vector3.RIGHT,1.35+sin(phase+i)*.184)
		g._add("rachis","palm",crown-Vector3.UP*.223,Vector3.ONE*scale*(1.296+.22*cos(phase+i)),Color("c0814b"),turn,90)
	for i in 16:
		var turn := Basis(Vector3.UP,i*2.4+phase)*Basis(Vector3.RIGHT,.89)
		var at := crown+turn.z*.298*scale-Vector3.UP*(.19+.031*i)
		g._add("leaf_scar","trunk",at,Vector3(.201,.232,.637)*scale,Color("775235"),turn,74)

static func shrub(g, p: Vector3, size: float, tint: Color) -> void:
	var world: Vector3 = g.frame*p
	var theta := world.x*9.53 + world.z*2.82 + size*3.64
	# Upper balconies retain the lightweight distant hedge cards.
	if world.y>3.7 or size>1.41:
		for i in 5:
			var turn := Basis(Vector3.UP, i*1.34+theta)*Basis(Vector3.RIGHT,.42+.31*sin(i+theta))
			g._add("face","shrub",p+turn.y*size*.46,Vector3(size*1.22,size,1),tint,turn,112)
		return
	_prepare_sprig(g)
	var tilt := Basis(Vector3.UP,theta)*Basis(Vector3.RIGHT,.105*sin(theta*5.3))
	var tone := tint.lerp(Color("edfeda"),.33)*(.89+.105*sin(theta))
	g._add("sprig","laurel",p,Vector3(size*1.17,size,size*1.17),tone,tilt,88)

static func _prepare_sprig(g) -> void:
	if g._meshes.has("sprig"): return
	g._meshes["sprig"] = _bush()
	var mat: ShaderMaterial = g.materials["shrub"].duplicate()
	mat.set_shader_parameter("leaves",preload("res://art/world/market/LeafSet024_Color.jpg"))
	mat.set_shader_parameter("mask",preload("res://art/world/market/LeafSet024_Opacity.jpg"))
	mat.set_shader_parameter("separate_mask",true)
	g.materials["laurel"] = mat

static func _v(st: SurfaceTool, p: Vector3, uv: Vector2, occlusion: float, sway: float) -> void:
	st.set_uv(uv)
	st.set_uv2(Vector2(occlusion,sway))
	st.add_vertex(p)

static func _quad(st: SurfaceTool, index: int, stride := 2) -> void:
	for n in [index,index+1,index+stride,index+stride,index+1,index+stride+1]:
		st.add_index(n)

static func _bush() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 22631
	var index := 0
	for i in 12:
		var theta := 2.39996*i
		var radial := Vector3(cos(theta),0,sin(theta))
		var side := radial.cross(Vector3.UP)
		var reach := sqrt(i/12.)*.412
		var tip := radial*reach+Vector3.UP*(.891-.514*reach*reach*6.)*rng.randf_range(.90,1.044)
		var base := radial*reach*.15
		for k in 3:
			var t := k*.5
			var point := base.lerp(tip,t)+Vector3.UP*.023*sin(t*PI)
			for edge: int in [-1,1]:
				_v(st,point+side*edge*(.009-.006*t),Vector2(2.,t),.77,t*.91)
			if k>0: _quad(st,index-2)
			index += 2
		for j in 7:
			var f := j*.116+.264
			var origin := base.lerp(tip,f)+Vector3.UP*.023*sin(f*PI)
			var heading := theta+(.79 if j%2 else -.79)+rng.randf_range(-.47,.47)
			var out := Vector3(cos(heading),rng.randf_range(.28,1.16),sin(heading)).normalized()
			var half := out.cross(Vector3.UP).normalized().rotated(out,rng.randf_range(-.63,.63))
			var span := rng.randf_range(.169,.261)
			var tile := Vector2(rng.randi_range(0,2),rng.randi_range(0,2))
			var light := (.51+.504*f)*rng.randf_range(.79,1.24)
			for k in 3:
				var t := k*.5
				var center := origin+span*(out*t-Vector3.UP*(.213*t*t))
				for edge: int in [-1,1]:
					var point := center+span*.424*edge*half
					var coord := (tile+Vector2(.50+.487*edge,.989-.978*t))/3.
					_v(st,point,coord,light*(.83+.17*t),f*.81+t*.16)
				if k>0: _quad(st,index-2)
				index += 2
	st.generate_normals()
	return st.commit()

static func _spine(t: float) -> Vector3:
	return Vector3(.051*t*t+.009*sin(4.6*t),.657*t-.889*t*t,t)

static func _frond() -> ArrayMesh:
	# Each pair of pinnae spirals and bends away from the central rachis.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index := 0
	for i in 13:
		var t := i/12.
		for side: int in [-1,1]:
			_v(st,_spine(t)+Vector3.RIGHT*side*(.014-.012*t),Vector2(.969,1.-t),.56+t*.44,t)
		if i>0: _quad(st,index-2)
		index += 2
	for side: int in [-1,1]:
		for i in 8:
			var t := .049+i*.107
			var len := (.084+.114*sin(t*PI))*(.92+.19*sin(i*3.439+side))
			for j in 3:
				var s := j/2.
				for end: int in [0,1]:
					var b := t+.113*end
					var advance := (.08+b*.069)*s
					var point := _spine(b+advance)
					point += Vector3(side*len*s,.051*sin(s*PI)-len*s*s*.72+.06*s*sin(i*1.77+side),0)
					_v(st,point,Vector2(.904*end,1.-s),.586+.296*b+.174*s,b+s*.064)
				if j>0: _quad(st,index-2)
				index += 2
	st.generate_normals()
	return st.commit()

static func _trunk() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const FACES := 15
	for i in 36:
		var t := i/35.
		var size := .414+.067*(1.-t)+.159*pow(1.-t,9)+.153*pow(t,10)+.015*cos(i*2.397)
		for j in FACES+1:
			var a := TAU*j/FACES
			var r := size*(1.+.027*cos(6.*a+i*.614)+.046*sin(a*4.+t*9.11))
			var y := t+.0032*sin(a*2.0+i*.753)*sin(t*PI)
			var point := Vector3(r*cos(a)+sin(t*PI)*.194,y,r*sin(a)+sin(t*TAU)*.115)
			st.set_uv(Vector2(float(j)/FACES,1.-t))
			st.add_vertex(point)
			if j<FACES and i>0: _quad(st,(i-1)*(FACES+1)+j,FACES+1)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()
