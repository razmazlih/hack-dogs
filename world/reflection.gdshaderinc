// A capture of the street inside this game. The reflected ray meets a
// finite opposite wall, street plane or sky. The offset changes continuously
// across independent panes and display cases along the same facade.
uniform sampler2D street_view : source_color, repeat_enable, filter_linear_mipmap;
uniform bool night = false;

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
