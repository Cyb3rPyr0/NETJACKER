extends RefCounted
## Sizes of the furniture and breakables of the later floors. Each model is named <floor>-<piece>.

const FLOORS: Dictionary = {
	"casino": preload("res://scripts/render/env/themes/casino.gd"),
	"transit": preload("res://scripts/render/env/themes/transit.gd"),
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
	"transit-tickets": Vector3(2.6, 2.2, 0.7),
	"transit-tickets2": Vector3(1.72, 2.2, 0.7),
	"transit-gates": Vector3(2.4, 1.05, 1.5),
	"transit-bench": Vector3(2.45, 1.0, 0.6),
	"transit-seats": Vector3(2.45, 1.15, 1.3),
	"transit-board": Vector3(2.8, 2.6, 0.6),
	"transit-holo": Vector3(2.0, 1.0, 2.0),
	"transit-vend": Vector3(2.0, 1.95, 0.8),
	"transit-lockers": Vector3(2.6, 2.05, 0.65),
	"transit-cafe": Vector3(3.1, 2.6, 1.6),
	"transit-carousel": Vector3(3.4, 1.0, 1.6),
	"transit-scanner": Vector3(3.4, 2.2, 0.95),
	"transit-clock": Vector3(0.9, 3.0, 0.9),
	"transit-power": Vector3(2.2, 2.0, 1.0),
	"transit-planter": Vector3(1.65, 1.0, 0.75),
	"transit-barrier": Vector3(2.3, 1.0, 0.35),
	"transit-unit": Vector3(2.6, 0.85, 1.0),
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
	"transit-case": {"solid": Vector3(0.65, 0.85, 0.5), "health": 2.0, "bits": ["red", "black", "chrome"]},
	"transit-cases": {"solid": Vector3(0.92, 0.85, 0.62), "health": 3.0, "bits": ["blue", "orange", "teal", "black"]},
	"transit-trolley": {"solid": Vector3(1.2, 1.05, 0.65), "health": 3.0, "bits": ["chrome", "purple", "green", "blue"]},
	"transit-parcels": {"solid": Vector3(1.05, 0.9, 0.65), "health": 3.0, "bits": ["cardboard", "orange", "white"]},
	"transit-bin": {"solid": Vector3(0.65, 1.0, 0.65), "health": 2.0, "bits": ["steel", "teal", "black"]},
	"transit-news": {"solid": Vector3(0.9, 1.2, 0.55), "health": 2.0, "bits": ["blue", "white", "orange"]},
	"transit-sign": {"solid": Vector3(0.72, 1.3, 0.5), "health": 2.0, "bits": ["black", "yellow", "chrome"]},
	"transit-crate": {"solid": Vector3(0.95, 0.78, 0.7), "health": 3.0, "bits": ["grey", "dark", "orange"]},
	"transit-table": {"solid": Vector3(0.75, 0.95, 0.75), "health": 2.0, "bits": ["brass", "chrome", "white"]},
	"transit-cell": {"solid": Vector3(0.7, 1.25, 0.7), "health": 2.0, "bits": ["red", "black", "yellow"], "blast": true, "fire": true},
}

## The later floor a model belongs to, or nothing.
static func floor_of(stem: String) -> String:
	var head := stem.get_slice("-", 0)
	return head if FLOORS.has(head) else ""
