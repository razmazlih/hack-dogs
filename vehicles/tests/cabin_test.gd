extends SceneTree
## Run with godot --headless --script res://vehicles/tests/cabin_test.gd.
const Details = preload("res://vehicles/cabin_details.gd")
const Traffic = preload("res://vehicles/traffic.gd")
var fleet := Traffic.new()
var errors := 0


func _init() -> void:
	_run.call_deferred()


func _check(value: bool, description: String) -> void:
	if not value:
		errors += 1
		push_error(description)


func _lining(art: Traffic.Motorcar.FleetArt) -> void:
	var cabin := fleet._cockpit._cabins[art.model]
	_check(cabin.has_node("Headliner"), "Roof lining follows the selected model")
	var lens := INF
	var indicator := art.shell.mesh.surface_get_arrays(art._slots.indicator_r)
	for point: Vector3 in indicator[Mesh.ARRAY_VERTEX]:
		if point.z > 1.:
			lens = minf(lens, point.z)
	for interior: MeshInstance3D in [art.interior, cabin]:
		_check(lens < INF and interior.mesh.get_aabb().end.z < lens-.055,
				"Rear shelf stays clear of the turn signal and its housing")
	var surface := art.shell.mesh.surface_get_arrays(art._slots.glass)
	var glass: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	for i in range(-8,9):
		var upper := Details._edge(art.model, .94 * float(i) / 8., .918)
		var gap := INF
		for v in glass:
			gap = minf(gap,upper.distance_to(v))
		_check(gap < .008,"Seal meets the top of the glass within eight millimetres")


func _seat(id: String) -> void:
	var car := fleet._cars[id]
	fleet.set_occupied(id)
	fleet.cabin_view(true)
	var rig := fleet._hero.find_child("Skeleton3D", true, false) as Skeleton3D
	var wheel := fleet._cockpit.wheel
	var glass := car.art.shell.get_surface_override_material(car.art._slots.glass) as ShaderMaterial
	_check(glass.get_shader_parameter("inside") and not car.art.interior.visible,
			"Switch to the occupied interior and glass in " + id)
	_lining(car.art)
	var map := fleet._cockpit._chart
	_check(map.get_shader_parameter("street_plan") == fleet._chart_texture and
			is_equal_approx(map.get_shader_parameter("metres"),352.), "Reuse city map after boarding")
	var heading: Vector2 = map.get_shader_parameter("forward")
	var location: Vector2 = map.get_shader_parameter("vehicle")
	var origin := car.global_position
	var facing := -car.global_basis.z
	_check(heading.distance_to(Vector2(facing.x,facing.z)) < .0001 and
			location.distance_to(Vector2(origin.x,origin.z)) < .0001, "North-up location and heading in " + id)
	var neutral := fleet.cabin_transform(id)
	var eye := car.to_local(neutral.origin)
	_check(eye.y > 1.1 and eye.y < 1.59 and absf(eye.x) < .35 and eye.z < .65,
			"Camera inside " + id)
	var limited := fleet.cabin_transform(id, Vector2(.65, -.32))
	_check(limited.is_equal_approx(fleet.cabin_transform(id, Vector2(2.0, -2.0))),
			"Clamp the camera at maximum look angles")
	car.speed = 16.0
	var heads: Array[Basis] = []
	for steering in [-.63, 0.0, .63]:
		car._steer = steering
		fleet._steer_driver(.016, car)
		heads.append(rig.get_bone_global_pose(rig.find_bone("Head")).basis)
		_check(is_equal_approx(wheel.rotation.z, steering * 1.74), "Steering wheel follows road wheels")
		for side in ["L", "R"]:
			var wrist := rig.get_bone_global_pose(rig.find_bone("Hand" + side)).origin
			var p := wheel.to_local(rig.global_transform * wrist)
			var grip := Vector3(-.204 if side == "L" else .204, .018, .068)
			_check(p.distance_to(grip) < .002, "%s wrist in %s follows wheel at %s (%s)" % [side, id, steering, p])
	_check(not heads[0].is_equal_approx(heads[2]), "Head follows the bend")
	_check(fleet._cockpit._speed.text == "58" and fleet._cockpit._gear.text == "D",
			"Speedometer shows km/h in drive")
	var cockpit := fleet._cockpit
	var mark := Details.START - Details.TRAVEL * 58./Details.MAX_KMH
	_check(is_zero_approx(angle_difference(cockpit._needles[1].rotation.z,mark)),
			"Speed needle agrees with the digital readout")
	_check(is_equal_approx(cockpit._chart.get_shader_parameter("revs"),cockpit._rpm/Details.MAX_RPM),
			"Rev bar and dial share one engine speed")
	car.speed = -3.0
	fleet._steer_driver(.016, car)
	_check(fleet._cockpit._speed.text == "11" and fleet._cockpit._gear.text == "R",
			"Speedometer shows absolute km/h in reverse")
	var wipers := fleet._cockpit._wipers
	_check(not wipers.visible, "Dry glass needs no moving wipers")
	fleet.set_rain(true)
	fleet._steer_driver(.41, car)
	_check(wipers.visible and wipers.mesh.get_surface_count() == 1, "A shared mesh wipes the wet cabin")
	var wet_phase: float = glass.get_shader_parameter("phase")
	_check(is_equal_approx(wet_phase, .41) and is_equal_approx(wet_phase,
			wipers._blades.get_shader_parameter("phase")), "Clear water in step with both blades")
	_check(glass.shader == car.art.WINDSCREEN_SHADER and glass.get_shader_parameter("airflow") < .0,
			"Refractive glass responds to reversing")
	car.speed = 20.
	fleet._steer_driver(2.58, car)
	_check(glass.get_shader_parameter("film_clock") > 2.58 and glass.get_shader_parameter("airflow") > .72,
			"Drops continue moving across wipe cycles and change direction at speed")
	_check(is_equal_approx(glass.get_shader_parameter("phase"), wet_phase), "Repeat the wipe cycle")
	fleet.cabin_view(false)
	fleet._steer_driver(.016, car)
	_check(not wipers.visible, "Suspend cabin-specific rain detail in the exterior view")
	fleet.set_rain(false)
	fleet.set_occupied("")
	glass = car.art.shell.get_surface_override_material(car.art._slots.glass) as ShaderMaterial
	_check(glass.shader == car.art.GLASS_SHADER, "Do not sample the street view for ordinary traffic")
	_check(not glass.get_shader_parameter("inside") and car.art.interior.visible
			and not fleet._cockpit.visible, "Release cabin when leaving " + id)


func _run() -> void:
	root.add_child(fleet)
	fleet.build()
	fleet.set_chart(ImageTexture.create_from_image(Image.create(2,2,false,Image.FORMAT_RGB8)),352.)
	for id in ["car_00", "car_01", "car_02", "car_09"]:
		_seat(id)
	fleet.silence()
	print("Cabin test errors: ", errors)
	quit(1 if errors else 0)
