extends RefCounted
## Autosaves keep a previous complete snapshot in case a write is interrupted.
const VERSION := 1
var file_path := "user://harbour_v1.json"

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
    if not grid.get("scanned",[]) is Array or not grid.get("chain",[]) is Array:
        return {}
    if not grid.get("modes",{}) is Dictionary or not grid.get("outcomes",{}) is Dictionary:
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
