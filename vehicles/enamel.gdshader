shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://vehicles/finish.gdshaderinc"
uniform vec4 pigment : source_color = vec4(1.0);
uniform bool alloy = false;

void fragment() {
	vec3 v = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		v = pow(v,vec3(2.2));
	}
	vec4 etch = imperfections(alloy ? 3.8 : 1.72);
	vec3 paint = pigment.rgb * v;
	float wheel_dust = (1.0-smoothstep(0.05,0.77,panel.y))*(alloy?0.26:1.0);
	float grime = wheel_dust*smoothstep(0.29,0.92,etch.b) * 0.12;
	float flake = smoothstep(0.88,1.0,etch.a);
	vec3 n = normalize(NORMAL + vec3(etch.rg-vec2(0.5),0.0)*(alloy ? 0.049 : 0.019));
	vec3 water = vec3(0.0);
	if (rain) {
		water = droplets(1.08,0.26);
		n = normalize(n + vec3(water.xy,0.0));
	}
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW,n);
	float facing = clamp(dot(n,VIEW),0.0,1.0);
	float edge = pow(1.0-facing,3.0);
	float cosine = clamp((mat3(INV_VIEW_MATRIX)*n).y,-1.0,1.0);
	float bottom = smoothstep(0.12,0.90,panel.y);
	float shadow = alloy ? 0.91 : mix(0.69,1.0,bottom) * (0.94+cosine*0.08);
	ALBEDO = mix(paint*shadow,vec3(0.20,0.156,0.116),grime);
	ROUGHNESS = clamp((alloy ? 0.218 : 0.182) + 0.103*(etch.b-0.5) - flake*0.072 + 0.51*grime,0.098,0.51);
	METALLIC = alloy ? 0.81 : 0.49;
	SPECULAR = alloy ? 0.47 : 0.58;
	CLEARCOAT = alloy ? 0.13 : 0.76;
	CLEARCOAT_ROUGHNESS = 0.13 + grime*0.5;
	NORMAL = n;
	vec3 reflection = street(normalize(ray), 0.49+ROUGHNESS*1.72+min(2.4,length(VERTEX)*0.026));
	vec3 tint = alloy ? mix(vec3(0.14),paint,0.78) : mix(vec3(1.0),paint,0.24);
	float strength = alloy ? 0.39+0.45*edge : 0.18+0.53*edge;
	strength += (alloy ? 0.0 : 0.14)*(1.0-abs(cosine));
	if (rain) {
		ROUGHNESS = max(0.075,ROUGHNESS * 0.61);
		CLEARCOAT_ROUGHNESS = 0.07;
		strength += 0.12 + 0.29*water.z;
	}
	EMISSION = reflection*tint*strength*(1.0-grime*2.35)*(night ? 0.69 : 1.0);
}
