shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Colour alpha carries the object category. Only the free paper edge
// catches an occasional gust. The foot of each plant remains fixed.
void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if (COLOR.a < .32) {
		float breeze = sin(TIME*1.53+.54*p.z+.29*p.x)+.62*sin(TIME*2.92+.92*p.x);
		VERTEX.xz += UV.x*vec2(.008,.003)*breeze;
	} else if (COLOR.a < .75) {
		float gust = smoothstep(.69,1.,sin(TIME*.68+UV2.x));
		float curl = gust*(.72+.28*sin(TIME*11.37+UV2.x));
		VERTEX.yz += UV.y*UV.y*vec2(.033,-.026)*curl;
	}
	VERTEX.y -= .33*smoothstep(14.,21.,distance(p,CAMERA_POSITION_WORLD));
}

void fragment() {
	if (dot(NORMAL,VIEW)<0.) NORMAL = -NORMAL;
	vec3 paint = COLOR.rgb;
	if (COLOR.a < .32) {
		BACKLIGHT = vec3(.082,.076,.029);
	} else if (COLOR.a < .75) {
		// Thermal print, or two-colour handbills. Sparse linework is
		// filtered away once the ink strokes are smaller than a pixel.
		float u = UV.x;
		float v = UV.y;
		float margin = step(.113,u)*step(u,.896);
		float mask = 1.-smoothstep(.022,.091,fwidth(v));
		float ink = step(.572,fract(v*16.))*step(.22,v)*step(v,.73)*margin;
		ink *= step(u,.835+.08*cos(floor(v*16.)*13.8));
		ink += step(.51,fract(u*13.))*step(.788,v)*step(v,.89)*margin;
		paint *= 1.-.618*mask*ink;
		vec3 line = COLOR.a>.55 ? vec3(.68,.20,.095) : vec3(.08,.36,.41);
		float header = step(.068,v)*step(v,.196)*margin;
		paint = mix(paint,line,header);
		if (COLOR.a>.55 && v>.405 && v<.72 && margin>.5)
			paint = mix(paint,vec3(.13,.36,.374),.89);
	}
	ALBEDO = OUTPUT_IS_SRGB ? paint : pow(paint,vec3(2.2));
	ROUGHNESS = .82;
}
