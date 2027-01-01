extends SceneTree
## Cloud CT part `bank` (TownBank): the pure rules on a slot's part record, without a world. Deposit, withdraw and
## interest; the house's debts (due, late, default to the law); letters of credit (refused in the town that wrote
## them, cashed in another); the vault's robberies with and without the guarantee; the changer's marks and the
## weighing game; the record's round trip through TownLifeLog's save; planted faults.
##   godot --headless --path game --script res://world/townlife/tests/test_town_bank.gd

var _fails := 0
var _n := 0


func _ok(cond: bool, what: String) -> void:
	_n += 1
	if cond:
		print("PASS ", what)
	else:
		_fails += 1
		print("FAIL ", what)


func _init() -> void:
	var cfg: Dictionary = TownCatalog.kind("bank").get(TownBank.PART, {}) as Dictionary
	var ch: Dictionary = TownCatalog.kind("money_changer").get(TownBank.PART, {}) as Dictionary
	_ok(not cfg.is_empty() and not ch.is_empty(), "both kinds carry a bank object")
	_ok(TownCatalog.validate().is_empty(), "catalogue validates: %s" % [TownCatalog.validate()])
	_account(cfg)
	_debts(cfg)
	_notes(cfg)
	_robbery(cfg)
	_venture(cfg)
	_changer(ch)
	_save(cfg)
	_world()
	print("%d checks, %d failed" % [_n, _fails])
	quit(1 if _fails > 0 else 0)


func _account(cfg: Dictionary) -> void:
	var rec := TownBank.norm({})
	var r := TownBank.deposit(rec, cfg, "s1", 50, 80, 10)
	_ok(bool(r["ok"]) and TownBank.balance(rec, "s1") == 50, "deposit 50 of 80 carried")
	r = TownBank.deposit(rec, cfg, "s1", 100, 30, 10)
	_ok(not bool(r["ok"]) and String(r["why"]) == "no_money", "fault: depositing more than carried is refused")
	r = TownBank.withdraw(rec, "s1", 60)
	_ok(not bool(r["ok"]) and TownBank.balance(rec, "s1") == 50, "fault: withdrawing more than the balance is refused")
	r = TownBank.withdraw(rec, "s2", 1)
	_ok(not bool(r["ok"]), "fault: withdrawing at a town with no account is refused")
	r = TownBank.withdraw(rec, "s1", 20)
	_ok(bool(r["ok"]) and TownBank.balance(rec, "s1") == 30, "withdraw 20 leaves 30")
	# interest: 1000 for 4 weeks at interest_bp_week
	var rec2 := TownBank.norm({})
	TownBank.deposit(rec2, cfg, "s1", 1000, 1000, 0)
	var acc: Dictionary = (rec2["accounts"] as Dictionary)["s1"]
	var gain := TownBank.accrue(acc, cfg, 6)
	_ok(gain == 0, "no interest before a whole week")
	gain = TownBank.accrue(acc, cfg, 28)
	var rate := int(cfg["interest_bp_week"])
	var want := 1000
	for i in 4:
		want += want * rate / 10000
	_ok(gain == want - 1000 and int(acc["bal"]) == want and int(acc["day"]) == 28, "four weeks of interest: %d (%d)" % [gain, want - 1000])
	# bounded: interest only on interest_cap, never past balance_cap
	var rec3 := TownBank.norm({})
	TownBank.deposit(rec3, cfg, "s1", 99999, 99999, 0)
	_ok(TownBank.balance(rec3, "s1") == int(cfg["balance_cap"]), "a deposit stops at balance_cap")
	TownBank.accrue((rec3["accounts"] as Dictionary)["s1"], cfg, 7 * 600)
	_ok(TownBank.balance(rec3, "s1") == int(cfg["balance_cap"]), "interest never passes balance_cap")
	r = TownBank.deposit(rec3, cfg, "s1", 10, 10, 0)
	_ok(not bool(r["ok"]) and String(r["why"]) == "balance_full", "fault: a full account refuses more")


func _debts(cfg: Dictionary) -> void:
	var lim := TownBank.credit_limit(cfg, 1, 5, 20)
	_ok(lim == int((cfg["credit_base"] as Array)[1]) + 5 * int(cfg["credit_per_fame"]) + 20 * int(cfg["credit_per_friend"]), "credit limit from wealth, fame, friendship: %d" % lim)
	_ok(TownBank.credit_limit(cfg, 3, 100, 100) == int(cfg["credit_cap"]), "credit limit capped")
	_ok(TownBank.credit_limit(cfg, 0, 0, -60) == 0, "a soured house lends nothing")
	var rec := TownBank.norm({})
	var r := TownBank.borrow(rec, cfg, "s1", "s1:bank", lim + 1, lim, 100)
	_ok(not bool(r["ok"]), "fault: borrowing past the limit is refused")
	r = TownBank.borrow(rec, cfg, "s1", "s1:bank", 50, lim, 100)
	var owed := 50 + 50 * int(cfg["credit_fee_bp"]) / 10000
	var due := 100 + int(cfg["credit_days"])
	_ok(bool(r["ok"]) and int(r["owed"]) == owed and int(r["due"]) == due, "borrow 50: owe %d by day %d" % [owed, due])
	r = TownBank.borrow(rec, cfg, "s1", "s1:bank", 10, lim, 100)
	_ok(not bool(r["ok"]) and String(r["why"]) == "credit_open", "fault: a second debt at the same house is refused")
	var d := TownBank.settle_debt(rec, cfg, "s1", due)
	_ok(int(d["late_new"]) == 0 and int(d["owed"]) == owed, "on the due day nothing grows")
	d = TownBank.settle_debt(rec, cfg, "s1", due + 1)
	var step := 50 * int(cfg["late_bp_week"]) / 10000
	_ok(int(d["late_new"]) == 1 and int(d["owed"]) == owed + step and int(d["friend"]) == int(cfg["late_friend"]), "a day late: one late week, the debt grows, the house sours")
	d = TownBank.settle_debt(rec, cfg, "s1", due + 1)
	_ok(int(d["late_new"]) == 0, "the same late week is not charged twice")
	# Cloud X: no debt goes to the law by itself. He is told once, then somebody comes; only a person refused, or missed, ends there.
	var debt: Dictionary = (rec["debts"] as Dictionary)["s1"]
	_ok(TownBank.step(rec, cfg, "s1", due - 2) == "" and TownBank.step(rec, cfg, "s1", due - 1) == "remind", "the day before it is due he is told")
	_ok(TownBank.step(rec, cfg, "s1", due + 300) == "remind", "untold, he is told first, however late it is")
	debt["told"] = due + 300
	_ok(TownBank.step(rec, cfg, "s1", due + 300) == "" and TownBank.step(rec, cfg, "s1", due + 301) == "send", "and nobody comes on the day he was told")
	debt["told"] = due - 1
	_ok(TownBank.step(rec, cfg, "s1", due + int(cfg["call_after"]) - 1) == "" and TownBank.step(rec, cfg, "s1", due + int(cfg["call_after"])) == "send", "told in time, he has call_after days more")
	d = TownBank.settle_debt(rec, cfg, "s1", due + 28)
	_ok(int(d["owed"]) <= 50 * int(cfg["late_cap_bp"]) / 10000, "a late debt is capped at late_cap_bp of what was lent")
	debt["call"] = {"stage": "due", "from": 0, "until": 0, "paid": 0, "asked": false, "extra": 0}
	var stands := int(debt["owed"])
	d = TownBank.settle_debt(rec, cfg, "s1", due + 400)
	_ok(int(d["owed"]) == stands and TownBank.step(rec, cfg, "s1", due + 400) == "", "once somebody is out for it, it stands still, and nobody else is sent")
	debt["deed"] = true
	r = TownBank.borrow(rec, cfg, "s2", "s2:bank", 10, lim, 500)
	_ok(not bool(r["ok"]) and String(r["why"]) == "credit_refused", "a defaulter is refused at every house")
	var left := int(d["owed"])
	r = TownBank.repay(rec, "s1", 10, 5)
	_ok(not bool(r["ok"]), "fault: repaying more than carried is refused")
	r = TownBank.repay(rec, "s1", 10, 100)
	_ok(bool(r["ok"]) and int(r["left"]) == left - 10, "repay 10")
	r = TownBank.repay(rec, "s1", 99999, 99999)
	_ok(bool(r["ok"]) and int(r["n"]) == left - 10 and not (rec["debts"] as Dictionary).has("s1"), "repay all strikes the debt")
	var rec2 := TownBank.norm({})
	TownBank.borrow(rec2, cfg, "s1", "s1:bank", 20, 100, 0)
	var g := TownBank.grace(rec2, cfg, "s1")
	_ok(bool(g["ok"]) and int(g["due"]) == int(cfg["credit_days"]) + int(cfg["grace_days"]), "a friend's grace moves the due day")
	_ok(not bool(TownBank.grace(rec2, cfg, "s9")["ok"]), "no grace where nothing is owed")


func _notes(cfg: Dictionary) -> void:
	var rec := TownBank.norm({})
	var fee := TownBank.note_fee(cfg, 100)
	var r := TownBank.write_note(rec, cfg, "s1", 100, 100 + fee - 1, 5)
	_ok(not bool(r["ok"]), "fault: a letter costs the sum and the fee")
	r = TownBank.write_note(rec, cfg, "s1", 100, 500, 5)
	_ok(bool(r["ok"]) and int(r["cost"]) == 100 + fee, "letter for 100 costs %d" % (100 + fee))
	var id := String(r["id"])
	var c := TownBank.cash_note(rec, "s1", id)
	_ok(not bool(c["ok"]) and String(c["why"]) == "note_same_town" and (rec["notes"] as Array).size() == 1, "a letter is refused in the town that wrote it")
	c = TownBank.cash_note(rec, "s2", id + "x")
	_ok(not bool(c["ok"]) and String(c["why"]) == "note_unknown", "fault: a forged letter id is refused")
	c = TownBank.cash_note(rec, "s2", id)
	_ok(bool(c["ok"]) and int(c["n"]) == 100 and (rec["notes"] as Array).is_empty(), "the letter is cashed in another town")
	c = TownBank.cash_note(rec, "s3", id)
	_ok(not bool(c["ok"]), "fault: a letter is cashed once")
	for i in int(cfg["notes_max"]):
		TownBank.write_note(rec, cfg, "s1", 50, 9999, 5)
	r = TownBank.write_note(rec, cfg, "s1", 50, 9999, 5)
	_ok(not bool(r["ok"]) and String(r["why"]) == "notes_full", "letters carried are capped")


func _robbery(cfg: Dictionary) -> void:
	# find a town and seed whose vault is robbed in the first windows (drawn, not forced)
	var seed := 0
	var sid := ""
	var rday := -1
	for sd in range(1, 400):
		var ds := TownBank.robberies(sd, "s7", -1, 89, [], cfg)
		if not ds.is_empty() and int(ds[0]) > 2:
			seed = sd
			sid = "s7"
			rday = int(ds[0])
			break
	_ok(rday > 0, "a robbery drawn from the seed and the day (seed %d, day %d)" % [seed, rday])
	_ok(TownBank.robbed_on(seed, sid, rday, [], cfg), "robbed_on agrees with robberies")
	var quiet := int(cfg["rob_quiet_days"])
	var n := 0
	for d in range(rday / quiet * quiet, rday / quiet * quiet + quiet):
		n += int(TownBank.robbed_on(seed, sid, d, [], cfg))
	_ok(n == 1, "at most one robbery in a quiet window")
	# rare: over many towns and years, calm towns are robbed less than ones in unrest
	var calm := 0
	var riot := 0
	for t in 60:
		calm += TownBank.robberies(11, "t%d" % t, -1, 360, [], cfg).size()
		riot += TownBank.robberies(11, "t%d" % t, -1, 360, ["unrest"], cfg).size()
	_ok(calm < riot, "unrest makes robberies likelier (%d calm, %d in unrest, 60 towns x 360 days)" % [calm, riot])
	_ok(calm <= 60 * 12, "never more than one a window")
	# without the guarantee: a share lost
	var rec := TownBank.norm({})
	TownBank.deposit(rec, cfg, sid, 400, 400, 0)
	var r := TownBank.settle_account(rec, cfg, seed, sid, rday + 1, [])
	var loss := 400 * int(cfg["rob_share_bp"]) / 10000
	_ok(int(r["lost"]) == loss and TownBank.balance(rec, sid) == 400 - loss + int(r["interest"]), "robbed without the guarantee: lost %d" % loss)
	r = TownBank.settle_account(rec, cfg, seed, sid, rday + 1, [])
	_ok(int(r["lost"]) == 0, "a robbery is settled once")
	# with it: whole
	var rec2 := TownBank.norm({})
	TownBank.deposit(rec2, cfg, sid, 400, 400, 0)
	var g := TownBank.buy_guard(rec2, cfg, sid, 0, 100)
	_ok(bool(g["ok"]) and int(g["fee"]) == maxi(int(cfg["guard_fee_min"]), 400 * int(cfg["guard_fee_bp"]) / 10000), "the guarantee costs its fee")
	if rday <= int(g["until"]):
		r = TownBank.settle_account(rec2, cfg, seed, sid, rday + 1, [])
		_ok(int(r["lost"]) == 0 and int(r["guarded"]) == 1, "robbed with the guarantee: nothing lost")
	else:
		var acc: Dictionary = (rec2["accounts"] as Dictionary)[sid]
		_ok(TownBank.rob_account(acc, cfg, int(g["until"])) == 0, "robbed with the guarantee: nothing lost")
	_ok(not bool(TownBank.buy_guard(TownBank.norm({}), cfg, "s1", 0, 100)["ok"]), "fault: no guarantee without an account")
	# the player's own night at the vault takes a bounded share
	var take := TownBank.vault_take(cfg, 3, "s1", 2, 4)
	var top := int((cfg["vault"] as Array)[2])
	_ok(take >= top / 2 and take <= top, "a cracked vault yields half to all of vault[wealth]: %d" % take)


func _venture(cfg: Dictionary) -> void:
	var rec := TownBank.norm({})
	var paid := 0
	var lost := 0
	for i in int(cfg["ventures_max"]):
		_ok(bool(TownBank.venture(rec, cfg, 5, "s1", 20, 10)["ok"]), "venture %d placed" % i)
	_ok(not bool(TownBank.venture(rec, cfg, 5, "s1", 20, 10)["ok"]), "ventures on the road are capped")
	var r := TownBank.settle_account(rec, cfg, 5, "s1", 11, [])
	_ok(int(r["venture_paid"]) == 0 and (rec["ventures"] as Array).size() == 3, "a venture is not back before its days")
	r = TownBank.settle_account(rec, cfg, 5, "s1", 10 + int(cfg["venture_days"]), [])
	paid = int(r["venture_paid"])
	lost = int(r["venture_lost"])
	var fails := 0
	for i in 400:
		var rr := TownBank.norm({})
		TownBank.venture(rr, cfg, 77 + i, "s%d" % i, 20, 0)
		fails += int(int(((rr["ventures"] as Array)[0] as Dictionary)["pay"]) == 0)
	_ok(fails > 120 and fails < 200, "about venture_fail_p of ventures fail: %d of 400" % fails)
	var wb: Array = cfg["venture_win_bp"] as Array
	_ok((rec["ventures"] as Array).is_empty() and TownBank.balance(rec, "s1") == paid and paid <= 3 * 20 * int(wb[1]) / 10000,
		"ventures come home into the account: %d paid, %d lost" % [paid, lost])


func _changer(ch: Dictionary) -> void:
	var fx: Dictionary = ch["fx"]
	var a := TownBank.fx_rate(fx, 9, "s1", 3)
	_ok(a == TownBank.fx_rate(fx, 9, "s1", 3), "a mark's rate is fixed for a town and a day")
	var lo := 1 << 30
	var hi := 0
	for t in 20:
		var r := TownBank.fx_rate(fx, 9, "t%d" % t, 3)
		lo = mini(lo, r)
		hi = maxi(hi, r)
	var rb: Array = fx["rate_bp"] as Array
	_ok(lo < hi and lo >= int(fx["base"]) * int(rb[0]) / 10000 and hi <= int(fx["base"]) * int(rb[1]) / 10000, "rates differ by town inside the band: %d..%d" % [lo, hi])
	_ok(TownBank.fx_rate(fx, 9, "s1", 3, ["siege"]) > a, "a siege makes marks dear")
	var rec := TownBank.norm({})
	var b := TownBank.buy_marks(rec, fx, lo, 5, 10000, false)
	_ok(bool(b["ok"]) and int(rec["marks"]) == 5 and int(b["cost"]) > lo * 5, "buy 5 marks with the fee")
	var s := TownBank.sell_marks(rec, fx, hi, 5, false)
	_ok(bool(s["ok"]) and int(s["got"]) < hi * 5 and int(rec["marks"]) == 0, "sell 5 marks less the fee")
	_ok(int(s["got"]) > int(b["cost"]), "carried from a cheap town to a dear one, marks pay (%d -> %d)" % [int(b["cost"]), int(s["got"])])
	_ok(TownBank.fx_buy_cost(fx, 100, 1, true) == 100, "a friend's rate has no fee")
	_ok(not bool(TownBank.sell_marks(rec, fx, hi, 1, false)["ok"]), "fault: selling marks not carried is refused")
	_ok(not bool(TownBank.buy_marks(rec, fx, lo, 1, 10, false)["ok"]), "fault: buying marks with too little is refused")
	var big := TownBank.buy_marks(rec, fx, lo, 999, 999999, false)
	_ok(int(rec["marks"]) == int(fx["cap"]) and int(big["n"]) == int(fx["cap"]), "marks carried are capped")
	# the weighing game
	var wg: Dictionary = ch["weigh"]
	var edges := ((ch["words"] as Dictionary)["edges"] as Array).size()
	var ok_all := true
	for k in 30:
		var pz := TownBank.weigh_puzzle(4, "s1", k, k, int(wg["n"]), edges)
		var light := 999
		var li := -1
		for i in (pz["pieces"] as Array).size():
			var g := int(((pz["pieces"] as Array)[i] as Dictionary)["grains"])
			if g < light:
				light = g
				li = i
		ok_all = ok_all and li == int(pz["clipped"])
	_ok(ok_all, "the scales tell the truth: the clipped coin is the lightest, 30 games")
	TownBank.weigh_start(rec, "s1", 7)
	var w: Dictionary = rec["weigh"]
	var pz2 := TownBank.weigh_puzzle(4, "s1", 7, int(w["serial"]), int(wg["n"]), edges)
	var wrong := (int(pz2["clipped"]) + 1) % int(wg["n"])
	_ok(not bool(TownBank.weigh_answer(rec, 4, "s2", 7, 0, int(wg["n"]), edges)["ok"]), "fault: an answer at another bench is refused")
	var ans := TownBank.weigh_answer(rec, 4, "s1", 7, int(pz2["clipped"]), int(wg["n"]), edges)
	_ok(bool(ans["ok"]) and bool(ans["right"]), "picking the lightest wins")
	_ok(not bool(TownBank.weigh_answer(rec, 4, "s1", 7, int(pz2["clipped"]), int(wg["n"]), edges)["ok"]), "fault: the game is answered once")
	TownBank.weigh_start(rec, "s1", 8)
	w = rec["weigh"]
	pz2 = TownBank.weigh_puzzle(4, "s1", 8, int(w["serial"]), int(wg["n"]), edges)
	wrong = (int(pz2["clipped"]) + 1) % int(wg["n"])
	ans = TownBank.weigh_answer(rec, 4, "s1", 8, wrong, int(wg["n"]), edges)
	_ok(bool(ans["ok"]) and not bool(ans["right"]), "a wrong pick loses")


func _save(cfg: Dictionary) -> void:
	var log := TownLifeLog.new()
	var rec := TownBank.norm(log.part(0, TownBank.PART))
	TownBank.deposit(rec, cfg, "s1", 120, 200, 3)
	TownBank.buy_guard(rec, cfg, "s1", 3, 50)
	TownBank.borrow(rec, cfg, "s2", "s2:bank", 40, 100, 3)
	var nr := TownBank.write_note(rec, cfg, "s1", 50, 500, 3)
	TownBank.venture(rec, cfg, 1, "s1", 20, 3)
	rec["marks"] = 4
	var d := log.to_dict(0)
	var j: Variant = JSON.parse_string(JSON.stringify(d))     # a save's numbers come back as floats
	var log2 := TownLifeLog.new()
	var res := log2.from_dict(0, j)
	_ok(bool(res["ok"]), "TownLifeLog from_dict takes the record")
	var rec2 := TownBank.norm(log2.part(0, TownBank.PART))
	_ok(TownBank.balance(rec2, "s1") == 120 and int(((rec2["accounts"] as Dictionary)["s1"] as Dictionary)["guard_until"]) == 3 + int(cfg["guard_days"]),
		"account and guarantee round-trip")
	_ok(int(((rec2["debts"] as Dictionary)["s2"] as Dictionary)["owed"]) == 44 and typeof(((rec2["debts"] as Dictionary)["s2"] as Dictionary)["owed"]) == TYPE_INT,
		"debt round-trips as ints")
	_ok(bool(TownBank.cash_note(rec2, "s2", String(nr["id"]))["ok"]), "a saved letter is cashed after the load")
	_ok((rec2["ventures"] as Array).size() == 1 and int(rec2["marks"]) == 4 and int(rec2["serial"]) == int(rec["serial"]), "ventures, marks and serial round-trip")
	var bad := log2.from_dict(0, {"schema_version": 1, "biz": {}, "buffs": {}, "fame": {}, "bag": {}, "parts": {"bank": "junk"}})
	_ok(bool(bad["ok"]) and log2.part(0, TownBank.PART).is_empty(), "fault: a junk bank record loads as an empty one")


# ------------------------------------------------------------------ the world side, with stand-ins

class FakeSurfaces extends RefCounted:
	var money := 0
	func has_player(_s: int) -> bool:
		return true
	func coin_of(_s: int) -> int:  # theme-lint: ok (the one-purse API name)
		return money
	func credit_coin(_s: int, d: int) -> int:  # theme-lint: ok (the one-purse API name)
		money = maxi(0, money + d)
		return money


class FakeClock extends RefCounted:
	var t := 0
	func get_tick() -> int:
		return t


class FakeSession extends RefCounted:
	var world_seed := 42
	var surfaces := FakeSurfaces.new()
	var chronicle := FakeClock.new()


class FakeLv extends Node:
	var session: Object = null
	var local_slot := 0
	var ai_director: Object = null


class FakeTl extends RefCounted:
	var states: Dictionary = {}
	var bizs: Dictionary = {}
	var page: Dictionary = {}
	var main_text := ""
	var laws: Array = []
	func crises_at(_lv: Node, _sid: String) -> Array:
		return []
	func state_of(_lv: Node, b: Dictionary) -> Dictionary:
		if not states.has(b["bid"]):
			states[b["bid"]] = {"friend": 0, "serial": 0}
		return states[b["bid"]]
	func banned(_st: Dictionary) -> bool:
		return false
	func is_open_now(_lv: Node, _b: Dictionary) -> bool:
		return true
	func pay(lv: Node, d: int) -> int:
		var sf: FakeSurfaces = (lv.get(&"session") as FakeSession).surfaces
		var before := sf.money
		sf.credit_coin(0, d)  # theme-lint: ok (the one-purse API name)
		return sf.money - before
	func apply_effects(lv: Node, _b: Dictionary, st: Dictionary, effs: Array) -> Array:
		for e: Dictionary in effs:
			var k := String(e.keys()[0])
			if k == "friend":
				st["friend"] = int(st.get("friend", 0)) + int(e[k])
			elif k == "law":
				laws.append(String(e[k]))
			elif k == "coin":  # theme-lint: ok (the contract's effect key)
				pay(lv, int(e[k]))
		return []
	func show_page(_lv: Node, _p: String, spec: Dictionary) -> Dictionary:
		page = spec
		return {}
	func business(_lv: Node, bid: String) -> Dictionary:
		return bizs.get(bid, {})
	func town_of(_lv: Node, sid: String) -> Dictionary:
		return {"name": "Town " + sid}
	func present_main(_lv: Node, text: String) -> Dictionary:
		main_text = text
		page = {}
		return {}
	var said: Array = []
	func _toast(_lv: Node, t: String) -> void:
		said.append(t)


func _has_choice(id: String, tl: FakeTl) -> bool:
	for c: Dictionary in (tl.page.get("choices", []) as Array):
		if String(c["id"]) == id:
			return true
	return false


func _world() -> void:
	var s := FakeSession.new()
	var lv := FakeLv.new()
	lv.session = s
	root.add_child(lv)
	s.surfaces.money = 300
	var tl := FakeTl.new()
	var bank := TownBank.new()
	var b1 := {"bid": "s1:bank", "kind": "bank", "sid": "s1", "name": "House One", "keeper": "K", "wealth": 1}
	var b2 := {"bid": "s2:bank", "kind": "bank", "sid": "s2", "name": "House Two", "keeper": "L", "wealth": 1}
	var mc := {"bid": "s1:money_changer", "kind": "money_changer", "sid": "s1", "name": "Scales", "keeper": "M", "wealth": 1}
	tl.bizs = {"s1:bank": b1, "s2:bank": b2, "s1:money_changer": mc}
	var ex := bank.extra_choices(tl, lv, b1, {})
	_ok(ex.size() == 3 and String((ex[0] as Dictionary)["id"]) == "bank:account", "the house offers its services on the card")
	_ok(bank.extra_choices(tl, lv, {"bid": "s1:x", "kind": "general_shop", "sid": "s1"}, {}).is_empty(), "a kind with no bank object gets none")
	bank.choose(tl, lv, b1, "bank:account")
	_ok(_has_choice("bank:dep:50", tl) and _has_choice("back", tl), "the account page shows deposits and a way back")
	bank.choose(tl, lv, b1, "bank:dep:50")
	_ok(s.surfaces.money == 250 and TownBank.balance(TownBank.rec_of(lv), "s1") == 50, "a deposit leaves the one purse for the account")
	bank.choose(tl, lv, b1, "bank:wd:all")
	_ok(s.surfaces.money == 300 and TownBank.balance(TownBank.rec_of(lv), "s1") == 0, "withdraw everything")
	bank.choose(tl, lv, b1, "bank:write:100")
	_ok(s.surfaces.money == 195 and (TownBank.rec_of(lv)["notes"] as Array).size() == 1, "a letter bought for 105")
	var nid := String(((TownBank.rec_of(lv)["notes"] as Array)[0] as Dictionary)["id"])
	var r := bank.choose(tl, lv, b1, "bank:cash:" + nid)
	_ok(not bool(r["ok"]) and s.surfaces.money == 195, "the same house will not cash its own letter")
	r = bank.choose(tl, lv, b2, "bank:cash:" + nid)
	_ok(bool(r["ok"]) and s.surfaces.money == 295, "another town's house pays the letter")
	var hall := {"bid": "s2:guildhall", "kind": "guildhall", "sid": "s2", "name": "The Hall", "keeper": "G", "wealth": 1}
	_ok(bank.extra_choices(tl, lv, hall, {}).is_empty(), "a guildhall has no row for one who carries no letter")
	bank.choose(tl, lv, b1, "bank:write:50")
	var nid2 := String(((TownBank.rec_of(lv)["notes"] as Array)[0] as Dictionary)["id"])
	var row := bank.extra_choices(tl, lv, hall, {})
	bank.choose(tl, lv, hall, "bank:note")
	_ok(row.size() == 1 and String((row[0] as Dictionary)["text"]) != "" and _has_choice("bank:cash:" + nid2, tl) and not _has_choice("bank:write:50", tl) and not str(tl.page).contains("{fee}"), "with one it cashes it, and writes none")
	r = bank.choose(tl, lv, hall, "bank:cash:" + nid2)
	_ok(bool(r["ok"]) and s.surfaces.money == 292, "the letter is worth its sum there")
	s.surfaces.money = 295
	r = bank.choose(tl, lv, b2, "bank:cash:forged-1-1")
	_ok(not bool(r["ok"]) and s.surfaces.money == 295, "fault: a forged letter pays nothing")
	r = bank.choose(tl, lv, b1, "bank:borrow:20")
	_ok(bool(r["ok"]) and s.surfaces.money == 315, "borrow 20 on a stranger's name")
	_ok(String(r["text"]).contains("House One") and String(r["text"]).contains("Town s1") and String(r["text"]).contains("in 14 days") and not String(r["text"]).contains("{"), "the lender says where and by when: %s" % r["text"])
	r = bank.choose(tl, lv, b2, "bank:borrow:20")
	_ok(not bool(r["ok"]) and s.surfaces.money == 315, "another house lends nothing to who owes this one")
	s.chronicle.t = 1440 * 60 + 120
	bank.tick(tl, lv, 0.1)
	_ok(tl.said.is_empty(), "nobody knocks at two in the morning")
	s.chronicle.t = 1440 * 60 + 600
	bank.tick(tl, lv, 0.1)
	_ok(tl.laws.is_empty() and int((tl.states["s1:bank"] as Dictionary)["friend"]) < 0 and tl.said.any(func(x: String) -> bool: return x.contains("note from K of House One in Town s1")), "long unpaid: the house sours, and a note finds him first")
	_ok(TownBank.called(s, 0).is_empty(), "nobody is out for it yet")
	s.chronicle.t += 1440
	bank.tick(tl, lv, 0.1)
	bank.tick(tl, lv, 0.1)
	_ok(tl.laws.is_empty() and TownBank.called(s, 0).size() == 1, "the next day somebody sets out, once, and the law has heard nothing")
	r = bank.choose(tl, lv, b1, "bank:repay:all")
	_ok(bool(r["ok"]) and not (TownBank.rec_of(lv)["debts"] as Dictionary).has("s1"), "the debt repaid")
	s.chronicle.t = 1440 * 60
	var act := (TownCatalog.kind("bank")["acts"] as Array)[1] as Dictionary
	r = bank.handle(tl, lv, b1, act, {"day": 60})
	_ok(bool(r["ok"]) and (r["effects"] as Array) == [{"coin": -20}], "a venture's stake is paid through the effects")  # theme-lint: ok (effect key)
	var wact := (TownCatalog.kind("money_changer")["acts"] as Array)[0] as Dictionary
	bank.handle(tl, lv, mc, wact, {"day": 60})
	_ok(_has_choice("bank:weigh:0", tl) and _has_choice("bank:weigh:2", tl), "the weighing game shows three coins")
	var w: Dictionary = TownBank.rec_of(lv)["weigh"]
	var pz := TownBank.weigh_puzzle(42, "s1", 60, int(w["serial"]), 3, 5)
	var before := s.surfaces.money
	r = bank.choose(tl, lv, mc, "bank:weigh:%d" % int(pz["clipped"]))
	_ok(bool(r["right"]) and s.surfaces.money == before + 10 and tl.main_text != "", "spotting the clipped coin pays the bounty")
	bank.choose(tl, lv, mc, "bank:fx")
	_ok(_has_choice("bank:mbuy:1", tl), "the changer's marks page")
	before = s.surfaces.money
	r = bank.choose(tl, lv, mc, "bank:mbuy:1")
	_ok(bool(r["ok"]) and s.surfaces.money < before and int(TownBank.rec_of(lv)["marks"]) == 1, "a mark bought")
	lv.queue_free()
