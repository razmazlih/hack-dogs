extends "res://characters/actor.gd"
## Close-view pose layer on the regular skinned cast. Deck passengers have
## no navigation or game identities. Space is the actor's bind pose (-Z).
const Hull = preload("res://coast/marine_mesh.gd")
const VARIANTS := [14,11,26,13]
const SITES := [
	Vector3(-5.044,3.818,-.65), Vector3(-3.071,3.818,1.181),
	Vector3(-1.097,3.818,-1.712), Vector3(-3.286,3.818,-2.281)
]
const FACING := [-1.78,-1.441,-1.284,.0]
enum Role { PHONE, READER, WINDOW, RAIL }

# Use the shared two-bone reach, hand rig, device, blink and fabric animation.
# Override the car's seat pose. Targets stay in the launch's frame as it rolls.
class Ride extends Motion:
	var role: int
	var stature: float
	var book: Node3D

	func _seat() -> void:
		var breath := sin(_clock*1.904)
		var shift := sin(_clock*.663)
		var glance := smoothstep(.36,.959,sin(_clock*.437))
		var standing := role==Role.RAIL
		var pitch: float = [-5.,-11.,4.,-19.][role]
		var twist: float = [1.,-.5,9.,4.][role]
		if standing:
			_root = Vector3(.013*shift,.955,.005)
		else:
			_root = Vector3(0,.401/stature+.116,0.)
		_rotation[SPINE] = _angles(pitch*.6,twist*.55,.68*shift)
		_rotation[CHEST] = _angles(pitch*.4+.726*breath,twist*.45+shift,-.55*shift)
		_rotation[NECK] = _angles(-pitch*.42)
		match role:
			Role.READER:
				_rotation[HEAD] = _angles(-20.+18.*glance,3.4*shift-16.*glance,1.4)
			Role.WINDOW:
				_rotation[HEAD] = _angles(-2.+3.*shift,28.+9.*shift-32.*glance,-1.6)
			Role.RAIL:
				_rotation[HEAD] = _angles(7.-7.*glance+1.2*breath,16.*shift-27.*glance,1.3*shift)
		var chest := _rotation[SPINE]*_rotation[CHEST]
		var pivot := _root+_rest[SPINE]+_rotation[SPINE]*_rest[CHEST]
		if book:
			book.position = Vector3(.0,.832+.012*breath,-.424)
			book.rotation = Vector3(-.614+.041*shift,.061*shift,0)
		for leg in [LEFT_LEG,RIGHT_LEG]:
			var s := 1. if leg==RIGHT_LEG else -1.
			if standing:
				_foot(leg,Vector3(.157*s,.086,-.062*s))
			else:
				var heel := -.375+.059*s*(1. if role==Role.READER else -1.)
				_foot(leg,Vector3(.139*s,.086,heel))
			var arm := RIGHT_ARM if s>0. else LEFT_ARM
			var shoulder := pivot+chest*_rest[arm]
			var wrist := Vector3(.142*s,.683,-.281)
			var hand := _angles(79.,s*8.,13.*s)
			var pole := Vector3(.39*s,-1,.26)
			if standing:
				wrist = Vector3(.158*s,1.007,-.333)/stature
				hand = _angles(78.,19.*s,76.*s)
				pole = Vector3(.194*s,-.331,.86)
			elif book:
				wrist = book.position+book.basis*Vector3(s*.142,-.016,.093)
				hand = _angles(71.,s*6.,-39.*s)
			_reach(arm,chest,wrist-shoulder,pole,hand)
			_rotation[arm+3] = _angles(0,0,-s*21.)
		if role==Role.PHONE:
			_phone = 1.
			_use_device()
			_rotation[HEAD] = _angles(-18.+1.8*breath+12.*glance,-18.+shift+23.*glance,1.7)
			_rotation[RIGHT_ARM] *= _angles(.83*breath,2.46*shift,1.57*breath)

func board(role: int, marine: ShaderMaterial) -> void:
	name = "Passenger"+str(role)
	position = SITES[role]
	rotation.y = FACING[role]
	var variant: int = VARIANTS[role]
	setup(variant)
	var pose := Ride.new(_model.get_node("Skeleton3D") as Skeleton3D,variant)
	pose.role = role
	pose.stature = _size
	_motion = pose
	pose._surface.set_instance_shader_parameter("shelter",1.)
	if role==Role.READER:
		var pages := Hull.new()
		for side: int in [-1,1]:
			var turn := Basis(Vector3.BACK,.184*side)
			var centre := Vector3(.074*side,.014,.0)
			pages.box(centre,Vector3(.146,.024,.203),Color("f4e5c5"),Hull.SAIL,turn)
			pages.box(centre-turn.y*.016,Vector3(.154,.007,.211),Color("b44623"),Hull.SAIL,turn)
			for j in 9:
				pages.box(centre+turn.y*.0125+turn.z*(.016*j-.061),Vector3(.096,.001,.0044),Color("73665b"),Hull.SAIL,turn)
		pose.book = pages.instance(_model,"Paperback",marine)
	sway(0.)

func sway(elapsed: float) -> void:
	_motion._clock = elapsed+_motion._profile*1.947
	drive(.0,.0)
