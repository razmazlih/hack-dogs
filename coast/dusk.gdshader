shader_type sky;

// Daylight scattering, long altocumulus streaks and a sun low over the port.
// This is a static radiance map; the scene's dynamic motion lives below the sky.
uniform vec3 sun_dir = vec3(-0.504, 0.173, -0.846);
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform bool linear_output = true;
uniform bool after_hours = false;

void sky() {
    vec3 ray = normalize(EYEDIR);
    float alt = max(0.0, ray.y);
    float toward_sun = max(0.0, dot(ray,sun_dir));
    float halo = pow(toward_sun, 6.0);
    float corona = pow(toward_sun, 100.0);
    vec3 horizon = mix(vec3(.84,.585,.418),vec3(1.23,.533,.225),halo);
    vec3 atmosphere = mix(vec3(.25,.429,.609),vec3(.62,.37,.308),halo);
    vec3 base = mix(horizon,atmosphere, smoothstep(-.03,.29,alt));
    base = mix(base,vec3(.042,.131,.267), smoothstep(.12,.81,alt));
    vec2 coord = ray.xz / (alt+.067) * vec2(.066,.105);
    float n = texture(clouds,coord+.26).r * .69
          + texture(clouds,coord*2.8-.317).r*.225
          + texture(clouds,coord*7.8).r*.085;
    float amount = smoothstep(.477,.607,n) * smoothstep(.012,.142,alt);
    vec3 edge_color = mix(vec3(.683,.599,.625),vec3(1.14,.658,.375),halo);
    vec3 shadow_color = mix(vec3(.304,.33,.446),vec3(.645,.342,.305),halo);
    vec3 wisps = mix(edge_color, shadow_color, smoothstep(.51,.661,n));
    base = mix(base, wisps, amount * .76);
    base += (vec3(.67,.32,.079)*pow(toward_sun,21.) +
             vec3(1.21,.674,.205)*corona +
             vec3(3.4,2.2,1.12)*pow(toward_sun,2000.))*(1.-amount*.65);
    float disk = smoothstep(.99985,.99991,toward_sun);
    base += disk*vec3(12.,9.,5.);
    base = mix(vec3(.149,.143,.18),base, smoothstep(-.26,.01,ray.y));
    if (after_hours) {
        float moon_axis = max(0.,dot(ray, normalize(vec3(-.512,.375,-.821))));
        vec3 midnight = mix(vec3(.095,.065,.153),vec3(.008,.026,.086),smoothstep(-.016,.25,alt));
        midnight = mix(midnight, vec3(.002,.006,.032),smoothstep(.17,.82,alt));
        vec3 stars = floor(ray * 242.);
        float seed = fract(sin(dot(stars,vec3(1.7,7.78,2.83))) * 43758.54);
        float distance_from_core = length(fract(ray * 242.)-.5);
        float glimmer = (1.-smoothstep(.055,.266,distance_from_core)) * step(.977,seed) * smoothstep(.08,.33,alt);
        midnight += vec3(.62,.83,1.24)*glimmer;
        midnight += vec3(.116,.224,.488)*pow(moon_axis,54.);
        midnight += vec3(2.36,2.56,2.76)*smoothstep(.99971,.99981,moon_axis);
        midnight = mix(midnight,vec3(.035,.052,.118)+.14*pow(moon_axis,24.),amount*.54);
        base = mix(vec3(.009,.029,.064),midnight,smoothstep(-.18,.025,ray.y));
    }
    if (!linear_output) {
        base = pow(base,vec3(.4545));
    }
    COLOR = base;
}
