shader_type sky;
// The sky textures and directional key share one longitude. A small drift of
// the cloud banks leaves the solar peak and its reflection fixed in place.
global uniform float harbour_time;
uniform sampler2D daylight : filter_linear_mipmap, repeat_enable;
uniform sampler2D harbour : filter_linear_mipmap, repeat_enable;
uniform sampler2D incoming : filter_linear_mipmap, repeat_enable;
uniform sampler2D nightfall : filter_linear_mipmap, repeat_enable;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform bool noon = false;
uniform bool after_hours = false;
uniform bool raining = false;
uniform bool linear_output = true;
uniform vec3 sun_dir = vec3(-.551,.166,-.818);

// Compress radiance as a whole. Clipping channels independently bleaches the
// amber edges of backlit clouds. The disk is added after the compression.
vec3 roll_off(vec3 light, float shoulder) {
    float value = max(light.r,max(light.g,light.b));
    return light * (1.+.085*value/shoulder)/(1.+value/shoulder);
}

vec3 evening_sky(float u, float elevation, float sun, float horizon, float drift) {
    float y = (asin(sun_dir.y)-elevation)/PI;
    vec2 evening = vec2(.6075+u+drift,.4473+y);
    vec2 cloud_bank = vec2(.601+u+drift*.68,min(.496,.4766+y));
    vec3 sky = texture(harbour,evening).rgb;
    vec3 bank = texture(incoming,cloud_bank).rgb;
    float fire = pow(sun,7.);
    // Clear blue reflected light overhead, a cooler bank of marine haze
    // opposite the sun and a salmon-coloured rim low on the western horizon.
    vec3 tint = mix(vec3(.26,.385,.585),vec3(.682,.381,.286),horizon);
    tint += vec3(.138,.034,-.04)*fire;
    float lining = smoothstep(.006,.131,elevation)*(1.-smoothstep(.23,.78,elevation));
    sky = mix(sky,min(bank,vec3(11.))*.88,lining*(.334+.38*float(raining)));
    vec3 light = roll_off(sky*tint,1.31+4.76*pow(sun,120.));
    light += vec3(.496,.131,.034)*pow(sun,25.);
    light += vec3(1.67,.85,.304)*pow(sun,610.);
    light += vec3(10.9,7.71,3.76)*smoothstep(.999971,.999989,sun);
    return light;
}

void sky() {
    vec3 ray = normalize(EYEDIR);
    float azimuth = atan(ray.x,-ray.z)/TAU;
    float angle = asin(clamp(ray.y,-1.,1.));
    float sun = clamp(dot(ray,sun_dir),0.,1.);
    float edge = 1.-smoothstep(-.015,.414,ray.y);
    float u = azimuth-atan(sun_dir.x,-sun_dir.z)/TAU;
    float v = .5-angle/PI;
    // The cached sky radiance is static between weather changes.
    float t = AT_CUBEMAP_PASS ? 0. : harbour_time;
    float drift = (.019*sin(t*.035)+.005*sin(t*.057))*(1.-smoothstep(.872,.994,sun));
    drift *= smoothstep(.0,.42,ray.y);
    vec3 base;
    if (noon) {
        vec3 light = texture(daylight,vec2(.595+u+drift,v)).rgb;
        base = roll_off(min(light,vec3(55.))*vec3(.722,.928,1.246),4.65+23.*pow(sun,41.));
        base += vec3(.126,.147,.175)*edge;
    } else if (after_hours) {
        vec3 moon = texture(nightfall,vec2(.60+u,v+.134/PI)).rgb;
        base = min(moon,vec3(64.))*vec3(.056,.087,.146);
        // Sodium skyglow is more conspicuous over the built-up east.
        base += vec3(.147,.049,.024)*(.41+.59*smoothstep(-.72,.95,ray.x))*edge*edge;
    } else {
        base = evening_sky(u,angle,sun,edge,drift);
    }
    if (raining) {
        vec3 front = texture(clouds,vec2(azimuth+.61+t*.00041,v)).rgb;
        front = pow(max(front,vec3(0.)),vec3(1.26));
        front *= after_hours ? vec3(.022,.036,.071) : vec3(.216,.264,.338);
        base = mix(base,front,after_hours ? .69 : .842);
    }
    vec3 quay = after_hours ? vec3(.009,.012,.022) : vec3(.094,.089,.075);
    base = mix(quay,base,smoothstep(-.099,.001,ray.y));
    if (AT_CUBEMAP_PASS) {
        // The shadow-casting directional light accounts for the solar disk.
        base = min(base,after_hours ? vec3(.418) : vec3(1.932));
    }
    COLOR = linear_output ? base : pow(max(vec3(.0),base),vec3(.454545));
}
