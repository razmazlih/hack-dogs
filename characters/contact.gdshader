shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix;

// Endpoints are heel and ball projected onto the floor. Their heights vary
// independently as the sole rolls, before the whole foot leaves the ground.
instance uniform vec4 left_sole = vec4(0.);
instance uniform vec4 right_sole = vec4(0.);
instance uniform vec4 lift = vec4(1.);
const vec2 BODY_RADIUS = vec2(.61,.458);
varying vec2 point;

bool nearby() {
    return min(min(lift.x,lift.y),min(lift.z,lift.w)) < .16;
}

void vertex() {
    // Only pay for the wider plane when the feet extend beyond the body.
    vec2 extent = BODY_RADIUS;
    if (nearby()) {
        vec4 reach = max(abs(left_sole), abs(right_sole));
        extent = max(extent, max(reach.xy,reach.zw) + vec2(.21));
    }
    VERTEX.xz = clamp(VERTEX.xz, -extent, extent);
    point = VERTEX.xz;
}

float contact(vec4 shoe, vec2 elevation) {
    vec2 axis = shoe.zw - shoe.xy;
    vec2 at = point - shoe.xy;
    float t = clamp(dot(at, axis) / max(.0001, dot(axis, axis)), 0., 1.);
    float height = max(.0, mix(elevation.x, elevation.y, t));
    float d = length(at - axis * t);
    float width = mix(.042, .055, t);
    float core = 1. - smoothstep(width * .58, width + .043 + height, d);
    float soft = 1. - smoothstep(.016, width + .112 + height, d);
    return (.50 * core + .23 * soft) * exp2(-height * 31.);
}

void fragment() {
    float radius = length(point / BODY_RADIUS);
    float body = .50 * (1. - smoothstep(.0, 1., radius));
    float sole = 0.;
    if (nearby()) {
        sole = max(contact(left_sole, lift.xy), contact(right_sole, lift.zw));
    }
    ALBEDO = vec3(.0019, .0013, .0038);
    ALPHA = body + (1. - body) * sole;
}
