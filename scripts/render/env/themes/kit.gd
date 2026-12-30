extends RefCounted
## Sizes of the furniture and breakables of the later floors. Each model is named <floor>-<piece>.

const FLOORS: Dictionary = {
	"casino": preload("res://scripts/render/env/themes/casino.gd"),
}
const FITTINGS: Dictionary = {
	"casino-slots": Vector3(2.3, 2.2, 1.5),
	"casino-slots2": Vector3(1.55, 2.2, 1.5),
	"casino-island": Vector3(1.7, 2.7, 1.8),
	"casino-roulette": Vector3(2.6, 1.0, 1.3),
	"casino-cards": Vector3(2.5, 1.0, 1.6),
	"casino-dice": Vector3(2.8, 1.0, 1.4),
	"casino-bar": Vector3(3.0, 2.3, 1.5),
	"casino-wheel": Vector3(2.0, 2.6, 0.9),
	"casino-cage": Vector3(2.4, 2.4, 0.95),
	"casino-booth": Vector3(2.8, 1.1, 1.6),
	"casino-holo": Vector3(1.9, 1.2, 1.9),
	"casino-planter": Vector3(0.75, 1.6, 0.75),
	"casino-kiosk": Vector3(0.95, 2.0, 0.7),
	"casino-rope": Vector3(2.1, 1.0, 0.35),
}
const PROPS: Dictionary = {
	"casino-case": {"solid": Vector3(0.8, 0.58, 0.56), "health": 2.0, "bits": ["dark", "yellow", "chrome"]},
	"casino-cases": {"solid": Vector3(0.9, 0.92, 0.62), "health": 3.0, "bits": ["purple", "red", "yellow"]},
	"casino-chips": {"solid": Vector3(0.92, 0.9, 0.66), "health": 3.0, "bits": ["red", "blue", "yellow", "white"]},
	"casino-cart": {"solid": Vector3(0.9, 1.0, 0.56), "health": 2.0, "bits": ["yellow", "dark", "green"]},
	"casino-table": {"solid": Vector3(0.75, 0.95, 0.75), "health": 2.0, "bits": ["white", "yellow", "black"]},
	"casino-safe": {"solid": Vector3(0.8, 0.86, 0.72), "health": 3.0, "bits": ["teal", "grey", "yellow"]},
	"casino-gifts": {"solid": Vector3(1.0, 0.9, 0.7), "health": 3.0, "bits": ["purple", "teal", "red", "yellow"]},
	"casino-gold": {"solid": Vector3(1.0, 0.55, 0.72), "health": 3.0, "bits": ["yellow", "brass", "cardboard"]},
	"casino-coins": {"solid": Vector3(0.8, 0.85, 0.8), "health": 2.0, "bits": ["red", "yellow", "black"]},
	"casino-cell": {"solid": Vector3(0.65, 1.2, 0.65), "health": 2.0, "bits": ["red", "black", "yellow"], "blast": true, "fire": true},
}

## The later floor a model belongs to, or nothing.
static func floor_of(stem: String) -> String:
	var head := stem.get_slice("-", 0)
	return head if FLOORS.has(head) else ""
