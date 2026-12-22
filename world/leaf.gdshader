shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float breeze = .04;
void vertex() {
	float phase = MODEL_MATRIX[3].x * .47 + MODEL_MATRIX[3].z * .25;
	float t = 1.0 - UV.y;
	VERTEX.y += t*t * breeze * (sin(TIME * 1.5 + phase) + .35 * sin(TIME * 3.7 + phase + t*2.0));
}
void fragment() {
	vec4 leaf = texture(leaves, UV);
	vec3 tint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) { tint = pow(tint,vec3(2.2)); }
	ALBEDO = tint * leaf.rgb;
	ROUGHNESS = .84;
	BACKLIGHT = ALBEDO * .29;
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = .42;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
