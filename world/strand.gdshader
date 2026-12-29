shader_type spatial;
#include "res://coast/swash.gdshaderinc"
global uniform float harbour_rain;

// Raw sRGB pigment, OpenGL normals and packed AO / roughness / metal maps.
uniform sampler2D dry_colour : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dry_normal : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dry_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tide_colour : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tide_normal : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tide_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 point;

void vertex() {
    point = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
    vec2 p = point.xz;
    vec3 fine = texture(grain,p*.539).rgb;
    vec3 ripples = texture(grain,mat2(vec2(.87,.49),vec2(-.49,.87))*p*.137).rgb;
    float broad = texture(grain,p*.0427).r;
    float drift = .158*sin(p.y*1.05)+.201*sin(p.y*2.06+.69)+.08*sin(p.y*4.13);
    float bank = p.x+drift+.875*(ripples.r-.82)+1.24*(broad-.82);
    float damp = 1.-smoothstep(-114.46,-112.88,bank);
    float fresh = 0.;
    if (p.x< -112.5) {
        // Water that just receded leaves a wider sheen over the dark sand.
        float now = shore_swell(p,harbour_time,harbour_rain).x;
        float before = shore_swell(p,harbour_time-.872,harbour_rain).x;
        float film = -.62+max(now,before-.017)-sand_height(p.x);
        fresh = smoothstep(-.039,.002,film+.024*(fine.r-.82));
    }
    vec2 drift_uv = vec2(.34*sin(p.y*.27)+.12*sin(p.x*1.07),.19*sin(p.x*.54));
    vec2 dry_uv = (p+drift_uv)/2.42;
    vec2 wet_uv = (p-drift_uv)/3.81;
    // Small colour variations make it possible to distinguish different
    // mineral and shell grains under the warm light.
    vec3 shell = texture(dry_colour,dry_uv).rgb/vec3(.507,.447,.357);
    vec3 silt = texture(tide_colour,wet_uv).rgb/vec3(.425,.378,.302);
    vec2 macro = mix(texture(dry_normal,dry_uv).xy,texture(tide_normal,wet_uv).xy,damp);
    vec2 arm = mix(texture(dry_arm,dry_uv).xy,texture(tide_arm,wet_uv).xy,damp);
    float hue = .712+.125*fine.r+.34*(ripples.r-.84)+.525*(broad-.82);
    vec3 grains = mix(shell,silt,damp);
    vec3 sand = mix(COLOR.rgb,vec3(.732,.587,.425),damp)*hue;
    sand *= mix(vec3(1.),clamp(grains,vec3(.19),vec3(1.48)),.821);
    sand *= 1.-(1.-damp)*harbour_rain*.219;
    // A short, partly windblown barefoot trail by the rentals.
    if (p.x < -110.2 && p.x > -112.2 && p.y > 10. && p.y < 30.) {
        float step_no = floor(p.y/.604+.5);
        float centre = step_no*.604;
        float side = mod(step_no,2.)*2.-1.;
        float stride = centre+.052*sin(step_no*4.12);
        float route = -111.22+.46*sin(centre*.48)+.16*cos(centre*.97);
        vec2 foot = p-vec2(route+side*.103,stride);
        foot.x -= foot.y*(.215*cos(centre*.48)+.094*side);
        float heel = length((foot+vec2(.009*side,.067))*vec2(27.,16.));
        float toe = length((foot-vec2(.0,.055))*vec2(18.,12.));
        float curve = min(heel,toe)+.069*(fine.r-.8);
        float edge = 1.-smoothstep(.67,1.35,curve);
        float fade = smoothstep(.801,.926,ripples.r)*smoothstep(10.,14.,p.y)*(1.-smoothstep(25.,29.,p.y));
        sand *= 1.-fade*edge*.182;
        fine.gb += edge*fade*foot*3.66;
    }
    sand *= mix(.59,1.,arm.r);
    ALBEDO = OUTPUT_IS_SRGB ? sand : pow(max(sand,vec3(.0)),vec3(2.2));
    AO = arm.r;
    AO_LIGHT_AFFECT = .51;
    vec2 slope = mix(macro,mix(fine.gb,ripples.gb,.29),.203);
    NORMAL_MAP = vec3(slope,1.);
    NORMAL_MAP_DEPTH = mix(mix(1.16,.487,damp),.083,fresh);
    float rough = clamp(.35+.61*arm.g,.619,.951);
    ROUGHNESS = mix(mix(rough,.415,damp),.145,fresh);
    SPECULAR = mix(.209,.393,max(damp*.79,fresh));
    CLEARCOAT = .47*fresh;
    CLEARCOAT_ROUGHNESS = .163;
}
