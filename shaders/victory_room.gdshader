shader_type canvas_item;
uniform float blur=0.0;
uniform float vignette=0.0;
uniform vec2 focus=vec2(.5);
void fragment() {
    vec2 ray=(UV-focus)*blur*.016;
    vec3 c=texture(TEXTURE,UV).rgb*.30;
    for(int i=1;i<=5;i++) {
        float f=float(i)/5.0;
        c+=texture(TEXTURE,clamp(UV-ray*f,vec2(0),vec2(1))).rgb*.07;
        c+=texture(TEXTURE,clamp(UV+ray*f,vec2(0),vec2(1))).rgb*.07;
    }
    float edge=smoothstep(.20,.69,length((UV-.5)*vec2(1.1,1)));
    COLOR=vec4(c*(1.0-edge*vignette*.68),1);
}
