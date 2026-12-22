shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
void fragment() {
	vec2 offset = abs(UV - vec2(.5)) * 2.0;
	float dist = length(offset * offset);
	ALBEDO = vec3(.028,.019,.015);
	ALPHA = COLOR.a * (1.0-smoothstep(.0,.98,dist));
}
