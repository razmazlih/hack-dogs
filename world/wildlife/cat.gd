extends "res://world/wildlife/animal_mesh.gd"
## Axes in metres, +Z toward the nose. Parts 0–3 are trunk, skull and ears,
## 4–7 are limbs, 8 is the tail and 9 is the blinking eye assembly, 10 is the muzzle.
const PALE := Color("f5e5cb")
const INK := Color("291f24")
const PINK := Color("c57466")
var _fur: Color
var _rest := false
var _fold := false

func create(coat: int) -> ArrayMesh:
	_fur = [Color("d78338"),Color("383841"),Color("988779")][coat]
	_rest = coat==1
	_fold = coat==0
	if _rest:
		tube([
			[Vector3(0,.077,-.211),.005,.005],[Vector3(0,.083,-.193),.064,.061],
			[Vector3(0,.092,-.142),.097,.091],[Vector3(0,.081,-.06),.103,.083],
			[Vector3(0,.075,.033),.097,.075],[Vector3(0,.078,.119),.091,.076],
			[Vector3(0,.086,.168),.062,.053],[Vector3(0,.091,.201),.01,.01]
		],12,_fur,0)
		tube([
			[Vector3(0,.084,-.176),.025,.022],[Vector3(-.074,.043,-.219),.021,.021],
			[Vector3(-.142,.026,-.181),.02,.022],[Vector3(-.151,.021,-.078),.018,.018],
			[Vector3(-.136,.017,.033),.016,.018],[Vector3(-.126,.014,.083),.015,.016],
			[Vector3(-.113,.016,.1),.012,.011],[Vector3(-.104,.016,.106),.001,.001]
		],8,_fur,8,Vector3.UP)
	else:
		tube([
			[Vector3(0,.213,-.214),.005,.005],[Vector3(0,.208,-.194),.052,.046],
			[Vector3(0,.207,-.153),.077,.076],[Vector3(0,.197,-.107),.071,.081],
			[Vector3(0,.184,-.031),.073,.084],[Vector3(0,.19,.054),.078,.088],
			[Vector3(0,.202,.113),.073,.083],[Vector3(0,.222,.158),.064,.068],
			[Vector3(0,.259,.178),.056,.062],[Vector3(0,.278,.201),.041,.045],
			[Vector3(0,.286,.231),.009,.009]
		],12,_fur,0)
		tube([
			[Vector3(0,.223,-.17),.018,.021],[Vector3(0,.237,-.214),.022,.023],
			[Vector3(.003,.264,-.254),.021,.021],[Vector3(.011,.317,-.279),.02,.021],
			[Vector3(.019,.373,-.286),.019,.019],[Vector3(.031,.431,-.281),.019,.02],
			[Vector3(.047,.486,-.274),.018,.019],[Vector3(.068,.524,-.259),.017,.018],
			[Vector3(.091,.534,-.242),.016,.016],[Vector3(.108,.518,-.231),.014,.014],
			[Vector3(.114,.502,-.229),.01,.012],[Vector3(.115,.496,-.229),.001,.001]
		],8,_fur,8)
	var head := Vector3(0,.111,.167) if _rest else Vector3(0,.288,.222)
	tube([
		[head+Vector3(0,.004,-.074),.005,.004],[head+Vector3(0,.008,-.054),.052,.05],
		[head+Vector3(0,.006,-.024),.069,.064],[head+Vector3(0,.001,.016),.074,.065],
		[head+Vector3(0,-.004,.044),.063,.058],[head+Vector3(0,-.01,.063),.05,.045],
		[head+Vector3(0,-.018,.078),.033,.033],[head+Vector3(0,-.022,.089),.012,.018]
	],14,_fur,1)
	for sign_x: int in [-1,1]:
		_legs(sign_x)
		_ear(head,sign_x)
		_face(head,sign_x)
	var nose := head+Vector3(0,-.019,.097)
	triangle(nose+Vector3(-.012,.005,0),nose+Vector3(.012,.005,0),nose+Vector3(0,-.007,.002),PINK,10)
	triangle(nose+Vector3(-.012,.005,0),nose+Vector3(0,.01,-.016),nose+Vector3(.012,.005,0),Color("b76d60"),10)
	oval(head+Vector3(0,-.048,.074),Vector3(.027,.011,.019),PALE,10)
	return finish()

func _legs(s: int) -> void:
	var front := 4 if s==-1 else 5
	var back := front+2
	var x := s*.047
	if _rest:
		oval(Vector3(x,.027,.151),Vector3(.033,.028,.088),_fur,front,.55)
		oval(Vector3(x,.021,.238),Vector3(.026,.02,.043),PALE,front,1.)
		oval(Vector3(x,.063,-.104),Vector3(.057,.057,.094),_fur,back,.43)
		return
	tube([
		[Vector3(x*.68,.247,.109),.008,.009,.0],[Vector3(x*.845,.224,.109),.024,.038,.06],
		[Vector3(x*.927,.194,.107),.032,.045,.14],
		[Vector3(x,.153,.098),.027,.034,.29],[Vector3(x,.12,.101),.024,.026,.55],
		[Vector3(x,.077,.123),.018,.021,.8],[Vector3(x,.038,.132),.016,.017,.975],
		[Vector3(x,.011,.147),.018,.012,1.,PALE]
	],8,_fur,front)
	tube([
		[Vector3(x*.67,.255,-.15),.006,.009,.0],[Vector3(x*.929,.199,-.149),.036,.055,.119],
		[Vector3(x,.15,-.122),.034,.049,.28],[Vector3(x,.108,-.124),.025,.034,.477],
		[Vector3(x,.076,-.169),.02,.022,.652],[Vector3(x,.054,-.169),.017,.017,.807],
		[Vector3(x,.014,-.145),.018,.012,1.,PALE]
	],8,_fur,back)
	for leg in [front,back]:
		var foot := Vector3(x,.017,.148 if leg==front else -.136)
		oval(foot,Vector3(.023,.016,.034),PALE,leg,1.,8)
		for i in range(-1,2):
			oval(foot+Vector3(i*.012,-.004,.023),Vector3(.009,.011,.013),PALE,leg,1.,5,3)

func _ear(head: Vector3, s: int) -> void:
	var id := 2 if s==-1 else 3
	var a := head+Vector3(.013*s,.047,.012)
	var b := head+Vector3(.072*s,.012,-.006)
	var c := head+Vector3(.067*s,.104,-.011)
	var d := head+Vector3(.038*s,.041,-.049)
	var inner := head+Vector3(.045*s,.061,.009)
	if _fold and s==1:
		c += Vector3(.013,.008,.007)
		c.y -= .035
		var corner := c+Vector3(-.011,-.02,.043)
		triangle(c,b,corner,_fur.darkened(.31),id,.81)
		triangle(a,c,corner,_fur.lightened(.11),id,.84)
	triangle(a,d,b,_fur,id,.11)
	triangle(c,d,a,_fur,id,.7)
	triangle(b,d,c,_fur.darkened(.11),id,.8)
	triangle(a,b,inner,_fur,id,.1)
	triangle(c,a,inner,PINK.darkened(.16),id,.51)
	triangle(b,c,inner,PINK,id,.61)
	triangle(a,c,a.lerp(inner,.264),_fur.lightened(.29),id,.53)

func _face(head: Vector3, s: int) -> void:
	var eye := head+Vector3(.034*s,.009,.0746)
	var turn := Basis(Vector3.UP,.616*s)*Basis(Vector3.BACK,.204*s)
	oval(eye,Vector3(.0176,.0104,.0072),INK,9,0.,9,4,turn)
	if not _rest:
		oval(eye+turn.z*.004,Vector3(.0137,.0081,.0054),Color("c8bd63"),9,0.,9,4,turn)
		oval(eye+turn.z*.0073,Vector3(.0054,.0084,.0034),Color("141711"),9,0.,7,4,turn)
		oval(eye+turn*Vector3(-.004,.004,.0099),Vector3.ONE*.0026,Color.WHITE,9,0.,5,3,turn)
	oval(head+Vector3(.016*s,-.033,.076),Vector3(.024,.017,.021),PALE,10)
	for j in 5:
		var a := head+Vector3(.024*s,-.037+.0031*j,.093)
		var b := a+Vector3(.029*s,.002+.002*j,.007)
		var c := b+Vector3((.059+.006*cos(j))*s,-.031+.009*j,-.011)
		strip([[a,a+Vector3.UP*.00098,0.],[b,b+Vector3.UP*.00078,.5],[c,c+Vector3.UP*.00016,1.]],PALE,10)
	for i in 3:
		var dot := head+Vector3((.018+.005*i)*s,-.031-.002*i,.097-.001*i)
		triangle(dot+Vector3.RIGHT*.0014,dot-Vector3.RIGHT*.0014,dot+Vector3.UP*.0023,INK,10)
	var mouth := head+Vector3(0,-.024,.0975)
	strip([[mouth,mouth+Vector3.RIGHT*.001,.0],
		[mouth+Vector3(.001*s,-.02,-.004),mouth+Vector3(.002*s,-.02,-.004),.5],
		[mouth+Vector3(.023*s,-.022,-.007),mouth+Vector3(.023*s,-.024,-.007),1.]],INK,10)
