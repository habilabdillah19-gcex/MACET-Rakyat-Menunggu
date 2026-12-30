shader_type canvas_item;
render_mode blend_premul_alpha;
// Darker corners and a little grain, like a camera.

void fragment() {
	float corner = smoothstep(0.42, 0.95, length(UV - 0.5) * 1.35);
	vec2 cell = floor(FRAGCOORD.xy / 1.5) + floor(TIME * 24.0) * vec2(17.0, 29.0);
	float grain = fract(sin(dot(mod(cell, 512.0), vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	float shade = corner * 0.23;
	float light = max(grain, 0.0) * 0.021;
	float dark = max(-grain, 0.0) * 0.021;
	// Premultiplied: the grain adds a little light or takes a little away.
	float cover = 1.0 - (1.0 - shade) * (1.0 - light - dark);
	COLOR = vec4((vec3(0.06, 0.04, 0.025) * shade + vec3(light)), cover);
}
