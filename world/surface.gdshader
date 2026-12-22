shader_type spatial;

// R carries grayscale albedo. G/B are the two signed components of the tangent-space normal.
uniform sampler2D surface : repeat_enable, filter_linear_mipmap_anisotropic;
// World-space contact shade, surface wear and residual moisture at pavement level.
uniform sampler2D wear : repeat_disable, filter_linear_mipmap;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
uniform bool pavement = false;
uniform float metres = 4.0;
uniform float relief = 0.55;
uniform float finish = 0.92;
varying vec2 tile_uv;
varying vec3 point;
void vertex() {
	vec3 span = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec2 size = abs(NORMAL.y) > 0.9 ? span.xz : vec2(abs(NORMAL.x) > 0.9 ? span.z : span.x, span.y);
	tile_uv = UV * size / metres;
	point = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec3 grain = texture(surface, tile_uv).rgb;
	ALBEDO = COLOR.rgb * grain.r;
	float damp = 0.0;
	float pool = 0.0;
	if (point.y < 1.2) {
		vec3 layer = texture(wear, (point.xz + vec2(144.0,160.0))/320.0).rgb;
		float fade = 1.0 - smoothstep(.0,1.2,point.y);
		damp = fade * layer.b;
		if (pavement && point.y < .05 && point.y > -.08) {
			vec3 fleck = texture(grit, point.xz/4.4).rgb;
			float coarse = texture(grit,point.xz/24.0).r;
			float drift = (coarse-.82)*2.4 + (fleck.r-.84)*1.65;
			// Sand gathers against curbs and alley walls, leaving the wheel paths clear.
			vec2 block = abs(mod(point.xz+vec2(34.0,33.0),vec2(68.0,66.0))-vec2(34.0,33.0));
			float lane = min(block.x,block.y);
			float verge = 1.0-smoothstep(.0,1.18,abs(lane-5.14));
			float alley = 1.0-smoothstep(.51,.96,layer.r);
			float dust = smoothstep(.34,1.03,max(alley,verge)*.74 + drift);
			ALBEDO = mix(ALBEDO, vec3(.89,.735,.551)*fleck.r, dust*.65);
			pool = smoothstep(.38,.72,layer.b + drift*.56) * (1.0 - .61*dust);
			damp = clamp(.46*layer.b+.7*pool,0.0,1.0);
			grain.gb = mix(grain.gb, vec2(.5) + (fleck.gb-.5)*.26, pool*.83);
		}
		ALBEDO *= mix(1.0, mix(.36,1.0,layer.r) * layer.g * (1.0 - .23*damp), fade);
	}
	if (!OUTPUT_IS_SRGB) { ALBEDO = pow(ALBEDO, vec3(2.2)); }
	NORMAL_MAP = vec3(grain.gb, 1.0);
	NORMAL_MAP_DEPTH = relief;
	SPECULAR = .5 + pool*.27;
	ROUGHNESS = clamp(finish + (grain.r - .82) * .42 - damp * .81, .095, 1.0);
}
