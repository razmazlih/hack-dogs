shader_type spatial;
render_mode blend_add, unshaded, shadows_disabled, fog_disabled, depth_draw_never;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool rain = false;
varying vec2 at;
varying vec2 local;
varying vec4 lamps;
varying vec2 eye;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
	local = VERTEX.xz + vec2(0.,1.95);
	lamps = INSTANCE_CUSTOM;
	vec3 view = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	eye = vec2(dot(view,MODEL_MATRIX[0].xyz),dot(view,MODEL_MATRIX[2].xyz)+1.95);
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
	float sheen = 0.;
	if (rain) {
		vec2 direction = normalize(eye + vec2(0.,.001));
		float side = local.y*direction.x;
		float u = abs(local.x*direction.y-side) - spread*direction.y;
		float ripple = texture(grain,at*1.64).r-.5;
		float q = (u+ripple*.115) / (.104+.084*max(0.,d));
		sheen = smoothstep(.35,.92,direction.y)*exp(-q*q-.28*max(0.,d));
		sheen *= clamp(.35+3.*(grain_a.g-.5)+ripple*1.2,.0,1.);
	}
	vec3 red = OUTPUT_IS_SRGB ? vec3(.38,.018,.012) : vec3(.124,.003,.002);
	vec3 white = OUTPUT_IS_SRGB ? vec3(.17,.18,.21) : vec3(.058,.063,.084);
	ALBEDO = (lamps.g*red + lamps.b*white) * (puddle*.78*finish + sheen*.82);
	ALPHA = rim*lamps.a;
}
