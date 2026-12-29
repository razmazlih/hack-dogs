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
#include "res://world/reflection.gdshaderinc"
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
    float lamp = fract(seed*51.126+style*.73);
    float curtains = fract(seed*17.713+style*.21);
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
        float variant=street ? style-12. : (lamp>.53 ? 4. : 5.);
        // Different homes can face the sofa, the bookcase or the side table.
        float rotation = street ? (seed-.5)*.21 : floor(curtains*4.)*.25 + (seed-.5)*.18;
        vec3 color=photo(variant,normalize(from_centre),rotation);
        float falloff=street ? .74 : .35;
        room=color/(vec3(1.)+color*.56);
        float shade=mix(.72,1.,smoothstep(.03,.36,1.-side*2.));
        vec3 bulb = mix(vec3(1.,.72,.452),vec3(.775,.882,1.),smoothstep(.45,.95,lamp));
        room*=shade*falloff*mix(.68,1.16,seed)*bulb;
        if (!street) {
            // A second intersection puts the curtains behind the bars.
            vec2 cloth=origin.xy+ray.xy*.115/ray.z;
            float hem=abs(cloth.x/pane.x+(.5-lamp)*.14);
            float drop=cloth.y/pane.y;
            float edge_start=.14+.42*curtains-.023*cos(drop*6.+.7);
            float across=smoothstep(edge_start-.009,edge_start+.009,hem);
            float fold=.69+.22*sin(cloth.x*44.+drop*.8)+.09*sin(cloth.x*91.+lamp);
            if (curtains<.27) {
                across=step(-.16+curtains*1.5,drop);
                fold=.59+.4*smoothstep(.12,.45,fract(cloth.y*19.));
            }
            vec3 textile=mix(vec3(.19,.113,.072),vec3(.27,.26,.239),curtains)*bulb;
            room=mix(room,textile * fold * shade,.82*across);
        }
        if (night) room*=street ? 2.38 : (fract(lamp*12.41)>.42 ? 1.83 : .081);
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
    float water=0.;
    if (d<93. && edge<.99 && glass>.25) {
        mat3 inv=mat3(INV_VIEW_MATRIX);
        vec3 outward=inv*NORMAL;
        if (harbour_rain>.5 && d<16.) {
            vec3 beads_on_glass=wet_pane(at,outward,d);
            vec3 up=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
            NORMAL=normalize(NORMAL+cross(up,NORMAL)*beads_on_glass.x+up*beads_on_glass.y);
            water=beads_on_glass.z;
            glow*=1.-.15*water;
        }
        vec3 reflected=street_reflection(at,outward,inv*reflect(-VIEW,NORMAL),1.05+grit*.88-.52*water);
        float reflected_fraction=(street ? .114 : .204)+fresnel*.44+.21*water;
        glow+=reflected * reflected_fraction * glass * (1.-smoothstep(60.,93.,d));
    }
    ALBEDO=mix(color,vec3(.036,.042,.045),edge);
    ROUGHNESS=mix(mix(mix(.56,.234-.109*smudge,glass),.49,edge),.064,water);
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
