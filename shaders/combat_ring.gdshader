shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float progress=0.0;
uniform vec4 tint:source_color=vec4(.75,.9,1.0,1.0);
uniform bool crescent=false;
void fragment(){
 vec2 p=UV*2.0-1.0;
 float r=length(p);
 float ring=exp(-pow((r-.76)*25.0,2.0));
 float angle=atan(p.y,p.x);
 float arc=crescent?smoothstep(-.7,.5,cos(angle)):1.0;
 ALBEDO=mix(tint.rgb,vec3(1.0,.98,.84),ring*.6);
 ALPHA=ring*arc*(1.0-progress)*tint.a;
}
