shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_schlick_ggx;
#include "res://world/reflection.gdshaderinc"
varying vec3 at;

void vertex() {
    at = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

void fragment() {
    mat3 inv = mat3(INV_VIEW_MATRIX);
    vec3 outward = inv*NORMAL;
    vec3 water = wet_pane(at,outward,length(VERTEX));
    vec3 up = mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
    NORMAL = normalize(NORMAL+cross(up,NORMAL)*water.x+up*water.y);
    float angle = clamp(dot(NORMAL, VIEW),0.,1.);
    float facing = pow(1.-angle,4.);
    vec3 street = street_reflection(at, outward, inv*reflect(-VIEW,NORMAL),1.22-.5*water.z);
    vec2 border = min(UV,1.-UV);
    float edge = 1.-smoothstep(.001,.006, min(border.x, border.y));
    ALBEDO = vec3(.029,.05,.054);
    SPECULAR = .28;
    ROUGHNESS = mix(.18,.068,water.z);
    EMISSION = street + vec3(.14,.23,.21)*edge;
    if (OUTPUT_IS_SRGB) EMISSION = pow(EMISSION,vec3(.4545));
    ALPHA = min(.84, .105+.5*facing+.24*edge+.29*water.z);
}
