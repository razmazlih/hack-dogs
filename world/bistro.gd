extends RefCounted
## Promenade seating. One tubular frame is instanced at every seat. The cafe
## umbrellas share the bathing beach's cotton and the geometry of each rib.
const Geometry = preload("res://world/geometry.gd")
const BeachProps = preload("res://world/beach_props.gd")
const Market = preload("res://world/market.gd")
const TEAK := Color("b97c47")
const ENAMEL := Color("305353")
const BRASS := Color("b69260")
const IVORY := Color("f7eacf")
var g: Geometry
var cafe: Market

func _init(builder: Geometry, shop: Market) -> void:
	g = builder
	cafe = shop
	g._meshes["bentwood"] = _chair_frame()
	g._meshes["coffee"] = _cup()
	g.materials["glaze"] = g._base(.235)
	var steam := ShaderMaterial.new()
	steam.shader = preload("res://world/steam.gdshader")
	g.materials["steam"] = steam
	var disc := CylinderMesh.new()
	disc.height = 1.
	disc.radial_segments = 32
	disc.rings = 0
	g._meshes["bistro"] = disc

func table(p: Vector3, yaw: float, covered: bool) -> void:
	g.push(p,yaw)
	g._add("bistro","timber",Vector3.UP*.772,Vector3(1.02,.063,1.02),TEAK,Basis.IDENTITY,105)
	g._add("bistro","alloy",Vector3.UP*.739,Vector3(1.031,.029,1.031),BRASS,Basis.IDENTITY,105)
	for rim: Vector3 in [Vector3(.029,.571,.058),Vector3(.076,.277,.073),
			Vector3(.138,.164,.064),Vector3(.407,.094,.512),Vector3(.67,.181,.066),Vector3(.71,.433,.053)]:
		g.round_post(Vector3.UP*rim.x,rim.y,rim.z,ENAMEL,"alloy",Basis.IDENTITY,105)
	g.collider(Vector3.UP*.4,Vector3(.96,.8,.96))
	g.shade(Vector3.ZERO,2.31,2.31,.38)
	g.shade(Vector3.ZERO,.94,.94,.6)
	for side: int in [-1,1]:
		g.push(Vector3(.43*side,0,.84*side),(.48 if side==1 else PI+.3))
		_seat()
		g.pop()
	_serve(covered and absf(p.z)<16.)
	if covered: _canopy(Color("377775") if p.z>0. else Color("bd6846"))
	g.pop()

func _serve(fresh: bool) -> void:
	var at := Vector3(-.171,.804,-.156)
	g._add("coffee","glaze",at,Vector3.ONE,Color.WHITE,Basis.IDENTITY,34)
	g.rod(at+Vector3(.117,.036,.065),at+Vector3(.057,.034,-.108),.008,IVORY,"alloy",34)
	g.ball(at+Vector3(.052,.034,-.118),Vector3(.034,.009,.057),IVORY,"alloy",34)
	var spot := Vector3(.201,.838,.105)
	g._add("bistro","glaze",spot-Vector3.UP*.023,Vector3(.246,.022,.246),IVORY,Basis.IDENTITY,34)
	cafe.cookie(spot,.024)
	var paper := Basis(Vector3.UP,.26)*Basis(Vector3.RIGHT,-PI/2)
	cafe.print_at(Vector3(.21,.806,-.183),.213,.283,8+cafe.rng.randi_range(0,2),paper,34)
	if fresh:
		g._add("face","steam",at+Vector3.UP*.285,Vector3(.256,.32,1.),Color.WHITE,Basis.IDENTITY,8)

# Throw the saucer and cup as a pair. Each ring stores the radius and height
# of the clay profile. Turn the lip inwards and finish at the crema.
static func _cup() -> ArrayMesh:
	const SIDES := 24
	const COFFEE := Color("412819")
	const CREMA := Color("c98c4d")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile: Array[Vector2] = [
		Vector2(.058,.0),Vector2(.083,.003),Vector2(.144,.026),Vector2(.147,.031),
		Vector2(.142,.034),Vector2(.075,.017),Vector2(.04,.017),
		Vector2(.042,.022),Vector2(.041,.03),Vector2(.062,.055),Vector2(.069,.091),
		Vector2(.068,.124),Vector2(.066,.13),Vector2(.062,.131),Vector2(.06,.128),
		Vector2(.06,.121),Vector2(.054,.12),Vector2(.048,.12)]
	var dyes := [IVORY,IVORY,IVORY,BRASS,IVORY,IVORY,IVORY,Market.AZURE,Market.AZURE,
		Market.AZURE,Market.AZURE,Market.AZURE,IVORY,IVORY,IVORY,CREMA,CREMA,COFFEE]
	for j in profile.size():
		var tangent := profile[mini(j+1,profile.size()-1)]-profile[maxi(0,j-1)]
		st.set_color(dyes[j])
		for i in SIDES:
			var radial := Vector3(cos(TAU*i/SIDES),0.,sin(TAU*i/SIDES))
			st.set_normal((radial*tangent.y-Vector3.UP*tangent.x).normalized())
			st.add_vertex(radial*profile[j].x+Vector3.UP*profile[j].y)
			var a := SIDES*j+i
			var b := SIDES*j+(i+1)%SIDES
			if j>0:
				for k in [a-SIDES,b-SIDES,a,a,b-SIDES,b]: st.add_index(k)
			if j==profile.size()-1:
				for k in [a,b,SIDES*profile.size()]: st.add_index(k)
	st.set_normal(Vector3.UP)
	st.add_vertex(Vector3.UP*.12)
	st.set_color(Market.AZURE)
	var handle: Array[Vector3] = []
	for i in 13:
		var a := -2.31+i*.357
		handle.append(Vector3(.067+.036*cos(a),.077+.035*sin(a),0.))
	_tube(st,SIDES*profile.size()+1,handle,Vector3.BACK,.008)
	return st.commit()

func _seat() -> void:
	g._add("bentwood","alloy",Vector3.ZERO,Vector3.ONE,ENAMEL,Basis.IDENTITY,105)
	# Curved back, narrow slats and bronze fixings.
	for i in range(-2,3):
		var width := .498-.021*i*i
		var dye := TEAK.darkened(.043*(i+2))
		g.box(Vector3(0,.456,.082*i),Vector3(width,.045,.074),dye,"timber",Basis.IDENTITY,76)
		var x := .082*i
		var twist := Basis(Vector3.UP,x*1.68)*Basis(Vector3.RIGHT,.128)
		var p := Vector3(x,.768,.273-.82*x*x)
		g.box(p,Vector3(.079,.144-.011*i*i,.029),dye,"timber",twist,76)
		g.box(p-twist.z*.016,Vector3(.016,.016,.006),BRASS,"alloy",twist,44)
	g.collider(Vector3.UP*.43,Vector3(.52,.86,.54))
	g.shade(Vector3.ZERO,.823,.848,.38)

func _canopy(tint: Color) -> void:
	var top := Vector3.UP*2.842
	g.round_post(Vector3.UP*1.82,.052,2.042,BRASS,"alloy",Basis.IDENTITY,105)
	g.round_post(Vector3.UP*.819,.102,.033,ENAMEL,"alloy",Basis.IDENTITY,66)
	g.round_post(top+Vector3.UP*.034,.104,.095,BRASS,"alloy",Basis.IDENTITY,105)
	g.round_post(top-Vector3.UP*.627,.107,.121,ENAMEL,"alloy",Basis.IDENTITY,66)
	g._add("parasol","cotton",top,Vector3.ONE,tint,Basis.IDENTITY,105)
	for rib in 12:
		var angle := TAU*rib/12.
		var middle := top+BeachProps._gore(angle,.469,0.)-Vector3.UP*.032
		var edge := top+BeachProps._gore(angle,1.,0.)-Vector3.UP*.01
		_rail(top-Vector3.UP*.024,middle,.02)
		_rail(middle,edge,.021)
		_rail(top-Vector3.UP*.627,middle,.015)

func _rail(a: Vector3, b: Vector3, diameter: float) -> void:
	var align := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	g._add("spar","alloy",a.lerp(b,.5),Vector3(diameter,a.distance_to(b),diameter),IVORY,align,66)

# Sweep an open tube with the frame normal kept in the plane of the bend.
# The first and last rings terminate inside a foot, seat or adjacent tube.
static func _tube(st: SurfaceTool, start: int, points: Array[Vector3], plane: Vector3, radius: float) -> int:
	const SIDES := 7
	for j in points.size():
		var shaft := (points[mini(points.size()-1,j+1)]-points[maxi(0,j-1)]).normalized()
		var radial := shaft.cross(plane).normalized()
		var across := radial.cross(shaft)
		var base := start+SIDES*j
		for i in SIDES:
			var a := i*TAU/SIDES
			var normal := radial*cos(a)+across*sin(a)
			st.set_normal(normal)
			st.add_vertex(points[j]+normal*radius)
			if j==0: continue
			var next := base+(i+1)%SIDES
			for k in [base+i-SIDES,next-SIDES,base+i,base+i,next-SIDES,next]: st.add_index(k)
	return start+SIDES*points.size()

static func _chair_frame() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hoop: Array[Vector3] = [Vector3(-.227,0.,.216),Vector3(-.19,.409,.169),Vector3(-.22,.694,.221)]
	for i in 13:
		var angle := PI*i/12.
		hoop.append(Vector3(-.224*cos(angle),.749+.163*sin(angle),.236+.069*sin(angle)))
	hoop.append_array([Vector3(.22,.694,.221),Vector3(.19,.409,.169),Vector3(.227,0.,.216)])
	var count := _tube(st,0,hoop,Vector3.BACK,.018)
	for side: int in [-1,1]:
		count = _tube(st,count,[Vector3(.229*side,0.,-.206),Vector3(.193*side,.372,-.165),
			Vector3(.189*side,.414,-.146),Vector3(.19*side,.414,.18)],Vector3.RIGHT,.019)
		count = _tube(st,count,[Vector3(.207*side,.194,-.182),Vector3(.207*side,.194,.19)],Vector3.RIGHT,.012)
	for z in [-.14,.14]:
		count = _tube(st,count,[Vector3(-.19,.422,z),Vector3(.19,.422,z)],Vector3.UP,.021)
	count = _tube(st,count,[Vector3(-.207,.194,.04),Vector3(.207,.194,.04)],Vector3.UP,.011)
	count = _tube(st,count,[Vector3(-.22,.739,.222),Vector3(0,.739,.253),Vector3(.22,.739,.222)],Vector3.UP,.013)
	return st.commit()
