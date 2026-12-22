extends RefCounted
## Small ground details, in metres. The road, promenade and sidewalk meshes
## have slightly different top surfaces even though their physics is flush.
const Geometry = preload("res://world/geometry.gd")
const Streets = preload("res://world/streets.gd")
const DETAIL = preload("res://world/street_wear.gdshader")
const MARK = preload("res://world/pavement_marks.gdshader")
const DUST := Color("32251c")
const RUST := Color("562a11")
const SOOT := Color("201c19")
const PAPER := Color("eee6ce")
const BLADES := [Color("938d47"),Color("708038"),Color("969d48"),Color("b69d60")]
const LEAVES := [Color("6f8036"),Color("869640"),Color("728044"),Color("698441")]
const ROAD := .000
const PAVERS := -.035
const FORECOURT := -.001
const PROM := .005

# UV2.x selects a mask in the translucent surface.
enum Mask { CONTACT, SPILL, CRACK, JOINTS, SKID }
class Tile:
	var objects := SurfaceTool.new()
	var marks := SurfaceTool.new()
	func _init() -> void:
		objects.begin(Mesh.PRIMITIVE_TRIANGLES)
		objects.set_uv(Vector2.ZERO)
		objects.set_uv2(Vector2.ZERO)
		objects.set_smooth_group(-1)
		marks.begin(Mesh.PRIMITIVE_TRIANGLES)

var _rng := RandomNumberGenerator.new()
var _cells: Dictionary[Vector2i,Tile] = {}
var _tile: Tile

func build(g: Geometry) -> void:
	_rng.seed = 982738
	_market(g)
	_gutters()
	var detail := ShaderMaterial.new()
	detail.shader = DETAIL
	var stain := ShaderMaterial.new()
	stain.shader = MARK
	for key: Vector2i in _cells:
		var batch := _cells[key]
		batch.objects.generate_normals()
		var mesh := batch.objects.commit()
		batch.marks.commit(mesh)
		mesh.surface_set_material(0,detail)
		mesh.surface_set_material(1,stain)
		var node := MeshInstance3D.new()
		node.name = "GroundDetail_%d_%d" % [key.x,key.y]
		node.mesh = mesh
		node.extra_cull_margin = .09
		node.visibility_range_end = 22.+mesh.get_aabb().size.length()*.5
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.root.add_child(node)

func _at(p: Vector3) -> void:
	var key := Vector2i(roundi((p.x+82.)/58.),roundi((p.z-17.)/58.))
	if not _cells.has(key): _cells[key] = Tile.new()
	_tile = _cells[key]

func _market(g: Geometry) -> void:
	# The highest traffic is under the first three awnings. Worn heel
	# arcs, a torn slip, and two pieces of fruit rolled under the counter.
	_at(Vector3(-85,0,21))
	for z: float in [21.3,14.9,8.5,1.95,-7.4]:
		for s: int in [-1,1]:
			var post := Vector3(-83.4,FORECOURT,z+s*2.57)
			_stamp(post,.39,.34,.68,Mask.SPILL,RUST)
			_stamp(post,.21,.21,.69,Mask.CONTACT,SOOT)
		for i in 4:
			var q := Vector3(_rng.randf_range(-84.3,-83.52),FORECOURT,z+_rng.randf_range(-2.,2.))
			_scuff(q,_rng.randf_range(-1.8,1.8))
	_stamp(Vector3(-83.276,FORECOURT,22.85),.89,.45,.34,Mask.SPILL,RUST,.29)
	_citrus(g,Vector3(-83.368,FORECOURT,22.916),.132,.573)
	_citrus(g,Vector3(-83.650,FORECOURT,22.618),.128,-.69)
	_tuft(Vector3(-83.465,FORECOURT,23.878),.128,true)
	_tuft(Vector3(-83.47,FORECOURT,17.529),.081,false)
	_slip(Vector3(-85.415,PROM,21.58),.85,.187,true)
	_slip(Vector3(-84.015,FORECOURT,14.72),1.13,.213,false)
	_slip(Vector3(-90.504,PROM,18.733),-1.42,.147,false)
	_stamp(Vector3(-87.157,PROM,20.726),.76,.48,.228,Mask.SPILL,DUST,.774)
	_scuff(Vector3(-87.04,PROM,20.55),.2)
	_scuff(Vector3(-88.742,PROM,21.719),-.82)
	# Cracked expansion joints on the stone walk, away from the clear centre.
	for x: float in [-91.37,-84.63]:
		for j in range(-10,11):
			var z := 14.*j-6.
			if _rng.randf()<.42 and absf(z-16.)>11.: continue
			var sign_x := 1 if x< -88 else -1
			var p := Vector3(x+.155*sign_x,PROM,z+_rng.randf_range(-.39,.39))
			_at(p)
			_tuft(p,_rng.randf_range(.061,.14),j%3==0)
			_crack(p,Vector3.RIGHT*sign_x,_rng.randf_range(.31,.92))
	# Discarded takeaway cups and occasional receipts collect at bins.
	for bin_at: Vector2 in [Vector2(-92.88,24.44),Vector2(-101.08,5.61)]:
		var p := Vector3(bin_at.x,FORECOURT,bin_at.y)
		_at(p)
		_stamp(p,.968,1.02,.49,Mask.SPILL,DUST)
		_tuft(p+Vector3(.28,0,-.079),.117,false)
		_cup(p+Vector3(.458,0,.237),1.714)
		_slip(p+Vector3(.623,0,-.127),.38,.152,false)
	for p: Vector3 in [Vector3(-91.85,FORECOURT,15.938),Vector3(-91.841,FORECOURT,16.634),
			Vector3(-76.132,FORECOURT,32.22),Vector3(-75.8,FORECOURT,12.945)]:
		_at(p)
		_tuft(p,_rng.randf_range(.147,.218),true)
	var split := Vector3(-91.215,PROM,17.27)
	_tuft(split,.148,true)
	_tuft(split+Vector3.BACK*.114,.075,false)
	_crack(split,Vector3(.974,0,-.231),.693)
	_stamp(split,.663,.882,.27,Mask.SPILL,DUST)
	_stamp(Vector3(-76.062,FORECOURT,31.942),.806,.24,.324,Mask.SPILL,DUST)
	_slip(Vector3(-75.811,FORECOURT,32.29),-.774,.202,false)
	_cup(Vector3(-76.059,FORECOURT,31.281),1.49)

func _gutters() -> void:
	for x: int in Streets.XS:
		for z: int in [-99,-33,33,99]:
			for side: int in [-1,1]:
				var p := Vector3(x+5.5*side,ROAD,z)
				_edge(p,Vector3.RIGHT*side,Vector3.BACK,side==-1 and x==-68)
	for z: int in Streets.ZS:
		for x: int in [-34,34,102]:
			for side: int in [-1,1]:
				_edge(Vector3(x,-.001,z+5.5*side),Vector3.BACK*side,Vector3.RIGHT,false)

func _edge(p: Vector3, outward: Vector3, along: Vector3, market: bool) -> void:
	# Sidewalk is lower than the road except at the west market frontage.
	# Stay short of the painted junctions and leave the drain openings clear.
	var side := outward.x+outward.z
	var angle := 0. if along.z==1 else PI/2
	_at(p)
	_stamp(p+outward*.111+Vector3.UP*.0385,.209,30.16,.645,Mask.JOINTS,SOOT,angle)
	var silt := p+along*(13.33*side)-outward*.154
	_stamp(silt,.336,2.64,.451,Mask.SPILL,DUST,angle)
	if _rng.randf()<.38:
		_slip(silt+along*.175,_rng.randf_range(-.51,.51)+angle,_rng.randf_range(.123,.221),false)
	if _rng.randf()<.095:
		_cup(silt-along*.588,angle+.12)
	var count := _rng.randi_range(2,4)
	for j in count:
		var q := p+along*_rng.randf_range(-21.1,21.1)-outward*.018
		_tuft(q,_rng.randf_range(.072,.182),_rng.randf()<.32)
		if j==0:
			_tuft(q+along*.138,.066,false)
			_crack(q,-outward,_rng.randf_range(.263,.718))
			_stamp(q-outward*.164,.407,2.41,.24,Mask.SPILL,DUST,angle)
	if along.z==1.:
		var lamp := p+outward*.24+along*(-9. if side>0 else 13.)
		lamp.y = FORECOURT if market else PAVERS
		_tuft(lamp+along*.17,.152,true)
		_stamp(lamp+outward*.143,.68,.69,.468,Mask.SPILL,RUST)
		_tuft(lamp-outward*.251+along*.044-Vector3.UP*lamp.y,.104,false)
	if market:
		var q := p+along*8.22-outward*.025
		_tuft(q,.132,false)
		if p.z==33.:
			_tuft(p-along*11.154-outward*.014,.159,true)
			_tuft(p+along*14.75-outward*.028,.131,true)
			_crack(p+along*14.75-outward*.031,-outward,.68)

func _stamp(p: Vector3, w: float, h: float, alpha: float, type: int, tint: Color, yaw := 0.) -> void:
	var turn := Basis(Vector3.UP,yaw)
	var x := turn.x*w*.5
	var z := turn.z*h*.5
	var c := p+Vector3.UP*.0021
	var tool := _tile.marks
	tool.set_color(Color(tint,alpha))
	tool.set_uv2(Vector2(type,h))
	for v: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(-1,1)]:
		tool.set_uv(v)
		tool.add_vertex(c+v.x*x+v.y*z)

func _scuff(p: Vector3, yaw: float) -> void:
	for j in _rng.randi_range(1,3):
		_stamp(p+Basis(Vector3.UP,yaw).z*.025*j,_rng.randf_range(.095,.324),.027,.42,Mask.SKID,SOOT,yaw)

func _crack(p: Vector3, heading: Vector3, size: float) -> void:
	var from := p
	for j in 6:
		var to := from+heading.rotated(Vector3.UP,_rng.randf_range(-.724,.724))*size/6.
		var width := .023*(1.-j*.131)
		_stamp((from+to)*.5,width,(to-from).length()+width,.579,Mask.CRACK,SOOT,atan2(to.x-from.x,to.z-from.z))
		if j==2:
			var branch := heading.rotated(Vector3.UP,1.114)*size*.29
			_stamp(to+branch*.5,.008,branch.length(),.47,Mask.CRACK,SOOT,atan2(branch.x,branch.z))
		from = to

func _tuft(p: Vector3, height: float, broad: bool) -> void:
	_stamp(p,height*1.65,height*1.38,.71,Mask.CONTACT,SOOT)
	var straw: Color = BLADES[_rng.randi()%BLADES.size()]
	for i in _rng.randi_range(9,16):
		var leaf := broad and i%3!=2
		var facing := Basis(Vector3.UP,i*2.398+_rng.randf()*.5)
		var h := _rng.randf_range(.47,1.27)*height
		var lean := facing.z*height*_rng.randf_range(.21,.76)
		var root := p+facing.z*_rng.randf_range(.0,.036)
		var crosswise := (facing.x+Vector3.UP*_rng.randf_range(-.57,.57))*height
		var tint: Color = LEAVES[_rng.randi()%LEAVES.size()] if leaf else straw
		tint = Color(tint*_rng.randf_range(.78,1.21),.22)
		var end := root+lean+Vector3.UP*h*(.67 if leaf else 1.)
		_blade(root,end,crosswise*(.119 if leaf else .051),lean,tint)

func _blade(p: Vector3, tip: Vector3, r: Vector3, lean: Vector3, tint: Color) -> void:
	var t := _tile.objects
	var mid := p.lerp(tip,.602)-lean*.185+Vector3.UP*lean.length()*.235
	var lower := tint.darkened(.534)
	for step in [0,1,2,0,2,3,3,2,4]:
		t.set_color(lower if step<2 else tint)
		t.set_uv(Vector2(0. if step<2 else (.37 if step<4 else 1.),0.))
		match step:
			0: t.add_vertex(p-r*.26)
			1: t.add_vertex(p+r*.26)
			2: t.add_vertex(mid+r)
			3: t.add_vertex(mid-r)
			4: t.add_vertex(tip)

func _slip(p: Vector3, yaw: float, length: float, flyer: bool) -> void:
	var t := _tile.objects
	var turn := Basis(Vector3.UP,yaw)
	var width := length*(.72 if flyer else .429)
	_stamp(p,width*1.73,length*1.32,.72,Mask.CONTACT,SOOT,yaw)
	var seed_phase := _rng.randf()*TAU
	t.set_color(Color(PAPER,.63 if flyer else .48))
	for j in 5:
		for corner: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			var u := corner.x
			var v := (j+corner.y)*.2
			var h := .004+.007*sin(v*TAU*1.25)*sin(v*PI)+.027*pow(v,4.)*(.5+u)
			t.set_uv(Vector2(u,v))
			t.set_uv2(Vector2(seed_phase,0.))
			t.add_vertex(p+turn*Vector3(width*(u-.5),maxf(.0025,h),length*(v-.5)))

func _facet(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var t := _tile.objects
	t.set_color(color)
	t.add_vertex(a)
	t.add_vertex(c)
	t.add_vertex(b)

func _cup(p: Vector3, yaw: float) -> void:
	_stamp(p,.219,.185,.69,Mask.CONTACT,SOOT)
	_stamp(p,.418,.316,.411,Mask.SPILL,RUST,yaw)
	var turn := Basis(Vector3.UP,yaw)
	var c := p+Vector3.UP*.036-turn.z*.061
	var lip := p+Vector3.UP*.052+turn.z*.061
	for j in 12:
		var a := turn.x*cos(j*TAU/12.)+Vector3.UP*sin(j*TAU/12.)
		var b := turn.x*cos((j+1)*TAU/12.)+Vector3.UP*sin((j+1)*TAU/12.)
		var tint := Color("287064") if j%6!=0 else PAPER
		_facet(c,c+a*.036,c+b*.036,PAPER)
		_facet(c+a*.036,c+b*.036,lip+b*.049,tint)
		_facet(c+a*.036,lip+b*.049,lip+a*.049,tint)
		_facet(lip+a*.052,lip+b*.052,lip+b*.052+turn.z*.005,PAPER)
		_facet(lip+a*.052,lip+b*.052+turn.z*.005,lip+a*.052+turn.z*.005,PAPER)
		_facet(lip-turn.z*.022,lip+a*.048,lip+b*.048,Color("604135"))

func _citrus(g: Geometry, p: Vector3, diameter: float, lean: float) -> void:
	_stamp(p,diameter*1.77,diameter*1.55,.84,Mask.CONTACT,SOOT)
	# Same orange mesh and peel as the crates. A separate short range keeps
	# two loose oranges from extending the entire stall's culling bounds.
	var at := p+Vector3.UP*diameter*.458
	g._add("jaffa","harvest",at,Vector3.ONE*diameter,Color("eee2b7"),Basis(Vector3.RIGHT,lean),22)
