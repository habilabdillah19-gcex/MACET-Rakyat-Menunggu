shader_type spatial;
// Bodywork: lacquer, glass and black plastic in one surface, with creases and gaps drawn by blender/realistic/panels.py,
// under rain streaks and road dust. The roughness texture holds roughness, glass and plastic in red, green and blue.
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

/// Metal flakes in the lacquer.
uniform float flake : hint_range(0.0, 1.0) = 0.0;
const float FLAKES_PER_METRE = 240.0;

const vec3 RUST = vec3(0.16, 0.055, 0.02);
const vec3 GLASS = vec3(0.010, 0.012, 0.013);
const vec3 PLASTIC = vec3(0.016, 0.016, 0.017);
const vec3 DUST = vec3(0.19, 0.145, 0.10);

varying vec3 local;
varying float height;

// Three random numbers for one cell.
vec3 scatter(vec3 cell) {
	cell = fract(cell * vec3(0.1031, 0.1030, 0.0973));
	cell += dot(cell, cell.yxz + 33.33);
	return fract((cell.xxy + cell.yxx) * cell.zyx);
}

void vertex() {
	local = VERTEX;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec3 kind = texture(roughness_texture, UV).rgb;
	vec3 color = texture(albedo_texture, UV).rgb * mix(mix(albedo.rgb, PLASTIC, kind.b), GLASS, kind.g);
	float along = (local.x + local.z) / stain_size;
	// Streaks run down: stretched along the height.
	float streak = texture(wear_texture, vec2(along * 1.3, local.y / stain_size * 0.22)).r;
	float cloud = texture(wear_texture, vec2(along, local.y / stain_size) * 0.8 + 0.31).r;
	float dirt = streak * 0.55 + cloud * 0.45;
	color *= 1.0 - stain * 0.75 * (1.0 - kind.g) * smoothstep(0.35, 0.9, dirt);
	float spots = texture(wear_texture, vec2(local.z + local.x * 0.6, local.y * 1.2) / 1.9 + 0.13).r;
	float bare = rust * smoothstep(0.80, 0.90, spots + 0.16 * (1.0 - smoothstep(0.2, 1.1, height)));
	color = mix(color, RUST * (0.6 + 0.8 * streak), bare);
	float low = 1.0 - smoothstep(dust.x, dust.y, height);
	float dusty = clamp(dust.z * (low * (0.45 + 0.9 * cloud) + stain * 0.18 * cloud), 0.0, 0.85);
	// Dust stays where no hand and no rain comes: in gaps, under edges, around the wheels.
	dusty = clamp(dusty + dust.z * 0.35 * (1.0 - smoothstep(0.3, 0.75, COLOR.r)) * (0.5 + cloud), 0.0, 0.85) * (1.0 - 0.75 * kind.g);
	color = mix(color, DUST, dusty);
	ALBEDO = color * COLOR.r;
	METALLIC = metallic * (1.0 - max(dusty, bare)) * (1.0 - max(kind.g, kind.b));
	// Broaden subpixel highlights at curved edges instead of sparkling in motion.
	vec3 spread = fwidth(NORMAL);
	float variance = min(0.075, dot(spread, spread) * 0.22);
	float base = mix(kind.r * roughness, 0.95, max(dusty, bare));
	ROUGHNESS = sqrt(min(1.0, base * base + variance));
	// Smooth lacquer and glass mirror the sky.
	SPECULAR = mix(mix(0.6, 0.4, smoothstep(0.1, 0.5, ROUGHNESS)), 0.5, kind.g) * COLOR.r;
	// A clear coat lies over the paint: a second, mirror-smooth layer that dust makes dull.
	CLEARCOAT = (1.0 - kind.g) * (1.0 - kind.b) * (1.0 - max(dusty, bare)) * COLOR.r;
	float coat = 0.085 + 0.30 * dirt * stain + 0.20 * dusty;
	CLEARCOAT_ROUGHNESS = sqrt(coat * coat + variance);
	if (flake > 0.0) {
		// Every flake lies a little askew, so single ones catch the sun. Flakes smaller than a pixel would only be
		// noise, so they melt into the paint.
		vec3 tilt = scatter(floor(local * FLAKES_PER_METRE)) - 0.5;
		float seen = flake * CLEARCOAT * (1.0 - smoothstep(0.35, 0.9, length(fwidth(local)) * FLAKES_PER_METRE));
		NORMAL = normalize(NORMAL + tilt * 0.08 * seen);
		METALLIC = mix(METALLIC, 0.6, seen * 0.3);
		ALBEDO += vec3(0.02, 0.022, 0.026) * seen * step(0.42, tilt.x);
	}
	NORMAL_MAP = texture(normal_texture, UV).rgb;
	NORMAL_MAP_DEPTH = normal_depth;
}
