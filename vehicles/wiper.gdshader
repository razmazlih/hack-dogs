shader_type spatial;
render_mode diffuse_burley;
#include "res://vehicles/wiper_sweep.gdshaderinc"
uniform vec3 height_profile; // lower height, crown, roof height

void vertex() {
	float theta = REST_ANGLE + TRAVEL * 0.5 * (1.0 - cos(TAU * min(phase / SWEEP_TIME, 1.0)));
	float side = step(1.0, VERTEX.z);
	if (VERTEX.y > 0.4) {
		theta = 0.;
		VERTEX.y -= 0.50;
	}
	float c = cos(theta);
	float s = sin(theta);
	vec2 sweep = spindle(side) + mat2(vec2(c,s),vec2(-s,c)) * VERTEX.xy;

	// Follow the same crowned surface and flared edges as the body mesh.
	float x = sweep.x;
	float t = sweep.y;
	float crown = 1.0 - x*x;
	float top = height_profile.z - 0.071 * pow(abs(x),3.0);
	float bottom = height_profile.x + height_profile.y * crown;
	float wave = sin(PI * t);
	vec3 pane = vec3(x * span(t), mix(bottom,top,t) + (0.014 + 0.009 * crown)*wave,
			windscreen.x + windscreen.y*t - 0.026*crown*wave);
	vec3 up = normalize(vec3(0.0, top-bottom, windscreen.y));
	vec3 outer = vec3(0.0, up.z, -up.y);
	VERTEX = pane + outer * (2.0*side - VERTEX.z);
	vec2 n = mat2(vec2(c,s),vec2(-s,c)) * NORMAL.xy;
	NORMAL = vec3(n.x,0.,0.) + up*n.y - outer*NORMAL.z;
}

void fragment() {
	ALBEDO = vec3(0.009,0.011,0.016);
	ROUGHNESS = 0.52;
	SPECULAR = 0.28;
}
