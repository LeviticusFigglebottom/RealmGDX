extends SceneTree
## Cloud U: the rules of the people who bring the war to the ruler (WarMessenger), with no world: seconds. The played proof is
## tests/war/test_war_brought.gd, test_war_stay.gd and test_siege_town.gd.
##   godot --headless --path game --script res://tests/war/test_war_people.gd
## Planted faults (by hand, reverted): docs/cloud/u/WAR.md, "The people who bring it".

const H := 60

var _fails := 0
var _checks := 0


func _initialize() -> void:
	_run()
	print("war_people: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)


func _ok(label: String, cond: bool, detail := "") -> void:
	_checks += 1
	if not cond:
		_fails += 1
	print("%s %s%s" % ["PASS" if cond else "FAIL", label, ("  (" + detail + ")") if detail != "" else ""])


func _kinds(errands: Array) -> Array:
	var left := errands.duplicate()
	var out: Array = []
	while not left.is_empty():
		out.append(left.pop_at(WarMessenger.first(left)).kind)
	return out


func _run() -> void:
	var asked: Array = ["call", "terms", "word", "brought"].map(func(k: String) -> Dictionary: return {"kind": k, "key": k})
	_ok("ORDER the herald before the runner, the runner before the envoy, the rider last", _kinds(asked) == ["brought", "word", "terms", "call"], str(_kinds(asked)))
	_ok("ORDER of two of a kind the first asked comes first, and nobody comes for nothing", WarMessenger.first([{"kind": "call", "key": "a"}, {"kind": "call", "key": "b"}]) == 0 and WarMessenger.first([]) == -1)
	var t0 := 18 * H
	var march := (24 + 8) * H
	var herald := {"kind": "brought", "since": t0, "until": march}
	_ok("LATE a herald is waited for three hours, and not longer", not WarMessenger.is_late(herald, t0 + 2 * H) and WarMessenger.is_late(herald, t0 + 3 * H))
	var by_night := {"kind": "brought", "since": march - 90, "until": march}
	_ok("LATE and never into the last hour before the march, when his card would be stale", not WarMessenger.is_late(by_night, march - 61) and WarMessenger.is_late(by_night, march - 60))
	_ok("LATE also when he could not set out at all", WarMessenger.is_late({"kind": "brought", "since": 0, "until": march}, march - 60))
	var call := {"kind": "call", "since": 0, "until": t0 + 3 * 24 * H}
	_ok("LATE a league's call that nobody could bring opens by itself half a day before it lapses", not WarMessenger.is_late(call, t0 + 2 * 24 * H) and WarMessenger.is_late(call, t0 + 3 * 24 * H - 12 * H))
	_ok("LATE an envoy who has not set out yet is not late: terms have no last hour", not WarMessenger.is_late({"kind": "terms", "since": 0}, t0 + 99 * H))
	var ring := 7
	_ok("SIEGE through a ringed town only the besieger's own envoy", WarMessenger.let_in("terms", ring, ring) and not WarMessenger.let_in("terms", 8, ring)
		and not WarMessenger.let_in("word", 0, ring) and not WarMessenger.let_in("brought", ring, ring) and not WarMessenger.let_in("call", 8, ring))
	_ok("SIEGE on open roads everybody", WarMessenger.ROLES.keys().all(func(k: String) -> bool: return WarMessenger.let_in(k, 8, 0)))
	var missing: Array = []
	for k: String in WarMessenger.ROLES:
		for what: String in ["coming", "here", "prompt"]:
			var key := "%s.%s" % [WarMessenger.ROLES[k].words, what]
			if ValleyWarCampaign.words(key) == key:
				missing.append(key)
	_ok("WORDS each of them has his own in the theme", missing.is_empty(), str(missing))
	# The hour a man set out is saved with his card: a load does not start his time again.
	var lg := WarCampaignLog.new()
	(lg.slot(0)["cards"] as Array).append({"kind": "brought", "key": "1|2|3", "text": "news", "since": 77})
	var back := WarCampaignLog.new()
	back.from_dict(0, JSON.parse_string(JSON.stringify(lg.to_dict(0))))
	_ok("SAVE the card asked, its news and the hour its bringer set out", back.slot(0)["cards"] == lg.slot(0)["cards"], str(back.slot(0)["cards"]))
	(lg.slot(0)["cards"][0] as Dictionary).erase("since")
	back.from_dict(0, lg.to_dict(0))
	_ok("SAVE a card from before this rule loads as one nobody has set out with", int(back.slot(0)["cards"][0].since) == 0)
