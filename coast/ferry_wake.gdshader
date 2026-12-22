shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 first;
uniform vec4 third;
uniform float rate;
uniform float phase;
uniform float sea_time = 0.0;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

varying vec2 water;
varying vec3 trail;
varying float spray;
varying float throttle;

// Each station follows the actual previous position of the transom. The two
// harmonic coefficients, heading and time base are shared with the launch.
vec2 track(float t) {
	return first.xy*cos(t)+first.zw*sin(t)+third.xy*cos(3.*t)+third.zw*sin(3.*t);
}

vec2 tangent(float t) {
	return first.zw*cos(t)-first.xy*sin(t)+3.*(third.zw*cos(3.*t)-third.xy*sin(3.*t));
}

// Match the underlying swells at the wake vertices.
float swell(vec2 p) {
	float h = sin(dot(p,vec2(.615,-.19))-sea_time*1.13)*.076;
	h += sin(dot(p,vec2(.416,.253))-sea_time*.926)*.059;
	h += cos(dot(p,vec2(.353,.108))-sea_time*.799)*.034;
	return h*(1.-smoothstep(68.,284.,-p.x-115.));
}

void vertex() {
	bool drop = VERTEX.y > .5;
	float lag = drop ? 0. : max(0.,UV.y);
	float t = phase-lag*rate;
	vec2 v = tangent(t);
	vec2 ahead = normalize(v);
	vec2 starboard = vec2(-ahead.y,ahead.x);
	throttle = smoothstep(1.3,7.5,rate*length(v));
	float life = fract(sea_time*1.94+UV.y);
	float dist = drop ? .48+3.04*abs(UV.x)+life*2.62 : min(0.,UV.y)+18.3;
	float lateral = dist*.94/(1.+.21*dist)+dist*.065+lag*1.06;
	lateral += .725*smoothstep(0.,1.32,dist)*(1.-smoothstep(2.,7.,dist));
	float z = (lateral+1.55+lag*.18)*UV.x;
	float y = .121;
	spray = 0.;
	if (drop) {
		float jitter = fract(17.77*UV.y);
		float corner = VERTEX.x;
		float radius = (.042+.109*jitter)*(1.-life*.78);
		z = sign(UV.x)*(lateral+.531*life+.275*jitter);
		y = (.143+(.31+.63*jitter)*life*(1.-life)*3.6)*throttle;
		y += corner < .5 ? radius : 0.;
		dist += corner < 1.5 ? 0. : radius*1.75;
		z += corner < .5 ? radius : -radius*.26;
		spray = 1.-life;
	} else {
		float d = abs(z)-lateral;
		float ruffle = .74+.22*sin(sea_time*6.+.34*dist+4.63*z-8.*lag)+.18*sin(sea_time*3.6-dist*2.23+lag*16.);
		float bow = exp(-.057*(dist-3.8)*(dist-3.8));
		float ridge = exp(-d*d/(.24+.07*lag));
		float boils = exp(-.276*z*z)*smoothstep(15.,19.,dist+lag*7.);
		y += (.135+.45*bow)*ridge*ruffle + .282*boils*ruffle;
		y *= .795+.205*throttle;
	}
	vec2 p = track(t)-track(phase)+ahead*(9.31-dist)+starboard*z;
	water = MODEL_MATRIX[3].xz+p;
	VERTEX = vec3(p.x,swell(water)+y,p.y);
	NORMAL = vec3(0.,1.,0.);
	trail = vec3(abs(z)-lateral,z,dist+lag*4.);
}

float random2(vec2 p) {
	vec3 v = fract(p.xyx * .1031);
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(random2(i),random2(i+vec2(1.,0.)),f.x),
			mix(random2(i+vec2(0.,1.)),random2(i+vec2(1.)),f.x),f.y);
}

void fragment() {
	float lag = max(0.,UV.y);
	vec2 p = water+vec2(.218,-.08)*sea_time;
	float lumps = cells(p*.91);
	float breakup = cells(p*3.18+vec2(-.18,.49)*sea_time);
	float bubbles = (texture(grain,p*.086).g-.5)*2.;
	float foam = clamp(.5+(lumps-.5)*.91+(breakup-.5)*1.14+bubbles,.0,1.);
	float width = .65+.16*lag;
	float edge = abs(trail.x+(.5-foam)*1.95);
	float curl = 1.-smoothstep(.0,width*1.69,edge);
	float thrust = smoothstep(17.3,19.6,trail.z)*(1.-smoothstep(.75,3.01+.5*lag,abs(trail.y)+2.*(foam-.5)));
	float froth = (curl+thrust)*smoothstep(.02,1.82,trail.z);
	float turbulence = (1.-smoothstep(-.33,.1,trail.x))*smoothstep(17.4,19.6,trail.z);
	float intensity = (.61+.39*throttle)*(1.-smoothstep(.46,8.8,lag));
	float scatter = clamp(froth*(.34+.91*foam)+(.26+.2*foam)*turbulence,0.,1.);
	float white = smoothstep(.27,1.17,(froth*.81+foam*.99)*intensity);
	vec3 pigment = mix(vec3(.044,.338,.349),vec3(1.,.99,.94),white);
	ALPHA = intensity*scatter*(1.-smoothstep(.925,1.,abs(UV.x)));
	if(spray>0.) {
		pigment = vec3(.924,.96,.96);
		ALPHA = min(1.,1.4*spray)*throttle;
	}
	NORMAL = normalize((VIEW_MATRIX*vec4(.4*(foam-.5),1.,.47*(lumps-.5),0.)).xyz);
	ALBEDO = OUTPUT_IS_SRGB ? sqrt(pigment) : pigment;
	ROUGHNESS = .68;
	SPECULAR = .29;
}
