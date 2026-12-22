shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D mask : filter_linear_mipmap, repeat_disable;
uniform bool separate_mask = false;
uniform float breeze = .04;
varying float shade;
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float phase = dot(at.xz,vec2(.47,.25));
	float t = UV2.x>0. ? UV2.y : 1.-UV.y;
	shade = UV2.x>0. ? UV2.x : .55+.48*t;
	float gust = sin(TIME*1.5+phase)+.34*sin(TIME*3.7+phase+t*2.);
	VERTEX.y += t*t*breeze*gust;
	VERTEX.x += t*breeze*.39*sin(TIME*1.23+phase+2.71*t);
}
void fragment() {
	vec4 leaf = texture(leaves,UV);
	if (separate_mask) {
		leaf.a = texture(mask,UV).r;
		if (UV.x>1.5) leaf = vec4(OUTPUT_IS_SRGB ? vec3(.42,.294,.165) : vec3(.14,.067,.021),1.);
	}
	vec3 tint = COLOR.rgb*shade;
	if (!OUTPUT_IS_SRGB) tint = pow(tint,vec3(2.2));
	ALBEDO = tint*leaf.rgb;
	ROUGHNESS = .69;
	SPECULAR = .21;
	BACKLIGHT = ALBEDO * vec3(.186,.24,.14);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = .38;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
