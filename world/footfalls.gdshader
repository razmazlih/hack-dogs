shader_type spatial;
render_mode cull_disabled, depth_draw_never, unshaded, shadows_disabled;

uniform float elapsed;
varying flat vec4 step_data;
varying flat float bead;

void vertex() {
    float age = elapsed-INSTANCE_CUSTOM.x;
    float wet = INSTANCE_CUSTOM.z;
    float power = INSTANCE_CUSTOM.w;
    step_data = vec4(age,INSTANCE_CUSTOM.y,wet,power);
    bead = UV2.x;
    if (bead>.5) {
        float seed = UV2.y;
        float flight = age / (.193 + .123*seed + .054*power);
        float a = bead*2.41 + step_data.y*.62;
        float d = (.11 + .23*seed + .08*power)*flight;
        vec3 at = vec3(cos(a)*d,4.*flight*(1.-flight)*(.027+.079*seed+.087*power),sin(a)*d+.03);
        mat3 to_local = transpose(mat3(MODELVIEW_MATRIX));
        vec3 spray = to_local * vec3((UV-.5)*vec2(.009+.009*seed,.017+.027*seed),0.);
        VERTEX = flight<=1. && wet>.5 ? at+spray : vec3(0.);
    } else {
        if (age>mix(13.,2.6,wet)) VERTEX = vec3(0.);
    }
}

void fragment() {
    float age = step_data.x;
    vec2 q = UV-.5;
    if (bead>.5) {
        ALBEDO=vec3(.83,.94,1.);
        ALPHA=(1.-smoothstep(.13,.49,length(q)))*.67;
    } else {
        float wet = step_data.z;
        // Slanted toe, narrower instep on the inner edge, then heel.
        float side = mix(-1.,1.,step_data.y);
        vec2 toe = (q-vec2(.006*side,-.072))/vec2(.066,.102);
        vec2 heel = (q-vec2(-.004*side,.084))/vec2(.054,.069);
        float radius = min(length(toe),length(heel));
        float arch = length((q-vec2(side*.024,.018))/vec2(.031,.084));
        radius=min(radius,arch);
        float soft = clamp(fwidth(radius),.042,.47);
        float mask = 1.-smoothstep(.89-soft,1.07+soft,radius);
        float tread = abs(fract(q.y*52.+abs(q.x)*24.)-.5);
        float lines = smoothstep(.074,.178,tread)*(1.-smoothstep(.001,.012,fwidth(q.y)));
        float rim = 1.-smoothstep(.02,.14+soft,abs(radius-1.09));
        float r = length(q*vec2(1.,.82));
        float wave = (1.-smoothstep(.002,.018,abs(r-.052-sqrt(max(0.,age))*.44)));
        wave *= wet*(1.-smoothstep(.035,.60,age));
        float damp = 1.-smoothstep(mix(7.,.31,wet),mix(13.,2.6,wet),age);
        vec3 dark = mix(vec3(.162,.097,.036),vec3(.026,.036,.059),wet);
        vec3 tint = mix(dark,vec3(.93,.802,.603),rim*.58);
        tint = mix(tint,vec3(.68,.8,.99),wave);
        ALBEDO = OUTPUT_IS_SRGB ? sqrt(tint) : tint;
        ALPHA = max((mask*(.32+.16*lines)+rim*.27)*damp*(1.-wet*.52),wave*.31);
    }
}
