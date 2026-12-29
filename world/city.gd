extends Node3D
## Public city facade. Build after adding to the game tree. World coordinates are metres.

const Geometry = preload("res://world/geometry.gd")
const Devices = preload("res://world/devices.gd")
const Streets = preload("res://world/streets.gd")
const Waterfront = preload("res://world/waterfront.gd")
const Districts = preload("res://world/districts.gd")
const Avenues = preload("res://world/avenues.gd")
const Furniture = preload("res://world/street_furniture.gd")
const Probes = preload("res://coast/street_probes.gd")

var devices: Array[Dictionary] = []
var rain_surfaces: Array[ShaderMaterial] = []
var _network: Devices
var _skyline := preload("res://world/skyline.gd").new()
var _windows := ShaderMaterial.new()
var _cases := ShaderMaterial.new()

func build() -> void:
	if _network: return
	var geometry := Geometry.new(self)
	# Rain belongs to the actual opaque materials, including zebra markings.
	for key in ["asphalt","stone","deck","pavers","paint","cement"]:
		rain_surfaces.append(geometry.materials[key])
	_windows.shader=preload("res://world/shop_glass.gdshader")
	for room in [["cafe","comfy_cafe"],["decor","decor_shop"],["gear","gear_store"],
		["studio","artist_workshop"],["suite","hotel_room"],["lounge","reading_room"]]:
		_windows.set_shader_parameter(room[0],load("res://art/interiors/%s_1k.hdr" % room[1]))
	_windows.set_shader_parameter("grain",load("res://art/world/sand.webp"))
	_windows.set_shader_parameter("facades",load("res://art/world/windows.webp"))
	geometry.materials["window"]=_windows
	_cases.shader=preload("res://world/display_case.gdshader")
	geometry.materials["case"]=_cases
	for glass in [_windows, _cases]:
		glass.set_shader_parameter("street_view", Probes.AVENUE[Probes.Grade.Light.SUNSET])
		glass.set_shader_parameter("beads", preload("res://art/vehicles/beads.res"))
	_network = Devices.new(geometry)
	Streets.new().build(geometry,_network)
	Waterfront.new().build(geometry,_network)
	Districts.new().build(geometry,_network)
	Furniture.new().build(geometry)
	Avenues.new().build(geometry)
	preload("res://world/street_wear.gd").new().build(geometry)
	geometry.finish()
	_skyline.build(self)
	devices = _network.entries
	_network.blackout(false)

func area_name(p: Vector3) -> String:
	return _network.area_name(p)

func apply_device(id: String, mode: int) -> void:
	_network.apply(id,mode)

func set_night(on: bool, midday := false) -> void:
	var phase := Probes.Grade.phase(on,midday)
	for glass in [_windows, _cases]:
		glass.set_shader_parameter("night",on)
		glass.set_shader_parameter("street_view", Probes.AVENUE[phase])
	_skyline.material.set_shader_parameter("night",on)
	_network.light_after_dark(on)

func set_blackout(on: bool) -> void:
	_skyline.material.set_shader_parameter("powered",not on)
	_network.blackout(on)
