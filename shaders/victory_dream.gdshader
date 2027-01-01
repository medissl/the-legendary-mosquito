shader_type canvas_item;
uniform float dissolve=0.0;
uniform float ripple=0.0;
uniform float dream_time=0.0;
uniform bool reduced_motion=false;
uniform float memory_flash=0.0;
void fragment() {
    vec2 p=UV-.5;
    float r=length(p);
    vec2 offset=normalize(p+vec2(.00001))*sin(r*41.0-dream_time*7.0)*.009*ripple;
    if(reduced_motion) offset=vec2(0);
    vec3 c=texture(TEXTURE,clamp(UV+offset,vec2(0),vec2(1))).rgb;
    float cloud=sin(UV.x*24.0+dream_time*.25)*.015+sin(UV.y*31.0)*.012;
    float soft=smoothstep(.32,.64,r+cloud);
    c=mix(c,vec3(1.0,.84,.73),soft*.88);
    c=mix(c,vec3(1.0,.92,.77),ripple*.40);
    c=mix(c,vec3(1.0,.94,.84),memory_flash*.38);
    COLOR=vec4(c,dissolve);
}
