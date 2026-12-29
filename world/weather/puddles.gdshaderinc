// World-space rain contacts on the opaque street. Each offset grid owns one
// ring per cell. Its entire lifetime fits within the cell, so there are no
// discontinuities while the camera moves or the rain stops.
global uniform float harbour_rain;
global uniform float harbour_time;
uniform float water_level = 0.;
uniform sampler2D roofs : hint_default_black, repeat_disable, filter_linear;

vec2 impact(vec2 p, float phase) {
    vec3 seed = fract(floor(p).xyx * vec3(.1031,.1030,.0973));
    seed += dot(seed,seed.yzx+33.33);
    seed = fract((seed.xxy+seed.yzz)*seed.zyx);
    float age = fract(phase+seed.z);
    vec2 delta = fract(p)-.5-(seed.xy-.5)*.43;
    float r = max(.0001,length(delta));
    float ring = r-.256*sqrt(age);
    float out_slope = 1.-smoothstep(.0,.025,abs(ring));
    float in_slope = 1.-smoothstep(.0,.022,abs(ring+.035));
    float life = smoothstep(0.,.035,age)*(1.-smoothstep(.06,.95,age));
    return (delta/r)*(out_slope-in_slope*.76)*life;
}

vec2 rain_normal(vec2 p, float dist) {
    float clock = harbour_time*1.68;
    vec2 slope = impact(p*1.76,clock);
    slope += impact(p.yx*2.132+vec2(51.4,26.3),clock*1.13).yx;
    return slope*harbour_rain*(1.-smoothstep(3.,11.,dist));
}
