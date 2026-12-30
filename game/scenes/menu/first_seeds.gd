class_name FirstSeeds
extends RefCounted
## Cloud PR (QA AUDIT_8, section 3): the seed New Journey offers first for a world is one on which the world is what its card
## says. Everybody who types no seed and rolls none begins in it, so it is the world most people will ever see of that kind.
## Seeds and promises are data (data/config/first_seeds.json); nothing here changes a world, and any seed may be typed.

const PATH := "config/first_seeds.json"
const JK := preload("res://core/journey_knobs.gd")

static var _doc: Dictionary = {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var d: Variant = DataRoot.load_json(PATH)
		_doc = d if d is Dictionary else {}
	return _doc


static func row(preset: String) -> Dictionary:
	return (doc().get("worlds", {}) as Dictionary).get(preset, {}) as Dictionary


## The seed to offer for `preset`, 0 when it has none of its own (a mod's world).
static func seed_for(preset: String) -> int:
	return int(row(preset).get("seed", 0))


## What the Chronicle `ch` holds on this day for one whose home is the town `sid`; `ov`: the world's rules.
static func facts(ch: Object, sid: int, ov: Dictionary) -> Dictionary:
	var home := {}
	var peopled := 0                     # the rule for the greatest realm is a share of these, as the Chronicle counts it
	for s: Variant in ch.call(&"get_settlements"):
		peopled += int(int((s as Dictionary).get("population", 0)) > 0)
		if int((s as Dictionary).get("id", 0)) == sid:
			home = s
	var realm := {}
	var held := 0
	var most := 0
	var n := 0
	var all: Array = []
	for r: Variant in ch.call(&"get_realms"):
		var towns := int((r as Dictionary).get("settlements", 0))
		if not bool((r as Dictionary).get("alive", false)) or towns <= 0:
			continue
		all.append(r)
		n += 1
		held += towns
		most = maxi(most, towns)
		if int((r as Dictionary).get("id", 0)) == int(home.get("owner", 0)):
			realm = r
	return {"realms": n, "share": float(most) / float(maxi(1, peopled)), "towns": peopled, "share_may": float(ov.get("politics.max_realm_share", 0.85)),
		"rule": String(TownWorld.facts(n, realm, held, ov, all)["rule"]), "government": String(realm.get("government", "none")),
		"at_war": int(realm.get("wars", 0)) > 0, "home_people": int(home.get("population", 0)), "calm": TownFeast.trouble(home) == ""}


## Which promises of `preset` the facts break: [[name, what is, what was promised], ...]; [] when its card is true. The world's own
## rule for its greatest realm is one of them wherever that rule means anything (0.75: the Chronicle's Params::bounded).
static func broken(preset: String, f: Dictionary) -> Array:
	var out: Array = []
	if float(f["share_may"]) < 0.75 and roundi(float(f["share"]) * int(f["towns"])) > maxi(1, floori(float(f["share_may"]) * int(f["towns"]) + 0.01)):
		out.append(["share", snappedf(float(f["share"]), 0.01), f["share_may"]])
	var holds: Dictionary = row(preset).get("holds", {})
	for k: String in holds:
		var want: Variant = holds[k]
		var ok := false
		if want is bool:
			ok = bool(f[k]) == want
		elif (want as Array)[0] is String:
			ok = String(f[k]) in (want as Array)
		else:
			ok = float(f[k]) >= float(want[0]) and float(f[k]) <= float(want[1])
		if not ok:
			out.append([k, f[k], want])
	return out
