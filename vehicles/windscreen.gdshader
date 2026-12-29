shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#define CABIN_OPTICS
#include "res://vehicles/finish.gdshaderinc"
#include "res://vehicles/wiper_sweep.gdshaderinc"

uniform sampler2D street_view : hint_screen_texture, repeat_disable, filter_linear;
uniform float film_clock;
uniform float airflow;

// At a point on the pane solve both crossings of the oscillating blade.
// The faint wet comb right behind the blade follows its circular sweep.
vec2 blade_pass(vec2 p) {
	float radius = length(p);
	float k = (atan(p.y,p.x) - REST_ANGLE) / TRAVEL;
	float blade = smoothstep(0.063,0.069,radius) * (1.0-smoothstep(0.776,0.781,radius));
	float edge = smoothstep(-0.006,0.005,k) * (1.0-smoothstep(.996,1.004,k));
	float outbound = acos(clamp(1.0-2.0*k,-1.,1.)) * SWEEP_TIME / TAU;
	float inbound = SWEEP_TIME - outbound;
	float age = phase - (phase < inbound ? outbound : inbound);
	if (age < 0.) {
		age = phase + PERIOD - inbound;
	}
	float swept = edge * blade;
	float water = 1.0 - swept * (1.0 - smoothstep(0.075, 1.56, age));
	float comb = texture(grain,vec2(radius*.54,.44)).r;
	return vec2(water, swept * (1.0-smoothstep(.01,.58,age)) * comb);
}

// A staggered set of local tracks. Drops gather, run down the glass or
// stream backwards on the side windows, and leave a thinning trail.
vec3 rivulet(vec2 at) {
	vec2 tracks = at * vec2(24.0,5.5);
	tracks.y += fract(floor(tracks.x)*.61803);
	vec2 cell = floor(tracks);
	vec3 random = textureLod(grain,(cell+.5) / vec2(textureSize(grain,0)),0.0).rgb;
	float cycle = fract(film_clock * (.24+.42*random.r) + random.b);
	float run = smoothstep(.19,.87,cycle);
	vec2 p = fract(tracks) - vec2(.22+.56*random.g,.82-.71*run);
	p.x += .033 * sin(at.y*88.0+cell.x);
	vec2 body = p * vec2(10.5,24.0);
	float size = smoothstep(.0,.16,cycle)*(1.0-smoothstep(.84,1.,cycle));
	float drop = (1.0-smoothstep(.51,1.,dot(body,body))) * size;
	float tail = smoothstep(0.,.04,p.y) * (1.0-smoothstep(.04,.26,p.y));
	float streak = tail * run * size * (1.0-smoothstep(.012,.046,abs(p.x)));
	return vec3(body*drop + vec2(14.*p.x,0.)*streak, drop+.43*streak);
}

vec4 inner_glass(vec2 screen, vec2 size) {
	bool front = panel.z < 0.0 && abs(panel_normal.x) < 0.4;
	float t = (panel.z - windscreen.x) / windscreen.y;
	float x = panel.x / span(t);
	t += .026 * (1.0 - x*x) * sin(PI * t) / windscreen.y;
	vec2 uv = vec2(panel.x / span(t), t);
	// Ceramic border with a graded dot matrix at the adhesive line.
	float border = min(.94-abs(uv.x),min(t-.069,.924-t));
	float falloff = 1.-smoothstep(.013,.052,border);
	vec2 dots = uv * vec2(129.,138.);
	dots.x += .5*mod(floor(dots.y),2.);
	float frit = 1.-smoothstep(.37*falloff, .37*falloff+.126, length(fract(dots)-.5));
	frit = mix(frit,.5*falloff,smoothstep(.32,.92,fwidth(uv.y)*138.));
	frit = front ? max(1.-smoothstep(.008,.014,border),frit*falloff) : 0.;
	float tint = front ? .044+.15*smoothstep(.78,.925,t) : .09;
	vec3 reflected = vec3(.013,.031,.043) * (night ? .20 : .73);
	float alpha = tint;
	if (rain) {
		vec2 wipe = vec2(1.,0.);
		if (front) {
			vec2 left = blade_pass(uv-spindle(.0));
			vec2 right = blade_pass(uv-spindle(1.));
			wipe = left.x < right.x ? left : right;
		}
		vec2 at = front ? vec2(panel.x, t*windscreen.y) : panel.zy;
		vec2 downhill = front ? vec2(-.36*panel.x*airflow,1.) : normalize(vec2(-airflow*2.4,1.));
		mat2 orientation = mat2(vec2(downhill.y,-downhill.x),downhill);
		vec3 moving = rivulet(transpose(orientation)*at);
		vec3 pinned = texture(beads,at*2.04).rgb;
		// Fresh drops do not all re-form on the same frame.
		float arrival = texture(grain,at*.067).b;
		float fill = smoothstep(.51*arrival, .42+.51*arrival, wipe.x);
		float density = clamp(pinned.b + moving.z,0.,1.)*fill;
		vec2 slope = (pinned.rg-.5)*pinned.b + orientation*moving.xy*.52;
		slope *= fill;
		slope.x *= !front && panel.x > 0. ? -1. : 1.;
		vec2 offset = slope * vec2(-.069*size.y/size.x,.069);
		vec3 through = texture(street_view,screen+offset).rgb;
		// A drop is a tiny lens. Its lower rim picks up a concentrated sky
		// highlight while the opposite edge bends light from dark asphalt.
		float glint = smoothstep(.052,.42,-slope.y+.14*slope.x);
		float shade = smoothstep(.032,.44,slope.y);
		vec3 sky = night ? vec3(.17,.25,.38) : vec3(.92,1.04,1.15);
		float wet = .76*density + .115*wipe.y;
		float coverage = min(1.,tint + wet);
		through = through*(.86-.72*shade) + sky*(glint + .11*wipe.y);
		reflected = (reflected*tint + through*wet) / coverage;
		alpha = coverage;
	}
	return vec4(mix(reflected,vec3(.002,.004,.006),frit),mix(alpha,.98,frit));
}

#include "res://vehicles/window_finish.gdshaderinc"
