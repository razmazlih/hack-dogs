shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Trace the camera ray from a pane to the back, floor, ceiling or a side wall.
// The lookup then uses the intersection relative to the room's optical centre.
// The glass, curtains and window bars stay still when walking past a shop.
uniform sampler2D cafe : repeat_enable, filter_linear_mipmap;
uniform sampler2D decor : repeat_enable, filter_linear_mipmap;
uniform sampler2D gear : repeat_enable, filter_linear_mipmap;
uniform sampler2D studio : repeat_enable, filter_linear_mipmap;
uniform sampler2D suite : repeat_enable, filter_linear_mipmap;
uniform sampler2D lounge : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D facades : source_color, repeat_disable, filter_linear_mipmap;
uniform bool powered = true;
uniform bool night = false;
varying flat float style;
varying flat float seed;
varying flat vec2 pane;
varying vec3 at;

void vertex() {
    style = floor(INSTANCE_CUSTOM.x+.01);
    pane = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
    at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec3 tile = MODEL_MATRIX[3].xyz;
    seed = fract(sin(dot(floor(tile*4.),vec3(24.726,71.37,.493)))*154.037);
}

vec3 photo(float index, vec3 ray, float turn) {
    float az = atan(ray.x,ray.z)/(2.*PI);
    vec2 uv = vec2(az+turn,.5-asin(clamp(ray.y,-1.,1.))/PI);
    if (index<.5) return texture(gear,uv+vec2(.713,0.)).rgb*1.13;
    if (index<1.5) return texture(cafe,uv+vec2(.314,0.)).rgb*.58;
    if (index<2.5) return texture(studio,uv+vec2(.129,0.)).rgb*1.05;
    if (index<3.5) return texture(decor,uv+vec2(.745,0.)).rgb*.65;
    if (index<4.5) return texture(suite,uv+vec2(.29,0.)).rgb*.66;
    return texture(lounge,uv+vec2(.72,0.)).rgb*.71;
}

void fragment() {
    float d=length(VERTEX);
    bool street=style>11.5;
    bool open=street || style==2. || style==6. || style==10. || seed>.58;
    float glass=1.;
    float side=abs(UV.x-.5);
    float grit=texture(grain,at.xy*.371+at.z*.084).r;
    float strip=step(.488,side)+step(.485,abs(UV.y-.5));
    float bar=street ? abs(side-.196) : abs(side-.21);
    if (!street) {
        strip+=step(bar,.009)+step(abs(UV.y-.188),.008);
    }
    vec3 room=vec3(0.);
    if (open && d<110.) {
        float depth=street ? 4.2 : 3.5;
        vec2 span = pane*.5+vec2(street ? .28 : .58,street ? .17 : .38);
        vec3 origin=vec3(pane.x*(UV.x-.5),pane.y*(.5-UV.y),.0);
        vec3 ray=vec3(-dot(VIEW,TANGENT),-dot(VIEW,cross(NORMAL,TANGENT)),max(.018,dot(NORMAL,VIEW)));
        vec2 dist=(span-origin.xy*sign(ray.xy))/max(abs(ray.xy),vec2(.0001));
        float z=min(min(dist.x,dist.y),depth/ray.z);
        vec3 target=origin+ray*z;
        vec3 from_centre=target-vec3(0.,.04,depth*.19);
        float variant=street ? style-12. : (seed>.43 ? 4. : 5.);
        vec3 color=photo(variant,normalize(from_centre),(seed-.5)*.145);
        float falloff=street ? .74 : .35;
        room=color/(vec3(1.)+color*.56);
        float shade=mix(.72,1.,smoothstep(.03,.36,1.-side*2.));
        room*=shade*falloff*mix(.68,1.16,seed)*vec3(1.,.816,.597);
        if (night) room*=street ? 2.43 : 1.68;
        if (!powered) room*=night ? .013 : .151;
    }
    if (!open || d>89.) {
        vec2 tile=vec2(mod(style,4.),floor(style/4.));
        vec3 far_wall=texture(facades,(tile+UV*.983+.0085)*.25).rgb;
        far_wall*=powered ? vec3(.65,.56,.49) : vec3(.055);
        room=mix(room,far_wall,open ? smoothstep(89.,110.,d) : 1.);
        if (!open && (style==3. || (style==0. && UV.y<.62) || (style==5. && UV.y<.3))) {
            glass=.06;
        }
    }
    float fresnel=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),4.);
    vec3 color=mix(vec3(.118,.11,.092),vec3(.018,.032,.043),glass);
    float smudge=smoothstep(.62,.93,grit);
    float reflectance=(.24+.46*fresnel)*glass;
    float edge=min(1.,strip);
    vec3 glow=room*(1.-.88*fresnel)*mix(.88,1.,smudge)*(1.-edge);
    ALBEDO=mix(color,vec3(.036,.042,.045),edge);
    ROUGHNESS=mix(mix(.56,.234-.109*smudge,glass),.49,edge);
    SPECULAR=mix(.47,.79,glass);
    METALLIC=mix(reflectance,.54,edge);
    CLEARCOAT=.56*glass;
    CLEARCOAT_ROUGHNESS=.12;
    EMISSION=glow;
    if (OUTPUT_IS_SRGB) {
        ALBEDO=pow(ALBEDO,vec3(.4545));
        EMISSION=pow(EMISSION,vec3(.4545));
    }
}
