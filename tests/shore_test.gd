extends SceneTree
## Catch gaps, inverted faces and large surf triangles at changes of density.
const Water = preload("res://coast/sea_mesh.gd")
const Swell = preload("res://coast/swell.gd")
var errors:=0

func check(ok: bool, message: String) -> void:
    if ok: return
    errors+=1
    if errors<4: push_error(message)

func _check_motion() -> void:
    var pos := Vector2(-152.,-11.)
    var forward := Vector2.from_angle(-1.17)
    var lowest := INF
    var highest := -INF
    for frame in 360:
        var t := frame/24.
        var calm := Swell.surface(pos,t,false)
        var storm := Swell.surface(pos,t,true)
        lowest=minf(calm,lowest)
        highest=maxf(calm,highest)
        check(absf(storm-Swell.SEA_LEVEL)<.47,"Water rose past the mesh bounds")
        check(absf(storm-Swell.SEA_LEVEL)>=absf(calm-Swell.SEA_LEVEL),"Rain should steepen the swell")
        var pose := Swell.motion(pos,forward,t,true,1.226)
        var reverse := Swell.motion(pos,-forward,t,true,1.226)
        check(pose.is_equal_approx(reverse*Vector3(-1,1,-1)),"Hull attitude follows the heading")
        check(absf(pose.x)<.17 and absf(pose.z)<.08,"Excessive heel at the mooring")
    check(highest-lowest>.29,"Insufficient offshore displacement")
    check(Swell.surface(Vector2(-400.,0.),3.,true)==Swell.SEA_LEVEL,"Distant sea must meet the horizon")

func _check_horizon() -> void:
    var scene := Node3D.new()
    preload("res://coast/port.gd").new().build(scene,ShaderMaterial.new(),ShaderMaterial.new())
    var total := 0
    for group: MeshInstance3D in scene.get_children():
        check(group.mesh.get_surface_count()==1,"The distant port must batch each region")
        check(group.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Distant hull in shadow pass")
        var data := group.mesh.surface_get_arrays(0)
        var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
        var colours: PackedColorArray = data[Mesh.ARRAY_COLOR]
        total+=vertices.size()/3
        for i in range(0,vertices.size(),3):
            var area := (vertices[i+1]-vertices[i]).cross(vertices[i+2]-vertices[i]).length_squared()
            check(is_finite(area) and area>.000001,"Degenerate triangle on "+group.name)
            check(colours[i].a==colours[i+1].a and colours[i].a==colours[i+2].a,"Split material flag")
    check(scene.get_child_count()==3 and total<30000,"Keep the distant town and port in three compact meshes")
    scene.free()

func _init() -> void:
    _check_motion()
    _check_horizon()
    var mesh:=Water.create()
    var data:=mesh.surface_get_arrays(0)
    var p: PackedVector3Array=data[Mesh.ARRAY_VERTEX]
    var ids: PackedInt32Array=data[Mesh.ARRAY_INDEX]
    var area:=0.
    var longest:=0.
    var open: Dictionary[int,bool]={}
    for i in range(0,ids.size(),3):
        var a:=p[ids[i]]
        var b:=p[ids[i+1]]
        var c:=p[ids[i+2]]
        var twice:=-(b-a).cross(c-a).y
        check(twice>0.,"Water surface must face up")
        area+=twice*.5
        if a.x>-117.3 and absf(a.z)<148.:
            longest=maxf(longest,maxf(maxf(a.distance_to(b),b.distance_to(c)),c.distance_to(a)))
        # Remove each interior edge with the same indices in reverse order.
        for j in 3:
            var start:=ids[i+j]
            var end:=ids[i+(j+1)%3]
            if not open.erase((end<<32)|start): open[(start<<32)|end]=true
    for key in open:
        var a:=p[key>>32]
        var b:=p[key&0xffffffff]
        var end: bool=a.z==b.z and absf(a.z)==1090.
        var side: bool=a.x==b.x and a.x in [Water.SHORE,Water.SHORE-1420.]
        check(end or side,"Unpaired edge inside the water")
    check(absf(area-1420.*2180.)<1.,"Incomplete sea plane")
    check(longest>0. and longest<.48,"Surf resolution along playable beach")
    check(ids.size()<420000,"Keep high resolution localized to the shoreline")
    print("SURF  |  ",ids.size()/3," triangles · longest edge %.2f m · errors = "%longest,errors)
    quit(1 if errors else 0)
