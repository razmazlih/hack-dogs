extends RefCounted
## Interiors of the nine shuttered shops in the industrial quarter. Workbenches,
## walls and hoists stay within the architectural footprints in Districts._garage.
## The centre lane stays open from the moving roller to the back wall.
const Geometry = preload("res://world/geometry.gd")
const Devices = preload("res://world/devices.gd")
const AUTO := 12
const PARTS := 13
const ELECTRIC := 14
const SHUTTERS := 15
const BLACK := Color("181d21")
const INK := Color("263039")
const SLATE := Color("485664")
const BARE := Color("a5a8a9")
const CHALK := Color("e4dac1")
const PAPER := Color("fff3d5")
const CARTON := Color("b88758")
const ROPE_COLOUR := Color("d9b985")
const COPPER := Color("b97546")
const SIGNAL := Color("efb947")
const RED := Color("b73f2a")
const BLUE := Color("275887")
const TURQUOISE := Color("34968b")
const WARM := Color("ffb368")
const CYAN := Color("61d7ee")
const REACH := 38
var g: Geometry
var d: Devices
var trade: int
var den: bool
var line: Color
var paint: Color
var half: float
var back: float
var variant: int

func dress(builder: Geometry, devices: Devices, width: float, depth: float, tile: int) -> void:
	g = builder
	d = devices
	trade = tile
	var centre := g.frame.origin
	den = absf(centre.x+46.65)<.1 and centre.z<99.
	variant = int(centre.x>60.)+int(centre.x>100.)+int(centre.z>99.)
	if trade==ELECTRIC: variant = int(centre.x>0.)
	half = width*.5-.24
	back = depth*.5-.24
	paint = [Color("2e536b"),Color("843a30"),Color("335354"),Color("396375")][trade-AUTO]
	line = [SIGNAL,Color("e18b4a"),SIGNAL,Color("8cd6d9")][trade-AUTO]
	if den:
		paint = Color("203342")
		line = Color("578e95")
	_library()
	_floor()
	_shell()
	_ceiling()
	for side: int in [-1,1]:
		var bench := Vector3(side*width*.31,0,-depth*.195)
		g.shade(bench+Vector3.UP*.014,2.68,5.82,.67)
		# The worktop faces across the aisle. Local +Z is its drawer side.
		g.push(bench,-side*PI/2.)
		if trade==AUTO and side<0:
			_scissors()
		else:
			_cabinet(side)
		g.push(Vector3.UP*1.09)
		if den:
			_computers(side)
		elif trade==PARTS:
			_stock(side)
		elif trade==AUTO:
			if side<0: _service_lift()
			else: _wheels()
		elif trade==SHUTTERS:
			_blinds(side)
		else:
			_electrics(side)
		g.pop()
		g.pop()
	g.push(Vector3(0,0,-back))
	if den:
		_control_wall()
	else:
		_tools()
	g.pop()

func _library() -> void:
	if not g._meshes.has("conduit"):
		var tube := CylinderMesh.new()
		tube.radial_segments = 6
		tube.rings = 0
		tube.height = 1.
		tube.cap_top = false
		tube.cap_bottom = false
		g._meshes["conduit"] = tube
		# Square shoulder, rolled bead and an open centre visible through the stack.
		g._meshes["casing"] = _tyre()
		var panel := ShaderMaterial.new()
		panel.shader = Shader.new()
		panel.shader.code = """
shader_type spatial;
void fragment() {
	vec2 p = UV*vec2(72.,27.);
	float d = length(fract(p)-.5);
	float fade = smoothstep(.14,.85,fwidth(p.x));
	float holes = mix(smoothstep(.13,.23,d),.896,fade);
	vec3 paint = vec3(.217,.251,.279)*(.36+.64*holes);
	ALBEDO = OUTPUT_IS_SRGB ? paint : pow(paint,vec3(2.2));
	ROUGHNESS = .711;
}
"""
		g.materials["pegboard"] = panel

func _box(p: Vector3, span: Vector3, tint: Color, turn := Basis.IDENTITY) -> void:
	g.box(p,span,tint,"alloy",turn,REACH)

func _block(p: Vector3, span: Vector3, tint: Color, turn := Basis.IDENTITY) -> void:
	g.box(p,span,tint,"plain",turn,REACH)

func _disc(p: Vector3, diameter: float, height: float, tint: Color, turn := Basis.IDENTITY) -> void:
	g.round_post(p,diameter,height,tint,"alloy",turn,REACH)

func _tube(a: Vector3, b: Vector3, size: float, tint: Color) -> void:
	var turn := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	g._add("conduit","alloy",a.lerp(b,.5),Vector3(size,a.distance_to(b),size),tint,turn,REACH)

func _wire(a: Vector3, b: Vector3, sag: float, size: float, tint: Color) -> void:
	var p := a
	for j in range(1,9):
		var u := j/8.
		var next := a.lerp(b,u)-Vector3.UP*4.*u*(1.-u)*sag
		_tube(p,next,size,tint)
		p = next

func _lit(p: Vector3, span: Vector3) -> void:
	g.box(p,span,PAPER,"glow",Basis.IDENTITY,REACH)

func _floor() -> void:
	# A skim of screed above the existing pavers, with oil shadows, expansion
	# joints and short strips of broken paint beside the tyre tracks.
	g.box(Vector3(0,-.015,0),Vector3(2.*half,.064,2.*back+.42),Color("99968b") if not den else Color("606970"),"cement",Basis.IDENTITY,REACH)
	for i in range(-2,3):
		var z := i*2.92
		_block(Vector3(0,.018,z),Vector3(half*2.,.002,.014),INK)
		_block(Vector3(i*3.25,.018,0),Vector3(.014,.002,back*2.),INK)
	for side: int in [-1,1]:
		var lane := 2.288*side
		for j in 8:
			var stripe := Vector3(lane,.021,back-1.-1.5*j)
			_block(stripe,Vector3(.084,.004,1.434-.062*absf(sin(j))),line)
			if j%2==0:
				_block(stripe+Vector3(.224*side,0,.441),Vector3(.443,.005,.063),line)
		for j in 12:
			var patch := Vector3(side*(1.03+.084*sin(j*.74)),.012,-4.2+j*.91)
			g.shade(patch,.216+.103*absf(sin(j)),1.21,.126)
		g.shade(Vector3(side*1.02,.011,-1.76),1.54,1.09,.167)
		g.shade(Vector3(side*1.13,.011,-1.58),.648,.527,.232)
		for k in 3:
			var p := Vector3(side*(half-1.63),.027,k*3.94-3.86)
			_box(p,Vector3(.322,.016,1.046),SLATE)
			for j in 10:
				_box(p+Vector3(0,.01,j*.091-.41),Vector3(.279,.009,.057),BLACK)
	# A slotted steel sill just inside the shutter's travel.
	_box(Vector3(0,.026,back-.108),Vector3(5.54,.015,.138),SLATE)

func _shell() -> void:
	# Belt courses and trunking wrap the inside perimeter without crossing the door.
	for i in 4:
		var width := 2.*half if i%2==0 else 2.*back
		var yaw := i*PI*.5
		var edge := back if i%2==0 else half
		g.push(-Basis(Vector3.UP,yaw).z*edge,yaw)
		if i==2:
			for side in [-1,1]:
				g.push(Vector3(side*(half*.5+1.41),0,0))
				_dado(half-2.82)
				g.pop()
		else:
			_dado(width)
		if i%2:
			for j in [-1,0,1]:
				var post := Vector3(j*back*.712,0,.079)
				g.box(post+Vector3.UP*1.849,Vector3(.338,3.698,.158),Color("bfb7a4"),"cement",Basis.IDENTITY,REACH)
				_block(post+Vector3.UP*.622,Vector3(.342,1.244,.174),paint)
				for k in 4:
					_block(post+Vector3(0,.38+.16*k,.089),Vector3(.305,.084,.018),line,Basis(Vector3.BACK,.314))
			for h in [2.84,3.033,3.124]:
				_tube(Vector3(-back,h,.159),Vector3(back,h,.159),.062 if h>3 else .109,RED if h<3 else BARE)
			for j in [-3,-2,-1,0,1,2,3]:
				_box(Vector3(j*2.,2.989,.168),Vector3(.069,.459,.138),SLATE)
			_wall_box()
			_safety()
		g.pop()

func _dado(width: float) -> void:
	_block(Vector3(0,.683,.013),Vector3(width,1.366,.026),paint)
	_block(Vector3(0,1.374,.017),Vector3(width,.092,.033),line)
	_box(Vector3(0,.16,.032),Vector3(width,.279,.062),INK)
	_box(Vector3(0,1.506,.043),Vector3(width,.067,.082),SLATE)

func _wall_box() -> void:
	g.push(Vector3(2.87,1.275,0))
	_box(Vector3(0,.548,.112),Vector3(1.126,1.27,.208),INK)
	for side in [-1,1]:
		_box(Vector3(.28*side,.549,.219),Vector3(.536,1.23,.042),BARE)
		_box(Vector3(.082*side,.546,.256),Vector3(.025,.191,.026),BLACK)
		_tube(Vector3(.34*side,1.14,.14),Vector3(.34*side,1.76,.14),.045,INK)
		for k in 5:
			_box(Vector3(.28*side,.077+.046*k,.242),Vector3(.364,.021,.017),SLATE)
	_block(Vector3(.286,.84,.245),Vector3(.252,.214,.014),SIGNAL)
	_block(Vector3(.275,.872,.255),Vector3(.051,.088,.014),BLACK,Basis(Vector3.BACK,-.58))
	_block(Vector3(.302,.818,.255),Vector3(.051,.088,.014),BLACK,Basis(Vector3.BACK,-.58))
	g.pop()

func _ceiling() -> void:
	for k in [-1,0,1]:
		_box(Vector3(0,3.729,k*4.45),Vector3(2.*half,.141,.307),INK)
		_box(Vector3(0,3.648,k*4.45),Vector3(2.*half,.036,.363),SLATE)
	for side: int in [-1,1]:
		var x := (half*.495)*side
		_tube(Vector3(x,3.573,-back),Vector3(x,3.573,back),.053,BARE)
		for j in [-1,1]:
			var p := Vector3(x,3.383,j*2.69)
			_box(p,Vector3(.391,.137,2.372),SLATE)
			for c in [-1,1]:
				_tube(p+Vector3(0,0,.937*c),p+Vector3(0,.361,.937*c),.022,BARE)
				_lit(p+Vector3(.092*c,-.082,0),Vector3(.048,.041,2.227))
		var light := WARM if den and side<0 else Color("cce7fd")
		d.add_light(Vector3(x,2.91,-1.688),1.26 if den else 1.82,5.89,light)
	_box(Vector3(0,3.553,3.76),Vector3(2.935,.104,.22),SLATE)
	_lit(Vector3(0,3.486,3.76),Vector3(2.814,.054,.093))
	d.add_light(Vector3(0,3.127,3.76),.96 if den else 1.749,4.555,Color("d1e0dd"))

func _cabinet(side: int) -> void:
	_box(Vector3(0,.101,0),Vector3(4.828,.151,1.887),BLACK)
	for i in 4:
		var x := (i-1.5)*1.178
		var drawers := 4 if (i+side)%2==0 else 1
		for j in drawers:
			var height := .812/drawers
			var p := Vector3(x,.169+(j+.5)*height,.936)
			_box(p,Vector3(1.145,height-.014,.048),paint)
			_box(p+Vector3(0,height*.296,.042),Vector3(.751,.041,.068),BARE)
			_block(p+Vector3(-.441,-.016,.03),Vector3(.127,.042,.011),PAPER)
	for k in [-1,1]:
		_box(Vector3(2.411*k,.531,0),Vector3(.043,.789,1.778),paint)
		for j in 6:
			_box(Vector3(2.439*k,.421+.047*j,0),Vector3(.015,.022,.971),INK)
	_box(Vector3(0,.991,.981),Vector3(4.96,.046,.035),SLATE)

# A local power monitor for the desk displays. It follows the same circuit as
# the den's task lights, including the city's scripted loss of power.
static func _supply(light: Light3D, display: ShaderMaterial) -> void:
	display.set_shader_parameter("powered",light.visible)

func _screen(p: Vector3, span: Vector2, style: Color) -> void:
	if not g.materials.has("bench_display"):
		var material := ShaderMaterial.new()
		material.shader = Shader.new()
		material.shader.code = """
shader_type spatial;
render_mode specular_disabled;
uniform bool powered = true;
float noise(vec2 grid) {
	return fract(sin(dot(grid,vec2(44.31,168.17)))*7711.7);
}
float fine(float v,float size) {
	return 1.-smoothstep(size,size+max(.001,fwidth(v)),abs(v));
}
void fragment() {
	vec2 uv = UV;
	vec3 glow = vec3(.001,.005,.011);
	vec3 aqua = vec3(.068,.704,.791);
	vec3 amber = vec3(1.,.306,.062);
	if (COLOR.r>.5) {
		// Coastline, street grid, service alleys and three tracing pins.
		vec2 p = (uv-.5)*vec2(371.,295.);
		float shore = -116.+sin(p.y*.043)*3.6;
		vec2 roads = abs(mod(p+vec2(34.,33.),vec2(68.,66.))-vec2(34.,33.));
		vec2 lane = abs(roads-vec2(30.,29.));
		float blocks = smoothstep(6.,11.,min(roads.x,roads.y))*smoothstep(1.,2.5,min(lane.x,lane.y));
		float light = .17+noise(floor(p/6.))*.209;
		glow = vec3(.035,.117,.159)*(.6+blocks*light*3.);
		glow += aqua*.49*fine(min(roads.x,roads.y),.9);
		glow += aqua*.2*fine(min(lane.x,lane.y),.23);
		if (p.x<shore) glow = vec3(.009,.041,.058)+.062*aqua*fine(mod(p.x+p.y,8.)-4.,.22);
		glow += aqua*.67*fine(p.x-shore,1.3);
		float a = length(p-vec2(-88.,16.));
		float b = length(p-vec2(-46.,84.));
		float c = length(p-vec2(54.,-66.));
		float ring = min(min(a,b),c);
		glow += amber*(fine(ring-9.,1.)+fine(ring,2.));
		glow += .16*aqua*fine(mod(a-TIME*12.,71.),1.5);
	} else {
		vec3 tone = COLOR.g>.5 ? amber : aqua;
		glow += .24*tone*step(uv.y,.074);
		float x = uv.x;
		float y = uv.y;
		if (x<.39 && y>.14) {
			vec2 grid = floor(uv*vec2(64.,25.));
			float edge = .19+.19*noise(vec2(grid.y));
			glow += tone*step(x,edge)*step(.43,noise(grid))*step(.49,fract(y*25.));
		}
		if (x>.42 && y>.14) {
			vec2 chart = vec2(x*24.,y*11.);
			glow += tone*.133*fine(min(fract(chart.x),fract(chart.y)),.047);
			float wave = sin(x*27.+TIME*1.3)+.41*cos(x*63.+TIME*1.72);
			float signal = COLOR.g>.5 ? .46+.159*wave : .54+.199*smoothstep(.0,.32,wave);
			glow += tone*.89*fine(y-signal,.007);
			glow += tone*.36*step(.962-.233*noise(vec2(floor(x*27.))),y);
		}
	}
	ALBEDO = vec3(.017,.021,.031);
	ROUGHNESS = .627;
	EMISSION = powered ? glow*(1.14-.062*sin(uv.y*445.)) : vec3(.0);
}
"""
		if not d._lights.is_empty():
			var light: Light3D = d._lights[-1]
			light.visibility_changed.connect(_supply.bind(light,material))
		g.materials["bench_display"] = material
	g._add("face","bench_display",p,Vector3(span.x,span.y,1),style,Basis.IDENTITY,REACH)

func _computers(side: int) -> void:
	var tone := CYAN if side>0 else WARM
	var outer := -side*1.89
	# Articulated dual displays, cases, cooling vents and a soldering lamp.
	for k in [-1,1]:
		g.push(Vector3(.56*k,0,-.159),.17*side-.262*k)
		_box(Vector3(0,.022,0),Vector3(.419,.041,.281),BLACK)
		_box(Vector3(0,.328,-.037),Vector3(.077,.662,.086),SLATE)
		_box(Vector3(0,.533,.04),Vector3(1.028,.611,.066),BLACK)
		_screen(Vector3(0,.542,.077),Vector2(.978,.544),Color.GREEN if k==side else Color.BLUE)
		_lit(Vector3(.446,.246,.078),Vector3(.019,.009,.01))
		_wire(Vector3(.18,.382,-.01),Vector3(.067,.021,-.351),.066,.017,BLACK)
		g.pop()
	_block(Vector3(0,.011,.444),Vector3(1.762,.021,.727),INK)
	_box(Vector3(-.153,.042,.382),Vector3(.72,.049,.212),BLACK)
	for j in 4:
		for k in 13:
			_block(Vector3(-.467+.052*k,.071,.317+j*.045),Vector3(.045,.015,.037),SLATE if k<12 else tone)
	g._add("ball","alloy",Vector3(.469,.05,.408),Vector3(.105,.064,.144),SLATE,Basis.IDENTITY,REACH)
	_block(Vector3(.469,.079,.392),Vector3(.011,.011,.029),BLACK)
	_box(Vector3(outer,.361,-.094),Vector3(.433,.722,.684),BLACK)
	_box(Vector3(outer,.359,.248),Vector3(.387,.687,.011),SLATE)
	for k in 9:
		_box(Vector3(outer,.085+.044*k,.268),Vector3(.332,.022,.016),BLACK)
	for j in 4:
		_lit(Vector3(outer-.134+j*.081,.578,.268),Vector3(.024,.018,.021))
	_wire(Vector3(outer,.411,-.386),Vector3(.16,.099,-.536),.186,.022,BLACK)
	_wire(Vector3(outer,.338,-.386),Vector3(-.237,.071,-.459),.115,.014,RED)
	var foot := Vector3(-outer,.01,.247)
	_disc(foot,.301,.038,INK)
	var elbow := foot+Vector3(side*.171,.47,.074)
	var head := elbow+Vector3(-.36*side,.107,-.063)
	_tube(foot,elbow,.033,BARE)
	_tube(elbow,head,.036,SLATE)
	_disc(head,.189,.146,paint)
	_lit(head-Vector3.UP*.079,Vector3(.146,.019,.119))
	_cup(Vector3(-1.45*side,.004,.62),RED if side>0 else TURQUOISE)
	# A bench repair in progress. Keep the cable well clear of the keyboard.
	if side>0:
		var pcb := Vector3(-.708,.038,.439)
		_box(pcb,Vector3(.291,.022,.318),Color("27583c"))
		_box(pcb+Vector3.UP*.021,Vector3(.101,.021,.094),BLACK)
		for j in 7:
			for s in [-1,1]:
				var pin := pcb+Vector3(.098*s,.023,.036*(j-3))
				_box(pin,Vector3(.037,.014,.019),BARE if j%4 else COPPER)
		_wire(pcb+Vector3(-.122,.036,.023),Vector3(-1.101,.035,.321),.018,.012,RED)
		_tube(Vector3(-1.1,.041,.321),Vector3(-1.176,.038,.542),.038,INK)
		_tube(Vector3(-1.176,.038,.542),Vector3(-1.219,.027,.64),.014,BARE)
	else:
		_box(Vector3(.762,.031,.41),Vector3(.113,.029,.202),BLACK)
		_block(Vector3(.762,.047,.41),Vector3(.096,.006,.182),SLATE)
		_wire(Vector3(.762,.048,.308),Vector3(.723,.041,-.286),.015,.01,CHALK)
	for k in 4:
		_block(Vector3(1.333*side,.006+.009*k,.476),Vector3(.28,.009,.375),CHALK,Basis(Vector3.UP,.11*k))
	d.add_light(Vector3(.12,.769,.253),.729,2.867,tone)
	d.add_light(head+Vector3.DOWN*.151,.261,1.344,WARM)

func _cup(base: Vector3, colour: Color) -> void:
	_disc(base+Vector3.UP*.079,.118,.157,colour)
	_disc(base+Vector3.UP*.157,.107,.007,BLACK)
	_box(base+Vector3(.08,.087,0),Vector3(.04,.079,.026),colour)

func _control_wall() -> void:
	# The central 5.1 m are reserved for Play's interactive, wall-mounted console.
	# Den rear concrete z=90.58862, dark backer front z=90.502, outward normal -Z.
	_block(Vector3(0,1.74,.06),Vector3(5.104,3.193,.053),BLACK)
	for side: int in [-1,1]:
		_box(Vector3(2.598*side,1.738,.107),Vector3(.089,3.205,.13),SLATE)
		_box(Vector3(0,1.738+1.589*side,.107),Vector3(5.18,.079,.124),SLATE)
		for h in [1.537,2.91]:
			_lit(Vector3(2.599*side,h,.18),Vector3(.039,.447,.017))
		for k in 3:
			_wire(Vector3(side*2.57,3.215-k*.047,.125),Vector3(side*(half-.72),3.429,.148),.052+k*.092,.026,[SLATE,COPPER,BLACK][k])
		g.push(Vector3(side*(half-.886),0,.097))
		_rack()
		g.pop()
	# Warm festoon lighting over the photograph board and the map cable trough.
	for s in [-1,1]:
		var previous := Vector3(2.766*s,3.612,.35)
		for k in range(1,12):
			var f := k/11.
			var here := Vector3(s*(2.766+4.287*f),3.612-.312*sin(f*PI),.35)
			_tube(previous,here,.022,BLACK)
			previous = here
			if k%2:
				_disc(here-Vector3.UP*.041,.069,.093,INK)
				g._add("ball","glow",here-Vector3.UP*.116,Vector3(.102,.124,.102),PAPER,Basis.IDENTITY,REACH)
	var board := Vector3(-4.73,1.891,.104)
	_box(board,Vector3(3.861,2.083,.109),INK)
	_screen(board+Vector3.BACK*.064,Vector2(3.684,1.895),Color.RED)
	g.push(Vector3(4.746,1.913,.102))
	_block(Vector3.ZERO,Vector3(3.811,2.047,.136),CARTON.darkened(.37))
	_prints()
	for k in 10:
		var p := Vector3((k%5-2)*.678,.395 if k<5 else -.403,.076)
		p.y += sin(k*31.41+.49*k)*.127
		g.push(p,.0)
		var tilt := Basis(Vector3.BACK,.126*sin(k*3.49))
		_block(Vector3.ZERO,Vector3(.507,.628,.015),CHALK if k%3 else Color("ddb373"),tilt)
		g._add("face","contact_print",tilt.y*.099+Vector3.BACK*.016,Vector3(.431,.317,1.),Color((k+1)/11.,1,1),tilt,REACH)
		for j in 3:
			_block(tilt.y*(-.133-.059*j)+Vector3.BACK*.017,Vector3(.38-.045*j,.023,.012),INK,tilt)
		_disc(tilt.y*.286+Vector3.BACK*.035,.041,.05,RED,Basis(Vector3.RIGHT,PI/2))
		g.pop()
	for k in 4:
		_wire(Vector3((k-2)*.678,.603,.134),Vector3((k-1)*.678,-.271,.134),.062,.017,RED)
	g.pop()
	d.add_light(Vector3(-4.623,2.67,1.063),.681,3.277,CYAN)
	d.add_light(Vector3(4.487,2.852,1.112),.88,3.454,WARM)

func _rack() -> void:
	_box(Vector3(0,1.482,.084),Vector3(1.13,2.919,.181),INK)
	for j in 12:
		var p := Vector3(0,.261+.213*j,.205)
		_box(p,Vector3(.973,.193,.072),SLATE)
		_box(p+Vector3.BACK*.044,Vector3(.597,.096,.021),BLACK)
		_lit(p+Vector3(.39,0,.049),Vector3(.042,.04,.029))
		if j%2==1:
			_wire(p+Vector3(.26,0,.066),p+Vector3(-.26,-.203,.066),.108,.016,TURQUOISE if j%3 else COPPER)
	_tube(Vector3(.384,2.91,.125),Vector3(.384,3.529,.125),.093,BLACK)

# Same original harbour prints used by the photography case.
func _prints() -> void:
	var photos := ShaderMaterial.new()
	photos.shader = Shader.new()
	photos.shader.code = """
shader_type spatial;
uniform sampler2D prints : source_color, filter_linear_mipmap_anisotropic;
void fragment() {
	float tile = floor(COLOR.r*11.+.5);
	vec2 cell = vec2(mod(tile,3.),floor(tile/3.));
	ALBEDO = texture(prints,(cell+.027+.946*UV)/vec2(3.,4.)).rgb;
	ROUGHNESS = .683;
}
"""
	photos.set_shader_parameter("prints",preload("res://art/world/stories/prints.webp"))
	g.materials["contact_print"] = photos

func _tools() -> void:
	# Back-wall badge, pegboards, task lights and hand tools.
	_box(Vector3(0,2.369,.078),Vector3(4.189,1.063,.125),INK)
	g.face(Vector3(0,2.369,.149),3.977,.934,trade,"sign",Basis.IDENTITY,REACH)
	for side: int in [-1,1]:
		g.push(Vector3(4.817*side,1.803,0))
		_block(Vector3(0,0,.057),Vector3(4.276,1.657,.089),INK)
		g._add("face","pegboard",Vector3(0,0,.104),Vector3(4.204,1.605,1),Color.WHITE,Basis.IDENTITY,REACH)
		_box(Vector3(0,-.808,.13),Vector3(4.303,.106,.203),line)
		if side==1:
			_hose()
		for k in (2 if side==1 else 5):
			var x := (k-2)*.76
			var length := .29+.046*k
			var point := Vector3(x,.581,.147)
			_box(point,Vector3(.211,.038,.086),BARE)
			_tube(point,point-Vector3.UP*length,.046,BARE)
			if k%2==1:
				_box(point,Vector3(.312,.093,.119),SLATE)
				_box(point+Vector3.LEFT*.151,Vector3(.064,.123,.133),BARE)
			_disc(point-Vector3.UP*length,.073,.148,RED)
			var wrench := point+Vector3.RIGHT*.283
			_tube(wrench,wrench-Vector3.UP*(length+.091),.044,BARE)
			g._add("tyre","alloy",wrench,Vector3(.14,.278,.14),BARE,Basis(Vector3.RIGHT,PI/2),REACH)
		for j in 12:
			var p := Vector3((j-5.5)*.326,-.584,.137)
			_box(p,Vector3(.274,.243,.197),paint if j%3==1 else SLATE)
			_block(p+Vector3.BACK*.102,Vector3(.128,.062,.011),CHALK)
		_box(Vector3(0,.921,.164),Vector3(3.976,.121,.352),SLATE)
		_lit(Vector3(0,.855,.281),Vector3(3.886,.042,.069))
		g.pop()
	d.add_light(Vector3(0,2.725,1.49),1.557,4.662,Color("f6dab7"))
	for s in [-1,1]:
		for k in 3:
			var a := Vector3(half*s,3.188-k*.044,.139)
			_wire(a,Vector3(2.13*s,2.711,.112),.211+k*.172,.025,INK if k!=2 else COPPER)

func _frame(rows: int) -> void:
	for x in [-2.17,0.,2.17]:
		for z in [-.73,-.062]:
			_box(Vector3(x,.951,z),Vector3(.071,1.923,.071),INK)
	for j in rows:
		var y := .534*(j+1)
		_box(Vector3(0,y,-.392),Vector3(4.446,.061,.782),BARE)
		_box(Vector3(0,y,-.011),Vector3(4.453,.08,.049),line)
	_wire(Vector3(-2.164,1.918,-.72),Vector3(2.164,1.918,-.72),.141,.024,BLACK)

func _carton(p: Vector3, size: Vector3, tint: Color) -> void:
	_block(p+Vector3.UP*size.y*.5,size,tint)
	_block(p+Vector3(0,size.y,.0),Vector3(.084,.01,size.z*.974),ROPE_COLOUR)
	_block(p+Vector3(0,size.y*.825,size.z*.5),Vector3(.084,size.y*.35,.012),ROPE_COLOUR)
	_block(p+Vector3(size.x*.203,size.y*.28,size.z*.5),Vector3(.158,.084,.013),PAPER)

func _stock(side: int) -> void:
	if side==1 and variant==1:
		_wheels()
		return
	if side>0 and variant==3:
		_blinds(side)
		return
	if side<0 and variant==2:
		_electrics(side)
		return
	_frame(3)
	for row in 3:
		for j in 6:
			var tint: Color = [CARTON,SLATE,paint,BLUE][(row+variant)%4]
			if (j+row*5+variant)%7==2: continue
			var p := Vector3((j-2.5)*.692,.036+.534*row,-.399)
			var h := .357+.077*sin(j*14.21+variant*1.318)
			if row==0 or variant==0 or j%3==0:
				_carton(p,Vector3(.638,h,.574),tint)
			else:
				_box(p+Vector3.UP*.142,Vector3(.635,.278,.603),tint)
				for k in range(-1,2):
					_disc(p+Vector3(.18*k,.284,.104),.149,.093+.042*k,BARE)
				_block(p+Vector3(0,.191,.307),Vector3(.325,.086,.019),PAPER)
	for j in 8:
		if (j+side)%5!=0:
			var origin := Vector3((j-3.5)*.519,.017,.415)
			_box(origin+Vector3.UP*.117,Vector3(.477,.23,.556),BLUE if variant%2 else paint)
			_block(origin+Vector3(.0,.123,.283),Vector3(.212,.092,.014),CHALK)
			_box(origin+Vector3.UP*.238,Vector3(.404,.011,.485),BLACK)
	_cup(Vector3(2.287,.0,.643),RED)

func _electrics(side: int) -> void:
	_frame(1)
	for k in 5:
		var p := Vector3((k-2)*.812,1.097,-.382)
		_box(p,Vector3(.766,1.043,.331),SLATE)
		_box(p+Vector3.BACK*.173,Vector3(.692,.933,.032),BARE)
		_box(p+Vector3(0,.216,.209),Vector3(.575,.241,.027),BLACK)
		for led in 3:
			_lit(p+Vector3(-.214+.141*led,.218,.231),Vector3(.061,.061,.029))
		for j in 4:
			var breaker := p+Vector3((j-1.5)*.143,-.151,.235)
			_box(breaker,Vector3(.122,.264,.096),CHALK)
			_box(breaker+Vector3(0,.021,.053),Vector3(.092,.099,.076),RED if j==0 else INK)
		_wire(p-Vector3.UP*.411,p+Vector3(.448,-.638,.733),.307,.019,COPPER)
	for j in 6:
		var p := Vector3((j-2.5)*.665,.204,.448)
		var tint: Color = [RED,BLUE,BLACK,TURQUOISE,RED,INK][(j+variant+side+6)%6]
		_disc(p,.389,.388,tint)
		for s in [-1,1]:
			_disc(p+Vector3.UP*.188*s,.46,.045,INK)
		for ring in 4:
			_disc(p+Vector3.UP*(ring-1.5)*.077,.411,.022,tint.lightened(.123))
		_disc(p+Vector3.UP*.216,.146,.024,BARE)
		_disc(p+Vector3.UP*.232,.102,.013,BLACK)

func _blinds(side: int) -> void:
	for s in [-1,1]:
		_box(Vector3(s*1.931,1.032,-.511),Vector3(.102,2.065,.132),INK)
	var axle := Vector3(0,1.89,-.518)
	_disc(axle,.322,4.079,BARE,Basis(Vector3.BACK,PI/2))
	for j in 5:
		_disc(axle+Vector3.RIGHT*(j-2)*.948,.379,.139,SLATE,Basis(Vector3.BACK,PI/2))
	for k in (12 if side<0 else 6):
		var p := Vector3(0,1.713-k*.102,-.379)
		_box(p,Vector3(3.784,.095,.082),CHALK if side<0 else paint)
		_box(p+Vector3(0,.039,.051),Vector3(3.779,.017,.026),BARE)
	for j in 5:
		var p := Vector3(0,.083,.048+j*.168)
		_disc(p,.154,3.846,SLATE if j%2 else BARE,Basis(Vector3.BACK,PI/2))
		for k in [-1,1]: _disc(p+Vector3.RIGHT*k*1.941,.171,.076,BLACK,Basis(Vector3.BACK,PI/2))
	_carton(Vector3(2.181,0,.218),Vector3(.384,.35,.586),CARTON)

func _service_lift() -> void:
	for side in [-1,1]:
		_box(Vector3(0,.021,.634*side),Vector3(4.397,.041,.506),INK)
		var p := Vector3(0,1.105,.766*side)
		_box(p,Vector3(.383,2.232,.313),BLUE)
		_box(p+Vector3.BACK*.157,Vector3(.276,2.014,.039),INK)
		_box(p+Vector3.BACK*.201,Vector3(.069,1.879,.045),BARE)
		_box(p+Vector3(0,-.429,.217),Vector3(.239,.302,.087),SIGNAL)
		for k in [-1,1]:
			var pivot := Vector3(0,.312,side*.493)
			var elbow := Vector3(1.237*k,.312,side*.327)
			_tube(pivot,elbow,.119,SIGNAL)
			_disc(elbow,.237,.164,BLACK)
			_disc(elbow+Vector3.UP*.104,.242,.045,BARE)
	_box(Vector3(0,2.241,0),Vector3(.352,.171,1.871),BLUE)
	_wire(Vector3(0,2.211,.672),Vector3(0,1.73,-.559),.542,.029,BLACK)
	for k in [-1,1]:
		_box(Vector3(2.023*k,.187,0),Vector3(.077,.371,1.821),INK)
		for j in 6:
			_block(Vector3(2.066*k,.197,(j-2.5)*.294),Vector3(.018,.277,.154),SIGNAL,Basis(Vector3.RIGHT,.406))

func _wheels() -> void:
	for i in 4:
		var p := Vector3((i-1.5)*1.103,0,-.329)
		var count := 3+i%3
		for k in count:
			var at := p+Vector3(.018*sin(k*2.56),.117+k*.233,.0)
			g._add("casing","plain",at,Vector3.ONE,BLACK,Basis.IDENTITY,REACH)
		var cap := p+Vector3.UP*(count*.233-.023)
		_disc(cap,.412,.077,BARE)
		_disc(cap+Vector3.UP*.04,.269,.049,SLATE)
		for k in 5:
			var offset := Basis(Vector3.UP,k*TAU/5.).x*.077
			_disc(cap+offset+Vector3.UP*.064,.039,.016,BLACK)
	for k in 5:
		var p := Vector3((k-2)*.932,.334,.469)
		g._add("casing","plain",p,Vector3.ONE,BLACK,Basis(Vector3.RIGHT,PI/2),REACH)
		_disc(p,.41,.201,SLATE,Basis(Vector3.RIGHT,PI/2))
		for j in 6:
			_box(p+Vector3.BACK*.108,Vector3(.353,.042,.021),BARE,Basis(Vector3.BACK,PI*j/6.))

static func _tyre() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile := [Vector2(.198,-.077),Vector2(.214,-.106),Vector2(.297,-.116),Vector2(.334,-.082),
		Vector2(.339,-.026),Vector2(.329,-.022),Vector2(.329,.022),Vector2(.339,.026),Vector2(.334,.082),
		Vector2(.297,.116),Vector2(.214,.106),Vector2(.198,.077),Vector2(.198,-.077)]
	for j in profile.size():
		for i in 21:
			var p: Vector2 = profile[j]
			st.add_vertex(Vector3(sin(i*PI*.1)*p.x,p.y,cos(i*PI*.1)*p.x))
			if i>0 and j>0:
				var n := (j-1)*21+i-1
				for index in [n,n+21,n+1,n+1,n+21,n+22]:
					st.add_index(index)
	st.generate_normals()
	return st.commit()

func _safety() -> void:
	# Mounted beside the switchboard, inside the wall clearance.
	g.push(Vector3(1.773,.884,.14))
	_disc(Vector3.ZERO,.199,.609,RED)
	_disc(Vector3.UP*.219,.204,.126,CHALK)
	_disc(Vector3.UP*.328,.069,.062,BARE)
	_box(Vector3(.059,.378,0),Vector3(.217,.043,.044),BLACK)
	_wire(Vector3(0,.336,0),Vector3(-.173,-.154,.017),.142,.025,BLACK)
	_box(Vector3(0,.861,-.094),Vector3(.298,.312,.026),RED)
	_block(Vector3(0,.882,-.072),Vector3(.063,.151,.021),CHALK)
	_block(Vector3(0,.84,-.072),Vector3(.114,.064,.026),CHALK)
	g.pop()

func _hose() -> void:
	var axis := Basis(Vector3.RIGHT,PI/2)
	var reel := Vector3(1.218,.15,.151)
	_disc(reel,.967,.073,BARE,axis)
	for i in 5:
		var span := .445+.116*i
		g._add("tyre","plain",reel+Vector3.BACK*.049,Vector3(span,.579,span),RED if trade!=ELECTRIC else TURQUOISE,axis,REACH)
	_disc(reel+Vector3.BACK*.088,.246,.106,INK,axis)
	_wire(reel+Vector3(-.437,-.081,.111),reel+Vector3(-.984,.049,.122),.457,.037,BLACK)
	_tube(reel+Vector3(-.984,.049,.122),reel+Vector3(-1.044,.324,.101),.06,BARE)

func _scissors() -> void:
	# A raised hydraulic bed replaces the cabinet surround. The fixed collision
	# box forms its bellows. None of the linkages intrudes into the working aisle.
	_box(Vector3(0,.547,0),Vector3(4.836,.933,1.853),INK)
	_box(Vector3(0,.103,0),Vector3(4.89,.129,1.964),BLUE)
	_box(Vector3(0,1.041,0),Vector3(4.963,.125,1.99),SLATE)
	for side: int in [-1,1]:
		for panel in [-1,1]:
			var mid := Vector3(panel*1.177,.534,side*.953)
			for j in 6:
				_box(mid+Vector3(0,.099*j-.251,-side*.023),Vector3(2.252,.053,.023),SLATE)
			for k in [-1,1]:
				_box(mid+Vector3.BACK*.021*k,Vector3(2.204,.115,.049),SIGNAL,Basis(Vector3.BACK,k*.341))
			_disc(mid,.244,.158,BLACK,Basis(Vector3.RIGHT,PI/2))
			_disc(mid,.131,.193,BARE,Basis(Vector3.RIGHT,PI/2))
		_box(Vector3(2.398*side,.626,0),Vector3(.162,.838,1.949),BLUE)
