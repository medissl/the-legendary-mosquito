shader_type spatial;
render_mode unshaded,blend_add,cull_back,depth_draw_never,shadows_disabled;
uniform float strength=0.0;
void vertex() { VERTEX+=NORMAL*.0007; }
void fragment() {
    float rim=pow(1.0-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0),3.0);
    ALBEDO=vec3(1.0,.66,.31);
    ALPHA=rim*strength;
}
