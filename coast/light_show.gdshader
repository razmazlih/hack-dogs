shader_type spatial;
render_mode skip_vertex_transform, unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

// Each vertex contains an initial direction. Integrate linear air drag and
// constant gravity analytically so long tails stay on the particle's path.
uniform sampler2D smoke : repeat_enable, filter_linear_mipmap;
varying vec3 radiance;
varying vec3 cloud;
varying float fade;
varying flat float pass_id;

vec3 flight(vec3 velocity, float t, float drag) {
    float travel=(1.-exp(-drag*t))/drag;
    vec3 drift=vec3(.382,-9.81/drag,.891);
    return velocity*travel+drift*(t-travel);
}

vec3 climb(float height, float t, float seed) {
    float u=clamp(1.+t/1.38,0.,1.);
    float sway=sin(u*PI);
    return vec3(sway*1.6, -height*pow(1.-u,1.55), sway*(seed-.5)*13.+.174*sin(u*12.)*sway);
}

void vertex() {
    float age=INSTANCE_CUSTOM.x;
    float size=INSTANCE_CUSTOM.y;
    float shape=INSTANCE_CUSTOM.z;
    float angle=INSTANCE_CUSTOM.w;
    float salt=UV2.x;
    pass_id=UV2.y;
    cloud=vec3(0.);
    vec3 color=COLOR.rgb;
    vec3 direction=VERTEX;
    vec3 offset=vec3(0.);
    vec3 tangent=vec3(0.,1.,0.);
    float tail=UV.x;
    float radius=0.;
    float t=max(.0,age);
    vec3 warm=vec3(1.,.574,.143);
    fade=0.;
    radiance=vec3(0.);
    if (pass_id<1.5) {
        bool shell=pass_id>.5;
        bool willow=shape>1.5;
        float drag=willow ? .94 : 1.31;
        float life=willow ? 2.73 : 1.98;
        vec3 velocity=vec3(0.);
        float glow=1.;
        if (shell) {
            float a=age-tail*.55;
            float h=MODEL_MATRIX[3].y+.43;
            offset=climb(h,a,angle);
            tangent=climb(h,a+.024,angle)-climb(h,a-.015,angle);
            radius=.164;
            fade=smoothstep(-1.38,-1.287,a)*(1.-smoothstep(-.042,.01,a))*(1.-smoothstep(.0,.24,age));
            radiance=vec3(3.25,1.74,.39);
        } else {
            if (shape>.5 && shape<1.5) {
                // A near-vertical tilted ring with a denser spherical heart.
                if (salt>.29) {
                    float spin=atan(direction.x,direction.z)+angle*TAU;
                    direction=vec3(.291*sin(spin),cos(spin),.959*sin(spin));
                    direction.x+=.07*(salt-.5);
                } else {
                    direction*=.37;
                }
            }
            if (willow) direction.y=direction.y*.714+.259;
            float speed=size*(.742+salt*.395);
            if (shape>.5 && shape<1.5) speed=size*(.929+salt*.088);
            velocity=direction*speed*1.23;
            float duration=mix(.265,willow ? 1.17 : .827,smoothstep(.0,.715,t));
            float a=max(.0,t-duration*tail);
            offset=flight(velocity,a,drag);
            tangent=flight(velocity,a+.023,drag)-offset;
            float sparkle=sin(65.*salt+a*(23.+24.*salt));
            life*=.72+.37*fract(salt*37.3);
            fade=step(.0,age)*smoothstep(.0,.083,a)*(1.-smoothstep(.39*life,life,t));
            glow=.88+.28*sparkle+.098*sin(145.*salt+31.*a);
            radiance=mix(color,warm,smoothstep(.49,life,t)*.819)*glow*5.45;
            radiance+=vec3(1.,.762,.51)*(1.-smoothstep(.0,.35,t))*1.43;
            radius=(.068+.076*salt)*mix(1.,.66,smoothstep(.18,life,t));
        }
        vec3 head=(MODELVIEW_MATRIX*vec4(offset,1.)).xyz;
        vec2 path=(MODELVIEW_MATRIX*vec4(tangent,0.)).xy;
        vec2 side=normalize(vec2(-path.y,path.x)+vec2(.000003));
        float width=max(.000735*abs(head.z),radius);
        head.xy+=side*width*(UV.y*2.-1.)*(1.69-tail*1.05);
        VERTEX=head;
    } else {
        // Low-intensity expanding light in the haze around the burst.
        float span=clamp(t*18.,0.,21.)+4.1;
        cloud=vec3(angle,t,salt);
        fade=step(.0,age)*(1.-smoothstep(.27,2.92,t));
        radiance=(color*.81+vec3(.156))*(.15+1.43*exp(-9.*t));
        VERTEX=(MODELVIEW_MATRIX*vec4(0.,-1.2*t,1.4*t,1.)).xyz;
        VERTEX.xy+=(UV*2.-1.)*span;
    }
    NORMAL=vec3(0.,0.,1.);
}

void fragment() {
    float strength=fade;
    if (pass_id<1.5) {
        float d=abs(2.*UV.y-1.);
        float tail=1.-UV.x;
        float core=1.-smoothstep(.0,.418,d);
        float softness=1.-smoothstep(.09,1.,d);
        float tip=1.-smoothstep(.0,.078,UV.x);
        float body=mix(.206*softness,.68*core+.312*softness,tail*tail)*tail;
        strength*=body+.68*tip*softness;
    } else {
        vec2 p=UV-.5;
        vec2 drift=vec2(cloud.x+.004*cloud.y,-.009*cloud.y);
        float f=texture(smoke,p*.733+drift).r;
        f+=.52*texture(smoke,p*1.421+drift*.693).r;
        f+=.21*texture(smoke,p*3.7+drift).r;
        strength*=exp(-13.*dot(p,p))*(1.-smoothstep(.39,.5,length(p)))*smoothstep(.54,1.19,f);
    }
    ALBEDO=OUTPUT_IS_SRGB ? sqrt(radiance)*.75 : radiance;
    ALPHA=clamp(strength,0.,1.);
}
