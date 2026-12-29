shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, shadows_disabled;

// Positive height is the highest horizontal roof. Zero means street level.
uniform sampler2D roofs : repeat_disable, filter_nearest;
uniform float elapsed = 0.0;
uniform bool in_cabin = false;
varying flat vec3 tint;
varying flat float strength;
varying flat float ripple;

float roof(vec2 p) {
	return textureLod(roofs,(p+vec2(144.,160.))/320.,0.).r;
}

void vertex() {
	// Integral numbers of revolutions in 100 s keep the clock precise on long walks.
	vec3 span = vec3(24.,16.,24.);
	vec3 eye = CAMERA_POSITION_WORLD;
	vec4 seed = INSTANCE_CUSTOM;
	float speed = 6.4 + floor(seed.w*17.)*.16;
	vec3 velocity = vec3(1.68, -speed, .72);
	vec3 rel = mod(seed.xyz*span + velocity*elapsed + span*.5 - eye,span)-span*.5;
	vec3 p = eye+rel;
	float h = p.x < -107. ? max(-.63,(p.x+107.)*.079) : roof(p.xz);
	float rise = p.y-h;
	float fade = (1.-smoothstep(7.6,11.97,length(rel.xz))) * (1.-smoothstep(6.3,7.97,abs(rel.y)));
	float d = max(length(rel),.001);
	float glint = smoothstep(.54,1.,sin(dot(p,vec3(.76,1.34,.57))+seed.x*56.));
	tint = mix(vec3(.69,.81,.94),vec3(1.,.933,.847),glint);
	// The windshield handles contact droplets and the wipers. Don't spawn
	// screen-sized drops in the gap between the driver and the dashboard.
	strength = fade * (in_cabin ? smoothstep(1.58,2.37,d) : smoothstep(.78,1.84,d));
	ripple = -1.;
	if (rise>0.) {
		// Wind remains in world space even while orbiting the player.
		vec3 track = normalize(velocity);
		vec3 right = normalize(cross(track,rel)+vec3(.0001));
		float width = .0043+d*.0026;
		float trail = .097+.135*seed.w;
		p += right*(width*VERTEX.x) + track*(trail*VERTEX.y);
		strength *= (.228+.149*seed.w+.179*glint)*smoothstep(0.,.17,rise);
	} else {
		// At contact the very same quad lies flat, fixed at the impact point.
		float age = -rise/speed;
		vec2 hit = p.xz-velocity.xz*age;
		float life = .213+seed.x*.18;
		ripple = age/life;
		float radius = .011+(.063+.072*seed.w)*sqrt(ripple);
		float width = ripple>1. ? 0. : radius*2.;
		p.xz = hit+VERTEX.xy*width;
		p.y = h+.018;
		strength *= .148*(1.-smoothstep(.03,1.,ripple));
		if (seed.z<.47 && ripple<1.) {
			// A few drops throw a short fan of beads rather than a complete ring.
			float flight = min(1.,age/.132);
			vec2 across = normalize(vec2(rel.z,-rel.x)+vec2(.0001));
			p.xz = hit+across*VERTEX.x*(.091+.184*flight);
			p.y += (VERTEX.y+.5)*(.08+.036*seed.w);
			strength *= 3.33*(1.-smoothstep(.38,1.,flight));
			ripple = 1.+flight;
		}
		if (hit.x < -106.93 || abs(roof(hit)-h)>.05 || eye.y<h || age>life) {
			strength = 0.;
		}
	}
	VERTEX = (VIEW_MATRIX*vec4(p,1.)).xyz;
}

void fragment() {
	vec2 q = UV*2.-1.;
	float alpha;
	if (ripple<0.) {
		float core = max(0.,1.-abs(q.x));
		alpha = core*core*(1.-smoothstep(.12,1.,abs(q.y)));
	} else if (ripple>1.) {
		float t = ripple-1.;
		float y = UV.y-1.+3.4*t*(1.-t);
		float x = abs(q.x)-.72*t-.034;
		alpha = (1.-smoothstep(.0,.165,length(vec2(x,y*1.14))));
		alpha += .66*(1.-smoothstep(.02,.18,length(vec2(x*.91+.26,y+.28))));
	} else {
		float r = length(q);
		float aa = clamp(fwidth(r),.04,.28);
		float edge = 1.-smoothstep(.01,.054+aa,abs(r-.72));
		float second = 1.-smoothstep(.01,.039+aa,abs(r-.44));
		float bead = 1.-smoothstep(.03,.46,r);
		float side = clamp(abs(dot(q,vec2(.66,.88))),0.,1.);
		// A highlight catches two short opposing arcs of the water rim.
		alpha = (edge*.88+second*.31)*(.13+side*side*1.72)+bead*(1.-smoothstep(.0,.24,ripple));
	}
	ALBEDO = OUTPUT_IS_SRGB ? tint : tint*tint;
	ALPHA = alpha*strength*(OUTPUT_IS_SRGB ? 1. : .59);
}
