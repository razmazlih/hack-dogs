shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D surface : repeat_enable, filter_linear_mipmap;
uniform bool after_hours = false;
varying vec3 sea;
varying float slope;

float wave(vec2 p) {
    return sin(p.x*1.2+p.y*.26+TIME*1.03)*.066+
           sin(p.x*.47-p.y*.71+TIME*.718)*.092+
           cos(p.x*1.69+p.y*.19+TIME*1.5)*.035;
}

void vertex() {
    vec2 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
    float d = clamp(1.-(-p.x-116.)/350.,0.,1.);
    float h = wave(p);
    VERTEX.y += h*d;
    slope = h;
    sea = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
    vec2 uv = sea.xz;
    float t = TIME*.014;
    vec2 a = texture(surface,uv * vec2(.19,.057)+vec2(t*1.4,t*.7)).rg;
    vec2 b = texture(surface,uv * vec2(.095,.017)-vec2(t,-t*1.66)).gr;
    vec2 c = texture(surface,uv.yx * vec2(.025,.09)+vec2(-t*.4,t*.2)).rg;
    vec2 n = ((a-.5)+(b-.5)*1.2+(c-.5)*.67) * vec2(.56,.385);
    vec3 v = normalize(vec3(n.x+slope*.327,1.,n.y));
    NORMAL = normalize((VIEW_MATRIX * vec4(v,0.)).xyz);
    float depth = smoothstep(-121.,-150.,sea.x);
    float foam = 1.-smoothstep(.4,3.,-sea.x-116.+slope*7.+(b.r-.5)*1.8);
    vec3 sea_color = mix(vec3(.046,.349,.327),vec3(.017,.117,.162),depth);
    float fresnel = pow(1. - max(dot(NORMAL,VIEW),0.),4.);
    float glitter = pow(max(0.,dot(reflect(-VIEW,NORMAL), (VIEW_MATRIX*vec4(-.504,.173,-.846,0.)).xyz)), 108.);
    ALBEDO = mix(sea_color,vec3(.74,.816,.77),foam * smoothstep(.26,.71,a.r+b.r*.275));
    ROUGHNESS = .139 + a.r*.1 + foam*.45;
    SPECULAR = .79;
    METALLIC = .247;
    EMISSION = after_hours ? vec3(.134,.312,.593)*glitter + vec3(.012,.029,.058)*fresnel :
        vec3(1.,.447,.149)*glitter*1.33 + vec3(.085,.087,.117)*fresnel;
}
