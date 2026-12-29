shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform vec2 vehicle;
uniform vec2 forward;
uniform float revs;
uniform bool after_dark = false;

// North-up metres, in the same coordinates as the city and the HUD.
float band(float d, float w) {
	return 1.0 - smoothstep(w - .78, w + .78, abs(d));
}

vec3 map_color(vec2 p) {
	vec2 d = abs(mod(p + vec2(34.,33.),vec2(68.,66.)) - vec2(34.,33.));
	vec3 ground = vec3(.043,.11,.133);
	if (p.x < -116.) {
		return vec3(.013,.11,.205);
	}
	if (p.x < -107.) {
		return vec3(.34,.31,.21);
	}
	if (p.x < -74.) {
		return mix(ground,vec3(.25,.46,.45),band(min(abs(p.x+104.),abs(p.x+88.)),2.3));
	}
	if (p.x > 154. || abs(p.y)>149.) {
		return vec3(.031,.066,.085);
	}
	// Blocks, open courtyards and intersections. The quay road is the
	// only highlighted arterial, and all other streets keep their casing.
	float dist = min(d.x,d.y);
	vec2 parcels = abs(mod(p + vec2(8.5,8.25),vec2(17.,16.5)) - vec2(8.5,8.25));
	float shade = smoothstep(5.4,6.7,max(parcels.x,parcels.y));
	vec3 color = mix(ground,vec3(.024,.056,.087),shade*.78);
	color = mix(color,vec3(.01,.02,.046),band(dist,5.6));
	color = mix(color,vec3(.22,.38,.42),band(dist,4.32));
	color = mix(color,vec3(.54,.73,.74),band(dist,1.3));
	color = mix(color,vec3(1.04,.44,.078),band(p.x+68.,2.26));
	return color;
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
	color = mix(color,vec3(.016,.044,.065),band(length((UV-vec2(.938,.145))*vec2(2.,1.)),.107));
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
