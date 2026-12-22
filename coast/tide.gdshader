shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D surface : repeat_enable, filter_linear_mipmap;
uniform sampler2D local : repeat_enable, filter_linear_mipmap;
uniform float sea_time = 0.0;
uniform bool after_hours = false;
uniform bool noon = false;
uniform vec3 key_light = vec3(-.504,.173,-.846);
uniform bool shower = false;
uniform vec4 fire_a;
uniform vec4 fire_b;
uniform vec3 fire_color_a;
uniform vec3 fire_color_b;
varying vec3 sea;
varying float slope;

// Compression near the beach keeps the shore undulating at metre scale while
// the far plane continues beneath the hills, even when viewed from a drone.
void vertex() {
    float x = clamp((710.-VERTEX.x)/1420.,0.,1.);
    VERTEX.x = 710.-1420.*x*x;
    float z = VERTEX.z/1090.;
    VERTEX.z = z*(287.+803.*z*z*z*z);
    vec2 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
    float mask = 1.-smoothstep(68.,284.,-p.x-115.);
    float h = sin(dot(p,vec2(.615,-.19))-sea_time*1.13)*.076;
    h += sin(dot(p,vec2(.416,.253))-sea_time*.926)*.059;
    h += cos(dot(p,vec2(.353,.108))-sea_time*.799)*.034;
    slope = h*mask;
    VERTEX.y += slope;
    sea = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

// The height map is monochrome. Taking its derivatives in both directions
// avoids coupling all ripples to one diagonal, particularly at grazing angles.
vec2 disturbance(vec2 p, float level) {
    vec2 step_uv = vec2(.0026*exp2(level),0.);
    float h0 = textureLod(surface,p,level).r;
    return (vec2(textureLod(surface,p+step_uv,level).r,
                 textureLod(surface,p+step_uv.yx,level).r) - h0);
}

// Broaden the broken vertical reflection in choppy water. Each glint
// follows both the actual offshore point and the current viewing direction.
vec3 display_glint(vec4 light, vec3 tint, vec3 surface_ray, float crest) {
    vec3 target=light.xyz-sea;
    float dist=length(target);
    vec3 ideal=normalize(target);
    float width=1.-clamp(dot(normalize(surface_ray.xz),normalize(target.xz)),0.,1.);
    float strip=exp(-107.*width);
    float spread=clamp(dot(surface_ray,ideal),0.,1.);
    float flicker=.087+.63*smoothstep(.34,.82,crest)+1.65*pow(spread,32.);
    float attenuation=(1.-smoothstep(12.,254.,dist))*smoothstep(-.3,.083,surface_ray.y);
    return tint*light.w*strip*flicker*attenuation;
}

void fragment() {
    vec2 uv = sea.xz;
    float d = length(VERTEX);
    float t = sea_time*.011;
    float lod = clamp(log2(.044*d),0.,5.);
    vec2 along = vec2(.129,.039);
    vec2 across = vec2(.047,.086);
    vec2 a = disturbance(uv*along+vec2(-2.17*t,t),lod);
    vec2 b = disturbance(uv.yx*across+vec2(t,-2.42*t),max(0.,lod-.55)).yx;
    vec2 c = disturbance(uv*vec2(.029,.011)+vec2(-1.21*t,.324*t),max(0.,lod-1.91));
    vec3 flecks = texture(local,uv*vec2(.346,.116)+vec2(t*.84,-t*.43)).rgb;
    vec2 n = a*vec2(.632,.376) + b*vec2(.588,.391) + c*vec2(.885,.612);
    n += (flecks.gb-.5)*vec2(.43,.226);
    n *= mix(.86,.19,smoothstep(19.,156.,d));
    n.x += .05*cos(dot(uv,vec2(.615,-.19))-sea_time*1.13);
    n.y -= .033*cos(dot(uv,vec2(.416,.253))-sea_time*.926);
    vec3 v = normalize(vec3(n.x,1.,n.y));
    NORMAL = normalize((VIEW_MATRIX * vec4(v,0.)).xyz);
    float near_shore = -sea.x-115.;
    float depth = smoothstep(.0,27.,near_shore);
    float curl = texture(surface,uv*.087+vec2(-t*2.,t)).r;
    float line = near_shore+1.05*sin(uv.y*.347+sea_time*1.02)+curl*.94+slope*5.9;
    float foam = (1.-smoothstep(.14,2.57,line))*smoothstep(.16,.74,curl+flecks.g*.227);
    foam += .74*(1.-smoothstep(.01,.34,abs(line-2.82)))*smoothstep(.35,.55,curl);
    float angle = clamp(dot(NORMAL,VIEW),0.,1.);
    float fresnel = pow(1.-angle,4.);
    vec3 water = mix(vec3(.031,.223,.208),vec3(.012,.068,.106),depth);
    water *= (.72+curl*.38+.37*slope)*(1.-.49*fresnel);
    vec3 to_light=key_light;
    if (noon) water*=vec3(.87,1.22,1.33);
    vec3 reflected = reflect(-VIEW,NORMAL);
    float sun = clamp(dot(reflected,(VIEW_MATRIX*vec4(to_light,0.)).xyz),0.,1.);
    float glint = (.16*pow(sun,43.)+.31*pow(sun,262.)+2.63*pow(sun,1734.))*(shower?.17:1.);
    vec3 foam_color=vec3(.718,.821,.848)*(.55+.42*flecks.r);
    vec3 pigment=mix(water,foam_color,clamp(foam,0.,1.)*.83);
    ALBEDO = OUTPUT_IS_SRGB ? pow(pigment,vec3(.4545)) : pigment;
    ROUGHNESS = clamp(.164+lod*.025+.063*curl+foam*.51,.11,.68);
    SPECULAR = .756;
    METALLIC = .24;
    EMISSION = after_hours ? vec3(.137,.288,.519)*glint + vec3(.009,.027,.048)*fresnel :
        vec3(1.,.514,.189)*glint + vec3(.126,.138,.159)*fresnel;
    if (noon) EMISSION=vec3(1.,.904,.77)*glint+vec3(.127,.169,.211)*fresnel;
    if (fire_a.w>.001) {
        vec3 world_ray=mat3(INV_VIEW_MATRIX)*reflected;
        vec3 glow=display_glint(fire_a,fire_color_a,world_ray,flecks.g);
        if (fire_b.w>.001) glow+=display_glint(fire_b,fire_color_b,world_ray,flecks.g);
        EMISSION+=glow;
    }
}
