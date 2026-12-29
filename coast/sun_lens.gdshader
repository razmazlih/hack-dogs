shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 sun_dir;
uniform bool high_sun;
varying vec2 lens;
varying flat int element;
varying flat vec2 disc;
varying flat vec2 aperture;
varying flat float exposure;

// First a veil at the source, then weak internal reflections on the axis.
const float CENTRES[5] = {1.,.628,-.283,-.561,-1.134};
const float RADII[5] = {.244,.027,.055,.014,.115};

void vertex() {
    element = int(VERTEX.z+.5);
    vec4 clip = PROJECTION_MATRIX*VIEW_MATRIX*vec4(sun_dir,0.);
    vec2 centre = clip.xy/max(clip.w,.001);
    vec2 scale = vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.);
    float lens_zoom = clamp(abs(PROJECTION_MATRIX[1][1])*.539,.72,1.77);
    float edge = max(abs(centre.x),abs(centre.y));
    exposure = (1.-smoothstep(.871,1.,edge))*(high_sun ? .56 : 1.);
    aperture = scale*.00368*lens_zoom;
    disc = centre*.5+.5;
    lens = VERTEX.xy;
    vec2 offset = centre*CENTRES[element];
    vec2 corner = lens*scale*RADII[element]*2.*sqrt(lens_zoom);
    POSITION = clip.w>.01 && edge<1. ? vec4(offset+corner,1.,1.) : vec4(2.,2.,1.,1.);
}

// Reverse-Z sky has clear depth. Several samples across the solar disc
// soften the transition when fronds, cables or a roof cut across the sun.
float visible_at(vec2 direction) {
    return 1.-step(.00000001,textureLod(scene_depth,disc+aperture*direction,0.).r);
}

void fragment() {
    float radius = length(lens);
    if (radius>1.) discard;
    float light = visible_at(vec2(0.))*.2;
    light += .1*(visible_at(vec2(1.,0.))+visible_at(vec2(-1.,0.))+
        visible_at(vec2(0.,1.))+visible_at(vec2(0.,-1.))+
        visible_at(vec2(.61,.61))+visible_at(vec2(-.61,.61))+
        visible_at(vec2(-.61,-.61))+visible_at(vec2(.61,-.61)));
    vec3 tint = high_sun ? vec3(1.,.901,.71) : vec3(1.,.484,.179);
    vec3 radiance;
    if (element==0) {
        float angle = atan(lens.y,lens.x+.00001);
        float petals = pow(abs(cos(4.*angle+.392)),58.);
        float veil = .169*exp(-6.47*radius)+.984*exp(-22.*radius);
        float diffraction = petals*exp(-10.8*radius)*.604;
        radiance = tint*(diffraction+veil);
    } else {
        float a = atan(lens.y,lens.x+.00001);
        float stop = radius*cos(mod(a+PI/8.,PI/4.)-PI/8.);
        float rim = smoothstep(.73,.907,stop)*(1.-smoothstep(.894,.965,stop));
        float bed = 1.-smoothstep(.63,.937,stop);
        if (element==1) radiance = vec3(.062,.027,.008)*(rim+.47*bed);
        else if (element==2) radiance = vec3(.009,.023,.02)*(rim+.66*bed);
        else if (element==3) radiance = vec3(.031,.082,.073)*bed;
        else radiance = vec3(.018,.006,.001)*(rim+.24*bed);
    }
    ALBEDO = radiance;
    ALPHA = light*exposure;
}
