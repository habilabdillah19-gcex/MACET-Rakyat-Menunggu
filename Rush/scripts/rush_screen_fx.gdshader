shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform int quality_tier=1;
uniform float blur_amount : hint_range(0.0, 0.045) = 0.0;
uniform float risk : hint_range(0.0,1.0) = 0.0;
uniform float impact : hint_range(0.0,1.0) = 0.0;
void fragment(){
    vec2 uv=SCREEN_UV;
    vec2 center=vec2(0.5,0.42);
    vec2 delta=uv-center;
    float edge=smoothstep(0.22,0.77,length(delta));
    vec4 c=texture(scene,uv);
    vec4 blurred=c*0.38;
    blurred+=texture(scene,clamp(uv-delta*blur_amount*.35,vec2(0.0),vec2(1.0)))*0.24;
    blurred+=texture(scene,clamp(uv+delta*blur_amount*.35,vec2(0.0),vec2(1.0)))*0.24;
    if(quality_tier>0){
        blurred+=texture(scene,clamp(uv-delta*blur_amount,vec2(0.0),vec2(1.0)))*0.07;
        blurred+=texture(scene,clamp(uv+delta*blur_amount,vec2(0.0),vec2(1.0)))*0.07;
    } else {blurred+=c*0.14;}
    c=mix(c,blurred,edge*smoothstep(0.0,0.015,blur_amount));
    c.rgb=mix(c.rgb,vec3(0.90,0.51,0.12),edge*risk*0.16);
    c.rgb=mix(c.rgb,vec3(0.77,0.15,0.10),edge*impact*0.27);
    COLOR=vec4(c.rgb,1.0);
}
