shader_type spatial;
render_mode cull_back, shadows_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D roughness_map : hint_default_white, filter_linear_mipmap_anisotropic;
void fragment() {
    ALBEDO=texture(albedo_map,UV).rgb;
    vec2 xy=texture(normal_map,UV).rg*2.0-1.0;
    NORMAL_MAP=vec3(xy,sqrt(max(.001,1.0-dot(xy,xy))))*.5+.5;
    NORMAL_MAP_DEPTH=.055;
    ROUGHNESS=texture(roughness_map,UV).r;
    SPECULAR=.42;
}
