extends Node3D
## Public city facade. Build after adding to the game tree. World coordinates are metres.

const Geometry = preload("res://world/geometry.gd")
const Devices = preload("res://world/devices.gd")
const Streets = preload("res://world/streets.gd")
const Waterfront = preload("res://world/waterfront.gd")
const Districts = preload("res://world/districts.gd")
const Furniture = preload("res://world/street_furniture.gd")

var devices: Array[Dictionary] = []
var _network: Devices

func build() -> void:
	if _network: return
	var geometry := Geometry.new(self)
	_network = Devices.new(geometry)
	Streets.new().build(geometry,_network)
	Waterfront.new().build(geometry,_network)
	Districts.new().build(geometry,_network)
	Furniture.new().build(geometry)
	geometry.finish()
	devices = _network.entries
	_network.blackout(false)

func area_name(p: Vector3) -> String:
	return _network.area_name(p)

func apply_device(id: String, mode: int) -> void:
	_network.apply(id,mode)

func set_blackout(on: bool) -> void:
	_network.blackout(on)
