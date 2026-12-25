class_name Quality
extends RefCounted
## Quality presets. The values are starting points, not measured on a device yet.

const NAMES: Array[String] = ["Rendah", "Sedang", "Tinggi"]
const FPS: Array[int] = [30, 30, 60]
const SHADOW_METRES: Array[float] = [0.0, 50.0, 80.0]
const MSAA: Array[Viewport.MSAA] = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
## The street is drawn with at most this many pixels across, and the interface always sharp.
## Tablet screens have three times the pixels of a phone.
const STREET_PIXELS: Array[int] = [720, 1080, 1440]


static func apply(quality: int, viewport: Viewport, sun: DirectionalLight3D) -> void:
	Engine.max_fps = FPS[quality]
	sun.shadow_enabled = SHADOW_METRES[quality] > 0.0
	sun.directional_shadow_max_distance = maxf(SHADOW_METRES[quality], 1.0)
	viewport.msaa_3d = MSAA[quality]
	var across := DisplayServer.window_get_size().x
	viewport.scaling_3d_scale = clampf(STREET_PIXELS[quality] / float(maxi(across, 1)), 0.25, 1.0)
