shader_type spatial;
render_mode cull_disabled, depth_draw_never, skip_vertex_transform, specular_disabled;
global uniform float harbour_time;
varying flat float phase;
varying flat float density;
varying flat float draft;

void vertex() {
	// A vertical strip turns around its base rather than around the camera.
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 eye = CAMERA_POSITION_WORLD-origin;
	vec2 right = normalize(vec2(eye.z,-eye.x)+vec2(.00001));
	vec2 delta = right*VERTEX.x*length(MODEL_MATRIX[0].xyz);
	VERTEX = (VIEW_MATRIX*vec4(origin+vec3(delta.x,VERTEX.y*length(MODEL_MATRIX[1].xyz),delta.y),1.)).xyz;
	NORMAL = VIEW_MATRIX[1].xyz;
	float side = length(eye.xz)/max(length(eye),.001);
	density = smoothstep(.08,.52,side)*(1.-smoothstep(2.,7.,length(eye)));
	draft = dot(right,vec2(.35,-.16));
	phase = harbour_time*1.82 + origin.z*1.64;
}

void fragment() {
	// Warm air lifts two thin filaments. Each widens and dissolves as it rises.
	float h = 1.-UV.y;
	float x = UV.x-.5-draft*h*h;
	float front = h*6.7-phase;
	float eddy = sin(front*1.67+.83*sin(front));
	float drift = .043*sin(phase*.51)+.09*eddy;
	float curl = x-drift*h-.044*sin(front);
	float radius = .028+.075*h;
	float a = (curl-.029)/(radius*(1.+.31*eddy));
	float b = (curl+.045+.124*h*sin(front*1.3))/radius;
	float mist = exp2(-a*a)+.73*exp2(-b*b);
	float cooling = 1.-smoothstep(.04,.84+.09*sin(front),h);
	ALBEDO = vec3(.89,.87,.83);
	ALPHA = (.161+.026*sin(front*2.47))*mist*density*cooling*smoothstep(0.,.091,h);
}
