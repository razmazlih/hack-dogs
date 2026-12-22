extends SceneTree
## Catch gaps, inverted faces and large surf triangles at changes of density.
const Water = preload("res://coast/sea_mesh.gd")
var errors:=0

func check(ok: bool, message: String) -> void:
    if ok: return
    errors+=1
    if errors<4: push_error(message)

func _init() -> void:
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
