shader_type spatial;
// Walls, vehicles and poles: a clean colour or photo under rain streaks, with road dust low on the ground.
// Vertex colour holds how much daylight reaches a spot, worked out in Blender.

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D wear_texture : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float roughness : hint_range(0.0, 1.0) = 0.5;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float normal_depth = 0.0;
/// Metres that one stain map covers.
uniform float stain_size = 9.0;
uniform float stain : hint_range(0.0, 1.0) = 0.5;
/// Height in metres where the dust is thickest and where it ends, and how thick it is.
uniform vec3 dust = vec3(0.0, 3.0, 0.5);

/// Bare rusty spots where paint came off, mostly low on the body.
uniform float rust : hint_range(0.0, 1.0) = 0.0;

const vec3 RUST = vec3(0.16, 0.055, 0.02);
const vec3 DUST = vec3(0.19, 0.145, 0.10);

varying vec3 local;
varying float height;

void vertex() {
	local = VERTEX;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec3 color = texture(albedo_texture, UV).rgb * albedo.rgb;
	float along = (local.x + local.z) / stain_size;
	// Streaks run down: stretched along the height.
	float streak = texture(wear_texture, vec2(along * 1.3, local.y / stain_size * 0.22)).r;
	float cloud = texture(wear_texture, vec2(along, local.y / stain_size) * 0.8 + 0.31).r;
	float dirt = streak * 0.55 + cloud * 0.45;
	color *= 1.0 - stain * 0.75 * smoothstep(0.35, 0.9, dirt);
	float spots = texture(wear_texture, vec2(local.z + local.x * 0.6, local.y * 1.2) / 1.9 + 0.13).r;
	float bare = rust * smoothstep(0.80, 0.90, spots + 0.16 * (1.0 - smoothstep(0.2, 1.1, height)));
	color = mix(color, RUST * (0.6 + 0.8 * streak), bare);
	float low = 1.0 - smoothstep(dust.x, dust.y, height);
	float dusty = clamp(dust.z * (low * (0.45 + 0.9 * cloud) + stain * 0.18 * cloud), 0.0, 0.85);
	color = mix(color, DUST, dusty);
	ALBEDO = color * COLOR.r;
	METALLIC = metallic * (1.0 - max(dusty, bare));
	ROUGHNESS = mix(texture(roughness_texture, UV).g * roughness, 0.95, max(dusty, bare));
	// Smooth lacquer and glass mirror the sky.
	SPECULAR = mix(0.55, 0.4, smoothstep(0.1, 0.5, ROUGHNESS)) * COLOR.r;
	NORMAL_MAP = texture(normal_texture, UV).rgb;
	NORMAL_MAP_DEPTH = normal_depth;
}
