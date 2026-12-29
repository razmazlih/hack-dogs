shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 road;

void vertex() {
	road = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

void fragment() {
	vec3 grit = texture(grain,road*.63).rgb;
	vec3 speck = texture(grain,road*2.32).rgb;
	float edge = abs(UV.x*2.-1.) + (grit.r-.5)*.21;
	float contact = 1.-smoothstep(.71,.98,edge);
	float grooves = abs(fract(UV.x*4.+.5)-.5);
	float ribs = 1.-smoothstep(.02,.14,grooves);
	ribs *= 1.-smoothstep(.021,.105,fwidth(UV.x));
	float deposit = clamp(.88+(grit.b-.5)*1.7+(speck.g-.5)*.89,.12,1.3);
	ALBEDO = OUTPUT_IS_SRGB ? vec3(.025,.023,.022) : vec3(.0017,.0014,.0014);
	ALPHA = COLOR.a*deposit*contact*(1.-.69*ribs);
}
