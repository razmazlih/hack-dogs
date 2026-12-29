shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
global uniform float harbour_time;
uniform bool night = false;
uniform bool powered = true;
varying flat float finish;
varying flat float seed;
varying vec2 rooms;

// Stable for each room, each floor and each building. Windows should never
// flicker as their projected size drops below a pixel.
float hash_room(vec2 id) {
    vec3 p = fract(id.xyx*vec3(.1031,.1030,.0973));
    p += dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}

void vertex() {
    finish = INSTANCE_CUSTOM.x;
    seed = INSTANCE_CUSTOM.y+max(NORMAL.x,0.)*27.+NORMAL.z*93.;
    if (abs(NORMAL.y)>.5 && finish<3.) finish = 3.;
    float span = abs(NORMAL.x)>.5 ? length(MODEL_MATRIX[2].xyz) : length(MODEL_MATRIX[0].xyz);
    float count = round(span/(finish==1. ? 1.67 : 3.16));
    // BoxMesh packs all faces into a single UV atlas. Use the local unit
    // cube so room width stays in metres on each face, including setbacks.
    vec2 wall = abs(NORMAL.x)>.5 ? VERTEX.zy : VERTEX.xy;
    rooms = (wall+.5)*vec2(count,round(length(MODEL_MATRIX[1].xyz)/3.37));
}

void fragment() {
    vec3 dye = COLOR.rgb;
    float gloss = 0.;
    vec3 light = vec3(0.);
    if (finish<2.5) {
        bool office = finish==1.;
        vec2 cell = floor(rooms);
        float floor_use = hash_room(vec2(cell.y,seed));
        float person = hash_room(cell+seed);
        vec2 width = clamp(fwidth(rooms)*.47,vec2(.009),vec2(.4));
        vec2 rim = min(fract(rooms),1.-fract(rooms));
        vec2 jamb = office ? vec2(.056,.119) : vec2(.186,.202);
        if (finish==2.) jamb.x=.087;
        vec2 pane = smoothstep(jamb-width,jamb+width,rim);
        float clear = 1.-smoothstep(.24,.4,max(width.x,width.y));
        gloss = mix((1.-2.*jamb.x)*(1.-2.*jamb.y),pane.x*pane.y,clear);
        vec3 glass = mix(vec3(.165,.22,.254),vec3(.334,.495,.559),.36*person+.64*floor_use);
        dye = mix(dye,glass,gloss);
        float warm = smoothstep(.23,.82,hash_room(cell.yx-seed));
        vec3 lamp = mix(vec3(.51,.731,.862),vec3(1.,.532,.205),warm);
        // Adjacent office windows often belong to a single lit space.
        float occupied = mix(person,floor_use,office ? .57 : .163);
        float on = smoothstep(.522,.685,occupied);
        float intensity = night ? 1.13 : .157;
        // A high lit ceiling and a darkened sill keep visible rooms from
        // reading as solid emissive blocks through a long lens.
        float interior = .24+.76*smoothstep(.19,.885,fract(rooms.y));
        float blinds = smoothstep(.0,.12,1.21-person*.59-fract(rooms.y));
        float shade = mix(.51,interior*blinds,clear);
        if (powered) light = lamp*gloss*intensity*mix(.28,on,clear)*(.55+.87*person)*shade;
    } else if (finish==4.) {
        float pulse = smoothstep(.72,.98,sin(harbour_time*2.3+seed));
        light = vec3(1.,.018,.004)*(.24+6.8*pulse);
    } else if (finish==5. && powered) {
        light = vec3(.97,.551,.275)*(night ? .86 : .142);
    }
    ALBEDO = OUTPUT_IS_SRGB ? dye : pow(dye,vec3(2.2));
    ROUGHNESS = mix(.79,.25,gloss);
    METALLIC = gloss*.29;
    EMISSION = light;
}
