extends SceneTree
## Lane N tavern, the sums (docs/cloud/n/reach/tavern.md): what the Flagon's table gives and takes over thousands of
## rounds, on the family sim alone.
##   FAIR     dice and one-and-twenty played straight cost a man a little, never pay him
##   CUT      the house's share of a win is taken, never of a loss or a tie
##   SLEIGHT  a turned die shows its underside and never makes a throw worse; caught, the stake is lost
##   BOUND    a night of cheating as a beginner, with the chance of being seen, brings less than a day's honest work
##   CARDS    the hand settled is the hand shown; a hand drawn past twenty-one cannot go on; a round is played once
## Planted: N_TAVERN_PLANT=cut (a house that takes nothing and pays ties) must fail FAIR; =blind (nobody sees) BOUND.
## Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_tavern_unit.gd

const N := 6000
const HONEST_DAY := 166

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


## Mean result of a copper staked over `n` rounds of `call`.
func _mean(fam: FamilyHeirPetsSim, call: String, cut: int, sleight: String, first: int, n: int) -> float:
	var sum := 0
	for i in n:
		fam.ensure_slot(0)["coin_cp"] = 1000
		var rules := {"max_wager_cp": 100, "house_cut_pm": cut, "sleight": sleight}
		var r: Dictionary
		if call == "cards":
			r = fam.play_cards(0, 100, first + i, _draws(fam, first + i, sleight), 101, rules)
		else:
			r = fam.play_bone_dice(0, 100, call, first + i, 101, rules)
		if not bool(r["ok"]):
			_ok("RUN", "a round is played", false, str(r))
			return 0.0
		sum += int((r["round"] as Dictionary)["net_cp"])
	return float(sum) / float(n) / 100.0


## A sensible player's hand: he draws to sixteen; a peeper draws while the next card fits and he is under eighteen.
func _draws(fam: FamilyHeirPetsSim, round_id: int, sleight: String) -> int:
	var n := 2
	while n < FamilyHeirPetsSim.MAX_HAND:
		var t := FamilyHeirPetsSim.hand_total(fam.hand_of(0, 101, round_id, "player", n))
		if sleight == "unseen":
			if t + fam.card_of(0, 101, round_id, "player", n) > 21:
				break
		elif t >= 16:
			break
		n += 1
	return n


func _run() -> void:
	print("== lane N tavern: the sums of the table ==")
	var plant := OS.get_environment("N_TAVERN_PLANT")
	var fam := FamilyHeirPetsSim.new()
	fam.world_seed = 4242
	var tb: Dictionary = ValleyFamily.sec("table")
	var cut := int((tb["house"] as Dictionary)["cut_pm"])
	var means := {}
	var first := 1000
	for c: String in ["high", "low", "seven", "duel", "cards"]:
		means[c] = _mean(fam, c, cut, "", first, N)
		first += N
		var m := float(means[c]) + (0.2 if plant == "cut" else 0.0)
		_ok("FAIR", "%s, played straight, costs a little" % c, m > -0.3 and m < 0.03, "%.3f a copper" % m)

	_ok("CUT", "a win of 100 at 50 in the thousand is 95; a loss and a tie are whole",
		FamilyHeirPetsSim.less_cut(100, 50) == 95 and FamilyHeirPetsSim.less_cut(-100, 50) == -100 and FamilyHeirPetsSim.less_cut(0, 50) == 0)

	# The same rounds, straight and turned: a fresh sim each, so the dice are the same.
	var worse := 0
	var odd := 0
	for i in 500:
		for c: String in ["high", "low", "seven", "duel"]:
			var a := FamilyHeirPetsSim.new()
			var b := FamilyHeirPetsSim.new()
			for f: FamilyHeirPetsSim in [a, b]:
				f.world_seed = 77
				f.ensure_slot(0)["coin_cp"] = 1000
			var ra: Dictionary = a.play_bone_dice(0, 10, c, i, 101, {})["round"]
			var rb: Dictionary = b.play_bone_dice(0, 10, c, i, 101, {"sleight": "unseen"})["round"]
			if int(rb["net_cp"]) < int(ra["net_cp"]):
				worse += 1
			var da: Array = ra["dice"]
			var db: Array = rb["dice"]
			var turned := int(int(da[0]) != int(db[0])) + int(int(da[1]) != int(db[1]))
			if turned > 1 or (turned == 1 and not (int(da[0]) + int(db[0]) == 7 or int(da[1]) + int(db[1]) == 7)):
				odd += 1
	_ok("SLEIGHT", "one die at most is turned, to its underside, and never to his harm", worse == 0 and odd == 0, "worse %d, odd %d" % [worse, odd])
	fam.ensure_slot(0)["coin_cp"] = 1000
	var cr: Dictionary = fam.play_bone_dice(0, 25, "high", 900001, 101, {"sleight": "caught"})["round"]
	_ok("SLEIGHT", "caught, the stake is lost whatever fell", String(cr["outcome"]) == "caught" and int(cr["net_cp"]) == -25 and String(cr["sleight"]) == "caught")

	# BOUND: a beginner's night, four stakes of 25 (the house's limit), two pairs of eyes in the yard; seen, the night is over.
	var s: Dictionary = tb["sleight"]
	var best := -INF
	var best_c := ""
	for c: String in ["high", "seven", "duel", "cards"]:
		var up := _mean(fam, c, cut, "unseen", first, N)
		first += N
		var night := 0.0
		var alive := 1.0
		for i in 4:
			var seen := clampf(float(s["base"]) + 2.0 * float(s["per_eye"]) + i * float(s["per_try"]) + 25.0 * float(s["per_stake_cp"]), float(s["min"]), float(s["max"]))
			if plant == "blind":
				seen = 0.0
				up = 2.0
			night += alive * ((1.0 - seen) * up * 25.0 - seen * 25.0)
			alive *= 1.0 - seen
		print("    cheating at %s: %.2f a copper unseen, a night %.1f copper" % [c, up, night])
		if night > best:
			best = night
			best_c = c
	_ok("BOUND", "the best night of cheating stays under a third of an honest day", best > 0.0 and best < HONEST_DAY / 3.0, "%s %.1f of %d" % [best_c, best, HONEST_DAY])

	# CARDS
	var rid := 950000
	while FamilyHeirPetsSim.hand_total(fam.hand_of(0, 101, rid, "player", 3)) <= 21:
		rid += 1
	fam.ensure_slot(0)["coin_cp"] = 1000
	_ok("CARDS", "no fourth card on a hand past twenty-one", String(fam.play_cards(0, 5, rid, 4).get("error", "")) == "drew_past_the_end")
	var shown := fam.hand_of(0, 101, rid, "player", 3)
	var done: Dictionary = fam.play_cards(0, 5, rid, 3)
	_ok("CARDS", "the hand settled is the hand shown, and past twenty-one is lost", (done["round"] as Dictionary)["dice"] == shown
		and int((done["round"] as Dictionary)["net_cp"]) == -5)
	_ok("CARDS", "a round is played once", String(fam.play_cards(0, 5, rid, 3).get("error", "")) == "duplicate_round_replay")
	print("N_TAVERN_UNIT SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)
