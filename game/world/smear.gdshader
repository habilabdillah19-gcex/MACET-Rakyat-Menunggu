shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
// Motion blur of the camera, for the film of the last throw. Every pixel looks along the way it came since the frame before.
// What is close to the lens travels with it and stays sharp. The quad is drawn before everything else that is transparent.

#include "res://world/depth.gdshaderinc"

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;
/// From the world to the screen, now and in the frame before.
uniform mat4 now;
uniform mat4 before;
uniform float strength = 1.0;
/// Closer than x metres is sharp, further than y is blurred in full.
uniform vec2 sharp = vec2(2.0, 4.0);
const int STEPS = 9;
const float LONGEST = 0.045;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float metres(vec2 uv, mat4 inverse) {
	vec4 seen = inverse * clip(uv, textureLod(depth_texture, uv, 0.0).r);
	return -seen.z / seen.w;
}

void fragment() {
	// The sky has no depth; a tiny one keeps the sums finite.
	float raw = max(textureLod(depth_texture, SCREEN_UV, 0.0).r, 0.0001);
	vec4 seen = INV_PROJECTION_MATRIX * clip(SCREEN_UV, raw);
	vec4 world = INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0);
	vec4 here = now * world;
	vec4 there = before * world;
	vec2 way = (there.xy / there.w - here.xy / here.w) * vec2(0.5, -0.5) * strength;
	way *= min(1.0, LONGEST / max(length(way), 0.00001));
	way *= smoothstep(sharp.x, sharp.y, -seen.z / seen.w);
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
	vec3 sum = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	float weight = 1.0;
	for (int i = 0; i < STEPS; i++) {
		vec2 uv = clamp(SCREEN_UV + way * ((float(i) + 0.5 + jitter) / float(STEPS) - 0.5), 0.001, 0.999);
		// The sharp shoe must not smear over the street behind it.
		float share = smoothstep(sharp.x, sharp.y, metres(uv, INV_PROJECTION_MATRIX));
		sum += textureLod(screen_texture, uv, 0.0).rgb * share;
		weight += share;
	}
	ALBEDO = sum / weight;
	ALPHA = 1.0;
}
