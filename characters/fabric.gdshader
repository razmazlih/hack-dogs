shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// One draw surface per person. UV is measured in metres along each panel.
// Sample the scalar brightness of the fabric in its original encoding, then
// apply its weave to the dye in COLOR. The finish code sits in UV2.x.
uniform sampler2D shell : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shell_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shell_roughness : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D twill : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D twill_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D webbing : repeat_enable, filter_linear_mipmap_anisotropic;

void fragment() {
    vec3 dye = COLOR.rgb;
    int finish = int(round(UV2.x * 32.0));
    float grazing = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
    float fuzz = grazing * grazing;
    ROUGHNESS = 0.76;
    SPECULAR = 0.27;
    NORMAL_MAP = vec3(0.5, 0.5, 1.0);
    NORMAL_MAP_DEPTH = 0.0;

    if (finish == 1) {
        // Washed shell cloth, with a coarser layer of uneven dye.
        vec2 panel = UV * 10.5;
        float weave = texture(shell, panel).g;
        float wear = texture(twill, UV * vec2(2.35, 1.32)).g;
        dye *= clamp(1.0 + (weave - 0.232) * 2.5 + (wear - 0.295) * 2.05, 0.46, 1.59);
        dye += fuzz * 0.023;
        NORMAL_MAP = texture(shell_normal, panel).rgb;
        NORMAL_MAP_DEPTH = 0.76;
        ROUGHNESS = clamp(texture(shell_roughness, panel).r + 0.24, 0.49, 0.92);
    } else if (finish == 3) {
        vec2 cloth = UV * vec2(4.5, 2.54);
        float weave = texture(twill, cloth).g;
        dye *= clamp(1.0 + 3.65 * (weave - 0.295), 0.54, 1.75);
        dye += fuzz * 0.041;
        NORMAL_MAP = texture(twill_normal, cloth).rgb;
        NORMAL_MAP_DEPTH = 1.15;
        ROUGHNESS = 0.85;
        SPECULAR = 0.18;
    } else if (finish == 9 || finish == 10) {
        vec2 cord = finish == 9 ? UV * vec2(6.1, 11.25) : UV.yx * vec2(5.3, 3.2);
        float grain = texture(webbing, cord).g;
        dye *= clamp(1.0 + (grain - 0.28) * 1.34, 0.39, 1.87);
        dye += fuzz * 0.039;
        NORMAL_MAP = texture(twill_normal, cord).rgb;
        NORMAL_MAP_DEPTH = 1.25;
        ROUGHNESS = 0.81;
    } else if (finish == 2) {
        ROUGHNESS = 0.39;
        METALLIC = 0.28;
    } else if (finish == 6) {
        // Smoke tint and cool reflected sky at the upper rim.
        dye += vec3(0.084, 0.123, 0.139) * (grazing + max(0.0, NORMAL.y) * 0.63);
        ROUGHNESS = 0.21;
        SPECULAR = 0.42;
    } else if (finish == 7) {
        float pores = texture(twill, UV * vec2(5.3, 3.0)).g - 0.295;
        dye *= 1.0 + 0.63 * pores;
        dye += vec3(0.028, 0.009, 0.005) * fuzz;
        ROUGHNESS = 0.62 + pores * 0.34;
        SPECULAR = 0.22;
    } else if (finish == 8) {
        float strands = texture(webbing, UV.yx * vec2(5.0, 9.5)).g;
        dye *= 0.75 + strands;
        dye += fuzz * 0.024;
        ROUGHNESS = 0.63;
        SPECULAR = 0.19;
    } else if (finish == 11) {
        // Filter the dashes as a single thread once smaller than a pixel.
        float stitch = UV.x * 185.0;
        float thread = mix(step(0.24, fract(stitch)), 0.76, smoothstep(0.17, 0.55, fwidth(stitch)));
        dye *= mix(0.4, 1.0, thread);
    }
    ALBEDO = OUTPUT_IS_SRGB ? dye : pow(max(dye, vec3(0.0)), vec3(2.2));
    if (finish == 4 || finish == 5) {
        EMISSION = ALBEDO * (finish == 5 ? 0.79 : 0.23);
    }
}
