// Intersect the inclined beach in BeachProps with a broken wave train.
// World x increases towards land. Keep the final run-up inside SeaMesh.
global uniform float harbour_time;
float sand_height(float x) { return -.40437+(x+112.)*.079165; }
vec2 sand_drift(vec2 p) {
    return vec2(.34*sin(p.y*.27)+.12*sin(p.x*1.07),.19*sin(p.x*.54));
}
float breaker_phase(vec2 p, float t) {
    return p.x*1.041+.101*p.y+.653*sin(.316*p.y-.217*t)+.172*sin(.761*p.y+.389*t)-1.528*t;
}

vec3 shore_swell(vec2 p, float t, float rain) {
    float phase = breaker_phase(p,t);
    float s = sin(phase);
    float drift = .101+.20635*cos(.316*p.y-.217*t)+.13089*cos(.761*p.y+.389*t);
    float body = .065+.073*smoothstep(.61,3.9,-p.x-115.);
    float group = .84+.16*cos(.143*p.y-.614*t);
    float cross_sea = p.x*.542-p.y*.151-t*1.21;
    float h = s+.287*(s*s-.5);
    vec2 slope = cos(phase)*(1.+.574*s)*vec2(1.,drift);
    vec3 cross_wave = .026*vec3(sin(cross_sea),cos(cross_sea)*vec2(.542,-.151));
    return (vec3(h,slope)*body*group+cross_wave)*(1.+.216*rain);
}
