shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;

varying vec2 at;
varying float fade;
void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	at = p.xz;
	// Use the world-space point in fragment for long kerb runs.
	fade = UV2.x==3. ? 1. : 1.-smoothstep(12.,21.,distance(p,CAMERA_POSITION_WORLD));
}

void fragment() {
	float kind = UV2.x;
	float weight = 1.;
	float mottling = sin(at.x*47.+at.y*36.)*.49+cos(at.y*32.-at.x*24.)*.36;
	mottling += sin(at.x*145.+at.y*116.)*.15;
	if (kind<.5) {
		weight = 1.-smoothstep(.14,1.,length(UV));
	} else if (kind<1.5) {
		float d = length(UV)+mottling*.24;
		weight = (1.-smoothstep(.45,.86,d))*(.77+mottling*.23);
		weight += .25*(1.-smoothstep(.0,.082,abs(d-.579)));
	} else if (kind<2.5) {
		weight = (1.-smoothstep(.38,.94,abs(UV.x+mottling*.23)))*(.85+.15*mottling);
	} else if (kind<3.5) {
		// Narrow mortar joints scored into the unpainted kerbstones.
		float s = UV.y*UV2.y*.5/1.16;
		float edge = abs(fract(s+.5)-.5);
		float aa = max(.002,fwidth(s));
		weight = (1.-smoothstep(.003,.009+aa,edge))*min(1.,.021/aa);
		weight += (1.-smoothstep(.008,.036,edge))*(.285+.2*mottling);
		weight *= 1.-smoothstep(10.,20.,length(VERTEX));
	} else {
		vec2 c = vec2(UV.x,UV.y-.78*(UV.x*UV.x-.37));
		weight = (1.-smoothstep(.34,.939,length(c)))*(.68+.32*mottling);
	}
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	ALPHA = clamp(weight*COLOR.a*fade,0.,1.);
}
