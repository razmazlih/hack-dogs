extends RefCounted
## Small-scale hardware. Geometry is expressed in a facade's local frame.
## The separate seed preserves the placement of every interactive device.
const Geometry = preload("res://world/geometry.gd")
const Devices = preload("res://world/devices.gd")
const DARK := Color("232526")
const IRON := Color("555752")
const BRASS := Color("b49967")
const COPPER := Color("8b6451")
const SILVER := Color("c6c1b8")
const WHITE := Color("eee5d1")
const RUST := Color("b6613a")
const Showcases = preload("res://world/showcases.gd")
var cases: Showcases
var g: Geometry
var d: Devices
var rng := RandomNumberGenerator.new()

func _init(builder: Geometry, network: Devices) -> void:
	g = builder
	d = network
	rng.seed = 61504
	cases=Showcases.new(g)
	var roller := ShaderMaterial.new()
	roller.shader = preload("res://world/roller_door.gdshader")
	roller.set_shader_parameter("chips",preload("res://art/world/sand.webp"))
	roller.set_shader_parameter("names",preload("res://art/world/signs.webp"))
	roller.set_shader_parameter("mural",preload("res://art/world/mural.webp"))
	g.materials["slats"] = roller
	g._meshes["curtain"] = _steel_curtain()

func shop(x: float, w: float, accent: Color, tile: int) -> void:
	g.push(Vector3(x,0,0))
	# An offset glazed entry, a transom, a lock and a bent pull handle.
	var side := -1. if tile%3==0 else 1.
	var metal := IRON if tile%4 else BRASS
	var entrance := side*(w*.196-.56)
	cases.build(tile,side,w,accent)
	for s: int in [-1,1]:
		var post := entrance+s*.548
		g.box(Vector3(post,1.23,.025),Vector3(.062,2.42,.113),metal,"alloy",Basis.IDENTITY,76)
		# Skirting is interrupted by the swinging panel.
		var edge := w*.5*s
		g.box(Vector3((edge+post)*.5,.169,.04),Vector3(absf(edge-post),.338,.146),accent,"timber")
		g.box(Vector3((edge+post)*.5,.34,.075),Vector3(absf(edge-post),.047,.167),metal,"alloy",Basis.IDENTITY,76)
	g.box(Vector3(entrance,.058,.03),Vector3(1.08,.115,.116),metal,"alloy",Basis.IDENTITY,76)
	g.box(Vector3(entrance,2.44,.05),Vector3(1.15,.091,.149),metal,"alloy",Basis.IDENTITY,76)
	g.box(Vector3(entrance,.025,.195),Vector3(1.21,.042,.436),Color("79776b"),"cement",Basis.IDENTITY,76)
	var lock_x := entrance-.435*side
	g.round_post(Vector3(lock_x,1.061,.156),.028,.473,SILVER,"alloy",Basis.IDENTITY,44)
	for s: int in [-1,1]:
		g.rod(Vector3(lock_x,1.061+s*.21,.055),Vector3(lock_x,1.061+s*.21,.159),.024,metal,"alloy",44)
	g.box(Vector3(lock_x,.763,.09),Vector3(.07,.092,.05),metal,"alloy",Basis.IDENTITY,44)
	# Inside-facing safety band, push stickers and a hanging placard.
	g.box(Vector3(entrance,1.244,-.019),Vector3(1,.031,.007),WHITE,"plain",Basis.IDENTITY,44)
	for j in rng.randi_range(1,3):
		var ink: Color = [Color("d5b768"),Color("68949a"),Color("bb694c")][j]
		g.box(Vector3(entrance+.39*side,1.49-j*.108,-.018),Vector3(.148,.083,.009),ink,"plain",Basis.IDENTITY,44)
	if rng.randf()<.69:
		var placard := entrance+side*.024
		g.box(Vector3(placard,1.71,.009),Vector3(.51,.174,.044),accent,"timber",Basis(Vector3.BACK,.041),44)
		g.face(Vector3(placard,1.71,.034),.476,.144,tile,"sign",Basis(Vector3.BACK,.041),44)
		for s in [-1,1]:
			g.rod(Vector3(placard+.192*s,1.80,.014),Vector3(placard,2.056,.024),.009,IRON,"alloy",44)
	if tile%3!=2:
		# Projecting double-sided sign perpendicular to the street.
		var pole := (w*.5-.049)*side
		g.box(Vector3(pole,3.74,.584),Vector3(.081,.09,1.188),DARK,"alloy",Basis.IDENTITY,76)
		g.box(Vector3(pole,3.325,.794),Vector3(.126,.542,.947),IRON,"alloy",Basis.IDENTITY,76)
		for s in [-1,1]:
			g.face(Vector3(pole+.067*s,3.32,.791),.912,.394,tile,"lit_sign",Basis(Vector3.UP,s*PI/2.),76)
	if rng.randf()<.54:
		var px := -side*(w*.5-.48)
		g._add("clay","cement",Vector3(px,0,.292),Vector3.ONE*.96,RUST,Basis.IDENTITY,62)
		g._add("soil","sand",Vector3(px,.401,.292),Vector3(.447,.033,.447),DARK,Basis.IDENTITY,62)
		g.shrub(Vector3(px,.395,.292),rng.randf_range(.51,1.02),Color("b8d49a"))
	if rng.randf()<.67:
		var light: Color = [Color("ffce87"),Color("ffeeac"),Color("bce8f0"),Color("ffc497")][tile%4]
		g.box(Vector3(0,2.73,.099),Vector3(w*.74,.067,.213),DARK,"alloy",Basis.IDENTITY,76)
		g.box(Vector3(0,2.677,.109),Vector3(w*.72,.039,.129),WHITE,"glow",Basis.IDENTITY,76)
		d.add_light(Vector3(0,2.34,.471),1.04,5.24,light)
	g.pop()

# Static shop fronts only. The motorised gates have their own collision,
# power and movement code in devices.gd.
func shutters(x: float, w: float, tile: int) -> void:
	g.push(Vector3(x,0,0))
	var pos := g.frame.origin
	var style := absi(hash(pos))%5
	var finish := 0 if style==0 else 1
	if pos.x< -40. and absf(g.frame.basis.z.z)>.85 and (style%2==0 or absf(pos.z)<24.):
		finish=2
	var paint: Color = [SILVER,Color("74796e"),Color("598183"),Color("aa997b"),Color("8593a2")][style]
	paint.a = (tile+64*finish)/255.
	g._add("curtain","slats",Vector3(0,.01,.105),Vector3(w-.097,3.21,1.),paint,Basis.IDENTITY,0)
	for s: int in [-1,1]:
		g.box(Vector3(s*(w*.5-.038),1.89,.146),Vector3(.099,3.39,.117),IRON,"alloy",Basis.IDENTITY,76)
		g.box(Vector3(s*(w*.5-.037),.289,.212),Vector3(.115,.109,.069),BRASS,"alloy",Basis.IDENTITY,44)
		var pull := Vector3(s*w*.219,.457,.172)
		g.box(pull,Vector3(.274,.033,.032),DARK,"alloy",Basis.IDENTITY,44)
		for k in [-1,1]:
			g.box(pull+Vector3(.119*k,0.,-.043),Vector3(.031,.027,.096),IRON,"alloy",Basis.IDENTITY,44)
	g.box(Vector3(0,.088,.129),Vector3(w-.102,.09,.072),IRON,"alloy",Basis.IDENTITY,76)
	g.box(Vector3(0,.211,.177),Vector3(.142,.164,.046),SILVER,"alloy",Basis.IDENTITY,44)
	g.box(Vector3(0,.21,.205),Vector3(.019,.043,.019),DARK,"alloy",Basis.IDENTITY,44)
	if rng.randf()<.49:
		var tile_no := 8+rng.randi_range(0,2)
		var cell := Color((tile_no%4)/3.,floori(tile_no/4.)/3.,1.)
		var face := Basis(Vector3.BACK,-.067)
		var anchor := Vector3(-w*.414,1.361,.154)
		g._add("face","print",anchor,Vector3(.395,.486,1.),cell,face,44)
		g.box(anchor+Vector3.UP*.221,Vector3(.134,.042,.009),WHITE,"plain",face,44)
	g.pop()

static func _steel_curtain() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STRIPS := 33
	var n := 0
	# Each upper edge hooks over the next slat. UV2.x stores the cavity shadow.
	for j in STRIPS:
		for p: Vector3 in [Vector3(0.,.004,.62),Vector3(.143,.022,.88),
				Vector3(.79,.013,1.),Vector3(.942,.0,.82)]:
			var y := (j+p.x)/STRIPS
			for edge: int in [-1,1]:
				st.set_uv(Vector2(.5+.5*edge,1.-y))
				st.set_uv2(Vector2(p.z,0.))
				st.add_vertex(Vector3(.5*edge,y,p.y))
			if n>0:
				for k in [n-2,n,n-1,n,n+1,n-1]: st.add_index(k)
			n+=2
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

func pipes(span: float, height: float) -> void:
	var left := span*(-.494 if rng.randf()>.42 else .493)
	var h := height-3.964
	if h<1.1: return
	var tint := SILVER if rng.randf()>.38 else COPPER
	g.push(Vector3(left,3.873,.181))
	g.round_post(Vector3(0,h*.5,0),.123,h,tint,"alloy",Basis.IDENTITY,95)
	g.rod(Vector3(0,h,0),Vector3(0,h+.14,-.24),.124,tint,"alloy",95)
	g.round_post(Vector3(0,-1.794,.152),.128,3.37,tint,"alloy",Basis.IDENTITY,76)
	g.rod(Vector3(0,.135,0),Vector3(0,-.141,.152),.129,tint,"alloy",76)
	g.rod(Vector3(0,-3.445,.152),Vector3(0,-3.729,.295),.131,tint,"alloy",44)
	for level in range(-1,ceili(h/3.12)):
		var y := level*3.12+.506
		var z := .152 if level<0 else 0.
		g.round_post(Vector3(0,y,z),.156,.111,IRON,"alloy",Basis.IDENTITY,76)
		g.box(Vector3(0,y,z-.104),Vector3(.172,.031,.206),IRON,"alloy",Basis.IDENTITY,44)
	g.pop()
	# Riser and a few insulated wires on the oldest masonry.
	if rng.randf()<.59: return
	g.push(Vector3(0,4.202,.159))
	for line in 2:
		var a := Vector3(-span*.491,.21+line*.107,0)
		for n in range(1,15):
			var t := n/14.
			var b := Vector3(span*.982*(t-.5),.21+line*.10-(.29+.081*line)*absf(sin(t*2.*PI)),.143*sin(t*TAU))
			b.y -= .11*sin(t*PI)
			var rise := (b-a).normalized()
			g.box(a.lerp(b,.5),Vector3(.023,a.distance_to(b),.023),DARK,"alloy",Basis(Quaternion(Vector3.UP,rise)),76)
			a = b
	g.pop()

func sill(x: float, y: float, w: float, h: float, balcony: bool) -> void:
	g.push(Vector3(x,y,.033))
	# Extruded reveals and roller housings produce a moving shadow at the top.
	var trim := WHITE if rng.randf()<.61 else IRON
	for s: int in [-1,1]:
		g.box(Vector3(s*.5*w,0,.063),Vector3(.086,h+.121,.127),trim,"alloy",Basis.IDENTITY,76)
	g.box(Vector3(0,h*.5,.084),Vector3(w+.125,.145,.205),trim,"alloy",Basis.IDENTITY,76)
	if not balcony and rng.randf()<.36:
		var drop := rng.randf_range(.16,h*.90)
		g.box(Vector3(0,(h-drop)*.5,.076),Vector3(w-.062,drop,.061),Color("b7ada0"),"roller",Basis.IDENTITY,96)
		g.box(Vector3(0,h*.5-drop,.078),Vector3(w-.065,.049,.089),trim,"alloy",Basis.IDENTITY,76)
	g.pop()

func balcony_detail(x: float, y: float, w: float, stripe: Color) -> void:
	g.push(Vector3(x,y,0))
	if rng.randf()<.34:
		var p := Vector3(-w*.244,1.06,1.372)
		g.box(p,Vector3(1.062,.264,.291),Color("884127"),"cement",Basis.IDENTITY,76)
		g.box(p+Vector3.UP*.131,Vector3(1.118,.051,.343),RUST,"cement",Basis.IDENTITY,76)
		for s: int in [-1,1]:
			var turn := Basis(Vector3.UP,s*.356)
			g._add("ivy","ivy",p+Vector3(.286*s,.153,.137),Vector3(.799,.618,.52),Color("cee4ad"),turn,76)
			g.shrub(p+Vector3(.244*s,.148,0),.42,Color("c4d497"))
		# Flower heads in clusters, irregular heights.
		var pigment: Color = [Color("f05384"),Color("f29684"),Color("fff2c9")][rng.randi()%3]
		for n in 9:
			var pos := p+Vector3(rng.randf_range(-.476,.395),rng.randf_range(.296,.453),.115)
			g._add("grit","plain",pos,Vector3(.111,.086,.123)*rng.randf_range(.67,1.14),pigment,Basis.IDENTITY,44)
	elif rng.randf()<.14:
		# A striped retractable canopy.
		for n in 8:
			var col := stripe if n%2==0 else WHITE
			g.box(Vector3((n-3.5)*w/8.,2.637,.642),Vector3(w/8.,.041,1.367),col,"plaster",Basis(Vector3.RIGHT,.26),76)
			g.box(Vector3((n-3.5)*w/8.,2.38,1.281),Vector3(w/8.,.171,.051),col,"plaster",Basis.IDENTITY,76)
		for s: int in [-1,1]:
			var sx := s*(w*.5-.083)
			g.rod(Vector3(sx,1.806,.076),Vector3(sx,2.413,1.275),.033,IRON,"alloy",76)
	g.pop()


# The rail is just behind the flower boxes. A separate stream keeps the
# balconies, road layout and device locations independent of each clothesline.
func laundry(x: float, y: float, w: float) -> void:
	var dyes := [WHITE,Color("9ab6c3"),Color("994745"),Color("426474"),Color("d9ae74")]
	var linen := RandomNumberGenerator.new()
	linen.seed = hash(g.frame*Vector3(x,y,0))
	g.push(Vector3(x,y+1.96,1.046))
	var half := w*.46
	for side: int in [-1,1]:
		g.box(Vector3(side*half,-.475,0),Vector3(.031,.976,.027),IRON,"alloy",Basis.IDENTITY,76)
		var a := Vector3(side*half,0,0)
		var b := Vector3(0,-.097,0)
		g.box(a.lerp(b,.5),Vector3(a.distance_to(b),.013,.014),DARK,"alloy",Basis(Vector3.BACK,side*atan(.097/half)),76)
	for i in range(-1,2):
		if i!=0 and linen.randf()<.18: continue
		var shirt := linen.randf()<.49
		var span := linen.randf_range(.59,.73)
		var length := linen.randf_range(.55,.69) if shirt else linen.randf_range(.72,.96)
		var dx := i*.84+linen.randf_range(-.042,.042)
		var p := Vector3(dx,-.097*(1.-absf(dx)/half),0.)
		var slope := Basis(Vector3.BACK,signf(dx)*atan(.097/half))
		var shade: Color = dyes[linen.randi()%dyes.size()]
		g._add("shirt" if shirt else "towel","cotton",p,Vector3(span,length,1.),shade,slope,76)
		for side: int in [-1,1]:
			var hook := side*span*(.312 if shirt else .435)
			g.box(p+slope*Vector3(hook,-.01,.003),Vector3(.023,.064,.034),COPPER,"timber",slope,44)
	g.pop()
