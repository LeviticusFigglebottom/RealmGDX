extends SceneTree
## Dress follows the land and the weather (game/people/land_dress.gd, garb.json `climates` and `callings`). Headless, some seconds.
##   LD1  which land asks for what; a traveller is dressed for the colder of the two; today's snow and rain count
##   LD2  in the cold nobody of the ten peoples, no calling, man, woman or child, goes bare-legged, in sandals, without a cloak or a coat, in a straw hat
##   LD3  in the hot dry lands nobody wears fur; everybody has something on the head
##   LD4  without a climate nothing at all is changed; the check bites: the same people undressed for it fail LD2
##   LD5  a calling is known by its dress in every people, and keeps it in the cold
##   LD6  the factory dresses whoever comes without a climate of his own for the land the player is in
##   godot --headless --path game --script res://people/tests/test_land_dress.gd

const LandDress := preload("res://people/land_dress.gd")
const PEOPLES: Array[String] = ["hearthfolk", "fjordfolk", "wellfolk", "fenfolk", "canopy_kin", "forgefolk", "imperial", "clanfolk", "hedgefolk", "steppe_riders"]
const ROLES: Array[String] = ["commoner", "farmer", "fisher", "merchant", "healer", "woodcutter", "herder", "baker", "beggar"]
const WARM_OVER: Array[String] = ["fur_cloak", "cloak", "coat", "wrap_coat", "plaid"]
const LIGHT_HATS: Array[String] = ["", "straw", "leaf_hat", "headband", "kerchief", "coif", "brim", "cap", "feathers", "flowers"]

var _n := 0
var _bad := 0


func _ok(id: String, good: bool, what: String, detail := "") -> void:
	_n += 1
	_bad += int(not good)
	print("%s %s %s%s" % ["PASS" if good else "FAIL", id, what, "  [%s]" % detail if detail != "" else ""])


static func worn(culture: String, role: String, seed_v: int, more := {}) -> Dictionary:
	var p := {&"person_seed": seed_v, &"lineage_seed": seed_v + 1, &"culture": StringName(culture), &"role": StringName(role), &"wealth": &"common", &"sex": &"f" if seed_v % 2 == 1 else &"m", &"age_band": &"adult"}
	p.merge(more, true)
	var rd := NpcAssembler.build_rig_desc(NpcAssembler.look_for(p, {"culture": culture, "wealth": &"common", "variety": 1.0, "gore": "off"}))
	return FigureSpec.from_desc(rd, FigureOps.new())


static func bare(s: Dictionary) -> String:
	if String(s.get("over", "")) not in WARM_OVER:
		return "over '%s'" % s.get("over", "")
	if String(s.get("hat", "")) in LIGHT_HATS:
		return "hat '%s'" % s.get("hat", "")
	if bool(s.get("bare_legs", false)) or String(s.get("legs", "")) == "bare":
		return "bare legs"
	if String(s.get("feet", "")) in ["bare", "sandals"] or not (s.mats as Dictionary).has(&"boot"):
		return "feet"
	return ""


func _initialize() -> void:
	var cold := ["glacier", "tundra", "taiga", "alpine"].all(func(b: String) -> bool: return LandDress.of(b) == &"cold")
	var dry := ["desert_dunes", "oasis", "savanna", "badlands", "redrock_canyon"].all(func(b: String) -> bool: return LandDress.of(b) == &"dry")
	var mild := ["temperate_meadow", "fen", "jungle", "steppe", "coastal_cliffs"].all(func(b: String) -> bool: return LandDress.of(b) == &"")
	_ok("LD1", cold and dry and mild, "cold, dry and mild lands", "%s %s %s" % [cold, dry, mild])
	_ok("LD1", LandDress.of("desert_dunes", "glacier") == &"cold" and LandDress.of("glacier", "desert_dunes") == &"cold" and LandDress.of("desert_dunes", "temperate_meadow") == &"", "who crosses is dressed for the colder of the two")
	_ok("LD1", LandDress.of("temperate_meadow", "", {"snow": 0.8}) == &"cold" and LandDress.of("temperate_meadow", "", {"rain": 0.7}) == &"wet" and LandDress.of("temperate_meadow", "", {"snow": 0.1, "rain": 0.1}) == &"", "today's snow and rain")
	var why: Array = []
	var undressed := 0
	var hot: Array = []
	var changed := 0
	var n := 0
	for ci in PEOPLES.size():
		for ri in ROLES.size():
			for age: StringName in ([&"adult", &"child"] if ri < 2 else [&"adult"]):
				var sd := 900 + ci * 37 + ri * 5
				n += 1
				var c := worn(PEOPLES[ci], ROLES[ri], sd, {&"climate": &"cold", &"age_band": age})
				if bare(c) != "":
					why.append("%s %s %s: %s" % [PEOPLES[ci], ROLES[ri], age, bare(c)])
				var a := worn(PEOPLES[ci], ROLES[ri], sd, {&"age_band": age})
				undressed += int(bare(a) != "")
				var b := worn(PEOPLES[ci], ROLES[ri], sd, {&"age_band": age, &"climate": &"nowhere"})
				changed += int(JSON.stringify(a) != JSON.stringify(b))
				var d := worn(PEOPLES[ci], ROLES[ri], sd, {&"climate": &"dry", &"age_band": age})
				if String(d.get("over", "")) in ["fur_cloak", "cloak", "coat"] or String(d.get("hat", "")) in ["", "fur_cap", "fur_hat", "hood"]:
					hot.append("%s %s: %s, %s" % [PEOPLES[ci], ROLES[ri], d.get("over", ""), d.get("hat", "")])
	_ok("LD2", why.is_empty(), "%d people dressed for the cold" % n, "%d: %s" % [why.size(), "; ".join(why.slice(0, 8))])
	_ok("LD3", hot.is_empty(), "%d people dressed for the sun" % n, "%d: %s" % [hot.size(), "; ".join(hot.slice(0, 8))])
	_ok("LD4", changed == 0, "without a climate nothing is changed", str(changed))
	_ok("LD4", undressed > n / 2, "the check bites: as they were, they fail it", "%d of %d" % [undressed, n])
	var odd: Array = []
	for f: String in PEOPLES:
		var hermit := worn(f, "commoner", 77, {&"calling": &"hermit"})
		var pil := worn(f, "commoner", 77, {&"calling": &"pilgrim"})
		var pc := worn(f, "commoner", 77, {&"calling": &"pilgrim", &"climate": &"cold"})
		if String(hermit.garb) != "robe":
			odd.append(f + " hermit " + String(hermit.garb))
		if String(pil.hat) != "brim" or String(pil.over) != "cloak":
			odd.append("%s pilgrim %s, %s" % [f, pil.hat, pil.over])
		if String(pc.over) != "cloak":
			odd.append("%s pilgrim in the cold %s" % [f, pc.over])
	_ok("LD5", odd.is_empty(), "a hermit and a pilgrim are known in every people", "; ".join(odd.slice(0, 6)))
	var f := CrowdRigFactory.new(false)
	f.climate = &"cold"
	f.request("a", {&"person_seed": 5, &"culture": &"imperial"}, {"culture": "imperial"})
	f.request("b", {&"person_seed": 5, &"culture": &"imperial", &"climate": &"dry"}, {"culture": "imperial"})
	_ok("LD6", (f._ready["a"]["look"] as NpcLook).recipe.get(&"climate") == &"cold" and (f._ready["b"]["look"] as NpcLook).recipe.get(&"climate") == &"dry", "the factory's land, and his own before it")
	f.close()
	print("test_land_dress: %d/%d passed" % [_n - _bad, _n])
	quit(1 if _bad > 0 else 0)
