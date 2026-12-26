shader_type spatial;
// The canal at Harmoni: murky water with ripples that wander over each other and break up the sky it mirrors.

const vec3 MURKY = vec3(0.030, 0.042, 0.026);

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

/// Slope of one train of waves: direction, waves per metre, metres per second.
vec2 train(vec2 at, vec2 way, float tight, float pace) {
	return way * cos(dot(at, way) * tight + TIME * pace * tight + sin(dot(at, way.yx) * tight * 0.37) * 1.7);
}

void fragment() {
	vec2 slope = train(place.xz, vec2(0.8, 0.6), 2.1, 0.35) * 0.030 + train(place.xz, vec2(-0.5, 0.87), 3.7, 0.28) * 0.026
			+ train(place.xz, vec2(0.98, -0.2), 7.9, 0.22) * 0.022 + train(place.xz, vec2(0.3, -0.95), 13.3, 0.18) * 0.014;
	NORMAL = normalize((VIEW_MATRIX * vec4(-slope.x, 1.0, -slope.y, 0.0)).xyz);
	ALBEDO = MURKY;
	ROUGHNESS = 0.05;
	SPECULAR = 0.5;
}
