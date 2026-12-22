shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform bool night=false;
uniform sampler2D salt : repeat_enable, filter_linear_mipmap;
varying vec3 at;
varying flat float kind;

void vertex() {
    at=VERTEX;
    kind=COLOR.a;
}

void fragment() {
    if (!FRONT_FACING) NORMAL = -NORMAL;
    vec3 dye=COLOR.rgb;
    vec2 panel=vec2(at.x+at.z,at.y);
    float grain=texture(salt,panel*.053).r;
    float wear=texture(salt,panel*vec2(.31,.04)).r;
    vec3 radiance=vec3(0.);
    float rough=.52;
    float metal=.11;
    if (kind>.90) {
        dye*=mix(.82,1.12,grain)*(.895+.16*wear);
        rough=.41+grain*.19;
    } else if (kind>.70) {
        float seam = abs(fract(at.y*1.36+at.x*.084)-.5);
        float stitch=1.-smoothstep(.008,.024+fwidth(seam),seam);
        dye*=.985-.058*stitch;
        radiance=dye*(night?.018:.102);
        BACKLIGHT=vec3(.21,.155,.11);
        rough=.78;
        metal=0.;
    } else if (kind>.51) {
        rough=.159;
        metal=.39;
        if(night) radiance=vec3(.42,.24,.114);
    } else if (kind>.31) {
        radiance=dye*(night?3.8:.36);
    } else {
        dye*=.68+.38*grain;
        metal=.0;
        rough=.94;
    }
    ALBEDO = OUTPUT_IS_SRGB ? dye : pow(dye,vec3(2.2));
    EMISSION = radiance;
    ROUGHNESS=rough;
    METALLIC=metal;
}
