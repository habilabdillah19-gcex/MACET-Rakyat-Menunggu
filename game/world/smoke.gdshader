shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Puffs of smoke and dust. Each one is lit like a soft ball with the sun low behind it, and fades where it meets something solid,
// so it reads as a cloud with depth and not as a card.

#include "res://world/depth.gdshaderinc"

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
/// Points towards the sun, in the world.
uniform vec3 sun = vec3(-0.126, 0.259, -0.958);
uniform vec3 lit : source_color = vec3(1.0, 0.86, 0.68);
uniform vec3 shade : source_color = vec3(0.62, 0.63, 0.68);
/// Metres over which a puff fades out in front of a surface.
uniform float softness = 0.35;

varying vec2 turned;

void vertex() {
	float s = sin(INSTANCE_CUSTOM.x);
	float c = cos(INSTANCE_CUSTOM.x);
	float size = length(MODEL_MATRIX[0].xyz);
	vec2 corner = mat2(vec2(c, -s), vec2(s, c)) * VERTEX.xy * size;
	turned = corner / max(size, 0.0001) * 2.0;
	vec4 middle = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	POSITION = PROJECTION_MATRIX * (middle + vec4(corner, 0.0, 0.0));
	VERTEX = (inverse(MODELVIEW_MATRIX) * (middle + vec4(corner, 0.0, 0.0))).xyz;
}

void fragment() {
	vec4 puff = texture(albedo_texture, UV);
	vec3 ball = vec3(turned, sqrt(max(1.0 - dot(turned, turned), 0.0)));
	vec3 towards = normalize(mat3(VIEW_MATRIX) * sun);
	// Light wraps around, and shines through where the puff is thin.
	float wrapped = dot(ball, towards) * 0.5 + 0.5;
	float through = pow(max(dot(normalize(VERTEX), towards), 0.0), 6.0) * (1.0 - puff.a);
	ALBEDO = puff.rgb * COLOR.rgb * mix(shade, lit, wrapped) * (1.0 + 0.9 * through);
	vec4 behind = INV_PROJECTION_MATRIX * clip(SCREEN_UV, textureLod(depth_texture, SCREEN_UV, 0.0).r);
	float gap = VERTEX.z - behind.z / behind.w;
	ALPHA = puff.a * COLOR.a * clamp(gap / softness, 0.0, 1.0) * smoothstep(0.2, 0.9, -VERTEX.z);
}
