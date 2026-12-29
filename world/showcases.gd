extends RefCounted
## Merchandise is real geometry under glass. The cases use the side panes of
## existing facades and the market's product meshes. No layout RNG is consumed.
const Geometry = preload("res://world/geometry.gd")
const IVORY := Color("f1e8d2")
const STEEL := Color("b0afb1")
const OAK := Color("9f693b")
const SLATE := Color("222729")
const INK := Color("181a1f")
const MINT := Color("268478")
const GOLD := Color("e2ac5c")
const RED := Color("bc4732")
const BEAN := Color("513227")
const COAST := Color("3d698a")
const PAPER := [IVORY,RED,BEAN,MINT,GOLD,COAST,Color("973c4d"),Color("c88449")]
const GELATO := [Color("9b5f45"),Color("f3dcad"),Color("e3a0a6"),Color("b5c68e"),Color("f7be5d"),Color("9b7c63")]
const LENS := Color("293c48")
const DETAIL := 44
var g: Geometry
var rng := RandomNumberGenerator.new()
var span: float
var tag: int

func _init(geometry: Geometry) -> void:
	g=geometry
	rng.seed=421089
	var prices := ShaderMaterial.new()
	prices.shader = preload("res://world/market.gdshader")
	prices.set_shader_parameter("page",preload("res://art/world/market/prices.webp"))
	g.materials["price"] = prices
	preload("res://world/gelato.gd").prepare(g)

func build(tile: int, side: float, width: float, trim: Color) -> void:
	span=minf(2.13,width*.30-.059)
	tag=tile
	g.push(Vector3(width*side*.35,0,.012))
	var low := tile in [5,18,19,23,27,28,29]
	var high := 1.37 if low else (2.42 if tile in [8,16,25] else 2.04)
	var finish := STEEL if tile in [14,17,21,22,24,25,27,31] else OAK
	var outside := .308
	g.box(Vector3(0,.389,.123),Vector3(span,.091,.359),finish,"timber" if finish==OAK else "alloy",Basis.IDENTITY,62)
	g.box(Vector3(0,high,.123),Vector3(span,.041,.358),trim,"alloy",Basis.IDENTITY,62)
	g.box(Vector3(0,high-.024,.244),Vector3(span*.92,.015,.073),IVORY,"glow",Basis.IDENTITY,62)
	for s in [-1,1]:
		g.box(Vector3((span*.5-.015)*s,(high+.36)*.5,.28),Vector3(.036,high-.36,.046),finish,"alloy",Basis.IDENTITY,62)
		g.box(Vector3((span*.5-.012)*s,(high+.36)*.5,.005),Vector3(.022,high-.36,.055),SLATE,"alloy",Basis.IDENTITY,62)
		g.face(Vector3(span*.5*s,(high+.36)*.5,.132),.348,high-.36,0,"case",Basis(Vector3.UP,PI*.5*s),62)
	g.face(Vector3(0,(high+.38)*.5,outside),span-.027,high-.38,0,"case",Basis.IDENTITY,62)
	match tile:
		3,11: _coffee()
		5,18,19,29: _kitchen()
		8: _boards()
		14,21,31: _audio()
		16,25: _kiosk(tile==25)
		17: _cycling()
		20: _books()
		22,30: _bottles(tile==22)
		23,28: _produce()
		24,26: _camera()
		27: _ice()
	g.pop()

func _tray(y: float, color := OAK) -> void:
	g.box(Vector3(0,y-.018,.129),Vector3(span-.05,.036,.31),color,"timber" if color==OAK else "alloy",Basis.IDENTITY,62)
	g.box(Vector3(0,y-.037,.284),Vector3(span-.049,.018,.015),GOLD,"alloy",Basis.IDENTITY,DETAIL)

func _placard(x: float, y: float, w: float, index: int) -> void:
	var p := Vector3(x,y,.11)
	for side in [-1,1]:
		g.rod(p+Vector3(side*w*.306,w*.5,0),Vector3(x+side*w*.142,2.032,.09),.008,BEAN,"alloy",DETAIL)
	g.box(p,Vector3(w+.051,w+.051,.043),BEAN,"timber",Basis.IDENTITY,62)
	g.box(p+Vector3.BACK*.024,Vector3(w,w,.023),IVORY,"plain",Basis.IDENTITY,62)
	g._add("face","print",p+Vector3.BACK*.039,Vector3(w*.93,w*.93,1.),Color((index%4)/3.,floori(index/4.)/3.,1.),Basis.IDENTITY,62)

# Cells 0–5 are flavours, 6–8 are kitchen sides, and 9–14 belong to
# bicycles, cameras, coffee and books. Cell 15 wraps around the cones.
func _price(x: float, y: float, w: float, item: int, z := .262, lean := -.21) -> void:
	var tilt := Basis(Vector3.RIGHT,lean)
	var p := Vector3(x,y+w*.275,z)
	var cell := Color((item%4)/3.,floori(item/4.)/3.,1.)
	g.box(p,Vector3(w+.006,w*.563+.006,.008),IVORY,"plain",tilt,DETAIL)
	g._add("face","price",p+tilt.z*.005,Vector3(w,w*.563,1.),cell,tilt,DETAIL)

func _coffee() -> void:
	_tray(.89)
	_price(0,.435,.212,13)
	_tray(1.304)
	_placard(0,1.663,.557,1)
	for i in 2:
		for j in 5:
			var p := Vector3((j-2)*span*.179,.435+i*.456,.114)
			var h := rng.randf_range(.277,.381)
			var tint: Color = [BEAN,Color("b69c76"),MINT,Color("beb298")][(j+i*3)%4]
			g.box(p+Vector3.UP*h*.5,Vector3(span*.155,h,.167),tint,"plain",Basis.IDENTITY,DETAIL)
			g.box(p+Vector3.UP*h,Vector3(span*.145,.028,.111),GOLD,"alloy",Basis.IDENTITY,DETAIL)
			g.face(p+Vector3(0,h*.59,.085),span*.137,.099,tag,"sign",Basis.IDENTITY,DETAIL)
	for i in [-1,1]:
		for n in 2:
			var p := Vector3(span*.36*i,1.32+n*.106,.165)
			g.round_post(p+Vector3.UP*.059,.134,.109,IVORY,"plain",Basis.IDENTITY,DETAIL)
			g._add("tyre","plain",p+Vector3(.075,.073,0),Vector3.ONE*.071,IVORY,Basis(Vector3.RIGHT,PI*.5),DETAIL)

func _kitchen() -> void:
	_tray(.842,STEEL)
	var count := maxi(4,floori(span/.28))
	for j in count:
		var x := ((j+.5)/count-.5)*span*.93
		for k in 2:
			var p := Vector3(x,.465+.104*k,.112)
			g._add("loaf","harvest",p,Vector3(.227,.108,.321),IVORY,Basis(Vector3.UP,rng.randf_range(-.07,.07)),DETAIL)
		g.round_post(Vector3(x,.927,.104),.217,.162,Color("858581"),"alloy",Basis.IDENTITY,DETAIL)
		for k in 3:
			var p := Vector3(x+.054*(k-1),1.005,.11+.049*cos(k*PI))
			g._add(["tomato","lemon","avocado"][j%3],"harvest",p,Vector3.ONE*.117,Color.WHITE,Basis.IDENTITY,DETAIL)
		if j%2==0:
			g.rod(Vector3(x,.89,.211),Vector3(x,1.046,.234),.009,STEEL,"alloy",DETAIL)
			_price(x,1.007,.203,6+j%3,.236)
	g.face(Vector3(0,.722,.147),span*.46,.141,tag,"lit_sign",Basis.IDENTITY,62)

func _boards() -> void:
	for i in 3:
		var tint: Color = [RED,COAST,IVORY][i]
		var at := Vector3((i-1)*span*.292,1.373,.123)
		g.ball(at,Vector3(.343,1.871,.111),tint,"plain",62)
		g.ball(at+Vector3.BACK*.013,Vector3(.052,1.845,.105),GOLD,"plain",62)
		g.face(at+Vector3(0,.342,.066),.298,.099,8,"sign",Basis.IDENTITY,DETAIL)

func _audio() -> void:
	_tray(1.16,SLATE)
	for j in [-1,1]:
		var p := Vector3(span*.239*j,.795,.083)
		var w := minf(.502,span*.432)
		g.box(p,Vector3(w,.682,.213),INK,"plain",Basis.IDENTITY,62)
		for h in [-.116,.186]:
			var center := p+Vector3(0,h,.133)
			var size := w*(.763 if h<0 else .38)
			for i in 3:
				var tint: Color = [STEEL,SLATE,INK][i]
				g.round_post(center+Vector3.BACK*.019*i,size*[1.,.92,.478][i],.052,tint,"alloy",Basis(Vector3.RIGHT,PI*.5),DETAIL)
	_placard(0,1.607,.651,9 if tag==21 else 10)

func _kiosk(bank: bool) -> void:
	var w:=minf(.983,span*.796)
	g.box(Vector3(0,1.162,.069),Vector3(w,1.466,.201),COAST if bank else BEAN,"alloy",Basis.IDENTITY,62)
	g.box(Vector3(0,1.471,.173),Vector3(w*.827,.49,.041),SLATE,"alloy",Basis.IDENTITY,62)
	g.face(Vector3(0,1.471,.196),w*.76,.324,tag,"lit_sign",Basis.IDENTITY,62)
	g.box(Vector3(0,1.021,.188),Vector3(w*.9,.172,.16),STEEL,"alloy",Basis(Vector3.RIGHT,.24),DETAIL)
	g.box(Vector3(0,.801,.175),Vector3(w*.49,.071,.024),INK,"plain",Basis.IDENTITY,DETAIL)
	for row in 3:
		for col in 4:
			g.box(Vector3(.07*(col-1.5),1.063-.039*row,.24+.008*row),Vector3(.049,.027,.019),INK if col<3 else [RED,GOLD,MINT][row],"plain",Basis.IDENTITY,DETAIL)
	g.face(Vector3(0,2.135,.107),w,.246,tag,"sign",Basis.IDENTITY,62)

func _cycling() -> void:
	_placard(.13*span,1.67,.511,10)
	for i in [-1,1]:
		var hub := Vector3(.209*i*span,.835,.093)
		g._add("tyre","plain",hub,Vector3.ONE*.741,INK,Basis(Vector3.RIGHT,PI/2),62)
		g._add("tyre","alloy",hub,Vector3.ONE*.654,STEEL,Basis(Vector3.RIGHT,PI/2),DETAIL)
		for j in 8:
			var d := Basis(Vector3.BACK,j*PI/8.)*Vector3.RIGHT*.305
			g.rod(hub-d,hub+d,.008,STEEL,"alloy",DETAIL)
		g.round_post(hub,.071,.123,GOLD,"alloy",Basis(Vector3.RIGHT,PI/2),DETAIL)
		_price(hub.x,.435,.211,9 if i<0 else 10)

func _books() -> void:
	_price(0,.831,.207,14)
	for shelf in 4:
		var y:=.439+shelf*.392
		if shelf>0: _tray(y)
		var x: float = -.465*span
		while x<span*.432:
			var w := rng.randf_range(.047,.098)
			var height := rng.randf_range(.214,.343)
			w=minf(w,span*.466-x)
			var tint: Color=PAPER[rng.randi_range(0,PAPER.size()-1)]
			var p := Vector3(x+w*.5,y,.117+rng.randf_range(-.023,.025))
			g.box(p+Vector3.UP*height*.5,Vector3(w,height,.198),tint,"plain",Basis.IDENTITY,DETAIL)
			g.box(p+Vector3(0,height*.769,.1),Vector3(w*.81,.024,.004),GOLD,"plain",Basis.IDENTITY,DETAIL)
			x+=w+.004

func _bottles(pharmacy: bool) -> void:
	for i in 3:
		var y:=.439+i*.461
		if i: _tray(y,STEEL)
		for j in 7:
			var p := Vector3((j-3)*span*.128,y,.112)
			var h := .29+.048*sin(1.82*j+3.92*i)
			var c: Color = [RED,COAST,MINT,GOLD][(i+j/3)%4]
			g.round_post(p+Vector3.UP*h*.5,.126,h,IVORY if pharmacy else c,"plain",Basis.IDENTITY,DETAIL)
			g.round_post(p+Vector3.UP*h*.552,.13,h*.318,c if pharmacy else IVORY,"plain",Basis.IDENTITY,DETAIL)
			g.round_post(p+Vector3.UP*(h+.019),.084,.038,c,"alloy",Basis.IDENTITY,DETAIL)
	if pharmacy:
		g.box(Vector3(0,1.837,.121),Vector3(.274,.084,.035),MINT,"plain",Basis.IDENTITY,62)
		g.box(Vector3(0,1.837,.122),Vector3(.083,.274,.036),MINT,"plain",Basis.IDENTITY,62)
	else:
		g.face(Vector3(0,1.83,.134),.818,.184,tag,"sign",Basis.IDENTITY,62)

func _produce() -> void:
	var count := floori((span-.08)/.16)
	for row in 3:
		var y:=.442+.303*row
		_tray(y)
		g.box(Vector3(0,y+.044,.26),Vector3(span-.061,.081,.032),OAK,"timber",Basis.IDENTITY,DETAIL)
		for i in count:
			var p := Vector3(((i+.5)/count-.5)*(span-.093),y+.083,.136)
			g._add(["apple","jaffa","tomato"][row],"harvest",p,Vector3.ONE*.153,Color.WHITE,Basis(Vector3.UP,i*1.77),DETAIL)
		g.face(Vector3(0,y+.048,.28),.497,.105,[28,48,49][row],"sign",Basis.IDENTITY,DETAIL)

func _camera() -> void:
	_tray(.918,SLATE)
	for i in [-1,1]:
		var p := Vector3(.209*i*span,.553,.051)
		var body := STEEL if i<0 else INK
		g.box(p,Vector3(.363,.236,.141),body,"alloy",Basis.IDENTITY,62)
		g.box(p+Vector3(0,.129,0),Vector3(.135,.09,.083),body,"alloy",Basis.IDENTITY,62)
		g.box(p+Vector3(-.141,.113,0),Vector3(.078,.058,.066),SLATE,"alloy",Basis.IDENTITY,DETAIL)
		for ring in 4:
			var tint: Color = [INK,STEEL,SLATE,LENS][ring]
			g.round_post(p+Vector3.BACK*(.081+.039*ring),[.197,.186,.192,.154][ring],.043,tint,"alloy",Basis(Vector3.RIGHT,PI/2),DETAIL)
		g.box(p+Vector3(.149,-.012,.082),Vector3(.069,.187,.076),SLATE,"plain",Basis.IDENTITY,DETAIL)
		g.round_post(p+Vector3(.117,.134,0),.086,.042,STEEL,"alloy",Basis.IDENTITY,DETAIL)
		g.box(p+Vector3(0,.148,.045),Vector3(.094,.029,.011),INK,"glass",Basis.IDENTITY,DETAIL)
		g.round_post(p+Vector3.BACK*.229,.119,.019,INK,"plain",Basis(Vector3.RIGHT,PI/2),DETAIL)
		g.ball(p+Vector3.BACK*.236,Vector3(.089,.089,.016),LENS,"glass",DETAIL)
		g.ball(p+Vector3(-.019,.02,.244),Vector3(.013,.011,.005),IVORY,"glass",DETAIL)
		_price(p.x+.203,.437,.211,11 if i<0 else 12)
	for side in [-1,1]:
		g.rod(Vector3(span*.271*side,1.901,.043),Vector3(span*.271*side,2.035,.043),.008,INK,"alloy",DETAIL)
	g.box(Vector3(0,1.458,.045),Vector3(span*.726,.888,.054),BEAN,"timber",Basis.IDENTITY,62)
	g.box(Vector3(0,1.458,.079),Vector3(span*.688,.828,.024),IVORY,"plain",Basis.IDENTITY,62)
	g.face(Vector3(0,1.458,.094),span*.62,.725,0,"mural",Basis.IDENTITY,62)

func _ice() -> void:
	_tray(.908,STEEL)
	# The cold counter has a recessed dark well, rolled pans and front labels.
	g.box(Vector3(0,.448,.137),Vector3(span*.965,.032,.293),SLATE,"alloy",Basis.IDENTITY,DETAIL)
	g.box(Vector3(0,.551,.019),Vector3(span*.95,.207,.029),SLATE,"alloy",Basis.IDENTITY,DETAIL)
	for i in 6:
		var x := ((i+.5)/6.-.5)*span*.94
		var tint: Color = GELATO[i]
		var p := Vector3(x,.459,.145)
		var size := Vector3(span*.151,.208,.272)
		g._add("frozen_pan","alloy",p,size,Color.WHITE,Basis.IDENTITY,DETAIL)
		g._add("sorbet","plain",p,size,tint,Basis(Vector3.UP,PI*(i%2)),DETAIL)
		# Match the taper of the steel so the ink clears the pan at both edges.
		_price(x,.495,minf(.211,span*.119),i,.271,.077)
		var twist := Basis(Vector3.UP,.176*sin(i*4.241))
		g._add("sugar_cone","price",Vector3(x,.912,.151),Vector3(.134,.202,.134),Color.WHITE,twist,DETAIL)
		var at := Vector3(x,1.155+.006*sin(i*3.19),.151)
		g._add("scoop","plain",at,Vector3(.174,.158,.173),tint,Basis(Vector3.UP,i*2.41),DETAIL)
		g._add("tyre","alloy",Vector3(x,1.013,.151),Vector3(.094,.147,.094),STEEL,Basis.IDENTITY,DETAIL)
	for i in [-1,1]:
		g.box(Vector3(0,1.009,.151+.043*i),Vector3(span*.932,.015,.012),STEEL,"alloy",Basis.IDENTITY,DETAIL)
		g.round_post(Vector3(i*span*.313,.951,.151),.025,.091,STEEL,"alloy",Basis.IDENTITY,DETAIL)
		g.box(Vector3(i*span*.313,.996,.151),Vector3(.036,.018,.104),STEEL,"alloy",Basis.IDENTITY,DETAIL)
