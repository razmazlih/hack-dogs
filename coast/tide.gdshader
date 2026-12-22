shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D surface : repeat_enable, filter_linear_mipmap;
uniform sampler2D local : repeat_enable, filter_linear_mipmap;
uniform float sea_time = 0.0;
uniform bool after_hours = false;
uniform bool noon = false;
uniform vec3 key_light = vec3(-.504,.173,-.846);
uniform bool shower = false;
uniform vec4 step_0;
uniform vec4 step_1;
uniform vec4 step_2;
uniform vec4 step_3;
uniform vec4 fire_a;
uniform vec4 fire_b;
uniform vec3 fire_color_a;
uniform vec3 fire_color_b;
varying vec3 sea;
varying float slope;

// SeaMesh keeps the moving edge under 30 cm per triangle near the player.
void vertex() {
    vec2 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
    float mask = 1.-smoothstep(68.,284.,-p.x-115.);
    float h = sin(dot(p,vec2(.615,-.19))-sea_time*1.13)*.076;
    h += sin(dot(p,vec2(.416,.253))-sea_time*.926)*.059;
    h += cos(dot(p,vec2(.353,.108))-sea_time*.799)*.034;
    // The wave steepens over the sand bar, then spreads along the bank.
    float bank=1.-smoothstep(1.,9.,-p.x-115.);
    float crest=sin(p.x*1.138+p.y*.061+.53*sin(p.y*.557)-sea_time*1.48);
    slope = mix(h*mask,.69*h+.049*crest,bank);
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

// An impulse generates a fast ring and a smaller trailing rim. Store
// gradients in xy so the feet displace highlights, not just the base colour.
vec3 wavelet(vec4 contact) {
    float age=sea_time-contact.z;
    if (contact.w<=0. || age<0. || age>1.32) return vec3(0.);
    vec2 ray=sea.xz-contact.xy;
    float r=max(.001,length(ray));
    float u=r-.043-age*.883;
    float strength=contact.w*(1.-smoothstep(.06,1.29,age));
    float edge=1.-smoothstep(.0,.087,abs(u));
    float tail=1.-smoothstep(.0,.058,abs(u+.126));
    return vec3(ray/r*(edge*.244-tail*.118),edge+.37*tail)*strength;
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
    float near_shore = -sea.x-115.;
    vec3 step_rings=vec3(0.);
    if (near_shore<2.1 && d<26.) {
        step_rings=wavelet(step_0)+wavelet(step_1)+wavelet(step_2)+wavelet(step_3);
        n+=step_rings.xy;
    }
    vec3 v = normalize(vec3(n.x,1.,n.y));
    NORMAL = normalize((VIEW_MATRIX * vec4(v,0.)).xyz);
    float depth = smoothstep(.0,27.,near_shore);
    float curl = texture(surface,uv*.087+vec2(-t*2.,t)).r;
    float foam=0.;
    float edge=0.;
    if (near_shore<11.) {
        // Same sand height as BeachProps._shore. Swash stays attached to
        // sloping sand when the swell runs up the beach and drains back.
        float run=(sea.y+.40437-(sea.x+112.)*.079165)*12.632;
        edge=1.-smoothstep(.03,.84,run);
        vec2 flow=vec2(-sea_time*.086,sea_time*.016);
        float fizz=texture(surface,uv*.538+flow+curl*.086).r;
        float wash=texture(surface,uv*vec2(.148,.088)+flow*.58).r;
        float pore=smoothstep(.384,.707,fizz*.58+wash*.5+(flecks.r-.73)*.48);
        float front=1.-smoothstep(.026,.298+wash*.24,run+fizz*.128);
        float lace=(1.-smoothstep(.1,1.78,run+wash-.46))*pore;
        float breaker=near_shore+.731*sin(uv.y*.363+sea_time*.438)+wash*1.19+slope*5.86;
        float curl_line=1.-smoothstep(.0,.64,abs(breaker-3.27));
        float ripple=1.-smoothstep(.0,.343,abs(breaker-6.6+fizz*.53));
        foam=front*.83+lace*.86+curl_line*(.137+.93*pore)+ripple*pore*.43;
        foam+=step_rings.z*(.62+pore*.28);
    }
    float angle = clamp(dot(NORMAL,VIEW),0.,1.);
    float fresnel = pow(1.-angle,4.);
    vec3 water = mix(vec3(.031,.223,.208),vec3(.012,.068,.106),depth);
    water *= (.72+curl*.38+.37*slope)*(1.-.49*fresnel);
    vec3 to_light=key_light;
    if (noon) water*=vec3(.68,1.03,1.18);
    water=mix(water,vec3(.363,.325,.211),edge*.77);
    vec3 reflected = reflect(-VIEW,NORMAL);
    float sun = clamp(dot(reflected,(VIEW_MATRIX*vec4(to_light,0.)).xyz),0.,1.);
    float glint = (.16*pow(sun,43.)+.31*pow(sun,262.)+2.63*pow(sun,1734.))*(shower?.17:1.);
    vec3 foam_color=vec3(.69,.795,.817)*(.38+.57*flecks.r);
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
