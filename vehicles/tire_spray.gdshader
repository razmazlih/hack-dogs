shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// One planted wheel stroke per instance. The X/Z scales hold the wheel track
// half-width and wheelbase. Custom data holds displacement, yaw and end time.
// A negative end time marks a braking car. Small clock bias covers GL quantization.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform bool night;
varying flat float family;
varying vec2 flecks;
varying float density;
varying flat float brake;

void vertex() {
	family = VERTEX.y;
	brake = .0;
	float side = VERTEX.x;
	float dt = MODEL_MATRIX[1].y / 60.;
	float since = mod(clock - abs(INSTANCE_CUSTOM.w) + 4.002, 4.);
	vec2 start = MODEL_MATRIX[3].xz;
	vec2 across = MODEL_MATRIX[0].xz;
	vec2 offset = across * side;
	if (family > 2.5) offset -= MODEL_MATRIX[2].xz;
	float angle = INSTANCE_CUSTOM.z;
	float s = sin(angle);
	float c = cos(angle);
	mat2 turn = mat2(vec2(c,-s),vec2(s,c));
	vec2 a = start + offset;
	vec2 b = start + INSTANCE_CUSTOM.xy + turn*offset;
	vec2 motion = (b-a) / dt;
	float speed = length(motion);
	float strength = smoothstep(2.4,8.,speed);
	float force = smoothstep(3.,23.,speed);
	vec2 right = normalize(across);
	vec3 eye;
	if (family < .5) {
		// A dark displaced-water band and very thin wet shoulders. Each
		// end shares both vertices with its neighbour, even as the axle turns.
		float age = since + (1.-UV.y)*dt;
		vec2 p = mix(a,b,UV.y) + mix(right,turn*right,UV.y)*(UV.x-.5)*.325;
		eye = (VIEW_MATRIX * vec4(p.x,.018,p.y,1.)).xyz;
		flecks = p*1.72;
		density = strength*(.148+.103*force)*(1.-smoothstep(.14,.79,age));
	} else {
		// Continuous releases between the two wheel locations. A suspended
		// cloud travels with the car's wake and a finer spray falls ballistically.
		bool front = family > 2.5;
		bool drop = family == 2. || family == 4.;
		float seed = VERTEX.z*38. + float(INSTANCE_ID) + dot(start,vec2(.29,.639));
		vec4 p4 = fract(seed * vec4(.1031,.11369,.13787,.0973));
		p4 += dot(p4,p4.wzxy+33.33);
		vec4 rnd = fract((p4.xxyz+p4.yzzw)*p4.zywx);
		float age = since + dt*(1.-rnd.w);
		float life = (.28 + rnd.x*.19) * (.73+.36*force);
		if (front) life *= .68;
		if (drop) life *= 1.07;
		float t = clamp(age/life,0.,1.);
		float wind = dot(right,motion);
		float spread = (.20 + rnd.y*2.12) * (.51+.66*force);
		// A sideways skid blows more water past the outside sill.
		float drift = side*spread - wind*.28;
		float tow = (drop ? .29+.42*rnd.z : .59+.18*rnd.z) - t*.19;
		vec2 p = mix(a,b,rnd.w) + motion*(tow*age) + right*(side*(.025+.095*rnd.z)+drift*age);
		float lift = (drop ? 3.1+4.4*rnd.y : 4.2+3.1*rnd.z)*(.69+.79*force);
		float h = .041 + lift*age*max(0.,life-age);
		eye = (VIEW_MATRIX*vec4(p.x,h,p.y,1.)).xyz;
		vec2 q = UV-.5;
		if (drop) {
			vec2 trail = motion*(tow-1.) + right*drift;
			vec3 v = mat3(VIEW_MATRIX)*vec3(trail.x,lift*(life-2.*age),trail.y);
			vec2 dir = normalize(v.xy+vec2(.0001));
			eye.xy += dir*(q.y*clamp(.014+length(v.xy)*.004,.022,.069));
			eye.xy += vec2(dir.y,-dir.x)*q.x*(.0065+.010*rnd.x);
		} else {
			float diameter = (.145+.91*t)*(.56+.65*rnd.y)*(.72+.35*force);
			eye.xy += q*vec2(diameter*1.15,diameter*.76);
		}
		flecks = rnd.xy*1.77+UV*(.2+t*.08);
		density = (drop ? .65 : .156) * (front ? .68 : 1.) * strength * (.35+.75*force);
		if (night && !front && INSTANCE_CUSTOM.w < 0.) brake = 1. - smoothstep(.07,.29,age);
		density *= smoothstep(0.,.105,t) * (1.-smoothstep(.24,1.,t));
	}
	// Stay clear of the chase and cabin cameras. Cull expired drops before
	// rasterization instead of overpainting the same road with transparent quads.
	density *= smoothstep(.86,2.16,-eye.z) * (1.-smoothstep(21.,32.,-eye.z));
	bool active_sample = since < (family < .5 ? .79 : .55);
	POSITION = active_sample ? PROJECTION_MATRIX * vec4(eye,1.) : vec4(2.,2.,2.,1.);
}

void fragment() {
	vec2 q = UV*2.-1.;
	vec3 pale = night ? vec3(.42,.52,.63) : vec3(.72,.79,.84);
	vec3 color = mix(pale,vec3(.74,.36,.35),.68*brake);
	float alpha = density;
	if (family < .5) {
		vec3 grit = texture(grain,flecks).rgb;
		float d = abs(q.x) + (grit.g-.5)*.28;
		float water = 1.-smoothstep(.32,.76,d);
		float edge = smoothstep(.57,.74,d)*(1.-smoothstep(.74,.97,d));
		color = mix(vec3(.061,.073,.083),pale,edge);
		alpha *= (water + edge*.27) * (.38 + grit.b);
	} else {
		float softness = max(0.,1.-dot(q,q));
		if (family == 1. || family == 3.) {
			float grainy = texture(grain,flecks).b;
			softness *= clamp(.05+1.71*grainy,.05,1.52);
		}
		alpha *= softness;
	}
	ALBEDO = OUTPUT_IS_SRGB ? color : color*color;
	ALPHA = alpha;
}
