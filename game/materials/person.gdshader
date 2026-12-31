shader_type spatial;
// Skin and clothes of one person. Light goes a little way into skin and comes out red, so faces have no hard edge between
// light and shade and ears glow when the sun is behind them. Clothes have fluff that catches the light at a low angle.
// The roughness texture holds roughness, skin and fluff in red, green and blue. Made by blender/realistic/paint.py.
// Vertex colour holds how much daylight reaches a spot, worked out in Blender.

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
/// Light that the bright road and the haze throw back into the shade, so faces stay readable.
uniform float fill = 0.0;

/// Colour of the shirt of this one person against that of the model, and how much of it shows. Clothes above the height in
/// metres only, so that trousers stay as they are.
instance uniform vec4 dye = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform float hem = 0.0;

/// How far around the edge of the shade each colour gets.
const vec3 THROUGH = vec3(0.42, 0.16, 0.09);
const vec3 BLOOD = vec3(1.0, 0.28, 0.14);

varying float skin;
varying float fluff;
varying float height;

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	vec3 kind = texture(roughness_texture, UV).rgb;
	vec3 color = albedo.rgb * texture(albedo_texture, UV).rgb;
	float shirt = dye.a * smoothstep(0.1, 0.3, kind.b) * (1.0 - kind.g) * smoothstep(hem - 0.015, hem + 0.015, height);
	color = mix(color, dot(color, vec3(0.21, 0.72, 0.07)) * dye.rgb, shirt);
	skin = kind.g;
	fluff = kind.b;
	ALBEDO = color * COLOR.rgb;
	// Preserve the oily lobe on skin without turning fabric or distant faces into glitter.
	ROUGHNESS = max(kind.r, mix(0.46, 0.31, skin));
	NORMAL_MAP_DEPTH = mix(0.92, 0.68, skin);
	SPECULAR = mix(0.35, 0.45, kind.g);
	NORMAL_MAP = texture(normal_texture, UV).rgb;
	// Seen flat on, skin sends back more of the light that came in around it.
	EMISSION = color * COLOR.rgb * fill * mix(vec3(1.0), vec3(1.25, 1.02, 0.92), kind.g);
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	vec3 around = THROUGH * skin;
	vec3 lit = clamp((vec3(facing) + around) / ((1.0 + around) * (1.0 + around)), 0.0, 1.0);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// The sun behind thin parts: ears, fingers, the wings of the nose.
	float behind = pow(clamp(dot(-LIGHT, VIEW), 0.0, 1.0), 3.0) * edge * edge * skin * 0.30;
	float sheen = fluff * edge * edge * edge * clamp(facing + 0.35, 0.0, 1.0) * 0.55;
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR / PI * (lit + BLOOD * behind + sheen);

	float n_l = clamp(facing, 0.0, 1.0);
	float n_v = max(dot(NORMAL, VIEW), 0.05);
	vec3 h = normalize(LIGHT + VIEW);
	float n_h = clamp(dot(NORMAL, h), 0.0, 1.0);
	float l_h = clamp(dot(LIGHT, h), 0.0, 1.0);
	// Skin shines twice: broadly, and sharper where it is oily.
	float a = ROUGHNESS * ROUGHNESS;
	float sharp = max(a * 0.45, 0.065);
	float d1 = a / (n_h * n_h * (a * a - 1.0) + 1.0);
	float d2 = sharp / (n_h * n_h * (sharp * sharp - 1.0) + 1.0);
	float shine = mix(d1 * d1, mix(d1 * d1, d2 * d2, 0.25), skin) / PI;
	float k = (ROUGHNESS + 1.0) * (ROUGHNESS + 1.0) * 0.125;
	float hidden = 0.25 / ((n_l * (1.0 - k) + k) * (n_v * (1.0 - k) + k));
	float mirror = 0.03 + 0.97 * pow(1.0 - l_h, 5.0);
	SPECULAR_LIGHT += ATTENUATION * LIGHT_COLOR * SPECULAR_AMOUNT * n_l * min(shine * hidden * mirror, 4.0);
}
