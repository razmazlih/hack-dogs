// The three terms come from Swell.WAVES and also drive the moored sloops.
// Each function returns height in metres followed by the two local slopes.
global uniform float harbour_rain;
uniform vec4 offshore[3];

vec3 offshore_swell(vec2 p, float t) {
    vec3 motion = vec3(0.);
    for (int i=0;i<3;i++) {
        vec4 wave = offshore[i];
        float phase = dot(p,wave.xy)-t*wave.z;
        float s = sin(phase);
        float h = s+.179*(s*s-.5);
        motion += wave.w*vec3(h,(1.+.358*s)*cos(phase)*wave.xy);
    }
    float fade = 1.-smoothstep(77.,239.,-p.x-115.);
    return motion*fade*(1.+.46*harbour_rain);
}
