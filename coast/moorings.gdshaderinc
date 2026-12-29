// One projected silhouette per fixed mooring. Only select the closest berth
// on mesh vertices. The sea gets a contact shadow and a broken reflection
// even when the rig itself is just outside the frame used by SSR.
uniform vec4 berths[6]; // xz position, scaled forward in the world XZ plane
uniform vec4 passenger_launch;
uniform vec4 harbour_ferry;
uniform bool ferry_sailing;
varying flat int closest_rig;

vec4 watercraft(int index) {
    if (index==6) return passenger_launch;
    if (index==7) return harbour_ferry;
    return berths[index];
}

int closest_berth(vec2 p) {
    if (p.x> -110. || p.x< -313. || abs(p.y)>180.) return -1;
    int index = -1;
    float distance_sq = 1024.;
    for (int i=0;i<8;i++) {
        vec2 shift = p-watercraft(i).xy;
        float r = dot(shift,shift);
        if (r<distance_sq) {
            distance_sq = r;
            index = i;
        }
    }
    return index;
}

// x = hull contact, y = sky occlusion, z = sail or deck reflection
vec3 rig_at_waterline(vec3 p, vec3 ray, float ripple) {
    vec4 berth = watercraft(closest_rig);
    float size = max(.01,length(berth.zw));
    vec2 forward = berth.zw/size;
    vec2 right = vec2(-forward.y,forward.x);
    vec2 shift = (p.xz-berth.xy)/size;
    float dist = length(shift);
    float fade = 1.-smoothstep(7.,17.,dist);
    vec2 hull = vec2(dot(shift,forward),dot(shift,right));
    float bow = 1.-smoothstep(1.1,5.,hull.x);
    float beam = .51+bow*.731;
    vec2 from_edge = abs(hull)-vec2(4.55,beam);
    float shore = length(max(from_edge,vec2(0.)));
    float contact = 1.-smoothstep(.0,1.74,shore+.19*ripple);
    vec2 horizontal = normalize(ray.xz);
    vec2 across = vec2(horizontal.y,-horizontal.x);
    float along = dot(-shift,horizontal);
    float offset = abs(dot(shift,across)+ripple*.247);
    float height = along*ray.y/max(length(ray.xz),.071);
    float width = abs(dot(across,forward))*4.027;
    float side = abs(dot(across,right))*1.14;
    float shade = 1.-smoothstep(width+side-.23,width+side+.177,offset);
    float deck = 1.-smoothstep(.61,1.58,height);
    bool launch = closest_rig>=6;
    float top = launch ? 3.02 : (closest_rig==2 ? 2.04 : 10.4);
    float sail = 1.-smoothstep(.0,.5,offset-.927*width*(1.-smoothstep(1.85,top,height)));
    if (launch) {
        // Wide, low deckhouse above a dark hull. The broken line of cabin
        // windows is warmer at night than the reflection of a bare mast.
        sail = 1.-smoothstep(width*.78+.48,width*.78+1.07,offset);
        sail *= .37+.63*smoothstep(-.1,.15,sin(offset*5.4+ripple));
    }
    float visible = smoothstep(-.9,.67,along)*smoothstep(-.27,.085,ray.y)*fade;
    float lift = smoothstep(.23,launch ? .89 : 1.62,height)*(1.-smoothstep(top*.738,top,height));
    float cloth = closest_rig==2 ? .12 : .65; // Furled canvas on the third sloop.
    return vec3(contact,shade*deck*visible,sail*lift*visible*cloth);
}


// The close-in commuter ferry can leave its berth as a result of a story
// choice. Its wash stays over the water while the rest of the set rolls.
float crossing_wake(vec2 p, float t, float noise) {
    vec2 forward = harbour_ferry.zw/1.68;
    vec2 shift = p-harbour_ferry.xy;
    vec2 bow_space = vec2(dot(shift,forward),abs(dot(shift,vec2(-forward.y,forward.x))));
    float phase = bow_space.x+t*2.371;
    float tail = max(-bow_space.x-6.,0.);
    float ridge = bow_space.y-2.31-tail*.349-.135*sin(phase*2.296);
    float foam = 1.-smoothstep(.0,.44+tail*.096,abs(ridge+.591*(noise-.5)));
    foam *= smoothstep(-14.6,-5.,bow_space.x)*(1.-smoothstep(4.7,6.22,bow_space.x));
    float prop = (1.-smoothstep(.46,1.67+tail*.126,bow_space.y))*smoothstep(.3,1.8,tail)*
        (1.-smoothstep(2.,9.1,tail))*(.78+.21*cos(phase*2.49));
    return max(foam,prop)*smoothstep(.31,.75,noise);
}
