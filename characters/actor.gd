## Visible character only. The parent owns navigation, collision and orientation.
extends Node3D

const Motion := preload("res://characters/motion.gd")
const FABRIC := preload("res://characters/fabric.tres")
const HERO := preload("res://art/people/courier.glb")
const CAST := [
    preload("res://art/people/market_00.glb"),
    preload("res://art/people/market_01.glb"),
    preload("res://art/people/market_02.glb"),
    preload("res://art/people/market_03.glb"),
    preload("res://art/people/market_04.glb"),
    preload("res://art/people/market_05.glb"),
    preload("res://art/people/market_06.glb"),
    preload("res://art/people/market_07.glb"),
    preload("res://art/people/market_08.glb"),
    preload("res://art/people/market_09.glb"),
    preload("res://art/people/market_10.glb"),
    preload("res://art/people/market_11.glb"),
    preload("res://art/people/market_12.glb"),
    preload("res://art/people/market_13.glb"),
    preload("res://art/people/market_14.glb"),
    preload("res://art/people/market_15.glb"),
    preload("res://art/people/market_16.glb"),
    preload("res://art/people/market_17.glb"),
    preload("res://art/people/market_18.glb"),
    preload("res://art/people/market_19.glb"),
    preload("res://art/people/market_20.glb"),
    preload("res://art/people/market_21.glb"),
    preload("res://art/people/market_22.glb"),
    preload("res://art/people/market_23.glb"),
    preload("res://art/people/market_24.glb"),
    preload("res://art/people/market_25.glb"),
    preload("res://art/people/market_26.glb"),
    preload("res://art/people/market_27.glb"),
    preload("res://art/people/market_28.glb"),
    preload("res://art/people/market_29.glb"),
    preload("res://art/people/market_30.glb"),
    preload("res://art/people/market_31.glb"),
    preload("res://art/people/market_32.glb"),
    preload("res://art/people/market_33.glb"),
    preload("res://art/people/market_34.glb"),
    preload("res://art/people/market_35.glb"),
    preload("res://art/people/market_36.glb"),
    preload("res://art/people/market_37.glb"),
    preload("res://art/people/market_38.glb"),
    preload("res://art/people/market_39.glb"),
    preload("res://art/people/market_40.glb"),
    preload("res://art/people/market_41.glb"),
]

signal foot_planted(ankle: Transform3D, right: bool)
var _model: Node3D
var _courier := false
var _motion: Motion
var _size := 1.0


func setup(variant: int) -> void:
    if is_instance_valid(_model):
        _model.queue_free()
    var hero := variant < 0
    _courier = hero
    var scene: PackedScene = HERO if hero else CAST[variant % CAST.size()]
    _model = scene.instantiate()
    add_child(_model)
    _size = 1.0 if hero else (.931 if variant % 2 == 0 else .978) + sin(variant * 1.714) * .032
    _model.scale = Vector3.ONE * _size
    var rig: Skeleton3D = _model.get_node("Skeleton3D")
    var surface: MeshInstance3D = rig.get_node("Silhouette")
    surface.material_override = FABRIC
    surface.layers |= 2 # Local bounce light for the cast, alongside standard world lighting.
    _motion = Motion.new(rig, variant)
    animate(0.0, 0.0, "ground", false)


## A stable eye-height target for other characters. Ignore the bob of a stride.
func eye_position() -> Vector3:
    return to_global(Motion.EYES * _size)


## Optional, before each animate(). Omit to release the glance smoothly.
func gaze(world_point: Vector3, weight := 1.0) -> void:
    _motion.gaze(world_point, weight)


## Request shelter for this update only. The crowd supplies outdoor exposure.
func umbrella(enabled: bool) -> void:
    _motion.umbrella(enabled)


## All ledge points are in actor space. +Z is the outward wall normal.
func mantle(t: float, start: Vector3, edge: Vector3, landing: Vector3,
        normal: Vector3, grip_offset: Vector3) -> void:
    _motion.mantle(t, start / _size, edge / _size, landing / _size, normal, grip_offset / _size)


func animate(delta: float, speed: float, state: String, phone: bool) -> void:
    _motion.animate(delta, speed / _size, state, phone)
    if _courier and _motion.foot_index>=0 and speed>.62 and is_inside_tree():
        foot_planted.emit(_motion.shoe_pose(),_motion.foot_index==Motion.RIGHT_LEG+2)


## Optional input before animate(). In the actor's frame, +x is right, +y forward.
## Positive yaw speed turns left, in radians per second.
func travel(local_dir: Vector2, yaw_speed: float) -> void:
    _motion.travel(local_dir, yaw_speed)


func drive(delta: float, wheel_angle: float) -> void:
    _motion.steering_angle = wheel_angle
    _motion.animate(delta, 0.0, "drive", false)
