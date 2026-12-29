extends Node3D
## Persistent sets for the six neighbourhood stories. All geometry is
## local to the set, so the same focus and viewing points also work on a moving ferry.
const Swell = preload("res://coast/swell.gd")
const Geometry = preload("res://world/geometry.gd")
const PANELS = preload("res://art/world/stories/panels.webp")
const PRINTS = preload("res://art/world/stories/prints.webp")
const DEFAULTS := [
	Vector3(-89,0,16), Vector3(-89,0,-42), Vector3(-61,0,-19),
	Vector3(7,0,-45), Vector3(-86,0,-27), Vector3(-61,0,21)
]
const OFFSETS := [
	Vector3(-6.3,0,-3.8), Vector3(-34,-.62,0), Vector3(2,0,.7),
	Vector3(1.94,0,2), Vector3(2.4,0,5), Vector3(1.85,0,-10)
]
const FACE := [1.32, PI/2, -PI/2, -PI/2, -PI/2, -PI/2]
const LOOK := [
	Vector3(0,1.58,0), Vector3(0,2.27,0), Vector3(0,1.66,0),
	Vector3(0,2.26,0), Vector3(0,1.64,0), Vector3(0,1.59,0)
]
const VIEW := [
	Vector3(.38,1.80,5.84), Vector3(3.7,3.72,13.66), Vector3(1.77,2.39,5.82),
	Vector3(-1.53,2.51,6.45), Vector3(.38,1.72,6.52), Vector3(.79,1.98,5.62)
]
const METAL := Color("657075")
const BLACK := Color("23262e")
const NAVY := Color("193042")
const IVORY := Color("fae7bd")
const WHITE := Color("e9e7db")
const OAK := Color("b27b48")
const WALNUT := Color("6d422c")
const BRASS := Color("cea253")
const TEAL := Color("21736c")
const RED := Color("b43d2e")
const ORANGE := Color("ed6727")
const PINK := Color("ff549c")
const PURPLE := Color("a674fb")
const AQUA := Color("54f8ec")
const GOLD := Color("ffbf52")
const GREEN := Color("65ff95")
const AMBER := Color("ff8d2a")
const BLUE := Color("326692")
const FERRY := 1
const BATCH_ORIGIN := Vector3(24,0,24)

var _geometry: Geometry
var _locations: Array[Vector3] = []
var _sites: Array[Node3D] = []
var _animations: Array[Array] = []
var _choices := [-1,-1,-1,-1,-1,-1]
var _building := 0
var _time := 0.0
var _sailing := 0.0
var _water: ShaderMaterial
var storm := false

func build(anchors: Array, water: ShaderMaterial = null) -> void:
	if _geometry: return
	_water = water
	_geometry = Geometry.new(self)
	# The set library has its own material instances, independent of the city network.
	var signs: ShaderMaterial = _geometry.materials["sign"]
	signs.set_shader_parameter("sheet",PANELS)
	signs.set_shader_parameter("grid",Vector2(4,5))
	signs.set_shader_parameter("energy",.73)
	var prints: ShaderMaterial = _geometry.materials["window"]
	prints.set_shader_parameter("sheet",PRINTS)
	prints.set_shader_parameter("grid",Vector2(3,2))
	prints.set_shader_parameter("window",false)
	prints.set_shader_parameter("energy",.17)
	_geometry.materials["neon"] = _luminous(Color.WHITE)
	for i in DEFAULTS.size():
		var lead: Vector3 = anchors[i] if i<anchors.size() and anchors[i] is Vector3 else DEFAULTS[i]
		lead.y = 0.0
		var at := lead+Vector3(OFFSETS[i])
		_locations.append(at)
		var site := Node3D.new()
		site.name = "Story_%d" % i
		add_child(site)
		site.position = at
		site.rotation.y = FACE[i]
		_sites.append(site)
		_animations.append([])
	# The moored, inactive ferry is already present during the investigation.
	_replace(FERRY,-1)

func stage_node(index: int) -> Node3D:
	return _sites[index]

func focus_point(index: int) -> Vector3:
	if index<0 or index>=_sites.size(): return global_position
	return _sites[index].to_global(LOOK[index])

func view_point(index: int) -> Vector3:
	if index<0 or index>=_sites.size(): return global_position
	var view := _sites[index].to_global(VIEW[index])
	if index==FERRY:
		# Rise above the lifeguard shelter when returning close to shore.
		view.y += smoothstep(-114.7,-110.2,view.x)*smoothstep(-45.0,-38.0,view.z)*3.45
	return view

func resolve(index: int, choice: int) -> void:
	if index<0 or index>=_sites.size() or choice< -1 or choice>2: return
	if _choices[index]==choice: return
	_replace(index,choice)

func _replace(index: int, choice: int) -> void:
	_building = index
	var site := _sites[index]
	_animations[index].clear()
	for part in site.get_children():
		site.remove_child(part)
		part.queue_free()
	_choices[index] = choice
	if index==FERRY:
		_sailing = 0.0
		if _water: _water.set_shader_parameter(&"ferry_sailing",choice==1)
		site.position = _locations[index]
		site.rotation = Vector3(0,PI/2,0)
	elif choice<0:
		return
	# Shift the batch origin inside one city cell so that small props share draws.
	var batch := Node3D.new()
	batch.name = "Set"
	batch.position = -BATCH_ORIGIN
	site.add_child(batch)
	_geometry.root = batch
	_geometry.rng.seed = 8239+index*100+choice
	_geometry.push(BATCH_ORIGIN)
	match index:
		0: _stage(choice)
		1: _ferry(choice)
		2: _gallery(choice)
		3: _birthday(choice)
		4: _garden(choice)
		5: _music(choice)
	_geometry.pop()
	_geometry.finish()
	_solid_props(index,choice)
	for group: GeometryInstance3D in batch.get_children():
		group.visibility_range_end = 138 if index==FERRY else 64
		if group.material_override == _geometry.materials["neon"]:
			group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _solid_props(index: int, choice: int) -> void:
	# Ground-level scenery has simple collision proxies. The greenhouse doorway stays clear.
	match index:
		0:
			_solid(Vector3(0,.18,0),Vector3(4.72,.36,2.43))
			_solid(Vector3(0,1.63,-.88),Vector3(4.36,2.89,.16))
			if choice!=1:
				for side in [-1,1]: _solid(Vector3(1.84*side,.98,.46),Vector3(.74,1.23,.59))
		2:
			if choice!=2:
				_solid(Vector3(0,1.49,0),Vector3(4.76,2.99,.17))
			else:
				_solid(Vector3(.61,1.07,.4),Vector3(1.32,2.14,.56))
		3:
			if choice==0: _solid(Vector3(0,.5,0),Vector3(2.46,1.,.95))
			else:
				for j in [-1,0,1]: _solid(Vector3(j*1.24,1.15,0),Vector3(.73,2.3,.48))
		4:
			if choice==0:
				for side in [-1,1]: _solid(Vector3(2.26*side,.41,.65),Vector3(1.49,.82,.55))
			elif choice==2:
				_solid(Vector3(-2.7,.95,.64),Vector3(.88,1.9,.88))
		5:
			_solid(Vector3(0,1.22,0),Vector3(3.29,2.45,.76))
			for side in [-1,1]: _solid(Vector3(side*2.08,.7,.03),Vector3(.86,1.4,.68))

func _solid(at: Vector3, dimensions: Vector3) -> void:
	var prop := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = dimensions
	collider.shape = volume
	prop.add_child(collider)
	prop.position = at
	_sites[_building].add_child(prop)

func _luminous(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = Color.WHITE
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission_energy_multiplier = 1.6
	return mat

func _process(delta: float) -> void:
	if _sites.is_empty(): return
	_time += delta
	var boat := _sites[FERRY]
	var at := _locations[FERRY]
	# Follow an oval whose nearest edge stays beyond the surf. Bow follows the tangent.
	if _choices[FERRY]==1:
		_sailing += delta*.124
		at += Vector3(11.0*(cos(_sailing)-1),0,-26.0*sin(_sailing))
		boat.rotation.y = atan2(26.0*cos(_sailing),-11.0*sin(_sailing))
	var heading := boat.rotation.y
	var forward := Vector2(cos(heading),-sin(heading))
	var tilt := Swell.motion(Vector2(at.x,at.z),forward,_time,storm,1.68)
	boat.position = at+Vector3.UP*(tilt.y-Swell.SEA_LEVEL)*.813
	boat.rotation = Vector3(tilt.x*.67,heading,tilt.z*.796)
	if _water:
		_water.set_shader_parameter(&"harbour_ferry",Vector4(at.x,at.z,forward.x*1.68,forward.y*1.68))
	var camera := get_viewport().get_camera_3d()
	for i in _sites.size():
		if _animations[i].is_empty(): continue
		if camera and camera.global_position.distance_squared_to(_sites[i].global_position)>3600: continue
		for anim: Dictionary in _animations[i]:
			var node: Node3D = anim.node
			match anim.kind:
				"bar":
					var h: float = anim.height * (.71+.26*sin(_time*4.7+anim.phase)+.19*cos(_time*6.3+anim.phase*1.6))
					node.scale.y = h
					node.position.y = anim.base+h*.5
				"pulse": node.light_energy = anim.energy*(.69+.30*sin(_time*3.1+anim.phase))
				"beat": node.rotation.z = .126*sin(_time*5.1+anim.phase)
				"turn": node.rotation.z = _time*anim.speed
				"float": node.position.y = anim.base+.077*sin(_time*1.7+anim.phase)

func _light(p: Vector3, color: Color, energy: float, radius: float, phase := -1.0) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = radius
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 16.0
	lamp.distance_fade_length = 12.0
	lamp.position = p
	_sites[_building].add_child(lamp)
	if phase>=0:
		_animations[_building].append({"kind":"pulse","node":lamp,"phase":phase,"energy":energy})

func _part(parent: Node3D, kind: String, p: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	visual.mesh = _geometry.mesh(kind)
	visual.material_override = mat
	visual.position = p
	visual.rotation = rot
	visual.scale = size
	visual.visibility_range_end = 70
	parent.add_child(visual)
	return visual

func _sign(p: Vector3, w: float, tile: int, yaw := 0.0) -> void:
	var g := _geometry
	g.push(p,yaw)
	g.box(Vector3.ZERO,Vector3(w+.12,w*.284+.12,.14),BLACK,"alloy")
	g.face(Vector3.BACK*.075,w,w*.28125,tile)
	g.pop()

func _print(p: Vector3, size: float, tile: int, angle := 0.0) -> void:
	var g := _geometry
	var turn := Basis(Vector3.BACK,angle)
	g.box(p,Vector3(size*1.115,size*1.143,.055),IVORY,"plain",turn)
	g.face(p+Vector3.BACK*.033,size,size,tile,"window",turn)

func _arc(a: Vector3, b: Vector3, fall: float, bulbs: int, palette: Array) -> void:
	var g := _geometry
	var last := a
	for i in range(1,bulbs+1):
		var f := float(i)/bulbs
		var light := a.lerp(b,f)-Vector3.UP*sin(f*PI)*fall
		g.rod(last,light,.021,BLACK)
		g.round_post(light-Vector3.UP*.047,.046,.104,BLACK)
		g.ball(light-Vector3.UP*.123,Vector3(.105,.16,.105),palette[i%palette.size()],"neon")
		last = light

func _equalizer(base: Vector3, width: float, height: float, count: int, colors: Array) -> void:
	var materials := []
	for c: Color in colors:
		materials.append(_luminous(c))
	var spacing := width/count
	for i in count:
		var at := base + Vector3.RIGHT*((i+.5)*spacing-width*.5)
		var bar := _part(_sites[_building],"box",at,Vector3(spacing*.72,.15,.043),materials[i%materials.size()])
		_animations[_building].append({"kind":"bar","node":bar,"base":base.y,"height":height,"phase":i*.72})

func _speaker(p: Vector3, size: float, accent: Color) -> void:
	var g := _geometry
	g.push(p)
	g.box(Vector3(0,.68,0)*size,Vector3(.72,1.36,.67)*size,BLACK,"alloy")
	for h in [.449,1.067]:
		var d := .54 if h<1 else .262
		var face := Vector3(0,h,.351)*size
		var turn := Basis(Vector3.RIGHT,PI/2)
		g.round_post(face,d*size,.048*size,accent,"alloy",turn)
		g.round_post(face+Vector3.BACK*.029*size,d*.87*size,.05*size,Color("10151b"),"plain",turn)
		g.ball(face+Vector3.BACK*.067*size,Vector3(d*.43,d*.43,.115)*size,METAL,"alloy")
	g.box(Vector3(.241,1.212,.343)*size,Vector3(.07,.039,.033)*size,accent,"neon")
	g.pop()

func _microphone(p: Vector3) -> void:
	var g := _geometry
	g.round_post(p+Vector3.UP*.043,.37,.086,BLACK)
	g.round_post(p+Vector3.UP*.776,.042,1.52,METAL)
	g.rod(p+Vector3(0,1.49,0),p+Vector3(-.31,1.57,-.227),.056,BLACK)
	g.ball(p+Vector3(-.34,1.58,-.247),Vector3.ONE*.124,METAL,"alloy")

func _guitar(p: Vector3, tint: Color) -> void:
	var g := _geometry
	g.push(p)
	g.ball(Vector3(0,.246,0),Vector3(.51,.505,.177),tint,"timber")
	g.ball(Vector3(0,.49,0),Vector3(.37,.413,.15),tint,"timber")
	g.round_post(Vector3(0,.427,.081),.159,.031,BLACK,"plain",Basis(Vector3.RIGHT,PI/2))
	g.box(Vector3(0,.895,.029),Vector3(.077,.724,.089),WALNUT,"timber")
	g.box(Vector3(0,1.26,.027),Vector3(.122,.183,.105),tint,"timber")
	for i in 9:
		g.box(Vector3(0,.644+.063*i,.087),Vector3(.086,.009,.011),BRASS,"alloy")
	for i in 3:
		g.box(Vector3(0,1.21+.046*i,.025),Vector3(.186,.021,.029),WHITE,"alloy")
		g.rod(Vector3((i-1)*.019,.214,.103),Vector3((i-1)*.019,1.25,.103),.005,WHITE)
	g.pop()

func _stage(choice: int) -> void:
	var g := _geometry
	var tone: Color = [PINK,GOLD,PURPLE][choice]
	g.box(Vector3(0,.153,0),Vector3(4.68,.306,2.42),WALNUT,"timber")
	g.box(Vector3(0,.329,0),Vector3(4.74,.073,2.46),OAK,"deck")
	g.shade(Vector3.ZERO,6.48,3.67,.68)
	g.box(Vector3(0,.205,1.224),Vector3(4.44,.04,.027),tone,"neon")
	for side in [-1,1]:
		g.round_post(Vector3(2.16*side,1.93,-.86),.112,3.68,METAL)
		g.round_post(Vector3(2.16*side,1.98,-.56),.094,3.55,METAL)
		for i in 9:
			var a := 2.16*float(side)
			g.rod(Vector3(a,i*.357+.421,-.86),Vector3(a,i*.357+.748,-.56),.042,METAL)
		if choice!=1: _speaker(Vector3(side*1.84,.365,.49),1.03,tone)
	g.rod(Vector3(-2.162,3.728,-.86),Vector3(2.162,3.728,-.86),.112,METAL)
	for side in [-1,1]:
		g.rod(Vector3(1.31*side,3.728,-.86),Vector3(1.31*side,3.56,-.643),.059,METAL)
	_sign(Vector3(0,3.162,-.638),3.48,choice)
	if choice==0:
		g.box(Vector3(0,1.57,-.922),Vector3(4.21,2.48,.097),NAVY,"alloy")
		_equalizer(Vector3(0,.52,-.827),3.61,1.63,22,[AQUA,PINK,PURPLE])
		for i in range(-4,5):
			g.ball(Vector3(.443*i,2.47,-.776),Vector3.ONE*.131,PINK,"neon")
		_light(Vector3(1.33,1.44,.03),PINK,1.66,3.77,0)
		_light(Vector3(-1.33,1.44,.03),AQUA,1.66,3.77,PI)
	elif choice==1:
		_arc(Vector3(-2.18,2.68,-.53),Vector3(2.18,2.68,-.53),.63,17,[GOLD,IVORY])
		_guitar(Vector3(-1.07,.372,.411),Color("b46929"))
		g.round_post(Vector3(-.42,.66,-.134),.086,.59,BLACK)
		g.round_post(Vector3(-.42,.985,-.134),.569,.112,WALNUT,"timber")
		_bouquet(Vector3(1.32,.369,.51),PINK,.95)
		_light(Vector3(0,2.01,.51),GOLD,1.51,3.65)
	else:
		g.box(Vector3(0,1.57,-.921),Vector3(4.21,2.48,.097),Color("151229"))
		for j in 44:
			var x := g.rng.randf_range(-1.96,1.96)
			g.ball(Vector3(x,g.rng.randf_range(.64,2.51),-.856),Vector3.ONE*g.rng.randf_range(.021,.057),IVORY,"neon")
		for i in 3:
			var last := Vector3.ZERO
			for j in 26:
				var x := j*.141-1.76
				var p := Vector3(x,1.19+i*.261+sin(x*3.41)*.21,-.681)
				if j>0: g.rod(last,p,.046,AQUA if i==1 else PURPLE,"neon")
				last = p
		_light(Vector3(.72,1.61,-.31),PURPLE,1.94,4.6,.5)

func _ferry(choice: int) -> void:
	var g := _geometry
	_hull()
	var nameplate := 19 if choice<0 else 3+choice
	# Aluminium deckhouse, forward wheelhouse and vented mast.
	g.box(Vector3(2.56,2.18,0),Vector3(4.89,2.22,3.72),WHITE,"alloy")
	g.box(Vector3(2.56,1.49,0),Vector3(4.97,.156,3.81),TEAL,"alloy")
	g.box(Vector3(2.56,3.37,0),Vector3(5.36,.181,4.19),NAVY,"alloy")
	g.box(Vector3(3.28,4.07,0),Vector3(2.94,1.32,3.17),WHITE,"alloy")
	g.box(Vector3(3.28,4.79,0),Vector3(3.24,.174,3.52),IVORY,"alloy")
	g.box(Vector3(3.28,4.93,0),Vector3(3.32,.127,3.56),TEAL,"alloy")
	var glass := Color("203c4b")
	for j in range(-1,2):
		g.box(Vector3(4.78,4.17,j*1.01),Vector3(.094,.65,.892),glass,"glass",Basis(Vector3.BACK,.122))
		g.box(Vector3(5.04,2.43,j*1.05),Vector3(.052,.828,.873),glass,"glass")
	g.round_post(Vector3(2.63,5.91,0),.111,2.01,METAL)
	g.round_post(Vector3(2.63,6.65,0),.345,.232,WHITE)
	g.box(Vector3(2.63,6.812,0),Vector3(1.816,.096,.226),WHITE,"alloy")
	g.ball(Vector3(2.63,7.035,0),Vector3.ONE*.163,ORANGE,"neon")
	g.round_post(Vector3(1.152,4.12,-.468),.521,1.51,NAVY)
	g.round_post(Vector3(1.152,4.52,-.468),.544,.28,ORANGE)
	for side in [-1,1]:
		g.push(Vector3.ZERO,0 if side==1 else PI)
		g.box(Vector3(3.31*side,4.124,1.606),Vector3(2.63,.696,.083),glass,"glass")
		g.box(Vector3(3.31*side,4.124,1.676),Vector3(.089,.781,.12),WHITE,"alloy")
		g.ball(Vector3(4.61*side,4.953,1.771),Vector3.ONE*.161,RED if side==-1 else GREEN,"neon")
		for j in range(5):
			g.box(Vector3(side*(.689+j*.922),2.322,1.879),Vector3(.774,1.11,.113),glass,"glass")
			g.box(Vector3(side*(.689+j*.922),2.62,1.95),Vector3(.751,.045,.04),METAL)
		for j in 5:
			var vent := Vector3((j*.84-3.12)*side,.651,2.201)
			g.round_post(vent,.237,.082,METAL,"alloy",Basis(Vector3.RIGHT,PI/2))
			g.round_post(vent+Vector3.BACK*.029,.153,.078,NAVY,"glass",Basis(Vector3.RIGHT,PI/2))
		_sign(Vector3(2.456*side,3.24,2.129),2.597,18)
		for j in 13:
			var x: float = (-6.516+1.029*j)*side
			g.round_post(Vector3(x,1.667,2.133),.055,.969,WHITE)
			if j>0:
				for h in [1.647,2.153]:
					g.rod(Vector3(x,h,2.133),Vector3(x-1.029*side,h,2.133),.054,IVORY)
		for x in [-5.12,-1.17,3.79]:
			g.rod(Vector3(x,1.504,2.145),Vector3(x,.722,2.319),.057,WALNUT,"timber")
			g._add("tyre","plain",Vector3(x,.711,2.346),Vector3.ONE*.818,BLACK,Basis(Vector3.RIGHT,PI/2),100)
		var ring := Vector3(5.042*side,1.877,2.228)
		g._add("tyre","plain",ring,Vector3.ONE*.813,ORANGE,Basis(Vector3.RIGHT,PI/2),100)
		for j in 4:
			var turn := Basis(Vector3.BACK,j*PI/2)
			g.box(ring+turn.y*.376,Vector3(.091,.076,.071),WHITE,"plain",turn)
		g.pop()
	for j in range(-1,2):
		g.round_post(Vector3(6.111,1.477,j*1.178),.246,.482,METAL)
		g.round_post(Vector3(6.111,1.732,j*1.178),.342,.123,METAL)
	for side in [-1,1]:
		g.rod(Vector3(5.85,2.153,2.133*side),Vector3(7.852,2.244,0),.062,WHITE)
	g.round_post(Vector3(7.85,1.722,0),.067,.966,WHITE)
	g.box(Vector3(-3.29,1.196,0),Vector3(6.632,.117,4.23),OAK,"deck")
	g.box(Vector3(-6.89,1.27,0),Vector3(.36,.156,4.26),NAVY,"alloy")
	for x in [-6.11,-.566]:
		for z in [-1.74,1.74]:
			g.round_post(Vector3(x,2.82,z),.083,3.17,METAL)
	for h in [3.59,4.276]:
		g.rod(Vector3(-6.11,h,1.74),Vector3(-.566,h,1.74),.078,METAL)
		for x in [-5.125,-1.455]:
			g.rod(Vector3(x,h,1.74),Vector3(x,h,1.964),.071,METAL)
	_sign(Vector3(-3.29,3.975,1.97),3.982,nameplate)
	if choice==0:
		for i in 13:
			g.ball(Vector3(-6.112+.464*i,2.186,2.133),Vector3.ONE*.134,[AQUA,PINK,GOLD][i%3],"neon")
		_arc(Vector3(-6.16,4.44,-1.7),Vector3(-.55,4.44,-1.7),.64,18,[AQUA,PINK,GOLD])
		for x in [-5.66,-.99]:
			_speaker(Vector3(x,1.247,.75),1.27,PINK)
			_light(Vector3(x,2.69,-.29),AQUA if x< -2 else PINK,2.54,4.93,x+6.3)
		g.box(Vector3(-3.219,1.784,.346),Vector3(2.664,1.085,.83),NAVY,"alloy")
		_equalizer(Vector3(-3.219,1.36,.783),2.56,.84,16,[AQUA,PINK])
		_performer(Vector3(-3.32,1.246,-.425))
	elif choice==1:
		g.box(Vector3(-3.33,3.97,0),Vector3(5.88,.142,3.634),TEAL,"alloy")
		for i in 5:
			for side in [-1,1]:
				var p := Vector3(-5.34+i*1.03,1.648,side*.957)
				g.box(p,Vector3(.58,.231,1.233),BLUE,"plaster")
				g.box(p+Vector3(-.277,.39,0),Vector3(.146,.717,1.233),BLUE,"plaster",Basis(Vector3.BACK,.14))
				g.box(p-Vector3.UP*.19,Vector3(.215,.42,.847),METAL,"alloy")
		for side in [-1,1]:
			for i in 3:
				var a := Vector3(-6.994,.097,side*(1.82-i*.25))
				var b := Vector3(-12.3+i*1.8,.03,side*(2.59+i*.314))
				g.rod(a,b,.137,Color("ddf4ea"),"plain")
	else:
		g.box(Vector3(-3.317,4.306,0),Vector3(5.72,.121,3.69),IVORY if choice==2 else TEAL,"plaster")
		if choice==2:
			_arc(Vector3(-6.16,4.02,-1.7),Vector3(-.57,4.02,-1.7),.52,17,[IVORY,GOLD])
			for i in range(-1,2):
				var base := Vector3(-3.216+i*1.49,1.256,0)
				g.round_post(base+Vector3.UP*.306,.073,.611,METAL)
				g.round_post(base+Vector3.UP*.634,.59,.103,WALNUT,"timber")
			_guitar(Vector3(-3.789,1.263,.269),OAK)
			_microphone(Vector3(-2.574,1.263,.369))
			_light(Vector3(-3.13,2.955,0),GOLD,2.46,5.21)
		else:
			for x in [-5.17,-3.51,-1.84]:
				g.box(Vector3(x,1.749,-.19),Vector3(1.51,.978,1.86),TEAL,"plaster")
				for side in [-1,1]:
					g.box(Vector3(x+side*.465,1.75,-.19),Vector3(.072,1.01,1.903),IVORY,"timber")

func _hull() -> void:
	# Bow, flared topsides, waterline, transom and deck share frames along the keel.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var lines := [[-7.1,1.86],[-6.466,2.246],[-4.02,2.296],[3.687,2.296],[5.68,2.13],[7.08,1.31],[7.98,.044]]
	var bands := [[-.61,.54],[-.12,.822],[.42,.934],[.81,.978],[.94,1.0],[1.19,1.0]]
	var paint := [RED,NAVY,WHITE,ORANGE,NAVY]
	var previous: Array[Vector3] = []
	for line: Array in lines:
		var ring: Array[Vector3] = []
		for side in [-1,1]:
			for step: Array in bands:
				var width: float = line[1]*step[1]
				var x: float = line[0]*lerpf(.856,1.0,step[1])
				ring.append(Vector3(x,step[0],side*width))
		if not previous.is_empty():
			for offset in [0,6]:
				for i in 5:
					var j: int = offset+i
					_quad(tool,previous[j],previous[j+1],ring[j+1],ring[j],paint[i])
			_quad(tool,previous[5],ring[5],ring[11],previous[11],IVORY)
		if previous.is_empty() or line==lines.back():
			for j in 5:
				_quad(tool,ring[j],ring[j+1],ring[j+7],ring[j+6],paint[j])
		previous = ring
	tool.generate_normals()
	var hull := MeshInstance3D.new()
	hull.mesh = tool.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/keel.gdshader")
	mat.set_shader_parameter("fleck",preload("res://art/world/cement.webp"))
	mat.set_shader_parameter("salt",preload("res://art/world/sand.webp"))
	hull.material_override = mat
	hull.visibility_range_end = 138
	_sites[FERRY].add_child(hull)

func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	tool.set_color(color)
	for p: Vector3 in [a,b,c,c,d,a]: tool.add_vertex(p)

func _performer(p: Vector3) -> void:
	var figure := Node3D.new()
	_sites[FERRY].add_child(figure)
	figure.position = p
	var shirt := StandardMaterial3D.new()
	shirt.albedo_color = Color("6d427b")
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("aa6646")
	var dark := StandardMaterial3D.new()
	dark.albedo_color = NAVY
	for side in [-1,1]:
		_part(figure,"post",Vector3(side*.126,.43,0),Vector3(.173,.86,.219),dark)
		_part(figure,"post",Vector3(side*.296,1.143,.042),Vector3(.141,.513,.165),shirt,Vector3(-.26,0,.22*side))
		_part(figure,"post",Vector3(side*.24,.98,.219),Vector3(.116,.43,.129),skin,Vector3(1.026,0,-.256*side))
	_part(figure,"ball",Vector3(0,1.119,0),Vector3(.56,.81,.341),shirt)
	_part(figure,"ball",Vector3(0,1.609,0),Vector3(.318,.384,.318),skin)
	_part(figure,"ball",Vector3(0,1.742,-.049),Vector3(.354,.197,.357),dark)
	_part(figure,"box",Vector3(0,1.642,.148),Vector3(.267,.074,.062),dark)
	for side in [-1,1]: _part(figure,"ball",Vector3(side*.171,1.643,0),Vector3(.078,.182,.147),dark)
	_animations[FERRY].append({"kind":"beat","node":figure,"phase":.41})


func _gallery(choice: int) -> void:
	var g := _geometry
	g.shade(Vector3.ZERO,5.92,1.93,.55)
	for side in [-1,1]:
		g.box(Vector3(2.323*side,1.52,0),Vector3(.112,3.04,.131),BLACK,"alloy")
		g.box(Vector3(2.323*side,.09,0),Vector3(.71,.177,.57),METAL,"alloy")
	if choice==2:
		# The hoarding is gone. Its bare support and the rolled canvas remain.
		g.box(Vector3(0,2.971,0),Vector3(4.78,.138,.142),METAL,"alloy")
		for i in 3:
			g.rod(Vector3(-2.3,.151+.194*i,.233),Vector3(-.63,.151+.194*i,.233),.202,[OAK,IVORY,RED][i],"plaster")
		g.push(Vector3(.614,0,.423),-.14)
		for side in [-1,1]:
			g.rod(Vector3(side*.621,.032,-.122),Vector3(0,2.12,-.174),.079,WALNUT,"timber")
		_print(Vector3(0,1.294,.015),1.16,1)
		_sign(Vector3(0,.552,.117),1.286,8)
		g.pop()
		return
	g.rod(Vector3(-2.32,2.961,-.027),Vector3(2.32,2.961,-.027),.095,BLACK)
	_sign(Vector3(0,2.964,.076),3.332,6+choice)
	if choice==0:
		g.box(Vector3(0,1.513,-.065),Vector3(4.62,2.08,.121),NAVY,"timber")
		_print(Vector3(-1.359,1.49,.042),1.539,0,-.026)
		_print(Vector3(.126,1.414,.062),1.156,2,.035)
		_print(Vector3(1.504,1.51,.044),1.17,5,-.137)
		for a: Vector3 in [Vector3(-.764,1.267,.108),Vector3(1.187,1.206,.106)]:
			g.rod(Vector3(.172,1.98,.106),a,.027,RED,"plain")
			g.ball(a,Vector3.ONE*.072,RED)
		for side in [-1,1]:
			var p := Vector3(side*2.281,.425,.51)
			g.round_post(p,.156,.85,RED)
			g.round_post(p+Vector3.UP*.259,.169,.125,IVORY)
	else:
		_arc(Vector3(-2.323,3.09,.029),Vector3(2.323,3.09,.029),.305,15,[GOLD,IVORY])
		for row in 2:
			var y := 1.341+1.141*row
			g.rod(Vector3(-2.323,y,0),Vector3(2.323,y,0),.034,WALNUT,"timber")
			for j in range(-1,2):
				var p := Vector3(j*1.425,y-.484,.054)
				_print(p,.843,[3,1,4,4,2,1][row*3+j+1],sin(row+j*2.33)*.081)
				g.box(p+Vector3.UP*.451,Vector3(.078,.144,.111),OAK,"timber")
		_light(Vector3(0,2.22,.86),GOLD,1.67,4.72)

func _birthday(choice: int) -> void:
	var g := _geometry
	var tone: Color = [GOLD,AQUA,RED][choice]
	var palette: Array = [[GOLD,PINK,IVORY],[AQUA,IVORY],[RED,AMBER]][choice]
	for side in [-1,1]:
		g.round_post(Vector3(2.23*side,2.15,-.22),.097,4.3,BLACK)
		g.round_post(Vector3(2.23*side,.15,-.22),.551,.30,METAL)
		_arc(Vector3(2.23*side,4.27,-.22),Vector3(1.0,5.726,3.07),.611,9,palette)
	_arc(Vector3(-2.23,4.27,-.22),Vector3(2.23,4.27,-.22),.51,13,palette)
	_sign(Vector3(0,3.156,-.19),3.39,9+choice)
	g.rod(Vector3(-2.29,3.16,-.34),Vector3(2.29,3.16,-.34),.071,BLACK)
	g.shade(Vector3.ZERO,5.75,1.85,.47)
	if choice==0:
		g.box(Vector3(0,.456,0),Vector3(2.311,.908,.836),Color("683740"),"plaster")
		g.box(Vector3(0,.952,0),Vector3(2.469,.112,.946),OAK,"timber")
		for j in 3:
			var p := Vector3.UP*(1.126+j*.193)
			g.round_post(p,.871-.188*j,.224,Color("ea9b83"),"plaster")
			g.round_post(p+Vector3.UP*.085,.893-.188*j,.063,IVORY,"plain")
		for j in range(-2,3):
			g.round_post(Vector3(j*.09,1.733,0),.037,.206,PINK)
			g.ball(Vector3(j*.09,1.883,0),Vector3(.057,.095,.057),GOLD,"neon")
		for side in [-1,1]:
			_gift(Vector3(side*.866,1.011,.083),.409,TEAL if side<0 else RED)
			_balloons(Vector3(1.73*side,0,.166),palette)
	elif choice==1:
		# Three turquoise lanterns carry the siblings' signal.
		for i in range(-1,2):
			var p := Vector3(1.27*i,1.41+.24*cos(i*PI),0)
			g.rod(p,Vector3(p.x,2.87,0),.036,BLACK)
			g.ball(p,Vector3(.71,1.02,.71),AQUA,"neon")
			for side in [-1,1]:
				g.round_post(p+Vector3.UP*.46*side,.413,.14,BRASS)
			for j in range(-2,3):
				g.round_post(p+Vector3.UP*.137*j,.74-.046*abs(j),.023,METAL)
			_light(p+Vector3.BACK*.44,AQUA,1.66,3.13,float(i+1)*2.1)
	else:
		for i in range(-1,2):
			var p := Vector3(i*1.202,1.49,0)
			g.round_post(p-Vector3.UP*.731,.095,1.51,METAL)
			g.round_post(p,.991,.18,RED,"alloy",Basis(Vector3.RIGHT,PI/2))
			g.rod(p+Vector3(-.32,0,.128),p+Vector3(.321,0,.128),.091,IVORY,"neon")
			for side in [-1,1]:
				g.rod(p+Vector3(.319,0,.128),p+Vector3(.061,side*.258,.128),.09,IVORY,"neon")
		_balloons(Vector3(-1.95,0,.088),palette)
	if choice!=1: _light(Vector3(.36,2.09,.5),tone,2.47,4.05,.1)

func _gift(base: Vector3, s: float, color: Color) -> void:
	var g := _geometry
	g.box(base+Vector3.UP*s*.5,Vector3.ONE*s,color)
	g.box(base+Vector3.UP*s*.5,Vector3(.17,1.05,1.02)*s,BRASS,"alloy")
	g.box(base+Vector3.UP*s*.54,Vector3(1.03,.14,1.035)*s,IVORY)
	for i in [-1,1]:
		g._add("tyre","alloy",base+Vector3(.127*i,1.103,0)*s,Vector3(.363,.256,.168)*s,BRASS,Basis(Vector3.RIGHT,PI/2),55)

func _balloons(base: Vector3, palette: Array) -> void:
	var g := _geometry
	for i in 5:
		var p := base+Vector3(cos(i*2.39)*.273,1.659+.258*i,sin(i*2.39)*.276)
		g.rod(base,p,.012,IVORY,"plain")
		var mat := StandardMaterial3D.new()
		mat.albedo_color = palette[i%palette.size()]
		mat.roughness = .254
		var balloon := _part(_sites[_building],"ball",p,Vector3(.466,.536,.466),mat)
		_animations[_building].append({"kind":"float","node":balloon,"base":p.y,"phase":2.3*i})
	g.box(base+Vector3.UP*.112,Vector3(.244,.224,.244),BRASS,"alloy")

func _bouquet(p: Vector3, color: Color, scale: float) -> void:
	var g := _geometry
	g.push(p)
	g.round_post(Vector3.UP*.231*scale,.452*scale,.462*scale,Color("ad5833"),"cement")
	g.round_post(Vector3.UP*.448*scale,.511*scale,.11*scale,OAK,"timber")
	g.shrub(Vector3.UP*.412*scale,.628*scale)
	for i in 13:
		var flower := Vector3(.29*sin(i*2.41),1.01+.149*sin(i*1.48),.271*cos(i*2.41))*scale
		g.rod(Vector3.UP*.388*scale,flower,.023*scale,TEAL,"plain")
		g.ball(flower,Vector3.ONE*.149*scale,color if i%3!=1 else IVORY)
		g.ball(flower+Vector3(.015,.058,.047)*scale,Vector3.ONE*.056*scale,BRASS)
	g.pop()

func _garden(choice: int) -> void:
	var g := _geometry
	# Keep the shutter, controls and central entrance visible and usable.
	var hue: Color = [PINK,IVORY,GREEN][choice]
	var plaque := Vector3(-2.128,1.513,.501) if choice!=2 else Vector3(-2.619,.863,1.194)
	_sign(plaque,1.53,12+choice)
	g.round_post(Vector3(plaque.x,plaque.y*.5,plaque.z-.054),.071,plaque.y,WALNUT,"timber")
	if choice==0:
		_arc(Vector3(-2.91,3.28,.469),Vector3(2.91,3.28,.469),.412,17,[PINK,GOLD,IVORY])
		for side in [-1,1]:
			g.rod(Vector3(2.91*side,3.28,-.23),Vector3(2.91*side,3.28,.469),.041,BLACK)
			g.box(Vector3(2.241*side,.221,.654),Vector3(1.482,.442,.596),OAK,"timber")
			for i in range(-1,2):
				_bouquet(Vector3(2.262*side+i*.484,.443,.644),[PINK,GOLD,RED][i+1],.711)
			for i in 9:
				var p := Vector3(2.173*side,1.409+i*.218,.31)
				g.shrub(p-Vector3.UP*.18,.427,Color("cddca3"))
				g.ball(p+Vector3(.121*sin(i*2.14),0,.187),Vector3.ONE*.175,[PINK,IVORY,GOLD][i%3])
	elif choice==1:
		_bouquet(Vector3(-1.85,0,.654),IVORY,1.048)
		for i in 8:
			var p := Vector3(-1.036+.47*sin(2.413*i),.052,.546+i*.113)
			g.ball(p,Vector3(.112,.07,.102),IVORY)
			g.round_post(p+Vector3.UP*.057,.058,.125,GOLD,"neon")
		_light(Vector3(-1.293,.596,.931),GOLD,1.62,2.93)
	else:
		var pot := Vector3(-2.706,0,.644)
		g.round_post(pot+Vector3.UP*.276,.949,.557,Color("ad5d3f"),"cement")
		g.round_post(pot+Vector3.UP*.552,1.018,.113,OAK,"timber")
		g.rod(pot,pot+Vector3.UP*2.05,.126,WALNUT,"trunk")
		for i in 9:
			var top := pot+Vector3(.548*sin(i*2.41),1.82+i*.135,.445*cos(i*2.41))
			g.rod(pot+Vector3.UP*1.295,top,.06,WALNUT,"timber")
			g.shrub(top-Vector3.UP*.33,.944,Color("c8dbba"))
			g.ball(top,Vector3.ONE*.11,GOLD)
		for j in range(3):
			_bouquet(Vector3(1.456+j*.541,0,.746),GOLD,.603)
	if choice!=1: _light(Vector3(0,2.04,1.053),hue,1.093,4.51)

func _music(choice: int) -> void:
	var g := _geometry
	var tone: Color = [GREEN,RED,AMBER][choice]
	g.shade(Vector3.ZERO,4.98,1.98,.538)
	# An oversized roadside tape deck replays the rhythm of the signal sequence.
	g.box(Vector3(0,1.16,0),Vector3(3.17,2.254,.702),NAVY,"alloy")
	g.box(Vector3(0,2.38,0),Vector3(3.36,.167,.793),BRASS,"alloy")
	_sign(Vector3(0,2.955,0),2.718,15+choice)
	for i in range(-2,3):
		var p := Vector3(.475*i,.285,.386)
		g.box(p,Vector3(.392,.113,.107),tone if i==choice-1 else WHITE,"alloy")
	for side in [-1,1]:
		_speaker(Vector3(2.08*side,0,.026),1.121,tone)
		g.round_post(Vector3(2.08*side,1.693,.025),.095,.404,BLACK)
		g.ball(Vector3(2.08*side,1.93,.025),Vector3.ONE*.333,tone,"neon")
	if choice==0:
		_equalizer(Vector3(0,.583,.384),2.76,1.43,19,[TEAL,GREEN,AQUA])
		for i in 5:
			var p := Vector3(0,.025,1.34+i*.514)
			for side in [-1,1]:
				g.rod(p,p+Vector3(.713*side,0,-.28),.05,GREEN,"neon")
	elif choice==1:
		var center := Vector3(0,1.358,.409)
		g.round_post(center,1.71,.122,BLACK,"alloy",Basis(Vector3.RIGHT,PI/2))
		for j in 4:
			var mat := METAL if j%2==0 else BLACK
			g.round_post(center+Vector3.BACK*(.079+.019*j),1.532-.054*j,.036,mat,"alloy",Basis(Vector3.RIGHT,PI/2))
		g.round_post(center+Vector3.BACK*.208,.788,.081,RED,"plain",Basis(Vector3.RIGHT,PI/2))
		for side in [-1,1]:
			g.box(center+Vector3(.096*side,0,.278),Vector3(.092,.333,.055),IVORY,"neon")
	else:
		g.box(Vector3(0,1.358,.397),Vector3(2.714,1.496,.132),IVORY,"alloy")
		g.box(Vector3(0,1.444,.492),Vector3(2.336,.783,.09),BLACK,"alloy")
		g.box(Vector3(0,.881,.554),Vector3(1.81,.199,.087),ORANGE,"plain")
		var hub := _luminous(GOLD)
		for side in [-1,1]:
			var p := Vector3(side*.63,1.436,.565)
			g.round_post(p,.621,.127,METAL,"alloy",Basis(Vector3.RIGHT,PI/2))
			var pivot := Node3D.new()
			_sites[_building].add_child(pivot)
			pivot.position = p+Vector3.BACK*.086
			for i in 3:
				_part(pivot,"box",Vector3.ZERO,Vector3(.493,.049,.041),hub,Vector3(0,0,i*PI/3))
			_animations[_building].append({"node":pivot,"kind":"turn","speed":-2.13})
	_light(Vector3(0,1.43,1.29),tone,1.87,4.11,.3)
