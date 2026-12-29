extends MultiMeshInstance3D
## One draw per moving car. Each instance describes one short interval of
## actual wheel travel. Existing spray and smoke stay behind through turns.
const Motorcar = preload("res://vehicles/motorcar.gd")
const SAMPLES := 50
const FADE := .79
const CLOCK_PERIOD := 4.0
var car: Motorcar
var last_sample := -10.0
var _previous := Transform3D.IDENTITY
var _index := 0


static func pattern(material: ShaderMaterial, families := [0,1,1,2,2,2,3,4,4]) -> ArrayMesh:
	# Pack wheel side, particle family and a stable seed in the vertex.
	# Each side gets a swept strip, trailing spray and a smaller leading fan.
	var vertices := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	var random := RandomNumberGenerator.new()
	random.seed = 47216
	for family in families:
		for sign_x in [-1., 1.]:
			var start := vertices.size()
			var data := Vector3(sign_x, family, random.randf())
			for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
				vertices.append(data)
				uv.append(corner)
			for i in [0, 1, 2, 0, 2, 3]:
				indices.append(start + i)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	# Include airborne drops ahead of each previous contact for culling.
	mesh.custom_aabb = AABB(Vector3(-4., -.4, -6.), Vector3(8., 2., 8.))
	return mesh


func setup(mesh: ArrayMesh) -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	top_level = true
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	multimesh.instance_count = SAMPLES
	stop()


func stop() -> void:
	visible = false
	car = null
	_index = 0
	last_sample = -10.
	multimesh.visible_instance_count = 0


func sample(vehicle: Motorcar, time: float) -> void:
	var elapsed := time - last_sample
	if car == vehicle and elapsed < .014:
		return
	var pose := vehicle.global_transform
	var front := vehicle.art.wheels[1].position
	var rear := vehicle.art.wheels[3].position
	pose.origin += pose.basis.z * (front.z if vehicle.speed < .0 else rear.z)
	pose.origin.y = .0
	if vehicle.speed < .0:
		pose.basis = pose.basis.rotated(Vector3.UP, PI)
	var shift := pose.origin - _previous.origin
	var yaw := _previous.basis.x.signed_angle_to(pose.basis.x, Vector3.UP)
	# Do not bridge a teleport, launch, reversal, or gap in the sample history.
	if vehicle != car or elapsed >= .1 or absf(yaw) > .32 or shift.length_squared() >= 6.25:
		stop()
		car = vehicle
	else:
		var stamp := _previous
		stamp.basis = stamp.basis.scaled_local(Vector3(rear.x, elapsed * 60., rear.z - front.z))
		# Short wrapping time retains precision with 16-bit instance data in GL.
		multimesh.set_instance_transform(_index, stamp)
		var end := fposmod(time, CLOCK_PERIOD)
		if car.art.tail_wash > .5 and car.speed > .0:
			end = -end
		multimesh.set_instance_custom_data(_index, Color(shift.x, shift.z, yaw, end))
		_index = (_index + 1) % SAMPLES
		if multimesh.visible_instance_count < SAMPLES:
			multimesh.visible_instance_count += 1
		visible = true
	_previous = pose
	last_sample = time
