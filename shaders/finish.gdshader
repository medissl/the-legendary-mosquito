shader_type canvas_item;
uniform sampler2D scene : hint_screen_texture, filter_linear_mipmap;
uniform float background_blur = 0.0;
uniform vec2 contact_point = vec2(0.5);
uniform float pressure = 0.0;
uniform float vignette = 0.12;
uniform float fatigue = 0.0;
void fragment() {
    vec2 uv = SCREEN_UV;
    vec2 d = uv - contact_point;
    float ring = exp(-pow((length(d) - 0.10) * 42.0, 2.0));
    uv += normalize(d + vec2(0.00001)) * ring * pressure * 0.002;
    vec3 c = textureLod(scene, uv, background_blur * 3.8).rgb;
    vec2 centered = SCREEN_UV * 2.0 - 1.0;
    float edge = smoothstep(0.30, 1.65, dot(centered, centered));
    c=mix(c,textureLod(scene,uv,1.7*fatigue).rgb,edge*fatigue*.35);
    c=mix(c,c*vec3(1.12,.78,.70),edge*fatigue*.18);
    c *= 1.0 - edge * vignette;
    COLOR = vec4(c, 1.0);
}
