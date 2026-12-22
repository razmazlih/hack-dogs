extends SceneTree
## Six cars compete for the three available pairs of real spotlights.
var errors := 0
var fleet:=preload("res://vehicles/traffic.gd").new()

func _init() -> void:
	main.call_deferred()

func check(condition: bool) -> void:
	if not condition:
		errors += 1
		push_error("Incorrect paired light or wash state: "+str(get_stack()))

func verify(id:String, target:Vector3, pairs:int, reflections:int, brake:bool=false) -> void:
	fleet.tick(.016,target,id,Vector2.ZERO,.0,brake)
	var count:=0
	for car in fleet._cars.values():
		var art:RefCounted=car.art
		if art.headlamp.visible:
			check(art.passenger_lamp and art.passenger_lamp.visible)
			check(art.headlamp.position.x < -.35 and art.passenger_lamp.position.x > .35)
			count+=1
		else:
			check(not art.passenger_lamp or not art.passenger_lamp.visible)
	check(count==pairs)
	check(fleet._lighting.multimesh.visible_instance_count==reflections)
	if pairs>0 and id:
		check(fleet._cars[id].art.headlamp.visible)

func main() -> void:
	root.add_child(fleet)
	for i in 6:
		fleet._register_car(['coupe','hatch','suv','taxi'][i%4],i,null,0.,Vector3(i*4.,0,0),0.)
		if i!=3:
			fleet._cars['car_%02d'%i].mode=1
	await physics_frame
	var id:="car_05"
	verify(id,Vector3.ZERO,0,4)
	fleet.set_rain(true)
	verify(id,Vector3.ZERO,3,5)
	check(not fleet._cars['car_03'].art.beam_request)
	check(fleet._cars[id].art.tail_wash<.4)
	verify(id,Vector3.ZERO,3,5,true)
	check(fleet._cars[id].art.tail_wash>.9)
	verify('',Vector3(100,0,0),0,0)
	fleet.set_rain(false)
	verify('',Vector3.ZERO,0,5)
	fleet.set_night(true)
	verify('car_03',Vector3.ZERO,3,6)
	fleet.set_night(false)
	fleet.set_blackout(true)
	verify(id,Vector3.ZERO,3,5)
	fleet.set_blackout(false)
	verify(id,Vector3.ZERO,0,4)
	fleet.silence()
	fleet.queue_free()
	await process_frame
	print("LIGHTS  |  rain · braking · priority · lighting budget  |  errors = ", errors)
	quit(1 if errors else 0)
