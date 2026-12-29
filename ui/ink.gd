extends Control
## Shared vector artwork, bidirectional type and glyphs. Coordinates in canvas units.
const MINT := Color("5af4d0")
const GOLD := Color("ffc078")
const RED := Color("ff7465")
const WHITE := Color("f1f8fa")
const SLATE := Color("98b5c0")
const INK := Color("07121d")
const INK_2 := Color("102432")
const DARK := Color(.012,.034,.062,.89)
const LIGHT_EDGE := Color(.78,.925,.965,.16)
const HE := preload("res://ui/fonts/Heebo.ttf")
const EN := preload("res://ui/fonts/SpaceGrotesk.ttf")
const SYM := preload("res://ui/fonts/Symbols.ttf")
var medium: FontVariation
var bold: FontVariation
var number: FontVariation
var game
var _styles := {}

# Compress the offshore strip and keep peripheral devices inside the bezel.
func on_chart(at: Vector3) -> Vector2:
    var x:=at.x if at.x>=-116. else maxf(-151.,-116.+(at.x+116.)*.199)
    return Vector2(minf(x,151.),clampf(at.z,-151.,151.))

func setup(owner_game) -> void:
    game = owner_game
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layout_direction = Control.LAYOUT_DIRECTION_LTR
    medium = _font(HE,480)
    bold = _font(HE,740)
    number = _font(EN,650)
    clip_contents = false

func _font(base: Font, weight: int) -> FontVariation:
    var f := FontVariation.new()
    f.base_font = base
    var tag := TextServerManager.get_primary_interface().name_to_tag("weight")
    f.variation_opentype = {tag:weight}
    f.fallbacks = [SYM]
    return f

func px(t: String, sz: int, face: Font = null) -> float:
    if not face: face = medium
    return face.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x

func label(t: String, x: float, y: float, sz: int, col := WHITE,
        face: Font = null, align := 1, limit := 0., shadow := false) -> void:
    if t.is_empty(): return
    if not face: face = medium
    var w := px(t,sz,face)
    if limit>0 and w>limit:
        sz = maxi(13,floori(sz*limit/w))
        w = px(t,sz,face)
        if w > limit:
            while t.length()>1 and w>limit:
                t=t.left(t.length()-1)
                w=px(t+"…",sz,face)
            t+="…"
    var p := Vector2(x-w*float(align)*.5,y+(face.get_ascent(sz)-face.get_descent(sz))*.5).round()
    if shadow:
        draw_string_outline(face,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,4,Color(.003,.018,.031,.65))
    draw_string(face,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func right(t: String, x: float, y: float, sz: int, col := WHITE, face: Font=null, limit:=0., shadow:=false) -> void:
    label(t,x,y,sz,col,face,2,limit,shadow)

func left(t: String, x: float, y: float, sz: int, col := WHITE, face: Font=null, limit:=0., shadow:=false) -> void:
    label(t,x,y,sz,col,face,0,limit,shadow)

func prose(t: String, x: float, y: float, w: float, sz: int, col:=WHITE, lines:=4) -> float:
    var current := ""
    var used := 0
    for word in t.split(" "):
        var joined := current+" "+word if current!="" else word
        if px(joined,sz)>w and not current.is_empty():
            if used == lines-1:
                current+="…"
                break
            right(current,x,y,sz,col,medium,w)
            y+=sz*1.31
            used+=1
            current=word
        else:
            current=joined
    if not current.is_empty():
        right(current,x,y,sz,col,medium,w)
        y+=sz*1.31
    return y

func box(rect: Rect2, fill: Color, radius:=8, border:=Color.TRANSPARENT, stroke:=1) -> void:
    var id := str(fill.to_rgba32())+"-"+str(radius)+"-"+str(border.to_rgba32())+"-"+str(stroke)
    if not _styles.has(id):
        var style := StyleBoxFlat.new()
        style.bg_color = fill
        style.corner_detail=12
        style.set_corner_radius_all(radius)
        if border.a>0.:
            style.border_color=border
            style.set_border_width_all(stroke)
        _styles[id]=style
    draw_style_box(_styles[id],rect)

func line(a: Vector2, b: Vector2, col: Color, weight:=1.5) -> void:
    draw_line(a,b,col,weight,true)

func circle(p: Vector2, r: float, col: Color, thickness:=1.7) -> void:
    draw_circle(p,r,col,false,thickness,true)

func path(points: Array, pos: Vector2, scale_px: float, color: Color, weight:=1.65) -> void:
    var vertices := PackedVector2Array()
    for i in range(0,points.size()-1,2):
        vertices.push_back(pos+Vector2(points[i],points[i+1])*scale_px)
    draw_polyline(vertices,color,weight,true)

func brackets(p: Vector2, extent: Vector2, gap: float, col: Color, weight:=2.) -> void:
    for v in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
        var c: Vector2 = p+v*extent
        line(c,c-Vector2(v.x*gap,0),col,weight)
        line(c,c-Vector2(0,v.y*gap),col,weight)

func pill(t: String, x: float, y: float, fill:=DARK, ink:=WHITE, sz:=17) -> float:
    var w := maxf(30.,px(t,sz,number)+17.)
    box(Rect2(x,y-14,w,28),fill,7,Color(ink,.39))
    label(t,x+w*.5,y-.5,sz,ink,number)
    return w

func icon(kind: String, p: Vector2, extent: float, col: Color, weight:=1.9) -> void:
    var k := extent/24.
    var o := p-Vector2(12.,12.)*k
    var strokes: Array = []
    match kind:
        "person","profile":
            circle(o+Vector2(12,7)*k,4*k,col,weight)
            strokes=[[4,21,4,18,7,15,17,15,20,18,20,21]]
        "chat":
            strokes=[[2,4,22,4,22,17,13,17,7,22,7,17,2,17,2,4],[6,9,18,9],[6,13,14,13]]
        "camera":
            strokes=[[2,6,15,6,15,18,2,18,2,6],[15,10,22,7,22,17,15,14]]
        "drone":
            strokes=[[5,5,19,19],[19,5,5,19]]
            for x in [5,19]:
                for y in [5,19]:
                    circle(o+Vector2(x,y)*k,3.1*k,col,weight)
        "car":
            strokes=[[3,19,2,13,5,5,19,5,22,13,21,19,3,19],[4,11,20,11],
                [5,14,8,15],[19,14,16,15],[5,19,5,22],[19,19,19,22]]
        "lamp":
            strokes=[[8,17,8,15,5,11,5,7,8,3,16,3,19,7,19,11,16,15,16,17,8,17],[9,21,15,21]]
        "traffic":
            strokes=[[6,2,18,2,18,22,6,22,6,2]]
            for y in [6,12,18]: draw_circle(o+Vector2(12,y)*k,k*1.7,col)
        "shutter","lift","barrier":
            strokes=[[3,21,3,3,21,3,21,21],[6,7,18,7],[6,11,18,11],[6,15,18,15]]
        "billboard","screen":
            strokes=[[2,4,22,4,22,17,2,17,2,4],[12,17,12,21],[7,21,17,21]]
        "speaker":
            strokes=[[3,9,7,9,13,4,13,20,7,15,3,15,3,9],[16,8,18,10,18,14,16,16],[19,5,22,9,22,15,19,19]]
        "case":
            strokes=[[2,20,2,5,10,5,12,8,22,8,22,20,2,20],[3,11,21,11]]
        "pin":
            circle(o+Vector2(12,9)*k,3*k,col,weight)
            strokes=[[12,22,5,13,4,8,6,4,10,2,14,2,18,4,20,8,19,13,12,22]]
        "map":
            strokes=[[2,6,9,3,15,6,22,3,22,18,15,21,9,18,2,21,2,6],[9,3,9,18],[15,6,15,21]]
        "link":
            strokes=[[11,7,15,3,19,3,21,5,21,9,17,13],[13,17,9,21,5,21,3,19,3,15,7,11],[8,16,16,8]]
        "pulse":
            strokes=[[2,12,7,12,10,3,14,21,17,12,22,12]]
        "play":
            strokes=[[6,3,21,12,6,21,6,3]]
        "power":
            draw_arc(p,9*k,-1.05,4.19,28,col,weight,true)
            strokes=[[12,1,12,11]]
        "chase":
            strokes=[[2,20,22,20],[5,17,6,10,9,7,15,7,18,10,19,17,5,17],[4,5,2,3],[12,4,12,1],[20,5,22,3]]
        "settings","signal":
            strokes=[[3,5,7,5],[12,5,21,5],[3,12,13,12],[18,12,21,12],[3,19,5,19],[10,19,21,19]]
            for q in [Vector2(9,5),Vector2(16,12),Vector2(8,19)]:
                circle(o+q*k,2.4*k,col,weight)
        "undo","back":
            strokes=[[8,4,2,10,8,16],[3,10,16,10,21,14,21,17,18,20,12,20]]
        "focus":
            brackets(p,Vector2.ONE*k*9,5*k,col,weight)
            circle(p,3*k,col,weight)
        "timer":
            circle(p,9*k,col,weight)
            strokes=[[12,6,12,13,16,15]]
        "add":
            strokes=[[3,12,21,12],[12,3,12,21]]
        "exit":
            strokes=[[10,3,3,3,3,21,10,21],[9,12,21,12],[16,7,21,12,16,17]]
        "pad":
            strokes=[[3,10,6,6,18,6,21,10,23,19,19,19,16,15,8,15,5,19,1,19,3,10],[6,11,10,11],[8,9,8,13],[15,12,17,12],[18,10,19,10]]
        "swap":
            strokes=[[2,7,20,7,16,3],[22,17,4,17,8,21]]
        _:
            circle(p,9*k,col,weight)
            strokes=[[9,9,10,7,14,7,15,10,12,13,12,14],[12,16,12,18]]
    for stroke in strokes:
        path(stroke,o,k,col,weight)
