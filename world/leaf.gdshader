shader_type spatial;
render_mode cull_disabled;
global uniform float harbour_time;
global uniform float harbour_rain;
uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D mask : filter_linear_mipmap, repeat_disable;
uniform bool separate_mask = false;
uniform bool pinnate = false;
uniform bool flowering = false;
uniform float breeze = .04;
varying float shade;
varying flat float petal;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	float phase = dot(at.xz,vec2(.47,.25));
	float t = UV2.x!=0. ? UV2.y : 1.-UV.y;
	shade = UV2.x!=0. ? abs(UV2.x) : .55+.48*t;
	petal = step(.01,-UV2.x);
	// The gust crosses the crowns as a front. Edge flutter follows the bend.
	float wind = harbour_time*(1.18+.36*harbour_rain);
	float gust = sin(wind+phase)+.34*sin(wind*2.5+phase+t*2.);
	float reach = breeze*t*(1.+.92*harbour_rain);
	VERTEX.y += t*reach*gust;
	VERTEX.x += reach*.52*sin(wind*.83+phase+2.71*t);
	if (pinnate) {
		VERTEX.y += reach*(1.-UV.y)*.56*sin(4.37*wind+at.z*1.9);
		shade *= .89+.12*t+.056*sin(3.48*at.x+2.91*at.z);
	}
}
void fragment() {
	vec4 leaf = texture(leaves,UV);
	if (separate_mask) {
		leaf.a = texture(mask,UV).r;
		if (flowering && petal>.5) leaf.rgb = vec3(.39+2.86*leaf.g);
		if (UV.x>1.5) leaf = vec4(OUTPUT_IS_SRGB ? vec3(.42,.294,.165) : vec3(.14,.067,.021),1.);
	}
	vec3 tint = COLOR.rgb*shade;
	if (flowering && petal<.5) tint = vec3(.77,.93,.61)*shade;
	if (!OUTPUT_IS_SRGB) tint = pow(tint,vec3(2.2));
	ALBEDO = tint*leaf.rgb*(1.-.12*harbour_rain);
	ROUGHNESS = mix(.59,.31,harbour_rain);
	SPECULAR = .22+.11*harbour_rain;
	BACKLIGHT = ALBEDO * vec3(.39,.47,.22);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = .38;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
