extends SceneTree
## Run with godot --headless --fixed-fps 60 --script res://vehicles/tests/boarding_test.gd.
## Replace --headless with --disable-render-loop to test Forward+ light pairing too.
const Traffic = preload("res://vehicles/traffic.gd")
var fleet := Traffic.new()
var errors := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _move_light(lamp: OmniLight3D, point: Vector3) -> void:
	lamp.global_position = point
	lamp.force_update_transform()
	# Flush the spatial index even with automatic drawing disabled. Freeing the
	# passing light below must not report a stale pairing with the closed shell.
	RenderingServer.instances_cull_aabb(AABB(point, Vector3.ONE), lamp.get_world_3d().scenario)


func _check_lamps(scene: Traffic.Boarding) -> void:
	var art := scene._art
	for lit in [true, false]:
		art.lights(.1, lit, lit, lit, lit, true)
		for panel: MeshInstance3D in [scene._open, scene._leaf]:
			for slot in ["beam", "tail", "indicator_l", "indicator_r", "reverse"]:
				var index := (panel.mesh as ArrayMesh).surface_find_by_name(slot)
				if index < 0: continue
				_check(panel.get_surface_override_material(index) ==
						art.shell.get_surface_override_material(art._slots[slot]),
						"Boarding panel must follow " + slot)
		if RenderingServer.get_rendering_device():
			_check(scene._open.get_instance_shader_parameter("beam_level") == float(lit),
					"Visible projector must follow the headlights")


func _run() -> void:
	root.add_child(fleet)
	var models := ["coupe", "hatch", "suv", "taxi"]
	for i in models.size():
		fleet._register_car(models[i],i,null,0.,Vector3(i*11,0,0),i*1.17)
	await physics_frame
	for id in fleet._cars:
		var car := fleet._cars[id]
		var initial := car.global_transform
		var spot := fleet.boarding_spot(id)
		var yaw := car.global_rotation.y
		fleet.set_occupied(id)
		var seat := fleet._hero.transform
		car.speed = 2.
		_check(not fleet.begin_boarding(id,true,spot,yaw), "Moving vehicle must switch instantly")
		car.speed = 0.
		var wall := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3.ONE*.21
		collider.shape = shape
		wall.add_child(collider)
		root.add_child(wall)
		wall.global_position = car.to_global(Vector3(-1.29,.86,-.45))
		await physics_frame
		_check(not fleet.begin_boarding(id,true,spot,yaw), "Obstacle in swing path")
		fleet.end_boarding()
		wall.queue_free()
		await physics_frame
		await physics_frame
		var shell := car.art.shell
		var normal_layers := shell.layers
		var lamp: OmniLight3D
		if RenderingServer.get_rendering_device():
			lamp = OmniLight3D.new()
			lamp.omni_range = 4.
			root.add_child(lamp)
		for entering in [true,false]:
			if lamp: _move_light(lamp, car.global_position + Vector3.UP)
			var ok := fleet.begin_boarding(id,entering,spot,yaw)
			_check(ok, "Begin transition in " + id)
			if not ok:
				continue
			var scene := fleet._boarding
			_check(shell.layers == 0 and shell.is_visible_in_tree() and scene._leaf.is_visible_in_tree(),
					"Only the closed body gives way to the animated door")
			if lamp: _move_light(lamp, car.global_position + Vector3.BACK * 15.)
			_check_lamps(scene)
			var rig := scene._rig
			for i in range(76):
				var phase := i/75.0
				fleet.pose_boarding(phase)
				_check(car.global_transform.is_equal_approx(initial),"Car remains stationary")
				_check((scene._leaf.transform * scene._hinge).distance_to(scene._hinge) < .0001,
						"Panel remains pinned to hinge")
				var position := phase if entering else 1.-phase
				if position > .40 and position < .60:
					_check(absf(scene._leaf.rotation.y)>.86,"Open door")
				if position >= .13 and position <= .18:
					var finger := rig._rig.global_transform * rig._rig.get_bone_global_pose(
							rig._index[rig.RIGHT_ARM + 3]).origin
					_check(finger.distance_to(scene._leaf.to_global(scene._outer)) < .05,
							"Right fingers reach the exterior latch")
				if position >= .60 and position <= .82:
					var finger := rig._rig.global_transform * rig._rig.get_bone_global_pose(
							rig._index[rig.LEFT_ARM + 3]).origin
					_check(finger.distance_to(scene._leaf.to_global(scene._inner)) < .077,
							"Left fingers follow the moving pull")
				if i != 0 and i != 75:
					continue
				_check(scene._leaf.transform.is_equal_approx(Transform3D.IDENTITY),"Closed door")
				if position < .5:
					for index in [rig.LEFT_LEG+2,rig.RIGHT_LEG+2]:
						var contact := rig._rig.global_transform*rig._rig.get_bone_global_pose(rig._index[index]).origin
						_check(absf(contact.y-.087)<.002,"Foot contacts floor")
				else:
					_check(fleet._hero.transform.is_equal_approx(seat),"Return to exact seat transform")
			fleet.end_boarding()
			fleet.end_boarding()
			_check(not fleet._boarding and shell.layers == normal_layers and shell.is_visible_in_tree(),
					"Restore the original shell, visibility and light layers")
			_check(not car.art.lamp_changed.has_connections(), "Release the temporary lamp surfaces")
		if lamp: lamp.free()
		fleet.begin_boarding(id,true,spot,yaw)
		fleet.pose_boarding(.56)
		fleet.set_occupied("")
		_check(not fleet._boarding and car.art.interior.visible,"Interruption restores normal interior")
		_check(not car.art.lamp_changed.has_connections(), "Interruption releases the lamp surfaces")
	fleet.silence()
	await process_frame
	print("Boarding test errors: ", errors)
	quit(1 if errors else 0)
