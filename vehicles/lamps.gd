extends RefCounted
## Lamp covers sit over the projectors, light guides and reverse lamps already
## modelled in each shell. Keep one shared material per colour and switch state.
const COVER := preload("res://vehicles/lamp_lens.gdshader")
const GUIDE := preload("res://vehicles/light_guide.gdshader")
const FASCIA := preload("res://vehicles/fascia.gdshader")

# Projector ring centres in local XY, measured from the meshes on each side.
const PAIR := {
	"coupe": Vector4(.4652,.5777,.5716,.5835),
	"hatch": Vector4(.4143,.6644,.5541,.6781),
	"suv": Vector4(.5529,.8082,.6623,.8218)
}
const OUTER := Vector2(.6627,.5954)
# Lens resin, light colour, running and active intensities.
const GUIDES := {
	"beam": [Color("677887"),Color("deeeff"),.17,3.1],
	"tail": [Color("73070d"),Color("ff0c09"),.035,6.4],
	"running": [Color("73070d"),Color("ff0c09"),1.42,6.4],
	"reverse": [Color("6a757d"),Color("f0fbff"),.0,5.3],
	"indicator": [Color("8d3d08"),Color("ff8d0c"),.0,5.8]
}


static func fit(part: MeshInstance3D, model: String, plate: Vector4, active: bool) -> Vector2:
	var pair: Vector4 = PAIR["suv" if model == "patrol" else model]
	part.set_instance_shader_parameter("projectors", pair)
	part.set_instance_shader_parameter("outer", OUTER if model == "coupe" else Vector2(-1.,-1.))
	part.set_instance_shader_parameter("beam_level",float(active))
	part.set_instance_shader_parameter("rear_plate",Vector2(plate.z,plate.w))
	var centres := Vector2(pair.x+pair.z, pair.y+pair.w)
	return (centres+OUTER)/3. if model == "coupe" else centres*.5


static func material(slot: String, active: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	if slot == "lens":
		mat.shader = COVER
	elif slot == "fascia":
		mat.shader = FASCIA
	else:
		mat.shader = GUIDE
		var spec: Array = GUIDES["indicator" if slot.begins_with("indicator_") else slot]
		mat.set_shader_parameter("resin",spec[0])
		mat.set_shader_parameter("filament",spec[1])
		mat.set_shader_parameter("energy",spec[3] if active else spec[2])
		mat.set_shader_parameter("running",slot == "running")
	return mat
