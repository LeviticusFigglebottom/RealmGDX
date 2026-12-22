extends SceneTree
## Cloud CT: the arena part's pure rules (TownArena), headless, no world: the bill, the book, the results, the
## player's duel, the title and its save, and planted faults in betting.
##   XDG_DATA_HOME="$(mktemp -d)" "$GODOT" --headless --path game --script res://world/townlife/tests/test_town_arena.gd

const SEED := 424242

var _fails := 0


func _ok(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		print("PASS ", name, (" (" + detail + ")") if detail != "" else "")
	else:
		_fails += 1
		print("FAIL ", name, (" (" + detail + ")") if detail != "" else "")


func _sig(bl: Array) -> String:
	var parts: Array = []
	for b: Dictionary in bl:
		parts.append("%s|%s|%s|%s|%d|%s" % [String(b["type"]), String(b["class"]), str(b["a"]), str(b["b"]), int(b["p_bp"]), str(b["a_won"])])
	return ";".join(PackedStringArray(parts))


func _initialize() -> void:
	var cfg: Dictionary = TownCatalog.kind("arena").get("arena", {}) as Dictionary
	_ok(not cfg.is_empty(), "arena kind has its arena rules")
	_ok(TownCatalog.validate().is_empty(), "catalogue validates", str(TownCatalog.validate()))
	if cfg.is_empty():
		quit(1)
		return
	var tl := TownLife.new()
	_ok(tl.handlers.has("arena") and tl.handlers["arena"] is TownArena, "arena part registered on TownLife")

	# ---- the bill
	var ros := TownArena.roster(SEED, "s7", cfg)
	_ok(ros.size() == int(cfg["roster_size"]), "roster size", str(ros.size()))
	var names := {}
	for f: Dictionary in ros:
		names[String(f["name"])] = true
	_ok(names.size() == ros.size(), "roster names distinct", str(names.size()))
	var day := 40
	var b1 := TownArena.bill(SEED, "s7", day, cfg, "")
	var b2 := TownArena.bill(SEED, "s7", day, cfg, "")
	_ok(_sig(b1) == _sig(b2) and not b1.is_empty(), "bill stable for a seed and day", "%d bouts" % b1.size())
	_ok(_sig(b1) != _sig(TownArena.bill(SEED, "s8", day, cfg, "")), "bill differs between towns")
	_ok(_sig(b1) != _sig(TownArena.bill(SEED, "s7", day + 1, cfg, "")), "bill differs between days")
	var fnight := 0
	while not TownArena.is_title_night(cfg, fnight):
		fnight += 1
	fnight += 70
	var bf := TownArena.bill(SEED, "s7", fnight, cfg, "")
	var types := {}
	for b: Dictionary in bf:
		types[String(b["type"])] = true
	_ok(types.has("team") and types.has("beast") and types.has("title"), "fight night has team, beast and title bouts", str(types.keys()))
	_ok(int(bout_last(bf)["n"]) == TownArena.title_n(cfg, "", fnight), "title bout number matches title_n")
	var un := 0
	while not TownArena.is_unarmed_night(cfg, un):
		un += 1
	var all_un := true
	for b: Dictionary in TownArena.bill(SEED, "s7", un + 7, cfg, ""):
		if String(b["type"]) == "single" and String(b["class"]) != String(TownArena.class_ids(cfg)[0]):
			all_un = false
	_ok(all_un, "unarmed night: every single bout is unarmed")
	var bl_latin := TownArena.bill(SEED, "s7", fnight, cfg, "imperial")
	var beast_l := ""
	for b: Dictionary in bl_latin:
		if String(b["type"]) == "beast":
			beast_l = String((b["beast"] as Dictionary).get("id", ""))
	var lat_ids: Array = []
	for x: Dictionary in (TownArena.culture_row(cfg, "imperial").get("beasts", []) as Array):
		lat_ids.append(String(x["id"]))
	_ok(beast_l in lat_ids, "culture's beasts on its fight nights", beast_l)

	# ---- the book
	var fav_ok := true
	var margin_ok := true
	var n_b := 0
	for d in range(0, 60):
		for b: Dictionary in TownArena.bill(SEED, "s7", d, cfg, ""):
			if int(b["p_bp"]) <= 0:
				continue
			n_b += 1
			if int(b["p_bp"]) > 5000 and int(b["pay_a"]) > int(b["pay_b"]):
				fav_ok = false
			if int(b["p_bp"]) < 5000 and int(b["pay_a"]) < int(b["pay_b"]):
				fav_ok = false
			var implied := 1.0 / (float(b["pay_a"]) / 10000.0) + 1.0 / (float(b["pay_b"]) / 10000.0)
			if implied <= 1.0:
				margin_ok = false
	_ok(fav_ok, "odds favour the stronger side", "%d bouts" % n_b)
	_ok(margin_ok, "the book has a margin (implied chances sum above 1)")
	var p_even := TownArena.p_win(60.0, 60.0, 1, cfg)
	var imp := 2.0 / (float(TownArena.payout_bp(p_even, cfg)) / 10000.0)
	_ok(absf(imp - (1.0 + float(int((cfg["odds"] as Dictionary)["margin_bp"])) / 10000.0)) < 0.01, "even bout's book is 1 + margin", "%.3f" % imp)
	_ok(TownArena.p_win(70.0, 45.0, 1, cfg) > 0.75, "stronger fighter favoured", "%.2f" % TownArena.p_win(70.0, 45.0, 1, cfg))

	# ---- results over many days
	var fav_w := 0
	var fav_n := 0
	for d in range(0, 400):
		for b: Dictionary in TownArena.bill(SEED, "s9", d, cfg, ""):
			if int(b["p_bp"]) <= 0 or int(b["p_bp"]) == 5000:
				continue
			fav_n += 1
			var fav_a := int(b["p_bp"]) > 5000
			if bool(b["a_won"]) == fav_a:
				fav_w += 1
	var rate := float(fav_w) / float(maxi(1, fav_n))
	_ok(rate > 0.55 and rate < 0.95, "favourites win more often, not always", "%.2f of %d" % [rate, fav_n])
	var st := TownArena.season_state(SEED, "s9", 27, cfg, "")
	var tw := 0
	var tlo := 0
	for k: String in (st["rec"] as Dictionary).keys():
		tw += int((st["rec"] as Dictionary)[k][0])
		tlo += int((st["rec"] as Dictionary)[k][1])
	_ok(tw > 0 and tlo > 0, "season records accumulate", "%d won %d lost" % [tw, tlo])
	var st_again := TownArena.season_state(SEED, "s9", 27, cfg, "")
	_ok(str(st) == str(st_again), "season replay stable")

	# ---- the champion changes hands
	var holders := {}
	var last := ""
	var changes := 0
	for d in range(0, 730, 7):
		var h := String(TownArena.champion(SEED, "s7", d, cfg, {})["holder"])
		holders[h] = true
		if last != "" and h != last:
			changes += 1
		last = h
	_ok(holders.size() >= 3 and changes >= 3, "titles change hands over two years", "%d holders, %d changes" % [holders.size(), changes])
	var c1 := TownArena.champion(SEED, "s7", 500, cfg, {})
	TownArena._chain_cache.clear()
	_ok(str(c1) == str(TownArena.champion(SEED, "s7", 500, cfg, {})), "champion chain stable without cache")

	# ---- the duel
	var counters := _duel_rates(cfg, 38, 40)
	_ok(counters[0] > counters[1] + 0.25 and counters[0] > 0.6, "sensible moves beat a weak opponent more often than poor ones",
		"sensible %.2f, poor %.2f" % [counters[0], counters[1]])
	var strong := _duel_rates(cfg, 80, 40)
	_ok(strong[0] < counters[0], "a strong opponent is harder", "%.2f vs %.2f" % [strong[0], counters[0]])
	_ok(TownArena.power_from(0.0, [], cfg) < TownArena.power_from(40.0, ["drilled"], cfg), "skill and a drill raise the player's strength")
	_ok(TownArena.power_from(0.0, ["bruised"], cfg) < TownArena.power_from(0.0, [], cfg), "a bruise lowers it")

	# ---- the title: beaten champion, saved
	var log := TownLifeLog.new()
	var rec := TownArena.ensure(log.part(0, "arena"))
	var ch := TownArena.champion(SEED, "s7", fnight, cfg, {})
	var champ := TownArena.fighter(SEED, "s7", cfg, String(ch["holder"]))
	var duel := TownArena.new_duel(SEED, 0, "s7", fnight, cfg, champ, 70, String(champ["class"]), "title", 100)
	var guard := 0
	while not bool(duel["over"]) and guard < 20:
		TownArena.duel_round(duel, String(((cfg["habits"] as Dictionary)[String(duel["habit"])] as Dictionary)["counter"]), cfg, SEED)
		guard += 1
	duel["won"] = true     # the test asserts the bookkeeping of a won title bout
	rec["duel"] = duel
	var res := TownArena.record_result(rec, duel, fnight)
	_ok(String(res["title"]) == "won", "beating the champion is a title won")
	var an := TownArena.anchor_of(rec, "s7")
	_ok(String(TownArena.champion(SEED, "s7", fnight + 1, cfg, an)["holder"]) == TownArena.YOU, "the player holds the title")
	var bdef := TownArena.bill(SEED, "s7", fnight + 7, cfg, "", an)
	_ok(String(bout_last(bdef)["type"]) == "defence", "next title night bills the player's defence")
	var within := int((cfg["champion"] as Dictionary)["defend_within"])
	_ok(String(TownArena.champion(SEED, "s7", fnight + within + 8, cfg, an)["holder"]) != TownArena.YOU, "an undefended title passes")
	var saved: Variant = JSON.parse_string(JSON.stringify(log.to_dict(0)))
	var log2 := TownLifeLog.new()
	_ok(bool(log2.from_dict(0, saved)["ok"]), "save loads")
	var rec2 := TownArena.ensure(log2.part(0, "arena"))
	var an2 := TownArena.anchor_of(rec2, "s7")
	_ok(String(an2["holder"]) == TownArena.YOU and int(an2["since"]) == fnight, "title survives the save", str(an2))
	_ok(int((TownArena.town_rec(rec2, "s7"))["w"]) == 1 and int(rec2["fought"]) == fnight, "record and the day's bout survive the save")
	_ok(str(TownArena.champion(SEED, "s7", fnight + 7, cfg, an2)) == str(TownArena.champion(SEED, "s7", fnight + 7, cfg, an)), "loaded chain matches")
	var dl := TownArena.new_duel(SEED, 0, "s7", fnight + 7, cfg, TownArena.fighter(SEED, "s7", cfg, TownArena.challenger(SEED, "s7", fnight + 7, cfg, TownArena.YOU)),
		40, "", "defend", 100)
	dl["over"] = true
	dl["won"] = false
	var r3 := TownArena.record_result(rec2, dl, fnight + 7)
	_ok(String(r3["title"]) == "lost" and String(TownArena.champion(SEED, "s7", fnight + 8, cfg, TownArena.anchor_of(rec2, "s7"))["holder"]) == String(dl["opp"]),
		"losing a defence passes the title to the challenger")

	# ---- betting and planted faults
	var rb := TownArena.ensure({})
	var bl := TownArena.bill(SEED, "s7", day, cfg, "")
	var b0: Dictionary = bl[0]
	var cap := TownArena.stake_cap(cfg, 1)
	var before := _sig(bl)
	var ok1 := TownArena.place_bet(rb, bl, "s7", day, float(b0["hour"]) - 1.0, 0, "a", 5, cap, 100, cfg)
	_ok(bool(ok1["ok"]), "a bet before the bout is taken")
	_ok(_sig(TownArena.bill(SEED, "s7", day, cfg, "")) == before, "a bet does not change the result")
	var f1 := TownArena.place_bet(rb, bl, "s7", day, float((bl[1] as Dictionary)["hour"]), 1, "a", 5, cap, 100, cfg)
	_ok(not bool(f1["ok"]) and String(f1["why"]) == "fought", "planted: a bet on a fought bout is refused", String(f1.get("why", "")))
	var f2 := TownArena.place_bet(rb, bl, "s7", day, 0.0, 1, "b", cap + 1, cap, 1000, cfg)
	_ok(not bool(f2["ok"]) and String(f2["why"]) == "cap", "planted: a stake above the cap is refused", String(f2.get("why", "")))
	var f3 := TownArena.place_bet(rb, bl, "s7", day, 0.0, 0, "b", 2, cap, 100, cfg)
	_ok(not bool(f3["ok"]) and String(f3["why"]) == "twice", "planted: a second bet on one bout is refused")
	var f4 := TownArena.place_bet(rb, bl, "s7", day, 0.0, 2, "a", 10, cap, 3, cfg)
	_ok(not bool(f4["ok"]) and String(f4["why"]) == "short", "planted: a stake you cannot cover is refused")
	_ok(TownArena.settle_bets(rb, SEED, day, float(b0["hour"]) - 0.5, cfg).is_empty() and (rb["bets"] as Array).size() == 1, "an unfought bet stays open")
	var setl := TownArena.settle_bets(rb, SEED, day, float(b0["hour"]), cfg)
	var exp_ret := (5 * int(b0["pay_a"])) / 10000 if bool(b0["a_won"]) else 0
	_ok(setl.size() == 1 and bool(setl[0]["won"]) == bool(b0["a_won"]) and int(setl[0]["ret"]) == exp_ret and (rb["bets"] as Array).is_empty(),
		"the bet settles on the bout's result", "won %s ret %d" % [str(b0["a_won"]), exp_ret])
	var tb := TownArena.bill(SEED, "s7", fnight + 14, cfg, "")
	var tbo := bout_last(tb)
	var rt := TownArena.ensure({})
	TownArena.place_bet(rt, tb, "s7", fnight + 14, 0.0, int(tbo["n"]), "b", 5, cap, 100, cfg)
	var st2 := TownArena.settle_bets(rt, SEED, fnight + 14, 23.0, cfg)
	_ok(st2.size() == 1 and bool(st2[0]["won"]) == (not bool(tbo["a_won"])), "a title bet settles on the title result")
	TownArena.place_bet(rt, tb, "s7", fnight + 14, 0.0, int(tbo["n"]), "a", 5, cap, 100, cfg)
	_ok(TownArena.void_title_bets(rt, "s7", fnight + 14) == 5, "fighting for the title voids title bets")
	_ok(TownArena.prize_for(cfg, 0, 84, "class", []) <= int((cfg["prize_cap"] as Array)[0]) and TownArena.prize_for(cfg, 3, 84, "class", []) > TownArena.prize_for(cfg, 0, 84, "class", []),
		"prizes capped by town wealth")
	_ok(TownArena.prize_for(cfg, 1, 60, "class", ["famine"]) < TownArena.prize_for(cfg, 1, 60, "class", []), "a famine thins the prize")

	_card_flow(cfg, fnight + 21)

	print("arena: %d failed" % _fails)
	quit(1 if _fails > 0 else 0)


class FakeSurf:
	extends RefCounted
	var coin := 500
	func has_player(_s: int) -> bool:
		return true
	func coin_of(_s: int) -> int:
		return coin
	func credit_coin(_s: int, d: int) -> int:
		coin += d
		return coin
	func goods_of(_s: int, _g: StringName) -> int:
		return 0
	func credit_goods(_s: int, _g: StringName, _n: int) -> int:
		return 0


class FakeChron:
	extends RefCounted
	var t := 0
	func get_tick() -> int:
		return t


class FakeSession:
	extends RefCounted
	var world_seed := SEED
	var surfaces: FakeSurf = FakeSurf.new()
	var chronicle: FakeChron = FakeChron.new()


class FakeLv:
	extends Node
	var session: FakeSession = FakeSession.new()
	var local_slot := 0
	var hud_orchestrator: Object = null


## The card flow through the part's own choices with a stand-in session (no world): the bill, a bet, a bout, the board.
func _card_flow(cfg: Dictionary, day: int) -> void:
	var lv := FakeLv.new()
	get_root().add_child(lv)
	var tl := TownLife.new()
	var part: TownArena = tl.handlers["arena"]
	var town := {"sid": "s7", "entity": 9, "name": "Testford", "tier": "town", "wealth": 1, "culture": "", "family": ""}
	var biz := TownModel._make(SEED, town, "arena", 0, "b1", Vector3.ZERO)
	lv.session.chronicle.t = day * 1440 + 14 * 60
	var r0 := tl.do_act(lv, biz, "card")
	_ok(bool(r0.get("ok", false)) and String(tl.last_card.get("title", "")).contains(String(biz["name"])), "card: the bill opens", String(tl.last_card.get("title", "")))
	var ids: Array = []
	for ch: Dictionary in (tl.last_card.get("choices", []) as Array):
		ids.append(String(ch["id"]))
	_ok("arena:bout:0" in ids and "arena:fight" in ids and "back" in ids, "card: bout rows and the way to the sand", str(ids))
	part.choose(tl, lv, biz, "arena:bout:0")
	var bet_ids: Array = []
	for ch: Dictionary in (tl.last_card.get("choices", []) as Array):
		if String(ch["id"]).begins_with("arena:bet:") and bool(ch["enabled"]):
			bet_ids.append(String(ch["id"]))
	_ok(not bet_ids.is_empty(), "card: stakes offered", str(bet_ids.size()))
	var before: int = lv.session.surfaces.coin
	var rb := part.choose(tl, lv, biz, "arena:bet:0:a:5")
	var rec: Dictionary = TownLifeLog.of(lv.session).part(0, "arena")
	_ok(bool(rb.get("ok", false)) and lv.session.surfaces.coin == before - 5 and (rec["bets"] as Array).size() == 1, "card: a bet takes the stake", String(rb.get("text", "")))
	part.choose(tl, lv, biz, "arena:fight")
	var cls := String(TownArena.class_ids(cfg)[0])
	var rs := part.choose(tl, lv, biz, "arena:sign:" + cls)
	_ok(bool(rs.get("ok", false)) and not (rec["duel"] as Dictionary).is_empty(), "card: signed up for a bout")
	var g := 0
	var last_text := ""
	while not (rec["duel"] as Dictionary).is_empty() and g < 10:
		var hab := String((rec["duel"] as Dictionary)["habit"])
		var rm := part.choose(tl, lv, biz, "arena:move:" + String(((cfg["habits"] as Dictionary)[hab] as Dictionary)["counter"]))
		last_text = String(rm.get("text", ""))
		g += 1
	_ok(int(rec["fought"]) == day and last_text != "", "card: the bout is fought to the end", last_text.replace("\n", " / "))
	var r2 := part.choose(tl, lv, biz, "arena:sign:" + cls)
	_ok(not bool(r2.get("ok", true)), "card: one bout a day")
	var t := TownArena.town_rec(rec, "s7")
	_ok(int(t["w"]) + int(t["l"]) == 1, "card: the bout is on the player's record", "%d won %d lost" % [int(t["w"]), int(t["l"])])
	lv.session.chronicle.t = day * 1440 + 22 * 60
	part.choose(tl, lv, biz, "arena:card")
	_ok((rec["bets"] as Array).is_empty(), "card: the bet settles after its bout", String(tl.last_card.get("body", "")).get_slice("\n", 0))
	part.choose(tl, lv, biz, "arena:board")
	_ok(String(tl.last_card.get("body", "")) != "", "card: the champions' board", String(tl.last_card.get("body", "")).get_slice("\n", 0))
	lv.queue_free()


static func bout_last(bl: Array) -> Dictionary:
	return bl[bl.size() - 1] if not bl.is_empty() else {}


## [sensible win rate, poor win rate] over many duels against opponents of `opp_power`, at player strength `me`.
func _duel_rates(cfg: Dictionary, opp_power: int, me: int) -> Array:
	var habits: Dictionary = cfg["habits"]
	var matrix: Dictionary = (cfg["duel"] as Dictionary)["matrix"]
	var moves: Array = (cfg["duel"] as Dictionary)["moves"]
	var out: Array = []
	for policy in 2:
		var wins := 0
		var n := 0
		for hk: String in habits.keys():
			var hw: Dictionary = (habits[hk] as Dictionary)["weights"]
			var main := ""
			var best := -1
			for m: Variant in moves:
				if int(hw.get(String(m), 0)) > best:
					best = int(hw.get(String(m), 0))
					main = String(m)
			var poor := ""
			var worst := -99
			for m: Variant in moves:
				var row: Array = (matrix[String(m)] as Dictionary)[main]
				if int(row[1]) - int(row[0]) > worst:
					worst = int(row[1]) - int(row[0])
					poor = String(m)
			var pick := String((habits[hk] as Dictionary)["counter"]) if policy == 0 else poor
			for i in 150:
				var opp := {"id": "x", "name": "X", "power": opp_power, "habit": hk}
				var d := TownArena.new_duel(SEED + i, i, "t%d" % i, i, cfg, opp, me, "", "class", 10)
				var g := 0
				while not bool(d["over"]) and g < 20:
					TownArena.duel_round(d, pick, cfg, SEED + i)
					g += 1
				n += 1
				if bool(d["won"]):
					wins += 1
		out.append(float(wins) / float(maxi(1, n)))
	return out
