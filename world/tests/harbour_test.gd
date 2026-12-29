extends SceneTree
## After importing the project, run at one frame per physics tick from the project root.
## godot --headless --path . --fixed-fps 60 --script res://world/tests/harbour_test.gd
##
## Uses the actual walker, static city colliders and powered platforms. No save is read or written.

const City = preload("res://world/city.gd")
const Walker = preload("res://controls/walker.gd")
const Streets = preload("res://world/streets.gd")
const KINDS := ["lamp","shutter","traffic","lift","camera","billboard","speaker","barrier"]
const STEP := 1.0/60.0

class VisualStub:
	extends Node3D
	func setup(_index: int) -> void: pass
	func travel(_direction: Vector2, _yaw_speed: float) -> void: pass
	func mantle(_t: float, _start: Vector3, _edge: Vector3, _landing: Vector3,
			_normal: Vector3, _offset: Vector3) -> void: pass
	func animate(_dt: float, _speed: float, _state: String, _phone: bool) -> void: pass

var city := City.new()
var walker := Walker.new()
var checked := 0
var problems := 0
var lanes := 0

func _init() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	checked += 1
	if not ok:
		problems += 1
		push_error(description)

func run() -> void:
	root.add_child(city)
	city.build()
	root.add_child(walker)
	walker.build(VisualStub.new())
	await physics_frame
	var keys := {}
	var kinds := {}
	var lift := {}
	var shutter := {}
	for dev in city.devices:
		keys[dev.id] = true
		kinds[dev.kind] = true
		if dev.kind=="lift" and dev.base.distance_to(Vector3(-80.54,0,-29.81))<.5:
			lift = dev
		if dev.kind=="shutter" and dev.node.position.distance_to(Vector3(-83.7,1.36,-19.49))<.5:
			shutter = dev
	check(keys.size()==city.devices.size() and keys.size()>=100,"City device count and unique IDs")
	for kind: String in KINDS:
		check(kinds.has(kind),"Unregistered device type " + kind)
	_test_pedestrian_strips()
	_test_skyline()
	_test_streetscape()
	check(not lift.is_empty(),"Greenhouse lift not found")
	check(not shutter.is_empty(),"Greenhouse shutter not found")
	if not lift.is_empty() and not shutter.is_empty():
		await _test_roof_and_shop(lift,shutter)
	await _test_modes()
	print("HARBOUR  |  %d devices  |  %d pedestrian routes  |  %d checks  |  errors = %d" % [keys.size(),lanes,checked,problems])
	city.queue_free()
	walker.queue_free()
	await process_frame
	quit(1 if problems else 0)

func _test_skyline() -> void:
	var shader := city._skyline.material
	var total := 0
	for side in ["NorthSkyline","EastSkyline","SouthSkyline"]:
		var node := city.get_node(side) as MultiMeshInstance3D
		check(node.material_override==shader,"Horizon buildings must share a single material")
		check(node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"Non-playable skyline entered the shadow pass")
		check(node.multimesh.use_custom_data and node.multimesh.instance_count>0,"Missing skyline data")
		total+=node.multimesh.instance_count
	check(total<1200,"Too many tower components in the distant skyline")
	for on in [true,false]:
		city.set_night(on)
		check(shader.get_shader_parameter("night")==on,"Skyline lighting did not follow the clock")

func _test_streetscape() -> void:
	var g := city._network.g
	for key in ["date_bark","rachis","vine","fork0","fork1","crown0","crown1","shoots",
			"shirt","towel","curtain","bentwood","coffee","wicker","chilli","hessian","spices",
			"loaf","jaffa","apple","tomato","avocado","lemon","sugar_cone","scoop","frozen_pan",
			"sorbet","optic","lantern","signal","pa","reader"]:
		var model := g._meshes.get(key) as Mesh
		check(model!=null and _valid_mesh(model),"Invalid street geometry for "+key)
	# The camera rig samples live video from a point 45 cm ahead of its mount.
	check(g.mesh("optic").get_aabb().position.z>-.45,"Security camera obscures its own feed")
	for dev in city.devices:
		if dev.kind=="camera":
			var body := dev.node.get_child(0) as MeshInstance3D
			check(body!=null and body.mesh==g.mesh("optic"),"Camera housing not shared for "+dev.id)
	var sheet := g.materials["price"].get_shader_parameter("page") as Texture2D
	check(sheet!=null and sheet.get_width()*9==sheet.get_height()*16,"Price card aspect ratio")
	var hot := 0
	var tickets := 0
	for group in city.get_children():
		if not group is MultiMeshInstance3D: continue
		if group.material_override==g.materials["price"]:
			check(group.multimesh.use_colors and group.visibility_range_end>0 and group.visibility_range_end<=44.,
				"Price tile or close range culling lost on "+group.name)
			if group.multimesh.mesh==g.mesh("face"): tickets+=group.multimesh.instance_count
		if group.material_override==g.materials["steam"]:
			check(group.visibility_range_end>0 and group.visibility_range_end<=10.,
				"Coffee steam rendered from too far away")
			check(group.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
				"Coffee steam entered the shadow pass")
			hot+=group.multimesh.instance_count
	check(tickets>0,"Missing price cards in the displays")
	check(hot==2,"Expected two fresh cups on the promenade")

func _valid_mesh(model: Mesh) -> bool:
	# Duplicate pole vertices on revolved surfaces can cause zero-area faces
	# and break the normals. Inspect the final, indexed surface.
	if model.get_surface_count()!=1: return false
	var arrays := model.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	if points.is_empty() or normals.size()!=points.size(): return false
	for i in points.size():
		if not points[i].is_finite() or not normals[i].is_normalized(): return false
	var indices: PackedInt32Array
	if arrays[Mesh.ARRAY_INDEX]!=null:
		indices = arrays[Mesh.ARRAY_INDEX]
	else:
		indices = PackedInt32Array(range(points.size()))
	if indices.is_empty() or indices.size()%3!=0: return false
	for j in range(0,indices.size(),3):
		var a := points[indices[j]]
		var area := (points[indices[j+2]]-a).cross(points[indices[j+1]]-a)
		if area.length_squared()<1.e-17: return false
	return true

func _test_pedestrian_strips() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.height = Walker.HEIGHT
	capsule.radius = Walker.RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = 1
	query.exclude = [walker.get_rid()]
	var height := Walker.HEIGHT*.5+.06
	for x: int in Streets.XS:
		for offset: int in [-7,7]:
			_sweep(query,Vector3(x+offset,height,-143),Vector3(x+offset,height,143))
	for z: int in Streets.ZS:
		for offset: int in [-7,7]:
			_sweep(query,Vector3(-73,height,z+offset),Vector3(143,height,z+offset))
	for x: float in [-88.0,-104.5]:
		_sweep(query,Vector3(x,height,-145),Vector3(x,height,145))

func _sweep(query: PhysicsShapeQueryParameters3D, start: Vector3, end: Vector3) -> void:
	query.transform = Transform3D(Basis.IDENTITY,start)
	query.motion = end-start
	var space := root.world_3d.direct_space_state
	var fraction := space.cast_motion(query)[0]
	check(space.intersect_shape(query,1).is_empty() and fraction>=1.0,
		"Obstruction between %s and %s near %s" % [start,end,start.lerp(end,fraction)])
	lanes += 1

func _test_roof_and_shop(lift: Dictionary, shutter: Dictionary) -> void:
	# Walk east up the exterior staircase, then turn north onto the roof.
	walker.stand(Vector3(-86,.043,-14.86))
	await _move(Vector2.RIGHT,252)
	await _move(Vector2.DOWN,76)
	check(walker.position.y>3.95 and walker.position.z < -17,"Stairs to greenhouse roof")

	walker.stand(lift.base+Vector3.UP*.035)
	await _move(Vector2.ZERO,25)
	city.apply_device(lift.id,1)
	await _move(Vector2.ZERO,113)
	check(walker.position.y>3.96,"Cargo lift carries the walker")
	await _move(Vector2.UP,76)
	check(walker.position.y>3.96 and walker.position.z>-27.0,"Walker exits lift onto roof")

	walker.stand(Vector3(-85,.034,-22))
	await _move(Vector2.RIGHT,62)
	check(walker.position.x< -83.5,"Closed shutter stops the walker")
	city.apply_device(shutter.id,1)
	await _move(Vector2.RIGHT,122)
	check(walker.position.x> -81,"Open shutter allows greenhouse entry")

func _move(stick: Vector2, ticks: int) -> void:
	for i in ticks:
		await physics_frame
		walker.step(STEP,stick,0.0,false,false,false)

func _test_modes() -> void:
	walker.stand(Vector3(-88,.01,24))
	await _move(Vector2.ZERO,10)
	var haze := city._network._haze
	check(not haze._view.visible,"Daylight should skip the entire light halo batch")
	city.set_night(true)
	check(haze._view.visible and haze._batch.instance_count>0,"Missing street glow after dark")
	for mode: int in [1,2,3,0]:
		for dev in city.devices:
			city.apply_device(dev.id,mode)
		city.set_blackout(true)
		check(not haze._view.visible,"Light halos survived the outage")
		check(not city._skyline.material.get_shader_parameter("powered"),"Distant rooms stayed lit")
		for light in city._network._lights:
			check(not light.visible,"Light remained on during a blackout")
		for state in city._network._parts.values():
			for lamp: StandardMaterial3D in state.lights:
				check(not lamp.emission_enabled,"Status LED left on during blackout for "+state.entry.id)
		city.set_blackout(false)
		check(haze._view.visible,"Night glow did not return with power")
		check(city._skyline.material.get_shader_parameter("powered"),"Horizon power did not recover")
		await _move(Vector2.ZERO,155)
		for dev in city.devices:
			var state: Dictionary = city._network._parts[dev.id]
			check(state.mode==mode,"Lost mode during blackout for " + dev.id)
			match dev.kind:
				"camera","speaker":
					check(state.lights[0].emission_enabled==(mode!=3),"Wrong status LED for "+dev.id)
				"traffic":
					for first in range(0,12,3):
						var lit := 0
						for i in range(first,first+3):
							if state.lights[i].emission_enabled: lit+=1
						check(lit==1,"Expected one active lens per approach for "+dev.id)
				"shutter":
					var ratio: float = [1.0,0.0,.5,0.0][mode]
					var height := maxf(.04,state.height*ratio)
					check(absf(state.shape.size.y-height)<.02,"Wrong collision height for "+dev.id)
				"lift":
					var fraction: float = [0.0,1.0,.5,0.0][mode]
					var expected: Vector3 = dev.base.lerp(dev.roof,fraction)
					check(dev.platform.position.distance_to(expected)<.02,"Wrong lift stop for "+dev.id)
				"barrier":
					var axis: Vector3 = state.motor.transform.basis.x
					var angle: float = [0.0,1.51,.66,1.51][mode]
					check(absf(axis.y-sin(angle))<.02,"Wrong barrier angle for "+dev.id)
				"lamp":
					check(state.light.visible==(mode!=1),"Lamp not restored for "+dev.id)
					check(state.light is SpotLight3D and -state.light.global_basis.z.y<-.86,
						"Street head must aim below the horizontal for "+dev.id)
					# The headless renderer discards MultiMesh colours.
					var bulb := haze._colours[state.halo]
					check((bulb.a>0.)==state.light.visible,"Optical glow doesn't match the lamp "+dev.id)
	city.set_night(false)
