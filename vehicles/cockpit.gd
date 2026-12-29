extends Node3D
## Detailed controls are shared between cars, like the seated courier.
const Art = preload("res://vehicles/fleet_art.gd")
const Details = preload("res://vehicles/cabin_details.gd")
const Motion = preload("res://characters/motion.gd")
const CABINS := {
	"coupe": preload("res://art/vehicles/coupe_cabin.res"),
	"hatch": preload("res://art/vehicles/hatch_cabin.res"),
	"suv": preload("res://art/vehicles/suv_cabin.res")
}
const WHEEL := preload("res://art/vehicles/steering.res")

var _wipers := preload("res://vehicles/wipers.gd").new()
var _display := Node3D.new()
var _dials := Node3D.new()
var _speed: Label3D
var _gear: Label3D
var _chart := ShaderMaterial.new()
var _mirror := ShaderMaterial.new()
var _phase := -1
var _rpm := 900.0
var _speed_kmh := -1
var _needles: Array[Node3D] = []
var _fill := OmniLight3D.new()
var wheel: MeshInstance3D
var _cabins: Dictionary[String, MeshInstance3D] = {}
var _axle := Node3D.new()
var _seat := Vector4.ZERO


func _ready() -> void:
	_mirror.shader = preload("res://vehicles/rear_glass.gdshader")
	Art._reflections(_mirror)
	_chart.shader = preload("res://vehicles/nav_screen.gdshader")
	add_child(_wipers)
	add_child(_dials)
	add_child(_display)
	add_child(_axle)
	add_child(_fill)
	_fill.omni_range = 1.23
	_fill.omni_attenuation = 0.63
	_fill.light_color = Color("c0deeb")
	_fill.light_energy = .24
	_fill.light_specular = .024
	_fill.light_cull_mask = Details.LAYER | 2
	_fill.light_volumetric_fog_energy = 0.
	_fill.light_size = .04
	_instruments()
	wheel = Art._part(_axle, WHEEL, Color.WHITE, 30.0)
	wheel.layers = Details.LAYER


func set_chart(texture: Texture2D, metres: float) -> void:
	_chart.set_shader_parameter("street_plan", texture)
	_chart.set_shader_parameter("metres", metres if texture else .0)


func install(art: Art) -> void:
	reparent(art.shell, false)
	_seat = art.seat
	var model := art.model
	_wipers.fit(model)
	if not _cabins.has(model):
		_cabins[model] = Art._part(self, CABINS[model], Color.WHITE, 42.0)
		_cabins[model].layers = Details.LAYER
		Details.headliner(_cabins[model],model,Art._finish("hide"))
		for i in _cabins[model].mesh.get_surface_count():
			if _cabins[model].mesh.surface_get_name(i) == "mirror":
				_cabins[model].set_surface_override_material(i, _mirror)
	for key in _cabins:
		_cabins[key].visible = key == model
	var hip := Vector3(_seat.x, _seat.y, _seat.z)
	_mirror.set_shader_parameter("center", {
		"coupe": Vector3(.101,1.242,-.345),
		"hatch": Vector3(.101,1.386,-.532),
		"suv": Vector3(.101,1.614,-.62)
	}[model])
	_dials.position = hip + Vector3(0,.95,-.688)*_seat.w
	_display.position = Vector3(.021,hip.y + .849*_seat.w,hip.z - .641*_seat.w)
	_display.scale = Vector3.ONE * _seat.w
	_dials.scale = _display.scale
	_fill.position = hip + Vector3(.32,1.253,-.332)*_seat.w
	_axle.position = hip + Motion.WHEEL_CENTER * _seat.w
	_axle.rotation.x = Motion.WHEEL_TILT
	_axle.scale = Vector3.ONE * _seat.w
	show()


func _label(parent: Node3D, text: String, at: Vector3, height: float, tint: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.modulate = tint
	label.font_size = 68
	label.pixel_size = height / 68.
	label.outline_size = 0
	label.position = at
	label.visibility_range_end = 5.0
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(label)
	return label


func _instruments() -> void:
	Details.dial_marks(_dials)
	var screen := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(.368,.187)
	screen.mesh = quad
	screen.material_override = _chart
	screen.position.z = .021
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_display.add_child(screen)
	_speed = _label(_display,"0",Vector3(-.121,.012,.023),.064,Color("ecfcff"))
	_gear = _label(_display,"D",Vector3(-.121,-.061,.023),.032,Color("65ffe8"))
	_label(_display,"KM/H",Vector3(-.121,-.029,.023),.016,Color("a8cad9"))
	_label(_display,"N",Vector3(.161,.066,.023),.019,Color.WHITE)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("ff4414")
	var hand := BoxMesh.new()
	hand.size = Vector3(.061,.0039,.0018)
	for side in [-1.0,1.0]:
		var pivot := Node3D.new()
		_dials.add_child(pivot)
		pivot.position = Vector3(side*.113,0.,.033)
		var needle := MeshInstance3D.new()
		needle.mesh = hand
		needle.material_override = material
		needle.position.x = .022
		needle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(needle)
		_needles.append(pivot)
	_label(_dials,"NML",Vector3(0,.004,.021),.021,Color("e5f2fa"))


func apply(angle: float, speed: float, delta: float, inside: bool) -> void:
	_wipers.advance(delta, inside and Art._rain, speed)
	wheel.rotation.z = angle
	if _phase != Art._phase:
		_phase = Art._phase
		var night := _phase == Art.Probes.Grade.Light.NIGHT
		Art._reflections(_mirror)
		_chart.set_shader_parameter("after_dark",night)
		_fill.light_energy = .40 if night else .24
	var heading := -global_basis.z
	var p := global_position
	_chart.set_shader_parameter("vehicle", Vector2(p.x,p.z))
	_chart.set_shader_parameter("forward", Vector2(heading.x,heading.z).normalized())
	var kmh := roundi(absf(speed) * 3.6)
	if kmh != _speed_kmh:
		_speed_kmh = kmh
		_speed.text = str(kmh)
	var gear := "R" if speed < -.12 else "D"
	if _gear.text != gear:
		_gear.text = gear
	var rpm := 890.0 + absf(speed) * 400.0 / (1.0 + floorf(kmh/34.0)*.56)
	_rpm = lerpf(_rpm,rpm,1.0-exp(-delta*8.0))
	_chart.set_shader_parameter("revs",_rpm/Details.MAX_RPM)
	_needles[0].rotation.z = Details.START - Details.TRAVEL * minf(1.,_rpm/Details.MAX_RPM)
	_needles[1].rotation.z = Details.START - Details.TRAVEL * minf(1.,kmh/Details.MAX_KMH)


static func viewpoint(art: Art, look: Vector2) -> Transform3D:
	var seat := art.seat
	var pivot := Vector3(seat.x, seat.y, seat.z) + seat.w * Vector3(.376, 1.293, .167)
	var yaw := clampf(look.x, -.65, .65)
	var pitch := clampf(look.y, -.32, .22)
	return art.shell.global_transform * Transform3D(
			Basis.from_euler(Vector3(-.160 + pitch, .149 + yaw, 0.0)), pivot)
