extends SceneTree
## Cloud X friends (docs/cloud/x/companions.md; ledger P17 to P19): the rules alone, in seconds.
##   FR1  every reason to stay is given to the one it is true of, and only to them; a friend comes for nothing, the
##        greedy ask more, the loyal stay longer; the town's keepers never come, whatever they think of him
##   FR2  one of each group at a time, two of the town at most
##   FR3  the notes saved with the party come back as they were (as JSON gives them), a slot with none saves as before,
##        and a note that is no plain value is refused
##   FR4  who turns, and how: the honest who saw something, the greedy who owe nothing; the loyal never
##   FR5  everybody has something to ask for; a deed fits a wish by the companions' own matching
##   FR6  every pool of theirs has four lines or more (three for the one keeper who speaks it), none twice, no brace unfilled
##   FR7  planted fault: with the reasons ignored the smith leaves his forge
##   godot --headless --path game --script res://tests/life/test_friends_rules.gd

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _f(key: String, more := {}) -> Dictionary:
	return {"key": key, "age_band": "adult", "traits": [20, 10, 20, 0, 0, 10, 20, 10], "opinion": 200, "away": []}.merged(more, true)


func _why(key: String, more := {}) -> String:
	return String(ValleyFriends.answer(_f(key, more))["reason"])


func _keepers_stay() -> bool:
	for k: String in ValleyFriends.sec("keepers"):
		if bool(ValleyFriends.answer(_f(k, {"opinion": 1000}))["yes"]):
			return false
	return true


func _pools(v: Variant, path: String, out: Dictionary) -> void:
	if v is Array and not (v as Array).is_empty() and ((v as Array)[0] is String or ((v as Array)[0] is Dictionary and ((v as Array)[0] as Dictionary).has("t"))):
		out[path] = (v as Array).map(func(l: Variant) -> String: return String(LineMemory.norm(l)["t"]))
	elif v is Dictionary:
		for k: String in v:
			_pools(v[k], path + "." + k, out)
	elif v is Array:
		for i in (v as Array).size():
			_pools(v[i], "%s.%d" % [path, i], out)


func _run() -> void:
	var yes := ValleyFriends.answer(_f("vela_loom"))
	var friend := ValleyFriends.answer(_f("vela_loom", {"opinion": 500}))
	var greedy := ValleyFriends.answer(_f("vela_loom", {"traits": [20, 10, 20, 70, 0, 10, 20, 10]}))
	var loyal := ValleyFriends.answer(_f("vela_loom", {"traits": [20, 10, 20, 0, 0, 10, 70, 10]}))
	_gate("FR1", _keepers_stay() and _why("vela_loom", {"age_band": "elder"}) == "age" and _why("vela_loom", {"born": true}) == "born"
		and _why("vela_loom", {"expects": true}) == "expect" and _why("vela_loom", {"dead": "Edda"}) == "mourning" and _why("vela_loom", {"spouse": true}) == "spouse"
		and _why("vela_loom", {"traits": [-60, 0, 0, 0, 0, 0, 0, 0]}) == "fear" and _why("vela_loom", {"crime": "theft"}) == ""
		and _why("vela_loom", {"crime": "theft", "traits": [20, 0, 60, 0, 0, 0, 0, 0]}) == "crime" and _why("vela_loom", {"traits": [20, 0, 0, 0, 0, -70, 0, 0]}) == "content"
		and _why("vela_loom", {"party_full": true}) == "party_full" and bool(yes["yes"]) and int(yes["wage"]) > 0 and bool(friend["free"]) and int(friend["wage"]) == 0
		and int(greedy["wage"]) > int(yes["wage"]) and int(loyal["days"]) > int(yes["days"]), "a yes with terms, or the reason that is true of them",
		"%s | %s | %s" % [str(yes), str(friend), str(greedy)])
	_gate("FR2", _why("vela_loom", {"away": ["trader"]}) == "group" and _why("vela_loom", {"away": ["guard"]}) == "" and _why("vela_loom", {"away": ["guard", "hand"]}) == "away_max",
		"one of each group at a time, two of the town at most")

	var cp := CompanionParty.new(7)
	cp.register_slot(0)
	var bare := JSON.stringify(cp.to_slot_save_dict(0))
	cp.recruit_companion(0, "comp_alden", 0)
	cp.recruit_companion(0, "comp_vespera", 0)
	cp.note_member(0, "comp_vespera", "grudge", {"n": 3, "stage": 2, "day": 9, "due": 14520, "how": "purse"})
	cp.heart(0, true).merge({"wish": {"cid": "comp_alden", "id": "bread", "day": 3, "yes": true, "due": 6, "line": "x"}, "saw": {"comp_alden": [72057594037928001]}})
	var sd := cp.to_slot_save_dict(0)
	var cp2 := CompanionParty.new(7)
	var r := cp2.from_slot_save_dict(0, sd.duplicate(true))
	var fl := cp.to_slot_save_dict(0)
	(fl["heart"]["wish"] as Dictionary)["due"] = 6.0
	var cp3 := CompanionParty.new(7)
	var r3 := cp3.from_slot_save_dict(0, fl)
	(fl["heart"] as Dictionary)["bad"] = Vector3.ONE
	var r4 := CompanionParty.new(7).from_slot_save_dict(0, fl)
	_gate("FR3", bool(r["ok"]) and cp2.slot_hash(0) == cp.slot_hash(0) and bool(r3["ok"]) and cp3.slot_hash(0) == cp.slot_hash(0) and not bool(r4["ok"]) and not bare.contains("heart"),
		"the notes are saved and read back whole; a slot without them saves as before; a bad one is refused", "%s | %s" % [str(r.get("error", "")), str(r4.get("error", ""))])

	var cat := cp.catalog
	_gate("FR4", ValleyCompanionHeart.way(cat["comp_vespera"]["traits"], true) == "purse" and ValleyCompanionHeart.way(cat["comp_maren"]["traits"], true) == "watch"
		and ValleyCompanionHeart.way(cat["comp_maren"]["traits"], false) == "" and ValleyCompanionHeart.way(cat["comp_alden"]["traits"], true) == ""
		and ValleyCompanionHeart.way(cat["comp_bram"]["traits"], true) == "", "the greedy take, the honest tell what they saw, the loyal only leave")

	var asks := true
	var said := ""
	for cid: String in cat:
		var f := ValleyCompanionHeart.fitting(cat[cid]["traits"])
		asks = asks and f.size() >= 2
		said += "%s %s; " % [cid, str(f)]
	_gate("FR5", asks and "purse" in ValleyCompanionHeart.fitting(cat["comp_vespera"]["traits"]) and not "purse" in ValleyCompanionHeart.fitting(cat["comp_alden"]["traits"])
		and ValleyCompanionHeart.deed_fits(["Kill:bandit"], "Kill", "bandit_captain") and not ValleyCompanionHeart.deed_fits(["Kill:bandit"], "Kill", "neighbour")
		and not ValleyCompanionHeart.deed_fits(["Gift"], "Theft", ""), "everybody has two things or more to ask for, by their nature", said)

	var pools := {}
	_pools(ValleyFriends.doc(), "", pools)
	var bad: Array = []
	var known := ["{name}", "{first}", "{post}", "{wage}", "{days}", "{minder}", "{other}", "{coin}", "{what}", "{left}", "{dead}", "{short}"]
	var mouths := {}
	for p: String in pools:
		if p.ends_with(".deeds"):
			continue
		var lines: Array = pools[p]
		if lines.size() < (3 if p.begins_with(".keepers") else 4):
			bad.append("%s has %d" % [p, lines.size()])
		for l: String in lines:
			var rest := l
			for k: String in known:
				rest = rest.replace(k, "")
			if rest.contains("{") or rest.contains("%"):
				bad.append("%s: %s" % [p, l])
			if mouths.has(l):
				bad.append("twice: " + l)
			mouths[l] = true
	_gate("FR6", bad.is_empty() and pools.size() > 60, "every pool has its four lines, none said by two", "%d pools, %d lines %s" % [pools.size(), mouths.size(), str(bad.slice(0, 6))])

	ValleyFriends.planted_no_reasons = true
	var red := _keepers_stay()
	ValleyFriends.planted_no_reasons = false
	_gate("FR7", not red and _keepers_stay(), "planted fault: with the reasons ignored the smith leaves his forge")
	print("FRIENDS RULES: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
