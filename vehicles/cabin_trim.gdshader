shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform bool night = false;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 at;
varying float top;

void vertex() {
	at = VERTEX;
	top = NORMAL.y;
}

void fragment() {
	vec2 coord = vec2(at.x + at.z*.66, at.y + at.z*.71);
	vec3 leather = texture(grain,coord * 3.08).rgb;
	vec3 color = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	float rim = pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
	ALBEDO = color*(.96 + leather.b*.36 + rim*.47);
	ROUGHNESS = .51 + leather.b * .19;
	SPECULAR = .26;
	NORMAL = normalize(NORMAL + vec3(leather.rg-.5,0.)*.086);
	// Perforated tweeters and demister slots are inset into the curved
	// dashboard. Local metres keep them still when looking across the car.
	if (top > .73 && at.y > .77 && at.z < -.718) {
		vec2 p = vec2(abs(at.x),at.z);
		float vent = length(max(abs(p-vec2(.312,-.927))-vec2(.244,.013),vec2(0.)));
		float mask = 1.-smoothstep(.004,.009,vent);
		float ribs = step(.81,fract(p.x*62.)) + .68*step(.83,fract(p.y*96.));
		vec2 q = p-vec2(.683,-.833);
		float rad = length(q);
		vec2 dots = p*154.;
		dots.x += .5*mod(floor(dots.y),2.);
		float holes = 1.-smoothstep(.26,.42,length(fract(dots)-.5));
		holes = mix(holes,.42,smoothstep(.32,.97,max(fwidth(dots.x),fwidth(dots.y))));
		float speaker = 1.-smoothstep(.058,.061,rad);
		float outline = (1.-smoothstep(.001,.003,abs(rad-.062)));
		ALBEDO *= 1. - mask * (.91-.38*ribs) - speaker*holes*.78 - .74*outline;
		ROUGHNESS += .15*mask;
		SPECULAR *= 1. - .76*mask - .42*speaker;
	}
	// Diffuse spill from the illuminated instruments, limited to the trim.
	if (night) {
		EMISSION = ALBEDO * vec3(.16,.28,.37) * (.84 + .33*rim);
	}
}
