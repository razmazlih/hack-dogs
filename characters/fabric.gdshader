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

uniform sampler2D complexion : repeat_disable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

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
        float weave = texture(webbing, cord).g;
        dye *= clamp(1.0 + (weave - 0.28) * 1.34, 0.39, 1.87);
        dye += fuzz * 0.039;
        NORMAL_MAP = texture(twill_normal, cord).rgb;
        NORMAL_MAP_DEPTH = 1.25;
        ROUGHNESS = 0.81;
    } else if (finish == 2) {
        ROUGHNESS = 0.39;
        METALLIC = 0.28;
    } else if (finish == 6) {
        // Smoke-tinted lenses. Darken the zenith reflection under the brim.
        float horizon = smoothstep(-0.12, 0.29, NORMAL.y);
        dye += vec3(0.126, 0.179, 0.197) * (0.35 + horizon * 0.48 + fuzz);
        ROUGHNESS = 0.35;
        SPECULAR = 0.10;
    } else if (finish == 7 || finish == 12) {
        // The four principal portraits have a UV quadrant each. The weight
        // fades around the ear, so the head and neck share continuous skin.
        vec2 grain_uv = UV * 11.8;
        float sheen = 0.0;
        if (finish == 12) {
            vec4 face = texture(complexion, UV);
            dye *= mix(vec3(1.0), face.rgb * 2.0, UV2.y * 0.78);
            sheen = face.a * UV2.y;
            grain_uv = UV * 5.0;
        }
        vec3 pores = texture(grain, grain_uv).rgb;
        dye *= 1.0 + (pores.z - 0.46) * 0.104;
        dye += vec3(0.055, 0.018, 0.012) * fuzz;
        NORMAL_MAP = vec3(pores.xy, 1.0);
        NORMAL_MAP_DEPTH = 0.16;
        ROUGHNESS = 0.60 + (pores.z - 0.46) * 0.11 - sheen * 0.24;
        SPECULAR = 0.245 + 0.084 * sheen;
    } else if (finish == 13) {
        // UV radius 1 is the outside of the limbal ring. Darken the iris
        // under the upper lid, and let a corneal glint catch the sky.
        float r = length(UV);
        float iris = 1.0 - smoothstep(1.02, 1.16, r);
        float iris_color = smoothstep(0.40, 0.55, r) * (1.0 - smoothstep(0.80, 1.07, r));
        vec3 sclera = vec3(0.67, 0.58, 0.52) * (0.90 - 0.32 * smoothstep(-0.21, 0.65, UV.y));
        vec3 amber = vec3(0.057, 0.043, 0.042) + iris_color * vec3(0.281, 0.168, 0.085);
        amber += vec3(0.09, 0.098, 0.11) * smoothstep(-0.052, 0.61, UV.y);
        dye = mix(sclera, amber, iris);
        dye = mix(dye, vec3(0.95, 0.91, 0.85), UV2.y);
        ROUGHNESS = 0.29;
        SPECULAR = 0.145;
    } else if (finish == 8) {
        // Pigmented strands with a broad, soft rim.
        vec4 hair = texture(grain, UV * vec2(8.1, 4.8));
        dye *= 0.80 + hair.a * 0.68;
        dye += vec3(0.052, 0.044, 0.035) * fuzz * (hair.a + 0.5);
        NORMAL_MAP = vec3(hair.rg, 1.0);
        NORMAL_MAP_DEPTH = 0.55;
        ROUGHNESS = 0.60 - (hair.a - 0.5) * 0.25;
        SPECULAR = 0.23;
    } else if (finish == 11) {
        // Filter the dashes as a single thread once smaller than a pixel.
        float stitch = UV.x * 185.0;
        float thread = mix(step(0.24, fract(stitch)), 0.76, smoothstep(0.17, 0.55, fwidth(stitch)));
        dye *= mix(0.4, 1.0, thread);
    }
    ALBEDO = OUTPUT_IS_SRGB ? dye : pow(max(dye, vec3(0.0)), vec3(2.2));
    if (finish == 13) {
        EMISSION = vec3(0.84, 0.90, 1.0) * (0.001 + UV2.y * 0.43);
    } else if (finish == 4 || finish == 5) {
        EMISSION = ALBEDO * (finish == 5 ? 0.79 : 0.23);
    }
}
