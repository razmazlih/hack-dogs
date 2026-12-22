shader_type spatial;
uniform sampler2D harvest : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D peel : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
void fragment() {
	float item = floor(UV2.x+.5);
	vec2 cell = vec2(mod(item,3.),floor(item/3.));
	vec2 uv = (cell+mix(vec2(.018),vec2(.982),UV))/vec2(3.,2.);
	vec3 tint = COLOR.rgb * UV2.y;
	if (!OUTPUT_IS_SRGB) tint = pow(tint,vec3(2.2));
	ALBEDO = texture(harvest,uv).rgb*tint;
	if (item==5.) ALBEDO = mix(ALBEDO,OUTPUT_IS_SRGB ? vec3(.89,.64,.34) : vec3(.79,.36,.094),.31);
	NORMAL_MAP = texture(peel,uv).rgb;
	NORMAL_MAP_DEPTH = .78;
	ROUGHNESS = item==5. ? .88 : (item==3. ? .63 : .402);
	SPECULAR = item==5. ? .23 : .43;
	if (item>5.5) {
		ALBEDO = OUTPUT_IS_SRGB ? vec3(.247,.331,.092) : vec3(.055,.088,.008);
		ROUGHNESS = .72;
	}
}
