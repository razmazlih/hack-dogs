shader_type sky;
// Radiance at three times of day and under rain. The sun in Evening Road is
// ten degrees above the horizon. Align its longitude to the direct key.
uniform sampler2D daylight : filter_linear_mipmap, repeat_enable;
uniform bool noon = false;
uniform sampler2D harbour : filter_linear_mipmap, repeat_enable;
uniform sampler2D incoming : filter_linear_mipmap, repeat_enable;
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
    float edge = 1.-smoothstep(-.014,.37,ray.y);
    float longitude = azimuth - atan(sun_dir.x,-sun_dir.z)/(2.*PI);
    vec2 uv = vec2(.596+longitude,.5-angle/PI);
    vec3 base = min(vec3(36.),texture(harbour,uv).rgb)*vec3(.569,.43,.352);
    base *= mix(vec3(.96,1.09,1.31),vec3(1.21,.844,.709),edge);
    float lum = max(base.r,max(base.g,base.b));
    float ceiling = 1.66 + 7.2*pow(sun,163.);
    base *= (1.+lum/(ceiling*7.))/(1.+lum/ceiling);
    base += vec3(1.,.366,.063)*pow(sun,35.)*.34;
    base += vec3(1.4,.77,.35)*pow(sun,490.);
    base += vec3(9.,6.4,4.1)*smoothstep(.99996,.999984,sun);
    if (noon) {
        // Panorama peak at u=.595 and 48 degrees elevation. Match the
        // physical sun and the direction sampled by water highlights.
        vec3 radiance=texture(daylight,vec2(.595+longitude,.5-angle/PI)).rgb;
        base=min(radiance,vec3(22.))*vec3(1.23,1.35,1.52);
        base+=vec3(.15,.17,.21)*edge;
    } else if (after_hours) {
        float lunar_az = atan(-.512,.821)/(2.*PI);
        vec2 moon_uv = vec2(.60+azimuth-lunar_az,.5-(angle-.134)/PI);
        vec3 moon = min(vec3(45.),texture(nightfall,moon_uv).rgb);
        base = moon*vec3(.079,.116,.176);
        base += vec3(.08,.028,.014)*edge*edge;
    }
    if (raining) {
        if (!after_hours && !noon) {
            // Clouds rolling in from the bay.
            vec3 low=texture(incoming,vec2(.601+longitude,.5-angle/PI)).rgb;
            base = min(low,vec3(4.3))*vec3(.64,.53,.49);
        }
        vec3 front = texture(clouds,vec2(azimuth+.61,.5-angle/PI)).rgb;
        front *= after_hours ? vec3(.041,.057,.079) : vec3(.34,.356,.375);
        base = mix(base,front,after_hours ? .56 : .73);
    }
    vec3 quay = after_hours ? vec3(.009,.012,.022) : vec3(.086,.079,.065);
    base = mix(quay,base,smoothstep(-.099,.001,ray.y));
    if (AT_CUBEMAP_PASS) {
        // Don't double-count the shadow-casting directional light.
        base = min(base,after_hours ? vec3(.56) : vec3(2.82));
    }
    COLOR = linear_output ? base : pow(max(vec3(.0),base),vec3(.454545));
}
