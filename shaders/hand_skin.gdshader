shader_type spatial;
render_mode depth_draw_opaque, cull_back, shadows_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D roughness_map : hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform float sweat=0.0;
varying float wrist_height;
void vertex() {
    wrist_height=-VERTEX.z;
}
void fragment() {
    ALBEDO=texture(albedo_map,UV).rgb*tint.rgb;
    // Skin folds are sculpted. The planar atlas has a tangent seam at the thumb;
    // use the actual smooth skin normals instead of amplifying that seam.
    ROUGHNESS=clamp(texture(roughness_map,UV).r,.62,.80);
    SPECULAR=.24;
    vec2 bead_uv=UV*vec2(11.0,16.0)+vec2(0.0,TIME*.005);
    vec2 cell=floor(bead_uv);
    vec2 bead=fract(bead_uv)-vec2(.5,.55);
    float sparse=step(.80,fract(sin(dot(cell,vec2(127.1,311.7)))*43758.5453));
    float wet=exp(-dot(bead*vec2(14.0,9.0),bead*vec2(14.0,9.0)))*(1.0-step(.5,UV.x))*sweat*sparse;
    ROUGHNESS=mix(ROUGHNESS,.22,wet*.75);
    ALBEDO+=vec3(.04,.065,.075)*wet;
    SPECULAR+=wet*.25;
    BACKLIGHT=ALBEDO*vec3(.055,.025,.015);
    ALPHA=smoothstep(-.118,-.074,wrist_height);
    ALPHA_HASH_SCALE=1.0;
}
