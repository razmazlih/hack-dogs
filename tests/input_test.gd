extends SceneTree

const Rig = preload("res://controls/input_rig.gd")
var failures := 0

func _init() -> void:
    run.call_deferred()

func check(value: bool, label: String) -> void:
    if not value:
        push_error(label)
        failures += 1

func run() -> void:
    var scale := preload("res://app/render_scale.gd").new()
    check(scale.use_limits(500000,1000000),"MetalFX fixed point")
    check(is_equal_approx(scale.scale_for(Vector2i(3456,2234),false),1200./2234.),"M3 Max performance")
    check(is_equal_approx(scale.scale_for(Vector2i(3024,1964),true),1600./1964.),"M3 Max quality")
    check(scale.scale_for(Vector2i(1600,900),false)==1.,"No oversampling small windows")
    check(scale.scale_for(Vector2i(5120,2880),false)==.5,"Metal lower bound")
    check(scale.scale_for(Vector2i(3456,2234),true,true)==1.,"Native full resolution")
    check(not scale.use_limits(0,0),"Unsupported temporal upscaler")
    var rig := Rig.new()
    rig.build({"quality":false,"native":true})
    check(not rig.options.native,"Sanitize incompatible saved quality")
    rig.build({"quality":true})
    check(not rig.options.native and not rig.options.metrics,"Existing save defaults")
    check(Rig.family_from_name("DualSense Wireless Controller",0)=="sony","PS5")
    check(Rig.family_from_name("PS4 Controller",0)=="sony","DS4")
    check(Rig.family_from_name("Wireless Controller",0x054c)=="sony","Sony VID")
    check(Rig.family_from_name("Xbox Wireless Controller",0)=="xbox","Xbox")
    for family in ["xbox","sony"]:
        rig.family = family
        for key in Rig.BINDINGS:
            var button := InputEventJoypadButton.new()
            button.device = 0
            button.button_index = Rig.BINDINGS[key][1]
            button.pressed = true
            check(button.is_action_pressed("r_"+key), "Mapping "+key)
            check(rig.glyph(key)!="", "Glyph "+key)
        check(rig.glyph("link")==("X" if family=="xbox" else "□"),"Face glyph")
        check(rig.glyph("scan")==("LB" if family=="xbox" else "L1"),"Scan glyph")
    var switch := InputEventJoypadButton.new()
    switch.button_index = JOY_BUTTON_A
    switch.pressed = true
    check(rig.bind("hack",switch),"Rebind")
    check(switch.is_action_pressed("r_hack") and not switch.is_action_pressed("r_jump"),"No overlap")
    rig.reset_bindings()
    check(switch.is_action_pressed("r_jump"),"Reset")
    var axis := InputEventJoypadMotion.new()
    axis.axis = JOY_AXIS_LEFT_Y
    axis.axis_value = -.12
    Input.parse_input_event(axis.duplicate())
    await process_frame
    check(rig.motion()==Vector2.ZERO,"Dead zone")
    axis.axis_value = -1
    Input.parse_input_event(axis.duplicate())
    await process_frame
    check(rig.motion().y > .8,"Forward stick")
    rig.release()
    check(rig.motion()==Vector2.ZERO,"Neutral after release")
    print("CONTROLS  |  2 layouts · remap · analog stick · disconnect  |  errors = ",failures)
    quit(1 if failures else 0)
