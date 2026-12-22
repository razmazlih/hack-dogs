extends Node3D
## Local coastal shower. Call tick with the active eye, including during story shots.
## All drops and impacts share a single draw. No per-frame ray casts or particle updates.
const SHOWER = preload("res://world/weather/shower.gdshader")
const FILM = preload("res://world/weather/film.gdshader")
const FIELD_SIZE := 8520
const PIXELS_PER_METRE := 4
const MAP_SIZE := 320 * PIXELS_PER_METRE
const CORNER := Vector2(-144,-160)

var _raining := false
var _clock := 0.0
var _in_cabin := false
var _roof_heights: Image
var _shower: ShaderMaterial
var _film: MeshInstance3D

func build() -> void:
	visible = _raining

func set_rain(on: bool) -> void:
	_raining = on
	visible = on

func tick(dt: float, eye: Vector3, cabin := false) -> void:
	if not _raining or DisplayServer.get_name()=="headless": return
	if not _shower: _prepare()
	if _in_cabin != cabin:
		_in_cabin = cabin
		_shower.set_shader_parameter("in_cabin",cabin)
	global_position = eye
	_film.position.y = .016-eye.y
	_film.visible = eye.y<18.0 and eye.x> -132.0
	_clock = fposmod(_clock+dt,100.0)
	_shower.set_shader_parameter("elapsed",_clock)

func sheltered(at: Vector3) -> bool:
	# Sample the same height field as the raindrops, including canvas awnings.
	if not _roof_heights: return false
	var xy := Vector2i(((Vector2(at.x,at.z)-CORNER)*PIXELS_PER_METRE).floor())
	if xy.x<0 or xy.y<0 or xy.x>=MAP_SIZE or xy.y>=MAP_SIZE: return false
	return _roof_heights.get_pixelv(xy).r > at.y + 1.86

func _prepare() -> void:
	_shower = ShaderMaterial.new()
	_shower.shader = SHOWER
	var roofs := _roof_map()
	preload("res://characters/fabric.tres").set_shader_parameter("roof_heights",roofs)
	_shower.set_shader_parameter("roofs",roofs)
	var drops := MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.use_custom_data = true
	drops.mesh = QuadMesh.new()
	drops.instance_count = FIELD_SIZE
	var rng := RandomNumberGenerator.new()
	rng.seed = 81231
	for i in FIELD_SIZE:
		drops.set_instance_transform(i,Transform3D.IDENTITY)
		drops.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	var field := MultiMeshInstance3D.new()
	field.name = "Sunshower"
	field.multimesh = drops
	field.material_override = _shower
	field.custom_aabb = AABB(Vector3(-14,-10,-14),Vector3(28,20,28))
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(field)
	# A thin, translucent film catches the real sky and lights in the lower paving.
	var water := ShaderMaterial.new()
	water.shader = FILM
	water.render_priority = -2
	water.set_shader_parameter("roofs",roofs)
	water.set_shader_parameter("grain",load("res://art/world/sand.webp"))
	water.set_shader_parameter("wetness",load("res://art/world/wear.webp"))
	var patch := PlaneMesh.new()
	patch.size = Vector2(48,48)
	_film = MeshInstance3D.new()
	_film.name = "WetPaving"
	_film.mesh = patch
	_film.material_override = water
	_film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_film.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(_film)

func _roof_map() -> ImageTexture:
	# Static horizontal roof colliders also cover workshops with open garage doors.
	# Bake only when first needed, from low to high, in quarter-metre cells.
	var surfaces: Array[AABB] = []
	for body in get_tree().root.find_children("Structure_*","StaticBody3D",true,false):
		for item in body.get_children():
			if not item is CollisionShape3D or not item.shape is BoxShape3D: continue
			var size: Vector3 = item.shape.size
			if size.x<1.0 or size.z<1.0 or size.y>.42: continue
			var box: AABB = item.global_transform * AABB(-size*.5,size)
			if box.end.y>2.4: surfaces.append(box)
	# The market's striped canvas awnings project beyond the solid stall roofs.
	for z in [21.3,14.9,8.5,1.95,-7.4,-124,-85,-42,85,116]:
		surfaces.append(AABB(Vector3(-84,2.89,z-2.81),Vector3(2.08,.13,5.62)))
	for z in [6.81,-8.3,-21.6,45.5,52]:
		surfaces.append(AABB(Vector3(-95.07,2.89,z-2.81),Vector3(2.08,.13,5.62)))
	surfaces.sort_custom(func(a: AABB, b: AABB) -> bool: return a.end.y < b.end.y)
	var image := Image.create(MAP_SIZE,MAP_SIZE,false,Image.FORMAT_RH)
	image.fill(Color.BLACK)
	for box in surfaces:
		var low := (Vector2(box.position.x,box.position.z)-CORNER)*PIXELS_PER_METRE
		var high := (Vector2(box.end.x,box.end.z)-CORNER)*PIXELS_PER_METRE
		var area := Rect2i(Vector2i(low.floor()),Vector2i(high.ceil()-low.floor()))
		image.fill_rect(area,Color(box.end.y,0,0))
	_roof_heights = image
	return ImageTexture.create_from_image(image)
