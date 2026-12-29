shader_type spatial;
render_mode diffuse_burley;
global uniform float harbour_rain;
uniform sampler2D fibres : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 grain;
varying float foot;
varying float aged;

void vertex() {
	// Exactly two repeats around the circumference to keep the seam closed.
	float height = length(MODEL_MATRIX[1].xyz);
	grain = UV*vec2(2.,height*1.22) + MODEL_MATRIX[3].xz*.39;
	foot = smoothstep(.07,1.08,height*(1.-UV.y));
	aged = smoothstep(.37,.84,UV.y+.12*cos(MODEL_MATRIX[3].z));
}
void fragment() {
	vec3 bark = texture(fibres,grain).rgb;
	float rim = clamp(1.-abs(UV2.x)-abs(UV2.y),0.,1.);
	// The surfaces left by the saw are paler and drier than the bark below.
	float chip = smoothstep(.08,.34,-UV2.y+(bark.g-.47)*.66);
	float dirt = smoothstep(.0,.43,rim+(bark.g-.47)*.91);
	vec3 colour = COLOR.rgb*mix(vec3(.92,.83,.76),vec3(1.31,1.32,1.36),chip);
	colour *= (.48+bark*.97)*mix(.58,1.,dirt)*mix(.54,1.,foot);
	colour = mix(colour,colour*vec3(.67,.78,.94),aged);
	colour *= 1.-harbour_rain*(.16-.059*chip);
	ALBEDO = OUTPUT_IS_SRGB ? colour : pow(colour,vec3(2.2));
	AO = mix(.61,1.,dirt)*mix(.72,1.,foot);
	NORMAL_MAP = texture(detail,grain).rgb;
	NORMAL_MAP_DEPTH = .84;
	ROUGHNESS = .88-.31*harbour_rain;
	SPECULAR = .3;
}
