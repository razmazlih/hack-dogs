// One projected silhouette per fixed mooring. Only select the closest berth
// on mesh vertices. The sea gets a contact shadow and a broken reflection
// even when the rig itself is just outside the frame used by SSR.
uniform vec4 berths[6]; // xz position, scaled forward in the world XZ plane
varying flat int closest_rig;

int closest_berth(vec2 p) {
    if (p.x> -122. || p.x< -313. || abs(p.y)>180.) return -1;
    int index = -1;
    float distance_sq = 1024.;
    for (int i=0;i<6;i++) {
        vec2 shift = p-berths[i].xy;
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
    vec4 berth = berths[closest_rig];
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
    float top = closest_rig==2 ? 2.04 : 10.4;
    float sail = 1.-smoothstep(.0,.5,offset-.927*width*(1.-smoothstep(1.85,top,height)));
    float visible = smoothstep(-.9,.67,along)*smoothstep(-.27,.085,ray.y)*fade;
    float lift = smoothstep(.23,1.62,height)*(1.-smoothstep(top*.738,top,height));
    float cloth = closest_rig==2 ? .12 : .65; // Furled canvas on the third sloop.
    return vec3(contact,shade*deck*visible,sail*lift*visible*cloth);
}
