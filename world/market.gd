extends RefCounted
## Fixtures, menus and service details local to the market and beach cafes.
const Geometry = preload("res://world/geometry.gd")
const PrintShop = preload("res://world/market.gdshader")
const BRASS := Color("c09959")
const IRON := Color("494442")
const STEEL := Color("aba798")
const OAK := Color("91562d")
const HONEY := Color("cc974d")
const PINE := Color("d5b282")
const AZURE := Color("23625d")
const PAPER := Color("f2e3bd")
const COFFEE := Color("41291a")
var g: Geometry
var rng := RandomNumberGenerator.new()

func _init(builder: Geometry) -> void:
	g = builder
	rng.seed = 71083
	var mat := ShaderMaterial.new()
	mat.shader = PrintShop
	mat.set_shader_parameter("page",preload("res://art/world/market/lettering.webp"))
	mat.set_shader_parameter("biscuit",preload("res://art/world/market/CookieSet003_Color.jpg"))
	g.materials["print"] = mat
	g._meshes["wicker"] = _pendant()

func print_at(at: Vector3, w: float, h: float, tile: int, rot := Basis.IDENTITY, limit := 44) -> void:
	var cell := Color((tile%4)/3.,floori(tile/4.)/3.,1.)
	g._add("face","print",at,Vector3(w,h,1),cell,rot,limit)

func menu(tile: int) -> void:
	var wood := Basis(Vector3.RIGHT,-.19)
	var which := 0 if tile==1 else (1 if tile in [3,11] else 3)
	print_at(Vector3(0,.61,.096),.717,.925,which,wood,66)
	for side: int in [-1,1]:
		g.box(Vector3(0,.61+side*.487,.067-side*.094),Vector3(.84,.064,.062),OAK,"timber",wood,66)
		g.box(Vector3(.39*side,.32,-.126),Vector3(.024,.037,.413),IRON,"alloy",Basis.IDENTITY,44)
		g.box(Vector3(.387*side,.098,.086),Vector3(.083,.089,.067),IRON,"alloy",wood,66)

func stock(x: float, y: float, h: float, c: Color, index: int, tile: int) -> void:
	# Narrow necked flasks, lid bands, hand pasted labels and occasional gaps.
	if tile==2 and index in [0,1,2,8,9,10]: return
	if index in [2,9] and (int(y*50)+tile)%3==0: return
	var jam := h<.289
	var diameter := .225 if jam else .132
	var length := h*.88 if jam else h*.77
	var tint := c.darkened(.25 if jam else .41)
	var p := Vector3(x+rng.randf_range(-.025,.024),y+.044,-.502+rng.randf_range(-.048,.062))
	g.round_post(p+Vector3.UP*length*.5,diameter,length,tint,"glass",Basis.IDENTITY,66)
	if not jam:
		g.round_post(p+Vector3.UP*length,.117,.055,tint,"glass",Basis.IDENTITY,66)
		g.round_post(p+Vector3.UP*h*.882,.061,.25*h,tint.lightened(.11),"glass",Basis.IDENTITY,66)
	g.round_post(p+Vector3.UP*(length+.008 if jam else h),diameter*(1.04 if jam else .535),.032,HONEY,"alloy",Basis.IDENTITY,66)
	print_at(p+Vector3(0,length*.536,diameter*.517),diameter*.82,length*.66,12+((index/3+tile)%4),Basis.IDENTITY,44)

func dress(tile: int, hue: Color) -> void:
	# Rear wall shadow boards, irregular paint and the hollow behind the shelves.
	g.box(Vector3(0,1.738,-.876),Vector3(4.779,2.6,.051),hue.darkened(.38),"timber",Basis.IDENTITY,66)
	for j in range(-6,7):
		g.box(Vector3(j*.357,1.55,-.831),Vector3(.025,2.866,.047),hue.darkened(rng.randf_range(.17,.44)),"timber",Basis.IDENTITY,44)
	for side: int in [-1,1]:
		_cladding(side,tile,hue)
		for j in 6:
			var tint := hue.darkened(rng.randf_range(.094,.36))
			g.box(Vector3(2.386*side,1.417,j*.371-.672),Vector3(.052,2.42,.357),tint,"timber",Basis.IDENTITY,66)
		g.rod(Vector3(2.37*side,2.4,.968),Vector3(2.37*side,2.41,-.789),.061,HONEY,"alloy",66)
		g.rod(Vector3(2.311*side,1.764,-.465),Vector3(2.323*side,2.53,-.759),.031,IRON,"alloy",66)
		g.box(Vector3(2.238*side,1.634,-.799),Vector3(.061,1.96,.108),OAK,"timber",Basis.IDENTITY,66)
		g.box(Vector3(2.48*side,1.271,1.417),Vector3(.212,2.503,.068),hue.lightened(.12),"timber",Basis.IDENTITY,66)
		for j in 3:
			g.round_post(Vector3(2.57*side,.16+j*.048,2.55),.124,.023,HONEY,"alloy",Basis.IDENTITY,44)
		for y in [.154,.839]:
			g.box(Vector3(1.222*side,y,1.548),Vector3(2.289,.057,.062),OAK,"timber",Basis.IDENTITY,66)
			for j in range(4):
				g.box(Vector3(side*(.185+j*.638),y,1.581),Vector3(.018,.018,.009),IRON,"alloy",Basis.IDENTITY,44)
	# Connect the bulbs and open sign to the rail with wire and small brass sleeves.
	g.rod(Vector3(-2.513,2.754,2.26),Vector3(2.513,2.754,2.26),.027,IRON,"alloy",66)
	for j in range(-2,3):
		var covered := (tile in [1,2,3,5,6,11,19,28]) and (tile+j)%2==0
		var lamp := Vector3(j,2.426,2.26)
		if covered:
			lamp.y -= .153+.047*sin(tile+j*1.53)
			g._add("wicker","plain",lamp,Vector3.ONE,HONEY,Basis.IDENTITY,66)
		g.rod(Vector3(j,2.83,2.26),lamp+Vector3.UP*.049,.021,IRON,"plain",66)
		g.round_post(lamp+Vector3.UP*.088,.094,.089,HONEY,"alloy",Basis.IDENTITY,66)
		g.round_post(lamp+Vector3.UP*.173,.061,.129,IRON,"alloy",Basis.IDENTITY,66)
		g.ball(lamp,Vector3(.124,.18,.124),PAPER,"glow",83)
	g.box(Vector3(-1.42,2.26,-.022),Vector3(1.444,.421,.064),OAK,"timber",Basis.IDENTITY,66)
	for side: int in [-1,1]:
		g.rod(Vector3(-1.42+.56*side,2.417,0),Vector3(-1.42+.56*side,3.,0),.02,IRON,"alloy",66)
	var fruit := tile in [1,7,28]
	var sign_tile: int = {1:0,2:2,3:1,5:3,9:9,11:1,19:1,28:0}.get(tile,8)
	g.box(Vector3(1.711,2.248,-.058),Vector3(1.04,.91,.073),IRON,"timber",Basis.IDENTITY,66)
	print_at(Vector3(1.711,2.248,-.017),.973,.852,sign_tile,Basis.IDENTITY,66)
	for dx in [1.328,2.094]:
		g.rod(Vector3(dx,2.616,0),Vector3(dx,3.,0),.016,IRON,"alloy",66)
	var side_wall := Basis(Vector3.UP,PI*.5)
	print_at(Vector3(-2.339,1.683,.176),.633,.88,8+tile%3,side_wall*Basis(Vector3.BACK,-.075),44)
	print_at(Vector3(2.351,1.47,.463),.461,.612,8+(tile+1)%3,side_wall.inverse()*Basis(Vector3.BACK,.065),44)
	if fruit:
		_scale()
		for i in 5:
			var pos := Vector3((i-2)*.939,1.135,1.463)
			print_at(pos,.212,.113,4+i%4,Basis(Vector3.BACK,rng.randf_range(-.1,.1)),44)
			if i%2==0:
				print_at(Vector3(pos.x,.131,2.425),.22,.119,4+(4-i)%4,Basis(Vector3.BACK,.034),44)
	elif tile in [4,6]:
		_scale()
	elif tile==2:
		_pastries()
	elif tile in [3,11,19]:
		_coffee_station()

# Weathered board-and-batten siding, a dark shoe above the pavement and
# a framed notice on the public flank. The gable carries the shop name.
func _cladding(side: int, tile: int, hue: Color) -> void:
	for j in 11:
		var colour := hue.darkened(.079+.065*sin(j*2.71+tile))
		g.box(Vector3(side*2.631,1.19,.317*j-1.934),Vector3(.083,2.28,.302),colour,"timber",Basis.IDENTITY,66)
	for y in [.121,2.254,3.013]:
		g.box(Vector3(side*2.671,y,-.351),Vector3(.119,.116,3.57),OAK.darkened(.27),"timber",Basis.IDENTITY,66)
	for z in [-2.039,1.379]:
		g.box(Vector3(side*2.693,1.201,z),Vector3(.089,2.328,.134),hue.lightened(.121),"timber",Basis.IDENTITY,66)
	g.box(Vector3(side*2.635,2.68,-.01),Vector3(.061,.776,2.922),IRON,"alloy",Basis.IDENTITY,66)
	var turn := Basis(Vector3.UP,side*PI*.5)
	g.face(Vector3(side*2.673,2.68,-.01),2.84,.71,tile,"sign",turn)
	if (tile+side)%3==0:
		print_at(Vector3(side*2.679,1.57,-.07),.856,.978,8+tile%3,turn*Basis(Vector3.BACK,.044),44)
		print_at(Vector3(side*2.684,1.066,.537),.397,.467,8+(tile+1)%3,turn*Basis(Vector3.BACK,-.056),44)
		return
	var card: int = {1:0,2:2,3:1,5:3,9:9,11:1,19:1}.get(tile,8)
	g.box(Vector3(side*2.71,1.427,.129),Vector3(.092,1.17,1.073),OAK,"timber",Basis.IDENTITY,66)
	print_at(Vector3(side*2.761,1.427,.129),.977,1.076,card,turn,66)
	for y in [.891,1.962]:
		g.box(Vector3(side*2.755,y,.129),Vector3(.044,.041,1.044),BRASS,"alloy",Basis.IDENTITY,44)

# The bulb remains visible through the gaps in the shade, and uses the
# shared city emission material so a blackout reaches all five fittings.
static func _pendant() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RIBS := 15
	var n := 0
	for ring: Vector3 in [Vector3(.106,.071,.021),Vector3(.009,.164,.011),Vector3(-.062,.182,.018)]:
		for i in RIBS*2+1:
			var turn := Basis(Vector3.UP,PI*i/RIBS)
			for edge: int in [-1,1]:
				st.add_vertex(turn.z*ring.y+Vector3.UP*(ring.x+edge*ring.z*.5))
			if i>0:
				for k in [n-2,n-1,n,n,n-1,n+1]: st.add_index(k)
			n += 2
	for i in RIBS:
		var turn := Basis(Vector3.UP,TAU*i/RIBS)
		var start := n
		for ring: Vector2 in [Vector2(.122,.058),Vector2(.076,.115),Vector2(.009,.164),Vector2(-.062,.182)]:
			for edge: int in [-1,1]:
				st.add_vertex(turn*Vector3(edge*.012,ring.x,ring.y))
			if n>start:
				for k in [n-2,n-1,n,n,n-1,n+1]: st.add_index(k)
			n += 2
	st.generate_normals()
	return st.commit()

func _scale() -> void:
	# A working-scale silhouette leaves the main counter and camera sightline clear.
	var center := Vector3(-1.817,2.056,1.801)
	var rot := Basis(Vector3.RIGHT,PI/2)
	g.rod(center,center+Vector3.UP*.77,.024,IRON,"alloy",66)
	g.round_post(center,.459,.133,IRON,"alloy",rot,66)
	g.round_post(center+Vector3.BACK*.071,.463,.032,HONEY,"alloy",rot,66)
	print_at(center+Vector3.BACK*.091,.406,.406,11,Basis.IDENTITY,66)
	for i in 3:
		var dir := Basis(Vector3.UP,i*TAU/3.).z
		g.rod(center+Vector3.DOWN*.217,center+dir*.264+Vector3.DOWN*.635,.011,STEEL,"alloy",44)
	g.round_post(center+Vector3.DOWN*.641,.535,.037,STEEL,"alloy",Basis.IDENTITY,66)
	g.round_post(center+Vector3.DOWN*.668,.453,.031,IRON,"alloy",Basis.IDENTITY,66)
	g.round_post(center+Vector3.DOWN*.692,.358,.031,STEEL,"alloy",Basis.IDENTITY,66)

func _pastries() -> void:
	for shelf in [1.335,1.964]:
		for x in [-1.74,1.095]:
			var p := Vector3(x,shelf,-.557)
			g.box(p+Vector3.UP*.043,Vector3(.968,.083,.462),PINE,"timber",Basis.IDENTITY,66)
			for i in range(-1,2):
				var at := p+Vector3(i*.275,.198,.021)
				g._add("loaf","harvest",at,Vector3(.25,.425,.176),Color.WHITE.darkened(rng.randf_range(.03,.19)),Basis(Vector3.RIGHT,1.49),66)
	g.box(Vector3(0,1.054,1.054),Vector3(.871,.088,.704),IRON,"alloy",Basis.IDENTITY,66)
	for i in range(-2,3):
		for j in range(-1,2):
			var p := Vector3(i*.159,1.119,1.0+j*.175)
			_cookie(p)

func _cookie(p: Vector3) -> void:
	g.round_post(p,.151,.036,Color("b17130"),"plain",Basis.IDENTITY,44)
	var turn := Basis(Vector3.UP,rng.randf_range(-PI,PI))*Basis(Vector3.RIGHT,-PI/2)
	var cell := Color(rng.randi_range(0,1)/3.,rng.randi_range(0,1)/3.,0.)
	g._add("face","print",p+Vector3.UP*.021,Vector3(.156,.156,1),cell,turn,44)

func _coffee_station() -> void:
	for j in 3:
		var p := Vector3(1.437+j*.249,1.044,.99)
		g.round_post(p+Vector3.UP*.14,.159,.274,PAPER,"plain",Basis.IDENTITY,66)
		for i in 5:
			g.round_post(p+Vector3.UP*(.256+.026*i),.179,.023,AZURE if i==0 else PAPER,"plain",Basis.IDENTITY,44)
	g.box(Vector3(-.74,1.153,1.409),Vector3(.435,.134,.249),OAK,"timber",Basis.IDENTITY,44)
	for i in 7:
		var turn := Basis(Vector3.BACK,rng.randf_range(-.16,.16))
		g.box(Vector3(-.74+i*.012,1.261,1.337+i*.021),Vector3(.241,.224,.018),PAPER,"plain",turn,44)

func cafe_table() -> void:
	var at := Vector3(-.171,.812,-.156)
	g.round_post(at,.308,.023,PAPER,"plain",Basis.IDENTITY,44)
	g.round_post(at+Vector3.UP*.055,.135,.108,AZURE,"plain",Basis.IDENTITY,44)
	g.round_post(at+Vector3.UP*.11,.138,.015,PAPER,"plain",Basis.IDENTITY,44)
	g.round_post(at+Vector3.UP*.12,.116,.009,COFFEE,"plain",Basis.IDENTITY,44)
	g._add("tyre","plain",at+Vector3(.079,.067,0),Vector3(.081,.097,.083),AZURE,Basis(Vector3.RIGHT,PI/2),44)
	g.rod(at+Vector3(.13,.022,.06),at+Vector3(.066,.022,-.131),.017,STEEL,"alloy",44)
	var spot := Vector3(.201,.843,.105)
	g.round_post(spot-Vector3.UP*.024,.246,.023,PAPER,"plain",Basis.IDENTITY,44)
	_cookie(spot)
	print_at(Vector3(.21,.811,-.183),.213,.283,8+rng.randi_range(0,2),Basis(Vector3.UP,.26)*Basis(Vector3.RIGHT,-PI/2),44)
