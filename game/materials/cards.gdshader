shader_type spatial;
render_mode cull_disabled;
// Twigs, grass and fallen leaves: flat cards that are placed by the thousand in one go, see tools/scatter.gd.
// Every card brings its own picture out of a sheet of two by two, its own shade and the way its daylight comes from.

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
/// Metres that the tip moves in the wind.
uniform float sway = 0.0;
/// The wind of this moment, from Weather. 1 is a usual breeze.
uniform vec2 wind_xz = vec2(1.0, 0.6);
/// Colour of the sunlight that shines through.
uniform vec3 through : source_color = vec3(0.0);

void vertex() {
	// INSTANCE_CUSTOM: which picture, then the direction that this spot of the crown faces.
	float picture = floor(INSTANCE_CUSTOM.x * 3.999);
	UV = (UV + vec2(mod(picture, 2.0), floor(picture / 2.0))) * 0.5;
	NORMAL = normalize(INSTANCE_CUSTOM.yzw * 2.0 - 1.0);
	vec3 place = MODEL_MATRIX[3].xyz;
	float gust = sin(TIME * 1.1 + place.x * 0.23 + place.z * 0.17) + 0.5 * sin(TIME * 2.7 + place.x * 1.9 + place.y);
	VERTEX.xz += wind_xz * sway * (0.45 + 0.55 * gust) * (1.0 - UV2.y);
}

void fragment() {
	vec4 seen = texture(albedo_texture, UV);
	ALBEDO = seen.rgb * COLOR.rgb;
	ALPHA = seen.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(albedo_texture, 0));
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.75;
	SPECULAR = 0.12;
	BACKLIGHT = through * COLOR.r;
}
