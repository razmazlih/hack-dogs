shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://world/weather/puddles.gdshaderinc"

// Segment-local grain and town-scale runoff are independent of the photographed material.
// Paint is sampled in sRGB as data, tinted, then converted once at the lighting boundary.
uniform sampler2D surface : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wear : repeat_disable, filter_linear_mipmap;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
uniform sampler2D paint : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_gl : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D microsurface : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D elevation : repeat_enable, filter_linear_mipmap;
uniform sampler2D contact : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform vec3 reference = vec3(.5);
uniform vec2 repeat_size = vec2(4.0);
uniform bool detailed = false;
uniform bool pavement = false;
uniform bool road = false;
uniform bool bark = false;
uniform bool blocks = false;
uniform bool marking = false;
uniform bool boardwalk = false;
uniform float depth = 0.0;
uniform float metres = 4.;
uniform float relief = .55;
uniform float finish = .92;
varying vec2 tile_uv;
varying vec2 material_uv;
varying vec3 point;
varying float upright;

void vertex() {
    vec3 span = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
    vec2 size = abs(NORMAL.y) > .9 ? span.xz : vec2(abs(NORMAL.x) > .9 ? span.z : span.x,span.y);
    point = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    tile_uv = UV * size / metres;
    vec3 right = normalize(mat3(MODEL_MATRIX)*TANGENT);
    vec3 down = normalize(mat3(MODEL_MATRIX)*BINORMAL);
    vec2 panel = vec2(dot(point,right),dot(point,down));
    // World projections join adjoining box faces. Cylindrical bark wraps the trunk.
    material_uv = (bark ? UV*vec2(span.x*3.14159,span.y) : panel)/repeat_size;
    // MultiMesh instances carry their dimensions in the basis. Without
    // normalizing, a 9 mm road marking tests as a vertical face.
    upright = normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
}

// Limited relief mapping in the close field. Stop marching at the first obstruction,
// then interpolate the crossing. Derivatives stay continuous across depth samples.
vec2 parallax(vec2 uv, vec3 view_ts, float weight, vec2 dx, vec2 dy) {
    vec2 step_uv = view_ts.xy / max(.28,view_ts.z) * (depth * weight) / repeat_size;
    vec2 start = uv + step_uv*.37;
    float stride = 1./10.;
    vec2 p = start;
    float h = 1. - textureGrad(elevation,p,dx,dy).r;
    float height = 0.;
    float before = h;
    for (int i=0; i<10; i++) {
        if (height>=h) break;
        before = h-height;
        p -= step_uv*stride;
        height += stride;
        h = 1.-textureGrad(elevation,p,dx,dy).r;
    }
    float back = clamp((height-h)/max(.00001,height-h+before),0.,1.);
    return p+back*step_uv*stride;
}

void fragment() {
    vec2 uv=material_uv;
    vec2 dx = dFdx(uv);
    vec2 dy = dFdy(uv);
    float d = length(VERTEX);
    vec3 ts_view = vec3(dot(TANGENT,VIEW),dot(BINORMAL,VIEW),dot(NORMAL,VIEW));
    bool ground = upright>.94 && point.y<.075 && point.y>-.12;
    if (depth>.0 && ground && d<17.) {
        uv = parallax(uv,ts_view,1.-smoothstep(5.,17.,d),dx,dy);
    }
    vec3 local = texture(surface,tile_uv).rgb;
    vec3 pigment = COLOR.rgb*local.r;
    vec2 slope = local.gb;
    float micro = finish;
    float ao = 1.0;
    if (detailed) {
        vec3 tile = textureGrad(paint,uv,dx,dy).rgb;
        vec3 n = textureGrad(normal_gl,uv,dx,dy).rgb;
        micro = mix(finish,textureGrad(microsurface,uv,dx,dy).r,.73);
        float amount = blocks && !ground ? .49 : .91;
        if (blocks) {
            ao = mix(1.,textureGrad(contact,uv,dx,dy).r,.85);
        }
        vec3 tint = mix(COLOR.rgb,vec3(dot(COLOR.rgb,vec3(.25,.63,.12))),ground ? .43 : .17);
        float aged = texture(grit,(point.xz+vec2(point.y,-point.y))*.0534).r;
        vec3 diffuse = clamp(tile/reference,vec3(.09),vec3(1.9));
        pigment = tint*(road ? .82 : (ground ? .76 : .812))*mix(vec3(1.),diffuse,amount);
        pigment *= clamp(1.+(aged-.82)*.55,.78,1.09);
        slope = mix(slope,n.xy,amount);
    }
    float rain = 0.;
    float damp = 0.;
    float pool = 0.;
    if (point.y<1.2) {
        vec2 district=(point.xz+vec2(144.,160.))/320.;
        vec3 layer=texture(wear,district).rgb;
        float fade=1.-smoothstep(.0,1.2,point.y);
        damp = fade*layer.b;
        if (water_level>0. && ground) {
            float roof = textureLod(roofs,district,0.).r;
            rain = water_level*(1.-smoothstep(.05,2.3,roof));
        }
        if ((pavement || marking) && ground) {
            vec3 grain=texture(grit,point.xz/3.71).rgb;
            float coarse=texture(grit,point.xz/24.).r;
            float drift=(coarse-.82)*2.2+(grain.r-.84)*1.27;
            vec2 block=abs(mod(point.xz+vec2(34.,33.),vec2(68.,66.))-vec2(34.,33.));
            float lane=min(block.x,block.y);
            float verge=1.-smoothstep(.0,1.18,abs(lane-5.14));
            float alley=1.-smoothstep(.51,.96,layer.r);
            float dust=smoothstep(.45,1.03,max(alley,verge)*.74+drift);
            pigment=mix(pigment,vec3(.764,.65,.50)*grain.r,dust*.48);
            float track = road || marking ? 1.-smoothstep(.16,.48,abs(abs(lane-2.43)-.794)) : 0.;
            pigment *= 1.-track*.14;
            float trough = depth>.0 ? (.61-textureGrad(elevation,uv,dx,dy).r)*.48 : .0;
            // Water collects in joints and wheel tracks before covering the crowns.
            // High road paint and the gaps between boards drain first.
            float basin = layer.b*.71+drift*.65+trough*(road ? 3.8 : 1.45);
            basin += track*.104+verge*.098;
            float fill = rain*(boardwalk ? .35 : (marking ? .41 : .51));
            pool = smoothstep(.39,.68,basin+fill)*(1.-.52*dust);
            // Water held in low spots can darken dry stone. A continuous
            // reflective film only builds up after the pores are saturated.
            pool *= smoothstep(.041,.449,rain);
            damp = clamp(.27*layer.b+.68*pool+track*.083,0.,1.);
            if (marking) {
                // Worn thermoplastic paint shows the asphalt through the edges.
                float grain_mask = texture(grit,point.xz*1.33).r;
                float border = min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y));
                float chips = smoothstep(.826,.946,grain_mask+drift*.117
                        +.046*track+.093*(1.-smoothstep(.0,.061,border)));
                pigment = mix(pigment,vec3(.292,.281,.278)*grain.r,chips*.93);
            }
            vec2 film = (grain.gb-.5)*.079;
            if (harbour_rain>0. && d<11. && rain>0. && pool>.025) {
                vec2 ripple = rain_normal(point.xz,d);
                vec3 world = (VIEW_MATRIX*vec4(ripple.x,0.,ripple.y,0.)).xyz;
                film += vec2(dot(world,TANGENT),dot(world,BINORMAL))*.057;
            }
            slope = mix(slope,vec2(.5)+film,pool*.97);
        }
        ao *= mix(1.,mix(.39,1.,layer.r),fade);
        pigment *= mix(1.,layer.g*(1.-.185*damp),fade);
    }
    // The darker substrate and the clear water have different roughness.
    // Keeping both in the opaque pass gives SSR the real depth and normal.
    pigment *= 1.-rain*(road ? .242 : .193);
    pigment = clamp(pigment*mix(.51,1.,ao),vec3(.012),vec3(.947));
    ALBEDO = OUTPUT_IS_SRGB ? pigment : pow(pigment,vec3(2.2));
    AO = ao;
    AO_LIGHT_AFFECT = .32;
    NORMAL_MAP = vec3(slope,1.);
    NORMAL_MAP_DEPTH = relief;
    SPECULAR = mix(ground ? .315 : .43,.506,max(pool,rain*.64));
    float damp_finish = mix(clamp(micro,ground ? .54 : .38,.97),.213,damp);
    ROUGHNESS = mix(mix(damp_finish,min(damp_finish,.33),rain),.091,pool);
    CLEARCOAT = max(pool*.62,rain*.294);
    CLEARCOAT_ROUGHNESS = mix(.27,.121,pool);
}
