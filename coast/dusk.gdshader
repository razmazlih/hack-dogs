shader_type sky;
// Three measured, scene-linear radiance panoramas. Project just the sky. Local
// architecture and the ocean supply the horizon and the reflected silhouettes.
uniform sampler2D harbour : filter_linear_mipmap, repeat_enable;
uniform sampler2D nightfall : filter_linear_mipmap, repeat_enable;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform bool after_hours = false;
uniform bool raining = false;
uniform bool linear_output = true;
uniform vec3 sun_dir = vec3(-.504,.173,-.846);

void sky() {
    vec3 ray = normalize(EYEDIR);
    float azimuth = atan(ray.x,-ray.z)/(2.*PI);
    float angle = asin(clamp(ray.y,-1.,1.));
    float sun = clamp(dot(ray,sun_dir),0.,1.);
    float edge = 1.-smoothstep(-.014,.29,ray.y);
    vec2 uv = vec2(.686+azimuth,.5-max(.0,angle-.10)/PI);
    // The photographed disk sits at 4.2 degrees. Align it with the virtual key
    // light at 10 degrees while keeping the seaward horizon below the stalls.
    uv.y = .5-(angle-.10*smoothstep(-.023,.166,angle))/PI;
    vec3 base = max(vec3(.0),texture(harbour,uv).rgb);
    base = min(base,vec3(34.))*vec3(.65,.49,.38);
    base *= mix(vec3(.87,.98,1.19),vec3(1.05,.86,.78),edge);
    base += vec3(.81,.33,.116)*pow(sun,37.)*.28;
    base += vec3(1.1,.68,.31)*pow(sun,440.);
    base += vec3(9.,6.4,4.1)*smoothstep(.999935,.999976,sun);
    if (after_hours) {
        float lunar_az = atan(-.512,-(-.821))/(2.*PI);
        vec2 moon_uv = vec2(.60+azimuth-lunar_az,.5-(angle-.134)/PI);
        vec3 moon = min(vec3(45.),texture(nightfall,moon_uv).rgb);
        base = moon*vec3(.079,.116,.176);
        base += vec3(.08,.028,.014)*edge*edge;
    }
    if (raining) {
        vec3 front = texture(clouds,vec2(azimuth+.61,.5-angle/PI)).rgb;
        front *= after_hours ? vec3(.041,.057,.079) : vec3(.34,.356,.375);
        base = mix(base,front,after_hours ? .56 : .73);
    }
    vec3 quay = after_hours ? vec3(.009,.012,.022) : vec3(.086,.079,.065);
    base = mix(quay,base,smoothstep(-.155,-.012,ray.y));
    if (AT_CUBEMAP_PASS) {
        // The sun is integrated separately as a shadow-casting direct source.
        base = min(base,after_hours ? vec3(.56) : vec3(2.82));
    }
    COLOR = linear_output ? base : pow(max(vec3(.0),base),vec3(.454545));
}
