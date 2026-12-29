shader_type spatial;
render_mode diffuse_burley;
global uniform float harbour_rain;
// These three textures are colour data in the same sRGB paint space.
uniform sampler2D chips : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D names : repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D mural : repeat_disable, filter_linear_mipmap_anisotropic;
varying vec2 metres;
varying flat vec2 cell;
varying flat float finish;

void vertex() {
	// The alpha byte stores the finish and the shop's actual sign tile.
	float code = floor(COLOR.a*255.+.5);
	finish = floor(code/64.);
	cell = vec2(mod(code,4.),floor(mod(code,64.)/4.));
	metres = UV*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	metres.x += dot(MODEL_MATRIX[3].xz,vec2(.559,.937));
}

void fragment() {
	vec3 grain = texture(chips,metres*1.87).rgb;
	float dents = texture(chips,metres*vec2(.38,.51)).r-.831;
	float streak = texture(chips,metres*vec2(.821,.048)).r-.831;
	float bare = smoothstep(.068,.158,dents*.71+.836-grain.r);
	vec3 enamel = COLOR.rgb;
	vec3 motif = enamel;
	if (finish>1.5 && finish<2.5) {
		motif = texture(mural,vec2(UV.x,UV.y*.738)).rgb;
	} else if (finish>.5) {
		vec2 location = (UV-vec2(.5,.466))*vec2(1.32,2.84)+.5;
		float border = max(abs(location.x-.5),abs(location.y-.5));
		vec2 at = (cell+clamp(location,vec2(.013),vec2(.987)))/vec2(4.,16.);
		vec3 decal = texture(names,at).rgb;
		motif = mix(enamel,decal,1.-smoothstep(.492,.50,border));
	} else {
		float line = abs(UV.y-.674);
		float border = smoothstep(.067,.073,line)-smoothstep(.085,.091,line);
		motif = mix(enamel,vec3(.886,.817,.693),border*.78);
	}
	vec3 paint = mix(enamel,motif,.791-.62*bare);
	// Sun-bleached ridges, dark slots and streaks below the box.
	float side = min(UV.x,1.-UV.x);
	float lip = 1.-smoothstep(.0,.037,side);
	float soot = (1.-smoothstep(.0,.144,UV.y))+.84*smoothstep(.71,1.,UV.y);
	float wear = clamp(soot*.91+lip*.71+.76*streak+1.5*dents,0.,1.);
	float rust = smoothstep(.049,.201,streak*.6+dents+.59*bare+.12*wear);
	paint = mix(paint,vec3(.455,.273,.147),rust*.59);
	paint *= clamp(.96+dents*.9+streak*.65+(grain.r-.831)*.97,.56,1.18);
	paint *= (1.-.4*wear)*UV2.x*(1.-harbour_rain*.129);
	ALBEDO = OUTPUT_IS_SRGB ? paint : pow(max(paint,vec3(.01)),vec3(2.2));
	AO = UV2.x;
	AO_LIGHT_AFFECT = .28;
	ROUGHNESS = clamp(.58+.22*wear+.19*rust-.24*harbour_rain,.29,.93);
	METALLIC = .23+.23*bare;
	NORMAL_MAP = vec3(grain.gb,1.);
	NORMAL_MAP_DEPTH = .44;
}
