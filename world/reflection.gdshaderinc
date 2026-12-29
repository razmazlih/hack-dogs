// A capture of the street inside this game. The reflected ray meets a
// finite opposite wall, street plane or sky. The offset changes continuously
// across independent panes and display cases along the same facade.
uniform sampler2D street_view : source_color, repeat_enable, filter_linear_mipmap;
uniform bool night = false;
uniform sampler2D beads : repeat_enable, filter_linear_mipmap;
global uniform float harbour_rain;
global uniform float harbour_time;

// Stationary droplets on the pavement side of the glass. Larger drops
// slide down in separate lanes and briefly smooth the water in their wake.
vec3 wet_pane(vec3 p, vec3 outward, float distance_to_eye) {
    if (harbour_rain < .5 || distance_to_eye > 16. || abs(outward.y) > .42) return vec3(0.);
    vec2 pane_uv = vec2(dot(p.xz,vec2(outward.z,-outward.x)),p.y);
    float track = pane_uv.x*6.57;
    float lane = floor(track);
    float key = fract(sin(lane*34.31)*1941.13);
    float speed = .039+.122*key;
    float y = fract(pane_uv.y*.84+key*17.38+harbour_time*speed);
    float x = fract(track)-.25-key*.5+.017*cos(p.y*21.+lane);
    float thin = (1.-smoothstep(.008,.032,abs(x)))*smoothstep(.01,.035,y)*(1.-smoothstep(.08,.46,y));
    vec2 head = vec2(x*23.,(y-.013)*106.);
    float drop = (1.-smoothstep(.68,1.08,length(head)));
    vec3 pin = texture(beads,pane_uv*1.68).rgb;
    float fade = 1.-smoothstep(4.1,16.,distance_to_eye);
    vec2 slope = (pin.rg-.5)*pin.b*(.7-.52*thin)+head*drop*.32;
    slope.x += thin*x*3.3;
    return vec3(slope,min(1.,pin.b+.43*thin+drop))*fade;
}

vec3 street_reflection(vec3 p, vec3 outward, vec3 reflected, float rough) {
    if (abs(outward.z) > .5) {
        reflected.xz = vec2(-reflected.z, reflected.x);
        p.xz = vec2(-p.z, p.x);
        outward.x = -outward.z;
    }
    vec3 offset = vec3(-outward.x * 8.2, p.y - 1.45, sin(p.z*.073)*9.);
    float opposite = min(38., 18. / max(.03, abs(reflected.x)));
    float ground = reflected.y < -.01 ? -p.y / reflected.y : 60.;
    vec3 ray = normalize(min(opposite,ground)*reflected + offset);
    vec2 uv = vec2(atan(ray.x,ray.z)/TAU+.5, .5-asin(clamp(ray.y,-1.,1.))/PI);
    vec3 probe = textureLod(street_view, uv, rough).rgb;
    if (OUTPUT_IS_SRGB) probe = pow(probe,vec3(2.2));
    return probe * (night ? 1.1 : 1.46);
}
