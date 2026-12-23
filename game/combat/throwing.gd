class_name Throwing
extends RefCounted
## Thrown weapons (stage four, round six): what flies, how it turns in the air, how it comes to rest. The numbers are
## movesets.json `thrown` (a tap flicks it, a hold throws it hard overarm); the damage is the weapon's own (weapons.json).
##   turn    how it goes through the air: &"none" point first, &"over" end over end about its middle, &"tumble" a stone
##   sticks  what it stays standing in: a javelin in earth and wood, a blade in wood; a stone in nothing
##   pose    the body's keys (RigStances throw_<pose>_*): a javelin from over the shoulder, the rest from behind the ear
## A flask and a net are thrown for what they do where they land, which nothing answers yet: they are struck with, as before.

const ROWS := {
	"javelin": {"turn": &"none", "sticks": [&"earth", &"wood"], "pose": &"javelin", "mid": 0.10},
	"throwing_axe": {"turn": &"over", "sticks": [&"wood"], "pose": &"hand", "mid": 0.14, "turn_m": 3.4},
	"throwing_knife": {"turn": &"over", "sticks": [&"wood"], "pose": &"hand", "mid": 0.06, "turn_m": 2.6},
	"sling_stone": {"turn": &"tumble", "sticks": [], "pose": &"hand", "mid": 0.03, "turn_m": 1.7},
}
const NEAR_M := 1.55             # a foe this near before him is struck with it, not thrown at: a tap, not a held throw
const STICK_MPS := 7.0
const BOUNCE := 0.22


static func model(item: Node) -> String:
	var m := GearHolds.model(item)
	return m if ROWS.has(m) else ""


static func row(name: String) -> Dictionary:
	return ROWS.get(name, {})


## How a missile hurts, by what flies: a stone (thrown or slung) bruises, an axe cuts, whatever has a point pierces.
static func dtype(variant: String) -> String:
	return "crush" if variant == "sling_stone" else "cut" if variant == "throwing_axe" else "pierce"


## What weapons.json gives a thing to throw is worth thrown; in the hand it strikes no harder than STRUCK (a javelin is no
## better spear than a spear). worth(): how many times the blow its throw is.
const STRUCK := 18.0
static func dealt(wrow: Dictionary) -> float:
	var sum := 0.0
	for k: String in wrow.get("dmg", {}):
		sum += float(wrow["dmg"][k])
	return sum


static func worth(weapon_id: String) -> float:
	var d := dealt(WeaponLoadoutController.get_weapon_entry(weapon_id))
	return d / clampf(d, 6.0, STRUCK) if d > 0.0 else 1.0


## {speed_mps, dmg, poise} of a flick or of the hard throw.
static func force(hard: bool) -> Dictionary:
	var dirs: Dictionary = (CombatData.combat("movesets").get("families", {}) as Dictionary).get("thrown", {}).get("directions", {})
	return dirs.get("overhead" if hard else "right", {"speed_mps": 24.0 if hard else 18.0, "dmg": 1.4 if hard else 1.0})


## The thing as it flies: its point along +Z, its middle at the origin, so that it turns about its own weight.
static func flying(name: String, tier: String) -> Node3D:
	var pivot := Node3D.new()
	var item := GearHolds.make(name, tier)
	var tip := item.get_node_or_null("Tip") as Node3D
	var along := tip.position.normalized() if tip != null and tip.position.length() > 0.02 else Vector3.UP
	var turn := Basis(Quaternion(along, Vector3.BACK))
	item.transform = Transform3D(turn, turn * (-along * float(row(name).get("mid", 0.0))))
	pivot.add_child(item)
	return pivot


## Does it stay where it struck? `what`: the matter it met; `normal`: of that face; `dir`, `speed`: how it came.
static func stays(name: String, what: String, normal: Vector3, dir: Vector3, speed: float) -> bool:
	var into := -dir.dot(normal)
	if speed < STICK_MPS or into < 0.3:
		return false
	var matter := &"wood" if what in ["wood", "timber", "leather"] else &"earth" if normal.y > 0.5 and what in ["stone", "earth", "dirt", "grass", "soil", "sand", "snow", ""] else &"stone"
	return matter in (row(name).get("sticks", []) as Array)
