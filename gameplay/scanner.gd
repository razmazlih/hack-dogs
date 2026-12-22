extends RefCounted
## Select in screen space. Explicit cycling pins a moving target until the player looks away.
var grid
var aimed := ""
var candidates: Array[String] = []
var points := {}
var _lock := ""
var _seen := ""
var _dwell := 0.
var _refresh := 0.
signal found(id: String)

func _init(data) -> void:
    grid = data

func release() -> void:
    _lock=""
    _seen=""
    aimed=""
    _dwell=0.
    _refresh=0.

func cycle(delta: int) -> void:
    if candidates.is_empty(): return
    var index := candidates.find(aimed)
    aimed = candidates[posmod(index+delta,candidates.size())]
    _lock = aimed
    _dwell = 0.

func watch(id: String) -> void:
    _lock = id
    aimed = id
    _refresh=0.

func survey(dt: float, cam: Camera3D, canvas: Vector2, scanning: bool, exclude: String, force:=false) -> void:
    _refresh -= dt
    if _refresh > 0 and not force:
        _try_scan(scanning,dt)
        return
    _refresh = .025 if scanning else .054
    var middle := canvas*.5
    var scores := {}
    var source := cam.global_position
    var view := -cam.global_basis.z
    var radius := 69.0 if scanning else 27.0
    var half_width := canvas.x*.48
    var half_height := canvas.y*.445
    points.clear()
    candidates.clear()
    for id in grid.devices:
        if id == exclude: continue
        var at: Vector3 = grid.locate(id)
        var offset := at-source
        var far := offset.length_squared()
        var reach:=108. if scanning and id=="camera_ferry" else radius
        if far>reach*reach and id!=grid.target: continue
        if offset.dot(view)<.25: continue
        var point := cam.unproject_position(at)
        var delta := point-middle
        if absf(delta.x)>half_width or absf(delta.y)>half_height: continue
        var score := delta.length()/canvas.y
        if not scanning and score>.308 and id!=grid.target: continue
        if not scanning and id!=grid.target:
            # Normal view respects solid walls. The scanner deliberately sees through them.
            var ray := PhysicsRayQueryParameters3D.create(source,at-offset.normalized()*.33,1)
            if not cam.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
                continue
        var priority := score+sqrt(far)*.0049
        if id==grid.target: priority-=.091
        if grid.devices[id].kind=="person":
            priority-=.042
        if id=="person_00" and not grid.scanned.has(id):
            priority-=.091
        points[id]=point
        scores[id]=priority
        candidates.append(id)
    candidates.sort_custom(func(a,b):return scores[a]<scores[b])
    if _lock!="" and not points.has(_lock):
        _lock=""
    if not _lock.is_empty():
        aimed=_lock
    elif not candidates.is_empty():
        var next := candidates[0]
        if not scores.has(aimed) or scores[aimed]-scores[next]>.019:
            aimed=next
    else:
        aimed=""
    _try_scan(scanning,dt)

func _try_scan(scanning: bool, dt: float) -> void:
    if not scanning or aimed!=_seen:
        _dwell=0.
        _seen=aimed
    if scanning and aimed!="" and not grid.scanned.has(aimed):
        _dwell+=dt
        if _dwell>=.18:
            grid.inspect(aimed)
            found.emit(aimed)
