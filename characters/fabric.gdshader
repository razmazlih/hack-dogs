shader_type spatial;

// The cast shares a single surface. UV is the fabric grain in rest space,
// UV2.x selects a finish and COLOR carries the dye and baked self-occlusion.
void fragment() {
    vec3 tint = COLOR.rgb;
    float finish = round(UV2.x * 32.0);
    float edge = 1.0 - max(0.0, dot(normalize(NORMAL), VIEW));
    vec2 weave = UV * 229.0;
    vec2 footprint = fwidth(weave);
    float detail = 1.0 - smoothstep(0.16, 0.63, max(footprint.x, footprint.y));

    ROUGHNESS = 0.79;
    SPECULAR = 0.26;
    if (finish == 1.0 || finish == 3.0) {
        // Restrain the diagonal twill to close views to prevent shimmer.
        vec2 yarn = abs(fract(weave) - 0.5);
        float rib = abs(fract(weave.x + weave.y) - 0.5);
        tint *= 1.0 + detail * (rib + yarn.x - yarn.y - 0.25) * 0.11;
        tint += edge * edge * 0.032;
        ROUGHNESS = 0.87;
    } else if (finish == 2.0) {
        ROUGHNESS = 0.46;
    } else if (finish == 6.0) {
        // Tinted lenses.
        tint += vec3(0.095, 0.16, 0.19) * (edge + max(0.0, NORMAL.y) * 0.54);
        ROUGHNESS = 0.23;
        SPECULAR = 0.42;
    } else if (finish == 7.0) {
        ROUGHNESS = 0.61;
        SPECULAR = 0.19;
    }
    ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint, vec3(2.2));
    if (finish == 4.0 || finish == 5.0) {
        EMISSION = ALBEDO * (finish == 5.0 ? 0.86 : 0.29);
    }
}
