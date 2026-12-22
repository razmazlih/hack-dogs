shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform bool rain = false;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec4 grit = texture(grain,local.yz*3.8+local.x*4.0);
	float sidewall = smoothstep(0.081,0.111,abs(local.x));
	float rim = length(local.yz);
	float ribs = 0.5+0.5*sin(rim*1751.0);
	float edge = 0.5+0.5*sidewall;
	vec3 v = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		v = pow(v,vec3(2.2));
	}
	ALBEDO = v*(0.95+0.36*grit.b+0.18*edge*ribs)+vec3(0.092,0.068,0.043)*grit.b*0.088;
	ROUGHNESS = 0.53+0.31*grit.b - sidewall*0.12;
	if (rain) {
		ALBEDO *= 0.81;
		ROUGHNESS *= 0.59;
	}
	SPECULAR = 0.3;
	NORMAL = normalize(NORMAL + vec3(grit.rg-0.5,0.0)*0.128);
}
