shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
// Sunlight in the dusty air: a low haze over the ground and shafts that fan out from the sun wherever trees, wires, walls and riders leave a gap.
// The mobile renderer has no volumetric fog, so every pixel looks towards the sun on the screen and counts the open sky.

#include "res://world/depth.gdshaderinc"

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
/// Points towards the sun, in the world.
uniform vec3 sun = vec3(0.0, 0.2, -1.0);
uniform vec3 tint : source_color = vec3(1.0, 0.89, 0.73);
uniform float strength = 0.44;
/// Haze near the ground: how much, and the height in metres at which most of it ends.
uniform vec2 haze = vec2(0.075, 2.0);
const int STEPS = 20;
/// How far towards the sun a pixel looks, as a share of the way.
const float REACH = 0.92;

varying flat vec3 sun_seen;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
	sun_seen = mat3(VIEW_MATRIX) * normalize(sun);
}

void fragment() {
	vec4 at = PROJECTION_MATRIX * vec4(sun_seen, 0.0);
	vec4 far = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 1.0, 1.0);
	vec3 view = normalize(far.xyz / far.w);
	float light = 0.0;
	if (at.w > 0.05) {
		vec2 step_uv = (at.xy / at.w * 0.5 + 0.5 - SCREEN_UV) * REACH / float(STEPS);
		// Every pixel starts a little further along, which turns bands into fine grain.
		float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		vec2 uv = SCREEN_UV + step_uv * jitter;
		float weight = 1.0;
		float sum = 0.0;
		for (int i = 0; i < STEPS; i++) {
			vec2 inside = step(abs(uv - 0.5), vec2(0.5));
			// Beyond the edge of the screen the sky is taken as open.
			float open = mix(0.7, step(textureLod(depth_texture, clamp(uv, 0.0, 1.0), 0.0).r, 0.000001), inside.x * inside.y);
			light += open * weight;
			sum += weight;
			weight *= 0.95;
			uv += step_uv;
		}
		light /= sum;
		light = pow(light, 2.6);
	}
	// Dust scatters light forwards: brightest around the sun.
	float near_sun = max(dot(view, sun_seen), 0.0);
	float phase = 0.16 + 0.84 * pow(near_sun, 10.0);
	// Little air lies in front of what is close.
	float raw = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	vec4 seen = INV_PROJECTION_MATRIX * clip(SCREEN_UV, raw);
	float air = raw <= 0.000001 ? 0.22 : 1.0 - exp(seen.z / seen.w / 55.0);
	float height = (INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).y;
	float low = raw <= 0.000001 ? 0.0 : haze.x * air * exp(-max(height, 0.0) / haze.y) * (0.35 + phase);
	ALBEDO = tint * (strength * light * phase * air + low);
}
