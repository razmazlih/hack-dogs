shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 rest_position;
varying flat float region;
varying flat float shade;

mat2 rot(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}

// Custom data per bird is the stride, peck, wing beat and flight weight.
void vertex() {
	rest_position = VERTEX;
	region = floor(UV2.x+.5);
	float weight = UV2.y;
	float step = INSTANCE_CUSTOM.x;
	float peck = INSTANCE_CUSTOM.y;
	float beat = INSTANCE_CUSTOM.z;
	float air = INSTANCE_CUSTOM.w;
	shade = .865+.219*fract(float(INSTANCE_ID)*.633);
	float bob = sin(step*12.56637);
	if (region==3.) {
		float side = sign(VERTEX.x);
		vec3 pivot = vec3(.034*side,.139,.021);
		VERTEX -= pivot;
		float outer = smoothstep(.065,.248,abs(VERTEX.x));
		float flap = side * (.16+.999*sin(6.283185*beat-.51*outer));
		VERTEX.xy = rot(flap)*VERTEX.xy;
		NORMAL.xy = rot(flap)*NORMAL.xy;
		VERTEX = pivot+VERTEX*air;
	} else if (region>=4.) {
		float t = fract(step+mod(region,2.)*.5);
		float stride = clamp((t-.58)/.42,0.,1.);
		VERTEX.z += weight*(.29-t+smoothstep(.0,1.,stride))*.088*(1.-air);
		VERTEX.y += weight*.021*sin(3.14159*stride)*(1.-air);
		VERTEX.z -= weight*.104*air;
		VERTEX.y += weight*.076*air;
	} else {
		if (region==1.) {
			VERTEX.z += weight*(.013*bob+.021*air+.036*peck)*(1.-peck*.46);
			VERTEX.y -= weight*(.014*air+.048*peck);
			vec3 pivot = vec3(0.,.126,.048);
			float turn = 1.156*peck+.4*air;
			VERTEX.yz = pivot.yz + rot(turn)*(VERTEX.yz-pivot.yz);
			NORMAL.yz = rot(turn)*NORMAL.yz;
		}
		float tilt = peck*.384;
		VERTEX.yz = vec2(.103,0.) + rot(tilt)*(VERTEX.yz-vec2(.103,0.));
		NORMAL.yz = rot(tilt)*NORMAL.yz;
		VERTEX.y += .003*bob*(1.-air);
	}
}

void fragment() {
	vec3 c = COLOR.rgb;
	vec3 p = rest_position;
	if (region==2.) {
		float z = p.z-.386*(p.y-.144);
		float bars = min(abs(z+.056),abs(z+.086));
		c *= .31+.69*smoothstep(.004,.01,bars);
		c *= .5+.5*smoothstep(-.096,-.071,z);
		c *= 1.-.116*smoothstep(.46,.984,sin(749.*p.y+142.*p.z));
	}
	if (region==3.) {
		c *= .48+.52*smoothstep(-.083,-.059,p.z);
		c *= 1.-.19*smoothstep(.65,.98,sin(337.*abs(p.x)+180.*p.z));
	}
	if (region==1. && p.y<.18) {
		float sheen = pow(1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.),1.4);
		c += vec3(.174,.041,.163)*sheen;
	}
	c *= shade;
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
	ROUGHNESS = .724;
	SPECULAR = .242;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
