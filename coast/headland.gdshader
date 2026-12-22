shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;
uniform bool night = false;
uniform bool noon = false;
uniform bool shower = false;
uniform sampler2D stone : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying flat float kind;

void vertex() {
    world = VERTEX;
    kind = COLOR.a;
}

void fragment() {
    vec2 uv = vec2(world.x*.533+world.z,world.y);
    float detail=texture(stone,uv*.041).r-.46;
    float ridges=texture(stone,uv*vec2(.007,.021)).r;
    float y=clamp(world.y*.038,0.,1.);
    float k=clamp((length(VERTEX)-295.)/574.,0.,1.);
    float haze=clamp(.235+.671*k+.18*(1.-y),0.,.97);
    float tint=dot(COLOR.rgb,vec3(.35,.47,.18))-.3;
    vec3 far_rock=vec3(.128,.112,.124);
    vec3 aerosol=vec3(.474,.317,.234);
    if (noon) {
        far_rock=vec3(.057,.116,.15);
        aerosol=vec3(.385,.548,.714);
    }
    if (shower) {
        aerosol=vec3(.281,.31,.34);
        haze=.18+.82*haze;
    }
    if (night) {
        far_rock=vec3(.008,.013,.024);
        aerosol=vec3(.038,.051,.091);
    }
    vec3 face=mat3(INV_VIEW_MATRIX)*NORMAL;
    float shade=.74+.34*abs(dot(face,normalize(vec3(.223,.608,-.94))));
    float scrub=smoothstep(.27,.62,ridges+.24*detail);
    vec3 rock=far_rock*(.81+.71*tint+.38*detail+.38*ridges)*shade;
    if (noon) rock=mix(rock,rock*vec3(.71,.96,.59),scrub*.52);
    vec3 ridge=mix(rock,aerosol,haze);
    float town=step(.5,kind);
    if (town>.5) {
        vec2 win=uv*vec2(.393,.342);
        float lamp=fract(39.49*sin(dot(floor(win),vec2(13.37,9.772))));
        vec2 pane=1.-smoothstep(vec2(.109),vec2(.26),abs(fract(win)-vec2(.5,.57)));
        if (night) {
            ridge += vec3(.004,.005,.008);
            ridge += vec3(.68,.37,.136)*smoothstep(.57,.93,lamp)*pane.x*pane.y;
        } else {
            float light=smoothstep(.18,.9,shade)*(.87+.2*tint);
            vec3 limestone=mix(ridge,vec3(.54,.463,.404),light);
            if (noon) limestone=mix(ridge,vec3(.712,.69,.619),light);
            ridge=mix(ridge,limestone,(1.-haze)*.58);
            ridge*=1.-.131*pane.x*pane.y;
        }
    } else if (kind>.3) {
        // Coastal pines and cypresses stand out at the edges of the town.
        ridge=mix(ridge,far_rock,.53*(1.-haze));
    }
    ALBEDO = OUTPUT_IS_SRGB ? pow(ridge,vec3(.4545)) : ridge;
}
