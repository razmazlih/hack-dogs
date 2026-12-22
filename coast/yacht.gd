extends RefCounted
## A sloop's transverse stations, cambered sail panels and running rigging.
const Hull = preload("res://coast/marine_mesh.gd")
const WHITE := Color("ece9df")
const TEAK := Color("9f7451")
const STEEL := Color("b3b5b4")
const NAVY := Color("1c3044")
const LINE := Color("544f49")
const DASH := Color("cd4928")
var m := Hull.new()
var trim := NAVY
var sail := Color("fff4dc")

func build(i: int) -> Hull:
	trim = [NAVY,Color("267977"),Color("9a3228"),Color("e2c286")][i%4]
	sail = [Color("fff5dc"),Color("d9c6aa"),Color("f5ecd1"),Color("f8ede7")][i%4]
	var points: Array[Vector3] = []
	# Stations run from broad transom to a steeply raked stem.
	for j in 21:
		var t := j/20.
		var w := maxf(.022,1.352*(1.-pow(absf((t-.375)/.625),2.19)))
		points.append(Vector3(-4.46+9.26*t,.674+.24*t*t+.012*cos(t*TAU),w))
	for j in 20:
		var p := points[j]
		var q := points[j+1]
		for s: int in [-1,1]:
			var a := p*Vector3(1,1,s)
			var b := q*Vector3(1,1,s)
			var a1 := a-Vector3.UP*.174
			var b1 := b-Vector3.UP*.174
			var a2 := a*Vector3(.983,0,.826)-Vector3.UP*.16
			var b2 := b*Vector3(.983,0,.826)-Vector3.UP*.16
			m.quad(a,b,b1,a1,WHITE)
			m.quad(a1,b1,b2,a2,trim)
			m.quad(a2,b2,b2*Vector3(.97,0,.41)-Vector3.UP*.73,a2*Vector3(.97,0,.41)-Vector3.UP*.73,LINE)
			m.spar(a,b,.042,TEAK)
			m.spar(a+Vector3.UP*.504,b+Vector3.UP*.504,.018,STEEL)
			if j%3==0:
				m.spar(a,a+Vector3.UP*.513,.026,STEEL)
		m.quad(p,q,q*Vector3(1,1,-1),p*Vector3(1,1,-1),WHITE)
	m.box(Vector3(-4.36,.33,0),Vector3(.16,.71,1.69),trim)
	m.box(Vector3(-4.55,.196,0),Vector3(.39,.094,1.4),TEAK)
	m.box(Vector3(-.32,.92,0),Vector3(3.82,.415,1.805),WHITE)
	m.box(Vector3(-.29,1.128,0),Vector3(3.67,.23,1.792),NAVY,Hull.GLASS)
	m.box(Vector3(-.24,1.25,0),Vector3(3.68,.11,1.8),WHITE)
	m.box(Vector3(-.81,1.319,0),Vector3(.786,.061,.91),TEAK)
	for s in [-1,1]:
		for j in 4:
			m.box(Vector3(-1.97+j*1.034,1.121,.901*s),Vector3(.077,.242,.052),WHITE)
		m.box(Vector3(-3.11,.917,.657*s),Vector3(1.627,.318,.374),WHITE)
		m.box(Vector3(-3.11,1.072,.657*s),Vector3(1.645,.074,.39),trim)
		m.spar(Vector3(.158,10.11,0),Vector3(-.071,.827,1.23*s),.017,LINE)
		m.spar(Vector3(.25,7.24,0),Vector3(.17,5.22,.94*s),.021,STEEL)
	m.box(Vector3(.207,5.902,0),Vector3(.111,10.63,.114),STEEL)
	m.box(Vector3(.207,5.232,0),Vector3(.088,.054,1.927),WHITE)
	m.box(Vector3(.207,11.226,0),Vector3(.097,.15,.091),Color("ffb065"),Hull.LIGHT)
	m.spar(Vector3(.219,10.814,0),Vector3(4.71,.95,0),.022,LINE)
	m.spar(Vector3(.21,11.087,0),Vector3(-4.36,.882,0),.018,LINE)
	m.spar(Vector3(.188,1.89,0),Vector3(-3.82,1.977,-.51),.091,WHITE)
	if i%4==2:
		# Sail stowed along the boom while moored.
		m.spar(Vector3(.127,2.067,0),Vector3(-3.82,2.137,-.51),.267,NAVY)
		m.box(Vector3(-3.36,1.94,0),Vector3(1.59,.077,1.73),NAVY)
		for s: int in [-1,1]:
			m.spar(Vector3(-3.893,1.012,.768*s),Vector3(-3.81,1.925,.768*s),.047,STEEL)
			m.spar(Vector3(-3.11,1.036,.768*s),Vector3(-2.866,1.925,.768*s),.047,STEEL)
	else:
		_cloth(false)
		_cloth(true)
	return m

func _point(jib: bool, u: float, v: float) -> Vector3:
	var tack := Vector3(.676,1.59,.09) if jib else Vector3(.099,1.944,0)
	var clew := Vector3(4.6,1.,0) if jib else Vector3(-3.81,1.983,-.506)
	var peak := Vector3(.315,10.51,0) if jib else Vector3(.146,11.016,0)
	var p := tack.lerp(clew,u).lerp(peak,v)
	p.z -= (.61 if jib else .69)*sin(u*PI)*pow(1.-v,.95)
	p.x += (-.138 if jib else -.416)*u*sin(v*PI)
	return p

func _cloth(jib: bool) -> void:
	for j in 23:
		for k in 7:
			var u := k/7.
			var v := j/23.
			var a := _point(jib,u,v)
			var b := _point(jib,(k+1)/7.,v)
			var c := _point(jib,(k+1)/7.,(j+1)/23.)
			var p := _point(jib,u,(j+1)/23.)
			var dyestuff := trim if (not jib and j in [1,16]) or (jib and j==0) else sail
			if j==22: m.tri(a,b,c,dyestuff,Hull.SAIL)
			else: m.quad(a,b,c,p,dyestuff,Hull.SAIL)
			if k==6 or (not jib and k==0): m.spar(b,c,.024,STEEL)
