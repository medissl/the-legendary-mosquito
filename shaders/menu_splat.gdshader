shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
uniform float seed=0.0;
void fragment() {
    vec2 p=(UV-.5)*2.0;
    float angle=atan(p.y,p.x);
    float radius=.40+.10*sin(angle*7.0+seed*.71)+.075*cos(angle*11.0-seed*.43);
    float body=1.0-smoothstep(radius,radius+.05,length(p));
    float drop=1.0-smoothstep(.07,.10,length(p-vec2(.63,.34)));
    float drop2=1.0-smoothstep(.04,.07,length(p-vec2(-.62,.18)));
    ALBEDO=vec3(.25,.025,.018);
    ALPHA=max(body,max(drop,drop2));
    ALPHA_SCISSOR_THRESHOLD=.45;
}
