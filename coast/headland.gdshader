shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;
uniform bool night = false;
uniform bool shower = false;
uniform sampler2D stone : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying flat float kind;

void vertex() {
    world = VERTEX;
    kind = COLOR.a;
}

void fragment() {
    // Only a few percent of the contrast in the rocks and clifftop houses
    // survives a half kilometre of haze. Scatter matches the low sea sky.
    vec2 uv = vec2(world.x+world.z,world.y);
    float detail=texture(stone,uv*.041).r-.46;
    float ridges=texture(stone,uv*vec2(.007,.021)).r;
    float y=clamp(world.y*.038,0.,1.);
    float k=clamp((length(VERTEX)-295.)/574.,0.,1.);
    float haze=clamp(.29+.64*k+.24*(1.-y),0.,1.);
    float tint=dot(COLOR.rgb,vec3(.35,.47,.18))-.3;
    vec3 far_rock=vec3(.141,.128,.151);
    vec3 aerosol=vec3(.437,.292,.215);
    if (shower) {
        aerosol=vec3(.281,.31,.34);
        haze=.18+.82*haze;
    }
    if (night) {
        far_rock=vec3(.008,.013,.024);
        aerosol=vec3(.038,.051,.091);
    }
    vec3 ridge=mix(far_rock*(.84+.42*tint+.27*detail+.29*ridges),aerosol,haze);
    float town=step(.45,kind);
    ridge+=town*(night?vec3(.005,.005,.009):vec3(.044,.029,.029));
    if (night && town>.5) {
        vec2 win=uv*vec2(.389,.4);
        float lamp=fract(39.49*sin(dot(floor(win),vec2(13.37,9.772))));
        float pane = smoothstep(.51,.72,fract(win.x))*smoothstep(.52,.69,fract(win.y));
        ridge += vec3(.61,.37,.151)*smoothstep(.61,.89,lamp)*pane;
    }
    ALBEDO = OUTPUT_IS_SRGB ? pow(ridge,vec3(.4545)) : ridge;
}
