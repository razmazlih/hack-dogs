extends RefCounted
## Navigation and actions only. The handset is drawn by handset.gd.
const Grid = preload("res://gameplay/signal_grid.gd")
const Cast = preload("res://gameplay/residents.gd")
const Rig = preload("res://controls/input_rig.gd")
var game
var grid
var rig
var page := ""
var arg = ""
var stack := []
var rows: Array[Dictionary] = []
var cursor := 0
var first := 0
var title := ""
var subtitle := ""
var text := ""
var note := ""
var pending_key := ""
var _repeat := .0
var _held := 0
var _side := 0

func setup(owner_game) -> void:
    game = owner_game
    grid = game.grid
    rig = game.controls

func is_open() -> bool:
    return not page.is_empty()

func page_size() -> int:
    if page == "home": return 7
    if page == "thread": return 3
    if page in ["device","case"]: return 6
    if page == "help": return 8
    if text != "": return 7
    return 9

func open(to := "home", data = "") -> void:
    stack.clear()
    _held = 0
    _side = 0
    _set_page(to,data)
    game.ui_focus(true)

func _set_page(to: String, data, selection := 0, start := 0) -> void:
    page = to
    arg = data
    cursor = selection
    first = start
    pending_key = ""
    refresh()

func push(to: String, data = "") -> void:
    stack.push_back([page,arg,cursor,first])
    _set_page(to,data)

func back() -> void:
    if not pending_key.is_empty():
        pending_key = ""
        refresh()
    elif stack.is_empty():
        close()
    else:
        var prev: Array = stack.pop_back()
        _set_page(prev[0],prev[1],prev[2],prev[3])

func close() -> void:
    page = ""
    pending_key = ""
    stack.clear()
    game.ui_focus(false)

func item(label: String, hint: String, icon: String, action: String, data = "") -> void:
    rows.append({"label":label,"hint":hint,"icon":icon,"action":action,"value":data})

func _distance(id: String) -> String:
    return "%d מ׳" % roundi(game.pilot_position().distance_to(grid.locate(id)))

func _entity(id: String) -> void:
    if not grid.devices.has(id):
        return
    var dev: Dictionary = grid.devices[id]
    var hint := _distance(id)
    if dev.kind == "person":
        hint += "   ·   "+dev.profile.role
    else:
        hint += "   ·   "+dev.zone
    item(dev.name,hint,dev.kind,"device",id)

func _guide() -> void:
    title = "איך משחקים"
    subtitle = "כל היכולות זמינות בכל רגע"
    var pad: bool = rig.family!="keyboard"
    var sony: bool = rig.glyph("scan")=="L1"
    var directions := "סטיק שמאלי" if pad else "WASD"
    var triggers := (("R2 / L2" if sony else "RT / LT") if pad else "W / S")
    var help := [
        ["תנועה ומבט",directions+("  ·  סטיק ימני" if pad else "  ·  עכבר")],
        ["ריצה  ·  קפיצה וטיפוס",rig.glyph("sprint")+"  /  "+rig.glyph("jump")],
        ["סריקה",rig.glyph("scan")+"  ·  החזקה או מצב מתג"],
        ["בחירת מטרה בסריקה","חיצים ימינה ושמאלה"],
        ["מידע ותיק אישי","בזמן סריקה ללחוץ על "+rig.glyph("use")],
        ["מיקוד במטרה מסומנת",rig.glyph("focus")],
        ["פריצה מהירה",rig.glyph("hack")+"  ·  לחיצה קצרה"],
        ["גלגל פעולות",rig.glyph("hack")+"  ·  החזקה ובחירה בכיוון"],
        ["הוספה לשרשרת",rig.glyph("link")],
        ["הפעלת השרשרת",rig.glyph("trigger")],
        ["פתיחת הטלפון",rig.glyph("phone")],
        ["כניסה לרכב ויציאה",rig.glyph("use")],
        ["גז ובלם",triggers],
        ["טורבו בנהיגה",rig.glyph("sprint")],
        ["צופר בנהיגה",rig.glyph("focus")],
        ["מבט מתא הנהג",rig.glyph("next") if pad else "V"],
        ["בלם יד",rig.glyph("jump")],
        ["שיבוש הסיירת במרדף",rig.glyph("previous")],
        ["גובה רחפן",triggers if pad else "Space / Shift"],
        ["הפסקת שליטה מרחוק",rig.glyph("back")],
        ["התחלה וסיום מרדף",rig.glyph("chase")],
        ["השהיה והגדרות",rig.glyph("pause")],
    ]
    for pair in help:
        item(pair[0],pair[1],"help","none")

func _settings() -> void:
    title = "הגדרות"
    subtitle = "שינויים נשמרים אוטומטית"
    var o: Dictionary = rig.options
    var preset := "איכות  ·  יעד 30" if o.quality else "ביצועים  ·  יעד 60"
    if o.native: preset = "מלא 1:1  ·  יעד 30"
    item("מצב תצוגה",preset,"screen","setting","quality")
    item("שעת היום","לילה" if o.night else ("צהריים" if o.noon else "שקיעה"),"lamp","setting","night")
    item("גשם",_bool(o.rain),"lamp","setting","rain")
    item("מסך מלא",_bool(o.full_screen),"screen","setting","full_screen")
    item("מד ביצועים",_bool(o.metrics),"screen","setting","metrics")
    item("רגישות מצלמה","%d%%" % roundi(o.sensitivity*100.),"focus","setting","sensitivity")
    item("תנועת מצלמה",_bool(o.motion),"focus","setting","motion")
    item("היפוך מבט אנכי",_bool(o.invert),"swap","setting","invert")
    item("שטח מת בסטיק","%d%%" % roundi(o.deadzone*100.),"focus","setting","deadzone")
    item("מצב סריקה","מתג" if o.toggle_scan else "החזקה","camera","setting","toggle_scan")
    item("רטט",_bool(o.vibration),"signal","setting","vibration")
    item("סמלי שלט",["אוטומטי","Xbox","PlayStation"][int(o.prompts)],"pad","setting","prompts")
    item("מיפוי כפתורים","בחירת פעולה","pad","mapping")
    item("עוצמה כללית","%d%%" % roundi(o.volume*100.),"speaker","setting","volume")
    item("מוזיקה","%d%%" % roundi(o.music*100.),"speaker","setting","music")
    item("רמזים על המסך",_bool(o.hints),"help","setting","hints")
    item("כתוביות לצלילים",_bool(o.subtitles),"speaker","setting","subtitles")

func _bool(value: bool) -> String:
    return "פעיל" if value else "כבוי"

func _keymap() -> void:
    title = "מיפוי כפתורים"
    subtitle = "שימוש בכפתור תפוס מחליף בין הפעולות"
    if pending_key != "":
        text = "כעת יש ללחוץ על כפתור או מקש עבור " + Rig.BINDINGS[pending_key][2] + ". לביטול לחיצה על Esc או על כפתור התפריט."
    for key in Rig.EDITABLE:
        item(Rig.BINDINGS[key][2],rig.glyph(key),"pad","bind",key)
    item("איפוס מיפוי","ברירת מחדל","undo","default_keys")

func _device(id: String) -> void:
    var dev: Dictionary = grid.devices[id]
    title = dev.name
    subtitle = Grid.KINDS[dev.kind]+"   /   "+dev.zone+"   /   "+_distance(id)
    if dev.kind=="person":
        var p: Dictionary = dev.profile
        subtitle = "%s   /   גיל %d   /   %s" % [p.role,p.age,_distance(id)]
        text = p.detail + " " + p.secret
        note = grid.devices[p.contact].name+"   ·   "+p.text
        item("מעבר לאיש קשר",grid.devices[p.contact].name,"person","device",p.contact)
        if p.index<Cast.CASES.size()*5 and p.index%5<3:
            item("תיק חקירה",Cast.CASES[int(p.index/5)].title,"case","case",int(p.index/5))
        item("פתיחת השיחה","נשלחה תשובה" if grid.replies.has(id) else "אפשר לענות","chat","thread",id)
    elif dev.kind in ["camera","drone","car"]:
        var takeover := {"camera":"צפייה דרך המצלמה","drone":"הטסת רחפן","car":"נהיגה מרחוק"}
        item(takeover[dev.kind],"שליטה חיה","focus","control",id)
        if dev.kind=="car":
            item("הפעלת צופר","הסחת דעת","speaker","horn",id)
            item("האצת טורבו","פרץ מהירות","pulse","boost",id)
    for i in grid.clues.size():
        if id == grid.clues[i].back():
            note = Cast.CASES[i].title+"   ·   ראיה בתיק"
            item("פתיחת התיק","ראיה נשמרה","case","case",i)
    item("סימון במפה" if grid.target!=id else "הסרת הסימון",_distance(id),"pin","pin",id)
    for j in [1,2,3,0]:
        item(Grid.ACTIONS[dev.kind][j],"פעיל" if grid.modes[id]==j else "הפעלה",dev.kind,"activate",j)
    item("הוספה לשרשרת","אפשר לערוך אחר כך","link","link",id)

func _thread(id: String) -> void:
    var p: Dictionary = grid.devices[id].profile
    title = grid.devices[p.contact].name
    subtitle = "שיחה פרטית   /   הטלפון של "+p.name
    var thread: Array = Grid.THREADS[p.index]
    if grid.replies.has(id):
        var result: String = grid.replies[id].node
        item("לראות מה השתנה",grid.devices[result].name,"pin","view_reply",result)
    for k in 2:
        var branch: Array = thread[k+2]
        var action: String = Grid.ACTIONS[branch[2]][branch[3]]
        item(branch[0],action,branch[2],"reply",k)

func _case(i: int) -> void:
    var story: Dictionary = Cast.CASES[i]
    title = story.title
    var solved: bool = grid.outcomes.has(str(i))
    var ready: bool = grid.progress(i)==4
    subtitle = ("התיק נפתר" if solved else "תיק פתוח") + "   /   %d מתוך 4 ראיות" % grid.progress(i)
    text = story.evidence if ready else story.hook
    if solved:
        note = story.choices[int(grid.outcomes[str(i)])][1]
        item("צפייה בתוצאה","שידור חוזר","play","replay",i)
    if ready:
        for j in 3:
            var label: String = story.choices[j][0]
            item(label,"נבחר" if int(grid.outcomes.get(str(i),-1))==j else "בחירה","pulse","resolve",j)
    elif grid.next_clue(i)!="":
        item("סימון הרמז הבא",grid.devices[grid.next_clue(i)].name,"pin","pin",grid.next_clue(i))
    for id in grid.clues[i]:
        var dev: Dictionary = grid.devices[id]
        item(dev.name,"נסרק" if grid.scanned.has(id) else _distance(id),dev.kind,"device",id)

func _chain() -> void:
    title = "שרשרת פעולות"
    subtitle = "%d פעולות   /   %d בהמתנה" % [grid.chain.size(),grid.timers.size()]
    text = "בזמן הסריקה אפשר להוסיף כל מטרה. מעבר ימינה ושמאלה מחליף את הפעולה בכל שלב. לחיצה על שלב מסירה אותו."
    if grid.condition>=2 and not grid.chain.is_empty():
        var source_name: String = grid.devices[grid.chain[0].id].name
        text = "המקור הוא " + source_name + ". השלב הראשון משמש כמתג. פריצה אחת למקור תפעיל את שאר השלבים." if grid.condition==4 else "המקור הוא "+source_name+". השרשרת תופעל לידו לפי התנאי שנבחר."
    item("תנאי להפעלה",Grid.TRIGGERS[grid.condition],"timer","condition")
    item("הפעלת השרשרת",rig.glyph("trigger"),"play","run")
    if not grid.timers.is_empty() or not grid.scheduled.is_empty():
        item("ביטול הפעלות ממתינות","","undo","undo")
    item("הוספת מטרה","בחירה בעיר","add","categories")
    for j in grid.chain.size():
        var step: Dictionary = grid.chain[j]
        var dev: Dictionary = grid.devices[step.id]
        item("%02d   %s" % [j+1,dev.name],Grid.ACTIONS[dev.kind][step.mode],"link","remove",j)
    if not grid.chain.is_empty():
        item("ניקוי כל השלבים","איפוס הרשימה","undo","clear")

func refresh() -> void:
    rows.clear()
    text = ""
    note = ""
    subtitle = ""
    match page:
        "home":
            title = "שלט רחוק"
            subtitle = game.area()
            item("מפת העיר","%d מטרות" % grid.devices.size(),"map","categories")
            item("תיקי חקירה","%d/6" % grid.outcomes.size(),"case","cases")
            item("ספר תושבים","%d אנשי קשר" % grid.by_kind.person.size(),"person","kind","person")
            item("שליטה בעיר","כל המערכות","pulse","powers")
            item("שרשרת פעולות","%d שלבים" % grid.chain.size(),"link","chain")
            item("עצירת מרדף" if game.chasing else "להזניק מרדף","לפי בחירה","chase","chase")
            item("הגדרות ועזרה","תפריט","settings","pause")
        "pause":
            title = "המשחק מושהה"
            subtitle = "נמל גלים   /   שמירה מקומית"
            item("חזרה למשחק","","play","close")
            item("איך משחקים","מקלדת ושלט","help","help")
            item("הגדרות","תצוגה, שמע ושליטה","settings","settings")
            item("מצב צילום","מצלמה חופשית","focus","photo")
            item("חזרה לשוק","נקודת מוצא בטוחה","pin","home_spawn")
            item("שמירה עכשיו","","case","save")
            item("שמירה ויציאה","","exit","quit")
        "settings": _settings()
        "mapping": _keymap()
        "help": _guide()
        "powers":
            title = "שליטה בעיר"
            subtitle = "חופשי   /   כל המערכות זמינות"
            if game.chasing:
                item("שיבוש המרדף","עצירת הסיירת","chase","scramble")
            item("החזרת החשמל" if grid.blackout else "הפסקת חשמל","כל הרובע","power","power")
            item("חזרה לשקיעה" if game.coast.night else "אורות הלילה","שינוי שעת היום","lamp","hour")
            item("שקיעה בים" if game.coast.noon else "שמש צהריים","שינוי שעת היום","lamp","noon")
            item("הפסקת גשם" if game.coast.raining else "גשם מעל הנמל","מזג האוויר","lamp","rain")
            item("מסיבת רחוב","מוזיקה, ריקודים ואור","speaker","batch","festival")
            item("מעבר לחדר הבקרה","שידורים חיים מהמוסך","camera","control_room")
            item("מצלמת המעבורת","שידור חי מהסיפון","camera","control",game.deck.ID)
            item("סיום מופע הזיקוקים" if game.sky_show.active else "זיקוקים מעל המפרץ","כיבוי" if game.sky_show.active else "מעבר לחוף בלילה","pulse","sky_show")
            item("דממה בכבישים","עצירת התנועה","traffic","batch","freeze")
            item("דרך פתוחה","מחסומים, שערים ורמזורים","barrier","batch","open")
            item("מצב חירום","תאורה ואזעקות","chase","batch","red")
            item("להקת רחפנים","כולם אחריי","drone","batch","flock")
            item("שיחה קבוצתית","כל הטלפונים מצלצלים","person","batch","ring")
            item("לילה שקט","ללא אור או מצלמות","camera","batch","quiet")
            item("ביטול פעולה","צעד אחד אחורה","undo","undo")
            item("איפוס מערכות","התגליות יישמרו","swap","batch","reset")
        "categories":
            title = "מפת העיר"
            subtitle = "%d מטרות   /   %d נסרקו" % [grid.devices.size(),grid.scanned.size()]
            item("בסביבה שלי","כל הסוגים","focus","kind","all")
            if grid.target!="":
                item("הסרת סימון",grid.devices[grid.target].name,"pin","pin",grid.target)
            for kind in ["camera","drone","car","person","lamp","billboard","shutter","barrier","lift","speaker","traffic"]:
                if grid.by_kind.has(kind):
                    item(Grid.KINDS[kind],str(grid.by_kind[kind].size()),kind,"kind",kind)
        "kind":
            title = "בסביבה שלי" if arg=="all" else Grid.KINDS[arg]
            subtitle = "מסודר לפי מרחק   /   בחירה לסריקה"
            var ids: Array = grid.devices.keys() if arg=="all" else grid.by_kind[arg].duplicate()
            var at: Vector3 = game.pilot_position()
            ids.sort_custom(func(a,b):return grid.locate(a).distance_squared_to(at) < grid.locate(b).distance_squared_to(at))
            for id in ids: _entity(id)
        "device": _device(str(arg))
        "thread": _thread(str(arg))
        "cases":
            title = "תיקי חקירה"
            subtitle = "%d מתוך 6 תיקים נפתרו" % grid.outcomes.size()
            for i in Cast.CASES.size():
                item(Cast.CASES[i].title,"נפתר" if grid.outcomes.has(str(i)) else "%d/4" % grid.progress(i),"case","case",i)
        "case": _case(int(arg))
        "chain": _chain()
    _clamp()

func _clamp() -> void:
    cursor = clampi(cursor,0,maxi(rows.size()-1,0))
    first = clampi(first,maxi(0,cursor-page_size()+1),cursor)
    first = mini(first,maxi(0,rows.size()-page_size()))

func navigate(direction: int) -> void:
    if rows.is_empty() or not pending_key.is_empty():
        return
    cursor = posmod(cursor+direction,rows.size())
    _clamp()
    game.sound.cue("blip",-19.,1.+cursor*.025)

func adjust(direction: int) -> void:
    if rows.is_empty(): return
    var row := rows[cursor]
    var key = row.value
    match row.action:
        "setting":
            var opt: Dictionary = rig.options
            match key:
                "night":
                    var hour := posmod((2 if opt.night else (0 if opt.noon else 1))+direction,3)
                    opt.noon = hour==0
                    opt.night = hour==2
                "quality":
                    var preset := posmod((2 if opt.native else int(opt.quality)) + direction,3)
                    opt.quality = preset > 0
                    opt.native = preset == 2
                "sensitivity": opt[key] = clampf(opt[key]+direction*.1,.4,2.4)
                "deadzone": opt[key] = clampf(opt[key]+direction*.025,.07,.42)
                "volume","music": opt[key] = clampf(opt[key]+direction*.1,0,1)
                "prompts": opt[key] = posmod(int(opt[key])+direction,3)
                _: opt[key] = not opt[key]
            game.apply_settings()
        "condition": grid.condition = posmod(grid.condition+direction,Grid.TRIGGERS.size())
        "remove":
            var step: Dictionary = grid.chain[key]
            step.mode = posmod(step.mode+direction,4)
        _:
            if direction<0: back()
            elif direction>0 and row.action not in ["quit","clear","resolve"]:
                choose()
            return
    game.mark_dirty()
    refresh()

func choose() -> void:
    if rows.is_empty(): return
    var row := rows[cursor]
    var value = row.value
    game.sound.cue("toggle",-18.,1.36)
    match row.action:
        "close": close()
        "quit": game.finish()
        "photo": game.photo.open()
        "save": game.save_game(true)
        "bind":
            pending_key = value
            refresh()
        "default_keys":
            rig.reset_bindings()
            game.mark_dirty()
            refresh()
        "noon":
            close()
            game.switch_noon()
        "sky_show":
            close()
            game.toggle_show()
        "control_room":
            close()
            game.control_room.visit()
        "home_spawn":
            close()
            game.return_home()
        "none": return
        "device":
            grid.inspect(value)
            push("device",value)
        "reply":
            if grid.reply(arg,value)!="":
                game.sound.cue("link")
                cursor = 0
                refresh()
        "view_reply":
            grid.target = value
            close()
            game.focus_pin()
        "pin":
            grid.target = "" if grid.target==value else value
            game.mark_dirty()
            close()
            game.focus_pin()
        "activate":
            grid.activate(arg,value)
            close()
        "link":
            grid.append_link(arg)
            close()
        "control":
            close()
            game.take_control(value,false)
        "resolve":
            if grid.resolve(int(arg),int(value)):
                game.replay(int(arg))
            else:
                refresh()
        "replay":
            game.replay(int(value))
        "run":
            if grid.arm(): close()
        "condition","setting": adjust(1)
        "remove":
            grid.chain.remove_at(value)
            game.mark_dirty()
            refresh()
        "clear":
            grid.chain.clear()
            game.mark_dirty()
            refresh()
        "batch":
            grid.batch(value)
            close()
        "rain":
            game.switch_rain()
            close()
        "hour":
            game.switch_hour()
            close()
        "power":
            grid.toggle_power()
            close()
        "undo":
            grid.undo_last()
            refresh()
        "horn":
            close()
            game.horn(value)
        "boost":
            close()
            game.boost(value)
        "scramble":
            close()
            game.scramble()
        "chase":
            game.toggle_chase()
            close()
        _: push(row.action,value)

func handle(e: InputEvent) -> void:
    if e.is_echo() or not e.is_pressed():
        return
    if pending_key!="":
        if e.is_action_pressed("r_pause"):
            back()
        elif rig.bind(pending_key,e):
            pending_key = ""
            game.mark_dirty()
            refresh()
        else:
            game.notify("מקש שמור. יש לבחור כפתור אחר")
        return
    if e is InputEventKey:
        match e.physical_keycode:
            KEY_UP,KEY_W: navigate(-1)
            KEY_DOWN,KEY_S: navigate(1)
            KEY_LEFT,KEY_A: adjust(-1)
            KEY_RIGHT,KEY_D: adjust(1)
            KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E: choose()
            KEY_ESCAPE,KEY_BACKSPACE,KEY_R: back()
            KEY_TAB: close()
            KEY_X:
                if page=="device":
                    grid.append_link(arg)
                    close()
    elif e is InputEventJoypadButton:
        match e.button_index:
            JOY_BUTTON_DPAD_UP: navigate(-1)
            JOY_BUTTON_DPAD_DOWN: navigate(1)
            JOY_BUTTON_DPAD_LEFT: adjust(-1)
            JOY_BUTTON_DPAD_RIGHT: adjust(1)
            JOY_BUTTON_A: choose()
            JOY_BUTTON_B: back()
            JOY_BUTTON_START: close()
            JOY_BUTTON_X:
                if page=="device":
                    grid.append_link(arg)
                    close()

func stick(dt: float) -> void:
    if not pending_key.is_empty() or rig.family=="keyboard": return
    var v: Vector2 = rig.motion()
    var dir := 0 if absf(v.y)<.46 else int(-signf(v.y))
    var x := 0 if absf(v.x)<.61 or dir!=0 else int(signf(v.x))
    _repeat -= dt
    if dir!=0 and (dir!=_held or _repeat<=0):
        navigate(dir)
        _repeat = .36 if _held!=dir else .129
    if x!=0 and _side!=x:
        adjust(x)
    _side = x
    _held = dir
