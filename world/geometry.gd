extends RefCounted

## Shared procedural mesh library. Batch static details spatially and by draw distance.
## The local frame uses +Z as a shop front, +Y up, and metres throughout.
const SURFACE = preload("res://world/surface.gdshader")
const ATLAS = preload("res://world/atlas.gdshader")
const LEAF = preload("res://world/leaf.gdshader")
const SHADE = preload("res://world/shade.gdshader")
const SURFACES := {
	"plaster": [3.2, .45, .91], "stone": [4.0, .72, .92],
	"pavers": [4.0, .81, .94], "timber": [2.1, .42, .72],
	"deck": [4.0, .68, .76], "trunk": [2.3, .86, .88],
	"paint": [1.8, .43, .83], "cement": [5.0, .5, .94],
	"asphalt": [11.0, .64, .81], "sand": [5.5, .48, .95],
	"roller": [2.5, .9, .67]
}

var root: Node3D
var rng := RandomNumberGenerator.new()
var frame := Transform3D.IDENTITY
var materials: Dictionary = {}
var _frames: Array[Transform3D] = []
var _meshes: Dictionary = {}
var _batches: Dictionary = {}
var _bodies: Dictionary = {}
var _shape_cache: Dictionary = {}

func _init(parent: Node3D) -> void:
	root = parent
	rng.seed = 23888
	var wear := _texture("wear")
	var grit := _texture("sand")
	for name: String in SURFACES:
		var settings: Array = SURFACES[name]
		var mat := ShaderMaterial.new()
		mat.shader = SURFACE
		mat.set_shader_parameter("wear",wear)
		mat.set_shader_parameter("grit",grit)
		mat.set_shader_parameter("pavement",name in ["asphalt","pavers","stone","deck"])
		mat.set_shader_parameter("surface", _texture(name))
		mat.set_shader_parameter("metres", settings[0])
		mat.set_shader_parameter("relief", settings[1])
		mat.set_shader_parameter("finish", settings[2])
		materials[name] = mat
	materials["plain"] = _base(.85)
	materials["alloy"] = _base(.46, .43)
	materials["glass"] = _base(.22, .34)
	materials["glow"] = _base(.56)
	materials["glow"].emission_enabled = true
	materials["glow"].emission = Color("ffb35b")
	materials["glow"].emission_energy_multiplier = 2.25
	materials["sign"] = _atlas("signs", Vector2(4, 16), .18)
	materials["lit_sign"] = _atlas("signs", Vector2(4, 16), .43)
	materials["window"] = _atlas("windows", Vector2(4, 4), .66)
	materials["window"].set_shader_parameter("window", true)
	materials["mural"] = _atlas("mural", Vector2.ONE, 0.0)
	for name: String in ["palm", "shrub"]:
		var mat := ShaderMaterial.new()
		mat.shader = LEAF
		mat.set_shader_parameter("leaves", _texture(name))
		mat.set_shader_parameter("breeze", .014 if name == "palm" else .026)
		materials[name] = mat
	var shade_material := ShaderMaterial.new()
	shade_material.shader = SHADE
	materials["shade"] = shade_material

func _texture(key: String) -> Texture2D:
	return load("res://art/world/" + key + ".webp") as Texture2D

func _atlas(name: String, grid: Vector2, energy: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = ATLAS
	material.set_shader_parameter("sheet", _texture(name))
	material.set_shader_parameter("grid", grid)
	material.set_shader_parameter("energy", energy)
	return material

func _base(rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = rough
	mat.metallic = metal
	return mat

func power(on: bool) -> void:
	for material: String in ["sign", "lit_sign", "window"]:
		materials[material].set_shader_parameter("powered", on)
	materials["glow"].emission_enabled = on

func push(at: Vector3, angle: float = 0.0) -> void:
	_frames.push_back(frame)
	frame = frame * Transform3D(Basis(Vector3.UP, angle), at)

func pop() -> void:
	frame = _frames.pop_back()

func pick(items: Array) -> Variant:
	return items[rng.randi_range(0, items.size()-1)]

func box(p: Vector3, size: Vector3, color: Color, mat := "plain", turn := Basis.IDENTITY, limit := 0) -> void:
	_add("box", mat, p, size, color, turn, limit)

func solid(p: Vector3, size: Vector3, color: Color, mat := "plain", turn := Basis.IDENTITY) -> void:
	box(p, size, color, mat, turn)
	collider(p, size, turn)

func round_post(p: Vector3, diameter: float, height: float, color: Color, mat := "alloy", turn := Basis.IDENTITY, limit := 0) -> void:
	_add("post", mat, p, Vector3(diameter, height, diameter), color, turn, limit)

func ball(p: Vector3, span: Vector3, color: Color, mat := "plain", limit := 0) -> void:
	_add("ball", mat, p, span, color, Basis.IDENTITY, limit)

func rod(a: Vector3, b: Vector3, diameter: float, color: Color, mat := "alloy", limit := 0) -> void:
	var orient := Basis(Quaternion(Vector3.UP, (b-a).normalized()))
	round_post(a.lerp(b, .5), diameter, a.distance_to(b), color, mat, orient, limit)

func face(p: Vector3, w: float, h: float, tile: int, mat := "sign", turn := Basis.IDENTITY, limit := 0) -> void:
	_add("face", mat, p, Vector3(w, h, 1), Color.WHITE, turn, limit, tile)

func shade(p: Vector3, w: float, d: float, opacity := .39) -> void:
	_add("face", "shade", p + Vector3.UP * .013, Vector3(w, d, 1), Color(1,1,1,opacity), Basis(Vector3.RIGHT, -PI/2), 82)

func collider(p: Vector3, size: Vector3, turn := Basis.IDENTITY) -> void:
	var transform := frame * Transform3D(turn, p)
	var cell := _cell(transform.origin)
	if not _bodies.has(cell):
		var body := StaticBody3D.new()
		body.name = "Structure_%d_%d" % [cell.x, cell.y]
		body.collision_layer = 1
		body.collision_mask = 0
		root.add_child(body)
		_bodies[cell] = body
	if not _shape_cache.has(size):
		var shape := BoxShape3D.new()
		shape.size = size
		_shape_cache[size] = shape
	var col := CollisionShape3D.new()
	col.shape = _shape_cache[size]
	col.transform = transform
	_bodies[cell].add_child(col)

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x+2.0)/68.0), floori(p.z/66.0))

func _add(shape: String, mat: String, p: Vector3, size: Vector3, color: Color, turn: Basis, limit: int, tile := 0) -> void:
	var transform := frame * Transform3D(turn.scaled_local(size), p)
	var cell := _cell(transform.origin)
	var batch_name := "%s_%s_%d_%d_%d" % [shape, mat, cell.x, cell.y, limit]
	if not _batches.has(batch_name):
		_batches[batch_name] = [shape, mat, limit, [], [], []]
	var batch: Array = _batches[batch_name]
	batch[3].append(transform)
	batch[4].append(color)
	batch[5].append(tile)

func mesh(kind: String) -> Mesh:
	if not _meshes.has(kind):
		match kind:
			"box": _meshes[kind] = BoxMesh.new()
			"face": _meshes[kind] = QuadMesh.new()
			"tyre":
				var wheel := TorusMesh.new()
				wheel.outer_radius = .5
				wheel.inner_radius = .43
				wheel.rings = 20
				wheel.ring_segments = 6
				_meshes[kind] = wheel
			"ball":
				var sphere := SphereMesh.new()
				sphere.radial_segments = 10
				sphere.rings = 6
				_meshes[kind] = sphere
			"post":
				var cylinder := CylinderMesh.new()
				cylinder.radial_segments = 10
				cylinder.rings = 0
				cylinder.height = 1.0
				_meshes[kind] = cylinder
			"frond": _meshes[kind] = _palm_frond()
			"flag": _meshes[kind] = _triangle(Vector3(-.5,0,0),Vector3(.50,0,0),Vector3(0,-1,.126))
			"umbrella": _meshes[kind] = _triangle(Vector3.ZERO,Vector3(0,-.28,1),Vector3(.50,-.28,.8660254))
	return _meshes[kind]

func finish() -> void:
	assert(_frames.is_empty(), "Unbalanced construction frame")
	for key: String in _batches:
		var batch: Array = _batches[key]
		var mat: String = batch[1]
		var custom := mat in ["sign", "lit_sign", "window", "mural"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh(batch[0])
		mm.use_colors = not custom
		mm.use_custom_data = custom
		mm.instance_count = batch[3].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, batch[3][i])
			if custom:
				mm.set_instance_custom_data(i, Color(float(batch[5][i]),0,0,0))
			else:
				mm.set_instance_color(i, batch[4][i])
		var group := MultiMeshInstance3D.new()
		group.name = key
		group.multimesh = mm
		group.material_override = materials[mat]
		group.visibility_range_end = batch[2]
		if mat in ["shade", "glow", "sign", "lit_sign", "window", "mural", "paint"]:
			group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif mat in ["palm", "shrub"]:
			group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		root.add_child(group)
	_batches.clear()
	_shape_cache.clear()
	_bodies.clear()

func _palm_frond() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var t := float(i)/8.0
		for j in 3:
			var edge := float(j)-1.0
			tool.set_uv(Vector2(.5 + .5 * edge, 1.0 - t))
			tool.add_vertex(Vector3(.25*edge + .045*t*t, .63*t-.91*t*t-.064*abs(edge), t))
		if i > 0:
			for j in 2:
				var a := (i-1)*3+j
				for k: int in [a,a+1,a+3,a+1,a+4,a+3]:
					tool.add_index(k)
	tool.generate_normals()
	return tool.commit()

func palm(p: Vector3, height: float, scale := 1.0) -> void:
	var bend := Vector3(rng.randf_range(-.85,.85),0,rng.randf_range(-.85,.85))
	var trunk := Color("947659") * rng.randf_range(.78,1.10)
	var prev := p
	for i in range(1,7):
		var t := float(i)/6.0
		var point := p + Vector3.UP*height*t + bend*t*t
		rod(prev-Vector3.UP*.055,point,.50*scale*(1.14-.33*t),trunk,"trunk")
		prev = point
	round_post(p+Vector3.UP*.18,.68*scale,.40,trunk,"trunk")
	collider(p+Vector3.UP*1.5,Vector3(.48*scale,3,.48*scale))
	shade(p,2.4,2.4,.59)
	ball(prev-Vector3.UP*.20,Vector3(.87,1.22,.87)*scale,Color("63432a"),"trunk")
	for i in 23:
		var t := float(i)/22
		var length := scale * (3.45 - 1.6*absf(t-.42)) * rng.randf_range(.88,1.14)
		var turn := Basis(Vector3.UP,i*2.40)*Basis(Vector3.RIGHT,.88-t*2.0+rng.randf_range(-.11,.11))
		turn *= Basis(Vector3.BACK,rng.randf_range(-.46,.46))
		var tint := Color("b4854d") if i<4 else Color("afcf8b").lerp(Color("fcffe1"),t)
		_add("frond","palm",prev,Vector3.ONE*length,tint,turn,0)
	for i in 9:
		var d := Basis(Vector3.UP, i*2.4).z*.44*scale
		rod(prev+d*.5,prev+d*1.54-Vector3.UP*.69,.113,Color("896334"),"timber",82)

func shrub(p: Vector3, size: float, tint := Color("adc689")) -> void:
	for i in 4:
		var turn := Basis(Vector3.UP, i*1.63)*Basis(Vector3.RIGHT,.44)
		_add("face", "shrub", p + turn.y*size*.46, Vector3(size*1.22,size,1), tint, turn, 112)

func _triangle(a: Vector3, b: Vector3, c: Vector3) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in [a,b,c,c,b,a]:
		tool.add_vertex(p)
	tool.generate_normals()
	return tool.commit()
