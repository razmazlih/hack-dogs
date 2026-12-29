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
	vec3 n = panel_finish(NORMAL, (etch.rg-.5)*(alloy ? .027 : .0056));
	vec3 water = vec3(0.0);
	if (rain) {
		water = droplets(2.13,0.17);
		n = panel_finish(n,water.xy*.46);
	}
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW,n);
	float facing = clamp(dot(n,VIEW),0.0,1.0);
	float edge = pow(1.0-facing,3.0);
	float cosine = clamp((mat3(INV_VIEW_MATRIX)*n).y,-1.0,1.0);
	float bottom = smoothstep(.13,.97,panel.y);
	float shadow = alloy ? .94 : mix(.48,.84,bottom) * (.95+cosine*.08);
	// The coloured base coat absorbs light before it reaches the metal
	// flakes. Let the clear layer carry the neutral grazing highlights.
	vec3 base = paint * shadow;
	if (!alloy) {
		base *= mix(vec3(.78),vec3(1.),sqrt(paint));
	}
	ALBEDO = mix(base,vec3(.103,.078,.059),grime);
	ROUGHNESS = clamp((alloy ? .234 : .181) + .067*(etch.b-.5) - flake*.042 + .48*grime,.106,.51);
	METALLIC = alloy ? .77 : .61;
	SPECULAR = alloy ? .49 : .45;
	CLEARCOAT = alloy ? .13 : .52;
	CLEARCOAT_ROUGHNESS = .105 + grime*.5;
	NORMAL = n;
	vec3 reflection = street(normalize(ray), 0.49+ROUGHNESS*1.72+min(2.4,length(VERTEX)*0.026));
	vec3 tint = alloy ? mix(vec3(.21),paint,.74) : mix(vec3(1.),paint,.44-.27*edge);
	float strength = alloy ? .43+.41*edge : .118+.59*edge;
	strength += (alloy ? .0 : .105)*(1.0-abs(cosine));
	if (rain) {
		ROUGHNESS = max(0.075,ROUGHNESS * 0.61);
		CLEARCOAT_ROUGHNESS = 0.07;
		strength += .065 + .15*water.z;
	}
	EMISSION = reflection*tint*strength*(1.0-grime*2.35)*(night ? .81 : .94);
}
