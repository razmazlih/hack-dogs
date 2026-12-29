extends RefCounted
## Small-scale roadside services are kept clear of the seven-metre pedestrian offsets.
const Planters = preload("res://world/planters.gd")
const Geometry = preload("res://world/geometry.gd")
const STEEL := Color("566062")
const BASALT := Color("303638")
const TYRE := Color("282723")
const RED := Color("bd3725")
const YELLOW := Color("eeb73d")
const TEAL := Color("276157")
const IVORY := Color("dbd6c5")
var g: Geometry

func build(builder: Geometry) -> void:
	g = builder
	g.rng.seed = 51422
	for z in [-132,-66,0,66,132]:
		for x in [-34,34,102]:
			g.push(Vector3(x,0,z))
			_hydrant(Vector3(-20.26,0,5.93))
			_hydrant(Vector3(20.14,0,-5.91))
			if (x+z)%5 != 0: _cabinets(Vector3(-16.31,0,-8.59),0)
			if z<132: _bike(Vector3(4.11,0,8.51),g.rng.randf_range(-.11,.11))
			g.pop()
	for x in [-68,0,68,136]:
		for z in [-99,-33,33,99]:
			g.push(Vector3(x,0,z))
			if x<136: _kiosk(Vector3(8.94,0,-14.75),-PI/2)
			if x!=-68: _bike(Vector3(-8.77,0,18.26),-PI/2+.12)
			g.pop()
	_bike(Vector3(-93.24,0,14.45),-.78)
	_bike(Vector3(-92.79,0,-13.49),PI/2)
	_bike(Vector3(-99.81,0,29.11),PI/2+.26)
	_cabinets(Vector3(-76.21,0,13.91),PI/2)
	_kiosk(Vector3(-76.6,0,31.67),PI/2)
	for z in [-117,-64,-28,75,107]:
		_bike(Vector3(-100.0,0,z),PI/2+sin(z)*.32)
	for i in range(-10,10):
		var p := Vector3(-88,0,i*12.38)
		p.x += 2.9*signf(sin(i*3.28+.4))
		for k in 7:
			# Dry leaves collect along the edges of the open walkway.
			var q := p + Vector3(g.rng.randf_range(-.53,.53),.015,g.rng.randf_range(-1.24,1.24))
			var b := Basis(Vector3.UP,g.rng.randf_range(-PI,PI))
			Planters.fallen(g,q,b,g.pick([.581,.729,.845]))

func _hydrant(p: Vector3) -> void:
	g.push(p)
	g.round_post(Vector3.UP*.375,.239,.75,RED)
	g.round_post(Vector3.UP*.069,.347,.138,BASALT)
	g.round_post(Vector3.UP*.708,.329,.085,RED)
	g.ball(Vector3.UP*.766,Vector3(.309,.273,.309),RED,"alloy",88)
	g.round_post(Vector3.UP*.926,.091,.112,STEEL,"alloy",Basis.IDENTITY,77)
	g.rod(Vector3(-.23,.504,0),Vector3(.23,.504,0),.151,RED)
	for side in [-1,1]:
		g.round_post(Vector3(side*.247,.504,0),.187,.065,YELLOW,"alloy",Basis(Vector3.BACK,PI/2),87)
	g.shade(Vector3.ZERO,.949,.943,.54)
	g.collider(Vector3.UP*.416,Vector3(.33,.832,.29))
	g.pop()

func _cabinets(p: Vector3, yaw: float) -> void:
	g.push(p,yaw)
	g.solid(Vector3.UP*.187,Vector3(2.08,.374,.77),Color("a49175"),"cement")
	for i in [-1,1]:
		var x := .448*float(i)
		g.solid(Vector3(x,.929,0),Vector3(.876,1.12,.584),Color("79796c"),"alloy")
		g.solid(Vector3(x,1.501,0),Vector3(.92,.079,.638),STEEL,"alloy")
		g.box(Vector3(x,.884,.301),Vector3(.786,.951,.031),Color("8d8b77"),"alloy",Basis.IDENTITY,74)
		g.box(Vector3(x+.314,.88,.341),Vector3(.037,.139,.044),BASALT,"alloy",Basis.IDENTITY,65)
		if i>0:
			g.face(Vector3(x,.883,.325),.501,.557,0,"mural",Basis(Vector3.BACK,.131),75)
		for j in 4:
			g.box(Vector3(x,1.22+j*.038,.33),Vector3(.342,.017,.021),BASALT,"plain",Basis.IDENTITY,65)
	g.shade(Vector3.ZERO,3.07,1.34,.56)
	g.pop()

func _kiosk(p: Vector3, yaw: float) -> void:
	g.push(p,yaw)
	# Recess the cooler within the original cabinet footprint. Keep the
	# shared city stream at one palette draw per cabinet.
	var paint: Color = g.pick([RED,TEAL,STEEL])
	var coffee := paint==STEEL or (paint==RED and g.frame.origin.z>0.)
	g.collider(Vector3(0,1.026,0),Vector3(1.23,2.052,.763))
	g.box(Vector3(0,.04,0),Vector3(1.164,.08,.702),BASALT,"alloy")
	g.box(Vector3(0,1.066,-.085),Vector3(1.23,1.972,.593),paint,"alloy")
	g.box(Vector3(0,1.865,.296),Vector3(1.23,.374,.17),paint,"alloy")
	g.box(Vector3(0,.273,.296),Vector3(1.23,.386,.17),paint,"alloy")
	g.box(Vector3(-.575,1.072,.296),Vector3(.08,1.212,.17),paint,"alloy")
	g.box(Vector3(.427,1.072,.296),Vector3(.376,1.212,.17),paint,"alloy")
	g.box(Vector3(0,1.862,.385),Vector3(1.138,.304,.029),BASALT,"alloy")
	g.face(Vector3(0,1.862,.402),1.106,.277,50 if coffee else 1,"lit_sign")
	# Tiles 7 and 4 are matching local coffee and citrus labels.
	var badge := Color(1. if coffee else 0.,1./3.,1.)
	for side in [-1,1]:
		var angle := Basis(Vector3.UP,PI*.5*side)
		g._add("face","print",Vector3(.617*side,1.355,0),Vector3(.53,.53,1),badge,angle,44)
		for j in 6:
			g.box(Vector3(side*.616,.256+.041*j,0),Vector3(.017,.02,.459),BASALT,"alloy",Basis.IDENTITY,44)
	g.box(Vector3(0,1.283,-.385),Vector3(.859,1.196,.027),paint.darkened(.19),"alloy",Basis.IDENTITY,44)
	for j in 6:
		g.box(Vector3(0,1.549+.04*j,-.404),Vector3(.578,.019,.023),BASALT,"alloy",Basis.IDENTITY,44)
	_drinks(coffee,badge)
	# Card slot, backlit keypad, and a metal chute with a weather flap.
	g._add("reader","alloy",Vector3(.426,1.123,.393),Vector3.ONE,Color.WHITE,Basis.IDENTITY,62)
	g.box(Vector3(.426,.817,.428),Vector3(.115,.018,.015),IVORY,"glow",Basis.IDENTITY,62)
	g.box(Vector3(-.148,.286,.397),Vector3(.774,.224,.049),BASALT,"alloy")
	g.box(Vector3(-.148,.306,.423),Vector3(.713,.143,.024),STEEL,"alloy",Basis(Vector3.RIGHT,-.116))
	g.box(Vector3(-.148,.371,.444),Vector3(.754,.037,.052),IVORY,"alloy",Basis.IDENTITY,44)
	g.shade(Vector3.ZERO,2.08,1.75,.43)
	g.pop()

func _drinks(coffee: bool, badge: Color) -> void:
	var colours := [Color("582c21"),Color("a16843"),Color("653627")] if coffee else [
		Color("e88427"),Color("eeb941"),Color("c05324")]
	g.box(Vector3(-.148,1.072,.216),Vector3(.776,1.212,.027),TYRE,"alloy")
	for row in 5:
		var y := .497+.233*row
		g.box(Vector3(-.148,y,.308),Vector3(.77,.036,.155),BASALT,"alloy",Basis.IDENTITY,62)
		for col in 5:
			if (col*4+row+int(g.frame.origin.z+g.frame.origin.x))%13==0: continue
			var can := Vector3(-.448+.15*col,y+.112,.309)
			g.round_post(can,.107,.186,colours[(row+col/3)%3],"alloy",Basis.IDENTITY,44)
			g.round_post(can+Vector3.UP*.097,.103,.011,IVORY,"alloy",Basis.IDENTITY,44)
			var turn := Basis(Vector3.UP,.314*sin(col*5.4+row*.82+g.frame.origin.z))
			g._add("face","print",can+turn.z*.054,Vector3(.08,.08,1),badge,turn,44)
	g.box(Vector3(-.148,1.654,.332),Vector3(.702,.021,.085),IVORY,"glow",Basis.IDENTITY,62)
	g.face(Vector3(-.148,1.072,.389),.774,1.212,0,"case",Basis.IDENTITY,62)

func _bike(p: Vector3, yaw: float) -> void:
	g.push(p,yaw)
	var paint: Color = g.pick([Color("cc522d"),Color("32776c"),Color("ded3aa"),YELLOW])
	for side in [-1,1]:
		var center := Vector3(.535*side,.349,0)
		g._add("tyre","plain",center,Vector3.ONE*.693,TYRE,Basis(Vector3.RIGHT,PI/2),73)
		for i in 6:
			g.box(center,Vector3(.637,.009,.009),STEEL,"alloy",Basis(Vector3.BACK,i*PI/6),46)
		g.round_post(center,.089,.138,STEEL,"alloy",Basis(Vector3.RIGHT,PI/2),72)
	var seat := Vector3(-.223,.88,0)
	var crank := Vector3(-.06,.334,0)
	var fork := Vector3(.336,.79,0)
	for segment in [
		[seat,crank],[seat,Vector3(-.535,.349,0)],[crank,Vector3(-.535,.349,0)],
		[seat,fork],[crank,fork],[fork,Vector3(.535,.349,0)]
	]:
		g.rod(segment[0],segment[1],.042,paint,"alloy",77)
	g.rod(fork,fork+Vector3(-.038,.237,0),.037,STEEL,"alloy",77)
	g.rod(fork+Vector3(-.038,.237,-.235),fork+Vector3(-.038,.237,.235),.042,TYRE,"plain",76)
	g.rod(crank,seat+Vector3.UP*.111,.039,STEEL,"alloy",76)
	g.box(seat+Vector3.UP*.107,Vector3(.272,.064,.171),TYRE,"plain",Basis.IDENTITY,76)
	g.round_post(crank,.206,.057,BASALT,"alloy",Basis(Vector3.RIGHT,PI/2),72)
	g.rod(crank,crank+Vector3(-.099,-.317,-.115),.029,BASALT,"alloy",66)
	g.collider(Vector3.UP*.421,Vector3(1.67,.842,.29))
	g.shade(Vector3.ZERO,2.43,.81,.44)
	g.pop()
