extends RefCounted
## Autosaves keep a previous complete snapshot in case a write is interrupted.
const VERSION := 1
const DEFAULT_PATH := "user://harbour_v1.json"
var file_path := DEFAULT_PATH

static func _number(value: Variant) -> bool:
    return (value is int or value is float) and is_finite(float(value))

static func _index(value: Variant, maximum: int) -> bool:
    return _number(value) and value >= 0 and value <= maximum and int(value)==value

static func _valid_progress(progress: Variant) -> bool:
    if not progress is Dictionary: return false
    if not _number(progress.get("time",0)) or not _number(progress.get("yaw",0)): return false
    if not progress.get("parked",{}) is Dictionary: return false
    if not progress.get("in_car","") is String: return false
    if progress.has("feet"):
        if not progress.feet is Array or progress.feet.size()!=3: return false
        for n in progress.feet:
            if not _number(n): return false
    return true

static func _valid_settings(settings: Dictionary) -> bool:
    for key in ["keys","pad"]:
        var assignments = settings.get(key,{})
        if not assignments is Dictionary: return false
        for code in assignments.values():
            if not _index(code,14 if key=="pad" else 0x1ffffff): return false
    return true

static func _valid_grid(grid: Dictionary) -> bool:
    if not grid.get("scanned",[]) is Array or not grid.get("chain",[]) is Array:
        return false
    if not grid.get("modes",{}) is Dictionary or not grid.get("outcomes",{}) is Dictionary:
        return false
    if not _index(grid.get("trigger",0),4) or not grid.get("blackout",false) is bool:
        return false
    if not grid.get("target","") is String: return false
    for id in grid.get("scanned",[]):
        if not id is String: return false
    for key in grid.get("outcomes",{}):
        if not str(key).is_valid_int() or not _index(grid.outcomes[key],2): return false
    if not grid.get("replies",{}) is Dictionary: return false
    for id in grid.get("replies",{}):
        var response = grid.replies[id]
        if not id is String or not response is Dictionary: return false
        if not _index(response.get("pick"),1) or not response.get("node") is String: return false
    for mode in grid.get("modes",{}).values():
        if not _index(mode,3): return false
    for step in grid.get("chain",[]):
        if not step is Dictionary or not step.get("id") is String or not _index(step.get("mode"),3):
            return false
    return true

func _read_candidate(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var contents := FileAccess.get_file_as_string(path)
    var json := JSON.new()
    if json.parse(contents) != OK or not json.data is Dictionary:
        return {}
    var data: Dictionary = json.data
    if data.get("version") != VERSION:
        return {}
    var grid = data.get("grid")
    if not grid is Dictionary or not data.get("settings") is Dictionary:
        return {}
    if not _valid_grid(grid) or not _valid_settings(data.settings) or not _valid_progress(data.get("progress",{})):
        return {}
    return data

func read() -> Dictionary:
    var current := _read_candidate(file_path)
    if current.is_empty():
        current = _read_candidate(file_path + ".previous")
    return current

func write(signals: Dictionary, settings: Dictionary, progress: Dictionary) -> bool:
    var data := {"version":VERSION, "grid":signals, "settings":settings, "progress":progress}
    var tmp := file_path + ".new"
    var file := FileAccess.open(tmp,FileAccess.WRITE)
    if file == null:
        return false
    file.store_string(JSON.stringify(data))
    file.flush()
    file.close()
    if _read_candidate(tmp).is_empty():
        return false
    var path := ProjectSettings.globalize_path(file_path)
    if not _read_candidate(file_path).is_empty():
        if DirAccess.copy_absolute(path,path+".previous") != OK:
            return false
    return DirAccess.rename_absolute(path+".new",path) == OK
