shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D rear_view : source_color, filter_linear;
void fragment() {
	vec2 reflected_uv = vec2(1.0 - UV.x, UV.y);
	vec3 image = texture(rear_view, reflected_uv).rgb;
	ALBEDO = image * vec3(0.92, 0.95, 0.97);
}
