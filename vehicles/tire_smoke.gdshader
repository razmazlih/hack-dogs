shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform bool night;
varying vec2 flecks;
varying float density;

void vertex() {
	// Three staggered puffs interpolate between successive tyre contacts.
	float since = mod(clock - abs(INSTANCE_CUSTOM.w) + 4.002, 4.);
	float dt = MODEL_MATRIX[1].y / 60.;
	vec2 across = MODEL_MATRIX[0].xz;
	vec2 offset = across * VERTEX.x;
	float s = sin(INSTANCE_CUSTOM.z);
	float c = cos(INSTANCE_CUSTOM.z);
	vec2 a = MODEL_MATRIX[3].xz + offset;
	vec2 travel = INSTANCE_CUSTOM.xy + mat2(vec2(c,-s),vec2(s,c))*offset - offset;
	vec2 motion = travel/dt;
	vec2 right = normalize(across);
	float speed = length(motion);
	float slip = dot(right,motion);
	float seed = VERTEX.z*23.19+float(INSTANCE_ID)+dot(a,vec2(.75,.093));
	vec3 rnd = fract(seed*vec3(.1031,.1030,.0973));
	rnd += dot(rnd,rnd.yzx+33.33);
	rnd = fract((rnd.xxy+rnd.yzz)*rnd.zyx);
	float phase = (VERTEX.y+rnd.x)/3.;
	float age = since+dt*(1.-phase);
	float t = clamp(age/(.50+.24*rnd.y),0.,1.);
	float drift = VERTEX.x*(.23+1.17*rnd.y)-slip*.18;
	vec2 tow = motion*(.21-.11*t)+right*drift+vec2(.32,.14);
	vec2 p = a+travel*phase+tow*age;
	float h = .034+age*(.88+.95*rnd.z);
	vec3 eye = (VIEW_MATRIX*vec4(p.x,h,p.y,1.)).xyz;
	float diameter = .106+sqrt(t)*(.83+1.04*rnd.x);
	eye.xy += (UV-.5)*vec2(diameter*1.23,diameter*.89);
	flecks = rnd.xy+UV*(.12+t*.12)+vec2(.0,t*.055);
	float heat = smoothstep(8.,24.,speed)*(.71+.29*smoothstep(.5,6.,abs(slip)));
	density = heat*(.045+.057*rnd.z)*smoothstep(.0,.12,t)*(1.-smoothstep(.24,1.,t));
	density *= smoothstep(.90,2.27,-eye.z)*(1.-smoothstep(20.,31.,-eye.z));
	POSITION = density>.0005 ? PROJECTION_MATRIX*vec4(eye,1.) : vec4(2.,2.,2.,1.);
}

void fragment() {
	vec2 q = UV*2.-1.;
	float fume = texture(grain,flecks).b;
	float edge = clamp(1.-dot(q,q)+(fume-.5)*.42,.0,1.);
	vec3 mist = night ? vec3(.39,.43,.52) : vec3(.71,.72,.74);
	ALBEDO = OUTPUT_IS_SRGB ? mist : mist*mist;
	ALPHA = density*edge*edge*(.13+fume*1.68);
}
