shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, depth_draw_never;
instance uniform vec4 projectors : instance_index(0);
instance uniform vec2 outer : instance_index(1);
instance uniform float beam_level : instance_index(2);
varying vec3 lens;
varying vec3 eye;

void vertex() {
	lens = VERTEX;
	eye = (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz)*mat3(MODEL_MATRIX);
}

void fragment() {
	float facing = clamp(dot(NORMAL,VIEW),0.,1.);
	float rim = pow(1.0-facing,3.);
	float groove = sin((lens.y + .015*abs(lens.x))*1544.);
	groove *= 1.-smoothstep(.0009,.0038,fwidth(lens.y));
	ALBEDO = (lens.z>1.6 ? vec3(.038,.004,.006) : vec3(.024,.036,.052))*(1.+.43*groove);
	ROUGHNESS = .108+.031*groove;
	METALLIC = .32;
	SPECULAR = .44;
	ALPHA = .142 + .40*rim;
	if (lens.z < -1.6) {
		// A short setback inside the transparent housing gives the nested
		// optics parallax at an angle. Direct light peaks on the road axis.
		vec3 view = normalize(eye - lens);
		vec2 p = lens.xy - view.xy*(.014/max(.28,-view.z));
		p.x = abs(p.x);
		float r = min(min(length(p-projectors.xy), length(p-projectors.zw)), length(p-outer));
		float footprint = min(.024,fwidth(r));
		float disk = 1.-smoothstep(.013-footprint,.023+footprint,r);
		float ring = 1.-smoothstep(.0008,.0034+footprint,abs(r-.024));
		float axis = pow(clamp(-view.z,.0,1.),10.);
		float core = exp(-r*r*4450.);
		float power = beam_level * (.26+.74*axis) * smoothstep(.17,.72,-view.z);
		vec3 tint = vec3(.73,.87,1.);
		ALPHA = clamp(ALPHA + .33*disk + .17*ring + .39*power*disk,.0,1.);
		EMISSION = tint*(.036*ring + power*(27.*core + 3.6*disk + 1.4*ring));
	}
}
