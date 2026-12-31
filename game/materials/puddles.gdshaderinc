// Where water stands in the dips of the road. The ground and what the water mirrors must agree about it.

/// Dips deeper than this hold water. The shift decides where they lie.
uniform float damp : hint_range(0.0, 1.0) = 0.0;
const float PUDDLE = 0.80;
const vec2 PUDDLE_SHIFT = vec2(7.08, 41.56);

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

/// How deep the road dips here. at: metres. rough: the fine stains there, 0 to 1, which fray the rim.
float dip_at(vec2 at, float rough) {
	return 0.16 * damp + hills(at / vec2(5.2, 3.4) + PUDDLE_SHIFT) + 0.035 * (rough - 0.5);
}

/// 1 where water stands.
float water_at(float dip) {
	return smoothstep(PUDDLE, PUDDLE + 0.015, dip);
}
