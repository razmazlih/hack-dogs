extends RefCounted
## Shared body shells, running gear, paint finishes and lights.
## Color swatches in the source meshes are sRGB. Vehicle models face -Z.

const MODELS := {
	"coupe": [
		preload("res://art/vehicles/coupe.res"),
		preload("res://art/vehicles/coupe_interior.res"),
		preload("res://art/vehicles/coupe_driver.res"),
		Vector4(0.817, 0.326, -1.4, 1.34),
		Vector4(0.439, -2.379, 0.616, 2.355)
	],
	"hatch": [
		preload("res://art/vehicles/hatch.res"),
		preload("res://art/vehicles/hatch_interior.res"),
		preload("res://art/vehicles/hatch_driver.res"),
		Vector4(0.742, 0.32, -1.235, 1.233),
		Vector4(0.466, -2.058, 0.671, 2.017)
	],
	"suv": [
		preload("res://art/vehicles/suv.res"),
		preload("res://art/vehicles/suv_interior.res"),
		preload("res://art/vehicles/suv_driver.res"),
		Vector4(0.805, 0.365, -1.435, 1.40),
		Vector4(0.58, -2.42, 0.778, 2.342)
	],
	"patrol": [
		preload("res://art/vehicles/patrol.res"),
		preload("res://art/vehicles/patrol_interior.res"),
		preload("res://art/vehicles/patrol_driver.res"),
		Vector4(0.805, 0.365, -1.435, 1.40),
		Vector4(0.58, -2.42, 0.778, 2.342)
	]
}
# Four surfaces per distant car, including tires and running lights.
const NEAR_RANGE := 61.0
const DISTANT := {
	"coupe": preload("res://art/vehicles/coupe_far.res"),
	"hatch": preload("res://art/vehicles/hatch_far.res"),
	"suv": preload("res://art/vehicles/suv_far.res")
}
const CALIPER: ArrayMesh = preload("res://art/vehicles/caliper.res")
const ALLOY: ArrayMesh = preload("res://art/vehicles/alloy.res")
const TAXI_SIGN: ArrayMesh = preload("res://art/vehicles/taxi_sign.res")
# Driver root and uniform scale. Authored against the courier's seated pose.
const SEATS := {
	"coupe": Vector4(-0.392, 0.152, 0.002, 0.799),
	"hatch": Vector4(-0.392, 0.179, 0.028, 0.861),
	"suv": Vector4(-0.392, 0.226, 0.073, 0.948),
	"patrol": Vector4(-0.392, 0.226, 0.073, 0.948)
}
const QUAD: ArrayMesh = preload("res://art/vehicles/quadcopter.res")
const ROTOR_BLUR: ArrayMesh = preload("res://art/vehicles/rotor_blur.res")
const ROTOR: ArrayMesh = preload("res://art/vehicles/rotor.res")
const TOURING: ArrayMesh = preload("res://art/vehicles/touring.res")

var tail := Vector3.ZERO
var seat := Vector4.ZERO
var shell: MeshInstance3D
var driver: MeshInstance3D
var interior: MeshInstance3D
var model := ""
var distant: MeshInstance3D
var _distant_slots: Dictionary[String, int] = {}
var wheels: Array[MeshInstance3D] = []
var brakes_fixed: Array[MeshInstance3D] = []
var rotors_blur: Array[MeshInstance3D] = []
var headlamp: SpotLight3D
var passenger_lamp: SpotLight3D
var beam_request := false
var tail_wash := .0
var reversing := false
var beacon: OmniLight3D
var radius: float
var _wheel_angles := Vector4.ZERO
var _wheelbase: float
var _slots: Dictionary[String, int] = {}
var _state: Dictionary[String, bool] = {}
const TRIM_SHADER := preload("res://vehicles/cabin_trim.gdshader")
const PAINT_SHADER := preload("res://vehicles/enamel.gdshader")
const GLASS_SHADER := preload("res://vehicles/laminated.gdshader")
const WINDSCREEN_SHADER := preload("res://vehicles/windscreen.gdshader")
const RUBBER_SHADER := preload("res://vehicles/rubber.gdshader")
const BEADS := preload("res://art/vehicles/beads.res")
const GRAIN := preload("res://art/vehicles/finish.res")
const QUAY := preload("res://art/vehicles/quay.res")
const AVENUE := preload("res://art/vehicles/avenue.res")
const QUAY_NIGHT := preload("res://art/vehicles/quay_night.res")
const AVENUE_NIGHT := preload("res://art/vehicles/avenue_night.res")
static var _materials: Dictionary[String, Material] = {}
static var _night := false
static var _rain := false
static var _contact: StandardMaterial3D


static func _reflections(surface: ShaderMaterial) -> void:
	surface.set_shader_parameter("quay", QUAY_NIGHT if _night else QUAY)
	surface.set_shader_parameter("avenue", AVENUE_NIGHT if _night else AVENUE)
	surface.set_shader_parameter("night", _night)
	surface.set_shader_parameter("rain", _rain)


static func wet_finish(on: bool) -> void:
	_rain = on
	for surface: Material in _materials.values():
		if surface is ShaderMaterial and surface.shader != TRIM_SHADER:
			surface.set_shader_parameter("rain", on)


static func night_probes(on: bool) -> void:
	_night = on
	for surface: Material in _materials.values():
		if surface is ShaderMaterial and surface.shader in [PAINT_SHADER, GLASS_SHADER, WINDSCREEN_SHADER]:
			_reflections(surface)
		elif surface is ShaderMaterial and surface.shader == TRIM_SHADER:
			surface.set_shader_parameter("night",on)


static func _finish(slot: String, pigment := Color.WHITE, active := false) -> Material:
	var key := slot + pigment.to_html() + str(active)
	if _materials.has(key):
		return _materials[key]
	if slot == "hide":
		var trim := ShaderMaterial.new()
		trim.shader = TRIM_SHADER
		trim.set_shader_parameter("grain", GRAIN)
		trim.set_shader_parameter("night", _night)
		_materials[key] = trim
		return trim
	if slot in ["body", "metal", "glass", "rubber", "inside"]:
		var finish := ShaderMaterial.new()
		finish.shader = {"body": PAINT_SHADER, "metal": PAINT_SHADER,
				"glass": GLASS_SHADER, "inside": WINDSCREEN_SHADER, "rubber": RUBBER_SHADER}[slot]
		finish.set_shader_parameter("grain", GRAIN)
		finish.set_shader_parameter("rain", _rain)
		if slot == "inside":
			finish.set_shader_parameter("inside", true)
		if slot in ["body", "metal"]:
			finish.set_shader_parameter("pigment", pigment)
			finish.set_shader_parameter("alloy", slot == "metal")
		if slot != "rubber":
			finish.set_shader_parameter("beads", BEADS)
			_reflections(finish)
		_materials[key] = finish
		return finish
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_color = pigment
	mat.roughness = 0.63
	var intensity := 0.0
	match slot:
		"spin":
			mat.albedo_color = Color(0.1, 0.108, 0.133, 0.11)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"lens":
			mat.albedo_color = Color(0.52, 0.63, 0.77, 0.22)
			mat.roughness = 0.058
			mat.metallic = 0.19
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.clearcoat_enabled = true
			mat.clearcoat = 0.88
			mat.clearcoat_roughness = 0.092
		"beam":
			mat.albedo_color = Color("d3edff")
			intensity = 3.5 if active else 0.46
		"tail", "running":
			mat.albedo_color = Color("ff0909")
			intensity = 4.1 if active else 1.16 if slot == "running" else 0.18
		"reverse":
			mat.albedo_color = Color("f0ffff")
			intensity = 2.7 if active else 0.0
		"indicator_l", "indicator_r":
			mat.albedo_color = Color("ff9208") if active else Color("924b0e")
			intensity = 3.5 if active else 0.0
		"blue", "red":
			mat.albedo_color = Color("005dff") if slot == "blue" else Color("ff0813")
			intensity = 3.5 if active else 0.06
		"lamp":
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if intensity > 0.0:
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = intensity
	_materials[key] = mat
	return mat


static func _part(parent: Node3D, mesh: ArrayMesh, paint := Color.WHITE, cutoff := 135.0) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.visibility_range_end = cutoff
	for n in mesh.get_surface_count():
		var slot := mesh.surface_get_name(n)
		part.set_surface_override_material(n, _finish(slot, paint if slot == "body" else Color.WHITE))
	parent.add_child(part)
	return part


static func _shadow(parent: Node3D, size: Vector2, axles: Vector4) -> void:
	if not _contact:
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([Color(0.0, 0.0, 0.0, 0.72), Color(0, 0, 0, 0.56), Color(0, 0, 0, 0)])
		ramp.offsets = PackedFloat32Array([0.0, 0.59, 1.0])
		var tex := GradientTexture2D.new()
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.gradient = ramp
		_contact = StandardMaterial3D.new()
		_contact.albedo_texture = tex
		_contact.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_contact.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var shape := PlaneMesh.new()
	shape.size = size
	var shade := MeshInstance3D.new()
	shade.mesh = shape
	shade.material_override = _contact
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.position.y = 0.038
	shade.visibility_range_end = 80.0
	parent.add_child(shade)
	# Small local contact shadows anchor the four tires on bright paving.
	var footprint := PlaneMesh.new()
	footprint.size = Vector2(0.51, 0.62)
	for x in [-axles.x, axles.x]:
		for z in [axles.z, axles.w]:
			var shadow := MeshInstance3D.new()
			shadow.mesh = footprint
			shadow.material_override = _contact
			shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			shadow.position = Vector3(x, 0.039, z)
			shadow.visibility_range_end = 26.0
			parent.add_child(shadow)


func car(parent: Node3D, vehicle_type: String, paint: Color, number: int, has_driver: bool) -> void:
	model = vehicle_type
	var cab := model == "taxi"
	if cab:
		model = "hatch"
		paint = Color("eef0ee")
	seat = SEATS[model]
	var parts: Array = MODELS[model]
	shell = _part(parent, parts[0], paint, 165.0)
	if DISTANT.has(model):
		shell.visibility_range_end = NEAR_RANGE
		distant = _part(shell, DISTANT[model], paint, 165.0)
		# Equal AABB centres give both meshes exactly the same transition distance.
		distant.custom_aabb = shell.mesh.get_aabb()
		distant.visibility_range_begin = NEAR_RANGE
		distant.lod_bias = 9.0
		for n in distant.mesh.get_surface_count():
			_distant_slots[distant.mesh.surface_get_name(n)] = n
	for n in shell.mesh.get_surface_count():
		_slots[shell.mesh.surface_get_name(n)] = n
	interior = _part(shell, parts[1], Color.WHITE, 42.0)
	driver = _part(shell, parts[2], Color.WHITE, 40.0)
	driver.visible = has_driver
	var axles: Vector4 = parts[3]
	var plate: Vector4 = parts[4]
	tail = Vector3(axles.x * 0.74, plate.z + 0.233, plate.w - 0.013)
	radius = axles.y
	_wheelbase = axles.w - axles.z
	for z in [axles.z, axles.w]:
		for sign_x in [-1.0, 1.0]:
			var wheel := _part(parent, ALLOY if model == "coupe" else TOURING)
			if distant:
				wheel.visibility_range_end = NEAR_RANGE + 2.0
			wheel.scale = Vector3.ONE * (radius / 0.34)
			wheel.position = Vector3(axles.x * sign_x, radius, z)
			wheels.append(wheel)
			if model == "coupe":
				var caliper := _part(parent, CALIPER, Color.WHITE, 19.0)
				caliper.scale = wheel.scale
				caliper.position = wheel.position
				brakes_fixed.append(caliper)
	for front in [true, false]:
		var label := Label3D.new()
		label.text = "P%02d-%03d" % [number % 99, (number * 137) % 1000]
		label.font_size = 40
		label.outline_size = 0
		label.modulate = Color("141515")
		label.pixel_size = 0.0025
		label.position = Vector3(0.021, plate.z, plate.w)
		if front:
			label.position = Vector3(-0.021, plate.x, plate.y)
			label.rotation.y = PI
		label.visibility_range_end = 22.0
		shell.add_child(label)
	if cab:
		_taxi()
	_shadow(parent, Vector2(axles.x * 3.7, plate.w * 2.68), axles)
	headlamp = _low_beam(Vector3(-axles.x*.82, plate.x+.243, plate.y-.025), -1.)
	if model == "patrol":
		for side in [-1, 1, 0]:
			var marking := Label3D.new()
			marking.text = "סיירת נמל"
			marking.modulate = Color("133675")
			marking.font_size = 54
			marking.outline_size = 0
			marking.pixel_size = 0.00265
			marking.position = Vector3(0.94 * side, 0.518, -0.53)
			marking.rotation.y = side * PI * 0.5
			if side == 0:
				marking.position = Vector3(0, 0.445, 2.279)
			marking.visibility_range_end = 36.0
			shell.add_child(marking)
		beacon = OmniLight3D.new()
		beacon.position = Vector3(0.0, 1.99, 0.28)
		beacon.omni_range = 8.0
		beacon.light_energy = 4.0
		shell.add_child(beacon)
	roll(0.0, 0.0, 0.0, 0.0)


func _low_beam(origin: Vector3, side: float) -> SpotLight3D:
	var lamp := SpotLight3D.new()
	lamp.spot_range = 19.5
	lamp.spot_angle = 20.5
	lamp.spot_angle_attenuation = 1.08
	lamp.spot_attenuation = 1.16
	lamp.light_color = Color("e1efff")
	lamp.light_energy = 12.8
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 19.0
	lamp.distance_fade_length = 12.0
	lamp.light_volumetric_fog_energy = .12
	lamp.position = origin
	# Right-hand traffic. Dip the beam on the oncoming side a little more.
	lamp.rotation = Vector3(-.175 if side < 0. else -.151, -side*.045, 0.)
	lamp.visible = false
	shell.add_child(lamp)
	return lamp


func project_beams(on: bool) -> void:
	if headlamp.visible == on:
		return
	if on and not passenger_lamp:
		var origin := headlamp.position
		origin.x = -origin.x
		passenger_lamp = _low_beam(origin, 1.)
	headlamp.visible = on
	passenger_lamp.visible = on


func _taxi() -> void:
	_part(shell, TAXI_SIGN, Color.WHITE, 76.0)
	for face in [-1, 1]:
		var sign_text := Label3D.new()
		sign_text.text = "מונית" if face < 0 else "TAXI"
		sign_text.modulate = Color("17191c")
		sign_text.font_size = 45
		sign_text.outline_size = 0
		sign_text.pixel_size = 0.003
		sign_text.rotation.y = PI if face < 0 else 0.0
		sign_text.position = Vector3(0, 1.584, 0.317 + face * 0.084)
		sign_text.visibility_range_end = 28.0
		shell.add_child(sign_text)


func cabin_view(on: bool) -> void:
	shell.set_surface_override_material(_slots.glass, _finish("inside" if on else "glass"))


func seat_hero(hero: Node3D) -> void:
	hero.reparent(shell, false)
	hero.position = Vector3(seat.x, seat.y, seat.z)
	hero.scale = Vector3.ONE * seat.w
	hero.show()


func _switch(slot: String, on: bool, running := false) -> void:
	var changed: bool = slot == "tail" and _state.get("running", false) != running
	if changed or _state.get(slot, false) != on:
		if changed:
			_state["running"] = running
		_state[slot] = on
		var finish := _finish("running" if running and not on else slot, Color.WHITE, on)
		shell.set_surface_override_material(_slots[slot], finish)
		if _distant_slots.has(slot):
			distant.set_surface_override_material(_distant_slots[slot], finish)


func lights(time: float, brakes: bool, reverse: bool, hazards: bool, night: bool, near: bool,
		turn := 0, pulse := false, scrambled := false) -> void:
	var flash := fmod(time, 0.77) < 0.39
	_switch("indicator_l", pulse or (flash and (hazards or turn < 0)))
	_switch("indicator_r", pulse or (flash and (hazards or turn > 0)))
	_switch("tail", brakes, night)
	_switch("beam", night or pulse)
	_switch("reverse", reverse)
	beam_request = (night or pulse) and near
	tail_wash = (1. if brakes else .26 if night else .0) if near else .0
	reversing = near and reverse
	if beacon:
		var red := fmod(time, 0.57) < 0.285
		var siren := not scrambled and fmod(time, 0.1425) < 0.091
		beacon.visible = siren and near
		beacon.light_color = Color("ff1220") if red else Color("114dff")
		_switch("red", red and siren)
		_switch("blue", not red and siren)


func roll(distance: float, steer: float, lean: float, pitch: float, turn_angle := 0.) -> void:
	# Ackermann steering. The inner tire points farther into the bend, and
	# the outer tire covers a longer arc. Only the rotors spin under braking.
	var tangent := tan(steer)
	var curvature := tangent / _wheelbase
	for n in wheels.size():
		var x := wheels[n].position.x
		var yaw := atan2(tangent, 1.0 + curvature * x) if n < 2 else 0.
		var arc := distance + clampf(x * turn_angle, -absf(distance), absf(distance))
		_wheel_angles[n] = fmod(_wheel_angles[n] - arc / (radius * cos(yaw)), TAU)
		wheels[n].rotation = Vector3(-_wheel_angles[n] if x < .0 else _wheel_angles[n],
			(PI if x < .0 else .0) + yaw, .0)
		if not brakes_fixed.is_empty():
			brakes_fixed[n].rotation.y = wheels[n].rotation.y
	shell.rotation = Vector3(pitch, .0, lean)
	var pivot := Vector3.UP * radius
	shell.position = pivot - shell.basis * pivot


func drone(parent: Node3D, paint: Color, police: bool) -> void:
	shell = _part(parent, QUAD, paint, 126.0)
	for n in QUAD.get_surface_count():
		_slots[QUAD.surface_get_name(n)] = n
	for x in [-0.352, 0.352]:
		for z in [-0.337, 0.337]:
			var blade := _part(shell, ROTOR, Color.WHITE, 35.0)
			blade.position = Vector3(x, 0.11, z)
			wheels.append(blade)
			var veil := _part(blade, ROTOR_BLUR, Color.WHITE, 16.0)
			veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rotors_blur.append(veil)
	headlamp = SpotLight3D.new()
	headlamp.spot_range = 24.0 if police else 16.0
	headlamp.spot_angle = 15.0 if police else 24.0
	headlamp.position = Vector3(0.0, -0.157, -0.272)
	headlamp.light_color = Color("c8dcff")
	headlamp.light_energy = 17.0 if police else 6.0
	headlamp.rotation.x = -0.38
	headlamp.visible = false
	parent.add_child(headlamp)


func fly(delta: float, time: float, local: Vector3, police: bool, landed: bool, light: bool) -> void:
	var blend := 1.0 - exp(-5.0 * delta)
	var pitch := clampf(local.z * 0.018, -0.29, 0.29)
	var bank := clampf(-local.x * 0.024, -0.24, 0.24)
	shell.rotation.x = lerpf(shell.rotation.x, pitch, blend)
	shell.rotation.z = lerpf(shell.rotation.z, bank, blend)
	if rotors_blur[0].visible == landed:
		for veil in rotors_blur:
			veil.visible = not landed
	if not landed:
		for n in wheels.size():
			wheels[n].rotate_y(delta * (99.0 if n == 0 or n == 3 else -99.0))
	_switch("blue", not landed and fmod(time, 0.6) < 0.3)
	_switch("red", not landed and fmod(time, 0.6) >= 0.3)
	headlamp.visible = (police or light) and not landed


func door_part(mesh: ArrayMesh, mirror: Material) -> MeshInstance3D:
	var section := _part(shell, mesh, Color.WHITE, 30.0)
	for i in mesh.get_surface_count():
		var slot := mesh.surface_get_name(i)
		if _slots.has(slot):
			section.set_surface_override_material(i,shell.get_surface_override_material(_slots[slot]))
		elif slot == "mirror":
			section.set_surface_override_material(i, mirror)
	return section
