shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec2 coord;

void vertex() {
	coord = vec2(VERTEX.x + VERTEX.z * 0.66, VERTEX.y + VERTEX.z * 0.71);
}

void fragment() {
	vec3 leather = texture(grain,coord * 3.08).rgb;
	vec3 color = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	ALBEDO = color*(0.89 + leather.b*0.39);
	ROUGHNESS = 0.49 + leather.b * 0.23;
	SPECULAR = 0.29;
	NORMAL = normalize(NORMAL + vec3(leather.rg-0.5,0.0)*.16);
}
