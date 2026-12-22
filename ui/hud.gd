extends "res://ui/ink.gd"
## In-world targeting, minimal street HUD, radar, radio feedback and command wheel.
const Grid = preload("res://gameplay/signal_grid.gd")
const Cast = preload("res://gameplay/residents.gd")
const LOGO = preload("res://ui/icon.svg")
var _subtitle := ""
var _until := 0.

func caption(t: String) -> void:
    _subtitle=t
    _until=game.elapsed+1.6

func _draw() -> void:
    if not game or not game.ready_to_play: return
    if game.arrival.active():
        _arrival()
        return
    if not game.phone.is_open():
        if game.story_lens.active():
            _story()
            return
        if game.access.active():
            if game.controls.options.hints:
                var glyph: String = game.controls.glyph("use")
                var at:=Vector2(size.x-105.,size.y-55.)
                box(Rect2(at-Vector2(72,22),Vector2(144,44)),DARK,10)
                right("דילוג",at.x+48,at.y,19,WHITE,bold)
                pill(glyph,at.x-34,at.y,INK_2,MINT,16)
            return
        if game.commands.scanning or game.mode=="camera":
            _vision()
        _broadcast()
        _radar()
        _identity()
        _objectives()
        if not game.commands.wheel_open:
            _hint_bar()
            if not game.control_room.can_use(): _tracking()
        if game.commands.wheel_open: _wheel()
        if game.elapsed<_until and game.controls.options.subtitles:
            _banner("♪   "+_subtitle,size.y-143,Color("d6ebea"),16)
    if game.elapsed<game.toast_until:
        _banner(game.toast,70 if not game.phone.is_open() else size.y-52,MINT,19)

func _arrival() -> void:
    var p: float=game.arrival.progress
    var mix := 1.-smoothstep(.76,.995,p)
    var bands := ceilf(size.y*.067*mix)
    var ink := Color(.009,.017,.022,mix)
    draw_rect(Rect2(0,0,size.x,bands),ink)
    draw_rect(Rect2(0,size.y-bands,size.x,bands),ink)
    var fade := smoothstep(.035,.18,p)*(1.-smoothstep(.48,.652,p))
    if fade<=0.: return
    var shade := Color(.012,.024,.048,.84*fade)
    var clear := Color(shade,0.)
    var bottom := size.y-bands
    draw_polygon(PackedVector2Array([Vector2(0,bottom-362),Vector2(1110,bottom-362),
        Vector2(1110,bottom),Vector2(0,bottom)]),PackedColorArray([clear,clear,clear,shade]))
    var top:=bottom-132.+9.*(1.-fade)
    var x:=size.x*.062
    var start := x
    for letter in "REMOTE":
        left(letter,x,top,82,Color(WHITE,fade),number)
        x+=px(letter,82,number)+5.+4.*p
    draw_rect(Rect2(start+4.,top+63.,43.,3.),Color(MINT,fade))
    left("נמל גלים   /   שוק המפרץ",start+64.,top+64.,22,Color(WHITE,fade),bold)
    if game.controls.options.hints:
        right("לחיצה לדילוג",size.x-68.,size.y-bands*.5,17,Color(WHITE,.82*fade),medium)

func _story() -> void:
    var lens = game.story_lens
    var height := size.y*.09
    draw_rect(Rect2(0,0,size.x,height),INK)
    draw_rect(Rect2(0,size.y-height,size.x,height),INK)
    right(lens.heading,size.x-58,height*.5,24,MINT,bold,size.x*.71)
    left("לחיצה לדילוג",52,height*.5,17,SLATE)
    label(lens.result,size.x*.5,size.y-height*.5,24,WHITE,bold,1,size.x-116.)
    var w: float = size.x*(1.-lens.elapsed/lens.DURATION)
    draw_rect(Rect2(size.x-w,size.y-height,w,2),Color(MINT,.7))

func _banner(t: String, y: float, col: Color, sz: int) -> void:
    var w := minf(size.x*.51,px(t,sz,bold)+43.)
    box(Rect2((size.x-w)*.5,y-21,w,42),DARK,20,LIGHT_EDGE)
    label(t,size.x*.5,y,sz,col,bold,1,w-28.)

func _identity() -> void:
    var pos:=Vector2(39,32)
    box(Rect2(pos,Vector2(220,50)),Color(.012,.042,.067,.82),14,LIGHT_EDGE)
    draw_texture_rect(LOGO,Rect2(pos+Vector2(5,4),Vector2(42,42)),false)
    left("REMOTE",pos.x+54,pos.y+25,21,WHITE,number)
    line(pos+Vector2(147,15),pos+Vector2(147,35),LIGHT_EDGE)
    left(game.clock_text(),pos.x+161,pos.y+25,16,MINT,number)
    if game.controls.options.metrics:
        var view := get_window()
        var actual := Vector2i(Vector2(view.size)*view.scaling_3d_scale)
        var stats := "%d FPS  ·  %d×%d" % [Engine.get_frames_per_second(),actual.x,actual.y]
        box(Rect2(pos.x,pos.y+57,220,34),DARK,9)
        left(stats,pos.x+14,pos.y+74,16,MINT,number)
        pos.y+=41.
    if game.grid.blackout or game.grid.timers.size()>0:
        var msg := "ניתוק חשמל" if game.grid.blackout else "שרשרת ממתינה"
        var w := px(msg,17)+48
        box(Rect2(pos.x,pos.y+60,w,35),DARK,9)
        icon("power" if game.grid.blackout else "timer",pos+Vector2(20,77),18.,GOLD)
        left(msg,pos.x+37,pos.y+77,17,WHITE)

func _objectives() -> void:
    var x:=size.x-42
    if not game.controls.options.hints and not game.chasing: return
    var target: String = game.grid.target
    if game.chasing:
        var time:=int(game.chase_duration)
        var r:=Rect2(x-305,36,305,81)
        box(r,DARK,13,Color(RED,.59))
        icon("chase",Vector2(x-34,76),34.,RED)
        var delay: float = game.fleet.disruption_remaining()
        right(("שיבוש פעיל   ·   %.1f" % delay) if delay>0. else "סיירת הנמל בעקבותיך",x-65,61,21,WHITE,bold)
        right("הפסקת מרדף",x-65,91,17,SLATE)
        left("%02d:%02d" % [floori(time/60.),time%60],r.position.x+14,90,17,RED,number)
        pill(game.controls.glyph("chase"),x-217,91,INK_2,WHITE,14)
        return
    var heading := ""
    var sub: String = ""
    var glyph := "case"
    var tone := GOLD
    if target!="":
        heading = game.grid.devices[target].name
        var d: float = game.grid.locate(target).distance_to(game.pilot_position())
        sub="מיקוד בסימון   ·   %d מ׳" % roundi(d)
        glyph="pin"
    elif game.mode!="foot":
        heading=game.grid.devices[game.remote_id].name
        sub="על ההגה" if game.mode=="drive" else "שליטה מרחוק"
        glyph=game.grid.devices[game.remote_id].kind
        tone=MINT
    elif not game.grid.outcomes.has("0"):
        heading = Cast.CASES[0].title
        var progress: int = game.grid.progress(0)
        if progress==0:
            sub="סרקו את ליה ליד דוכני השוק"
        elif progress<4:
            sub="פתחו את תיק החקירה בטלפון   ·   %d/4" % progress
        else:
            sub="כל הראיות נמצאו   ·   הבחירה שלך"
    else:
        heading="תיקי נמל גלים"
        sub="נפתרו %d מתוך 6" % game.grid.outcomes.size()
    var wid:=maxf(270.,maxf(px(heading,22,bold),px(sub,17))+86.)
    box(Rect2(x-wid,33,wid,73),Color(.008,.029,.048,.82),14,LIGHT_EDGE)
    right(heading,x-63,56,22,WHITE,bold)
    right(sub,x-63,84,17,Color("c6dbe2"))
    icon(glyph,Vector2(x-33,68),28,tone)
    box(Rect2(x-5,46,4,45),tone,2)

func _hint_bar() -> void:
    var c = game.controls
    var y:=size.y-53.
    var x:=size.x-40.
    var prompts: Array = [["phone","טלפון"],["scan","סריקה"],["hack","פריצה"]]
    if game.mode!="foot":
        prompts=[["back","חזרה"],["scan","סריקה"],["hack","פריצה"]]
        if game.mode in ["car","drive"]:
            prompts.append(["sprint","טורבו"])
            prompts.append(["focus","צופר"])
            if game.mode=="drive":
                prompts.append(["V" if c.family=="keyboard" else "next","מבט חוץ" if game.camera.in_cabin else "תא נהג"])
            var kmh:=roundi(absf(game.drive_speed)*3.6)
            right("%03d" % kmh,x,y-83,56,WHITE,number,0,true)
            right("קמ״ש",x-108,y-74,17,MINT,bold,0,true)
        if game.mode=="drone":
            prompts.append(["Space / Shift" if c.family=="keyboard" else ("R2 / L2" if c.family=="sony" else "RT / LT"),"גובה"])
    if game.commands.scanning:
        prompts=[["use","פרטים"],["link","לשרשרת"],["hack","החזקה לפעולות"],["← →","מטרה"]]
    elif game.control_room.can_use():
        prompts=[["← →","החלפת מצלמה"],["use","מעבר לשידור"],
            ["hack",game.control_room.command_hint()]]
    elif game.close_car!="" and game.mode=="foot":
        prompts.append(["use","כניסה לרכב"])
    if game.chasing and not game.commands.scanning and not game.control_room.can_use():
        prompts.append(["previous","שיבוש סיירת"])
    if not game.controls.options.hints: prompts=[]
    for key in prompts:
        var text: String = key[1]
        var glyph: String = c.glyph(key[0])
        var glyph_width := maxf(30.,px(glyph,16,number)+17.)
        var w := px(text,18,bold)+glyph_width+31.
        box(Rect2(x-w,y-23,w,46),Color(.009,.026,.044,.84),12,LIGHT_EDGE)
        right(text,x-12.,y,18,WHITE,bold)
        pill(glyph,x-w+9.,y,Color("102a34"),MINT,16)
        x-=w+9.
    var chain: Array = game.grid.chain
    if not chain.is_empty():
        var center:=Vector2(size.x-67,size.y-(193 if game.mode in ["drive","car"] else 115))
        box(Rect2(center.x-233,center.y-20,260,40),DARK,13)
        icon("link",center,22.,MINT)
        right("שרשרת   ·   %d פעולות" % chain.size(),center.x-23,center.y,17,WHITE,bold,145)
        pill(c.glyph("trigger"),center.x-222,center.y,INK_2,WHITE,14)

func _map_line(center: Vector2, axis: Vector2, location: float, width: float, col: Color, transform_yaw: float, radius: float) -> void:
    if absf(location)>=radius-1: return
    var half:=sqrt(maxf(0.,radius*radius-location*location))
    var p := center+axis.rotated(transform_yaw)*location
    var d:=axis.orthogonal().rotated(transform_yaw)*half
    line(p-d,p+d,col,width)

func _radar() -> void:
    var world: Vector3 = game.pilot_position()
    var center:=Vector2(139,size.y-148)
    var radius:=94.
    var yaw: float = game.camera.global_rotation.y
    var k:=.88 if game.mode in ["car","drone","drive"] else 1.49
    var col:=RED if game.chasing else MINT
    draw_circle(center,radius+6,Color(.015,.039,.062,.82),true,-1,true)
    circle(center,radius+5,Color(WHITE,.34),1.3)
    draw_circle(center,radius,Color(.041,.13,.166,.91))
    var shore := (world.x+116.)*k
    if shore<=-radius+.12:
        # At sea a 360° arc starts and ends on the same vertex.
        draw_circle(center,radius,Color("155366"))
    elif shore<radius-.12:
        var half := acos(clampf(shore/radius,-1.,1.))
        var ocean:=PackedVector2Array()
        for i in 41:
            ocean.append(center+Vector2.LEFT.rotated(yaw-half+2.*half*i/40.)*radius)
        draw_colored_polygon(ocean,Color("155366"))
    for x in [-104,-88,-68,0,68,136]:
        _map_line(center,Vector2.RIGHT,(x-world.x)*k,(4.7 if x < -68 else 9.5)*k,Color("3f5960"),yaw,radius)
    if world.x>=-116.:
        for z in [-132,-66,0,66,132]:
            _map_line(center,Vector2.DOWN,(z-world.z)*k,7.5*k,Color("3f5960"),yaw,radius)
    var adjusted := Vector2(world.x,world.z)
    for id in game.grid.devices:
        var dev: Dictionary = game.grid.devices[id]
        var focused: bool = id==game.grid.target
        var story: bool = id=="person_00" and not game.grid.outcomes.has("0")
        if dev.kind not in ["person","car","drone"] and not focused: continue
        var p: Vector3 = dev.node.global_position
        var offset := (Vector2(p.x,p.z)-adjusted).rotated(yaw)*k
        if offset.length()>radius-4. and not focused: continue
        var dot := center+offset.limit_length(radius-7.)
        if focused or story:
            if focused: line(center,dot,Color(GOLD,.7),1.5)
            path([0,-6,5,0,0,6,-5,0,0,-6],dot,1.,GOLD,2.)
        elif dev.kind=="drone":
            circle(dot,3.2,MINT)
        elif dev.kind=="car":
            draw_rect(Rect2(dot-Vector2(2,3),Vector2(4,6)),Color(MINT,.76))
        else:
            draw_circle(dot,2.39,Color(WHITE,.83))
    if game.chasing:
        for patrol in game.fleet.pursuit_positions():
            var off: Vector2 = (Vector2(patrol.x,patrol.z)-adjusted).rotated(yaw)*k
            var dot := center+off.limit_length(radius-9.)
            draw_circle(dot,4.5,RED,true,-1,true)
            circle(dot,7.3,Color(RED,.68),1.33)
    var fan:=PackedVector2Array([center])
    for i in 15:
        fan.append(center+Vector2.UP.rotated(-.788+i*.1125)*radius)
    draw_colored_polygon(fan,Color(MINT,.107))
    circle(center,radius,LIGHT_EDGE)
    var north:=center+Vector2.UP.rotated(yaw)*(radius+1.5)
    draw_circle(north,11.4,INK)
    label("N",north.x,north.y,14,WHITE,number)
    draw_colored_polygon(PackedVector2Array([center+Vector2(0,-11),center+Vector2(7,7),center+Vector2(0,4),center+Vector2(-7,7)]),col)
    path([0,-11,7,7,0,4,-7,7,0,-11],center,1.,INK,1.7)
    var w:=px(game.area(),17,bold)+34.
    box(Rect2(center.x-w*.5,size.y-49,w,32),DARK,9,LIGHT_EDGE)
    label(game.area(),center.x,size.y-33,17,WHITE,bold)

func _vision() -> void:
    draw_rect(Rect2(Vector2.ZERO,size),Color(.015,.11,.15,.18))
    var col:=Color(MINT,.43)
    brackets(size*.5,size*.5-Vector2(19,18),44.,col,2.)
    if game.commands.scanning:
        # Retain every device in the input cycle even where only one glyph fits.
        var occupied: Array[Vector2] = []
        if game.scanner.points.has(game.scanner.aimed):
            occupied.append(game.scanner.points[game.scanner.aimed])
        for id in game.scanner.candidates:
            if occupied.size()>=16: break
            var p: Vector2 = game.scanner.points[id]
            var clear := true
            for previous in occupied:
                if previous.distance_squared_to(p)<31.*31.:
                    clear = false
                    break
            if not clear: continue
            occupied.append(p)
            draw_circle(p,12.,Color(INK,.73),true,-1,true)
            icon(game.grid.devices[id].kind,p,15.,MINT,1.4)
        var last := ""
        for step in game.grid.chain:
            var id: String = step.id
            if game.scanner.points.has(id):
                if last!="": line(game.scanner.points[last],game.scanner.points[id],Color(GOLD,.74),1.8)
                last=id
            else:
                last=""
    if game.mode=="camera":
        box(Rect2(size.x*.5-91,35,182,38),DARK,9)
        draw_circle(Vector2(size.x*.5-65,54),5,RED)
        label("LIVE    /    CAM",size.x*.5+8,54,16,WHITE,number)

func _tracking() -> void:
    var scan: bool = game.commands.scanning
    var id: String = game.scanner.aimed
    var center:=size*.5
    circle(center,3.3,Color(.014,.045,.07,.68),2.)
    draw_circle(center,2.,WHITE)
    if game.grid.target!="":
        var location: Vector3 = game.grid.locate(game.grid.target)
        var screen: Vector2 = game.camera.unproject_position(location)
        if game.camera.is_position_behind(location):
            var side: float = (location-game.camera.global_position).dot(game.camera.global_basis.x)
            screen=center+Vector2(signf(side)*size.x,size.y*.65) if absf(side)>.4 else Vector2(center.x,size.y)
        if not Rect2(Vector2(60,80),size-Vector2(120,160)).has_point(screen):
            var d := screen-center
            var half := center-Vector2(58,86)
            var factor:=maxf(absf(d.x)/half.x,absf(d.y)/half.y)
            var arrow_pos:=center+d/maxf(1.,factor)
            draw_circle(arrow_pos,18.,DARK)
            icon("pin",arrow_pos,20.,GOLD)
        elif id!=game.grid.target:
            draw_circle(screen,17.,DARK)
            icon("pin",screen,21.,GOLD)
    if id=="" or not game.scanner.points.has(id): return
    var dev: Dictionary = game.grid.devices[id]
    var p: Vector2 = game.scanner.points[id]
    var dist := roundi(game.camera.global_position.distance_to(game.grid.locate(id)))
    var tint := GOLD if id==game.grid.target or (id=="person_00" and not game.grid.scanned.has(id)) else MINT
    if not scan and not game.controls.options.hints: return
    if not scan:
        if p.distance_to(center)>size.y*.217: return
        var point:=p+Vector2(0,-32)
        if dev.kind=="person":
            var offset := 1.12 if dev.get("canopy",false) else .544
            var head: Vector3 = game.grid.locate(id)+Vector3.UP*offset
            if not game.camera.is_position_behind(head):
                point.y = maxf(48.,game.camera.unproject_position(head).y-34.)
            else:
                point.y-=clampf(294./maxi(1,dist),12.,85.)
        var text: String = dev.name if (dev.kind!="person" or game.grid.scanned.has(id)) else "סריקת פרופיל"
        var w:=clampf(px(text,16,bold)+59.,105.,264.)
        var x:=point.x-w*.5
        box(Rect2(x,point.y-17,w,34),Color(.009,.028,.05,.83),9,Color(tint,.53))
        icon(dev.kind,Vector2(x+20,point.y),18,tint,1.6)
        right(text,x+w-14,point.y,16,WHITE,bold,w-45)
        line(point+Vector2(0,17),point+Vector2(0,29),tint,1.5)
        draw_circle(point+Vector2(0,29),2.7,tint)
    else:
        var span:=clampf(335./maxi(1,dist),22,87)
        var ext:=Vector2(span,span)
        if dev.kind=="person":
            ext=Vector2(span*.86,span*1.83)
            p+=Vector2(0.,span*.81)
        brackets(p,ext,12,tint,2.4)
        var mirror := p.x>size.x-495.
        var x:=48. if mirror else size.x-456.
        var y:=size.y*.32
        var h:=271. if dev.kind=="person" else 199.
        var r:=Rect2(x,y,408,h)
        line(p+Vector2(-ext.x if mirror else ext.x,0.),Vector2(r.end.x if mirror else x,y+40),Color(tint,.68),1.4)
        box(r,Color(.008,.042,.068,.94),16,Color(tint,.45))
        icon(dev.kind,Vector2(x+36,y+37),31,MINT)
        right(dev.name,r.end.x-23,y+37,26,WHITE,bold,312)
        var info: String = dev.zone+"   ·   %d מ׳" % dist
        if dev.kind=="person":
            info="%s   ·   גיל %d   ·   %d מ׳" % [dev.profile.role,dev.profile.age,dist]
        right(info,r.end.x-23,y+73,18,SLATE,medium,368)
        line(Vector2(x+21,y+98),Vector2(r.end.x-21,y+98),LIGHT_EDGE)
        if dev.kind=="person":
            prose(dev.profile.secret,r.end.x-23,y+127,362.,20,WHITE,3)
        else:
            right("מצב נוכחי   /   "+Grid.ACTIONS[dev.kind][int(game.grid.modes[id])],r.end.x-23,y+127,19,WHITE,bold,358)
        box(Rect2(x+16,r.end.y-61,376,46),Color("0b393d"),10)
        pill(game.controls.glyph("hack"),x+27,r.end.y-38,INK_2,MINT,15)
        right(Grid.ACTIONS[dev.kind][(int(game.grid.modes[id])+1)%4],r.end.x-30,r.end.y-39,19,MINT,bold,294)

func _broadcast() -> void:
    for action in game.flash:
        var at: Vector3 = game.grid.locate(action.id)
        if game.camera.is_position_behind(at): continue
        var point: Vector2 = game.camera.unproject_position(at)
        var t:=clampf((game.elapsed-action.at)/1.1,0,1)
        circle(point,14.+t*84.,Color(MINT,(1.-t)*.84),2.35)
        circle(point,5.+t*58.,Color(WHITE,1.-t),1.3)

func _wheel() -> void:
    var center:=size*.5
    draw_rect(Rect2(Vector2.ZERO,size),Color(.001,.014,.033,.47))
    var target: String = game.commands.wheel_target
    if not game.grid.devices.has(target): return
    var dev: Dictionary=game.grid.devices[target]
    var choice: int = game.commands.wheel_selection
    var labels := [Grid.ACTIONS[dev.kind][1],Grid.ACTIONS[dev.kind][2],Grid.ACTIONS[dev.kind][3],
        "איפוס","הוספה לשרשרת","שליטה מרחוק" if dev.kind in ["car","camera","drone"] else "מידע נוסף"]
    circle(center,150.,DARK,109.)
    for i in 6:
        var angle:=i*TAU/6.-PI*.5
        var sector:=PackedVector2Array()
        for t in 22: sector.append(center+Vector2.from_angle(angle-.497+.994*t/21.)*209.)
        for t in 22: sector.append(center+Vector2.from_angle(angle+.497-.994*t/21.)*97.)
        draw_colored_polygon(sector,MINT if i==choice else Color("0c2232"))
        var q:=center+Vector2.from_angle(angle)*152.
        var col:=INK if i==choice else WHITE
        icon([dev.kind,dev.kind,dev.kind,"undo","link","focus"][i],q-Vector2(0,14),24,col)
        label(labels[i],q.x,q.y+19,17,col,bold,1,112.)
    draw_circle(center,91.,DARK)
    label(dev.name,center.x,center.y-15,23,WHITE,bold,1,150.)
    label("שחרור להפעלה",center.x,center.y+17,17,MINT,bold)
