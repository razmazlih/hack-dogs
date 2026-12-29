shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// One draw surface per person. UV is measured in metres along each panel.
// Sample the scalar brightness of the fabric in its original encoding, then
// apply its weave to the dye in COLOR. The finish code sits in UV2.x.
uniform sampler2D shell : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shell_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shell_roughness : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D twill : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D twill_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D webbing : repeat_enable, filter_linear_mipmap_anisotropic;

uniform sampler2D complexion : repeat_disable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

uniform sampler2D quay : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D quay_night : source_color, repeat_enable, filter_linear_mipmap;
uniform bool raining = false;
uniform bool night = false;
uniform sampler2D roof_heights : hint_default_black, repeat_disable, filter_linear;
instance uniform float shelter = 0.0;
instance uniform vec4 phone = vec4(0.0);
varying vec3 local_point;

#include "res://characters/portrait.gdshaderinc"

void vertex() {
    int finish = int(round(UV2.x * 32.));
    if (finish == 12 && UV2.y > .08 && dot(expression.zw,expression.zw) > .0) {
        VERTEX += facial_offset(UV);
    }
    local_point = VERTEX;
}

// Sparse drops cling to fabric coordinates. Fade the normal and the tiny
// glint together before the diameter drops below a pixel.
vec3 droplets(vec2 uv) {
    vec2 grid = mat2(vec2(.958, .287), vec2(-.287, .958)) * uv * 78.0;
    vec2 cell = floor(grid);
    vec3 h = fract(cell.xyx * vec3(.1031, .1030, .0973));
    h += dot(h, h.yzx + 33.33);
    vec3 random = fract((h.xxy + h.yzz) * h.zyx);
    vec2 d = fract(grid) - .15 - .70 * random.xy;
    float aa = length(fwidth(grid)) * .48;
    float radius = .045 + .102 * random.z;
    float drop = (1.0 - smoothstep(radius - aa, radius + aa + .025, length(d)));
    drop *= 1.0 - smoothstep(.14, .40, aa);
    return vec3(d / radius, drop * smoothstep(.18,.53, fract(random.z * 17.23)));
}

// The screen and its raised R mark share a planar projection in the GLB.
// Invert the two screen axes to work in millimetres from its glass centre.
vec3 scanner(vec2 uv, vec3 ink) {
    vec2 p = mat2(vec2(-506.08, 994.04), vec2(908.13, 994.04)) * (uv - vec2(-.16281, .82189));
    float aa = clamp(.42 * length(fwidth(p)), .3, 3.);
    vec2 q = abs(p - vec2(0., 6.));
    float edge = max(q.x, q.y);
    float corners = smoothstep(14., 16., min(q.x,q.y))
        * (1. - smoothstep(.7, 1.5 + aa, abs(edge - 25.5)));
    float sweep = 22. * sin(TIME * 2.35);
    float line = abs(p.y - 6. - sweep);
    float beam = (1. - smoothstep(.0, 1.6 + aa, line)) * (1. - smoothstep(24., 26., edge));
    float signal = floor((p.x + 27.) / 5.0);
    float level = .5 + .5 * sin(signal * 7.6 - TIME * 3.1);
    float bars = step(0., signal) * step(signal, 10.) * step(fract((p.x + 27.) / 5.), .67)
        * (1. - smoothstep(1. + level * 4., 2. + level * 4. + aa, abs(p.y - 52.)));
    vec3 aqua = vec3(.17, .96, .86);
    vec3 panel = vec3(.013,.095,.135) + vec3(.0, .085, .078) * exp(-.11 * line);
    if (ink.g > ink.b) {
        panel = ink.r > ink.g * .86 ? vec3(.77,.89,.9) : aqua;
    }
    if (p.y < -33. && ink.r > .10) {
        panel = mix(vec3(.16,.39,.45), aqua, step(-40.5, p.y));
    }
    if (p.y < -61. && ink.r > .12) { panel = vec3(.71,.85,.89); }
    panel += corners * vec3(.85,.99,1.) + aqua * (bars * .8 + beam);
    return OUTPUT_IS_SRGB ? panel : pow(panel, vec3(2.2));
}

void fragment() {
    vec3 dye = COLOR.rgb;
    float glint = .0;
    vec3 reflection = vec3(0.);
    int finish = int(round(UV2.x * 32.0));
    float grazing = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
    float fuzz = grazing * grazing;
    ROUGHNESS = 0.76;
    SPECULAR = 0.27;
    NORMAL_MAP = vec3(0.5, 0.5, 1.0);
    NORMAL_MAP_DEPTH = 0.0;

    if (finish == 1) {
        // Washed shell cloth, with a coarser layer of uneven dye.
        vec2 panel = UV * 17.2;
        float weave = texture(shell, panel).g;
        float wear = texture(twill, UV * vec2(2.35, 1.32)).g;
        dye *= clamp(1.0 + (weave - .232) * 1.72 + (wear - .295) * 1.94, 0.46, 1.59);
        dye += fuzz * 0.023;
        NORMAL_MAP = texture(shell_normal, panel).rgb;
        NORMAL_MAP_DEPTH = .58;
        ROUGHNESS = clamp(texture(shell_roughness, panel).r + 0.24, 0.49, 0.92);
    } else if (finish == 3) {
        vec2 cloth = UV * vec2(4.5, 2.54);
        float weave = texture(twill, cloth).g;
        dye *= clamp(1.0 + 3.65 * (weave - 0.295), 0.54, 1.75);
        dye += fuzz * 0.041;
        NORMAL_MAP = texture(twill_normal, cloth).rgb;
        NORMAL_MAP_DEPTH = 1.15;
        ROUGHNESS = 0.85;
        SPECULAR = 0.18;
    } else if (finish == 9 || finish == 10) {
        vec2 cord = finish == 9 ? UV * vec2(6.1, 11.25) : UV.yx * vec2(5.3, 3.2);
        float weave = texture(webbing, cord).g;
        dye *= clamp(1.0 + (weave - 0.28) * 1.34, 0.39, 1.87);
        dye += fuzz * 0.039;
        NORMAL_MAP = texture(twill_normal, cord).rgb;
        NORMAL_MAP_DEPTH = 1.25;
        ROUGHNESS = 0.81;
    } else if (finish == 2) {
        ROUGHNESS = 0.39;
        METALLIC = 0.28;
    } else if (finish == 6) {
        // The local quay, projected about the curved sunglass normals.
        vec3 ray = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), .0)).xyz;
        vec2 coord = vec2(atan(ray.x,ray.z)/TAU, -asin(clamp(ray.y,-1.,1.))/PI) + .5;
        vec3 probe = night ? textureLod(quay_night, coord, 1.43).rgb : textureLod(quay, coord, 1.43).rgb;
        float sky = smoothstep(-.1,.62,ray.y);
        reflection = probe * vec3(.125,.205,.245) * (1. - .51 * sky + fuzz * .38);
        dye += vec3(.041,.062,.080) * (.53 + .35 * sky + fuzz);
        ROUGHNESS = .19;
        SPECULAR = .135;
    } else if (finish == 7 || finish == 12 || finish == 14) {
        // Each atlas quadrant is registered to the local eye and lip positions.
        // Its mask fades before the ears to keep neck tones continuous.
        vec2 grain_uv = UV * 11.8;
        float sheen = 0.0;
        if (finish == 12) {
            vec4 face = texture(complexion, UV);
            dye = complexion_colour(dye, face.rgb, UV, UV2.y, COLOR.a);
            sheen = face.a * UV2.y;
            grain_uv = UV * 5.0;
        }
        if (finish == 14) {
            // A fine pigmented edge follows the upper lid as it closes.
            float line = smoothstep(.004, .088 + fwidth(UV.y)*.32, UV.y);
            dye *= mix(vec3(.28,.23,.24), vec3(.88,.82,.81), line);
            grain_uv = UV * .30;
        }
        vec3 pores = texture(grain, grain_uv).rgb;
        dye *= vec3(1.0, 1.065, 1.093) * (1.0 + (pores.z - 0.46) * 0.082);
        dye += vec3(.056, .031, .026) * fuzz;
        NORMAL_MAP = vec3(pores.xy, 1.0);
        NORMAL_MAP_DEPTH = 0.12;
        ROUGHNESS = 0.60 + (pores.z - 0.46) * 0.11 - sheen * 0.16;
        SPECULAR = .204 + .093 * sheen;
    } else if (finish == 13) {
        vec2 tangent_view = vec2(dot(VIEW,TANGENT), dot(VIEW,BINORMAL));
        vec4 iris = eye_colour(UV, fract(UV2.y * 2.), tangent_view, expression.xy, night);
        dye = iris.rgb;
        glint = iris.a;
        ROUGHNESS = .225;
        SPECULAR = .08;
    } else if (finish == 16) {
        // Crossed metal strands disappear smoothly into the distant grille.
        vec2 grid = UV * vec2(76.,495.);
        float weave = cos(TAU*(grid.x+grid.y)) * cos(TAU*(grid.x-grid.y));
        float coverage = 1. - smoothstep(.2,.64,max(fwidth(grid.x),fwidth(grid.y)));
        dye = vec3(.232,.243,.267) * (.91 + .51 * weave * coverage);
        METALLIC = .52;
        ROUGHNESS = .39;
    } else if (finish == 8) {
        // Pigmented strands with a broad, soft rim.
        vec4 hair = texture(grain, UV * vec2(8.1, 4.8));
        dye *= .75 + hair.a * .67;
        float filaments = smoothstep(.31,.77,hair.a);
        dye += vec3(.019,.015,.014) * filaments;
        dye += vec3(.071, .059, .047) * fuzz * (hair.a + 0.5);
        NORMAL_MAP = vec3(hair.rg, 1.0);
        NORMAL_MAP_DEPTH = 0.55;
        ROUGHNESS = .57 - (hair.a - .5) * .28;
        SPECULAR = 0.23;
    } else if (finish == 11) {
        // Filter the dashes as a single thread once smaller than a pixel.
        float stitch = UV.x * 185.0;
        float thread = mix(step(0.24, fract(stitch)), 0.76, smoothstep(0.17, 0.55, fwidth(stitch)));
        dye *= mix(0.4, 1.0, thread);
    }
    if (raining && shelter < .999 && finish != 5 && finish != 13) {
        // Face into the prevailing harbour wind. Keep the undersides matte.
        vec3 sky = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
        float exposure = smoothstep(-.30, .87, dot(sky, vec3(-.203, .975, -.087)));
        // The existing rain height field covers roofs and market awnings.
        vec3 feet = MODEL_MATRIX[3].xyz;
        float roof = textureLod(roof_heights, (feet.xz + vec2(144., 160.)) / 320., 0.).r;
        float covered = max(shelter, .86 * smoothstep(1.2, 2.1, roof - feet.y));
        float wet = (1.0 - covered) * (.13 + .87 * exposure);
        bool skin = finish == 7 || finish == 12 || finish == 14;
        bool cloth = finish == 1 || finish == 3 || finish == 9 || finish == 10 || finish == 11;
        if (cloth || skin || finish == 8) {
            dye *= 1.0 - wet * (cloth ? .22 : .082);
            ROUGHNESS = mix(ROUGHNESS, skin ? .31 : .28, wet * .82);
            SPECULAR += .15 * wet;
            NORMAL_MAP_DEPTH *= 1.0 - .44 * wet;
            if (cloth && finish != 11) {
                vec3 beads = droplets(UV);
                float drop = beads.z * wet;
                NORMAL_MAP.xy += beads.xy * drop * .60;
                NORMAL_MAP_DEPTH += drop * .63;
                ROUGHNESS = mix(ROUGHNESS, .12, drop);
                SPECULAR += .27 * drop;
                dye += vec3(.23, .31, .34) * drop * (1.0 - smoothstep(-.65,.25,beads.y));
            }
        }
    }
    ALBEDO = OUTPUT_IS_SRGB ? dye : pow(max(dye, vec3(0.0)), vec3(2.2));
    bool flesh = finish == 12 || finish == 7 || finish == 14;
    if (flesh) {
        BACKLIGHT = ALBEDO * vec3(.21,.075,.045);
        // Broad cool sky and a little warm pavement fill. Preserve the
        // painted occlusion around lips and ears when the face is backlit.
        float sky = smoothstep(-.71,.83,(INV_VIEW_MATRIX * vec4(NORMAL,0.)).y);
        vec3 fill = mix(vec3(.064,.056,.051), vec3(.059,.118,.17), sky);
        EMISSION = ALBEDO * fill * (night ? .16 : 1.);
    }
    if (finish == 6) {
        EMISSION = reflection;
    } else if (finish == 5 && phone.w > .0) {
        ALBEDO = vec3(.009);
        ROUGHNESS = .46;
        EMISSION = scanner(UV, COLOR.rgb) * phone.w;
    } else if (finish == 13) {
        EMISSION = vec3(.84,.90,1.) * (.0003 + glint * (night ? .094 : .42));
        EMISSION += ALBEDO * vec3(.126,.147,.186) * (night ? .14 : 1.);
    } else if (finish == 4 || finish == 5) {
        EMISSION = ALBEDO * (finish == 5 ? 0.79 : 0.23);
    }
    if (phone.w > .0 && night && (flesh || finish == 6)) {
        // Spill from the raised display on the fingers, cheek and lenses.
        vec3 ray = phone.xyz - local_point;
        float distance = max(.001, length(ray));
        vec3 direction = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * (ray / distance);
        float incidence = max(.0, dot(direction, NORMAL));
        // The palm and screen occlude the back of the fingers.
        float glow = (1. - smoothstep(.035,.132,distance)) * (.058 + .37 * incidence);
        float spill = incidence * (1. - smoothstep(.24,.55,distance));
        EMISSION += vec3(.041,.133,.173) * phone.w * (glow + .116 * spill);
    }
}
