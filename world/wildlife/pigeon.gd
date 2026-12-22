extends "res://world/wildlife/animal_mesh.gd"
## Rock dove, in metres. The round keel, narrow tail and thick, curved collar
## share a surface with the remiges that fan open as the bird takes off.
const BACK := Color("8793a1")
const DARK := Color("414957")
const CROWN := Color("525d71")
const FEET := Color("bd625b")

func create() -> ArrayMesh:
	tube([
		[Vector3(0,.126,-.185),.038,.004,0.,DARK],
		[Vector3(0,.121,-.171),.042,.009,0.,DARK],
		[Vector3(0,.11,-.118),.038,.012],[Vector3(0,.104,-.086),.04,.029],
		[Vector3(0,.101,-.035),.053,.044],[Vector3(0,.103,.013),.058,.055],
		[Vector3(0,.115,.048),.048,.049,.5,CROWN],
		[Vector3(0,.13,.069),.039,.038,.7,CROWN],
		[Vector3(0,.14,.078),.018,.021,1.,CROWN]
	],9,BACK,0)
	tube([
		[Vector3(0,.111,.048),.044,.043,0.,CROWN],
		[Vector3(0,.131,.049),.042,.046,.15,Color("565168")],
		[Vector3(0,.148,.057),.035,.038,.28,Color("326562")],
		[Vector3(0,.167,.061),.029,.029,.46,Color("296356")],
		[Vector3(0,.184,.066),.029,.03,.75,CROWN],
		[Vector3(0,.199,.071),.032,.032,1.,CROWN],
		[Vector3(0,.216,.075),.027,.027,1.,CROWN],
		[Vector3(0,.227,.078),.016,.016,1.,CROWN],
		[Vector3(0,.231,.079),.002,.002,1.,CROWN]
	],9,CROWN,1)
	tube([
		[Vector3(0,.196,.092),.012,.01,1.,Color("ddd0be")],
		[Vector3(0,.196,.109),.01,.008,1.,Color("ebdfd7")],
		[Vector3(0,.192,.118),.007,.007,1.],
		[Vector3(0,.186,.135),.001,.001,1.]
	],6,Color("332e2f"),1)
	for s: int in [-1,1]:
		var retinal := Vector3(s*.029,.204,.081)
		oval(retinal,Vector3(.003,.006,.006),Color("ed9745"),1,1.,6,3)
		oval(retinal+Vector3.RIGHT*s*.0025,Vector3(.002,.0036,.0036),Color("1a1c20"),1,1.,5,3)
		_leg(s)
		_wing(s)
	return finish()

func _leg(s: int) -> void:
	var foot := 4 if s==-1 else 5
	var toe := Vector3(s*.017,.004,.022)
	tube([
		[Vector3(s*.018,.064,-.009),.008,.008,0.,BACK],
		[Vector3(s*.017,.037,-.006),.004,.004,.37],
		[toe,.003,.003,1.]
	],5,FEET,foot)
	for i in range(-1,2):
		triangle(toe+Vector3.RIGHT*.004,toe-Vector3.RIGHT*.004,
			toe+Vector3(i*.017,-.002,.026-absf(i)*.005),FEET,foot,1.)

func _wing(s: int) -> void:
	tube([
		[Vector3(s*.04,.135,-.16),.003,.003],
		[Vector3(s*.044,.134,-.124),.005,.011],
		[Vector3(s*.047,.126,-.074),.013,.023],
		[Vector3(s*.05,.12,-.025),.018,.037],
		[Vector3(s*.049,.116,.015),.019,.039],
		[Vector3(s*.044,.129,.047),.008,.023],
		[Vector3(s*.032,.14,.054),.001,.001]
	],7,Color("adb7c4"),2)
	var points := []
	for r: Array in [[.03,.141,-.082,.042],[.087,.151,-.095,.071],[.141,.15,-.089,.068],
			[.188,.147,-.08,.048],[.209,.144,-.077,.032]]:
		points.append([Vector3(s*r[0],r[1],r[2]),Vector3(s*r[0],r[1],r[3]),r[0]/.301])
	strip(points,Color("a4b1c1"),3)
	# Each primary shares its leading edge with the previous feather.
	for j in 8:
		var feather := []
		for k: float in [0.,.42,.84,1.]:
			var length := .209+k*(.052+.046*sin((j+.15)*.324))
			var z := .032-j*.013625-.036*k
			var outer := Vector3(s*length,.144-.019*k,z)
			var inner := outer-Vector3(0,0,.013625*(1.+k*.3))
			inner.x -= s*.008*k*k
			feather.append([inner,outer,k])
		strip(feather,DARK.lightened(.23-.009*j),3)
