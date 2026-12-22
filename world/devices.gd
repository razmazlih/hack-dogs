extends RefCounted
## The public device dictionaries contain stable world-space anchors. Working meshes,
## motors, lamps and tweens stay here so a save can restore an absolute state by ID.

const Geometry = preload("res://world/geometry.gd")
const DARK := Color("242b2d")
const RIM := Color("767571")
const BODY := Color("dcdad0")
const ORANGE := Color("efa42b")
const WARM := Color("ffce7a")
const CYAN := Color("21f9fc")
const RED := Color("ff3436")
const GREEN := Color("3dff94")
const OFF := Color("191c21")

var g: Geometry
var entries: Array[Dictionary] = []
var _parts: Dictionary = {}
var _lights: Array[Light3D] = []
var _blackout := false
var _night := false
var _nominal: Array[float] = []

func _init(builder: Geometry) -> void:
	g = builder

func _register(kind: String, title: String, p: Vector3, yaw := 0.0) -> Dictionary:
	var anchor := Node3D.new()
	anchor.transform = g.frame * Transform3D(Basis(Vector3.UP, PI + yaw), p)
	var at := anchor.position
	var id := "%s_%d_%d" % [kind,roundi(at.x*10),roundi(at.z*10)]
	assert(not _parts.has(id), "Duplicate device " + id)
	anchor.name = id
	g.root.add_child(anchor)
	var entry := {"kind": kind, "id":id, "node": anchor, "name":title, "zone":area_name(at)}
	entries.append(entry)
	var state := {"entry":entry,"mode":0,"lights":[]}
	_parts[id] = state
	return state

func area_name(p: Vector3) -> String:
	if p.x < -74: return "שוק המפרץ" if absf(p.z) < 67 else "טיילת הדקלים"
	if p.z < -60: return "המרינה"
	if p.z > 60: return "רובע המלאכה"
	if p.x > 65: return "מרכז העסקים"
	return "לב העיר"

func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	return mat

func _mesh(parent: Node3D, shape: String, p: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	view.mesh = g.mesh(shape)
	view.material_override = mat
	view.position = p
	view.scale = size
	view.visibility_range_end = 115
	parent.add_child(view)
	return view

func _indicator(state: Dictionary, parent: Node3D, p: Vector3, size: Vector3, shape := "box") -> void:
	var mat := _material(OFF)
	_mesh(parent, shape, p, size, mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	state.lights.append(mat)

func _light(mat: StandardMaterial3D, color: Color) -> void:
	mat.albedo_color = OFF if _blackout else color
	mat.emission_enabled = not _blackout and color != OFF
	if mat.emission_enabled:
		mat.emission = color
		mat.emission_energy_multiplier = 1.8

func _motor(state: Dictionary, local: Vector3) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.sync_to_physics = true
	body.transform = g.frame * Transform3D(Basis.IDENTITY,local)
	body.name = "Motor_" + state.entry.id
	g.root.add_child(body)
	state.motor = body
	state.rest = body.transform
	return body

func _collider(body: AnimatableBody3D, local: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = local
	body.add_child(col)

func _move(state: Dictionary, goal: Transform3D, duration: float) -> void:
	if state.has("tween") and state.tween.is_valid():
		state.tween.kill()
	var tween := g.root.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(state.motor,"transform",goal,duration)
	state.tween = tween

func lamp(p: Vector3, yaw: float, tall := true) -> void:
	g.push(p,yaw)
	var h := 6.25 if tall else 4.25
	g.round_post(Vector3(0,h/2,0),.127,h,DARK)
	g.round_post(Vector3(0,.35,0),.26,.70,DARK)
	g.round_post(Vector3(0,.065,0),.38,.13,DARK)
	g.collider(Vector3(0,h/2,0),Vector3(.22,h,.22))
	g.rod(Vector3(0,h-.54,0),Vector3(0,h,.77),.097,DARK)
	g.box(Vector3(0,h,1.08),Vector3(.46,.14,1.02),DARK,"alloy")
	g.shade(Vector3.ZERO,1.04,1.04,.47)
	var state := _register("lamp","תאורת רחוב",Vector3(0,h-.09,1.08))
	_indicator(state,state.entry.node,Vector3.ZERO,Vector3(.38,.065,.84))
	var light := OmniLight3D.new()
	light.position = Vector3.DOWN*.30
	light.omni_range = h+2.95
	light.omni_attenuation = 1.16
	light.distance_fade_enabled = true
	light.distance_fade_begin = 29
	light.distance_fade_length = 18
	state.entry.node.add_child(light)
	state.light = light
	g.pop()

func traffic(crossing: Vector3, x_id: int, z_id: int) -> void:
	# Four synchronized approaches share one controller. Place hardware between
	# carriageway and walkable strip, never on the pedestrian centre lines.
	var state := _register("traffic","בקר צומת",crossing+Vector3(-5.96,3.05,5.96))
	state.entry.crossing = crossing
	for k in 4:
		g.push(crossing,k*PI/2)
		g.push(Vector3(-5.96,0,5.96))
		g.round_post(Vector3(0,1.94,0),.099,3.88,RIM)
		g.round_post(Vector3(0,.26,0),.23,.52,DARK)
		g.collider(Vector3(0,1.93,0),Vector3(.16,3.86,.16))
		g.box(Vector3(0,3,.16),Vector3(.42,1.16,.27),DARK,"alloy")
		for i in 3:
			var y := 3.34-.34*i
			g.round_post(Vector3(0,y,.31),.314,.064,DARK,"plain",Basis(Vector3.RIGHT,PI/2),78)
			g.box(Vector3(0,y+.141,.40),Vector3(.275,.031,.21),DARK,"alloy",Basis.IDENTITY,78)
			_indicator(state,g.root,g.frame*Vector3(0,y,.351),Vector3(.24,.24,.24),"ball")
		if k%2 == 0:
			g.face(Vector3(0,3.98,.083),1.64,.41,40+x_id)
			g.face(Vector3(0,3.98,-.03),1.64,.41,44+z_id%4,"sign",Basis(Vector3.UP,PI))
		g.pop()
		g.pop()

func camera(p: Vector3, yaw := 0.0) -> void:
	g.push(p,yaw)
	g.box(Vector3(0,0,.08),Vector3(.22,.33,.16),BODY,"alloy")
	g.rod(Vector3(0,.035,.11),Vector3(0,-.15,.54),.095,RIM)
	var state := _register("camera","מצלמת אבטחה",Vector3(0,-.06,.56))
	var head: Node3D = state.entry.node
	state.rest = head.transform
	_mesh(head,"box",Vector3.ZERO,Vector3(.33,.26,.46),_material(BODY))
	_mesh(head,"box",Vector3(0,.118,-.045),Vector3(.36,.064,.59),_material(BODY))
	_mesh(head,"box",Vector3(0,0,-.24),Vector3(.285,.215,.041),_material(DARK))
	_mesh(head,"ball",Vector3(0,0,-.261),Vector3(.17,.17,.12),_material(Color("1f384a")))
	_indicator(state,head,Vector3(.112,-.07,-.26),Vector3(.037,.037,.031),"ball")
	g.pop()

func speaker(p: Vector3, yaw := 0.0) -> void:
	g.push(p,yaw)
	g.box(Vector3.ZERO,Vector3(.56,.89,.45),DARK,"alloy")
	g.box(Vector3(0,.01,.23),Vector3(.49,.80,.054),OFF)
	for i in 2:
		var y := .226 if i == 0 else -.138
		var d := .18 if i == 0 else .35
		for j in 3:
			g.round_post(Vector3(0,y,.27+.018*j),d*[1.0,.87,.5][j],.043,[RIM,DARK,OFF][j],"alloy",Basis(Vector3.RIGHT,PI/2),78)
	var state := _register("speaker","מערכת כריזה",Vector3(0,.04,.30))
	_indicator(state,state.entry.node,Vector3(-.178,.31,.02),Vector3(.047,.047,.026))
	g.pop()

func billboard(p: Vector3, yaw: float, width := 5.5, tile := 32) -> void:
	g.push(p,yaw)
	g.box(Vector3.ZERO,Vector3(width+.22,width/4+.22,.26),DARK,"alloy")
	g.box(Vector3(0,-width/8-.074,.14),Vector3(width,.06,.041),RIM,"alloy")
	var state := _register("billboard","לוח מודעות",Vector3(0,0,.14))
	var mat := g.materials["lit_sign"].duplicate() as ShaderMaterial
	mat.set_shader_parameter("display",true)
	state.screen = mat
	state.tile = tile
	var face := _mesh(state.entry.node,"face",Vector3.ZERO,Vector3(width,width/4,1),mat)
	face.rotation.y = PI
	g.pop()

func barrier(p: Vector3, width := 4.5) -> void:
	g.push(p)
	g.solid(Vector3(0,.59,0),Vector3(.53,1.18,.48),ORANGE,"alloy")
	g.box(Vector3(0,1.1,0),Vector3(.55,.25,.50),DARK,"alloy")
	var state := _register("barrier","מחסום חניון",Vector3(0,1.245,0))
	_indicator(state,state.entry.node,Vector3.ZERO,Vector3(.31,.13,.26))
	var arm := _motor(state, Vector3(0,1.02,.32))
	var span := Vector3(width,.164,.13)
	_mesh(arm,"box",Vector3(width/2,0,0),span,_material(BODY))
	var tape := _material(RED)
	for i in floori(width/.72):
		_mesh(arm,"box",Vector3(.47+i*.72,0,0),Vector3(.26,.169,.136),tape)
	_collider(arm,Vector3(width/2,0,0),span)
	g.pop()

func shutter(p: Vector3, width: float, height: float) -> void:
	g.push(p)
	var state := _register("shutter","תריס חשמלי",Vector3(width/2+.17,1.36,.22))
	g.box(Vector3(width/2+.17,1.32,.153),Vector3(.27,.44,.14),DARK,"alloy")
	_indicator(state,state.entry.node,Vector3.ZERO,Vector3(.18,.085,.022))
	for j in [-1,1]:
		g.box(Vector3(j*(width/2+.038),height/2,.058),Vector3(.125,height,.19),RIM,"alloy")
	g.box(Vector3(0,height+.11,0),Vector3(width+.32,.35,.55),DARK,"alloy")
	# Scale the visible slats and collider independently. A full-height slab
	# translated through the lintel would emerge through an accessible roof.
	var door := _motor(state,Vector3(0,height/2,0))
	var mat := g.materials["roller"].duplicate() as ShaderMaterial
	state.height = height
	state.slats = _mesh(door,"box",Vector3.ZERO,Vector3(width,height,.095),mat)
	_collider(door,Vector3.ZERO,Vector3(width,height,.13))
	state.shape = door.get_child(1).shape
	g.pop()

func lift(p: Vector3, height: float) -> void:
	g.push(p)
	var state := _register("lift","מעלית משא",Vector3(1.67,1.36,.12))
	var body := _motor(state,Vector3(0,.105,0))
	state.entry.base = body.position
	state.entry.roof = g.frame*Vector3(0,height,0)
	state.entry.platform = body
	for side in [-1,1]:
		g.solid(Vector3(1.68*side,(height+2.54)/2,0),Vector3(.19,height+2.54,.19),DARK,"alloy")
		g.rod(Vector3(1.52*side,0,0),Vector3(1.52*side,height+2.49,0),.043,RIM)
		var rail := _material(ORANGE)
		_mesh(body,"box",Vector3(1.41*side,1,0),Vector3(.09,.09,3.0),rail)
		for z in [-1.32,1.32]:
			_mesh(body,"box",Vector3(1.41*side,.5,z),Vector3(.087,1,.087),rail)
		_collider(body,Vector3(1.41*side,.52,0),Vector3(.097,1.04,3))
	g.box(Vector3(0,height+2.51,0),Vector3(3.52,.14,.17),ORANGE,"alloy")
	g.box(Vector3(1.67,1.29,.071),Vector3(.37,.51,.12),DARK,"alloy")
	g.face(Vector3(0,height+2.65,.12),2.1,.525,38)
	_indicator(state,state.entry.node,Vector3.ZERO,Vector3(.23,.115,.044))
	var deck := Vector3(2.99,.16,3.0)
	_mesh(body,"box",Vector3(0,-.08,0),deck,_material(ORANGE))
	_collider(body,Vector3(0,-.08,0),deck)
	g.pop()

func add_light(p: Vector3, energy: float, radius: float, color := WARM) -> void:
	var light := OmniLight3D.new()
	light.position = g.frame*p
	light.light_color = color
	light.light_energy = energy
	light.omni_range = radius
	light.distance_fade_enabled = true
	light.distance_fade_begin = 17
	light.distance_fade_length = 14
	_nominal.append(energy)
	_lights.append(light)
	g.root.add_child(light)

func apply(id: String, mode: int) -> void:
	if not _parts.has(id): return
	var state: Dictionary = _parts[id]
	state.mode = clampi(mode,0,3)
	_update(state,true)

func light_after_dark(on: bool) -> void:
	if on==_night: return
	_night = on
	for i in _lights.size():
		_lights[i].light_energy = _nominal[i]*(3.8 if on else 1.0)
	for state: Dictionary in _parts.values():
		if state.entry.kind=="lamp": _update(state,false)

func blackout(on: bool) -> void:
	_blackout = on
	g.power(not on)
	for light in _lights:
		light.visible = not on
	for state: Dictionary in _parts.values():
		_update(state,false)

func _update(state: Dictionary, move: bool) -> void:
	var mode: int = state.mode
	var lights: Array = state.lights
	match state.entry.kind:
		"traffic":
			for i in 12:
				var green := (i % 6) >= 3 if mode==0 else ((i % 6) < 3 and mode==1)
				var lamp_index := 1 if mode==3 else (2 if green else 0)
				_light(lights[i],[RED,ORANGE,GREEN][lamp_index] if i%3==lamp_index else OFF)
		"lamp":
			var color: Color = [WARM,OFF,CYAN,RED][mode]
			_light(lights[0],color)
			state.light.light_color = color
			state.light.light_energy = (1.42 if mode==0 else 3.0)*(4.21 if _night else 1.0)
			state.light.visible = not _blackout and mode != 1
		"billboard":
			state.screen.set_shader_parameter("panel",float([state.tile,36,37,0][mode]))
			state.screen.set_shader_parameter("powered", not _blackout and mode!=3)
		"speaker": _light(lights[0],[WARM,CYAN,RED,OFF][mode])
		"camera":
			_light(lights[0],[GREEN,CYAN,CYAN,OFF][mode])
			state.entry.node.transform = state.rest.rotated_local(Vector3.UP, [0.0,.85,-.85,0.0][mode])
			state.entry.node.rotate_object_local(Vector3.RIGHT,-1.13 if mode==3 else -.21)
		"barrier", "lift", "shutter":
			_light(lights[0],[RED,GREEN,WARM,RED][mode])
			if not move: return
			match state.entry.kind:
				"barrier": _move(state,state.rest.rotated_local(Vector3.BACK,[0.0,1.51,.66,1.51][mode]),.89)
				"lift":
					var target: Transform3D = state.rest
					target.origin = state.entry.base.lerp(state.entry.roof,[0.0,1.0,.5,0.0][mode])
					_move(state,target,maxf(.14,state.motor.position.distance_to(target.origin)/2.5))
				"shutter":
					var remaining: float = maxf(.04,state.height*[1.0,.0,.5,.0][mode])
					var goal: Transform3D = state.rest
					goal.origin.y += (state.height-remaining)*.5
					_move(state,goal,1.38)
					state.tween.parallel().tween_property(state.slats,"scale:y",remaining,1.38)
					state.tween.parallel().tween_property(state.shape,"size:y",remaining,1.38)
