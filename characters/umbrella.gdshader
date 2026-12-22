shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 nylon : source_color;
uniform float contrast;
uniform float extent;

void vertex() {
    // Rib tips follow an arc as the spring-loaded frame opens.
    float spread = 0.055 + 0.945 * extent;
    if (UV.y > 0.0) {
        VERTEX.xz *= spread;
        VERTEX.y = mix(0.835 - UV.y, VERTEX.y, spread * spread);
    }
}

void fragment() {
    vec3 dye = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
    ROUGHNESS = 0.43;
    SPECULAR = 0.26;
    if (UV.x < 1.5) {
        dye *= nylon.rgb * (1.0 - contrast * UV.x);
        if (!FRONT_FACING) {
            dye *= 0.63;
        }
        ROUGHNESS = 0.41;
    } else if (UV.x < 2.5) {
        METALLIC = 0.68;
    } else if (UV.x < 3.5) {
        // Stitches become a continuous thread as they shrink below one pixel.
        float stitch = UV.y * 178.0;
        float thread = mix(step(.32, fract(stitch)), .68, smoothstep(.18,.65,fwidth(stitch)));
        dye *= mix(.32, 1., thread);
    } else {
        ROUGHNESS = 0.67;
    }
    ALBEDO = dye;
}
