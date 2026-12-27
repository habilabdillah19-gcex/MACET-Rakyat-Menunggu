shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Hot air over the asphalt behind the lane: what lies beyond trembles, most of all close to the ground.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D noise : hint_default_black, filter_linear_mipmap, repeat_enable;
/// Share of the screen's width that the picture shifts at most.
uniform float strength = 0.0035;

void fragment() {
	vec2 at = UV * vec2(4.0, 0.22);
	// Only the soft shapes of the noise: fine ones would fray every edge.
	float a = textureLod(noise, at + vec2(0.03, 0.09) * TIME, 5.0).r;
	float b = textureLod(noise, at * 1.7 - vec2(0.04, -0.14) * TIME, 5.0).r;
	// Strong near the ground, nothing at the upper edge and at the sides.
	float low = smoothstep(0.0, 0.7, UV.y) * smoothstep(0.0, 0.1, UV.x) * smoothstep(1.0, 0.9, UV.x);
	vec2 shift = vec2(a - 0.5, (b - 0.5) * 1.6) * strength * low;
	ALBEDO = textureLod(screen_texture, SCREEN_UV + shift, 0.0).rgb;
	ALPHA = low;
}
