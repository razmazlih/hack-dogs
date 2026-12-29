shader_type spatial;
render_mode blend_add, unshaded, shadows_disabled, fog_disabled, depth_draw_never;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool rain = false;
varying vec2 at;
varying vec2 local;
varying vec4 lamps;
varying vec3 eye;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
	local = VERTEX.xz + vec2(0.,1.95);
	lamps = INSTANCE_CUSTOM;
	vec3 view = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	eye = vec3(dot(view,MODEL_MATRIX[0].xyz),view.y,dot(view,MODEL_MATRIX[2].xyz)+1.95);
}

void fragment() {
	float spread = lamps.r;
	float d = local.y;
	float x = (abs(local.x)-spread) / (.33 + .22*max(0.,d));
	float along = (d-.52)*.93;
	float puddle = exp(-1.42*x*x - along*along);
	float rim = smoothstep(-.26,.16,d) * (1.-smoothstep(2.8,4.1,d));
	rim *= 1.-smoothstep(1.8,2.38,abs(local.x));
	vec3 grain_a = texture(grain,at*.54).rgb;
	float finish = .67 + .66*grain_a.b;
	vec2 sheen = vec2(0.);
	if (rain) {
		// Intersect the line to the virtual lamps below the street with
		// the road plane. The reverse lights sit nearer the centre.
		float peak = eye.z*.91/(.91+max(.05,eye.y));
		float t = d/max(eye.z,.25);
		float facing = eye.z/max(.01,length(eye.xz));
		float v = (d-peak)/(.43+.69*max(0.,peak));
		vec2 ripples = texture(grain,at*1.64).rg-.5;
		float across = abs(local.x-eye.x*t+.28*ripples.x);
		vec2 q = (across-vec2(spread,.23)*(1.-t))/(.093+.053*max(0.,d));
		float wet = clamp(.38+3.2*(grain_a.g-.5)+1.47*ripples.y,.035,1.6);
		sheen = smoothstep(.34,.84,facing)*exp(-q*q-v*v)*wet;
	}
	vec3 red = OUTPUT_IS_SRGB ? vec3(.38,.018,.012) : vec3(.124,.003,.002);
	vec3 white = OUTPUT_IS_SRGB ? vec3(.17,.18,.21) : vec3(.058,.063,.084);
	float scatter = puddle*finish*(rain ? .39 : .68);
	ALBEDO = lamps.g*red*(scatter+sheen.x*3.8) + lamps.b*white*(scatter+sheen.y*3.1);
	ALPHA = rim*lamps.a;
}
