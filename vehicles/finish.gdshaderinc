// The street probes are rendered from this project's own city. A finite
// reflection volume shifts nearby shop fronts as the body and camera move.
uniform sampler2D quay : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D avenue : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform bool night = false;
uniform bool rain = false;

varying vec3 panel;
varying vec3 on_street;
varying vec3 origin;

void vertex() {
	panel = VERTEX;
	on_street = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	origin = MODEL_MATRIX[3].xyz;
}

vec3 street(vec3 ray, float blur) {
	vec3 p = on_street - origin;
	vec2 lane = mod(origin.xz + vec2(34.0,33.0), vec2(68.0,66.0)) - vec2(34.0,33.0);
	float turn = smoothstep(-5.0,5.0,abs(lane.x)-abs(lane.y));
	// The quay and downtown probes look along the long axis of a street.
	float a = turn*1.570796;
	mat2 road = mat2(vec2(cos(a),sin(a)), vec2(-sin(a),cos(a)));
	ray.xz = road * ray.xz;
	p.xz = road * p.xz;
	float district = smoothstep(-57.0,-22.0,origin.x);
	float block = mix(28.0,-41.0,district);
	float along = mix(origin.z,origin.x,turn);
	p.z += 13.0*sin((along-block)/13.0);
	p.x += clamp(mix(lane.x,-lane.y,turn),-7.0,7.0)*0.74;
	p.y += clamp(origin.y,0.0,8.0) - 1.36;
	float ground = ray.y < -0.01 ? -1.36/ray.y : 100.0;
	float depth = min(ground, min(36.0,16.0/max(0.05,abs(ray.x))));
	vec3 shifted = normalize(ray*depth + p*smoothstep(-0.92,0.05,ray.y));
	vec2 uv = vec2(atan(shifted.x,shifted.z)/6.283185, -asin(clamp(shifted.y,-1.0,1.0))/3.141593) + 0.5;
	vec3 color = mix(textureLod(quay,uv,blur).rgb,textureLod(avenue,uv,blur).rgb,district);
	// Keep actual scene sky illumination on upward faces.
	float visible = 1.0-smoothstep(0.56,0.94,ray.y);
	return color * visible;
}

vec4 imperfections(float scale) {
	vec2 uv = vec2(panel.z+panel.x*0.76,panel.x-panel.y);
	return texture(grain, uv*scale);
}

// Water follows local panels. On the windscreen, the longer streaks
// drift downward while the small beads stay pinned to the paint.
vec3 droplets(float scale, float streaks) {
	vec2 uv = vec2(panel.x + panel.z * 0.71, panel.y + panel.z*0.19);
	vec2 offset = vec2(0.0, TIME * 0.071);
	vec2 drift = uv * vec2(3.68, 0.192) + offset;
	vec4 film = texture(grain,drift);
	vec4 beads = texture(grain,uv*scale);
	float drop = smoothstep(0.72,0.92,beads.r);
	float drip = smoothstep(0.73,0.93,film.r)*streaks;
	vec2 refraction = (beads.gb-0.5)*drop*0.91 + (film.gb-0.5)*drip*0.49;
	return vec3(refraction, drop + drip);
}
