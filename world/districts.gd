extends RefCounted
## Mixed-use blocks with recessed storefronts, apartment balconies, service yards,
## workshops, roof boilers, exterior lifts and an unplayable distant skyline.
const Facades = preload("res://world/facades.gd")
const Geometry = preload("res://world/geometry.gd")
const Devices = preload("res://world/devices.gd")
const SAND := Color("d5c09d")
const CREAM := Color("eee4cf")
const IRON := Color("424c4f")
const DARK := Color("2b3237")
const GLASS := Color("476678")
const RUST := Color("9e5637")
const WOOD := Color("97643b")
const ORANGE := Color("dc9043")
const MARINE := Color("296567")
const COLORS := [Color("cfaa87"),Color("dfd0ba"),Color("e5be91"),Color("bd9074"),Color("d9cdbb"),Color("dfddce"),Color("c1b495")]
const TRIM := [Color("904331"),Color("4c6b64"),Color("444e54"),Color("b88557"),Color("796953")]
const SHOPS := [3,5,8,11,14,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31]
const HIGH_RISE := 1
const WALKUP := 2
const WORKSHOP := 3
const HOTEL := 4
var detail: Facades
var g: Geometry
var d: Devices
var _recent_shops: Array[int] = []

func build(builder: Geometry, devices: Devices) -> void:
	g = builder
	d = devices
	detail = Facades.new(g,d)
	g.rng.seed = 185107
	for x in [-34,34,102]:
		for z in [-99,-33,33,99]:
			g.push(Vector3(x,0,z))
			_block(x,z)
			g.pop()
	_edges()
	_skyline()

func _block(x: int, z: int) -> void:
	for north: int in [-1,1]:
		for east: int in [-1,1]:
			var style := WALKUP
			if z==99 and (east == -1 or north == 1):
				style = WORKSHOP
			elif (x==102 and north*east>0) or (x==34 and z==-99 and north==1 and east==-1):
				style = HIGH_RISE
			elif (x==-34 and z==-99 and north!=east) or (x==34 and z==33 and east==1 and north==1):
				style = HOTEL
			var width := g.rng.randf_range(17.1,21.75)
			var depth := g.rng.randf_range(13.6,16.8)
			var setback := g.rng.randf_range(21.17,22.81)
			var floors := g.rng.randi_range(2,5)
			if style == HIGH_RISE: floors = g.rng.randi_range(8,15)
			elif style == HOTEL: floors = g.rng.randi_range(5,8)
			elif style == WORKSHOP: floors = g.rng.randi_range(0,1)
			if x==-34 and z==33 and north==-1 and east==-1: floors=3
			var center := Vector3(12.65*east,0,(setback-depth/2)*north)
			g.push(center,0 if north==1 else PI)
			_building(width,depth,floors,style,east*north)
			g.pop()
	# Service court. A working barrier across one end, an open alley on the other.
	var gated := x!=102 or z>0
	if gated:
		g.push(Vector3(21.82,0,0),PI/2)
		d.barrier(Vector3(-2.43,0,0),4.83)
		g.solid(Vector3(2.58,.37,.12),Vector3(.48,.74,.64),SAND,"cement")
		for side in [-1,1]:
			g.box(Vector3(side*2.61,.012,-4.22),Vector3(.121,.018,7.12),CREAM,"paint")
		g.pop()
	for i in 2:
		_dumpster(Vector3(-12.93+i*2.11,0,2.89))
	if x==102 and z<0:
		d.lamp(Vector3(0,0,4.2),PI,false)
	# Matching drain gratings and a small courtyard planter.
	g.solid(Vector3(-5.43,.24,-2.35),Vector3(4.4,.48,1.66),CREAM,"stone")
	for j in 5:
		g.shrub(Vector3(-7.01+.83*j,.38,-2.32),1.19,Color("b1c187"))

func _building(w: float, depth: float, floors: int, style: int, side: int) -> void:
	var wall: Color = g.pick(COLORS)
	var accent: Color = g.pick(TRIM)
	var height := 4.16+floors*3.12
	var main := "plaster"
	if style == WORKSHOP: wall = Color("b0a18f")
	if style == HIGH_RISE:
		wall = Color("506d7a")
		main = "glass"
	if style == HOTEL:
		wall = CREAM
		accent = MARINE
	g.shade(Vector3.ZERO,w*1.38,depth*1.49,.53)
	if style == WORKSHOP:
		_garage(w,depth,wall,height)
	else:
		g.solid(Vector3(0,1.92,0),Vector3(w-.18,3.84,depth-.18),Color("786a5b"),"stone")
	if floors>0:
		g.solid(Vector3(0,(height+3.82)/2,0),Vector3(w,height-3.82,depth),wall,main)
	g.solid(Vector3(0,height-.075,0),Vector3(w+.42,.15,depth+.42),CREAM,"cement")
	g.box(Vector3(0,3.875,0),Vector3(w+.45,.174,depth+.45),CREAM,"cement")
	for face in 4:
		var span := w if face%2==0 else depth
		var offset := depth/2 if face%2==0 else w/2
		var yaw := face*PI/2
		g.push(Basis(Vector3.UP,yaw).z*offset,yaw)
		var street := face==0 or (face==1 and side==1) or (face==3 and side==-1)
		if style!=WORKSHOP: _shopfront(span,street,accent,face==0)
		if style==WALKUP and street: detail.pipes(span,height)
		if style==HIGH_RISE:
			_tower(span,floors,street)
		else:
			_apartments(span,floors,street,style,wall,accent)
		g.box(Vector3(0,height+.155,0),Vector3(span+.21,.32,.146),wall,"cement")
		g.box(Vector3(0,height+.34,0),Vector3(span+.26,.065,.221),CREAM,"cement")
		g.pop()
	_roof(w,depth,height,style)
	if style==HIGH_RISE or style==HOTEL:
		d.billboard(Vector3(0,5.49,depth/2+1.49),0,8.5,g.rng.randi_range(32,35))
		for i in [-1,1]:
			g.rod(Vector3(i*3.26,4.55,depth/2),Vector3(i*3.26,5.49,depth/2+1.48),.168,IRON)
	if style==WALKUP and g.rng.randf()<.37:
		d.billboard(Vector3(side*(w/2+1.31),4.38,0),side*PI/2,6.6,g.rng.randi_range(32,35))
		for i in [-1,1]:
			g.rod(Vector3(side*w/2,3.86,i*2.41),Vector3(side*(w/2+1.25),4.4,i*2.41),.111,IRON)
	if g.rng.randf()<.75:
		d.camera(Vector3(w/2-.48,3.57,depth/2),.37)

func _shopfront(span: float, street: bool, accent: Color, main: bool) -> void:
	if not street:
		g.box(Vector3(0,1.84,-.018),Vector3(span-.16,3.68,.161),SAND,"stone")
		g.box(Vector3(0,1.36,.081),Vector3(2.04,2.72,.115),IRON,"roller")
		for side in [-1,1]:
			g.face(Vector3(side*span*.295,2.06,.094),2.31,1.26,8,"window")
			_ac(Vector3(side*span*.38,2.94,.1))
		return
	var count := 3 if span>16.5 else 2
	var bay := span/count
	for i in count:
		var x := bay*(i+.5)-span/2
		var width := bay-.47
		var tile: int = g.pick(SHOPS)
		while tile in _recent_shops:
			tile = SHOPS[(SHOPS.find(tile)+8)%SHOPS.size()]
		_recent_shops.append(tile)
		if _recent_shops.size()>10: _recent_shops.pop_front()
		if (i==1 and main) or g.rng.randf()<.72:
			var interior := g.rng.randi_range(12,15)
			if tile in [3,5,11,18,19,27,29]: interior=13
			if tile in [20,24,26]: interior=14
			if tile in [22,25]: interior=15
			g.face(Vector3(x,1.48,-.048),width,2.83,interior,"window")
			for j in [-1,1]:
				g.box(Vector3(x+width*j*.196,1.43,.042),Vector3(.079,2.83,.145),IRON,"alloy",Basis.IDENTITY,105)
			detail.shop(x,width,accent,tile)
			g.box(Vector3(x,2.87,.103),Vector3(width,.13,.245),accent,"timber")
			g.box(Vector3(x,3.34,.112),Vector3(width,.874,.246),accent,"timber")
			g.face(Vector3(x,3.34,.242),minf(width-.19,4.45),.82,tile,"lit_sign")
			if g.rng.randf()<.47:
				var awning: Color = g.pick([MARINE,RUST,WOOD,IRON])
				g.box(Vector3(x,2.74,.79),Vector3(width+.11,.111,1.55),awning,"plaster",Basis(Vector3.RIGHT,.27))
				g.box(Vector3(x,2.43,1.49),Vector3(width+.11,.242,.099),awning,"plaster")
				for side in [-1,1]:
					var ox: float = x+side*(width/2-.19)
					g.rod(Vector3(ox,2.11,0),Vector3(ox,2.57,1.42),.049,IRON,"alloy",89)
		else:
			detail.shutters(x,width)
			g.box(Vector3(x,1.83,.039),Vector3(width,3.66,.167),Color("9b968c"),"roller")
			g.box(Vector3(x,3.44,.118),Vector3(width,.54,.222),IRON,"alloy")
			g.box(Vector3(x,.24,.132),Vector3(width,.092,.071),IRON,"alloy")
		g.box(Vector3(x-bay/2+.097,1.95,.068),Vector3(.391,3.9,.394),CREAM,"stone")
	g.box(Vector3(span/2-.092,1.95,.068),Vector3(.391,3.9,.394),CREAM,"stone")

func _tower(span: float, floors: int, street: bool) -> void:
	var bays := ceili(span/2.55)
	var width := span/bays
	for i in range(bays+1):
		var x := i*width-span/2
		g.box(Vector3(x,4+1.56*floors,.079),Vector3(.166,3.12*floors,.244),IRON,"alloy")
	for level in floors:
		var y := 4.08+3.12*level
		g.box(Vector3(0,y,.037),Vector3(span,.29,.177),DARK,"alloy")
		for i in bays:
			var x := (i+.5)*width-span/2
			var tile: int = g.pick([4,4,7,8,4,7,10])
			g.face(Vector3(x,y+1.64,.037),width-.08,2.51,tile,"window")
	if street:
		for i in [-1,1]:
			g.box(Vector3(i*(span/2-.51),4+1.56*floors,.37),Vector3(.83,3.12*floors,.82),CREAM,"stone")
		g.box(Vector3(0,4+3.12*floors,.59),Vector3(span+.54,.42,1.4),CREAM,"plaster")

func _apartments(span: float, floors: int, street: bool, style: int, wall: Color, accent: Color) -> void:
	if floors==0: return
	var count := 4 if span>16.64 else 3
	var step := span/count
	var balcony_type := g.rng.randi_range(0,3)
	var hotel := style==HOTEL
	if not street:
		g.round_post(Vector3(span*.437,1.96+1.56*floors,.13),.126,3.92+3.12*floors,Color("7f7c69"),"alloy",Basis.IDENTITY,102)
	for level in floors:
		var floor_y := 4.07+3.12*level
		for j in count:
			var x := (j+.5)*step-span/2
			var balcony := street and (hotel or j%2==balcony_type%2)
			var width := step*(.79 if balcony else .62)
			var h := 2.36 if balcony else 1.62
			var y := floor_y+1.42
			var tile: int = g.pick([4,7,2,7,4,8,10]) if balcony else g.rng.randi_range(0,11)
			g.face(Vector3(x,y,.027),width,h,tile,"window")
			g.box(Vector3(x,y-h/2-.055,.082),Vector3(width+.18,.122,.275),CREAM,"cement",Basis.IDENTITY,132)
			if street: detail.sill(x,y,width,h,balcony)
			if balcony:
				detail.balcony_detail(x,floor_y,step-.31,accent)
				_balcony(x,floor_y,step-.31,wall,accent,balcony_type)
			elif street and style==WALKUP and detail.rng.randf()<.36:
				_ac(Vector3(x-width*.266,floor_y+.317,.014))
			elif not street and g.rng.randf()<.32:
				_ac(Vector3(x+.33,floor_y+.28,.0))
		if hotel or balcony_type==1:
			g.box(Vector3(0,floor_y,.074),Vector3(span+.24,.137,.311),CREAM,"plaster")
	if street and balcony_type==0:
		g.box(Vector3(0,4.04+1.56*floors,.237),Vector3(.67,3.12*floors,.51),accent,"stone")

func _balcony(x: float, y: float, w: float, wall: Color, accent: Color, style: int) -> void:
	g.box(Vector3(x,y,.644),Vector3(w+.135,.218,1.366),CREAM,"cement")
	var open := style%2==0
	if not open:
		g.box(Vector3(x,y+.476,1.26),Vector3(w,.78,.126),wall,"plaster")
	for side in [-1,1]:
		g.box(Vector3(x+side*(w/2-.057),y+.568,.65),Vector3(.119,.97,1.283),wall,"plaster",Basis.IDENTITY,117)
	g.box(Vector3(x,y+1.114,1.271),Vector3(w,.074,.083),accent,"alloy")
	for i in range(5):
		g.box(Vector3(x+(i-2)*w*.244,y+.609,1.258),Vector3(.048,1.07,.055),IRON,"alloy",Basis.IDENTITY,96)
	if open:
		for r in [.436,.754]:
			g.box(Vector3(x,y+r,1.275),Vector3(w,.052,.053),IRON,"alloy",Basis.IDENTITY,96)
	if style==2 and fmod(absf(x+y)*2.31,4.0)<1.24:
		g.box(Vector3(x,y+1.91,1.21),Vector3(w,.029,.032),IRON,"alloy",Basis.IDENTITY,87)
		for i in range(-1,2):
			var fabric: Color = [CREAM,Color("8da2ae"),Color("995547")][i+1]
			var h := .78 + .24*float(i)
			g.box(Vector3(x+i*.78,y+1.924-h/2,1.212),Vector3(.57,h,.052),fabric,"plaster",Basis(Vector3.RIGHT,i*.079),87)
			g.box(Vector3(x+i*.78,y+1.99-h,1.212),Vector3(.57,.069,.074),fabric.darkened(.22),"plain",Basis.IDENTITY,73)
	if g.rng.randf()<.22:
		g.box(Vector3(x+.64,y+.294,.879),Vector3(1.23,.44,.43),RUST,"cement",Basis.IDENTITY,82)
		g.shrub(Vector3(x+.67,y+.5,.875),.63,Color("cfd091"))

func _ac(p: Vector3) -> void:
	g.box(p+Vector3(0,0,.226),Vector3(.946,.532,.44),CREAM,"alloy",Basis.IDENTITY,99)
	g.round_post(p+Vector3(-.13,0,.462),.442,.069,IRON,"alloy",Basis(Vector3.RIGHT,PI/2),93)
	for i in range(-2,3):
		g.box(p+Vector3(-.13,.071*i,.501),Vector3(.418,.019,.021),Color("a8a69b"),"alloy",Basis.IDENTITY,68)

func _roof(w: float, depth: float, y: float, style: int) -> void:
	if style!=WORKSHOP:
		g.solid(Vector3(-w*.24,y+1.32,-depth*.18),Vector3(4.2,2.64,4.18),SAND,"plaster")
		g.box(Vector3(-w*.24,y+2.71,-depth*.18),Vector3(4.47,.18,4.48),CREAM,"cement")
		g.box(Vector3(-w*.24,y+.99,-depth*.18+2.1),Vector3(1.26,1.98,.124),IRON,"alloy")
	for i in 3:
		var p := Vector3(i*2.48-w*.12,y,depth*.246)
		g.box(p+Vector3(0,.63,0),Vector3(1.42,.099,2.31),Color("263d49"),"glass",Basis(Vector3.RIGHT,.57))
		g.round_post(p+Vector3(0,1.72,-.85),.738,1.61,CREAM,"alloy",Basis(Vector3.BACK,PI/2))
		for k in [-1,1]:
			g.rod(p+Vector3(k*.52,0,-.82),p+Vector3(k*.52,1.57,-.82),.076,IRON)
			g.box(p+Vector3(k*.556,.479,.303),Vector3(.062,.122,1.47),IRON,"alloy",Basis(Vector3.RIGHT,.57),96)
		g.collider(p+Vector3(0,.51,-.26),Vector3(1.44,1.02,1.72))
	if g.rng.randf()<.51:
		var mast := Vector3(w*.303,y,-depth*.224)
		g.round_post(mast+Vector3.UP*2.38,.09,4.76,IRON)
		for i in 4:
			g.box(mast+Vector3.UP*(3.67+i*.29),Vector3(1.82-i*.32,.055,.057),IRON,"alloy")

func _garage(w: float, depth: float, wall: Color, height: float) -> void:
	var front := depth*.5
	g.solid(Vector3(0,1.93,-front+.12),Vector3(w,3.86,.24),wall,"stone")
	for side in [-1,1]:
		g.solid(Vector3(side*(w*.5-.12),1.92,0),Vector3(.24,3.84,depth),wall,"stone")
		g.solid(Vector3(side*(w*.25+1.4),1.92,front-.122),Vector3(w*.5-2.8,3.84,.244),wall,"stone")
		g.face(Vector3(side*(w*.25+1.4),1.91,front+.015),3.46,1.68,11,"window")
		g.solid(Vector3(side*w*.31,.47,-front*.39),Vector3(1.84,.94,4.77),IRON,"alloy")
		g.box(Vector3(side*w*.31,1.02,-front*.39),Vector3(1.97,.14,4.94),WOOD,"timber")
		for j in 5:
			g.round_post(Vector3(side*w*.31,1.38,-front*.39+(j-2)*.71),.46,.58,RUST)
		g.box(Vector3(side*3.3,3.71,0),Vector3(.29,.12,4.24),CREAM,"glow")
		d.add_light(Vector3(side*3.33,3.22,0),1.93,7.1)
	g.solid(Vector3(0,3.67,front-.12),Vector3(5.61,.38,.24),wall,"stone")
	if height<5: g.solid(Vector3(0,3.91,0),Vector3(w,.18,depth),SAND,"cement")
	g.face(Vector3(0,2,-front+.27),4.44,1.11,63)
	d.shutter(Vector3(0,0,front),5.6,3.49)
	g.box(Vector3(0,4.32,front+.039),Vector3(6.17,1.36,.23),IRON,"alloy")
	g.face(Vector3(0,4.32,front+.166),6.06,1.32,g.rng.randi_range(12,15),"lit_sign")
	if height<5:
		g.push(Vector3(0,0,-front-1.55),PI)
		d.lift(Vector3.ZERO,height)
		g.pop()

func _dumpster(p: Vector3) -> void:
	g.push(p)
	g.solid(Vector3(0,.68,0),Vector3(1.73,1.12,1.07),MARINE,"alloy")
	g.box(Vector3(0,1.29,0),Vector3(1.81,.13,1.16),DARK,"alloy")
	for side in [-1,1]:
		g.round_post(Vector3(.66*side,.122,.39),.244,.132,DARK,"alloy",Basis(Vector3.RIGHT,PI/2),83)
	g.shade(Vector3.ZERO,2.26,1.82,.42)
	g.pop()

func _edges() -> void:
	for side in [-1,1]:
		for i in range(-3,6):
			g.push(Vector3(7+i*26,0,side*162),PI if side==1 else 0)
			_edge_block(g.rng.randi_range(2,5))
			g.pop()
	for i in range(-5,6):
		g.push(Vector3(162,0,i*27),-PI/2)
		_edge_block(g.rng.randi_range(2,6))
		g.pop()

func _edge_block(floors: int) -> void:
	var h := 4.0+floors*3.0
	g.solid(Vector3(0,h/2,0),Vector3(23,h,18),g.pick(COLORS),"stone")
	g.box(Vector3(0,h,0),Vector3(23.44,.24,18.45),CREAM,"cement")
	g.push(Vector3(0,0,9.09))
	_shopfront(23,true,g.pick(TRIM),false)
	for i in floors:
		for j in 6:
			g.face(Vector3(j*3.66-9.15,5.56+i*3,0),2.47,1.71,g.rng.randi_range(0,11),"window")
		g.box(Vector3(0,i*3+3.96,.12),Vector3(23.22,.19,.41),SAND,"cement")
	g.pop()

func _skyline() -> void:
	for side in [-1,1]:
		for i in 49:
			var x := g.rng.randf_range(-110.0,239.0)
			var z: float = side*g.rng.randf_range(183.0,283.0)
			var y := g.rng.randf_range(14.0,55.0)
			if i%9==1: y *= 1.72
			_silhouette(Vector3(x,0,z),y)
	for i in 42:
		_silhouette(Vector3(g.rng.randf_range(191,284),0,g.rng.randf_range(-199,199)),g.rng.randf_range(21,78))

func _silhouette(p: Vector3, h: float) -> void:
	var width := g.rng.randf_range(13,27)
	var mat: Color = g.pick([GLASS,Color("9b9e9d"),SAND,Color("a79586")])
	g.push(p,g.rng.randf_range(-.25,.25))
	g.box(Vector3(0,h/2,0),Vector3(width,h,width*.81),mat,"plain")
	g.box(Vector3(0,h+1.25,0),Vector3(width*.53,2.5,width*.46),mat.darkened(.23))
	if h>40:
		g.round_post(Vector3(2.5,h+4,1.46),.31,9.1,DARK)
		if h>56:
			g.box(Vector3(-width*.37,h*.72,0),Vector3(width*.24,h*.68,width*.93),mat.darkened(.14))
			for side in [-1,1]:
				g.box(Vector3(width*.31,h*.5,side*width*.417),Vector3(width*.066,h+.81,1.34),mat.lightened(.22))
	for i in int(h/3.54):
		g.box(Vector3(0,h-i*3.54,0),Vector3(width+.62,.66,width*.81+.67),mat.lightened(.34))
	g.pop()
