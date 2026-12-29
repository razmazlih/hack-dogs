shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D surface : repeat_enable, filter_linear_mipmap;
uniform sampler2D sand_bed : repeat_enable, filter_linear_mipmap;
uniform sampler2D local : repeat_enable, filter_linear_mipmap;
#include "res://coast/swell.gdshaderinc"
#include "res://coast/swash.gdshaderinc"
#include "res://coast/moorings.gdshaderinc"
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
varying vec3 wave;
varying float sheen;

// SeaMesh keeps the moving edge under 30 cm per triangle near the player.
void vertex() {
    vec2 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
    float bank = 1.-smoothstep(1.7,10.4,-p.x-115.);
    closest_rig = closest_berth(p);
    wave = offshore_swell(p,harbour_time);
    if (bank>0.) {
        wave = mix(wave,shore_swell(p,harbour_time,harbour_rain),bank);
    }
    VERTEX.y += wave.x;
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
    float age=harbour_time-contact.z;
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
    float t = harbour_time*.011;
    float lod = clamp(log2(.044*d),0.,5.);
    vec2 along = vec2(.129,.039);
    vec2 across = vec2(.047,.086);
    vec2 a = disturbance(uv*along+vec2(-2.17*t,t),lod);
    vec2 b = disturbance(uv.yx*across+vec2(t,-2.42*t),max(0.,lod-.55)).yx;
    vec2 c = disturbance(uv*vec2(.029,.011)+vec2(-1.21*t,.324*t),max(0.,lod-1.91));
    vec3 flecks = texture(local,uv*vec2(.346,.116)+vec2(t*.84,-t*.43)).rgb;
    vec2 n = a*vec2(.632,.376) + b*vec2(.588,.391) + c*vec2(.885,.612);
    n += (flecks.gb-.5)*vec2(.43,.226);
    n *= mix(.86,.29,smoothstep(19.,156.,d))*(1.+.36*harbour_rain);
    n -= wave.yz;
    // The fine wind-driven chop remains visible beyond the first mesh LOD.
    float chop = dot(uv,vec2(1.72,-.52))-harbour_time*3.5;
    float ripple = dot(uv,vec2(2.1,.87))-harbour_time*3.92;
    n += (vec2(.036,-.011)*cos(chop)+vec2(.024,.01)*sin(ripple))*(1.-smoothstep(29.,173.,d));
    float near_shore = -sea.x-115.;
    vec3 step_rings=vec3(0.);
    if (near_shore<2.1 && d<26.) {
        step_rings=wavelet(step_0)+wavelet(step_1)+wavelet(step_2)+wavelet(step_3);
        n+=step_rings.xy;
    }
    float depth = smoothstep(.32,32.,near_shore);
    float curl = texture(surface,uv*.067+vec2(-t*2.,t)).r;
    float foam=0.;
    float edge=0.;
    float caustic=0.;
    vec3 under = vec3(.281,.193,.124);
    if (near_shore<11.) {
        float run = (sea.y-sand_height(sea.x))*12.632;
        edge = 1.-smoothstep(.03,1.77,run);
        float phase = breaker_phase(uv,harbour_time);
        // Patches advect with the shoaling crest, then trail back into the
        // next trough. Fine bubbles puncture the rims as the wave collapses.
        vec2 flow = vec2(-harbour_time*.38,harbour_time*.029);
        vec2 lace_uv = uv*vec2(.63,.58)+flow+curl*.097;
        float fizz = texture(surface,lace_uv).r;
        float wash = texture(surface,uv*vec2(.178,.123)+flow*.51).r;
        float foam_noise = fizz*.48+wash*.483+flecks.r*.286;
        float pore = smoothstep(.585,.777,foam_noise);
        float front = 1.-smoothstep(.026,.173+wash*.22,run+fizz*.083);
        float lace = (1.-smoothstep(.1,1.51,run+wash-.46))*pore;
        float surf = smoothstep(.1,2.6,near_shore)*(1.-smoothstep(4.7,10.,near_shore));
        float breaking = sin(phase+.213+(wash-.52)*1.48+(fizz-.5)*.611);
        float cap = smoothstep(.61,.981,breaking);
        float curls = smoothstep(.064,.89,sin(phase-.23)+.31*(fizz-.5));
        foam = front*.78+lace*.9+surf*(cap*(.128+.778*pore)+curls*pore*.49);
        // Feather small fingers of foam over the last few centimetres
        // instead of painting a uniformly white border along the beach.
        foam *= smoothstep(-.022,.348,run+.283*(wash-.5)+.398*(fizz-.45));
        foam += step_rings.z*(.62+pore*.28);
        vec2 bed = (uv-sand_drift(uv)+n*(.079+.167*(1.-edge)))/3.81;
        vec3 silt = texture(sand_bed,bed).rgb/vec3(.425,.378,.302);
        under *= mix(vec3(1.),silt,.718);
        // Fine crests and sunlight visible on a sandy bottom in knee-deep water.
        float ca = texture(surface,uv*.153+n*.39+vec2(.71*t,-1.09*t)).r;
        caustic = (1.-smoothstep(2.3,8.,near_shore))*(1.-smoothstep(.008,.102,abs(ca-fizz)));
    }
    if (closest_rig==7 && ferry_sailing) {
        float prop_noise = texture(surface,uv*.238+vec2(t*4.1,t*1.319)).r;
        foam += crossing_wake(uv,harbour_time,prop_noise)*.838;
    }
    float coverage = clamp(foam,0.,1.);
    n = mix(n,(flecks.gb-.5)*.51,coverage*.48);
    NORMAL = normalize(mat3(VIEW_MATRIX)*vec3(n.x,1.,n.y));
    float angle = clamp(dot(NORMAL,VIEW),0.,1.);
    float fresnel = pow(1.-angle,4.);
    vec3 water = mix(vec3(.029,.275,.254),vec3(.003,.051,.102),depth);
    water *= (.64+curl*.51+.68*wave.x)*(1.-.33*fresnel);
    if (noon) water*=vec3(.66,.98,1.086);
    water=mix(water,under,edge*.94);
    water *= 1.+caustic*(shower ? .04 : .324);
    // A thin layer at the lip transmits more of the blue-green light.
    float back = clamp(dot(normalize(-VERTEX),-(mat3(VIEW_MATRIX)*key_light)),0.,1.);
    float scatter = smoothstep(.023,.156,wave.x)*(.47+back);
    vec3 foam_color = vec3(.681,.791,.813)*(.42+.62*flecks.r);
    vec3 pigment = mix(water,foam_color,coverage*.903);
    ALBEDO = OUTPUT_IS_SRGB ? pow(pigment,vec3(.4545)) : pigment;
    ROUGHNESS = clamp(.194+lod*.019+.055*curl+coverage*.42,.136,.68);
    SPECULAR = .317;
    METALLIC = .0;
    sheen = (1.-coverage*.884)*(shower ? .46 : 1.);
    vec3 body = vec3(.006,.061,.081)+vec3(.012,.123,.096)*scatter;
    EMISSION = body*(after_hours ? .074 : (noon ? .628 : .291))*(1.-coverage);
    if (closest_rig>=0) {
        vec3 surface_normal=normalize(vec3(n.x*.69,1.,n.y*.69));
        vec3 ray = reflect(mat3(INV_VIEW_MATRIX)*(-VIEW),surface_normal);
        vec3 rig = rig_at_waterline(sea,ray,(curl-.52)*2.+(flecks.r-.79));
        float shadow = max(rig.x*.81,rig.y*.604);
        AO = 1.-shadow;
        AO_LIGHT_AFFECT = .921;
        ALBEDO *= 1.-shadow*.64;
        sheen *= 1.-shadow;
        vec3 sail = after_hours ? vec3(.018,.016,.009) : vec3(.294,.246,.172);
        if (closest_rig>=6 && after_hours) sail = vec3(.524,.211,.068);
        EMISSION = EMISSION*(1.-shadow)+sail*rig.z;
    }
    if (fire_a.w>.001) {
        vec3 world_ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
        vec3 glow=display_glint(fire_a,fire_color_a,world_ray,flecks.g);
        if (fire_b.w>.001) glow+=display_glint(fire_b,fire_color_b,world_ray,flecks.g);
        EMISSION+=glow;
    }
}

// Integrate the disk into a narrow glitter path with softer shoulders. Both
// are shadowed by the actual ships and quay, unlike an additive sun decal.
void light() {
    float nl = max(dot(NORMAL,LIGHT),0.);
    DIFFUSE_LIGHT += LIGHT_COLOR*ATTENUATION*nl/PI;
    float spec = clamp(dot(reflect(-VIEW,NORMAL),LIGHT),0.,1.);
    float core = pow(spec,1763.);
    float skirt = pow(spec,153.);
    float weight = LIGHT_IS_DIRECTIONAL ? 1. : .29;
    SPECULAR_LIGHT += LIGHT_COLOR*ATTENUATION*(core*1.51+skirt*.088)*sheen*weight*smoothstep(-.02,.086,nl);
}
