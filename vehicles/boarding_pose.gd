extends "res://characters/motion.gd"
## Pose the seat actor independently from locomotion. Targets are local to the
## body shell so the planted shoe and door hand stay attached as the hips turn.
var _actor: Node3D
var _stand: Vector3
var _base_yaw: float
var _seat_pose: Transform3D
var _hips: Vector3
var _jamb: float
var _hip_keys: Array[Vector3]
const TIMES := [0., .19, .338, .476, .565, .666, .79, .917, 1.]


func prepare(actor: Node3D, feet: Vector3, yaw: float, seated: Transform3D,
		jamb: float, pull_x: float) -> void:
	_actor = actor
	_stand = feet
	_base_yaw = yaw
	_seat_pose = seated
	_jamb = jamb
	_hips = _seat_pose * Vector3(0,.551,0)
	_hip_keys = [
		feet + Vector3(0,.947,0),
		Vector3(pull_x, .797, jamb+.251),
		Vector3(-1.442, .803, jamb+.217),
		Vector3(-1.233, .715, jamb+.02),
		Vector3(-.939, _hips.y-.024, minf(jamb-.157,.15)),
		Vector3(-.726, _hips.y-.038, minf(jamb-.185,.082)),
		_hips+Vector3(-.084,-.026,-.060),
		_hips+Vector3(-.004,.003,-.004),
		_hips
	]


func _hip_path(t: float) -> Vector3:
	var i := 0
	while i < TIMES.size()-2 and t > TIMES[i+1]:
		i += 1
	var w := inverse_lerp(TIMES[i],TIMES[i+1],t)
	return _hip_keys[i].cubic_interpolate(_hip_keys[i+1],_hip_keys[maxi(i-1,0)],
			_hip_keys[mini(i+2,_hip_keys.size()-1)],w)


func _shoes(t: float, local: Transform3D) -> void:
	for leg in [LEFT_LEG,RIGHT_LEG]:
		var left: bool = leg == LEFT_LEG
		var side := -1. if left else 1.
		var foot := _stand + Basis(Vector3.UP,_base_yaw) * Vector3(side*.117,.087,side*.076)
		var shift := smoothstep(.18,.39,t) if left else smoothstep(.03,.19,t)
		var plant := Vector3(-1.467 if left else -1.28,.087,_jamb + (.145 if left else .17))
		var at := foot.lerp(plant,shift)
		at.y += .047*sin(shift*PI)
		# Step the near shoe over the sill after the right leg is in.
		var lift := smoothstep(.515,.768,t) if left else smoothstep(.312,.612,t)
		var down := smoothstep(.647,.871,t) if left else smoothstep(.494,.733,t)
		var final := _seat_pose * Vector3(side*.136,.13,-.64)
		var crossing := Vector3(-.84,_hips.y-.060,minf(-.144,_jamb-.323))
		at = at.lerp(crossing,lift).lerp(final,down)
		at.y += sin(lift*PI)*.165 + sin(down*PI)*.081
		var relative := local * at
		_foot(leg,relative,19.*down-10.*sin(lift*PI),0.,
				rad_to_deg(_base_yaw)*(1.-shift)-rad_to_deg(_actor.rotation.y))


func _arms(t: float, local: Transform3D, outer: Vector3, inner: Vector3) -> void:
	var chest := _rotation[SPINE] * _rotation[CHEST]
	var pivot := _root + _rest[SPINE] + _rotation[SPINE] * _rest[CHEST]
	var wheel := Quaternion(Vector3.RIGHT, WHEEL_TILT) * Quaternion(Vector3.BACK, steering_angle)
	for arm in [LEFT_ARM,RIGHT_ARM]:
		var left: bool = arm == LEFT_ARM
		var side := -1.0 if left else 1.0
		var shoulder := pivot + chest * _rest[arm]
		var settle := smoothstep(.841,.996,t) if left else smoothstep(.216,.636,t)
		var reach := smoothstep(.147,.365,t) if left else smoothstep(.0,.127,t)
		var idle := shoulder + chest * Vector3(side*.09,-.535,0)
		var handle := inner + Vector3(.055,.061,.062) if left else outer+Vector3(-.065,.066,.063)
		var hand := idle.lerp(local*handle,reach)
		if not left:
			# Transfer weight from the exterior handle to the wheel.
			var guide := Vector3(-.87, .904, _jamb-.137)
			hand = hand.lerp(local*guide, smoothstep(.195,.337,t))
		var on_wheel := local*(_seat_pose*(WHEEL_CENTER + wheel * Vector3(side*.204,.018,.068)))
		hand = hand.lerp(on_wheel,settle)
		hand.y += .078*sin(settle*PI)
		var angles := _angles(6.,0.,side*5.).slerp(_angles(44.,-side*29.,side*17.),reach)
		angles = angles.slerp(wheel * _angles(99.,side*8.),settle)
		_reach(arm,chest,hand-shoulder,Vector3(.49*side,-1,.22),angles)
		_rotation[arm+3] = _angles(0,0,-side*lerpf(7.,54.+10.*settle,reach))


func apply(t: float, outer: Vector3, inner: Vector3, angle: float) -> void:
	steering_angle = angle
	var in_seat := smoothstep(.322,.718,t)
	var tucked := smoothstep(.265,.556,t) * (1.-smoothstep(.532,.732,t))
	var pull := smoothstep(.0,.132,t)*(1.-smoothstep(.197,.373,t))
	var yaw := lerp_angle(_base_yaw,-.162,smoothstep(.0,.164,t))*(1.-smoothstep(.36,.724,t))
	var scale_factor := lerpf(1., _seat_pose.basis.x.length(),in_seat)
	var basis := Basis(Vector3.UP,yaw).scaled(Vector3.ONE * scale_factor)
	_rotation.fill(Quaternion.IDENTITY)
	_root = Vector3(0,lerpf(.947,.551,in_seat),0)
	_actor.transform = Transform3D(basis,_hip_path(t)-basis*_root)
	var local := _actor.transform.affine_inverse()
	var settle := smoothstep(.628,.893,t)
	var close := smoothstep(.555,.69,t) * (1.-smoothstep(.713,.883,t))
	_rotation[SPINE] = _angles(-2.+settle*8.-pull*17.-tucked*21., -pull*12.,
			-tucked*19.-pull*7.+18.*close)
	_rotation[CHEST] = _angles(-1.-settle*2.-pull*12.-tucked*16.,-pull*10.,-tucked*7.)
	_rotation[NECK] = _angles(-tucked*9.)
	_rotation[HEAD] = _angles(-3.-tucked*6.-pull*17.,-pull*7.+tucked*15.,-tucked*4.)
	_shoes(t,local)
	_arms(t,local,outer,inner)
	for i in 2:
		var sign_side := 1.0 if i == 1 else -1.0
		var curl := _rotation[(RIGHT_ARM if i else LEFT_ARM)+3].get_angle()/DEG
		_rotation[LEFT_GRIP+i] = _angles(0,0,-sign_side*(6.+curl*.44))
		_rotation[LEFT_THUMB+i] = _angles(0,0,sign_side*(6.+curl*.26))
	_rig.set_bone_pose_position(_index[HIPS],_root)
	for i in _rotation.size():
		_rig.set_bone_pose_rotation(_index[i],_rotation[i])
