extends "res://ui/ink.gd"
## Camera annotations are rasterized inside the wall display with the feed.
const LOGO := preload("res://ui/icon.svg")
const VIEW := Rect2(0,0,960,540)

func _map() -> void:
    var board = game.control_room
    var anchor := Vector2(821,326)
    box(Rect2(anchor-Vector2(112,110),Vector2(224,221)),DARK,5,Color(MINT,.43),2)
    draw_rect(Rect2(anchor+Vector2(-105,-104), Vector2(29,209)),Color("134455"))
    for j in range(-2,3):
        var x: float = j*42.16
        var y: float = j*40.92
        if j>-2:
            line(anchor+Vector2(x,-103),anchor+Vector2(x,104),Color("36555d"),6.)
        line(anchor+Vector2(-74,y),anchor+Vector2(106,y),Color("36555d"),6.)
    for id in game.grid.devices:
        var kind: String = game.grid.devices[id].kind
        if kind not in ["car","person","camera","drone"]: continue
        var p: Vector3=game.grid.locate(id)
        var tint: Color = {"person":MINT,"car":WHITE,"drone":RED,"camera":GOLD}[kind]
        draw_circle(anchor+on_chart(p)*.62,2.12,tint,true,-1.,true)
    var at: Vector3=board.beacon()
    var beacon:=anchor+on_chart(at)*.62
    if board.at_sea():
        circle(beacon,10.,MINT,2.)
        icon("camera",beacon,15.,MINT)
        return
    var amount: float=board._signal
    draw_circle(beacon,board.RADIUS*.62,Color(MINT,.16+.2*amount))
    circle(beacon,board.RADIUS*.62,MINT,2.)
    draw_circle(beacon,3.47,MINT)
    if amount>0.: circle(beacon,(1.-amount)*46.,Color(MINT,amount),3.)

func _draw() -> void:
    var board = game.control_room
    var id: String = board.id()
    var dead: bool = board.offline()
    if dead:
        draw_rect(VIEW,INK)
        icon("camera",Vector2(379,220),55.,RED)
        label("השידור נותק",379,294,37,WHITE,bold)
        label("גיבוי סוללה" if game.grid.blackout else "המצלמה כבויה",379,353,26,SLATE)
    draw_rect(Rect2(0,0,960,73),DARK)
    draw_texture_rect(LOGO,Rect2(15,7,57,57),false)
    left("REMOTE",81,37,32,WHITE,number)
    line(Vector2(250,19),Vector2(250,55),LIGHT_EDGE,2)
    left("CAM %02d / %02d" % [board.selected+1,board.channels.size()],277,37,27,MINT,number)
    right(game.grid.devices[id].zone,933,36,34,WHITE,bold,365)
    line(Vector2(0,73),Vector2(960,73),MINT,2)
    if not dead:
        box(Rect2(22,92,158,45),DARK,5)
        draw_circle(Vector2(43,114),8,RED)
        left("שידור חי",62,113,24,WHITE,bold)
        brackets(Vector2(453,275),Vector2(92,61),19,Color(WHITE,.61),2.2)
    _map()
    draw_rect(Rect2(0,459,960,81),DARK)
    left(game.clock_text(),27,499,34,MINT,number)
    line(Vector2(145,476),Vector2(145,523),LIGHT_EDGE,2)
    left("%03d" % game.grid.scanned.size(),172,499,27,GOLD,number)
    left("נסרקו",239,497,24,SLATE,bold)
    right("חדר בקרה   /   רובע המלאכה",934,496,28,WHITE,bold)
