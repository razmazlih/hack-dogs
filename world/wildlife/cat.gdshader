shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform int coat;
uniform float clock;
uniform vec4 pose; // stride phase, walk weight, stretch weight, attention yaw
varying vec3 rest_position;
varying flat float region;
varying float flex;

mat2 rot(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}

void vertex() {
	rest_position = VERTEX;
	region = floor(UV2.x+.5);
	flex = UV2.y;
	bool asleep = coat==1;
	float step = pose.x;
	float walk = pose.y;
	float bow = pose.z;
	float breath = .0034*sin(3.1*clock);
	float lift = .0065*cos(12.56637*step)*walk;
	float chest = smoothstep(-.15,.15,VERTEX.z);
	if (region<.5) {
		VERTEX.y += lift+breath+bow*(.018-.131*chest*chest);
		VERTEX.z += .032*bow*chest;
		VERTEX.x *= 1.+breath*2.;
	} else if (region<3.5 || region>8.5) {
		vec3 head = asleep ? vec3(0.,.111,.167) : vec3(0.,.288,.222);
		VERTEX -= head;
		if (region==9.) {
			float lid = asleep ? .19 : 1.-.906*pow(max(0.,cos(clock*1.813)),290.);
			VERTEX.y = .009+(VERTEX.y-.009)*lid;
		}
		if (region==2. || region==3.) {
			float twitch = .154*sin(15.*clock)*pow(max(0.,cos(1.633*clock+region*4.)),12.);
			VERTEX.z += (VERTEX.y-.02)*twitch;
		}
		float pitch = (asleep ? -.16 : -.045+.085*sin(clock*1.45))-.164*bow;
		VERTEX.yz = rot(-pitch)*VERTEX.yz;
		NORMAL.yz = rot(-pitch)*NORMAL.yz;
		VERTEX.xz = rot(-pose.w)*VERTEX.xz;
		NORMAL.xz = rot(-pose.w)*NORMAL.xz;
		VERTEX += head+vec3(0.,breath+lift-.138*bow,bow*.044);
	} else if (region<7.5) {
		bool fore = region<5.5;
		float t = fract(step+mod(region,2.)*.5+(fore ? .768 : 0.));
		float swing = clamp((t-.59)/.41,0.,1.);
		float advance = .59*.5-t+smoothstep(.0,1.,swing);
		VERTEX.z += flex*advance*.397*walk;
		VERTEX.y += flex*flex*sin(swing*3.141593)*.046*walk;
		VERTEX.y += (1.-flex)*lift;
		VERTEX.y += (1.-flex)*bow*(fore ? -.095 : .018);
		VERTEX.z += bow*(fore ? .047+.116*flex : -.032*flex);
	} else {
		float f = flex*flex;
		float flick = pow(max(0.,cos(2.11*clock)),6.)*sin(12.1*clock);
		float sway = .064*sin(clock*2.+flex*2.)+.052*flick;
		if (asleep) {
			VERTEX.x -= f*(.012+.019*flick);
			VERTEX.y += f*.012*abs(flick);
		} else {
			VERTEX.x += f*sway;
			VERTEX.z += f*.032*cos(2.*clock+flex*3.);
			VERTEX.y += f*.027*sin(clock*1.5)+lift;
		}
	}
}

void fragment() {
	vec3 c = COLOR.rgb;
	vec3 p = rest_position;
	// Grain follows the lay of the coat, shorter across the cheeks.
	vec3 strands = vec3(p.x,p.y-.35*p.z,p.z);
	strands *= (region==1. ? vec3(874.,1012.,640.) : vec3(746.,1039.,272.));
	float fleck = fract(sin(dot(floor(strands),vec3(12.4,78.2,66.7)))*22187.);
	float fur = p.y+.002*(fleck-.5);
	if (region<8.5) {
		float light = .869+.185*fleck;
		if (region<.5) {
			float swirls = sin(125.*p.z+1.37*sin(38.*p.y)+1.39*sin(39.*p.z)+abs(p.x)*32.+.21*fleck);
			float bars = smoothstep(.18,.83,swirls)*smoothstep(.13,.261,fur);
			if (coat!=1) {
				c *= 1.-bars*.37;
				c = mix(c,vec3(.956,.824,.604),1.-smoothstep(.131,.166,fur+.017*cos(p.z*38.)));
				c *= 1.-.14*smoothstep(.22,.29,fur);
			} else {
				float chest = smoothstep(.15,.168,p.z+.43*fur-.67*abs(p.x));
				c = mix(c,vec3(.991,.965,.953),chest);
			}
		}
		if (region==1.) {
			vec3 face = p-(coat==1 ? vec3(0.,.111,.167) : vec3(0.,.288,.222));
			face.x = abs(face.x);
			float eye = length((face.xy-vec2(.034,.009))*vec2(.8,1.));
			if (coat!=1) {
				float tabby = smoothstep(.017,.038,face.y)*smoothstep(.22,.96,sin(face.x*301.+cos(face.z*78.)));
				c *= 1.-.384*tabby;
				float cheek = .57*sin(face.z*132.)+.55*sin(face.y*290.+face.z*121.);
				c *= 1.-.33*smoothstep(.052,.067,face.x)*smoothstep(.18,.96,cheek);
			}
			float halo = smoothstep(.041,.061,face.z)*(1.-smoothstep(.012,.023,eye));
			c = mix(c,vec3(.923,.82,.697),.72*halo);
			float bib = smoothstep(.056,.075,face.z-1.1*face.x-.37*face.y);
			c = mix(c,vec3(.995,.925,.81),bib);
		}
		if (region>=4. && region<8. && coat!=1) {
			c *= 1.-.226*smoothstep(.28,.81,sin(flex*28.+p.z*37.));
			c *= .82+.18*smoothstep(.025,.071,abs(p.x));
		}
		if (region==8. && coat!=1) {
			c *= 1.-.43*smoothstep(.17,.86,sin(flex*42.));
			c = mix(c,vec3(.94,.838,.75),smoothstep(.821,.911,flex));
		}
		c *= light*(.746+.254*smoothstep(.0,.157,fur));
	}
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
	ROUGHNESS = region==9. ? .184 : .855;
	SPECULAR = region==9. ? .5 : .193;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
