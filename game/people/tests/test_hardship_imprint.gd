extends SceneTree
## Unit & live-Chronicle test for GAPS G-44 HardshipImprint (closed-form childhood hardship trait shifts &
## household-work skill nudges, Pillar P8 NPC-cheap).
##   godot --headless --path game --script res://people/tests/test_hardship_imprint.gd

var fails := 0
var checks := 0


func _ok(cond: bool, msg: String) -> void:
	checks += 1
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	HardshipImprint.clear_cache()
	var rules := HardshipImprint.load_rules()
	_ok(String(rules.get("format", "")) == "realm-hardship-imprint", "loaded data/progression/hardship_imprint.json")

	# 1. Synthetic childhood events inside [birth_year, birth_year + 14] vs outside window / other town.
	var events := [
		{"year": 12, "place": 100, "kind_token": "famine"},
		{"year": 18, "place": 100, "kind_token": "sacked"},
		{"year": 40, "place": 100, "kind_token": "plague"},   # outside childhood window (age 30)
		{"year": 14, "place": 200, "kind_token": "plague"},   # wrong settlement
	]
	var person := {
		"id": 9001,
		"birth_year": 10,
		"residence": 100,
		"household_good": "metal",
		"resource_yield_bp": {"metal": 15000},
		"traits": {"bold": 20, "kind": 10, "honest": 0, "greedy": 5, "pious": 0, "ambitious": 0, "loyal": 0, "hot": 0},
	}
	var a := HardshipImprint.evaluate(77, person, events)
	var b := HardshipImprint.evaluate(77, person, events)
	_ok(String(a["digest"]) == String(b["digest"]), "deterministic digest across identical runs (%s)" % String(a["digest"]).substr(0, 16))
	_ok("hungry_years" in (a["matched_hardships"] as Array) and "siege_child" in (a["matched_hardships"] as Array),
		"matched famine + sacked inside childhood window")
	_ok(not ("fever_winter" in (a["matched_hardships"] as Array)),
		"ignored out-of-window and other-settlement plagues")
	_ok(String(a["primary_imprint"]) == "imprint.hungry_years", "highest-weight imprint selected (hungry_years)")
	_ok(String(a["bark"]) != "", "deterministic bark produced: %s" % String(a["bark"]))

	# Bounded trait shifts: famine (+10 greedy, -6 bold, -3 kind) + siege (+8 bold, +6 hot, -5 kind, +4 loyal).
	var deltas: Dictionary = a["trait_deltas"]
	var adj: Dictionary = a["adjusted_traits"]
	_ok(int(deltas["greedy"]) == 10 and int(deltas["bold"]) == 2 and int(deltas["kind"]) == -8 and int(deltas["hot"]) == 6,
		"exact integer trait deltas (%s)" % str(deltas))
	_ok(int(adj["greedy"]) == 15 and int(adj["bold"]) == 22 and int(adj["kind"]) == 2,
		"adjusted traits applied cleanly (%s)" % str(adj))

	# Clamping check when stacking every hardship at once.
	var stacked_events := [
		{"year": 11, "place": 100, "kind_token": "famine"},
		{"year": 12, "place": 100, "kind_token": "drought"},
		{"year": 13, "place": 100, "kind_token": "caravan_lost"},
	]
	var stacked := HardshipImprint.evaluate(77, person, stacked_events)
	_ok(int((stacked["trait_deltas"] as Dictionary)["greedy"]) == 15,
		"stacked greedy delta clamped to +15 ceiling")

	# Household skill nudges with 1.5x local yield (metal: mining 8->12, smithing 6->9, athletics 3->5).
	var skills: Dictionary = a["skill_nudges"]
	_ok(int(skills.get("mining", 0)) == 12 and int(skills.get("smithing", 0)) == 9 and int(skills.get("athletics", 0)) == 5,
		"closed-form household skill nudges scaled by local yield (%s)" % str(skills))

	# Clean childhood -> zero shifts, empty bark.
	var quiet := HardshipImprint.evaluate(77, {"id": 9002, "birth_year": 10, "residence": 999, "household_good": "staple"}, events)
	_ok((quiet["matched_hardships"] as Array).is_empty() and String(quiet["bark"]) == "",
		"peaceful childhood yields zero imprints and empty bark")

	# Live Chronicle integration via get_poi_events()!
	var ch := Chronicle.new()
	ch.set_threads(2)
	var ok_w: bool = ch.create_with(DataRoot.preset_path("old_empire"), 1, DataRoot.schema_path(), {"world.size": "small", "world.generator": "v2"})
	_ok(ok_w, "live Chronicle v2 world created")
	ch.run_years(20)
	var h_before: String = ch.state_hash()
	var live_evs := HardshipImprint.events_from_chronicle(ch)
	_ok(live_evs.size() > 0, "extracted %d live Chronicle poi_events" % live_evs.size())
	var first_ev: Dictionary = live_evs[0]
	var live_person := {
		"id": 4242,
		"birth_year": int(first_ev["year"]) - 4,
		"residence": int(first_ev["place"]),
		"household_good": "tool",
		"traits": PackedInt32Array([10, 10, 10, 10, 10, 10, 10, 10]),
	}
	var live_res := HardshipImprint.evaluate(1, live_person, live_evs)
	_ok(ch.state_hash() == h_before, "live Chronicle hash 100% untouched by HardshipImprint")
	_ok(not (live_res["matched_hardships"] as Array).is_empty(),
		"live Chronicle event imprinted person (%s -> %s)" % [String(first_ev["kind_token"]), str(live_res["matched_hardships"])])

	print("HARDSHIP IMPRINT (G-44): %d checks, %d failed" % [checks, fails])
	quit(0 if fails == 0 else 1)
