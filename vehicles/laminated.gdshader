shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://vehicles/finish.gdshaderinc"

uniform bool inside = false;

void fragment() {
	vec4 grime = imperfections(1.84);
	float haze = smoothstep(0.48,0.96,grime.b)*0.047;
	float facing = clamp(dot(NORMAL,VIEW),0.0,1.0);
	float edge = pow(1.0-facing,2.15);
	vec3 n = normalize(NORMAL + vec3(grime.rg-0.5,0.0)*0.005);
	vec3 water = vec3(0.0);
	if (rain) {
		water = droplets(0.89,0.92);
		n = normalize(n + vec3(water.xy,0.0));
	}
	vec3 ray = normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n));
	float side = smoothstep(0.53,0.79,abs(panel.x));
	vec3 reflected = street(ray,0.73 + min(length(VERTEX)*0.035,1.54));
	ALBEDO = vec3(0.024,0.038,0.046) + haze;
	ROUGHNESS = 0.094 + haze;
	SPECULAR = rain ? 0.56 : 0.42;
	NORMAL = n;
	METALLIC = 0.27;
	EMISSION = reflected*vec3(0.72,0.89,1.0)*(0.48+edge*0.63)*(night ? 0.59 : 1.0);
	ALPHA = clamp(0.379 + side*0.078 + edge*0.54 + haze,0.31,0.95);
	if (rain) {
		ROUGHNESS = 0.064;
		ALPHA = min(0.95,ALPHA + 0.13 * water.z);
		EMISSION += vec3(0.05,0.066,0.08)*water.z;
	}
	if (!FRONT_FACING) {
		ALPHA = inside ? 0.061 + 0.21 * water.z : 0.36;
		EMISSION = vec3(0.0);
	}
}
