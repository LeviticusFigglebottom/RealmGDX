extends SceneTree
## Cloud U (SPEC_LEDGER V154): a town's troubles told with their true reasons. Fast: worlds grown in the Chronicle alone; every town in
## trouble is asked about, and each answer is held against the Chronicle's own chain of causes; then a talk with a merchant and a farmer.
##   godot --headless --path game --script res://tests/war/test_town_reasons.gd
## Planted faults (by hand, reverted): the cause taken from another event -> TRUE; the realm's wars left out -> KINDS.

var _fails := 0
var _checks := 0


func _initialize() -> void:
	print("== why the carts have stopped ==")
	var kinds := {}
	var told := 0
	var with_cause := 0
	var can_have := 0
	var had := 0
	var wrong := 0
	var bad := 0
	var sample := ""
	for sd in range(1, 5):
		var ch: Object = ClassDB.instantiate("Chronicle")
		ch.call(&"set_threads", 2)
		ch.call(&"create_with", DataRoot.preset_path("old_empire"), sd, DataRoot.schema_path(), {"politics.model": "living", "economy.model": "living"})
		for years: int in [100, 7, 7, 7, 7]:          # the realm's founding first: its first towns have few troubles and no wars
			ch.call(&"run_years", years)
			for t: Dictionary in ch.call(&"get_settlements"):
				for r: Dictionary in TownReasons.rows(ch, int(t.id), told):
					told += 1
					kinds[String(r.kind)] = int(kinds.get(String(r.kind), 0)) + 1
					var why: Array = ch.call(&"why_events", int(r.event))
					# A jump of a price comes of a store that ran low over weeks, not of one event: the Chronicle links none to it (72 of
					# 72, GT6), and the teller says so. Of the troubles that do come of an event, most must have it.
					if String(r.kind) != "PriceShock":
						can_have += 1
						had += int(int(r.cause) != 0)
					if int(r.cause) != (int(why[1].id) if why.size() > 1 else 0):
						wrong += 1
					if int(r.cause) != 0:
						with_cause += 1
						if sample == "" or String(r.kind) == "WarDeclared":
							sample = String(r.text)
					if String(r.text).contains("%s") or String(r.text).contains("%d") or String(r.text).contains("reasons.") or String(r.text).length() < 30:
						bad += 1
						print("  bad: ", r.text)
	_ok("TRUE", "every reason told is the Chronicle's own cause", told > 30 and wrong == 0 and bad == 0, "%d told, %d with a cause, %d wrong, %d ill said" % [told, with_cause, wrong, bad])
	_ok("KINDS", "wars, lost carts and other troubles are all told, and most that can have a reason have one", kinds.size() >= 4 and kinds.has("WarDeclared") and had * 2 >= can_have, "%d of %d; %s" % [had, can_have, str(kinds)])
	print("  sample: ", sample)
	_ok("WHO", "a merchant and an innkeeper hear the news, a farmer in his field does not", TownReasons.knows("role.merchant", "") and TownReasons.knows("role.artisan", "tavern") and not TownReasons.knows("role.farmer", ""))
	print("town_reasons: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)


func _ok(gate: String, what: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s [%s] %s%s" % ["PASS" if ok else "FAIL", gate, what, "  (%s)" % detail if detail != "" else ""])
