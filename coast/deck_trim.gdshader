shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// All coordinates remain fixed to the launch. Reuse the clothing weave,
// marine salt map and plated metal from the existing asset library.
uniform sampler2D wear : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D weave : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D twill : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool night = false;
varying vec3 at;
varying vec3 local_normal;
varying vec3 view_local;
varying flat float finish;
varying flat vec3 lining;

void vertex() {
	at = VERTEX;
	local_normal = NORMAL;
	view_local = transpose(mat3(MODEL_MATRIX))*(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz)-VERTEX;
	finish = COLOR.a;
	lining = max(INSTANCE_CUSTOM.rgb,vec3(.12,.28,.45));
}

float band(float d, float radius) {
	float aa = max(.0003,fwidth(d)*.71);
	return 1.-smoothstep(radius-aa,radius+aa,abs(d));
}

void fragment() {
	if(dot(VIEW,NORMAL)<0.) NORMAL = -NORMAL;
	vec3 axes = abs(local_normal);
	vec2 panel = axes.x>axes.y && axes.x>axes.z ? at.zy : (axes.y>axes.z ? at.xz : at.xy);
	float stain = texture(wear,panel*.427).r;
	float dust = texture(wear,panel*1.7).g-.5;
	float weave_l = clamp((texture(weave,panel*2.2).g-.231)*2.36,-.33,.33);
	vec3 dye = COLOR.rgb;
	vec3 radiance = vec3(0.);
	float rough = .55;
	float metallic = .126;
	float rim = 1.-clamp(dot(VIEW,NORMAL),0.,1.);
	if (finish>.95) {
		dye *= (.857+.46*(stain-.78)+.22*dust);
		rough = .418+abs(dust);
	} else if (finish>.85) {
		// Contoured seat shells with a contrasting sewn edge, fine grain
		// and two horizontal embossed channels below the grab rail.
		vec2 uv = vec2(at.z,at.y-4.37);
		float vinyl = texture(twill,panel*3.4).g;
		float pad = smoothstep(4.166,4.398,at.y);
		float frame = abs(at.z)-.205+smoothstep(.096,.217,uv.y)*.049;
		float seam = band(frame,.0034)*smoothstep(4.192,4.252,at.y);
		float edge = smoothstep(.0,.024,frame);
		float seam_top = abs(uv.y-.123-.185*uv.x*uv.x);
		float cut = band(seam_top,.0037);
		float stitch = .7+.3*cos(uv.y*425.);
		dye *= lining*(.713+.277*pad+.51*(vinyl-.295)+.33*weave_l+.33*dust+.18*rim);
		dye = mix(dye,dye*.59,edge);
		dye += vec3(.225,.222,.209)*seam*stitch;
		dye *= 1.-.47*(cut+.57*band(seam_top-.014,.0027));
		// Small twin-wave heat stamp below the handhold.
		float wave = uv.y-.052-.009*sin(uv.x*72.);
		float brand = max(band(wave,.0043),band(wave+.014,.0043))*(1.-smoothstep(.047,.055,abs(uv.x)));
		dye += brand*vec3(.221,.217,.202);
		if (at.y<4.225) {
			dye *= .731+.21*axes.y;
			dye += vec3(.096)*band(at.y-4.174,.004);
		}
		rough = .635+weave_l*.29;
		metallic = .032;
	} else if (finish>.75) {
		float edge = abs(fract(at.x/1.493+.276)-.5);
		dye *= 1.+weave_l*.69+.32*(stain-.849)-.177*band(edge,.011);
		dye *= .82+.14*sin(7.68*at.z+at.x*.243);
		radiance = dye*(night?.032:.137);
		BACKLIGHT = vec3(.08,.13,.136);
		rough = .789;
		metallic = .0;
	} else if (finish>.65) {
		float brushed = texture(wear,panel*vec2(.184,4.73)).g;
		dye *= .814+.25*brushed;
		rough = .257+.9*abs(dust)+.1*brushed;
		metallic = .729;
	} else if (finish>.55) {
		// Smoked wheelhouse panes. Recessed sight lines move behind
		// the gasket as the camera looks past the helmsman's station.
		vec3 dir = normalize(view_local);
		vec2 p = at.zy-dir.zy/max(.3,-dir.x)*1.937;
		float horizon = smoothstep(4.99,5.068,p.y);
		float mullion = band(fract(p.x/1.14+.5)-.5,.048);
		float frame = (1.-mullion)*horizon*(1.-smoothstep(5.643,5.714,p.y));
		float sky = smoothstep(4.7,5.923,p.y)*(1.-.7*mullion);
		dye = mix(dye*.489,vec3(.321,.482,.563),frame*.827+sky*.172);
		dye += vec3(.193,.218,.249)*rim*rim;
		dye *= .89+.27*dust;
		if (night) radiance = vec3(.54,.273,.11)*(.143+.68*frame);
		rough = (night?.282:.149)+abs(dust)*.38;
		metallic = night?.146:.323;
		SPECULAR = night?.14:.42;
	} else if (finish>.45) {
		dye *= .898+.28*(stain-.76)+.137*weave_l;
		rough = .69;
		metallic = .008;
	} else if (finish>.35) {
		radiance = dye*(night?1.97:.292);
	} else if (finish>.25) {
		float x = abs(fract((at.x+4.995)/.986+.5)-.5)*.986;
		float z = abs(at.z);
		float under = smoothstep(.18,.58,z)*(1.-smoothstep(1.83,2.297,z));
		float shadow = 1.-smoothstep(.161,.528,x);
		float near_foot = min(length(at.xz-vec2(-3.438,-2.277)),length(at.xz-vec2(-3.133,-2.387)));
		dye *= .62+.38*smoothstep(.026,.205,near_foot);
		float rib = abs(fract(z*67.)-.5);
		float antialias = 1.-smoothstep(.051,.281,fwidth(rib));
		float edge = (1.-smoothstep(.315,.345,z));
		float seam = band(x-.484,.008);
		dye *= (.86+.91*(stain-.81)+.58*dust-.37*shadow*under);
		dye *= 1.-.22*seam;
		dye = mix(dye,vec3(.261,.251,.228)*(.74+.62*antialias*rib+.35*dust),edge);
		rough = .622+.72*dust;
		metallic = .138;
	} else if (finish>.15) {
		float stripe = abs(fract(at.y*11.32+.037*sin(11.47*at.z))-.5);
		dye = mix(dye,vec3(.53,.227,.155),1.-smoothstep(.108,.127,stripe));
		dye *= .974+.64*weave_l;
		rough = .824;
		metallic = .0;
	} else {
		float wood = texture(wear,vec2(at.x*.25,(at.y+at.z)*6.32)).g;
		dye *= .68+.54*wood;
		rough = .339+abs(dust);
	}
	ALBEDO = OUTPUT_IS_SRGB ? dye : pow(max(vec3(.001),dye),vec3(2.2));
	ROUGHNESS = clamp(rough,.075,.962);
	METALLIC = metallic;
	EMISSION = radiance;
}
