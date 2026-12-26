// Place of a depth in the camera's box. OpenGL counts it from -1 to 1, Vulkan from 0 to 1.
vec4 clip(vec2 uv, float depth) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return vec4(vec3(uv, depth) * 2.0 - 1.0, 1.0);
#else
	return vec4(uv * 2.0 - 1.0, depth, 1.0);
#endif
}
