shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled, diffuse_burley;
varying float wrist_height;
void vertex() { wrist_height=-VERTEX.z; }
void fragment() {
    ALBEDO=vec3(.19,.115,.073);
    ROUGHNESS=.86;
    SPECULAR=.15;
    ALPHA=.62*smoothstep(-.118,-.074,wrist_height);
}
