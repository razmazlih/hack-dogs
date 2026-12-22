extends Node3D
## Passive promenade wildlife. Build once in world space, register the fleet,
## then tick from the game clock (including when the camera is remote).
## No physics bodies, timers or persistence. Each flock has one bird batch
## plus a batch of soft contact shadows, with a shared mesh across sites.

const CatShape = preload("res://world/wildlife/cat.gd")
const PigeonShape = preload("res://world/wildlife/pigeon.gd")
const CAT_SKIN = preload("res://world/wildlife/cat.gdshader")
const PIGEON_SKIN = preload("res://world/wildlife/pigeon.gdshader")
const CONTACT = preload("res://world/shade.gdshader")
const CAT_STEP := .397
const ORBIT := 5.06
const SPOTS := [Vector2(-.411,-.319),Vector2(.434,.146),Vector2(-.193,.47),Vector2(.187,-.583)]

class Cat:
	var centre: Vector3
	var coat: int
	var attention: float
	var skin: ShaderMaterial
	var body: MeshInstance3D
	var shade: MeshInstance3D

class Flock:
	var centre: Vector3
	var birds: MultiMeshInstance3D
	var shade: MultiMeshInstance3D
	var facing: float
	var across: float
	var flight := -1.
	var return_at := 0.
	var approach := 1.8
	var seed: float
	var roadside: bool

var _clock := 0.
var _cats: Array[Cat] = []
var _flocks: Array[Flock] = []
var _cars: Array[Node3D] = []
var _bird_mesh: ArrayMesh
var _contact := PlaneMesh.new()

func build() -> void:
	if not _cats.is_empty(): return
	var shadow := ShaderMaterial.new()
	shadow.shader = CONTACT
	_contact.size = Vector2.ONE
	_contact.material = shadow
	var bird_skin := ShaderMaterial.new()
	bird_skin.shader = PIGEON_SKIN
	_bird_mesh = PigeonShape.new().create()
	_bird_mesh.surface_set_material(0,bird_skin)
	# Match the three surfaces in Waterfront._prom and Streets.build.
	_cat(Vector3(-85.21,.005,15.69),0)
	_cat(Vector3(-97.56,-.001,16.24),1)
	_cat(Vector3(-85.16,.005,-40.78),2)
	_flock(Vector3(-90.49,.005,10.48),1.)
	_flock(Vector3(-99.39,-.001,21.45),1.)
	_flock(Vector3(-72.15,0,32.35),1.,true)
	_flock(Vector3(-85.52,.005,-31.16),-1.)
	_flock(Vector3(4.13,0,16.43),-1.,true)
	_flock(Vector3(72.03,0,-48.65),-1.,true)
	_flock(Vector3(-89.91,.005,78.42),1.)
	_flock(Vector3(4.08,0,91.6),-1.,true)

func watch_cars(devices: Array) -> void:
	_cars.clear()
	for device: Dictionary in devices:
		if device.get("kind")=="car" and device.get("node") is Node3D:
			_cars.append(device.node)

func _cat(centre: Vector3, coat: int) -> void:
	var cat := Cat.new()
	cat.centre = centre
	cat.coat = coat
	cat.skin = ShaderMaterial.new()
	cat.skin.shader = CAT_SKIN
	cat.skin.set_shader_parameter("coat",coat)
	cat.body = MeshInstance3D.new()
	cat.body.mesh = CatShape.new().create(coat)
	cat.body.material_override = cat.skin
	cat.body.extra_cull_margin = .2
	cat.body.visible = false
	add_child(cat.body)
	# Reuse the same material as the static city's contact shading.
	var data := _contact.get_mesh_arrays()
	var tint := PackedColorArray()
	tint.resize(data[Mesh.ARRAY_VERTEX].size())
	tint.fill(Color(1,1,1,.65 if coat==1 else .42))
	data[Mesh.ARRAY_COLOR] = tint
	var patch := ArrayMesh.new()
	patch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	cat.shade = MeshInstance3D.new()
	cat.shade.mesh = patch
	cat.shade.material_override = _contact.material
	cat.shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cat.shade.visible = false
	add_child(cat.shade)
	_cats.append(cat)

func _batch(mesh: Mesh, custom: bool) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = custom
	batch.mesh = mesh
	batch.instance_count = SPOTS.size()
	for i in SPOTS.size(): batch.set_instance_color(i,Color.WHITE)
	var view := MultiMeshInstance3D.new()
	view.multimesh = batch
	view.visible = false
	if not custom: view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.extra_cull_margin = .3
	add_child(view)
	return view

func _flock(centre: Vector3, across: float, roadside := false) -> void:
	var flock := Flock.new()
	flock.centre = centre
	flock.across = across
	flock.roadside = roadside
	flock.seed = _flocks.size()*3.873
	flock.birds = _batch(_bird_mesh,true)
	flock.shade = _batch(_contact,false)
	_flocks.append(flock)

func tick(dt: float, observer: Vector3, camera_position: Vector3) -> void:
	_clock += dt
	for cat in _cats:
		var show := cat.centre.distance_squared_to(camera_position)<26.*26.
		cat.body.visible = show
		cat.shade.visible = show
		if show: _move_cat(cat,observer,dt)
	for flock in _flocks:
		var show := flock.centre.distance_squared_to(camera_position)<29.*29.
		flock.birds.visible = show
		flock.shade.visible = show
		if not show:
			flock.flight = -1.
			continue
		_scatter(flock,dt,observer)
		for i in SPOTS.size(): _pigeon(flock,i)

# Unit-speed travel with smooth starts and stops, returning distance and speed.
func _travel(t: float, duration: float, ramp: float) -> Vector2:
	if t>=duration: return Vector2(duration-ramp,0)
	if t<ramp: return Vector2(.5*t*t/ramp,t/ramp)
	if t<duration-ramp: return Vector2(t-.5*ramp,1)
	var left := duration-t
	return Vector2(duration-ramp-.5*left*left/ramp,left/ramp)

func _move_cat(cat: Cat, observer: Vector3, dt: float) -> void:
	var t := _clock+cat.coat*4.26+3.94
	var p := cat.centre
	var yaw := 1.21
	var pose := Vector4.ZERO
	if cat.coat!=1:
		# A narrow capsule loop, twelve strides between each pair of rests.
		var side := 1. if fposmod(t,29.)<14.5 else -1.
		var local := fposmod(t,14.5)
		var travel := _travel(local,9.86,.58)
		var distance := travel.x*(12.*CAT_STEP)/(9.86-.58)
		var radius := .28
		var straight := 12.*CAT_STEP-radius*PI
		var bend := maxf(0.,(distance-straight)/radius)
		var offset := Vector3(-radius*cos(bend),0,minf(distance,straight)-straight*.5+radius*sin(bend))
		p += offset*side
		yaw = bend+(PI if side<0. else 0.)
		var stretch := smoothstep(10.53,11.45,local)*(1.-smoothstep(12.48,13.62,local)) if side<0. else 0.
		var attention := .216*sin(t*1.83)
		var toward := observer-p
		if toward.length_squared()<12.25:
			attention = clampf(angle_difference(yaw,atan2(toward.x,toward.z)),-.55,.55)
		cat.attention = lerpf(cat.attention,attention,1.-exp(-dt*5.7))
		pose = Vector4(fposmod(distance/CAT_STEP,1.),travel.y,stretch,cat.attention*(1.-stretch))
	cat.body.transform = Transform3D(Basis(Vector3.UP,yaw),p)
	cat.skin.set_shader_parameter("clock",t)
	cat.skin.set_shader_parameter("pose",pose)
	var size := Vector3(.415,1,.654) if cat.coat==1 else Vector3(.326,1,.626)
	cat.shade.transform = Transform3D(cat.body.basis.scaled_local(size),p+Vector3.UP*.005)

func _scatter(flock: Flock, dt: float, observer: Vector3) -> void:
	var away := flock.centre-observer
	var startled := away.length_squared()<2.89*2.89
	if flock.roadside:
		for car in _cars:
			if not is_instance_valid(car) or not car.is_inside_tree(): continue
			var delta := flock.centre-car.global_position
			if delta.length_squared()<5.67*5.67:
				away = delta
				startled = true
				break
	if flock.flight<0.:
		if not startled: return
		flock.facing = 1. if away.z>0. else -1.
		flock.flight = 0.
		flock.return_at = ORBIT
		flock.approach = 1.8
	flock.flight += dt
	if startled and flock.return_at-flock.flight<1.74:
		flock.return_at += ORBIT
	# A late car can interrupt a descent. Pull up smoothly into another pass.
	flock.approach = move_toward(flock.approach,minf(1.8,flock.return_at-flock.flight),dt*1.95)
	if flock.flight>flock.return_at+.19: flock.flight = -1.

func _pigeon(flock: Flock, index: int) -> void:
	var spot: Vector2 = SPOTS[index]
	var seed := flock.seed+index*1.721
	var t := _clock*(1.+.059*cos(seed))+seed
	var cycle := fposmod(t,2.47)
	var travel := _travel(cycle,1.16,.21)
	var strides := floorf(t/2.47)*2.+travel.x*2./.95
	var step := fposmod(strides,1.)
	var direction := seed+strides*.628
	var circle := Vector3(-cos(direction),0,sin(direction))*.14
	var p := flock.centre+Vector3(spot.x,0,spot.y)+circle
	var peck := pow(maxf(.0,cos(11.56*(cycle-1.46))),4.) if cycle>1.22 else 0.
	var beat := fposmod(t*6.45,1.)
	var air := 0.
	var bank := 0.
	var height := 0.
	var elapsed := flock.flight-.055*index
	var left := flock.approach+.055*index
	if elapsed>0. and left>0.:
		# Stagger takeoff and bank in a returning loop over clear ground.
		# Prevailing onshore breeze, with smaller gusts on the return leg.
		var phase := elapsed*TAU/ORBIT
		var reach := 3.89+.269*index
		var width := 1.07+.116*index
		var wind := .3+.133*sin(t*2.11)
		var rise := sqrt(smoothstep(0.,1.26,elapsed))*smoothstep(0.,1.59,left)
		height = (2.573+.294*index+.084*sin(t*3.8)+.022*sin(beat*TAU))*rise
		air = smoothstep(0.,.163,elapsed)*smoothstep(0.,.32,left)
		p += Vector3(flock.across*width*(1.-cos(phase))+wind*rise,height,flock.facing*reach*sin(phase))
		var yaw := atan2(flock.across*width*sin(phase),flock.facing*reach*cos(phase))
		direction = lerp_angle(direction,yaw,air)
		bank = -.408*flock.across*flock.facing*rise*absf(sin(phase))
		peck *= 1.-air
	var basis := Basis(Vector3.UP,direction)
	flock.birds.multimesh.set_instance_transform(index,Transform3D(basis*Basis(Vector3.BACK,bank),p))
	flock.birds.multimesh.set_instance_custom_data(index,Color(step,peck,beat,air))
	var opacity := .53*(1.-smoothstep(.0,.787,height))
	var patch := basis.scaled_local(Vector3(.213,1,.381))
	p.y = flock.centre.y+.005
	flock.shade.multimesh.set_instance_transform(index,Transform3D(patch,p))
	flock.shade.multimesh.set_instance_color(index,Color(1,1,1,opacity))
