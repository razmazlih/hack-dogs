shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D image : source_color, filter_linear, repeat_disable;
uniform bool online = false;

void fragment() {
    vec3 video = vec3(0.);
    if (online) {
        video=texture(image,UV).rgb;
        float detail=1.-smoothstep(.4,1.35,fwidth(UV.y)*540.);
        video*=1.-.095*detail*(1.+cos(UV.y*TAU*270.));
        video*=mix(.62,1.,clamp(dot(VIEW,NORMAL),0.,1.));
    }
    ALBEDO=video*(OUTPUT_IS_SRGB ? 1. : 1.65)+vec3(.005,.008,.011);
}
