extends SceneTree
## Exercise normal menu shutdown, including the last buffer of spatial audio.
## This external test also runs against the exported pack, without dev files in it.
func _init() -> void:
    if not OS.get_cmdline_user_args().has("--qa"):
        push_error("Use --qa to isolate saves")
        quit(2)
        return
    run.call_deferred()

func run() -> void:
    var game = load("res://app/remote.tscn").instantiate()
    root.add_child(game)
    for i in 32: await physics_frame
    game.grid.batch("festival")
    game.grid.activate("person_00",1)
    game.take_control("car_00",true)
    game.horn("car_00")
    game.toggle_cabin()
    game.switch_rain()
    for i in 50: await physics_frame
    game.phone.open("pause")
    for i in game.phone.rows.size():
        if game.phone.rows[i].action=="quit":
            game.phone.cursor=i
            game.phone.choose()
            break
    if not game._closing:
        push_error("The pause menu did not close the game")
        quit(1)
        return
    print("QUIT  |  Menu shutdown and audio drain requested")
