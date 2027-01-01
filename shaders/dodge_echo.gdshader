shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
uniform float opacity=.34;
uniform vec3 tint:source_color=vec3(.22,.80,1.0);
void fragment() {
    float rim=pow(1.0-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0),1.7);
    ALBEDO=mix(tint*.25,tint,rim);
    ALPHA=opacity*(.40+rim*.60);
}
