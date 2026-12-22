shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform float elapsed;

void vertex() {
    float phase = INSTANCE_CUSTOM.x * 6.2831853;
    // Glide in the updraft off the breakwater. The hand wing lags behind
    // the inner wing, flexing at the wrist on the downstroke.
    float time = elapsed*(12.0+INSTANCE_CUSTOM.y*1.1) + phase;
    float flap = .055+.945*smoothstep(.25,.85,sin(elapsed*1.24+phase));
    float palm = smoothstep(.17,.59,abs(VERTEX.x));
    float bend = sin(time-palm*.97) * flap * (.53+.21*palm);
    bend += .032*sin(elapsed*2.1+phase);
    float c = cos(bend), s = sin(bend)*sign(VERTEX.x);
    mat2 roll = mat2(vec2(c,s),vec2(-s,c));
    if (UV.x>.5) {
        VERTEX.xy = roll*VERTEX.xy;
        NORMAL.xy = roll*NORMAL.xy;
    }
    VERTEX.y += .032*flap*sin(time-2.5);
}

void fragment() {
    if (!FRONT_FACING) NORMAL = -NORMAL;
    ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
    BACKLIGHT = vec3(.124,.108,.087);
    ROUGHNESS = .82;
    SPECULAR = .19;
}
