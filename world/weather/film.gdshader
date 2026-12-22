shader_type spatial;
render_mode depth_draw_never, specular_schlick_ggx;
uniform sampler2D roofs : repeat_disable, filter_nearest;
uniform sampler2D wetness : repeat_disable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

void fragment() {
	vec2 uv = (at+vec2(144.,160.))/320.;
	float r = length(at-CAMERA_POSITION_WORLD.xz);
	float fade = (1.-smoothstep(12.,23.,r))*smoothstep(-106.85,-106.13,at.x);
	if (fade<.001 || texture(roofs,uv).r>0.) discard;
	vec3 marks = texture(wetness,uv).rgb;
	vec3 fleck = texture(grain,at/4.35).rgb;
	float lumps = texture(grain,at/27.).r;
	float drift = (lumps-.82)*2.35 + (fleck.r-.82)*1.27;
	// Broad, irregular pools and a broken edge in the drier pavement grain.
	float water = marks.b + drift + .17;
	float puddle = smoothstep(.13,.57,water);
	float rim = 1.-smoothstep(0.,.23,abs(water-.35));
	vec3 tone = mix(vec3(.05,.061,.083),vec3(.64,.68,.75),puddle);
	ALBEDO = OUTPUT_IS_SRGB ? tone : tone*tone;
	ROUGHNESS = mix(.61,.137,puddle);
	METALLIC = mix(.08,.76,puddle);
	SPECULAR = .82;
	NORMAL_MAP = vec3(fleck.gb,1.);
	NORMAL_MAP_DEPTH = .22+.47*rim;
	ALPHA = (.157+.255*puddle)*fade;
}
