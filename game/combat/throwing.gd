class_name Throwing
extends RefCounted
## Thrown weapons (stage four, round six): what flies, how it turns in the air, how it comes to rest. The numbers are
## the thing's own, in its row of weapons.json: `dmg` (the kind and the weight of the blow) and `throw` (a tap flicks it,
## `soft`; a hold throws it `hard`, overarm; `wind` is how much longer than the arm alone it takes to bring back).
##   id      its row
##   turn    how it goes through the air: &"none" point first, &"over" end over end about its middle, &"tumble" a stone
##   sticks  what it stays standing in: a javelin in earth and wood, a blade in wood; a stone in nothing
##   pose    the body's keys (RigStances throw_<pose>_*): a javelin from over the shoulder, the rest from behind the ear
##   loft    how many degrees above his look it is thrown at the most. What lies beyond that it does not reach.
##   work    what it does where it lands (ThrownWorks): &"net" wraps, &"fire" breaks and burns. Always thrown, never struck with

const ROWS := {
	"javelin": {"id": "wpn.thrown.javelin", "turn": &"none", "sticks": [&"earth", &"wood"], "pose": &"javelin", "mid": 0.10, "loft": 28.0},
	"throwing_axe": {"id": "wpn.thrown.axe", "turn": &"over", "sticks": [&"wood"], "pose": &"hand", "mid": 0.14, "turn_m": 3.4, "loft": 18.0},
	"throwing_knife": {"id": "wpn.thrown.knife", "turn": &"over", "sticks": [&"wood"], "pose": &"hand", "mid": 0.06, "turn_m": 2.6, "loft": 12.0},
	"sling_stone": {"id": "wpn.thrown.rock", "turn": &"tumble", "sticks": [], "pose": &"hand", "mid": 0.03, "turn_m": 1.7, "loft": 22.0},
	"casting_net": {"id": "wpn.thrown.net", "turn": &"none", "sticks": [], "pose": &"hand", "mid": 0.0, "loft": 34.0, "work": &"net"},
	"oil_flask": {"id": "wpn.thrown.flask", "turn": &"tumble", "sticks": [], "pose": &"hand", "mid": 0.08, "turn_m": 2.4, "loft": 40.0, "work": &"fire"},
}
const NEAR_M := 1.55             # a foe this near before him is struck with it, not thrown at: a tap, not a held throw
const STICK_MPS := 7.0
const BOUNCE := 0.22


static func model(item: Node) -> String:
	var m := GearHolds.model(item)
	return m if ROWS.has(m) else ""


static func row(name: String) -> Dictionary:
	return ROWS.get(name, {})


static func work(name: String) -> StringName:
	return row(name).get("work", &"")


## What the hero is told of it (theme words, weapons.json `nouns`): "" when there is nothing to say.
static func line(name: String, key: String) -> String:
	var n: Dictionary = (CombatData.file("themes/fantasy/combat/weapons.json").get("nouns", {}) as Dictionary).get(weapon_id(name), {})
	return String((n.get("lines", {}) as Dictionary).get(key, ""))


static func weapon_id(name: String) -> String:
	return String(row(name).get("id", ""))


## Its row of weapons.json.
static func data(name: String) -> Dictionary:
	return WeaponLoadoutController.get_weapon_entry(weapon_id(name))


## What a flick or the hard throw of it does: {speed_mps, damage, damage_type, poise, armor_pierce}. One the data has no
## `throw` for goes as the thrown family does (movesets.json).
static func force(name: String, hard: bool) -> Dictionary:
	var d := data(name)
	var dirs: Dictionary = (CombatData.combat("movesets").get("families", {}) as Dictionary).get("thrown", {}).get("directions", {})
	var fam: Dictionary = dirs.get("overhead" if hard else "right", {})
	var f: Dictionary = (d.get("throw", {}) as Dictionary).get("hard" if hard else "soft", {})
	var most := 0.0
	var total := 0.0
	var kind := "crush"
	for k: String in (d.get("dmg", {}) as Dictionary):
		var v := float(d.dmg[k])
		total += v
		if v > most:
			most = v
			kind = k
	return {"speed_mps": float(f.get("speed_mps", fam.get("speed_mps", 18.0))), "damage": total * float(f.get("dmg", fam.get("dmg", 1.0))),
		"damage_type": kind, "poise": float(f.get("poise", 16.0)), "armor_pierce": float(d.get("ap", 0.0))}


## The thing on its way from `from` at `vel`. `made`: how well it is made and of what, on its damage (1: plain iron).
static func missile(name: String, tier: String, hard: bool, from: Vector3, vel: Vector3, made: float, shooter: int) -> RangedArrowProjectile:
	var f := force(name, hard)
	var p := RangedArrowProjectile.create_launched(from, vel, name, tier, snappedf(float(f.damage) * made, 0.1), float(f.armor_pierce), shooter)
	p.damage_type = String(f.damage_type)
	p.poise = float(f.poise)
	return p


static func wind(name: String) -> float:
	return maxf(0.3, float((data(name).get("throw", {}) as Dictionary).get("wind", 1.0)))


## The way it leaves him: as solved for the mark, but never steeper than its loft over his look. (A mark out of reach was thrown
## at with 45 degrees, a knife too: he looked level, and bent back as if to dodge.)
static func lofted(vel: Vector3, look: Vector3, name: String) -> Vector3:
	var flat := Vector3(vel.x, 0.0, vel.z)
	var most := asin(clampf(look.normalized().y, -1.0, 1.0)) + deg_to_rad(float(row(name).get("loft", 45.0)))
	if flat.length_squared() < 1e-6 or atan2(vel.y, flat.length()) <= most or most >= PI * 0.5:
		return vel
	return (flat.normalized() * cos(most) + Vector3.UP * sin(most)) * vel.length()


## The thing as it flies: its point along +Z, its middle at the origin, so that it turns about its own weight.
static func flying(name: String, tier: String) -> Node3D:
	if work(name) == &"net":
		return NetCords.new()                     # it opens as it goes (NetCords.fly)
	var pivot := Node3D.new()
	var item := GearHolds.make(name, tier)
	var tip := item.get_node_or_null("Tip") as Node3D
	var along := tip.position.normalized() if tip != null and tip.position.length() > 0.02 else Vector3.UP
	var turn := Basis(Quaternion(along, Vector3.BACK))
	item.transform = Transform3D(turn, turn * (-along * float(row(name).get("mid", 0.0))))
	pivot.add_child(item)
	kindle_rag(name, item)
	return pivot


## The rag burns in a flask's neck.
static func kindle_rag(name: String, item: Node3D) -> void:
	if work(name) != &"fire":
		return
	var tip := item.get_node_or_null("Tip") as Node3D
	var rag := VoxelFlame.new()
	rag.name = "Rag"
	rag.size = 0.3
	rag.cubes = 6
	item.add_child(rag)
	rag.position = tip.position if tip != null else Vector3(0.0, 0.18, 0.0)


## Does it stay where it struck? `what`: the matter it met; `normal`: of that face; `dir`, `speed`: how it came.
static func stays(name: String, what: String, normal: Vector3, dir: Vector3, speed: float) -> bool:
	var into := -dir.dot(normal)
	if speed < STICK_MPS or into < 0.3:
		return false
	var matter := &"wood" if what in ["wood", "timber", "leather"] else &"earth" if normal.y > 0.5 and what in ["stone", "earth", "dirt", "grass", "soil", "sand", "snow", ""] else &"stone"
	return matter in (row(name).get("sticks", []) as Array)
