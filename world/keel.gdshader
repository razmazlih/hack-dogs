shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float harbour_rain;
uniform sampler2D fleck : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D salt : repeat_enable, filter_linear_mipmap;
varying vec3 point;
varying vec3 world;
varying vec3 hull_normal;

void vertex() {
    point=VERTEX;
    world=(MODEL_MATRIX*vec4(point,1.)).xyz;
    hull_normal=NORMAL;
}

void fragment() {
    if (!FRONT_FACING) NORMAL=-NORMAL;
    vec2 panel = vec2(abs(hull_normal.x)>.76 ? point.z : point.x,point.y);
    vec3 finish = texture(fleck,panel*.72).rgb;
    float pits = texture(salt,panel*vec2(.84,.148)).r;
    float run = texture(salt,panel*vec2(3.53,.127)).r;
    vec3 dye = COLOR.rgb*(.761+.257*finish.r+.074*pits);
    if (abs(hull_normal.y)<.9) {
        float batter = 1.-smoothstep(.04,.28,abs(point.y-.116)+.226*(pits-.79));
        float corrosion = smoothstep(.866,.987,run+.17*(finish.r-.761));
        dye = mix(dye,vec3(.366,.196,.086),.393*corrosion*batter);
        // Narrow vertical plate joints and the dark rubber rubbing strip.
        float spacing = fract(panel.x*.55+.076);
        float joint = 1.-smoothstep(.0,.004+fwidth(spacing)*.595,min(spacing,1.-spacing));
        dye *= 1.-.163*joint*(1.-smoothstep(9.,37.,length(VERTEX)));
        float belt = smoothstep(.874,.89,point.y)*(1.-smoothstep(.927,.943,point.y));
        dye = mix(dye,vec3(.172,.191,.217),belt);
    }
    float wet = 1.-smoothstep(-.663,-.391,world.y+.083*(pits-.632));
    dye *= 1.-.148*wet;
    ALBEDO = OUTPUT_IS_SRGB ? dye : pow(dye,vec3(2.2));
    ROUGHNESS = mix(.396+.116*finish.r,.151,max(wet,harbour_rain*.65));
    METALLIC = .173;
    CLEARCOAT = .264+.529*wet;
    CLEARCOAT_ROUGHNESS = .273;
}
