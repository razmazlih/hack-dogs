extends Node3D
## Distance-based stems occupy the scene, while music and interface clicks stay wide.
const BEDS := ["waves","crowd","score","escape","siren","rotor","motor","rain"]
const FOLEY := ["sole0","sole1","sole2","sole3","gravel","plank","splash","power","alert","scan","blip","toggle","link","ring","unlatch","latch"]
var _tracks := {}
var _effects := {}
var _party := {}
var _singer: AudioStreamPlayer3D
var _master := 1.
var _music := 1.
var _step := 0
var _last_ring := -1000
var _silent := false
var _closing := false
var _rain := false

func build(at: Vector3, options: Dictionary) -> void:
    # A headless export verifier may use a null driver without a mixing thread.
    # Still load every resource to verify the pack and allow explicit audio QA.
    _silent = AudioServer.get_driver_name()=="Dummy" and not OS.get_cmdline_user_args().has("--exercise-audio")
    for label in BEDS:
        var stream := load("res://audio/"+label+".ogg") as AudioStreamOggVorbis
        stream.loop = true
        var track := AudioStreamPlayer.new()
        track.stream = stream
        track.volume_db = -65.
        add_child(track)
        if not _silent: track.play()
        _tracks[label] = track
    for label in FOLEY:
        var player := AudioStreamPlayer.new()
        player.stream = load("res://audio/"+label+".ogg")
        player.max_polyphony = 3
        add_child(player)
        _effects[label] = player
    _singer = _spatial("singer", at, true)
    _singer.unit_size = 5.9
    _singer.max_distance = 27.
    levels(options)

func place_singer(at: Vector3) -> void:
    _singer.global_position = at

func levels(options: Dictionary) -> void:
    _rain = options.rain
    _master = clampf(options.volume,0.,1.)
    _music = clampf(options.music,0.,1.)
    AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.00001,_master)))
    AudioServer.set_bus_mute(0,_master<.01)

func _spatial(label: String, at: Vector3, loop: bool) -> AudioStreamPlayer3D:
    var voice := AudioStreamPlayer3D.new()
    voice.stream = load("res://audio/"+label+".ogg")
    if loop:
        voice.stream.loop = true
    voice.volume_db = -10.
    voice.unit_size = 5.
    voice.max_distance = 37.
    voice.max_db = -6.
    voice.position = at
    add_child(voice)
    if not loop:
        voice.finished.connect(voice.queue_free)
    if not _silent:
        voice.play()
    elif not loop:
        voice.queue_free()
    return voice

func harbour_boom(at: Vector3, rate: float) -> void:
    if _silent or _closing: return
    var echo := _spatial("harbour_show",at,false)
    echo.unit_size=92.
    echo.max_distance=416.
    echo.volume_db=-6.
    echo.pitch_scale=rate

func cue(label: String, volume := -10., pitch := 1.) -> void:
    if _closing: return
    var player: AudioStreamPlayer = _effects[label]
    player.volume_db = volume
    player.pitch_scale = pitch
    if not _silent: player.play()

func step(running: bool, surface: String = "") -> void:
    _step = (_step + 1) % 4
    var db := -17. if running else -21.
    var gain := 0. if surface.is_empty() else (-7. if surface=="splash" else -11.)
    cue("sole"+str(_step),db+gain,randf_range(.92,1.09))
    if not surface.is_empty():
        cue(surface,db+1.,randf_range(.88,1.14))

func device(id: String, kind: String, mode: int, at: Vector3) -> void:
    if _closing: return
    if kind == "speaker":
        if _party.has(id):
            _party[id].queue_free()
            _party.erase(id)
        if mode==1:
            _party[id] = _spatial("party",at,true)
        if mode==2:
            _spatial("alert",at,false)
    if kind=="person" and mode==1:
        if Time.get_ticks_msec()-_last_ring>160:
            _last_ring = Time.get_ticks_msec()
            _spatial("ring",at,false)

func _fade(label: String, db: float, weight: float) -> void:
    var track: AudioStreamPlayer = _tracks[label]
    track.volume_db = lerpf(track.volume_db,db,weight)

func mix_frame(dt: float, listener: Vector3, city_silent: bool, singing: bool, chase: bool,
        patrol_distance: float, driving: bool, vehicle_speed: float, drone: bool, quiet: bool) -> void:
    var factor := 1.-exp(-dt*3.5)
    var score_db := linear_to_db(maxf(.0001,_music))
    var near_singer := singing and listener.distance_to(_singer.position)<18.
    var coastal := clampf((-listener.x-18.)/97.,0.,1.)
    var party_near := false
    for party in _party.values():
        party.volume_db = -72. if city_silent else score_db-10.
        if listener.distance_to(party.position)<28. and not city_silent:
            party_near = true
    _singer.volume_db = (-7. + score_db) if singing and not party_near else -72.
    _fade("score",(-63. if chase or party_near or near_singer else (-22. if quiet else -12.))+score_db,factor)
    _fade("escape",(-9.+score_db if chase else -69.),factor)
    _fade("waves",lerpf(-37.,-15.,coastal),factor)
    _fade("rain",(-28. if quiet else -18.) if _rain else -72.,factor)
    _fade("crowd",-30. if city_silent else -22.,factor)
    _fade("siren",(-20.-minf(40.,patrol_distance*.63)) if chase else -69.,factor)
    _fade("rotor",-22. if drone else -70.,factor)
    _fade("motor",-19.+minf(6.,vehicle_speed*.3) if driving else -70.,factor)
    _tracks.motor.pitch_scale = .73+minf(1.75,vehicle_speed*.058)

func silence() -> void:
    _closing=true
    for channel in get_children():
        if channel is AudioStreamPlayer or channel is AudioStreamPlayer3D:
            channel.stop()

func drain() -> void:
    # A fixed-timestep simulation can advance 0.1 s in a few milliseconds.
    # The actual audio driver still mixes in wall time. Keep the tree alive
    # until it can retire its current buffers, even in a fast headless run.
    if _silent: return
    var end := Time.get_ticks_msec()+clampi(ceili(AudioServer.get_output_latency()*1500.),150,400)
    while Time.get_ticks_msec()<end:
        if DisplayServer.get_name()=="headless": OS.delay_msec(4)
        await get_tree().process_frame
    # Retain the resources while the driver is finishing its previous mix.
    for channel in get_children():
        if channel is AudioStreamPlayer or channel is AudioStreamPlayer3D:
            channel.stream = null
