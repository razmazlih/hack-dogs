extends RefCounted
## One mobile panel and the seat rig, enabled only while boarding.
const Car = preload("res://vehicles/motorcar.gd")
const Art = preload("res://vehicles/fleet_art.gd")
const Courier = preload("res://characters/actor.gd")
const Cockpit = preload("res://vehicles/cockpit.gd")
const Pose = preload("res://vehicles/boarding_pose.gd")
# Driver-side hinge, outside handle, inside pull, starting foot position.
const FIT := {
	"coupe": [Vector3(-.925,0,-.965), Vector3(-.978,.796,.40),
		Vector3(-.728,.693,-.309), Vector3(-1.53,0,.86), .934,
		preload("res://art/vehicles/coupe_ajar.res"), preload("res://art/vehicles/coupe_leaf.res")],
	"hatch": [Vector3(-.838,0,-.800), Vector3(-.867,.803,-.108),
		Vector3(-.661,.702,-.388), Vector3(-1.47,0,.37), 1.171,
		preload("res://art/vehicles/hatch_ajar.res"), preload("res://art/vehicles/hatch_leaf.res")],
	"suv": [Vector3(-.919,0,-.991), Vector3(-.950,.924,-.092),
		Vector3(-.728,.826,-.452), Vector3(-1.55,0,.39), 1.117,
		preload("res://art/vehicles/suv_ajar.res"), preload("res://art/vehicles/suv_leaf.res")]
}
var _rig: Pose
var _hero: Courier
var _art: Art
var _dash: Cockpit
var _seated := Transform3D.IDENTITY
var _open: MeshInstance3D
var _leaf: MeshInstance3D
var _layers := 1
var _entering := true
var _hinge: Vector3
var _angle := 0.0
var _outer: Vector3
var _inner: Vector3


static func spot(car: Car) -> Vector3:
	return car.to_global(FIT[car.art.model][3])


static func clear(car: Car, include_traffic := true) -> bool:
	if absf(car.speed) > .36 or car.turbo > .0:
		return false
	# Only called on an explicit door request. Sweep a padded door and the
	# pedestrian's standing volume against scenery and neighbouring cars.
	var spec: Array = FIT[car.art.model]
	var pivot: Vector3 = spec[0]
	var handle: Vector3 = spec[1]
	var stance: Vector3 = spec[3]
	var extent := handle.z - pivot.z + .19
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	query.shape = box
	query.exclude = [car.get_rid()]
	query.collision_mask = 1 | 2 if include_traffic else 1
	var space := car.get_world_3d().direct_space_state
	box.size = Vector3(.67, 1.64, .75)
	query.transform = car.global_transform * Transform3D(Basis.IDENTITY, stance + Vector3.UP*.97)
	if not space.intersect_shape(query, 1).is_empty():
		return false
	box.size = Vector3(.34, 1.08, extent + .08)
	for i in range(1,7):
		var basis := Basis(Vector3.UP, -float(spec[4]) * i / 6.0)
		var center := pivot + basis * Vector3(0,.87,extent*.5)
		query.transform = car.global_transform * Transform3D(basis, center)
		if not space.intersect_shape(query, 1).is_empty():
			return false
	return true


func _set_shell_layers(mask: int) -> void:
	# In 4.7 Forward+, changing the layer of an indexed mesh can leave a
	# passing light paired with it after the light moves away. Unpair using
	# the old mask first. Only touch this mesh, keeping all its children live.
	var shell := _art.shell
	var active := shell.is_visible_in_tree()
	if active: RenderingServer.instance_set_visible(shell.get_instance(), false)
	shell.layers = mask
	if active: RenderingServer.instance_set_visible(shell.get_instance(), true)


func start(car: Car, hero: Courier, dash: Cockpit, entering: bool,
		feet: Vector3, yaw: float) -> void:
	_art = car.art
	_dash = dash
	_hero = hero
	_entering = entering
	_seated = hero.transform
	var shell := _art.shell
	var spec: Array = FIT[_art.model]
	_hinge = spec[0]
	_outer = spec[1]
	_inner = spec[2]
	_angle = spec[4]
	var standing: Vector3 = spec[3]
	var pull_x := standing.x + .071
	var local := car.to_local(feet)
	if local.distance_to(standing) < .66:
		standing.x = clampf(local.x,standing.x-.28,standing.x+.17)
		standing.z = clampf(local.z,standing.z-.16,standing.z+.25)
		standing.y = clampf(local.y, -.02,.09)
	_layers = shell.layers
	# Keep the light nodes, plates and seat rig parented. Only the skin
	# and card give way to the temporarily open versions.
	_set_shell_layers(0)
	dash._cabins[_art.model].hide()
	_open = _art.door_part(spec[5], dash._mirror)
	_leaf = _art.door_part(spec[6], dash._mirror)
	_art.lamp_changed.connect(_update_lamp)
	_rig = Pose.new(hero._model.get_node("Skeleton3D"), -1)
	_rig.prepare(hero,standing,wrapf(yaw-car.global_rotation.y,-PI,PI),
			_seated,_outer.z+.18,pull_x)
	pose(0.0)


func _update_lamp(slot: String, finish: Material, on: bool) -> void:
	# The left repeater moves with the door. Its surface number differs
	# from the one on the body and both must blink in the same frame.
	for section: MeshInstance3D in [_open, _leaf]:
		var index := (section.mesh as ArrayMesh).surface_find_by_name(slot)
		if index >= 0: section.set_surface_override_material(index, finish)
	if slot == "beam": _open.set_instance_shader_parameter("beam_level", float(on))


func pose(progress: float) -> void:
	var t := clampf(progress,0.,1.) if _entering else 1.0-clampf(progress,0.,1.)
	var swing := smoothstep(.09,.37,t)*(1.-smoothstep(.584,.906,t))
	var rotation := Basis(Vector3.UP,-swing*_angle)
	_leaf.transform = Transform3D(rotation,_hinge - rotation * _hinge)
	_rig.apply(t, _leaf.transform * _outer, _leaf.transform * _inner, _dash.wheel.rotation.z)


func finish() -> void:
	_art.lamp_changed.disconnect(_update_lamp)
	_set_shell_layers(_layers)
	_dash._cabins[_art.model].show()
	_hero.transform = _seated
	_open.hide()
	_leaf.hide()
	_open.queue_free()
	_leaf.queue_free()
