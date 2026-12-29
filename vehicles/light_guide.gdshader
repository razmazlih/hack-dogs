shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 resin : source_color;
uniform vec4 filament : source_color;
uniform float energy;
uniform bool running = false;
varying vec3 guide;

void vertex() {
	guide = VERTEX;
}

void fragment() {
	// Moulded prisms break up each light strip. Integrate their contrast
	// down to a smooth diffuser before the facets become subpixel.
	vec2 cell = vec2(abs(guide.x)+.45*guide.z,guide.y)*vec2(79.,137.);
	float fade = 1.-smoothstep(.18,.78,max(fwidth(cell.x),fwidth(cell.y)));
	vec2 q = fract(cell)-.5;
	float prism = (1.-smoothstep(.05,.31,dot(q,q)))-.48;
	float facing = max(.0,dot(NORMAL,VIEW));
	float cone = .58 + .62*facing*facing;
	float glow = 1.+.71*prism*fade;
	// Each model has a central stop lamp above the main clusters. Keep it
	// dark with the parking lights on, so a brake application reads clearly.
	if (running && abs(guide.x)<.24 && guide.y>1.) {
		glow = .0;
	}
	ALBEDO = resin.rgb*(.59+.60*prism*fade);
	METALLIC = .28;
	SPECULAR = .38;
	ROUGHNESS = .26-.13*prism*fade;
	NORMAL = normalize(NORMAL + vec3(q,0.)*.18*fade);
	EMISSION = filament.rgb * glow * energy * cone;
}
