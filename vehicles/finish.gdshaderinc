// The street probes are rendered from this project's own city. A finite
// reflection volume shifts nearby shop fronts as the body and camera move.
uniform sampler2D quay : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D avenue : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D beads : filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
global uniform float harbour_time;
uniform bool night = false;
uniform bool rain = false;

varying vec3 panel;
varying vec3 panel_normal;
varying vec3 panel_tangent;
varying vec3 on_street;
varying vec3 origin;

void vertex() {
	panel = VERTEX;
	panel_normal = NORMAL;
	// Keep orange peel and water normals anchored to the rotating body.
	vec3 across = abs(NORMAL.x) > .69 ? vec3(0.,0.,1.) : vec3(1.,0.,0.);
	panel_tangent = normalize(mat3(MODELVIEW_MATRIX) * (across - NORMAL*dot(across,NORMAL)));
	on_street = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	origin = MODEL_MATRIX[3].xyz;
}

vec3 panel_finish(vec3 n, vec2 slope) {
	return normalize(n + panel_tangent*slope.x + cross(n,panel_tangent)*slope.y);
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
	vec2 uv = abs(panel_normal.x) > 0.69 ? panel.zy : panel.xy;
	uv = abs(panel_normal.y) > 0.73 ? panel.xz : uv;
	vec2 drift = uv * vec2(2.6, 0.169) + vec2(0.0, harbour_time*0.051);
	vec4 film = texture(grain,drift);
	vec3 water = texture(beads,uv*scale).rgb;
	float drip = smoothstep(0.66,0.84,film.r)*streaks;
	vec2 refraction = (water.rg-0.5)*water.b*0.74 + (film.gb-0.5)*drip*0.41;
	return vec3(refraction, smoothstep(.098,.78,water.b) + drip);
}
