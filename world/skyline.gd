extends RefCounted
## Three non-playable urban strips beyond the last streets. Whole tower
## volumes share one box mesh. The window grid is resolved by the shader.
enum Finish { APARTMENT, OFFICE, HOTEL, STRUCTURE, BEACON, CROWN }
const PALETTE := [Color("c1ad96"), Color("aeb9be"), Color("b59279"),
	Color("d7cdbd"), Color("b9b9ac"), Color("92a09e")]
const FRAME := Color("546373")
const TRIM := Color("d6d5c9")
const PITCH := 3.37
var material := ShaderMaterial.new()
var _random := RandomNumberGenerator.new()
var _frame := Transform3D.IDENTITY
var _poses: Array[Transform3D] = []
var _colours := PackedColorArray()
var _data := PackedColorArray()

func build(city: Node3D) -> void:
	_random.seed = 332047
	material.shader = preload("res://world/skyline.gdshader")
	var box := BoxMesh.new()
	for side in [-1,0,1]:
		for row in 4:
			# Wider spacing behind the first row creates a broken silhouette
			# without putting the inland towers out on the bay.
			var slots := 12 if side==0 else 11
			for slot in slots:
				if row>0 and _random.randf()<.154: continue
				var along := slot*29.+_random.randf_range(-2.4,2.4)
				var deep := 193.+row*32.+_random.randf_range(-2.5,2.5)
				var p := Vector3(along-93.,0.,deep*side)
				if side==0: p = Vector3(deep,0.,along-158.)
				var height := _random.randi_range(5+row,11+row*4)
				if row>=2 and slot%4==2: height+=_random.randi_range(6,14)
				var style := Finish.APARTMENT
				if height>16 or _random.randf()<.215: style = Finish.OFFICE
				elif slot%3==1: style = Finish.HOTEL
				_frame = Transform3D(Basis(Vector3.UP,_random.randf_range(-.17,.17)),p)
				_tower(style,height)
		_batch(city,box,side)

func _part(p: Vector3, size: Vector3, color: Color, kind := Finish.STRUCTURE) -> void:
	_poses.append(_frame*Transform3D(Basis.IDENTITY.scaled(size),p))
	_colours.append(color)
	_data.append(Color(float(kind),_random.randf()*97.,0.,0.))

func _tower(kind: Finish, storeys: int) -> void:
	var width := _random.randf_range(16.,22.)
	var depth := _random.randf_range(13.,20.)
	var wall: Color = PALETTE[_random.randi()%PALETTE.size()]
	var height := storeys*PITCH
	var tower := kind==Finish.OFFICE
	var crown := height>60. and tower
	var inset := _random.randi_range(2,5)*PITCH if crown else 0.
	var lower := height-inset
	_part(Vector3.UP*lower*.5,Vector3(width,lower,depth),wall,kind)
	if crown:
		_part(Vector3(1.48,height-inset*.5,0.),Vector3(width-3.,inset,depth-2.),wall,kind)
		_part(Vector3(-width*.5+.85,height*.5+1.,0.),Vector3(2.1,height+2.,depth+.19),FRAME)
		_part(Vector3(1.48,height+.26,0.),Vector3(width-2.9,.52,depth-1.9),TRIM,Finish.CROWN)
		if storeys%3==0:
			_part(Vector3(0.,lower+.055,0.),Vector3(width+.26,.27,depth+.26),TRIM)
	elif kind==Finish.HOTEL:
		# A ribbon of projecting balconies wrapped around every other floor.
		for i in range(1,storeys,2):
			_part(Vector3.UP*(i*PITCH),Vector3(width+1.14,.34,depth+1.14),TRIM)
	else:
		_part(Vector3.UP*(height+.195),Vector3(width+.4,.39,depth+.4),wall.lightened(.08))
	_part(Vector3(1.,height+1.4,0.),Vector3(width*.46,2.8,depth*.53),FRAME)
	if storeys<20:
		_part(Vector3(-width*.32,height+.82,depth*.23),Vector3(1.79,1.64,2.131),TRIM)
	elif _random.randf()>.19:
		var pole := _random.randf_range(4.,12.)
		_part(Vector3(2.,height+2.8+pole*.5,0.),Vector3(.26,pole,.26),FRAME)
		_part(Vector3(2.,height+2.8+pole,0.),Vector3.ONE*.417,TRIM,Finish.BEACON)

func _batch(city: Node3D, box: Mesh, side: int) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = box
	batch.instance_count = _poses.size()
	for i in _poses.size():
		batch.set_instance_transform(i,_poses[i])
		batch.set_instance_color(i,_colours[i])
		batch.set_instance_custom_data(i,_data[i])
	var node := MultiMeshInstance3D.new()
	node.name = ["NorthSkyline","EastSkyline","SouthSkyline"][side+1]
	node.multimesh = batch
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	city.add_child(node)
	_poses.clear()
	_colours.clear()
	_data.clear()
