shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// People and vehicles in the puddles. The road already mirrors sky and houses, but from a picture that
// is taken once. This second pass follows the mirrored ray through what is on the screen, only where water stands.

#include "res://world/depth.gdshaderinc"
#include "res://materials/puddles.gdshaderinc"

uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D wear_texture : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 wind_xz = vec2(1.0, 0.0);
const int STEPS = 28;
const int REFINE = 4;
/// Metres that the first step covers, and how much longer each following one is.
const float FIRST = 0.09;
const float GROWS = 1.15;
/// The dark road under the water takes this much light away.
const vec3 MURKY = vec3(0.012, 0.011, 0.010);

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
}

/// How far the point lies behind what is seen there, in metres. uv: where that is on the screen.
float behind(vec3 point, mat4 projection, mat4 unprojection, out vec2 uv) {
	vec4 at = projection * vec4(point, 1.0);
	uv = at.xy / at.w * 0.5 + 0.5;
	vec4 seen = unprojection * clip(uv, textureLod(depth_texture, uv, 0.0).r);
	return seen.z / seen.w - point.z;
}

void fragment() {
	float water = facing.y < 0.7 ? 0.0 : water_at(dip_at(place.xz, texture(wear_texture, place.zx / 9.3 + 0.37).r));
	if (water < 0.02) {
		discard;
	}
	// The wind hardly moves it.
	float speed = length(wind_xz);
	vec2 along = wind_xz / max(speed, 0.001);
	vec2 across = vec2(-along.y, along.x);
	vec2 p = vec2(dot(place.xz, along), dot(place.xz, across));
	vec2 ripple = along * sin(p.x * 9.0 + p.y * 4.0 - TIME * 1.3)
			+ across * cos(p.y * 11.0 + p.x * 3.0 - TIME * 1.1);
	ripple *= 0.0035 * min(speed, 1.8);
	vec3 up = normalize(mat3(VIEW_MATRIX) * vec3(ripple.x, 1.0, ripple.y));
	vec3 view = normalize(VERTEX);
	vec3 ray = reflect(view, up);
	float stride = FIRST;
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float gone = 0.02 + stride * jitter;
	float before = 0.0;
	vec2 uv = SCREEN_UV;
	float found = 0.0;
	for (int i = 0; i < STEPS; i++) {
		float gap = behind(VERTEX + ray * gone, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, uv);
		if (uv.x < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
			break;
		}
		// Far behind something: the ray passes at its back.
		if (gap > 0.0 && gap < 0.5 + stride) {
			found = 1.0;
			break;
		}
		before = gone;
		stride *= GROWS;
		gone += stride;
	}
	if (found < 0.5) {
		discard;
	}
	float near = before;
	float far = gone;
	for (int i = 0; i < REFINE; i++) {
		float middle = (near + far) * 0.5;
		if (behind(VERTEX + ray * middle, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, uv) > 0.0) {
			far = middle;
		} else {
			near = middle;
		}
	}
	// Still far behind: the ray slips past the edge of somebody and does not touch them.
	if (behind(VERTEX + ray * far, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, uv) > 0.32) {
		discard;
	}
	// Water mirrors most at a flat angle.
	float mirrored = 0.10 + 0.90 * pow(1.0 - max(dot(-view, up), 0.0), 3.0);
	// Nothing ends abruptly at the edge of the screen.
	vec2 rim = smoothstep(vec2(0.0), vec2(0.05), uv) * smoothstep(vec2(0.0), vec2(0.05), 1.0 - uv);
	ALBEDO = MURKY + textureLod(screen_texture, uv, 0.0).rgb * mirrored;
	ALPHA = water * rim.x * rim.y;
}
