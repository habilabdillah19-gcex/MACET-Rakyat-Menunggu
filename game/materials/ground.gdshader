shader_type spatial;
// Everything that lies on the ground, laid out in metres so no surface needs its own UVs.
// Wear.png (stains, repaired patches, cracks) repeats at another size than the photo, which hides the tiling.

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D wear_texture : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float roughness : hint_range(0.0, 1.0) = 1.0;
uniform float tile = 4.0;
uniform float wear : hint_range(0.0, 1.0) = 1.0;
/// How much of the patches and cracks show: only on the road.
uniform float broken : hint_range(0.0, 1.0) = 0.0;
/// Paint on the road, and in alpha how well it has held. Must be a colour: OpenGL darkens a plain vec4.
uniform vec4 paint : source_color = vec4(0.0);

/// Dips deeper than this hold water. The shift decides where they lie.
const float PUDDLE = 0.80;
const vec2 PUDDLE_SHIFT = vec2(7.08, 41.56);

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
	// The photo lies along the world axes.
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

float chance(vec2 cell) {
	return fract(sin(dot(mod(cell, 97.0), vec2(12.9898, 78.233))) * 437.5453);
}

/// Smooth random hills, 0 to 1, one per unit.
float hills(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = p - cell;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(chance(cell), chance(cell + vec2(1.0, 0.0)), f.x),
			mix(chance(cell + vec2(0.0, 1.0)), chance(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	// Kerb stones have upright sides.
	vec2 at = place.xz + vec2(place.y) * step(abs(facing.y), 0.7);
	vec2 uv = at / tile;
	vec3 color = texture(albedo_texture, uv).rgb * albedo.rgb;
	// Single stones in the asphalt, seen only from nearby.
	float stone = texture(albedo_texture, uv * 3.1 + 0.4).g / max(textureLod(albedo_texture, uv, 9.0).g, 0.01);
	color *= mix(1.0, clamp(0.25 + 0.75 * stone, 0.4, 2.2), broken);
	vec3 far = texture(wear_texture, at / 37.0).rgb;
	vec3 near = texture(wear_texture, at.yx / 9.3 + 0.37).rgb;
	// Tyres leave dark tracks along the lanes: this street runs along x, the other one along z.
	float across = smoothstep(7.0, 10.0, at.y) + smoothstep(-31.0, -34.0, at.y);
	float track = mix(texture(wear_texture, vec2(at.x / 90.0, at.y / 14.0)).r, texture(wear_texture, vec2(at.y / 90.0, at.x / 14.0)).r, across);
	float stain = far.r * 0.5 + near.r * 0.25 + track * 0.25;
	color *= mix(1.0, 0.62 + 0.8 * stain, wear);
	// Dry dust gathers in some places.
	color = mix(color, vec3(0.105, 0.092, 0.078), wear * 0.34 * smoothstep(0.5, 0.95, near.r * 0.5 + far.r * 0.5));
	float patched = far.g * broken;
	float crack = max(far.b, near.b * 0.55) * broken;
	color *= (1.0 - 0.52 * patched) * (1.0 - 0.72 * crack);
	float rough = texture(roughness_texture, uv).g * roughness;
	// The oily middle of a lane shines a little.
	rough = clamp(rough - 0.16 * broken * (1.0 - track) - 0.1 * broken * near.r + 0.1 * patched, 0.2, 1.0);
	if (paint.a > 0.0) {
		float grain = dot(texture(albedo_texture, uv * 1.7).rgb, vec3(1.6));
		float left = smoothstep(0.0, 0.35, 0.12 + grain * 0.6 + near.r * 0.5 + far.r * 0.3 - (1.0 - paint.a) * 0.75);
		left *= 1.0 - 0.8 * crack;
		color = mix(color, paint.rgb * (0.62 + 0.45 * near.r) * mix(1.0, 0.75, far.r), left * 0.93);
	}
	// Water stands in shallow dips of the road, with a dark wet rim. It never rains: somebody washed the street.
	float dip = broken * (hills(at / vec2(5.2, 3.4) + PUDDLE_SHIFT) + 0.035 * (near.r - 0.5));
	float wet = smoothstep(PUDDLE - 0.06, PUDDLE, dip);
	float water = smoothstep(PUDDLE, PUDDLE + 0.015, dip) * step(0.7, abs(facing.y));
	color *= (1.0 - 0.45 * wet) * (1.0 - 0.45 * water);
	rough = mix(mix(rough, rough * 0.7, wet), 0.03, water);
	ALBEDO = color * COLOR.r;
	ROUGHNESS = rough;
	SPECULAR = mix(0.35, 0.5, water);
	NORMAL_MAP = texture(normal_texture, uv).rgb;
	NORMAL_MAP_DEPTH = mix(0.6, 0.02, water) * step(0.7, abs(facing.y));
}
