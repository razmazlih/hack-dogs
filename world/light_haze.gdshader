shader_type spatial;
render_mode cull_disabled, unshaded, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
global uniform float harbour_rain;
varying flat float strength;
varying vec2 plane;

void vertex() {
    vec3 centre = MODELVIEW_MATRIX[3].xyz;
    float d = length(centre);
    vec3 to_eye = normalize(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz);
    bool traffic = INSTANCE_CUSTOM.w>.5;
    float facing = traffic ? smoothstep(.39,.821,dot(to_eye.xz,INSTANCE_CUSTOM.yz)) :
        1.-smoothstep(-.019,.238,to_eye.y);
    strength = COLOR.a*facing*(1.-smoothstep(56.,127.,d))*(traffic ? .795 : 1.);
    // Keep dark, rear-facing and distant apertures out of the fragment stage.
    float radius = INSTANCE_CUSTOM.x*(1.+.39*harbour_rain)+.005*d;
    plane = VERTEX.xy*2.;
    VERTEX = centre+vec3(plane*radius*step(.009,strength),.134);
    POSITION = PROJECTION_MATRIX*vec4(VERTEX,1.);
}

void fragment() {
    float r = length(plane);
    float airy = exp(-4.9*r)*(1.-smoothstep(.664,1.,r));
    float core = exp(-18.3*r);
    float stretch = exp(-47.*abs(plane.y)-5.7*abs(plane.x));
    ALBEDO = COLOR.rgb*(airy*(.34+.153*harbour_rain)+core*1.661+stretch*.181);
    ALPHA = strength;
}
