shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Each emitter follows one axle. The bounds come from the hub positions
// and vehicle speed, with variation seeded once per particle in the pool.
varying float density;

void vertex() {
	float width = length(MODEL_MATRIX[0].xyz);
	float speed = length(MODEL_MATRIX[2].xyz);
	float side = INSTANCE_CUSTOM.x < 0.5 ? -1.0 : 1.0;
	float force = smoothstep(4.2, 17.0, speed);
	float life = mix(0.23, 0.445, INSTANCE_CUSTOM.y);
	float age = fract(TIME / life + INSTANCE_CUSTOM.z);
	float elapsed = life * age;
	float x = side*(width + elapsed * (0.44 + INSTANCE_CUSTOM.w * 1.28));
	float y = 0.076 + 5.4 * elapsed * (life - elapsed) * (0.56 + force);
	float z = (0.21 + speed * elapsed * (0.42 + 0.18 * INSTANCE_CUSTOM.w)) / speed;
	vec3 center = (MODELVIEW_MATRIX * vec4(x / width, y, z, 1.0)).xyz;
	float radius = (0.065 + age * 0.38) * (0.84 + INSTANCE_CUSTOM.y * 0.52);
	center.xy += VERTEX.xy * radius * vec2(1.95, 1.15);
	POSITION = PROJECTION_MATRIX * vec4(center, 1.0);
	density = (0.038 + 0.122 * force) * (1.0 - age) * smoothstep(0.0, 0.17, age);
	density *= smoothstep(4.2, 7.0, speed) * (1.0 - smoothstep(21.0, 32.0, -center.z));
}

void fragment() {
	vec2 point = UV * 2.0 - 1.0;
	float mist = max(0.0, 1.0 - dot(point, point));
	ALBEDO = vec3(0.47, 0.55, 0.61);
	ALPHA = mist * mist * density;
}
