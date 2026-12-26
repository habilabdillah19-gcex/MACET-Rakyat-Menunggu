class_name EffectDetail
extends RefCounted
## How much of an effect is worth drawing: what the player asked for, what the phone can do, and how near it is.

## Metres. Nearer than the first is drawn in full, further than the last not at all.
const NEAR := 10.0
const FAR := 26.0
const NOTHING := 48.0
const BY_QUALITY: Array[float] = [0.35, 0.7, 1.0]

## 0 to 1, from the settings.
var intensity := 1.0
## Index into Quality.NAMES.
var quality := 1
## What the frame governor leaves, 0 to 1.
var allowed := 1.0


func share(distance: float, seen := true) -> float:
	if not seen or distance > NOTHING:
		return 0.0
	var near := lerpf(1.0, 0.45, smoothstep(NEAR, FAR, distance)) * smoothstep(NOTHING, FAR, distance)
	return intensity * BY_QUALITY[quality] * allowed * near
