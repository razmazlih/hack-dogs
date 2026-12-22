extends Node3D
## A converted garage. The wall screen and its camera share the actual
## World3D, but the feed can never see the display that samples it.
const Door := "shutter_-496_763"
const First := "camera_-840_215"
const WALL := Vector3(-46.65,1.754,90.42)
const RADIUS := 26.
const PANEL_MASK := 1 << 9
const ART = preload("res://ui/control_room.gd")
const SHADER = preload("res://world/monitor.gdshader")
var game
var channels: Array[String] = []
var selected := 0
var _panel: MeshInstance3D
var _material: ShaderMaterial
var _monitor: SubViewport
var _overlay: ART
var _camera: Camera3D
var _next := 0.
var _sky := -1
var _paused := true
var _active := false
var _signal := .0

func setup(g) -> void:
    game=g
    game.grid.devices[Door].name="חדר הבקרה של אורן"
    channels.append(First)
    for id in game.grid.by_kind.camera:
        if id!=First: channels.append(id)
    if DisplayServer.get_name()=="headless": return
    _panel=MeshInstance3D.new()
    _panel.name="VideoWall"
    var surface:=QuadMesh.new()
    surface.size=Vector2(4.875,2.742)
    _panel.mesh=surface
    _panel.layers=PANEL_MASK
    _panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _material=ShaderMaterial.new()
    _material.shader=SHADER
    _panel.material_override=_material
    _panel.position=WALL
    _panel.rotation.y=PI
    add_child(_panel)

func can_use() -> bool:
    if game.mode!="foot" or game.commands.scanning or game.commands.wheel_open: return false
    var p: Vector3 = game.player.global_position
    if absf(p.x-WALL.x)>3.47 or p.z<81.9 or p.z>90.28 or p.y>2.6: return false
    var toward: Vector3 = WALL-game.camera.global_position
    return toward.normalized().dot(-game.camera.global_basis.z)>.53

func id() -> String:
    return channels[selected]

func offline() -> bool:
    return game.grid.blackout or game.grid.modes[id()]==3

func at_sea() -> bool:
    return id()==game.deck.ID

func command_hint() -> String:
    if offline(): return "חידוש שידור"
    return "סיבוב המצלמה" if at_sea() else "מסיבה באזור"

func pose() -> Transform3D:
    if at_sea(): return game.deck.view()
    var mount: Node3D=game.grid.devices[id()].node
    var axis := mount.global_basis.orthonormalized()
    if id()==First and game.grid.modes[First]==0:
        # The market camera covers the singer and the main aisle.
        axis=Basis.looking_at(Vector3(-89.08,1.36,15.1)-mount.global_position,Vector3.UP)
    return Transform3D(axis,mount.global_position-axis.z*.45)

func beacon() -> Vector3:
    var eye:=pose()
    var d:=clampf((eye.origin.y-1.34)/maxf(.08,eye.basis.z.y),5.,18.)
    return eye.origin-eye.basis.z*d

func visit() -> void:
    # A driven car can be parked in this room. Pick a free landing spot.
    var point:=Vector3.ZERO
    for candidate: Vector3 in [Vector3(-46.65,0,85.67),Vector3(-48.9,0,85.14),
            Vector3(-44.26,0,85.4),Vector3(-46.65,0,81.9),Vector3(-46.65,0,78.8)]:
        if game.player._free(candidate):
            point=candidate
            break
    if point==Vector3.ZERO:
        game.grid.target=Door
        game.focus_pin()
        return
    if game.remote_id!="": game.release_control()
    game.commands.neutral()
    game.player.safe_start(point)
    game.player.actor.rotation.y=PI
    game.camera.reset()
    game.camera.yaw=PI
    game.camera.pitch=.015
    game.camera.follow(0.,game.player,false,false)
    if game.grid.modes[Door]!=1: game.grid.activate(Door,1,false)
    game.notify("חדר הבקרה  ·  חיצים להחלפת מצלמה")
    game.mark_dirty()
    _next=0.

func receive(e: InputEvent) -> bool:
    if not can_use(): return false
    if e.is_action_pressed("r_previous") or e.is_action_pressed("r_next"):
        selected=posmod(selected+(1 if e.is_action_pressed("r_next") else -1),channels.size())
        _next=0.
        game.sound.cue("blip",-17.,1.1)
    elif e.is_action_pressed("r_use"):
        var direction:=pose().basis.get_euler()
        if offline():
            restore_feed()
            direction=pose().basis.get_euler()
        game.take_control(id(),false)
        if not at_sea():
            game.camera.yaw=direction.y
            game.camera.pitch=direction.x
    elif e.is_action_pressed("r_hack"):
        if offline():
            restore_feed()
        elif at_sea():
            game.grid.activate(id(),(int(game.grid.modes[id()])+1)%3)
            game.sound.cue("toggle")
        else:
            game.grid.street_party(beacon(),RADIUS)
            game.controls.vibrate(.26,.11)
            game.sound.cue("link")
            _signal=1.
        _next=0.
    else:
        return false
    return true

func restore_feed() -> void:
    if game.grid.blackout: game.grid.toggle_power()
    if game.grid.modes[id()]==3: game.grid.activate(id(),0,false)

func _allocate() -> void:
    _monitor=SubViewport.new()
    _monitor.name="OrenSecurity"
    _monitor.gui_disable_input=true
    _monitor.render_target_update_mode=SubViewport.UPDATE_DISABLED
    _monitor.positional_shadow_atlas_size=0
    _monitor.mesh_lod_threshold=3.2
    _monitor.size=Vector2i(960,540)
    add_child(_monitor)
    _camera=Camera3D.new()
    _camera.cull_mask=1
    _camera.attributes=CameraAttributesPractical.new()
    _camera.fov=51.
    _camera.near=.078
    _camera.far=159.
    _monitor.add_child(_camera)
    _camera.make_current()
    _overlay=ART.new()
    _monitor.add_child(_overlay)
    _overlay.setup(game)
    _material.set_shader_parameter("image",_monitor.get_texture())

func _adjust_exposure() -> void:
    var weather: int = int(game.coast.night)*2+int(game.coast.raining)
    if weather==_sky: return
    _sky=weather
    var env:=get_world_3d().environment.duplicate(false) as Environment
    env.ssr_enabled=false
    env.ssao_enabled=false
    env.ssil_enabled=false
    env.glow_enabled=false
    env.volumetric_fog_enabled=false
    _camera.environment=env

func tick(dt: float, eye: Camera3D, frozen: bool) -> void:
    if not _panel: return
    var delta:=WALL-eye.global_position
    var visible_room:=delta.z>0 and delta.length_squared()<27.*27. and absf(delta.x)<13.6
    if not visible_room or eye.is_position_behind(WALL):
        if _active:
            _monitor.render_target_update_mode=SubViewport.UPDATE_DISABLED
            _active=false
        return
    if not _monitor: _allocate()
    if _active and frozen and _paused: return
    _paused=frozen
    _next-=dt
    _signal=maxf(.0,_signal-dt)
    if _active and _next>0.: return
    _active=true
    _next=1./(14. if game.controls.options.quality else 8.)
    _adjust_exposure()
    _camera.far=650. if at_sea() else 159.
    _camera.fov=57. if at_sea() else 51.
    if at_sea() and not offline(): game.deck.prepare_feed()
    _camera.global_transform=pose()
    _overlay.queue_redraw()
    _material.set_shader_parameter("online",true)
    _monitor.render_target_update_mode=SubViewport.UPDATE_ONCE

func close() -> void:
    if _material: _material.set_shader_parameter("image",null)
    if _monitor: _monitor.render_target_update_mode=SubViewport.UPDATE_DISABLED

func _exit_tree() -> void:
    close()
