extends "res://ui/ink.gd"
## The phone is usable with button navigation, touchpad or mouse.
const WIDTH := 486.
const HEIGHT := 820.
var _items: Array[Rect2] = []
var _map_pins := {}
var _back_button := Rect2()
var _phone_rect := Rect2()
var _map_rect := Rect2()
var _glass := Rect2()

func handle_mouse(e: InputEvent) -> bool:
    var phone = game.phone
    if not phone.is_open() or not pending_mouse(e):
        return false
    if not phone.pending_key.is_empty():
        if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:
            phone.back()
        return true
    var m: Vector2 = e.position
    var pressed: bool = e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
    if e is InputEventMouseButton and e.pressed:
        match e.button_index:
            MOUSE_BUTTON_RIGHT:
                phone.back()
                return true
            MOUSE_BUTTON_WHEEL_UP:
                phone.navigate(-1)
                return true
            MOUSE_BUTTON_WHEEL_DOWN:
                phone.navigate(1)
                return true
    if pressed and _back_button.has_point(m):
        phone.back()
        return true
    if pressed and _map_rect.has_point(m):
        var chosen := ""
        var closest := 12.0
        for id in _map_pins:
            var dist := m.distance_to(_map_pins[id])
            if dist < closest:
                chosen = id
                closest = dist
        if chosen != "":
            game.grid.inspect(chosen)
            phone.push("device",chosen)
        return true
    for i in _items.size():
        if _items[i].has_point(m):
            var tick: int = i+phone.first
            if tick>=phone.rows.size(): continue
            if pressed or e is InputEventMouseMotion:
                phone.cursor=tick
            if pressed:
                if m.x<_items[i].position.x+34 and phone.rows[tick].action in ["condition","setting","remove"]:
                    phone.adjust(-1)
                else:
                    phone.choose()
            return true
    if pressed and not _phone_rect.has_point(m):
        phone.close()
    return true

func pending_mouse(e: InputEvent) -> bool:
    return e is InputEventMouseButton or e is InputEventMouseMotion

func _draw() -> void:
    if not game or not game.phone.is_open():
        return
    var phone = game.phone
    var x := size.x-WIDTH-75.
    var y := (size.y-HEIGHT)*.5
    var map_shown: bool = phone.page in ["categories","kind"]
    if phone.page in ["pause","settings","help","mapping"]:
        x = (size.x-WIDTH)*.5
    _items.clear()
    _map_pins.clear()
    _map_rect=Rect2()
    draw_rect(Rect2(Vector2.ZERO,size),Color(.002,.015,.034,.47 if not map_shown else .71))
    if map_shown:
        _large_map(x)
    _phone_rect = Rect2(x,y,WIDTH,HEIGHT)
    for r in [24,15,8]:
        box(_phone_rect.grow(r),Color(.001,.008,.014,.104),55)
    box(_phone_rect.grow(5),Color("233a45"),46,Color("86a1ab"),2)
    box(_phone_rect.grow(2),Color("020609"),45)
    _glass = _phone_rect.grow(-7)
    box(_glass,Color("081825"),39,Color("1d303d"))
    var a := x+29.
    var b := x+WIDTH-29.
    var w := b-a
    left(game.clock_text(),a+10,y+33,16,WHITE,number)
    box(Rect2(x+WIDTH*.5-51.,y+16,102,27),Color("02060a"),14)
    draw_circle(Vector2(x+WIDTH*.5+35,y+29),5,Color("0f2533"))
    for k in 4:
        box(Rect2(b-72.+k*6.,y+36.-k*3.,4,3+k*3),WHITE,1)
    box(Rect2(b-39,y+25,25,14),Color.TRANSPARENT,4,LIGHT_EDGE)
    box(Rect2(b-36,y+28,18,8),MINT,2)
    box(Rect2(b-13,y+29,2,6),SLATE,1)
    _back_button = Rect2(a-6,y+62,49,49)
    box(_back_button,INK_2,20,LIGHT_EDGE)
    icon("back",_back_button.get_center(),22.,MINT)
    right(phone.title,b,y+78,34,WHITE,bold,w-60.)
    right(phone.subtitle,b,y+111,17,SLATE,medium,w)
    var top := y+143.
    if phone.page=="home":
        _home_card(Rect2(a,top,w,126.))
        top+=141.
    if phone.page=="thread":
        top=_messages(str(phone.arg),Rect2(a,top,w,HEIGHT-225.))
    if phone.text!="":
        top=prose(phone.text,b,top+10,w,19,WHITE,3)+4
    if phone.note!="":
        var note_lines := clampi(ceili(px(phone.note,17)/(w-39.)),1,3)
        var tall := note_lines*23+22.
        box(Rect2(a,top,w,tall),Color("0f2d39"),12)
        box(Rect2(b-5,top+8,4,tall-16),MINT,2)
        prose(phone.note,b-17,top+22,w-34.,17,Color("b0ebdf"),note_lines)
        top+=tall+10.
    var available := y+HEIGHT-82.-top
    var count := mini(phone.rows.size()-phone.first,phone.page_size())
    var spacing := minf(67.,available/maxi(1,count))
    for j in count:
        var idx: int = phone.first+j
        var row: Dictionary = phone.rows[idx]
        var box_pos := Rect2(a-4.,top+j*spacing,w+8.,spacing-4.)
        _items.append(box_pos)
        _row(row,box_pos,idx==phone.cursor)
    if phone.rows.size()>count:
        var h := count*spacing
        var thumb_length: float = h*count/phone.rows.size()
        box(Rect2(a-15.,top,3.,h-4.),Color("1d343c"),1)
        box(Rect2(a-15.,top+phone.first*h/phone.rows.size(),3.,thumb_length-4.),MINT,1)
    var bottom := y+HEIGHT-54
    line(Vector2(a,bottom-22),Vector2(b,bottom-22),LIGHT_EDGE,1)
    var keyboard: bool = game.controls.family=="keyboard"
    var sony: bool = game.controls.options.prompts==2 or (game.controls.options.prompts==0 and game.controls.family=="sony")
    var confirm := "Enter" if keyboard else ("×" if sony else "A")
    var cancel := "Esc" if keyboard else ("○" if sony else "B")
    var run_width := pill(confirm,a,bottom,Color("143239"),MINT,15)
    left("בחירה",a+run_width+9,bottom,16,SLATE)
    var wide := pill(cancel,b-99.,bottom,INK_2,WHITE,15)
    left("חזרה",b-91.+wide,bottom,16,SLATE)
    if phone.page in ["settings","chain"]:
        label("←   שינוי   →",x+WIDTH*.5,bottom,16,WHITE)
    box(Rect2(x+WIDTH*.5-58,y+HEIGHT-22,116,4),Color("708b96"),3)

func _messages(id: String, area: Rect2) -> float:
    var profile: Dictionary = game.grid.devices[id].profile
    var thread: Array = game.grid.THREADS[profile.index]
    var bubbles := [profile.text,thread[0],thread[1]]
    var answered: bool = game.grid.replies.has(id)
    if answered:
        var branch: Array = thread[2+game.grid.replies[id].pick]
        bubbles.append(branch[0])
        bubbles.append(branch[1])
    var y := area.position.y
    var text_width := area.size.x-83.
    for i in bubbles.size():
        var outgoing := i%2==1
        var message: String = bubbles[i]
        var width := minf(px(message,17),text_width)+32.
        var lines := 1
        var current := ""
        for word in message.split(" "):
            var phrase: String = word if current=="" else current+" "+word
            if px(phrase,17)>text_width:
                lines+=1
                current=word
            else: current=phrase
        var h := 19.+lines*22.27
        var x := area.end.x-width if outgoing else area.position.x
        var fill := Color("12483f") if outgoing else Color("1a3140")
        var fg := Color("d3fff4") if outgoing else WHITE
        box(Rect2(x,y,width,h),fill,14)
        var tail_x := x+width if outgoing else x
        var sign_x := 1. if outgoing else -1.
        draw_colored_polygon(PackedVector2Array([Vector2(tail_x-sign_x*14,y+h-19),
            Vector2(tail_x+sign_x*2,y+h),Vector2(tail_x-sign_x*19,y+h-2)]),fill)
        prose(message,x+width-16.,y+20.,text_width+.1,17,fg,3)
        y+=h+10.
    var top := area.end.y-(3. if answered else 2.)*64.
    line(Vector2(area.position.x,top-45),Vector2(area.end.x,top-45),LIGHT_EDGE,1.)
    right("אפשר לשנות את הבחירה" if answered else "שליחת תשובה בשם "+str(profile.name),
        area.end.x,top-24,17,SLATE,medium,area.size.x)
    return top

func _row(row: Dictionary, r: Rect2, picked: bool) -> void:
    var p := r.get_center()
    var fg := INK if picked else WHITE
    var accent := Color("07594f") if picked else SLATE
    var w := r.size.x
    if picked:
        box(r,MINT,13)
    else:
        line(Vector2(r.position.x+7,r.end.y),Vector2(r.end.x-7,r.end.y),LIGHT_EDGE,.83)
    icon(row.icon,Vector2(r.end.x-27,p.y),22.,fg if picked else MINT)
    if row.action=="reply":
        right(row.label,r.end.x-51,p.y-10.,18,fg,bold,w-66.)
        right(row.hint,r.end.x-51,p.y+13.,15,accent,medium,w-66.)
        return
    var adjust: bool = row.action in ["condition","setting","remove"]
    var text_width := clampf(px(row.label,20,bold),95.,w-128.)
    var hint_width := w-text_width-89.-(12 if adjust else 0)
    right(row.label,r.end.x-51,p.y,20,fg,bold,text_width+4)
    var left_x := r.position.x+15.
    if adjust:
        left("‹",left_x-6,p.y-2,25,accent,bold)
        left_x+=14.
    left(row.hint,left_x,p.y,16,accent,medium,hint_width)
    if adjust:
        left("›",left_x+minf(hint_width,px(row.hint,16))+6,p.y-2,25,accent,bold)
    elif row.hint=="":
        left("‹",left_x,p.y-2,25,accent,bold)

func _home_card(r: Rect2) -> void:
    box(r,Color("144146"),17,Color("2c6369"))
    # A compact, live motion chart of traffic and the coastline.
    var o := r.position + Vector2(13,14)
    var a := Rect2(o,Vector2(143,96))
    box(a,Color("102832"),10)
    box(Rect2(o+Vector2(8,6),Vector2(21,84)),Color("225766"),6)
    for xx in [32,61,92,123]:
        line(o+Vector2(xx,4),o+Vector2(xx,92),Color("345966"),4)
    for yy in [15,35,55,75]:
        line(o+Vector2(27,yy),o+Vector2(137,yy),Color("345966"),4)
    for id in game.grid.by_kind.get("car",[]):
        var pos: Vector3 = game.grid.locate(id)
        draw_circle(o+Vector2(29+(pos.x+83)*.44,48+pos.z*.285),1.8,SLATE)
    var me: Vector3 = game.pilot_position()
    var dot := o+Vector2(29+(me.x+83)*.44,48+me.z*.285)
    circle(dot,8.,Color(MINT,.65))
    draw_circle(dot,4.,MINT)
    right("נמל גלים",r.end.x-19,r.position.y+33,26,WHITE,bold)
    right("שליטה מלאה ברשת העיר",r.end.x-19,r.position.y+65,18,Color("c2dcd6"))
    right("%d חיבורים פעילים" % game.active_count(),r.end.x-19,r.position.y+97,17,MINT,bold)

func _large_map(max_x: float) -> void:
    var side := minf(724.,max_x-92.)
    var origin := Vector2((max_x-side)*.5,(size.y-side)*.5)
    _map_rect = Rect2(origin,Vector2.ONE*side)
    box(_map_rect.grow(10.),DARK,20,LIGHT_EDGE)
    var s := side/320.
    var center := _map_rect.get_center()
    draw_rect(_map_rect,Color("132932"))
    draw_rect(Rect2(origin,Vector2(44*s,side)),Color("144959"))
    for i in range(-14,15):
        line(center+Vector2(-160,i*10)*s,center+Vector2(160,i*10)*s,Color(WHITE,.05),1)
        line(center+Vector2(i*10,-160)*s,center+Vector2(i*10,160)*s,Color(WHITE,.05),1)
    for x in [-104,-88,-68,0,68,136]:
        var width := 5.*s if x < -68 else 10.*s
        line(center+Vector2(x,-150)*s,center+Vector2(x,150)*s,Color("38535e"),width)
    for z in [-132,-66,0,66,132]:
        line(center+Vector2(-68,z)*s,center+Vector2(136,z)*s,Color("38535e"),10.*s)
    for info in [[-87,85,"הטיילת"],[-30,-99,"המרינה"],[34,-32,"לב העיר"],[97,38,"עסקים"],[15,98,"המלאכה"]]:
        label(info[2],center.x+float(info[0])*s,center.y+float(info[1])*s,17,Color(WHITE,.57),bold)
    var at: Vector3 = game.pilot_position()
    var m := center+Vector2(at.x,at.z)*s
    var current: Dictionary = game.phone.rows[game.phone.cursor]
    var selected := str(current.value)
    for id in game.grid.devices:
        var dev: Dictionary = game.grid.devices[id]
        var pos: Vector3 = game.grid.locate(id)
        var point := center+Vector2(pos.x,pos.z)*s
        var category: bool = game.phone.page=="categories" and selected==dev.kind
        var other: bool = game.phone.page=="kind" and game.phone.arg!="all" and game.phone.arg!=dev.kind
        var col := WHITE if dev.kind=="person" else Color("7499a1")
        if id==game.grid.target or selected==id:
            line(m,point,Color(GOLD,.62),1.7)
            circle(point,10.,GOLD)
            col=GOLD
        if not other:
            _map_pins[id]=point
            draw_circle(point,4.3 if category else 2.65,MINT if category else col)
    draw_circle(m,8.,INK)
    draw_circle(m,5.,MINT)
    circle(m,12.,Color(MINT,.53))
    left("N ↑",origin.x+18.,origin.y+23,17,WHITE,number)
