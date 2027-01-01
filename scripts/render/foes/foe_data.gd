extends RefCounted
## Stats and moves of every themed enemy. Distances in metres, times in seconds.
## move: chase, keep, circle, still. moves: [attack, reach, options].

const FOES: Dictionary = {
	"forge-hauler": {"hp": 6, "speed": 2.6, "r": 0.7, "move": "roam", "cost": 1.5, "cool": 0.7, "moves": [["slag", 99, {}]]},
	"forge-hammer": {"hp": 7, "speed": 2.2, "r": 0.75, "move": "chase", "cost": 1.7, "cool": 2.0, "heavy": true, "moves": [["slam", 4.0, {"reach": 5.5}]]},
	"forge-welder": {"hp": 4, "speed": 3.4, "r": 0.5, "move": "circle", "near": 2.6, "cost": 1.2, "cool": 1.8, "moves": [["spray", 3.6, {"reach": 4.0, "time": 1.2}]]},

	"market-vendor": {"hp": 6, "speed": 1.8, "r": 0.7, "move": "keep", "near": 6.0, "cost": 1.5, "cool": 2.2, "moves": [["burst", 11, {"n": 4, "look": "can", "speed": 8.0}]]},
	"market-courier": {"hp": 4, "speed": 3.2, "r": 0.5, "move": "keep", "near": 5.0, "cost": 1.2, "cool": 1.6, "moves": [["dash", 11, {"speed": 15.0, "len": 12.0}]]},
	"market-signboard": {"hp": 4, "speed": 2.2, "r": 0.55, "move": "keep", "near": 5.5, "cost": 1.2, "cool": 2.2, "moves": [["fan", 10, {"n": 5, "spread": 0.9, "flash": true, "look": "neon"}]]},
	"market-pickpocket": {"hp": 3, "speed": 5.0, "r": 0.4, "move": "chase", "cost": 1.0, "cool": 0.0, "touch": 0, "moves": [["steal", 1.2, {"take": 5, "flee": 8.0}]]},

	"vault-firewall": {"hp": 5, "speed": 2.0, "r": 0.6, "move": "guard", "cost": 1.7, "cool": 3.6, "turn": 4.0, "one": true, "moves": [["fan", 8, {"n": 3, "spread": 0.8, "look": "bit", "wind": 0.9, "speed": 5.5, "lock": 0.35}]]},
	"vault-coolant": {"hp": 5, "speed": 2.8, "r": 0.55, "move": "chase", "near": 2.4, "cost": 1.2, "cool": 2.0, "moves": [["spray", 3.8, {"reach": 4.2, "time": 1.6, "slow": 0.55, "dmg": 0}]]},
	"vault-crawler": {"hp": 4, "speed": 3.0, "r": 0.55, "move": "keep", "near": 7.0, "cost": 1.0, "cool": 1.0, "one": true, "link": true, "moves": [["burst", 10, {"n": 1, "look": "bit", "gap": 2.5}]]},
	"vault-turret": {"hp": 5, "speed": 0.0, "r": 0.55, "move": "still", "cost": 1.2, "cool": 2.0, "heavy": true, "moves": [["turret", 13, {"n": 5, "look": "bit", "speed": 8.5}]]},
	"vault-node": {"hp": 6, "speed": 0.0, "r": 0.6, "move": "still", "cost": 0, "cool": 9, "heavy": true, "touch": 0, "minion": true, "moves": []},

	"clinic-surgeon": {"hp": 5, "speed": 3.4, "r": 0.55, "move": "chase", "cost": 1.3, "cool": 1.6, "moves": [["lunge", 6.5, {}]]},
	"clinic-injector": {"hp": 3, "speed": 2.8, "r": 0.5, "move": "keep", "near": 6.5, "cost": 1.0, "cool": 2.0, "fly": true, "moves": [["burst", 11, {"n": 2, "look": "needle", "speed": 10.0, "slow": 0.7, "colour": Color("e0187a")}]]},
	"clinic-defib": {"hp": 5, "speed": 2.8, "r": 0.6, "move": "chase", "cost": 1.3, "cool": 2.2, "moves": [["pulse", 3.2, {"reach": 3.6}]]},
	"clinic-nurse": {"hp": 4, "speed": 3.0, "r": 0.5, "move": "keep", "near": 7.5, "cost": 1.0, "cool": 2.5, "fly": true, "one": true, "moves": [["heal", 99, {}]]},

	"undercity-rat": {"hp": 1, "speed": 4.6, "r": 0.3, "move": "chase", "cost": 0.4, "pack": 4, "cool": 1, "moves": []},
	"undercity-dredger": {"hp": 5, "speed": 1.8, "r": 0.65, "move": "keep", "near": 6.5, "cost": 1.4, "cool": 2.6, "moves": [["lob", 12, {"n": 2, "pool": 3.0}]]},
	"undercity-spawn": {"hp": 3, "speed": 4.4, "r": 0.4, "move": "chase", "cost": 0, "cool": 1, "minion": true, "moves": []},
	"undercity-worm": {"hp": 5, "speed": 4.5, "r": 0.55, "move": "chase", "cost": 1.4, "cool": 1.8, "moves": [["burrow", 99, {}]]},

	"transit-inspector": {"hp": 4, "speed": 2.6, "r": 0.5, "move": "keep", "near": 7.0, "cost": 1.2, "cool": 2.6, "moves": [["strike", 14, {}]]},
	"transit-mule": {"hp": 6, "speed": 2.4, "r": 0.65, "move": "keep", "near": 5.0, "cost": 1.5, "cool": 2.0, "moves": [["dash", 10, {"speed": 12.0, "len": 10.0, "drop": "case"}], ["lob", 10, {"n": 2, "drop": "case"}]]},
	"transit-guard": {"hp": 5, "speed": 2.0, "r": 0.75, "move": "chase", "cost": 1.7, "cool": 2.4, "heavy": true, "one": true, "guard": "front", "turn": 1.6, "moves": [["shove", 2.2, {}]]},
	"transit-runner": {"hp": 4, "speed": 3.4, "r": 0.55, "move": "keep", "near": 6.0, "cost": 1.2, "cool": 1.6, "fly": true, "moves": [["dash", 12, {"speed": 20.0, "len": 13.0, "rails": true, "wind": 0.8}]]},

	"casino-dealer": {"hp": 4, "speed": 2.6, "r": 0.5, "move": "keep", "near": 6.0, "cost": 1.2, "cool": 2.0, "moves": [["fan", 11, {"n": 5, "spread": 0.8, "look": "card", "waves": 2, "speed": 8.0}]]},
	"casino-slots": {"hp": 6, "speed": 1.8, "r": 0.6, "move": "keep", "near": 5.5, "cost": 1.5, "cool": 2.2, "heavy": true, "moves": [["slots", 12, {}]]},
	"casino-bouncer": {"hp": 8, "speed": 2.6, "r": 0.8, "move": "chase", "cost": 1.7, "cool": 2.0, "heavy": true, "moves": [["grab", 5.0, {}]]},
	"casino-chips": {"hp": 4, "speed": 3.2, "r": 0.5, "move": "chase", "cost": 1.3, "cool": 1, "split": ["casino-chip", 3], "moves": []},
	"casino-chip": {"hp": 1, "speed": 4.4, "r": 0.3, "move": "chase", "cost": 0, "cool": 1, "minion": true, "moves": []},

	"station-crawler": {"hp": 4, "speed": 3.6, "r": 0.55, "move": "clamp", "near": 6.0, "cost": 1.2, "cool": 1.8, "moves": [["burst", 12, {"n": 3, "look": "rivet", "speed": 10.0}]]},
	"station-orb": {"hp": 4, "speed": 2.4, "r": 0.6, "move": "chase", "near": 2.5, "cost": 1.3, "cool": 2.6, "fly": true, "moves": [["gravity", 6.0, {}]]},
	"station-rig": {"hp": 7, "speed": 2.2, "r": 0.75, "move": "keep", "near": 5.0, "cost": 1.8, "cool": 2.0, "heavy": true, "moves": [["dash", 12, {"speed": 12.0, "len": 14.0, "bore": true, "wind": 0.8}]]},

	"dojo-ronin": {"hp": 6, "speed": 3.0, "r": 0.55, "move": "chase", "near": 3.0, "cost": 1.5, "cool": 1.4, "guard": "parry", "moves": [["lunge", 7.0, {"len": 6.0}]]},
	"dojo-archer": {"hp": 4, "speed": 2.6, "r": 0.5, "move": "keep", "near": 8.0, "cost": 1.2, "cool": 2.2, "moves": [["arrow", 16, {}]]},
	"dojo-shinobi": {"hp": 4, "speed": 3.8, "r": 0.5, "move": "circle", "near": 5.0, "cost": 1.3, "cool": 1.8, "moves": [["cloak", 14, {}]]},
	"dojo-koi": {"hp": 4, "speed": 3.4, "r": 0.6, "move": "circle", "near": 5.5, "cost": 1.2, "cool": 1.8, "fly": true, "moves": [["fan", 12, {"n": 3, "spread": 0.6, "speed": 5.5, "look": "wisp", "curve": 0.5, "walk": true}]]},

	"plant-reject": {"hp": 5, "speed": 2.8, "r": 0.5, "move": "keep", "near": 6.0, "cost": 1.2, "cool": 1.8, "moves": [["burst", 11, {"n": 3, "look": "orb", "speed": 9.0}], ["fan", 9, {"n": 4, "spread": 0.7, "look": "rivet", "speed": 8.0}], ["lob", 8, {"n": 2}]]},
	"plant-blank": {"hp": 4, "speed": 3.6, "r": 0.48, "move": "chase", "cost": 1.2, "cool": 1.5, "moves": [["lunge", 6.0, {}], ["spray", 3.6, {"reach": 3.8, "time": 1.1}], ["shove", 2.4, {}]]},
	"plant-head": {"hp": 3, "speed": 3.4, "r": 0.45, "move": "circle", "near": 5.5, "cost": 1.0, "cool": 1.6, "fly": true, "moves": [["burst", 10, {"n": 2, "look": "bit", "speed": 10.0}], ["fan", 9, {"n": 3, "spread": 0.55, "look": "bit", "speed": 8.5}], ["dash", 8, {"speed": 14.0, "len": 8.0, "wind": 0.55}]]},
	"plant-press": {"hp": 7, "speed": 2.0, "r": 0.7, "move": "chase", "cost": 1.7, "cool": 2.0, "heavy": true, "moves": [["slam", 4.0, {"reach": 5.2}], ["shove", 2.6, {}], ["dash", 7, {"speed": 11.0, "len": 7.0, "wind": 0.7}]]},
}

## Who fights on each floor. "spider", "drone" and "laser" are the older models.
const FLOORS: Dictionary = {
	"forge": {"foes": ["spider", "drone", "laser", "forge-hauler", "forge-hammer", "forge-welder"], "boss": "forge-titan", "chief": "forge-hammer"},
	"market": {"foes": ["market-vendor", "market-courier", "market-signboard", "market-pickpocket"], "boss": "market-kingpin", "chief": "market-vendor"},
	"vault": {"foes": ["vault-firewall", "vault-coolant", "vault-crawler", "vault-turret"], "boss": "vault-mainframe", "chief": "vault-coolant"},
	"clinic": {"foes": ["drone", "clinic-surgeon", "clinic-injector", "clinic-defib", "clinic-nurse"], "boss": "clinic-chief", "chief": "clinic-surgeon"},
	"undercity": {"foes": ["spider", "undercity-rat", "undercity-dredger", "undercity-worm"], "boss": "undercity-leviathan", "chief": "undercity-dredger"},
	"transit": {"foes": ["transit-inspector", "transit-mule", "transit-guard", "transit-runner"], "boss": "transit-juggernaut", "chief": "transit-mule"},
	"casino": {"foes": ["casino-dealer", "casino-slots", "casino-bouncer", "casino-chips"], "boss": "casino-house", "chief": "casino-bouncer"},
	"station": {"foes": ["drone", "station-crawler", "station-orb", "station-rig"], "boss": "station-overseer", "chief": "station-rig"},
	"dojo": {"foes": ["dojo-ronin", "dojo-archer", "dojo-shinobi", "dojo-koi"], "boss": "dojo-shogun", "chief": "dojo-ronin"},
	"plant": {"foes": ["plant-reject", "plant-blank", "plant-head", "plant-press"], "boss": "plant-heap", "chief": "plant-press"},
}
const OLD_COST: Dictionary = {"spider": 0.8, "drone": 1.0, "laser": 1.6}
const BUDGET := 5.0
const CHIEF_HEALTH := 32.0

## How the run hardens with each floor after the first.
const HEALTH_STEP := 0.28
const BOSS_HEALTH_STEP := 0.25
## Extra half hearts on each enemy hit. Fractions add up over several hits.
const HURT_STEP := 0.18
const BUDGET_STEP := 0.25
const COOL_STEP := 0.03
const SHOT_STEP := 0.02
const PRICE_STEP := 0.15

## `depth` is 0 on the first floor.
static func health_scale(depth: int, boss: bool = false) -> float:
	return 1.0 + (BOSS_HEALTH_STEP if boss else HEALTH_STEP) * depth

static func hurt_extra(depth: int) -> float:
	return HURT_STEP * depth

static func budget_extra(depth: int) -> float:
	return BUDGET_STEP * depth

static func cool_scale(depth: int) -> float:
	return maxf(1.0 - COOL_STEP * depth, 0.7)

static func shot_scale(depth: int) -> float:
	return 1.0 + SHOT_STEP * depth

static func price_scale(depth: int) -> float:
	return 1.0 + PRICE_STEP * depth

static func cost(id: String) -> float:
	return OLD_COST.get(id, FOES.get(id, {}).get("cost", 1.0))

## Picks one room's fight.
static func pick(biome: String, rng: RandomNumberGenerator, extra: float = 0.0) -> Array[String]:
	var pool: Array = FLOORS.get(biome, FLOORS.forge).foes.duplicate()
	# Each room draws from part of the roster, so fights differ.
	var kinds := rng.randi_range(2, 3) + (1 if extra > 0.0 else 0)
	while pool.size() > kinds:
		pool.remove_at(rng.randi_range(0, pool.size() - 1))
	var out: Array[String] = []
	var left := BUDGET + extra
	var bag: Array = []
	var tries := 0
	while left > 0.5 and tries < 30:
		tries += 1
		if bag.is_empty():
			bag = pool.duplicate()
			for i in bag.size():
				var j := rng.randi_range(i, bag.size() - 1)
				var t = bag[i]; bag[i] = bag[j]; bag[j] = t
		var id: String = bag.pop_back()
		var d: Dictionary = FOES.get(id, {})
		if (d.get("one", false) or id in ["laser", "vault-turret", "market-pickpocket"]) and out.count(id) >= (2 if id == "vault-turret" else 1):
			continue
		# A boosted firewall drags a fight out.
		if (id == "vault-crawler" and out.has("vault-firewall")) or (id == "vault-firewall" and out.has("vault-crawler")):
			continue
		var n: int = d.get("pack", 1)
		if n > 1 and out.has(id):
			continue
		if cost(id) * n > left + 0.6:
			continue
		left -= cost(id) * n
		for i in n:
			out.append(id)
	if out.size() < 3:
		for id: String in FLOORS.get(biome, FLOORS.forge).foes:
			if not out.has(id) and not FOES.get(id, {}).has("pack"):
				out.append(id)
				if out.size() >= 3:
					break
	return out
