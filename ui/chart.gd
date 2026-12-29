extends RefCounted
## A common orthographic street chart for the rotating radar and the phone.
## Build once from the city's static shapes, then move the crop, never the
## texture. World X points east and world Z points south on both maps.
const Streets = preload("res://world/streets.gd")
const METRES := 352.
const SCALE := 4
const PIXELS := int(METRES)*SCALE
const LAND := Color("162833")
const ROAD := Color("5a7179")
const WALK := Color("384d57")
const KERB := Color("81939a")
const SEA := Color("113b51")
const FORESHORE := Color("796f5c")
const MARKET := Color("526467")
const WHITEWASH := Color("4c6672")
const ROOF := Color("2e434f")
const SHADE := Color("0f1f29")
const SEGMENTS := 72

var texture: Texture2D
var _circle := PackedVector2Array()

func build(city: Node3D) -> void:
    var chart := raster(city)
    chart.generate_mipmaps()
    texture = ImageTexture.create_from_image(chart)
    _circle.resize(SEGMENTS)
    for i in SEGMENTS:
        _circle[i]=Vector2.from_angle(TAU*i/SEGMENTS)

static func _paint(chart: Image, x: float, z: float, w: float, h: float, ink: Color) -> void:
    var start := Vector2i(((Vector2(x,z)+Vector2.ONE*METRES*.5)*SCALE).round())
    var end := Vector2i(((Vector2(x+w,z+h)+Vector2.ONE*METRES*.5)*SCALE).round())
    var region := Rect2i(start,end-start).intersection(Rect2i(0,0,PIXELS,PIXELS))
    if region.has_area(): chart.fill_rect(region,ink)

static func raster(city: Node3D) -> Image:
    var chart := Image.create(PIXELS,PIXELS,false,Image.FORMAT_RGB8)
    chart.fill(LAND)
    # Dredged channel, beach, boardwalk and pedestrian street.
    _paint(chart,-176.,-176.,61.,352.,SEA)
    _paint(chart,-134.,-176.,19.,352.,Color("124457"))
    _paint(chart,-123.,-176.,8.,352.,Color("185467"))
    _paint(chart,-115.,-176.,8.,352.,FORESHORE)
    _paint(chart,-115.,-176.,.55,352.,Color("b8b7a2"))
    _paint(chart,-107.,-176.,5.5,352.,MARKET)
    _paint(chart,-100.,-176.,25.,352.,WALK)
    _paint(chart,-92.,-176.,9.,352.,MARKET)
    for x in Streets.XS:
        _paint(chart,x-8.75,-176.,17.5,352.,WALK)
    for z in Streets.ZS:
        _paint(chart,-68.,z-8.75,244.,17.5,WALK)
    # Curb outlines sit below all road fills so junctions stay open.
    for edge in [true,false]:
        var width := 12. if edge else 11.
        var ink := KERB if edge else ROAD
        for x in Streets.XS:
            _paint(chart,x-width*.5,-176.,width,352.,ink)
        for z in Streets.ZS:
            _paint(chart,-68.,z-width*.5,244.,width,ink)
    for x in Streets.XS:
        for z in Streets.ZS:
            for dash in range(-4,5):
                var offset := 4.7*dash
                _paint(chart,x-.22,z+32.+offset,.44,2.,KERB)
                _paint(chart,x+33.+offset,z-.22,2.,.44,KERB)
            for side in [-1.,1.]:
                for gap in range(-4,5,2):
                    _paint(chart,x+gap-.5,z+side*7.5-.69,1.,1.38,KERB)
                    if side>0. or x!=Streets.XS[0]:
                        _paint(chart,x+side*7.5-.69,z+gap-.5,1.38,1.,KERB)
    # Street-facing volumes and covered stalls, projected from their real
    # extents. Omit railings, overhead wires, benches and the slab itself.
    for body in city.get_children():
        if not body is StaticBody3D or not body.name.begins_with("Structure_"): continue
        for col in body.get_children():
            if not col is CollisionShape3D or not col.shape is BoxShape3D: continue
            var size: Vector3 = col.shape.size
            var bounds: AABB = col.transform*AABB(-size*.5,size)
            var a := bounds.position
            var extent := bounds.size
            if a.y>4.25 or bounds.end.y<2.5 or minf(extent.x,extent.z)<2.5: continue
            _paint(chart,a.x+.49,a.z+.72,extent.x,extent.z,SHADE)
            _paint(chart,a.x,a.z,extent.x,extent.z,WHITEWASH)
            var fill := ROOF if a.x> -72. else Color("223743")
            _paint(chart,a.x+.49,a.z+.49,extent.x-.98,extent.z-.98,fill)
    return chart

static func uv(world: Vector2) -> Vector2:
    return world/METRES+Vector2(.5,.5)

func draw_radar(canvas: Control, at: Vector2, yaw: float, screen: Vector2, radius: float, scale: float) -> void:
    var ring := Transform2D(0.,Vector2.ONE*radius,0.,screen)*_circle
    var reach := radius/scale/METRES
    var sample := Transform2D(-yaw,Vector2.ONE*reach,0.,uv(at))*_circle
    canvas.draw_polygon(ring,PackedColorArray([Color.WHITE]),sample,texture)

func draw_phone(canvas: Control, area: Rect2) -> void:
    var corner := Vector2.ONE*(METRES-320.)*.5*SCALE
    canvas.draw_texture_rect_region(texture,area,Rect2(corner,Vector2.ONE*320.*SCALE))
