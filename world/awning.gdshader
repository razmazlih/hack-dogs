shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D twill : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mottling : repeat_enable, filter_linear_mipmap;
varying vec2 weave;
varying float hem;
varying float stripe;
varying float flag;

void vertex() {
	flag = step(2.,UV2.x);
	hem = UV2.y;
	stripe = UV2.x;
	float pivot = MODEL_MATRIX[3].z*1.6+MODEL_MATRIX[3].x*.472;
	float billow = sin(TIME*1.37+pivot+UV.x*5.)+.26*cos(TIME*2.73+pivot+UV.x*13.3);
	VERTEX.z += hem*hem*billow*mix(.029,.144,flag);
	VERTEX.y += hem*hem*.007*sin(TIME*2.16+UV.x*11.);
	weave = UV*mix(vec2(7.41,3.82),vec2(.49,.61),flag);
}

void fragment() {
	vec3 base = COLOR.rgb;
	float roll = texture(mottling,weave*.404).r-.81;
	float wear = texture(mottling,weave*.127).r-.83;
	vec3 fold = texture(twill,weave).rgb;
	float seam = 0.;
	float band = 0.;
	if (flag<.5) {
		float panel = UV.x*16.;
		float edge = abs(fract(.5+panel)-.5);
		float filter_width = min(.48,fwidth(panel));
		float ivory = smoothstep(.0,.032+filter_width,.5-abs(fract(.5*panel)-.25)*2.);
		seam = 1.-smoothstep(.002,.018+filter_width,edge);
		band = smoothstep(.89,.916,hem)-smoothstep(.945,.963,hem);
		vec3 pale = vec3(.936,.836,.651);
		base = mix(base,pale,ivory*mix(.965,.094,stripe));
		base = mix(base,pale,.47*band);
		base *= 1.-.26*seam-.12*hem;
	}
	base *= .98+roll*.49+wear*.78+(fold.g-.5)*.45;
	ALBEDO = OUTPUT_IS_SRGB ? base : pow(max(base,vec3(.0)),vec3(2.2));
	ROUGHNESS = .81;
	SPECULAR = .22;
	NORMAL_MAP = fold;
	NORMAL_MAP_DEPTH = .83;
	BACKLIGHT = ALBEDO*vec3(.27,.18,.08);
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
