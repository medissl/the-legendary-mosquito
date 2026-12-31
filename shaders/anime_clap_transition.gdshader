shader_type canvas_item;
uniform sampler2D scene : hint_screen_texture,filter_linear;
uniform sampler2D previous_scene : source_color,filter_linear;
uniform bool has_previous=false;
uniform vec2 clap_uv=vec2(.5);
uniform float elapsed=0.0;
uniform float aspect=1.77778;
uniform bool reduced_motion=false;
float hash(float n) { return fract(sin(n*127.1)*43758.5453); }
void fragment() {
    vec2 stretch=vec2(aspect,1.0);
    vec2 p=(SCREEN_UV-clap_uv)*stretch;
    float r=length(p);
    float angle=atan(p.y,p.x);
    float sector=floor((angle+3.14159)*21.0);
    float lane=abs(fract((angle+3.14159)*21.0)-.5);
    float lines=(1.0-smoothstep(.02,.11,lane))*step(.56,hash(sector))*smoothstep(.10,.39,r);
    vec4 result=vec4(0.0);
    if(elapsed<.15) {
        if(!reduced_motion) {
            vec3 source=texture(scene,SCREEN_UV).rgb;
            float grey=dot(source,vec3(.299,.587,.114));
            float flash=smoothstep(.0,.025,elapsed)*(1.0-smoothstep(.055,.10,elapsed));
            float burst=lines*(1.0-smoothstep(.10,.18,elapsed));
            result=vec4(mix(vec3(1.0-grey),vec3(1.0,.85,.57),burst),max(flash*.40,burst*.60));
        }
    } else {
        vec3 old=texture(previous_scene,SCREEN_UV).rgb;
        float u=smoothstep(.15,.75,elapsed);
        if(reduced_motion) {
            result=vec4(old,has_previous?1.0-u:0.0);
        } else {
            float cover=max(max(length(clap_uv*stretch),length((vec2(1,0)-clap_uv)*stretch)),max(length((vec2(0,1)-clap_uv)*stretch),length((vec2(1)-clap_uv)*stretch)));
            float radius=mix(-.035,cover+.035,u);
            float edge=r-radius;
            float outside=smoothstep(-.024,.024,edge);
            float rim=exp(-pow(edge*115.0,2.0))*.32*sin(u*3.14159);
            result=vec4(mix(old,vec3(1.0,.84,.58),rim),has_previous?max(outside,rim):rim);
        }
    }
    COLOR=result;
}
