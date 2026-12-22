shader_type spatial;
uniform sampler2D page : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D biscuit : source_color, repeat_disable, filter_linear_mipmap;
varying flat vec2 cell;
varying flat float is_cookie;
void vertex() {
	cell = floor(COLOR.rg*3.+vec2(.5));
	is_cookie = COLOR.b;
}
void fragment() {
	bool cookie = is_cookie<.5;
	vec2 at = (cell+mix(vec2(.009),vec2(.991),UV))*.25;
	vec3 paint = texture(page,at).rgb;
	if (cookie) {
		if (length(UV-.5)>.49) discard;
		paint = texture(biscuit,(cell+mix(vec2(.092),vec2(.908),UV))*.5).rgb;
	}
	ALBEDO = paint;
	ROUGHNESS = .82;
	EMISSION = cookie ? vec3(0.) : paint*.055;
}
