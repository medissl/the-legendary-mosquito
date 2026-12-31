shader_type canvas_item;
render_mode blend_premul_alpha;
uniform vec4 left_wrist = vec4(-1.0);
uniform vec4 right_wrist = vec4(-1.0);
uniform vec2 wrist_width = vec2(.03);

vec2 wrist_effect(vec2 uv, vec4 ends, float width) {
    vec2 axis=ends.zw-ends.xy;
    float t=dot(uv-ends.xy,axis)/max(dot(axis,axis),.000001);
    float distance=length(uv-(ends.xy+axis*clamp(t,0.0,1.0)));
    float mask=smoothstep(0.0,.45,t)*(1.0-smoothstep(width*.65,width,distance));
    return vec2(mask,t);
}
void fragment() {
    vec4 sharp=texture(TEXTURE,UV);
    vec2 a=wrist_effect(UV,left_wrist,wrist_width.x);
    vec2 b=wrist_effect(UV,right_wrist,wrist_width.y);
    vec2 effect=a.x>b.x?a:b;
    if(effect.x>.001) {
        vec2 radius=vec2(1.8)/vec2(textureSize(TEXTURE,0));
        vec4 soft=vec4(0.0);
        float total=0.0;
        for(int y=-2;y<=2;y++) {
            for(int x=-2;x<=2;x++) {
                float weight=exp(-float(x*x+y*y)*.35);
                soft+=texture(TEXTURE,UV+vec2(float(x),float(y))*radius)*weight;
                total+=weight;
            }
        }
        COLOR=mix(sharp,soft/total,effect.x)*(1.0-effect.x*smoothstep(.72,.98,effect.y));
    } else {
        COLOR=sharp;
    }
}
