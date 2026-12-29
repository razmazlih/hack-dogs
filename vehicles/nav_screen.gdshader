shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D street_plan : source_color, filter_linear_mipmap, repeat_disable;
uniform float metres = .0;
uniform vec2 vehicle;
uniform vec2 forward;
uniform float revs;
uniform bool after_dark = false;

// North-up metres, in the same coordinates as the city and the HUD.
float band(float d, float w) {
	return 1.0 - smoothstep(w - .78, w + .78, abs(d));
}

vec3 map_color(vec2 p) {
	vec3 color = vec3(.043,.11,.133);
	if (metres > 0.) {
		// The handset, dashboard and radar use the same north-up raster.
		// Outside its surveyed bounds fade to water or unmarked land.
		vec2 sample_uv = p/metres+.5;
		vec3 plan = texture(street_plan,clamp(sample_uv,vec2(0.),vec2(1.))).rgb;
		float edge = max(abs(p.x),abs(p.y));
		float boundary = smoothstep(metres*.5-2.,metres*.5,edge);
		vec3 blank = p.x < -115. ? vec3(.013,.096,.17) : vec3(.023,.048,.074);
		color = mix(plan*vec3(2.51,2.27,2.30),blank,boundary);
	} else {
		// The isolated fleet can run without a city.
		vec2 d = abs(mod(p+vec2(34.,33.),vec2(68.,66.))-vec2(34.,33.));
		if (p.x > -74.) {
			color = mix(color,vec3(.22,.38,.42),band(min(d.x,d.y),5.5));
		} else if (p.x < -115.) {
			color = vec3(.013,.096,.17);
		}
	}
	float route = band(p.x+68.,2.36)*(1.-smoothstep(164.,174.,abs(p.y)));
	return mix(color,vec3(1.04,.44,.078),route);
}

void fragment() {
	vec2 q = (UV - vec2(.672,.5))*vec2(277.,141.);
	vec3 color = map_color(vehicle + q);
	// A stable locator on a moving chart. Only the arrow rotates.
	vec2 v = vec2(dot(q,vec2(-forward.y,forward.x)),dot(q,forward));
	color = mix(color,vec3(.049,.55,.63),band(length(q),13.));
	color = mix(color,vec3(.009,.048,.084),band(length(q),11.8));
	float arrow = max(abs(v.x) + .42 * v.y - 4.23, -v.y - abs(v.x)*.45 - 3.72);
	color = mix(color,vec3(.36,1.16,1.),1.-smoothstep(-.64,.64,arrow));
	// Unlike the street markings the north indicator is fixed in screen
	// space. Keep its backplate legible even over a bright crossroads.
	float compass = length((UV-vec2(.938,.147))*vec2(1.97,1.));
	float aa = max(.002,fwidth(compass)*.65);
	float rim = smoothstep(.060-aa,.060+aa,compass);
	vec3 bezel = mix(vec3(.010,.034,.047),vec3(.139,.33,.35),rim);
	color = mix(color,bezel,1.-smoothstep(.066-aa,.066+aa,compass));
	if (UV.x < .344) {
		color = mix(vec3(.019,.040,.059),vec3(.004,.012,.021),UV.y);
		vec2 bar = (UV - vec2(.027,.058))/vec2(.29,.055);
		if (bar.x >= 0. && bar.x < 1. && bar.y >= 0. && bar.y < 1.) {
			float i = floor(bar.x*12.);
			vec3 on = i < 9. ? vec3(.04,.91,.79) : vec3(1.31,.21,.092);
			color = mix(vec3(.057,.098,.112),on,step(i+.5,revs*12.));
			color *= .32 + .68 * step(.18,fract(bar.x*12.));
		}
	}
	// Soft reflection from the top edge of the cover glass.
	color += vec3(.026,.039,.054) * pow(1.-UV.y,4.);
	ALBEDO = color * (after_dark ? .59 : 1.);
}
