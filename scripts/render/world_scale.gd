extends RefCounted
## Converts the existing 2D pixel speeds into the 3D room.
## Player radius is 16 pixels and the stand-in capsule radius is 0.35 metres.

const PIXELS_PER_METRE: float = 16.0 / 0.35

static func metres(pixels: float) -> float:
	return pixels / PIXELS_PER_METRE
