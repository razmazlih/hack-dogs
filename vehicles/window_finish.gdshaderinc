// The driver's glass and ordinary traffic share the same exterior finish.
// Only the occupied cabin requests a scene colour buffer for refraction.
uniform bool inside = false;

void fragment() {
#ifdef CABIN_OPTICS
	if (!FRONT_FACING && inside && distance(CAMERA_POSITION_WORLD, origin) < 2.12) {
		vec4 pane = inner_glass(SCREEN_UV, VIEWPORT_SIZE);
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		METALLIC = 0.0;
		EMISSION = pane.rgb;
		ALPHA = pane.a;
	} else
#endif
	{
		vec4 grime = imperfections(1.84);
		float haze = smoothstep(0.48,0.96,grime.b)*0.033;
		float facing = clamp(dot(NORMAL,VIEW),0.0,1.0);
		float edge = pow(1.0-facing,2.15);
		vec3 n = normalize(NORMAL + vec3(grime.rg-0.5,0.0)*0.002);
		vec3 water = vec3(0.0);
		if (rain) {
			water = droplets(1.81,0.72);
			n = normalize(n + vec3(water.xy,0.0));
		}
		vec3 ray = normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n));
		float side = smoothstep(0.53,0.79,abs(panel.x));
		vec3 reflected = street(ray,0.73 + min(length(VERTEX)*0.035,1.54));
		ALBEDO = vec3(0.018,0.028,0.034) + haze;
		ROUGHNESS = 0.084 + haze;
		SPECULAR = rain ? 0.52 : 0.38;
		NORMAL = n;
		METALLIC = 0.19;
		EMISSION = reflected*vec3(0.72,0.89,1.0)*(0.43+edge*0.55)*(night ? 0.56 : 1.0);
		ALPHA = clamp(0.408 + side*0.074 + edge*0.54 + haze,0.31,0.95);
		if (rain) {
			ROUGHNESS = 0.064;
			ALPHA = min(0.95,ALPHA + 0.21 * water.z);
			EMISSION += vec3(0.051,0.066,0.08)*water.z;
		}
		if (!FRONT_FACING) {
			ALPHA = 0.36;
			EMISSION = vec3(0.0);
		}
	}
}
