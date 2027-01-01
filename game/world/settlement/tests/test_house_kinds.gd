extends SceneTree
## Cloud CT (the owner, 1 January: whatever is good must reach every town, of every people, by kinds that vary): ten peoples by eight uses, grown
## as a town grows them (settlement_rules.json: its homes by wealth, the form it gives a civic type).
##   HK1  every people has a house for every use, and it can be grown; printed: the table, the barest first (docs/cloud/ct/PEOPLES.md)
##   HK2  poor and rich of one people do not live in the same rooms: in the same form other kinds of pieces stand there
##   HK3  of six homes of one form, people and wealth no two are the same to the piece (what stands there, and where); and they are not one list
##        moved about: among six there are four lists or more; planted: one house asked for twice is found
##   HK4  a room for guests, for goods, for the smith is another room than a home: first the use, then the form
##   godot --headless --path game --script res://world/settlement/tests/test_house_kinds.gd -- [people=clanfolk,fenfolk]

const Craft := preload("res://world/grammar/voxel_craft.gd")
const PEOPLES: Array[String] = ["hearthfolk", "clanfolk", "fenfolk", "imperial", "fjordfolk", "wellfolk", "steppe_riders", "canopy_kin", "hedgefolk", "forgefolk"]
const USES := {"home": "", "inn": "inn", "smithy": "smithy", "shop": "apothecary", "temple": "temple", "hall": "council_hall", "keep": "palace", "store": "warehouse"}      # theme-lint: ok (ids of civic types)
const LOOSE := ["door", "timber_face", "half_timber", "wainscot", "panel", "mouse_hole", "cobweb", "stairs", "rail"]
const LAND := {"wellfolk": "desert_dunes", "canopy_kin": "jungle", "fjordfolk": "taiga", "fenfolk": "fen"}      # land: ok, each on ground of its own

var fails := 0
var craft := Craft.new()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, detail])
	fails += 0 if good else 1


func _initialize() -> void:
	_run.call_deferred()


## {kinds: {piece: n}, at: what stands where} of one house; {} when it cannot be grown.
func _grow(form: String, people: String, use: String, sd: int, wealth: int) -> Dictionary:
	var led := RoomPieces.new()
	var g: Dictionary = craft.grow_structure(form, sd, {"culture": people, "biome": String(LAND.get(people, "temperate_meadow")), "wealth": wealth,
		"rooms": RoomsSwitch.LIVED_IN if HouseFill.takes(form) else RoomsSwitch.OLD, "use": use, "pieces": led})
	if g.is_empty():
		return {}
	var kinds := {}
	var at: Array = []
	for p: Dictionary in led.list:
		if int(p["n"]) > 0 and String(p["kind"]) not in LOOSE:
			kinds[String(p["kind"])] = int(kinds.get(String(p["kind"]), 0)) + 1
			at.append("%s%s" % [p["kind"], p["lo"]])
	for r: Array in g["meta"].get("set", []):
		if String(r[0]) == "pegs":                           # what hangs there, a digit each
			kinds["pegs " + str(r[8])] = 1
			at.append("pegs %s" % str(r))
	at.sort()
	var keys := kinds.keys()
	keys.sort()
	return {"kinds": kinds, "list": str(keys.map(func(k: String) -> String: return "%s %d" % [k, kinds[k]])), "at": ",".join(at)}


## The forms this people's houses of `use` have: its homes at `wealth`, else the one it gives the civic type.
static func _forms(rules: Dictionary, people: String, use: String, wealth: int) -> Array:
	var own: Dictionary = rules[people]
	if use == "home":
		return ((own.get("homes", rules["default"]["homes"]) as Array)[wealth] as Array).filter(func(h: Array) -> bool: return float(h[1]) > 0.0).map(func(h: Array) -> String: return h[0])
	return [String((own.get("swap", {}) as Dictionary).get(USES[use], USES[use]))]


func _run() -> void:
	var only: PackedStringArray = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("people="):
			only = a.get_slice("=", 1).split(",")
	var rules := _rules(DataRoot.load_json("world/settlement_rules.json"))
	var none: Array = []
	var alike: Array = []
	var twins: Array = []
	var one_list: Array = []
	var no_use: Array = []
	var asked := 0
	for people: String in PEOPLES:
		if not only.is_empty() and people not in only:
			continue
		var home_lists := {}
		for use: String in USES:
			for form: String in _forms(rules, people, use, 1):
				var told := HouseFill.use_of(USES[use], "home" if use == "home" else "work") if HouseFill.takes(form) else "home"
				var by: Array = [0, 1, 3].map(func(w: int) -> Dictionary: return _grow(form, people, told, 211 + w, w))
				if by.any(func(g: Dictionary) -> bool: return g.is_empty()):
					none.append([people, use, form])
					continue
				print("ROW|%d|%s|%s|%s|%s|poor: %s|plain: %s|rich: %s" % [(by[1]["kinds"] as Dictionary).size(), people, use, form, "filled" if HouseFill.takes(form) else "its builder's", by[0]["list"], by[1]["list"], by[2]["list"]])
				if not HouseFill.takes(form):
					continue                                    # (the cottages and what its builder filled: ROOMS' own rows)
				asked += 1
				if (by[0]["kinds"] as Dictionary).keys().all(func(k: String) -> bool: return (by[2]["kinds"] as Dictionary).has(k)) and (by[2]["kinds"] as Dictionary).size() <= (by[0]["kinds"] as Dictionary).size():
					alike.append([people, use, form, by[0]["list"]])
				if use == "home":
					home_lists[form] = by[1]["list"]
					var at := {}
					var lists := {}
					for s in 6:
						var g2 := _grow(form, people, told, 307 + 17 * s, 1)
						at[g2["at"]] = s
						lists[g2["list"]] = s
					if at.size() < 6:
						twins.append([people, form, at.size()])
					if lists.size() < 4:
						one_list.append([people, form, lists.keys()])
				elif home_lists.get(form, "") == by[1]["list"]:
					no_use.append([people, use, form])
			await process_frame
	_ok("HK1", none.is_empty() and asked > 0, "every people has a house for every use (%d of them furnished by the table)" % asked, none)
	_ok("HK2", alike.is_empty(), "the poor's rooms are not the rich's", alike)
	_ok("HK3", twins.is_empty(), "no two of six homes are the same to the piece", twins)
	_ok("HK3", one_list.is_empty(), "... nor one list moved about", one_list)
	var twice := [0, 1].map(func(_i: int) -> String: return String(_grow("roundhouse", "clanfolk", "home", 307, 1)["at"]))
	_ok("HK3", twice[0] == twice[1], "PLANTED: one house asked for twice is found to be the same")
	_ok("HK4", no_use.is_empty(), "a house used for something is another room than a home", no_use)
	print("test_house_kinds: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)


## How each people builds, wherever the rules keep it.
static func _rules(of: Variant) -> Dictionary:
	if of is Dictionary:
		if (of as Dictionary).has("clanfolk") and (of["clanfolk"] as Variant) is Dictionary and (of["clanfolk"] as Dictionary).has("swap"):
			return of
		for v: Variant in (of as Dictionary).values():
			var r := _rules(v)
			if not r.is_empty():
				return r
	return {}
