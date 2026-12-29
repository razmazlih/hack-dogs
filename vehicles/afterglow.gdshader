shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
varying float exposure;

void vertex() {
	// NORMAL stores the path tangent. Motion toward or away from the
	// observer leaves little lateral smear in the chase camera.
	vec3 eye = normalize(CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
	float along = abs(dot(eye,mat3(MODEL_MATRIX)*NORMAL));
	exposure = 1.-smoothstep(.44,.90,along);
}

void fragment() {
	float edge = abs(2.*UV.x-1.);
	float power = COLOR.a;
	vec3 light;
	if (COLOR.r>.5) {
		// Keep the peripheral speed cue soft and taper its ends.
		float streak = sin(3.141593*UV.y);
		light = vec3(.59,.75,.86);
		power *= .23*streak*streak*exp(-5.*edge*edge);
	} else {
		// Short shutter trails with the bright filament inside a wider halo.
		light = vec3(1.,.022,.009);
		power *= exposure*(.60*exp(-24.*edge*edge)+.13*exp(-3.5*edge*edge));
	}
	ALBEDO = OUTPUT_IS_SRGB ? sqrt(light) : light;
	ALPHA = power;
}
