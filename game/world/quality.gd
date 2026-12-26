class_name Quality
extends RefCounted
## Quality presets. The values are starting points, not measured on a device yet.

const NAMES: Array[String] = ["Rendah", "Sedang", "Tinggi"]
const FPS: Array[int] = [30, 30, 60]
const SHADOW_METRES: Array[float] = [0.0, 48.0, 64.0]
## The low sun stretches every pixel of the shadow map four times along the road, so it needs many.
const SHADOW_PIXELS: Array[int] = [2048, 2048, 4096]
const MSAA: Array[Viewport.MSAA] = [Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X]
## The street is drawn with at most this many pixels across, and the interface always sharp.
## Tablet screens have three times the pixels of a phone.
const STREET_PIXELS: Array[int] = [900, 1440, 2160]


static func apply(quality: int, viewport: Viewport, sun: DirectionalLight3D) -> void:
	Engine.max_fps = FPS[quality]
	sun.shadow_enabled = SHADOW_METRES[quality] > 0.0
	sun.directional_shadow_max_distance = maxf(SHADOW_METRES[quality], 1.0)
	RenderingServer.directional_shadow_atlas_set_size(SHADOW_PIXELS[quality], true)
	viewport.msaa_3d = MSAA[quality]
	set_pixels(quality, viewport, 1.0)


## The 3D picture gets this share of the pixels that the quality allows.
static func set_pixels(quality: int, viewport: Viewport, share: float) -> void:
	var across := DisplayServer.window_get_size().x
	viewport.scaling_3d_scale = clampf(STREET_PIXELS[quality] / float(maxi(across, 1)), 0.25, 1.0) * share
