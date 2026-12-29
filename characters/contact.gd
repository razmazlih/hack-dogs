## Single ground plane per actor. Track heel strike and toe-off in the rig's
## local frame, leaving just the diffuse body shadow at a distance.
extends MeshInstance3D

const HEEL := Vector3(0., -.087, .034)
const BALL := Vector3(0., -.035, -.018)
const NEAR := 18. * 18.
const FAR := 28. * 28.

var _rig: Skeleton3D
var _left_ankle: int
var _left_toe: int
var _right_ankle: int
var _right_toe: int
var _detailed := false


func _init(actor: Node3D) -> void:
    name = "GroundContact"
    mesh = preload("res://characters/contact.tres")
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _rig = actor.find_child("Skeleton3D", true, false) as Skeleton3D
    if not _rig:
        return # The lightweight crowd stand-ins have no bones.
    _left_ankle = _rig.find_bone("FootL")
    _left_toe = _rig.find_bone("ToeL")
    _right_ankle = _rig.find_bone("FootR")
    _right_toe = _rig.find_bone("ToeR")
    scale = _rig.get_parent_node_3d().scale
    follow(.0)


func follow(distance_squared: float) -> void:
    if not _rig:
        return
    if distance_squared >= FAR:
        if _detailed:
            set_instance_shader_parameter(&"lift", Vector4.ONE)
            _detailed = false
        return
    _detailed = true
    var heel_l := _rig.get_bone_global_pose(_left_ankle) * HEEL
    var ball_l := _rig.get_bone_global_pose(_left_toe) * BALL
    var heel_r := _rig.get_bone_global_pose(_right_ankle) * HEEL
    var ball_r := _rig.get_bone_global_pose(_right_toe) * BALL
    var height := Vector4(heel_l.y, ball_l.y, heel_r.y, ball_r.y)
    var fade := smoothstep(NEAR, FAR, distance_squared)
    set_instance_shader_parameter(&"left_sole", Vector4(heel_l.x, heel_l.z, ball_l.x, ball_l.z))
    set_instance_shader_parameter(&"right_sole", Vector4(heel_r.x, heel_r.z, ball_r.x, ball_r.z))
    set_instance_shader_parameter(&"lift", height + Vector4.ONE * (.18 * fade))
