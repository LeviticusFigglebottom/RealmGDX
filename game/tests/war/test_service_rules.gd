extends SceneTree
## Cloud U enlist: the rules of serving in a realm's host (ServiceTerms) and each slot's saved service (ServiceLog),
## with no world: seconds. The played proof is tests/war/test_enlist_journey.gd.
##   godot --headless --path game --script res://tests/war/test_service_rules.gd
## Planted faults (by hand, reverted; docs/cloud/u/ENLIST.md).

var _fails := 0
var _checks := 0


func _initialize() -> void:
	_run()
	print("service_rules: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)


func _ok(label: String, cond: bool, detail := "") -> void:
	_checks += 1
	if not cond:
		_fails += 1
	print("%s %s%s" % ["PASS" if cond else "FAIL", label, ("  (" + detail + ")") if detail != "" else ""])


func _run() -> void:
	# Pay: each rank above the last, in men and coin; the knob scales it and 0 stops it.
	var rs := ServiceTerms.ranks()
	var rising := rs.size() == 3
	for i in range(1, rs.size()):
		rising = rising and int(rs[i].wage_cp) > int(rs[i - 1].wage_cp) and int(rs[i].men) > int(rs[i - 1].men)
	_ok("PAY three ranks, each with a higher wage and more men beside him", rising, str(rs))
	_ok("PAY the knob scales the wage and the bounty, and 0 is no wage", ServiceTerms.wage(0, 2.0) == 2 * ServiceTerms.wage(0, 1.0)
		and ServiceTerms.bounty(7, 2.0) == 2 * ServiceTerms.bounty(7, 1.0) and ServiceTerms.wage(2, 0.0) == 0)
	_ok("PAY days due: none on the day, one a dawn, none past the term, never past the cap", ServiceTerms.days_due(10, 10, 17) == 0
		and ServiceTerms.days_due(10, 13, 17) == 3 and ServiceTerms.days_due(10, 40, 17) == 7
		and ServiceTerms.days_due(0, 400, 900) == int(ServiceTerms.doc().max_accrue_days))
	# Desertion never pays: for every term, the fine is above the bounty; the days still owed are never none.
	for t: Dictionary in ServiceTerms.terms_offered():
		var b := ServiceTerms.bounty(int(t.days), 1.0)
		_ok("DESERT the fine of a %d-day term is above its bounty" % int(t.days), ServiceTerms.desert_fine(b, 1.0) > b, "%d > %d" % [ServiceTerms.desert_fine(b, 1.0), b])
	_ok("DESERT days still to serve: what is left of the term, at least two", ServiceTerms.days_left(17, 12) == 5 and ServiceTerms.days_left(17, 16) == 2)
	# The line: only what WarTip counted, capped; a rank a battle at most.
	var over := ServiceTerms.battle_marks({"by_player": 9, "excess": 7}, true)
	var many := ServiceTerms.battle_marks({"by_player": 9, "excess": 0}, false)
	_ok("LINE kills above WarTip's cap give nothing, and one battle gives at most max_kills", int(over.kills) == 2 and int(many.kills) == int(ServiceTerms.sub("marks").max_kills),
		"%s %s" % [str(over), str(many)])
	_ok("LINE a lost battle stood gives less than one won", int(ServiceTerms.battle_marks({}, false).marks) < int(ServiceTerms.battle_marks({}, true).marks))
	_ok("LINE one battle never makes a footman a serjeant, and no battle makes nobody", ServiceTerms.risen(0, 99, 1) == 1 and ServiceTerms.risen(0, 99, 0) == 0
		and ServiceTerms.risen(1, 99, 1) == 1 and ServiceTerms.risen(2, 99, 9) == 2)
	_ok("CALL the drum gives at least an hour, more when the enemy is farther", ServiceTerms.notice_hours(0.4) == 1 and ServiceTerms.notice_hours(8.0) == 3)
	# The save: 64-bit ids through JSON text; per slot; a malformed section refused.
	var lg := ServiceLog.new()
	var st := lg.slot(0)
	var realm := (6 << 56) + 9007199254740993
	st.merge({"status": "serving", "realm": realm, "realm_name": "R", "rank": 1, "owed": 45, "marks": 6, "battles": 1, "end": 17, "roll": 11, "late": true,
		"call": {"army": realm + 2, "enemy": realm + 4, "due": 999}, "march": {"army": realm + 2, "enemy": realm + 4}, "called": {"a|b": 5},
		"notice": {"title": "t", "body": "b"}, "record": [{"realm_name": "Q", "day": 3, "how": "discharged", "rank": 2, "battles": 4}]}, true)
	var text := JSON.stringify(lg.to_dict(0))
	var lg2 := ServiceLog.new()
	var r := lg2.from_dict(0, JSON.parse_string(text))
	_ok("SAVE a service comes back whole through JSON, the 64-bit ids to the last digit", bool(r.ok) and lg2.slot(0) == st, "%s\n   %s" % [str(st), str(lg2.slot(0))])
	_ok("SAVE per slot: another slot has served nobody", lg2.to_dict(1).is_empty() and String(lg2.slot(1).status) == "")
	_ok("SAVE a malformed section is refused", not bool(lg2.from_dict(0, {"schema_version": 1, "status": "king"}).ok) and not bool(lg2.from_dict(0, {"schema_version": 9, "status": ""}).ok))
	_ok("SAVE an empty section is a slot that never served", bool(lg2.from_dict(0, {}).ok) and String(lg2.slot(0).status) == "")
	# Every rank, way out and fact has its words.
	var need: Array = ["rank.footman", "rank.file_leader", "rank.serjeant", "deserted.walk", "deserted.absent", "deserted.missed", "deserted.field", "charge", "prompt"]
	_ok("WORDS nothing the serjeant says is a bare key", need.all(func(k: String) -> bool: return ServiceTerms.words(k) != k))
