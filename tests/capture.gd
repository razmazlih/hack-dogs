extends SceneTree
## Reproducible in-engine stills for art review. Run as a Godot script with -- --qa.
var game
var folder := "user://"
var shots := "game,scan,home,map,profile"
var frames := 5
var select_frames := false
var history := 0
var native := false
func _init() -> void:
    var args := OS.get_cmdline_user_args()
    if not args.has("--qa"):
        push_error("Use --qa to isolate gameplay from normal saves.")
        quit(2)
        return
    select_frames=args.has("--selected")
    native=args.has("--native")
    for arg in args:
        if arg.begins_with("--out="): folder=arg.trim_prefix("--out=")
        if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
        if arg.begins_with("--settle="): frames=int(arg.trim_prefix("--settle="))
        if arg.begins_with("--history="): history=clampi(int(arg.trim_prefix("--history=")),0,32)
    run.call_deferred()

func run() -> void:
    DirAccess.make_dir_recursive_absolute(folder)
    game = load("res://app/remote.tscn").instantiate()
    root.add_child(game)
    if native:
        game.controls.options.quality=true
        game.controls.options.native=true
        game.apply_settings()
    for _i in frames: await process_frame
    print("Viewport ",root.get_visible_rect().size," initial aim ",game.scanner.aimed)
    for key in shots.split(","):
        if game.arrival.active(): game.arrival.stop()
        if game.photo.visible: game.photo.close()
        game.story_lens.stop()
        if game.phone.is_open(): game.phone.close()
        game.commands.cancel()
        if key.begins_with("finale"):
            var index := int(key.get_slice("_",1))
            var choice := int(key.get_slice("_",2))
            for clue in game.grid.clues[index]:
                game.grid.inspect(clue)
            game.grid.resolve(index,choice)
            game.replay(index)
            game.story_lens.tick(1.7)
        match key:
            "opening":
                game.arrival.start()
                for i in 27: await process_frame
            "crossing":
                game.release_control()
                game.player.stand(Vector3(-61.,.03,10.66))
                game.camera.yaw=.112
                game.camera.pitch=-.071
                game.player.actor.rotation.y=.112
                var lane=game.crowd.crossings.route(25)
                for i in 670:
                    if lane.entering and absf(game.grid.locate("person_25").z)<1.: break
                    await process_frame
            "surf":
                game.release_control()
                game.player.stand(Vector3(-114.85,-.43,8.04))
                game.camera.yaw=.49
                game.camera.pitch=-.27
                game.player.actor.rotation.y=game.camera.yaw
                for i in 16: await process_frame
                Input.action_press("r_north")
                for i in 28: await process_frame
                Input.action_release("r_north")
            "clean":
                game.hud.visible=false
            "interface":
                game.hud.visible=true
            "quality","performance":
                game.controls.options.quality = key=="quality"
                game.apply_settings()
            "scan":
                game.commands.scanning = true
                game.scanner.watch("person_00")
                game.refresh_aim()
            "profile": game.profile("person_00")
            "thread","answer":
                if key=="answer": game.grid.reply("person_00",1)
                game.phone.open("thread","person_00")
            "home","powers","pause","help","settings","mapping","cases": game.phone.open(key)
            "map": game.phone.open("categories")
            "case":
                for id in game.grid.clues[0]:
                    game.grid.inspect(id)
                game.phone.open("case",0)
            "wheel":
                game.commands.wheel_open=true
                game.commands.wheel_target="person_00"
            "chain":
                for k in ["lamp","billboard","speaker","drone"]:
                    game.grid.append_link(game.grid.nearest(k,game.player.position),1)
                game.phone.open("chain")
            "car":
                game.take_control("car_00",true)
            "spray":
                if not game.coast.raining: game.switch_rain()
                if game.mode!="drive": game.take_control("car_00",true)
                if game.camera.in_cabin: game.toggle_cabin()
                for i in 4: await process_frame
                Input.action_press("r_gas")
                for i in 52: await process_frame
                Input.action_release("r_gas")
            "cabin","cabin_left","exterior":
                if game.mode!="drive": game.take_control("car_00",true)
                if game.camera.in_cabin!=(key!="exterior"): game.toggle_cabin()
                if key=="cabin_left":
                    game.camera.turn(0.,Vector2(-.25,-.076))
            "drone":
                game.take_control("drone_00",false)
            "walk","avenue":
                game.release_control()
                game.player.stand(Vector3(-58,.03,7.1))
                game.camera.yaw=-1.44
                game.camera.pitch=-.12
                game.player.actor.rotation.y=game.camera.yaw
            "port":
                game.release_control()
                game.player.stand(Vector3(-105.9,.03,-21.1))
                game.camera.yaw=.899
                game.camera.pitch=-.065
                game.player.actor.rotation.y = game.camera.yaw
            "rocks":
                game.release_control()
                game.player.stand(Vector3(-109,.04,95.3))
                game.camera.yaw=2.1
                game.camera.pitch=-.07
                game.player.actor.rotation.y = game.camera.yaw
            "flock":
                game.release_control()
                game.player.stand(Vector3(-90.3,.03,14.53))
                game.camera.yaw=.05
                game.camera.pitch=-.26
                game.player.actor.rotation.y = game.camera.yaw
            "cat":
                game.release_control()
                game.player.stand(Vector3(-86.21,.03,18.26))
                game.camera.yaw=-.18
                game.camera.pitch=-.37
                game.player.actor.rotation.y = game.camera.yaw
            "juice","bakery","coffee","vinyl","fish","falafel":
                game.release_control()
                var shop: int = {"juice":30,"bakery":31,"vinyl":32,"fish":33,"falafel":34,"coffee":35}[key]
                var counter: Vector3 = game.crowd.devices[shop].node.global_position
                var east := counter.x>-90.
                game.player.stand(counter+Vector3(-3.29 if east else 3.29,.01,.3))
                game.camera.yaw=-1.421 if east else 1.75
                game.camera.pitch=-.1
                game.player.actor.rotation.y = game.camera.yaw
            "tracks","splashes":
                game.release_control()
                if game.coast.raining!=(key=="splashes"): game.switch_rain()
                var beach := key=="tracks"
                game.player.stand(Vector3(-111.4,.04,3.1) if beach else Vector3(-88.,.04,25.))
                game.camera.yaw=0.
                game.camera.pitch=-.66
                game.player.actor.rotation.y=game.camera.yaw
                for i in 25: await physics_frame
                Input.action_press("r_north")
                var marks: int = game.footfalls.planted
                for i in 110:
                    await physics_frame
                    if game.footfalls.planted-marks>=4: break
                Input.action_release("r_north")
                if beach:
                    game.camera.yaw = 2.79
                    game.camera.pitch = -.433
                print("Last foot strike ",game.footfalls.last_foot," on ",game.footfalls.last_sound)
            "gulls":
                game.photo.open()
                game.photo.guides=false
                var flock = game.coast._flock
                var gull: Transform3D = flock.multimesh.get_instance_transform(2)
                gull.origin-=gull.basis.z*1.01
                game.photo.eye.global_position = gull*Vector3(-1.94,.85,-3.52)
                game.photo.eye.look_at(gull.origin,Vector3.UP)
                game.photo.eye.fov = 29.
            "deck","deck_port","deck_starboard":
                game.coast._elapsed=5.8
                game.coast._ferry.tick(5.8)
                game.grid.activate(game.deck.ID,["deck","deck_port","deck_starboard"].find(key))
                game.take_control(game.deck.ID,false)
            "deck_map":
                game.phone.open("categories")
                game.grid.target=game.deck.ID
            "deck_hub":
                game.control_room.visit()
                game.control_room.selected=game.control_room.channels.find(game.deck.ID)
                game.grid.activate(game.deck.ID,0)
                for i in 6: await process_frame
            "ferry","ferry_up":
                game.release_control()
                game.coast._elapsed=5.05
                game.coast._ferry.tick(5.05)
                var at: Vector3 = game.coast._ferry.global_position
                game.photo.open()
                game.photo.eye.global_position = at+(Vector3(20.,10.1,-19.) if key=="ferry_up" else Vector3(49.,3.,17.))
                game.photo.eye.look_at(at+Vector3.UP*2.3,Vector3.UP)
                game.photo.eye.fov = 26. if key=="ferry_up" else 15.
            "sea":
                game.release_control()
                game.player.stand(Vector3(-102,.03,22.3))
                game.camera.yaw=1.68
                game.camera.pitch=-.11
                game.player.actor.rotation.y=game.camera.yaw
            "photo","shutter":
                game.photo.open()
                if key=="shutter":
                    game.photo.eye.fov=38.
                    game.photo.focus=3.
                    game.photo._aperture()
                    game.photo.shutter()
            "coast":
                game.release_control()
                game.player.stand(Vector3(-88,.03,18))
                game.camera.yaw=1.29
            "fire1","fire2","fire3","fire4","fire5","fire6":
                if not game.sky_show.active: game.toggle_show()
                var clock: float = {"fire1":.821,"fire2":1.92,"fire3":2.71,"fire4":5.39,"fire5":9.06,"fire6":12.62}[key]
                game.sky_show.elapsed=clock-.13
                game.sky_show.tick(0.,game.camera.global_position)
                print("Fireworks: ",game.player.position," count ",game.sky_show.multimesh.visible_instance_count)
            "garage","wall","den_signal","no_signal":
                game.control_room.visit()
                if key=="den_signal":
                    game.grid.street_party(game.control_room.beacon(),26.)
                if key=="no_signal":
                    game.grid.activate(game.control_room.id(),3)
                if key=="wall":
                    game.photo.open()
                    game.photo.guides=false
                    game.photo.eye.global_position=Vector3(-46.71,1.731,86.58)
                    game.photo.eye.look_at(game.control_room.WALL,Vector3.UP)
                    game.photo.eye.fov=45.3
            "lens_shop","dessert_shop","book_shop":
                game.release_control()
                game.photo.open()
                game.photo.guides=false
                var shop_x: float = {"lens_shop":-55.061,"dessert_shop":-48.709,"book_shop":-38.239}[key]
                game.photo.eye.global_position=Vector3(shop_x+.575,1.474,-8.26)
                game.photo.eye.look_at(Vector3(shop_x, .94 if key=="dessert_shop" else 1.222,-10.493), Vector3.UP)
                game.photo.eye.fov=40.7
            "windows":
                game.release_control()
                game.player.stand(Vector3(-54,.03,-1.3))
                game.camera.yaw=-.10
                game.camera.pitch=-.02
            "street":
                game.release_control()
                game.player.stand(Vector3(-68,.03,6))
                game.camera.yaw=-1.386
            "sharp":
                game.controls.options.metrics=true
                game.apply_settings()
            "noon":
                if not game.coast.noon: game.switch_noon()
            "main_street":
                game.release_control()
                game.player.stand(Vector3(-88,.03,24))
                game.camera.reset()
                game.camera.yaw=.105
                game.camera.pitch=-.097
                game.player.actor.rotation.y=game.camera.yaw
                game.camera.follow(0.,game.player,false,false)
            "night":
                game.switch_hour()
            "rain","shower": game.switch_rain()
            "umbrellas","canopy":
                game.release_control()
                if not game.coast.raining: game.switch_rain()
                game.player.stand(Vector3(-87.24,.027,22.44))
                game.camera.yaw=-.221
                game.camera.pitch=-.071
                game.player.actor.rotation.y=game.camera.yaw
                for i in 19: await process_frame
                if key=="canopy":
                    game.photo.open()
                    var loc: Vector3 = game.crowd.devices[29].node.global_position
                    game.photo.eye.global_position=loc+Vector3(1.68,1.46,2.81)
                    game.photo.eye.look_at(loc+Vector3.UP*1.34,Vector3.UP)
                    game.photo.eye.fov=39.
            "sunset":
                if game.coast.night: game.switch_hour()
                elif game.coast.noon: game.switch_noon()
            "evening":
                game.grid.batch("festival")
            "blackout":
                game.grid.toggle_power()
        game.toast_until = -2.
        var delay := 15 if key in ["scan","profile","answer","wheel"] else 4
        for _i in delay: await process_frame
        if key=="shutter":
            print("Saved ",game.photo.last_file)
            if game.photo.last_file=="":
                quit(1)
                return
        if select_frames:
            # Give TAA, fog and rear camera feeds real frames to converge even
            # when the game is running with --disable-render-loop.
            var extra := maxi(history,int(key in ["deck_hub","cabin","cabin_left","wall","den_signal"]))
            for i in extra+1:
                if i: await process_frame
                RenderingServer.force_draw(false)
        var img:=root.get_texture().get_image()
        var path:=folder.path_join(key+".png")
        var status:=img.save_png(path)
        var direct:=Viewport.RENDER_INFO_TYPE_VISIBLE
        var shadow:=Viewport.RENDER_INFO_TYPE_SHADOW
        var count:=Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME
        var draws:=Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME
        print(path,"  ",img.get_size(),"  ",error_string(status),
            " · draws ",root.get_render_info(direct,draws),"/",root.get_render_info(shadow,draws),
            " · primitives ",root.get_render_info(direct,count),"/",root.get_render_info(shadow,count))
        if status!=OK:
            quit(1)
            return
    game.finish()
