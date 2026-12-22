extends Node3D
const Passenger = preload("res://coast/passenger.gd")
const Fittings = preload("res://coast/deck_fittings.gd")
const TRIM = preload("res://coast/deck_trim.gdshader")
var _marine: ShaderMaterial
var _material := ShaderMaterial.new()
var _night := false
var _lamps: Array[OmniLight3D] = []
var _cast: Array[Passenger] = []

func build(marine: ShaderMaterial) -> void:
	_marine = marine
	_material.shader = TRIM
	_material.set_shader_parameter("wear",marine.get_shader_parameter("salt"))
	_material.set_shader_parameter("weave",preload("res://art/people/textiles/Fabric049_1K-JPG_Color.jpg"))
	_material.set_shader_parameter("twill",preload("res://art/people/textiles/Fabric003_1K-JPG_Color.jpg"))
	var hardware := Fittings.new()
	hardware.deck()
	hardware.instance(self,"DeckHardware",_material,true)
	Fittings.new().chairs(self,_material)
	for p: Vector3 in [Vector3(-4.079,5.619,-1.6),Vector3(-1.264,5.579,1.57)]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ffd598")
		lamp.light_energy = .85
		lamp.light_size = .462
		lamp.light_specular = .109
		lamp.light_volumetric_fog_energy = .0
		lamp.omni_range = 3.776
		lamp.omni_attenuation = .87
		lamp.position = p
		lamp.hide()
		add_child(lamp)
		_lamps.append(lamp)
	for i in Passenger.VARIANTS.size():
		var passenger := Passenger.new()
		add_child(passenger)
		passenger.board(i,marine)
		_cast.append(passenger)

func tick(elapsed: float) -> void:
	var dark: bool = _marine.get_shader_parameter("night")==true
	if dark!=_night:
		_night = dark
		for lamp in _lamps: lamp.visible = dark
		_material.set_shader_parameter("night",dark)
	for person in _cast: person.sway(elapsed)
