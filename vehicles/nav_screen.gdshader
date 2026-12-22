shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform vec2 vehicle;
uniform vec2 forward;
uniform bool after_dark = false;

// Local north-up chart in the same metre grid as the junction controller.
float band(float d, float w) {
	return 1.0 - smoothstep(w - 0.86, w + 0.86, abs(d));
}

void fragment() {
	vec2 p = (UV - vec2(0.672, 0.5)) * vec2(336.0, 166.0) + vehicle * 0.86;
	vec2 d = abs(mod(p + vec2(34.0,33.0),vec2(68.0,66.0)) - vec2(34.0,33.0));
	vec3 color = vec3(0.028,0.079,0.105);
	bool in_city = p.x > -97.0 && p.x < 161.0 && abs(p.y) < 155.0;
	if (in_city) {
		float courts = min(34.0-d.x,33.0-d.y);
		color = mix(vec3(0.035,0.081,0.116),vec3(0.057,0.132,0.153),step(2.4,courts));
		float avenue = d.x;
		float side_street = (p.x < -68.0 || abs(p.y) > 140.0) ? 100.0 : d.y;
		float roads = min(avenue,side_street);
		color = mix(color,vec3(0.19,0.34,0.38),band(roads,4.6));
		color = mix(color,vec3(0.46,0.66,0.68),band(roads,1.14));
	}
	if (p.x < -107.0) {
		color = vec3(0.018,0.135,0.206);
	}
	color = mix(color,vec3(0.29,0.66,0.71),band(p.x+106.8,1.03));
	color = mix(color,vec3(0.94,0.48,0.10),band(p.x+68.0,1.82)*step(abs(p.y),150.0));
	// Locator arrow tracks the chassis heading. The map keeps north up.
	vec2 q = p - vehicle;
	vec2 v = vec2(dot(q,vec2(-forward.y,forward.x)),dot(q,forward));
	color = mix(color,vec3(0.018,0.10,0.16),band(length(q),13.0));
	float arrow = max(abs(v.x) + 0.38 * v.y - 4.92, -v.y - abs(v.x)*0.44 - 4.08);
	color = mix(color,vec3(0.10,0.98,0.88),1.0 - smoothstep(-.56,.56,arrow));
	if (UV.x < 0.344) {
		color = vec3(0.01,0.026,0.044);
		if (UV.y < 0.074 && UV.x < .207) {
			color = vec3(.035,.51,.53);
		}
	}
	ALBEDO = COLOR.rgb * color * (after_dark ? .64 : 1.0);
}
