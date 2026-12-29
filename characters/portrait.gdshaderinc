// XY is the displacement of both irises in iris radii. Z lifts the brow,
// W rounds the lips. These parameters are unique to each skinned instance.
instance uniform vec4 expression = vec4(0.0);

// Only the visible front of the globe needs shading. The iris is set beneath
// the cornea. A view-dependent offset keeps highlights on the outer surface.
vec4 eye_colour(vec2 globe, float tone, vec2 view_tangent, vec2 gaze, bool evening) {
    vec2 point = globe - gaze + view_tangent * vec2(.095, -.095);
    float radius = length(point);
    float aa = clamp(fwidth(radius) * .55, .011, .45);
    float pupil = evening ? .53 : .36;
    float ring = smoothstep(pupil - aa, pupil + aa, radius)
        * (1.0 - smoothstep(.80 - aa, 1.02 + aa, radius));
    float iris = 1.0 - smoothstep(.96 - aa, 1.065 + aa, radius);

    // Filter the radial striation into its average at a distance.
    float detail = 1.0 - smoothstep(.012, .09, aa);
    float phase = atan(point.y, point.x + .00001);
    float fibres = .17 * sin(phase * 33.0 + 3.0 * radius)
        + .12 * cos(phase * 57.0 + sin(phase * 31.0) - 4.1 * radius);
    vec3 pigment = mix(vec3(.214, .131, .077), vec3(.175, .133, .079), tone);
    pigment = mix(pigment, vec3(.186, .236, .194), smoothstep(.61,.9,tone));
    pigment *= 1.0 + fibres * detail + .24 * (1.0 - radius);
    vec3 pool = vec3(.048, .038, .041) + pigment * ring;
    vec3 white = mix(vec3(.535,.506,.478), vec3(.50,.365,.337), smoothstep(1., 2.1, length(globe)));
    vec3 dye = mix(white, pool, iris);
    float lid = smoothstep(-.23, .89, globe.y) + .47 * smoothstep(1.0, 2.2, abs(globe.x));
    dye *= 1.0 - .45 * lid;
    // A cool wash at the top, a tight primary reflection, a faint lower catch.
    vec2 p = globe - gaze * .21 + view_tangent * vec2(.44, -.44);
    dye += vec3(.046, .069, .099) * smoothstep(.005, .34, p.y);
    float first = length((p - vec2(-.37, .28)) * vec2(.75, 1.0));
    float second = length(p - vec2(.42, -.44));
    float spark = 1.0 - smoothstep(.032 - aa, .100 + aa, first);
    spark += .31 * (1.0 - smoothstep(.03 - aa, .09 + aa, second));
    spark *= 1.0 - smoothstep(.18, .44, aa);
    return vec4(dye + vec3(.18)*spark, spark);
}

// The arch and its fine edge hairs share the skin surface. Move them with
// the expression, keeping their roots flush with the face through a head turn.
vec3 complexion_colour(vec3 dye, vec3 map, vec2 uv, float mask, float hair_tone) {
    vec2 local = mod(uv, .5);
    float t = (abs(local.x - .25) - .027) / .104;
    vec2 aa = min(fwidth(local), vec2(.035));
    float baked = smoothstep(.121,.140,local.y) * (1. - smoothstep(.161,.174,local.y));
    vec3 skin = dye * mix(vec3(1.), map * 2., mask * .78 * (1. - baked));
    // A full alpha denotes the original sculpted brows under sunglasses.
    if (hair_tone > .999 || t < -.17 || t > 1.15 || local.y < .10 || local.y > .21) { return skin; }
    float along = clamp(t, .0, 1.);
    float height = .155 - .013 * sin(3.10 * along) + .008 * along * along;
    height -= .008 * expression.z * (1. - .61 * along);
    float distance = local.y - height;
    float width = (.0049 + .0017 * sin(along * 4.9)) * (1. - .73*smoothstep(.55,1.,along));
    float tuft = t * 32. - 106. * distance * (1. + 1.82 * t);
    float hairs = sin(TAU * tuft) * (1. - smoothstep(.14,.55,aa.x * 274.));
    float line = abs(distance) + .0012 * hairs;
    float edge = 1. - smoothstep(.42 * width - aa.y, 1.28 * width + aa.y, line);
    edge *= smoothstep(-.04,.068,t) * (1. - smoothstep(.87,1.03,t));
    vec3 roots = mix(vec3(.059,.037,.028), vec3(.40,.295,.198), hair_tone);
    return mix(skin, roots * (1. + .23 * hairs), edge * smoothstep(.25,.66,mask) * .94);
}

instance uniform vec4 face_rotation = vec4(0.,0.,0.,1.);

// Skinning precedes vertex(). Rotate the fine performance offsets into the
// current head frame, including the roll of the neck and shoulders.
vec3 facial_offset(vec2 uv) {
    vec3 move = vec3(0.);
    vec2 p = mod(uv, .5) - vec2(.25, uv.x > .5 ? .356 : .374);
    float weight = 1. - smoothstep(.028,.094,length(p * vec2(1.,1.42)));
    move.x = .044 * p.x * expression.w * weight;
    move.y = .001 * expression.z * weight * smoothstep(.02,.06,abs(p.x));
    move.z = -.0017 * expression.w * weight;
    vec3 q = face_rotation.xyz;
    return move + 2. * cross(q, cross(q, move) + face_rotation.w * move);
}
