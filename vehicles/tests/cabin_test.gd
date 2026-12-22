extends SceneTree
## Run with godot --headless --script res://vehicles/tests/cabin_test.gd.
const Traffic = preload("res://vehicles/traffic.gd")
var fleet := Traffic.new()
var errors := 0


func _init() -> void:
	_run.call_deferred()


func _check(value: bool, description: String) -> void:
	if not value:
		errors += 1
		push_error(description)


func _seat(id: String) -> void:
	var car := fleet._cars[id]
	fleet.set_occupied(id)
	fleet.cabin_view(true)
	var rig := fleet._hero.find_child("Skeleton3D", true, false) as Skeleton3D
	var wheel := fleet._cockpit.wheel
	var glass := car.art.shell.get_surface_override_material(car.art._slots.glass) as ShaderMaterial
	_check(glass.get_shader_parameter("inside") and not car.art.interior.visible,
			"Switch to the occupied interior and glass in " + id)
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
	fleet._steer_driver(2.58, car)
	_check(is_equal_approx(glass.get_shader_parameter("phase"), wet_phase), "Repeat the wipe cycle")
	fleet.cabin_view(false)
	fleet._steer_driver(.016, car)
	_check(not wipers.visible, "Suspend cabin-specific rain detail in the exterior view")
	fleet.set_rain(false)
	fleet.set_occupied("")
	glass = car.art.shell.get_surface_override_material(car.art._slots.glass) as ShaderMaterial
	_check(not glass.get_shader_parameter("inside") and car.art.interior.visible
			and not fleet._cockpit.visible, "Release cabin when leaving " + id)


func _run() -> void:
	root.add_child(fleet)
	fleet.build()
	for id in ["car_00", "car_01", "car_02", "car_09"]:
		_seat(id)
	fleet.silence()
	print("Cabin test errors: ", errors)
	quit(1 if errors else 0)
