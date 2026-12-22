shader_type spatial;
render_mode unshaded;
#include "res://vehicles/finish.gdshaderinc"
uniform vec3 center;

// Cosmetic rear-glass reflection. Match the vehicle heading to the same
// finite street probes as the wing mirrors, not a second world render.
void fragment() {
	vec2 uv = (panel.xy - center.xy) / vec2(.182,.046);
	vec3 local_ray = normalize(vec3(uv.x*1.26,uv.y*.34 + .029,1.0));
	vec3 bounce = street(mat3(MODEL_MATRIX) * local_ray,0.97);
	float shade = 1.0 - 0.85 * smoothstep(0.33,0.49,abs(uv.x));
	ALBEDO = mix(vec3(0.014,0.023,0.025),bounce*vec3(.54,.61,.68),shade);
}
