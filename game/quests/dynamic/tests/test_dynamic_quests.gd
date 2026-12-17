extends SceneTree
## Dynamic quest groundwork (docs/quests/DYNAMIC_QUESTS.md), headless, no Chronicle DLL needed:
##   DQ01  data: every goal and detector predicate in data/quests compiles against predicates.json
##   DQ02  shortage goal on world state: open -> progress 0.5 -> met, whoever filled the granary
##   DQ03  unknown facts never resolve a quest (three-valued all/any/not)
##   DQ04  feud variants: "A->B" opinion edges and "dead" rows bind to the Situation's two sides
##   DQ05  caravan: "0.6 * original" against the opening snapshot; "at goal" through a named symbol
##   DQ06  event.exists counts only events after the quest opened, with roles bound
##   DQ07  slot filling from real people: filters, exclusions, ascending ids, deterministic QST_Beat draws
##   DQ08  template preconditions on real templates: false rules out, strong traits add fit, prose is neutral
##   DQ09  frame choice: x0.25 for recent templates, content.dark_events = 0 removes dark templates
##   DQ10  approach credit: player Deed in the causal chain names the approach; moot; shared at 50 %
##   DQ11  Chronicle adapter (fake Chronicle): stock in days of need, traits by name, deeds by name, cargo
##   DQ12  PersonStore event rows: agent, roles, player flag
##   DQ13  tracker: open_goal from a Situation dict, check, credit; determinism; no raw RNG in the new files
##   godot --headless --path game --script res://quests/dynamic/tests/test_dynamic_quests.gd

const U := preload("res://people/tests/t_util.gd")
const Predicate := preload("res://quests/dynamic/quest_predicate.gd")
const Facts := preload("res://quests/dynamic/quest_world_facts.gd")
const Filler := preload("res://quests/dynamic/quest_slot_filler.gd")
const Credit := preload("res://quests/dynamic/quest_approach_credit.gd")
const Tracker := preload("res://quests/dynamic/quest_goal_tracker.gd")
const _DataRoot := preload("res://core/data_root.gd")
const E := preload("res://people/people_enums.gd")

const NEW_FILES := [
	"res://quests/dynamic/quest_predicate.gd",
	"res://quests/dynamic/quest_world_facts.gd",
	"res://quests/dynamic/quest_slot_filler.gd",
	"res://quests/dynamic/quest_approach_credit.gd",
	"res://quests/dynamic/quest_goal_tracker.gd",
]
const RAW_RNG := [r'(?<!\.)\brandi\s*\(', r'(?<!\.)\brandf\s*\(', r'(?<!\.)\brandi_range\s*\(',
	r'(?<!\.)\brandf_range\s*\(', r'\brandomize\s*\(', r'RandomNumberGenerator'] # lint-ignore


## A stand-in for the Chronicle GDExtension's read-only getters (same dict shapes as chronicle_gd.cpp).
class FakeChronicle:
	extends RefCounted
	const _E := preload("res://people/people_enums.gd")
	func get_tick() -> int:
		return 500
	func get_settlements() -> Array:
		return [{"id": 1001, "name": "Belorgard", "unrest": 0.25, "famine": true}]
	func prices(_sid: int) -> Dictionary:
		return {"goods": [
			{"index": 0, "tags": ["food", "staple"], "stock": 20.0, "demand": 150.0, "index_ratio": 1.8},
			{"index": 1, "tags": ["food"], "stock": 10.0, "demand": 75.0, "index_ratio": 1.2},
			{"index": 2, "tags": ["fuel"], "stock": 60.0, "demand": 60.0, "index_ratio": 1.0},
		]}
	func get_notables(_limit: int) -> Array:
		return [
			{"id": 31, "name": "Odo", "role": "merchant", "residence": 1001, "age": 44,
				"traits": PackedInt32Array([10, -20, -70, 65, 0, 30, 5, 0]), "spouse": 0},
			{"id": 12, "name": "Maud", "role": "official", "residence": 1001, "age": 38,
				"traits": PackedInt32Array([0, 40, 50, -10, 20, 0, 30, -5]), "spouse": 0},
		]
	func get_parties() -> Array:
		return [{"id": 77, "goal": 1001, "home": 1002, "cargo": PackedFloat32Array([4.0, 2.0, 1.0])}]
	func get_all_situations(_sid: int) -> Array:
		return [{"id": 9, "state_token": &"open"}]
	func events_since(_i: int, _imp: int, _major: bool) -> Array:
		return [
			{"id": 40, "tick": 480, "kind_token": &"deed", "deed_kind": _E.deed_kind(&"Trade"), "player_involved": true,
				"causes": PackedInt64Array([0, 0])},
			{"id": 41, "tick": 490, "kind_token": &"price_shock", "deed_kind": 0, "player_involved": false,
				"causes": PackedInt64Array([40, 0])},
		]


func _initialize() -> void:
	var u = U.new("dynamic_quests")
	var trk := Tracker.new()
	var loaded := trk.load_data()
	u.check(loaded, "data loads: predicates, approaches, situation kinds, M4 quest kinds", trk.load_errors)
	if not loaded:
		quit(u.finish())
		return
	var pred: Predicate = trk.predicate

	# ---- DQ01 every predicate in the data compiles
	var rows := trk.audit_all()
	var bad: Array = []
	var evaluable := 0
	var symbols := {}
	for r: Dictionary in rows:
		if not bool(r["ok"]):
			bad.append([r["source"], r["errors"]])
		if bool(r["evaluable"]):
			evaluable += 1
		for sname in r["symbols"]:
			symbols[sname] = true
	u.check(rows.size() >= 20, "DQ01 the audit sees every goal, variant and detector row", rows.size())
	u.check(bad.is_empty(), "DQ01 every predicate row compiles against predicates.json", bad)
	print("INFO DQ01 rows=%d evaluable_without_symbols=%d symbols=%s" % [rows.size(), evaluable, str(symbols.keys())])

	# ---- DQ02 shortage on world state
	var f0 := Facts.new()
	f0.tick = 1000
	f0.set_fact("settlement.stock", 1001, "food", 3.0)
	var g := trk.open_goal("shortage", {"$place": 1001, "$tag": "food"}, f0)
	u.check(bool(g["ok"]), "DQ02 shortage goal opens from quest_kinds_m4 relieve_shortage", [g.get("source"), g.get("errors"), g.get("missing_slots")])
	var f1: Facts = f0.duplicate_snapshot()
	var c0 := trk.check(g, f1)
	u.check(c0["state"] == "open" and is_equal_approx(float(c0["progress"]), 0.0), "DQ02 3 days of food: open, progress 0", c0)
	f1.set_fact("settlement.stock", 1001, "food", 5.5)
	var c1 := trk.check(g, f1)
	u.check(c1["state"] == "open" and is_equal_approx(float(c1["progress"]), 0.5), "DQ02 5.5 days: still open, halfway", c1)
	f1.set_fact("settlement.stock", 1001, "food", 8.0)
	u.check(trk.check(g, f1)["state"] == "met", "DQ02 8 days: met, by any method")
	var g_other := trk.open_goal("shortage", {"$place": 1001, "$tag": "fuel"}, f0)
	u.check(trk.check(g_other, f1)["state"] == "unknown", "DQ02 a tag the world has no figure for stays unknown, not met")

	# ---- DQ03 three-valued logic
	var f3 := Facts.new()
	f3.set_fact("site.threat", 5, null, 0.1)
	var any_node: Dictionary = pred.compile({"any": [
		{"field": "site.threat", "target": "$subject0", "cmp": "<", "value": 0.2},
		{"field": "faction.members", "target": "$subject1", "cmp": "<", "value": 2}]},
		{"$subject0": 5, "$subject1": 6})["node"]
	u.check(Predicate.evaluate(any_node, f3)["value"] == true, "DQ03 any: one true child is enough even beside an unknown")
	var all_node: Dictionary = pred.compile({"all": [
		{"field": "site.threat", "target": "$subject0", "cmp": "<", "value": 0.2},
		{"field": "faction.members", "target": "$subject1", "cmp": "<", "value": 2}]},
		{"$subject0": 5, "$subject1": 6})["node"]
	var ev_all := Predicate.evaluate(all_node, f3)
	u.check(ev_all["value"] == null and not (ev_all["unknown"] as Array).is_empty(), "DQ03 all with an unknown child is unknown, and says which fact is missing", ev_all)
	var not_node: Dictionary = pred.compile({"not": {"field": "site.threat", "target": "$subject0", "cmp": "<", "value": 0.2}}, {"$subject0": 5})["node"]
	u.check(Predicate.evaluate(not_node, f3)["value"] == false, "DQ03 not inverts a known value")
	var miss := pred.compile({"field": "site.threat", "target": "$subject0", "cmp": "<", "value": 0.2}, {})
	u.check(not bool(miss["ok"]) and "$subject0" in miss["missing_slots"], "DQ03 an unbound slot is reported, never guessed", miss["missing_slots"])
	var junk := pred.compile({"field": "site.colour", "cmp": "==", "value": 1}, {})
	u.check(not bool(junk["ok"]) and not (junk["errors"] as Array).is_empty(), "DQ03 a field outside predicates.json is an error", junk["errors"])
	var badcmp := pred.compile({"field": "site.threat", "target": 5, "cmp": "~", "value": 1}, {})
	u.check(not bool(badcmp["ok"]), "DQ03 a comparator outside predicates.json is an error")

	# ---- DQ04 feud
	var b4 := {"$subject0": 21, "$subject1": 22, "$place": 1001}
	var f4 := Facts.new()
	f4.set_fact("person.opinion_of", 21, 22, -60)
	f4.set_fact("person.opinion_of", 22, 21, 5)
	f4.set_fact("person.alive", 21, null, true)
	f4.set_fact("person.alive", 22, null, true)
	f4.set_fact("person.at", 21, null, 1001)
	f4.set_fact("person.at", 22, null, 1001)
	var peace := trk.open_goal("feud", b4, f4, "peace")
	u.check(bool(peace["ok"]) and peace["variant"] == "peace", "DQ04 end_feud 'peace' variant compiles with the two sides bound", [peace.get("errors"), peace.get("missing_slots")])
	u.check(trk.check(peace, f4)["state"] == "open", "DQ04 one side still hates the other: open")
	f4.set_fact("person.opinion_of", 21, 22, 0)
	u.check(trk.check(peace, f4)["state"] == "met", "DQ04 both edges at 0 or above: peace holds")
	var sit_feud: Dictionary = pred.compile(trk.situation_kinds["feud"]["resolves_when"], b4)
	u.check(bool(sit_feud["ok"]), "DQ04 the Situation's own resolves_when ('A->B') binds A and B to subjects 0 and 1", sit_feud["missing_slots"])
	var f4b := Facts.new()
	f4b.set_fact("person.opinion_of", 21, 22, -60)
	f4b.set_fact("person.opinion_of", 22, 21, -60)
	f4b.set_fact("person.alive", 21, null, true)
	f4b.set_fact("person.alive", 22, null, false)
	u.check(Predicate.holds(sit_feud["node"], f4b), "DQ04 one side dead also ends the feud (a 'dead' row)")

	# ---- DQ05 caravan, 'k * original' and the goal symbol
	var f5 := Facts.new()
	f5.tick = 2000
	f5.set_fact("party.cargo", 77, "food", 10.0)
	f5.set_fact("party.at", 77, null, 0)
	var g5 := trk.open_goal("caravan_missing", {"$subject0": 77, "$tag": "food", "$goal": 1001, "$giver": 12,
		"$cargo_items": 900}, f5)
	u.check(bool(g5["ok"]), "DQ05 recover_caravan goal opens", [g5.get("errors"), g5.get("missing_slots")])
	var f5b: Facts = f5.duplicate_snapshot()
	f5b.set_fact("party.cargo", 77, "food", 5.0)
	f5b.set_fact("item.holder", 900, null, 31)
	u.check(trk.check(g5, f5b)["state"] == "open", "DQ05 half the cargo, the items elsewhere, the party away: open")
	f5b.set_fact("party.cargo", 77, "food", 6.5)
	u.check(trk.check(g5, f5b)["state"] == "met", "DQ05 65 % of the opening cargo recovered: met (0.6 x original)")
	var sit5: Dictionary = pred.compile(trk.situation_kinds["caravan_missing"]["resolves_when"], {"$subject0": 77, "$tag": "food"})
	var f5c := Facts.new()
	f5c.set_fact("party.at", 77, null, 1001)
	f5c.set_fact("party.cargo", 77, "food", 0.0)
	u.check(Predicate.evaluate(sit5["node"], f5c)["value"] == null, "DQ05 'at goal' with no goal symbol: unknown")
	f5c.set_symbol("goal", 1001, 77)
	u.check(Predicate.holds(sit5["node"], f5c), "DQ05 'at goal' once the world names the party's goal: met")

	# ---- DQ06 event.exists after opening
	var f6 := Facts.new()
	f6.tick = 3000
	f6.add_event({"id": 1, "tick": 2900, "kind": "Deed", "tag": "Inform", "subkind": "kin_informed_of_fate", "roles": {"about": 45}})
	f6.set_fact("person.at", 45, null, 0)
	var g6 := trk.open_goal("missing_person", {"$subject0": 45, "$home": 1001, "$place": 1001}, f6)
	u.check(bool(g6["ok"]), "DQ06 find_missing goal opens", [g6.get("errors"), g6.get("missing_slots")])
	u.check(trk.check(g6, f6)["state"] == "open", "DQ06 news told before the quest opened does not count")
	var f6b: Facts = f6.duplicate_snapshot()
	f6b.tick = 3100
	f6b.add_event({"id": 2, "tick": 3050, "kind": "Deed", "tag": "Inform", "subkind": "kin_informed_of_fate", "roles": {"about": 99}})
	u.check(trk.check(g6, f6b)["state"] == "open", "DQ06 news about someone else does not count")
	f6b.add_event({"id": 3, "tick": 3060, "kind": "Deed", "tag": "Inform", "subkind": "kin_informed_of_fate", "roles": {"about": 45}})
	u.check(trk.check(g6, f6b)["state"] == "met", "DQ06 telling the kin after accepting: met")

	# ---- DQ07 slot filling
	var f7 := Facts.new()
	f7.add_person({"id": 31, "role": "merchant", "residence": 1001, "age": 44, "notable": true, "traits": {"greedy": 65, "honest": -70}})
	f7.add_person({"id": 12, "role": "official", "residence": 1001, "age": 38, "notable": true, "traits": {"greedy": 45, "honest": 50}})
	f7.add_person({"id": 18, "role": "merchant", "residence": 1002, "age": 50, "notable": true, "traits": {"greedy": 80}})
	f7.add_person({"id": 25, "role": "merchant", "residence": 1001, "age": 12, "notable": false, "traits": {"greedy": 90}})
	f7.add_person({"id": 27, "role": "farmer", "residence": 1001, "age": 30, "notable": false, "traits": {"greedy": 70}})
	f7.add_person({"id": 29, "role": "merchant", "residence": 1001, "age": 60, "notable": true, "alive": false, "traits": {"greedy": 70}})
	var fl := Filler.new(424242)
	var culprit := {"role": ["merchant", "official"], "trait": {"greedy": ">= 40"}, "same_settlement": "$place",
		"exclude": ["$giver"], "weight_traits": ["greedy"]}
	var fc := fl.filter_candidates(culprit, {"$place": 1001, "$giver": 12}, f7)
	u.check(_ints(fc["ids"]) == [31], "DQ07 hidden culprit: greedy merchant or official, same town, alive, adult, not the giver", fc)
	var fc2 := fl.filter_candidates(culprit, {"$place": 1001}, f7)
	u.check(_ints(fc2["ids"]) == [12, 31], "DQ07 candidates come in ascending id order", fc2["ids"])
	var bad_term := fl.filter_candidates({"colour": "red"}, {}, f7)
	u.check(not (bad_term["errors"] as Array).is_empty() and (bad_term["ids"] as Array).is_empty(), "DQ07 an unknown filter term is an error, not a silent match")
	var picks := {}
	var same := true
	for sid in range(1, 201):
		var p1 := fl.fill_slot(culprit, {"$place": 1001}, f7, sid, 7000, 1)
		var p2 := fl.fill_slot(culprit, {"$place": 1001}, f7, sid, 7000, 1)
		same = same and int(p1["id"]) == int(p2["id"])
		picks[int(p1["id"])] = int(picks.get(int(p1["id"]), 0)) + 1
	u.check(same, "DQ07 the same situation and tick always fill the same person")
	u.check(picks.size() == 2 and int(picks.get(31, 0)) > int(picks.get(12, 0)), "DQ07 both candidates get drawn across situations; the strong-trait one more often", picks)
	var filled := fl.fill_slots({"$culprit": culprit, "$witness": {"role": "farmer", "same_settlement": "$place"},
		"$prose": "a notable with a grudge"}, {"$place": 1001, "$giver": 12}, f7, 5, 7000)
	u.check(int(filled["bindings"].get("$culprit", 0)) == 31 and int(filled["bindings"].get("$witness", 0)) == 27
		and _strs(filled["failed"]) == ["$prose"], "DQ07 fill_slots fills structured slots and reports the prose one", filled)

	# ---- DQ08 preconditions on real templates
	var templates := Filler.templates_from_data(_DataRoot.load_json("quests/story_templates.json"), _DataRoot.load_json("quests/dark_templates.json"))
	u.check(templates.size() >= 39 and templates.has("lying_giver") and bool(templates.get("dawn_execution", {}).get("dark", false)),
		"DQ08 story and dark templates load; dark ones are marked", templates.size())
	var f8 := Facts.new()
	f8.add_person({"id": 50, "traits": {"honest": -50}})
	f8.add_person({"id": 51, "traits": {"honest": -75}})
	f8.add_person({"id": 52, "traits": {"honest": 10, "greedy": 0}})
	var lg: Dictionary = templates["lying_giver"]
	var fit_a := fl.template_fit(lg, {"$giver": 50}, f8)
	var fit_b := fl.template_fit(lg, {"$giver": 51}, f8)
	var fit_c := fl.template_fit(lg, {"$giver": 52}, f8)
	u.check(bool(fit_a["eligible"]) and is_equal_approx(float(fit_a["fit"]), 1.0), "DQ08 lying giver, honest -50: eligible, no strong-trait bonus", fit_a)
	u.check(bool(fit_b["eligible"]) and is_equal_approx(float(fit_b["fit"]), 1.5), "DQ08 honest -75: fit 1.5 (|t| >= 60)", fit_b)
	u.check(not bool(fit_c["eligible"]), "DQ08 an honest giver rules the lying-giver frame out", fit_c)
	var tpo := fl.template_fit(templates["third_party_opposes"], {"$giver": 50}, f8)
	u.check(bool(tpo["eligible"]) and int(tpo["unknown"]) == 1, "DQ08 a prose precondition neither rules out nor adds fit", tpo)
	var trap := fl.template_fit(templates["trap_reward"], {"$giver": 52}, f8)
	u.check(not bool(trap["eligible"]), "DQ08 trap_reward's 'any' of two traits: an honest, not greedy giver is ruled out", trap)

	# ---- DQ09 frame choice
	var debt_ids := Filler.templates_for(templates, "debt", "frame")
	u.check("lying_giver" in debt_ids and "dawn_execution" in debt_ids, "DQ09 frames for a debt include story and dark templates", debt_ids)
	var pick_dark_off := fl.select_frame(debt_ids, templates, {"$giver": 51}, f8, 3, 9000, [], 0.0)
	var dark_left := false
	for tid in pick_dark_off["candidates"]:
		dark_left = dark_left or bool(templates[tid].get("dark", false))
	u.check(not dark_left and not String(pick_dark_off["id"]).is_empty(), "DQ09 content.dark_events = 0: no dark template can be drawn", pick_dark_off["id"])
	var w_new := float(fl.template_fit(lg, {"$giver": 51}, f8, false)["weight"])
	var w_rec := float(fl.template_fit(lg, {"$giver": 51}, f8, true)["weight"])
	u.check(is_equal_approx(w_rec, w_new * 0.25), "DQ09 a template used here within 30 days weighs x0.25", [w_new, w_rec])
	var sel_a := fl.select_frame(debt_ids, templates, {"$giver": 51}, f8, 3, 9000)
	var sel_b := fl.select_frame(debt_ids, templates, {"$giver": 51}, f8, 3, 9000)
	u.check(sel_a["id"] == sel_b["id"], "DQ09 frame choice is deterministic", sel_a["id"])

	# ---- DQ10 approach credit
	var cr: Credit = trk.approach_credit
	u.check(cr.approaches_for_deed("Trade")[0] == "deliver" and cr.approaches_for_deed("Gift")[0] == "pay",
		"DQ10 a Deed's own approach first: Trade -> deliver, Gift -> pay", [cr.approaches_for_deed("Trade"), cr.approaches_for_deed("Gift")])
	u.check(cr.approaches_for_deed("Kill", ["site.threat"], ["fight"])[0] == "fight", "DQ10 Kill on a threat quest that suggests fighting: fight")
	u.check(cr.approaches_for_deed("Kill", [], [], "", "ambush")[0] == "ambush", "DQ10 kind+subkind: a Kill marked ambush is an ambush")
	var f10 := Facts.new()
	f10.add_event({"id": 100, "tick": 10, "kind": "Deed", "tag": "Trade", "deed": true, "actor": 7, "causes": []})
	f10.add_event({"id": 101, "tick": 11, "kind": "PriceShock", "causes": [100]})
	f10.add_event({"id": 102, "tick": 12, "kind": "SituationClosed", "causes": [101]})
	var fields_shortage := Credit.goal_fields(g["node"])
	var cred := trk.credit(g, 102, f10, [7])
	u.check(cred["outcome"] == "solved" and cred["approach"] == "deliver" and int(cred["hops"]) == 2 and int(cred["deed_event"]) == 100,
		"DQ10 the player's Trade two hops back solved the shortage: deliver", cred)
	u.check("settlement.stock" in fields_shortage, "DQ10 goal fields come from the compiled goal", fields_shortage)
	var cred_npc := trk.credit(g, 102, f10, [8])
	u.check(cred_npc["outcome"] == "moot", "DQ10 someone else's Trade: moot", cred_npc["outcome"])
	var cred_shared := trk.credit(g, 102, f10, [8], 0.6)
	u.check(cred_shared["outcome"] == "shared", "DQ10 no player Deed in the chain but 60 % of the way was theirs: shared")
	var f10b := Facts.new()
	f10b.add_event({"id": 1, "kind": "Deed", "tag": "Trade", "deed": true, "actor": 7, "causes": []})
	for i in range(2, 10):
		f10b.add_event({"id": i, "kind": "Chain", "causes": [i - 1]})
	u.check(trk.credit(g, 9, f10b, [7])["outcome"] == "moot", "DQ10 a Deed eight hops back is past the 6-hop walk: moot")
	u.check(trk.credit(g, 7, f10b, [7])["outcome"] == "solved", "DQ10 the same Deed six hops back counts")
	var f10c := Facts.new()
	f10c.add_event({"id": 1, "kind": "Deed", "tag": "Gift", "deed": true, "actor": 0, "player_involved": true, "causes": []})
	f10c.add_event({"id": 2, "kind": "DebtCollected", "causes": [1]})
	u.check(trk.credit(g, 2, f10c, [])["approach"] == "pay", "DQ10 Chronicle rows without an actor fall back to the player flag")

	# ---- DQ11 Chronicle adapter
	var fake := FakeChronicle.new()
	var fch := Facts.from_chronicle(fake, {"events_since_index": 0})
	u.check(fch.tick == 500, "DQ11 tick from the Chronicle")
	u.check(is_equal_approx(float(fch.get_fact("settlement.stock", 1001, "food")), 30.0 * 30.0 / 225.0),
		"DQ11 food stock in days of need = stock x 30 / monthly demand, summed over food goods", fch.get_fact("settlement.stock", 1001, "food"))
	u.check(is_equal_approx(float(fch.get_fact("settlement.price_ratio", 1001, "food")), 1.5), "DQ11 price ratio per tag")
	u.check(is_equal_approx(float(fch.get_fact("settlement.unrest", 1001, null)), 0.25), "DQ11 unrest")
	u.check(int(fch.get_person(31).get("traits", {}).get("honest", 0)) == -70 and int(fch.get_person(31)["traits"]["greedy"]) == 65,
		"DQ11 notables' traits by name in SIM_CONTRACT order", fch.get_person(31).get("traits"))
	u.check(_ints(fch.person_ids()) == [12, 31], "DQ11 people in ascending id order")
	u.check(String(fch.get_event(40).get("tag", "")) == "Trade" and bool(fch.get_event(40).get("deed", false)), "DQ11 deed kind index -> Deed name", fch.get_event(40))
	u.check(_ints(fch.get_event(41).get("causes", [])) == [40], "DQ11 causes keep only real event ids")
	u.check(String(fch.get_fact("situation.state", 9, null)) == "open", "DQ11 situation state token")
	u.check(is_equal_approx(float(fch.get_fact("party.cargo", 77, "food")), 6.0) and fch.resolve_symbol("goal", 77) == 1001,
		"DQ11 party cargo per tag and its goal symbol")
	u.check(fch.get_fact("party.at", 77, null) == null, "DQ11 a party's place is not guessed (left unknown)")

	# ---- DQ12 PersonStore rows
	var ps := Facts.person_store_event_row({"id": 900, "tick": 5, "kind": E.event_kind(&"Deed"), "deed_kind": E.deed_kind(&"Rescue"),
		"actors": [[7, E.R_AGENT], [45, E.R_VICTIM]], "causes": [0, 880], "flags": 0, "place": 1001}, [7])
	u.check(ps["kind"] == "Deed" and ps["tag"] == "Rescue" and int(ps["actor"]) == 7 and int(ps["roles"]["victim"]) == 45
		and _ints(ps["causes"]) == [880] and bool(ps["player_involved"]), "DQ12 PersonStore deed: name, agent, roles, causes, player", ps)
	var ps2 := Facts.person_store_event_row({"id": 901, "kind": E.event_kind(&"Deed"), "deed_kind": E.deed_kind(&"Theft"),
		"actors": [[8, E.R_AGENT]], "causes": [0, 0], "flags": E.E_PLAYER_INVOLVED}, [])
	u.check(bool(ps2["player_involved"]), "DQ12 the store's player flag is kept")

	# ---- DQ13 tracker from a Situation dict, determinism, no raw RNG
	var sit := {"id": 9, "kind_token": &"threat", "place": 1001, "subjects": PackedInt64Array([5]), "wanting": PackedInt64Array([12])}
	var bnd := Tracker.bindings_from_situation(sit)
	u.check(int(bnd.get("$subject0", 0)) == 5 and int(bnd.get("$giver", 0)) == 12 and int(bnd.get("$place", 0)) == 1001,
		"DQ13 Situation roles become slot bindings", bnd)
	var f13 := Facts.new()
	f13.set_fact("site.threat", 5, null, 0.7)
	var g13 := trk.open_goal("threat", bnd, f13)
	var f13b: Facts = f13.duplicate_snapshot()
	f13b.set_fact("site.threat", 5, null, 0.45)
	var mid := trk.check(g13, f13b)
	f13b.set_fact("site.threat", 5, null, 0.15)
	u.check(bool(g13["ok"]) and mid["state"] == "open" and is_equal_approx(float(mid["progress"]), 0.5)
		and trk.check(g13, f13b)["state"] == "met", "DQ13 clear_threat: 0.7 -> 0.45 is halfway; below 0.2 is met", mid)
	var lint_hits: Array = []
	for path: String in NEW_FILES:
		var src := FileAccess.get_file_as_string(path)
		for pat: String in RAW_RNG:
			var re := RegEx.new()
			re.compile(pat)
			if re.search(src) != null:
				lint_hits.append([path, pat])
	u.check(lint_hits.is_empty(), "DQ13 no unseeded RNG in the new files", lint_hits)
	quit(u.finish())


## Plain untyped copies, so typed arrays (Array[int], Array[String]) compare by value with literals.
static func _ints(a: Variant) -> Array:
	var out: Array = []
	for x in a:
		out.append(int(x))
	return out


static func _strs(a: Variant) -> Array:
	var out: Array = []
	for x in a:
		out.append(String(x))
	return out
