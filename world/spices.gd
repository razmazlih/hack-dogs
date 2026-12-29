extends RefCounted
## The grocer has roll-top sacks and tins, loose spices, brass scoops and
## suspended strings of dried chillies. Positions are local to the stall.
const Geometry = preload("res://world/geometry.gd")
const LINEN := Color("cfa679")
const COPPER := Color("bd8256")
const BRASS := Color("cca358")
const WALNUT := Color("6e4129")
const PAPRIKA := Color("c7421d")
const TURMERIC := Color("e6a123")
const SUMAC := Color("76212c")
const ZAATAR := Color("829137")
const CUMIN := Color("a46129")
const COLOURS := [PAPRIKA,TURMERIC,SUMAC,ZAATAR,CUMIN]
var g: Geometry

func build(builder: Geometry) -> void:
	g = builder
	g._meshes["hessian"] = _revolve([Vector2(.373,0.),Vector2(.489,.09),
		Vector2(.517,.42),Vector2(.479,.779),Vector2(.505,.81),
		Vector2(.504,.954),Vector2(.483,1.),Vector2(.438,.997),
		Vector2(.426,.93),Vector2(.409,.713)],true)
	g._meshes["spices"] = _revolve([Vector2(.491,.0),Vector2(.472,.12),
		Vector2(.377,.29),Vector2(.217,.63),Vector2(.118,.893),
		Vector2(.041,.975),Vector2(.0,1.)],false)
	g._meshes["chilli"] = _pepper()
	# The front row sits on the counter. A second, raised row uses copper tins.
	for i in 7:
		var p := Vector3((i-3)*.644,1.012,1.211)
		g._add("hessian","cotton",p,Vector3(.588,.267,.57),LINEN.darkened(.06*(i%3)),Basis(Vector3.UP,i*2.41),66)
		_fill(p+Vector3.UP*.22,.49,.197+.026*(i%4),i)
		var bin := p+Vector3(-.033,.212,-.458)
		g.round_post(bin,.334,.422,COPPER,"alloy",Basis.IDENTITY,66)
		for s in [-1,1]:
			g.round_post(bin+Vector3.UP*.19*s,.352,.028,BRASS,"alloy",Basis.IDENTITY,66)
		_fill(bin+Vector3.UP*.205,.33,.172,i+3)
	# Match the old crate footprints exactly, including the spaces between them.
	for i in 3:
		var p := Vector3((i-1)*1.878,0.,2.03)
		var height := .477+.057*i
		g._add("hessian","cotton",p,Vector3(.768,height,.697),LINEN.darkened(.059*i),Basis(Vector3.UP,i*2.41),66)
		_fill(p+Vector3.UP*height*.862,.631,.341-.027*i,4-i*2)
		g.collider(p+Vector3.UP*.22,Vector3(.88,.44,.718))
		g.shade(p,1.31,1.29,.57)
		g.shade(p,.93,.91,.51)
	g.face(Vector3(0,.679,1.571),1.441,.36,6,"sign",Basis.IDENTITY,66)
	for column in 3:
		var top := Vector3(1.59+column*.258,2.784,1.933+.07*sin(column*2.4))
		var length := .861-.126*column
		g.rod(top,top-Vector3.UP*length,.017,LINEN,"plain",44)
		for i in 16:
			var turn := Basis(Vector3.UP,i*2.4+column)*Basis(Vector3.RIGHT,-.32-.29*sin(i*1.45))
			var at := top-Vector3.UP*(.183+(length-.182)*i/15.)
			var red := Color("b8251b").lerp(Color("e64716"),.5+.47*cos(i*1.71+column))
			g._add("chilli","plain",at,Vector3.ONE*(.973+.115*cos(i*.745)),red,turn,44)

func _fill(at: Vector3, w: float, rise: float, index: int) -> void:
	g._add("spices","sand",at,Vector3(w,rise,w),COLOURS[index%5],Basis(Vector3.UP,index*2.45),66)
	if w<.4 or index%2==1: return
	var pivot := at+Vector3(w*.239,rise*.47,w*.119)
	var end := pivot+Vector3(.132,.151,.052)
	g.rod(pivot,end,.039,BRASS,"alloy",44)
	g.rod(end-Vector3(.043,.051,.017),end+Vector3(.058,.071,.022),.051,WALNUT,"timber",44)
	g._add("ball","alloy",pivot,Vector3(.151,.042,.105),BRASS,Basis(Vector3.BACK,.52),44)

static func _revolve(profile: Array[Vector2], cloth: bool) -> ArrayMesh:
	const SIDES := 24
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in profile.size():
		for i in SIDES+1:
			var u := float(i)/SIDES
			var a := TAU*u
			var t := profile[row].y
			var crush := .047*sin(a*5.+t*4.1)+.034*cos(a*9.-t*3.2)
			var r := profile[row].x*(1.+crush)
			var p := Vector3(cos(a)*r,t*(1.+.038*cos(a*4.)),sin(a)*r)
			if not cloth:
				p.x += .072*t*t
				p.y = t*(1.-.054*sin(a*4.)*(1.-t))
			st.set_uv(Vector2(u*3.,1.-t))
			st.set_uv2(Vector2(5.,0.))
			st.add_vertex(p)
			if i>0 and row>0:
				var n := (row-1)*(SIDES+1)+i-1
				for k in [n,n+1,n+SIDES+1]: st.add_index(k)
				if profile[row].x>0.:
					for k in [n+SIDES+1,n+1,n+SIDES+2]: st.add_index(k)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

static func _pepper() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 7
	for row in 7:
		var t := row/6.
		var radius := [.003,.009,.036,.033,.025,.015,.001][row] as float
		for i in SIDES:
			var a := TAU*i/SIDES
			var offset := Vector3(.064*t*t,-.233*t,.065*sin(t*2.54))
			st.set_color(Color("65aa43") if row<2 else Color.WHITE)
			st.add_vertex(offset+Vector3(cos(a),0.,sin(a))*radius)
			if row==0: continue
			var n := (row-1)*SIDES+i
			var m := (row-1)*SIDES+(i+1)%SIDES
			for k in [n,n+SIDES,m,m,n+SIDES,m+SIDES]: st.add_index(k)
	st.generate_normals()
	return st.commit()
