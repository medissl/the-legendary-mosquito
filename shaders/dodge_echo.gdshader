shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
uniform float opacity=.34;
void fragment() {
    float rim=pow(1.0-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0),1.7);
    ALBEDO=mix(vec3(.035,.20,.80),vec3(.22,.80,1.0),rim);
    ALPHA=opacity*(.40+rim*.60);
}
