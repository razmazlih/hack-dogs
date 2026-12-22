shader_type spatial;
render_mode unshaded;
#include "res://vehicles/finish.gdshaderinc"
uniform vec3 center;

uniform sampler2D rear_feed : source_color, repeat_disable, filter_linear;
uniform bool live_feed = false;
void fragment() {
	vec2 uv = (panel.xy - center.xy) / vec2(.182,.046);
	vec3 local_ray = normalize(vec3(uv.x*1.26,uv.y*.34 + .029,1.0));
	vec3 bounce = street(mat3(MODEL_MATRIX) * local_ray,0.97);
	float shade = 1.0 - 0.76 * smoothstep(0.38,0.51,abs(uv.x));
	if (live_feed) {
		// The camera points aft, so reverse horizontal screen coordinates.
		vec3 image = texture(rear_feed,vec2(.5)-uv*vec2(.94,.9)).rgb;
		bounce = image*vec3(1.24,1.20,1.14);
	}
	ALBEDO = mix(vec3(0.014,0.023,0.025),bounce*vec3(.64,.72,.78),shade);
}
