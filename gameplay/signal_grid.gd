extends RefCounted
## Game-only switchboard. A device is a node in this scene, never a network endpoint.
const Residents = preload("res://gameplay/residents.gd")
const THREADS = preload("res://gameplay/conversations.gd").THREADS
const ACTIONS := {
    "person":["שגרה","צלצול בטלפון","הזמנה לרקוד","הודעת הסחה"],
    "camera":["מבט קדימה","סיבוב שמאלה","סיבוב ימינה","ניתוק השידור"],
    "car":["שחרור שליטה","בלימת חירום","נסיעה קדימה","נסיעה לאחור"],
    "drone":["סיור אוטומטי","ריחוף במקום","מעקב אחריי","נחיתה"],
    "traffic":["ירוק לרוחב","ירוק לאורך","עצירת התנועה","אור כתום"],
    "barrier":["הורדת המחסום","הרמת המחסום","חצי גובה","פתיחה באזהרה"],
    "shutter":["סגירת התריס","פתיחת התריס","חצי גובה","פתיחה באזהרה"],
    "lamp":["אור חם","כיבוי האור","אור טורקיז","אור אדום"],
    "billboard":["פרסומת מקומית","מסר נסתר","מסיבת רחוב","מחיקת התצוגה"],
    "speaker":["שקט","מוזיקה","צליל התראה","השתקה"],
    "lift":["קומת קרקע","עלייה לגג","קומת ביניים","ירידה באזהרה"]
}
const KINDS := {
    "person":"תושב","camera":"מצלמה","car":"רכב","drone":"רחפן",
    "traffic":"רמזור","barrier":"מחסום","shutter":"תריס","lamp":"תאורה",
    "billboard":"מסך","speaker":"רמקול","lift":"מעלית"
}
const GROUPS := {
    "festival":{"lamp":2,"billboard":2,"speaker":1,"person":2},
    "freeze":{"traffic":2,"car":1,"drone":1,"barrier":0},
    "open":{"traffic":1,"barrier":1,"shutter":1,"lift":1},
    "red":{"lamp":3,"billboard":1,"camera":3,"speaker":2},
    "flock":{"drone":2},
    "ring":{"person":1},
    "quiet":{"camera":3,"speaker":3,"lamp":1,"billboard":3}
}
const TRIGGERS := ["מייד","בעוד חמש שניות","כשאתקרב למקור","כשרכב יחלוף ליד המקור","בפריצה הבאה למקור"]
signal switched(id: String, mode: int)
signal pulse(id: String)
signal power_changed(blackout: bool)
signal dirty
signal message(text: String)
signal story_resolved(index: int, choice: int)

var devices := {}
var by_kind := {}
var modes := {}
var scanned := {}
var clues: Array = []
var outcomes := {}
var replies := {}
var target := ""
var blackout := false
var history: Array = []
var chain: Array = []
var condition := 0
var timers: Array = []
var scheduled: Array = []
var _time := 0.0
var _car_check := 0.0

func register(list: Array) -> void:
    for dev in list:
        var id := str(dev.id)
        var kind := str(dev.kind)
        assert(not id.is_empty() and not devices.has(id), "Duplicate device " + id)
        assert(ACTIONS.has(kind), "Unknown category " + kind)
        assert(dev.node is Node3D)
        devices[id] = dev
        modes[id] = 0
        if not by_kind.has(kind):
            by_kind[kind] = []
        by_kind[kind].append(id)

func locate(id: String) -> Vector3:
    if not devices.has(id):
        return Vector3.ZERO
    var dev: Dictionary = devices[id]
    return dev.node.global_position + Vector3.UP * float(dev.get("offset",0.0))

func nearest(kind: String, pos: Vector3, radius := INF) -> String:
    var best := ""
    var d2 := radius*radius
    for id in by_kind.get(kind,[]):
        var delta := pos.distance_squared_to(locate(id))
        if delta < d2:
            best = id
            d2 = delta
    return best

func index_cases() -> void:
    # Link concrete world props by initial spawn points. This happens before movement.
    clues.clear()
    for i in Residents.CASES.size():
        var lead := Residents.id_for(i*5)
        var associate := Residents.id_for(i*5+1)
        var witness := Residents.id_for(i*5+2)
        var prop := nearest(Residents.CASES[i].kind, locate(lead))
        clues.append([lead,associate,witness,prop])

func inspect(id: String) -> bool:
    if not devices.has(id) or scanned.has(id):
        return false
    scanned[id] = true
    dirty.emit()
    return true

func _resident(id: String) -> int:
    if not devices.has(id) or devices[id].kind!="person": return -1
    var i := int(id.get_slice("_",1))
    return i if i>=0 and i<THREADS.size() and id==Residents.id_for(i) else -1

func reply(id: String, pick: int) -> String:
    # Messages are fictional game branches. Resolve a local prop or actor
    # near the sender and keep that exact ID even when the sender moves.
    var i := _resident(id)
    if i<0 or pick not in [0,1]: return ""
    var contact: String = Residents.profile(i).contact
    var branch: Array = THREADS[i][2+pick]
    var receiver := contact if branch[2]=="person" else nearest(branch[2],locate(id))
    if not devices.has(receiver): return ""
    replies[id] = {"pick":pick,"node":receiver}
    inspect(id)
    inspect(contact)
    activate(receiver,branch[3],false)
    message.emit(devices[contact].name+"   ·   "+ACTIONS[branch[2]][branch[3]])
    return receiver

func progress(i: int) -> int:
    var count := 0
    for id in clues[i]:
        if scanned.has(id):
            count += 1
    return count

func next_clue(i: int) -> String:
    for id in clues[i]:
        if not scanned.has(id):
            return id
    return ""

func resolve(i: int, choice: int) -> bool:
    if i < 0 or i >= clues.size() or choice < 0 or choice >= 3 or next_clue(i) != "":
        return false
    outcomes[str(i)] = choice
    var row: Array = Residents.CASES[i].choices[choice]
    var prop := str(clues[i].back())
    _set_mode(prop, row[2])
    _set_mode(clues[i][0],0)
    story_resolved.emit(i,choice)
    if target in clues[i]:
        target = ""
    message.emit(row[1])
    dirty.emit()
    return true

func _set_mode(id: String, mode: int) -> void:
    if not devices.has(id) or mode < 0 or mode > 3:
        return
    modes[id] = mode
    switched.emit(id,mode)

func _remember(undo: Dictionary) -> void:
    if undo.is_empty():
        return
    history.push_back(undo)
    if history.size() > 30:
        history.pop_front()

func activate(id: String, mode: int, announce := true) -> void:
    if not devices.has(id) or mode < 0 or mode > 3:
        return
    inspect(id)
    var old := {}
    old[id] = modes[id]
    _remember(old)
    _set_mode(id,mode)
    pulse.emit(id)
    if announce:
        message.emit(devices[id].name + "  ·  " + ACTIONS[devices[id].kind][mode])
    _trigger_on_hack(id)
    dirty.emit()

func quick(id: String) -> void:
    if devices.has(id):
        activate(id,(int(modes[id])+1)%4)

## A control-room shortcut affects only the area in the selected camera feed.
## A second press returns the same area to its normal rhythm. Either operation
## produces one undo record, including any settings customized by the player.
func street_party(at: Vector3, radius: float) -> int:
    var preset: Dictionary = GROUPS.festival
    var nearby := {}
    var playing := true
    for id in devices:
        var kind: String = devices[id].kind
        if not preset.has(kind) or at.distance_squared_to(locate(id)) > radius*radius: continue
        nearby[id] = preset[kind]
        if modes[id]!=preset[kind]: playing=false
    var undo := {}
    for id in nearby:
        var value: int = 0 if playing else nearby[id]
        if modes[id]==value: continue
        undo[id]=modes[id]
        _set_mode(id,value)
        if undo.size()<=8: pulse.emit(id)
    _remember(undo)
    if undo.is_empty():
        message.emit("אין קהל או רמקולים באזור השידור")
    else:
        message.emit(("המסיבה הסתיימה" if playing else "מסיבת רחוב")+"  ·  %d חיבורים השתנו"%undo.size())
        dirty.emit()
    return undo.size()

func batch(preset: String) -> void:
    if not GROUPS.has(preset) and preset != "reset":
        return
    var undo := {}
    var actions: Dictionary = GROUPS.get(preset,{})
    if preset == "reset":
        scheduled.clear()
        timers.clear()
        if blackout:
            blackout = false
            undo["@power"] = 1
            power_changed.emit(false)
    var lit := 0
    for id in devices:
        var kind: String = devices[id].kind
        if preset != "reset" and not actions.has(kind):
            continue
        var mode := int(actions.get(kind,0))
        if modes[id] != mode:
            undo[id] = modes[id]
            _set_mode(id,mode)
            if lit < 9:
                pulse.emit(id)
                lit += 1
    _remember(undo)
    message.emit("הפעולה הושלמה  ·  %d חיבורים השתנו" % undo.size())
    dirty.emit()

func toggle_power() -> void:
    _remember({"@power":int(blackout)})
    blackout = not blackout
    power_changed.emit(blackout)
    message.emit("נמל גלים  ·  החשמל נותק" if blackout else "נמל גלים  ·  החשמל חזר")
    dirty.emit()

func undo_last() -> void:
    if not scheduled.is_empty() or not timers.is_empty():
        timers.clear()
        scheduled.clear()
        message.emit("ההפעלות הממתינות בוטלו")
        return
    if history.is_empty():
        message.emit("אין שינוי לבטל")
        return
    var prev: Dictionary = history.pop_back()
    for id in prev:
        if id == "@power":
            blackout = bool(prev[id])
            power_changed.emit(blackout)
        else:
            _set_mode(id,prev[id])
    dirty.emit()
    message.emit("הפעולה האחרונה בוטלה")

func append_link(id: String, mode := -1) -> void:
    if not devices.has(id):
        return
    if mode < 0:
        mode = (int(modes[id])+1)%4
        for step in chain:
            if step.id == id:
                mode = (int(step.mode)+1)%4
    chain.append({"id":id,"mode":mode})
    inspect(id)
    pulse.emit(id)
    message.emit("נוסף לשרשרת  ·  %s  ×  %d" % [devices[id].name,chain.size()])
    dirty.emit()

func arm() -> bool:
    if chain.is_empty():
        message.emit("כדי להתחיל, הוסף פעולה לשרשרת")
        return false
    var steps := chain.duplicate(true)
    if condition==4 and steps.size()<2:
        message.emit("יש להוסיף יעד אחרי המקור")
        return false
    if condition == 0:
        _launch(steps)
    else:
        timers.append({"condition":condition, "source":steps[0].id, "steps":steps, "when":_time+5.0})
        message.emit("השרשרת מוכנה  ·  " + TRIGGERS[condition])
    return true

func _trigger_on_hack(id: String) -> void:
    for i in range(timers.size()-1,-1,-1):
        if timers[i].condition==4 and timers[i].source==id:
            # Consume before applying the remaining steps. The source is the switch.
            var steps: Array = timers.pop_at(i).steps
            if steps.size()>1:
                _launch(steps.slice(1))

func _launch(steps: Array) -> void:
    var undo := {}
    var start := _time
    for step in steps:
        if not undo.has(step.id):
            undo[step.id] = modes[step.id]
        scheduled.append({"id":step.id,"mode":step.mode,"at":start})
        start += .33
    _remember(undo)
    message.emit("שרשרת פעילה  ·  %d פעולות" % steps.size())

func tick(dt: float, player: Vector3) -> void:
    _time += dt
    if not timers.is_empty():
        _car_check -= dt
        for j in range(timers.size()-1,-1,-1):
            var t: Dictionary = timers[j]
            var origin := locate(t.source)
            var ready := false
            match int(t.condition):
                1: ready = _time >= t.when
                2: ready = player.distance_squared_to(origin) < 64.0
                3:
                    if _car_check <= 0:
                        for car in by_kind.get("car",[]):
                            if car != t.source and locate(car).distance_squared_to(origin) < 121.0:
                                ready = true
                                break
            if ready:
                _launch(t.steps)
                timers.remove_at(j)
        if _car_check <= 0.0:
            _car_check = .12
    if scheduled.is_empty():
        return
    var index := 0
    while index < scheduled.size():
        var action: Dictionary = scheduled[index]
        if _time >= action.at:
            _set_mode(action.id,action.mode)
            pulse.emit(action.id)
            scheduled.remove_at(index)
            dirty.emit()
        else:
            index += 1

func snapshot() -> Dictionary:
    var persistent := {}
    for id in modes:
        if modes[id] != 0:
            persistent[id] = modes[id]
    return {"modes":persistent, "scanned":scanned.keys(), "outcomes":outcomes, "replies":replies,
        "chain":chain, "trigger":condition, "target":target, "blackout":blackout}

func restore(data: Dictionary) -> void:
    for id in data.get("scanned",[]):
        if devices.has(id):
            scanned[id] = true
    for id in data.get("replies",{}):
        var record: Dictionary = data.replies[id]
        var i := _resident(id)
        if i<0 or not devices.has(record.node): continue
        var choice := int(record.pick)
        if choice not in [0,1]: continue
        var kind: String = THREADS[i][choice+2][2]
        if devices[record.node].kind!=kind: continue
        if kind=="person" and record.node!=Residents.profile(i).contact: continue
        replies[id]={"pick":choice,"node":record.node}
    for key in data.get("outcomes",{}):
        var i := int(key)
        var choice := int(data.outcomes[key])
        if i >= 0 and i < clues.size() and choice >= 0 and choice < 3:
            outcomes[str(i)] = choice
            story_resolved.emit(i,choice)
    for id in data.get("modes",{}):
        _set_mode(id,int(data.modes[id]))
    for step in data.get("chain",[]):
        if step is Dictionary and devices.has(step.get("id","")) and int(step.get("mode",-1)) in [0,1,2,3]:
            chain.append({"id":step.id,"mode":int(step.mode)})
    condition = clampi(int(data.get("trigger",0)),0,TRIGGERS.size()-1)
    if devices.has(data.get("target","")):
        target = str(data.target)
    blackout = bool(data.get("blackout",false))
    if blackout:
        power_changed.emit(true)
