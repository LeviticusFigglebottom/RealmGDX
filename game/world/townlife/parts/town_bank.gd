class_name TownBank
extends RefCounted
## Cloud CT part `bank` (docs/cloud/ct/TOWN_LIFE.md section 4): the counting house and the changer's bench.
##
## A kind that has a `bank` object in its file is served by this part: its `services` (account, credit, note, fx)
## are offered on the card's main page (extra_choices), its acts with `"handler": "bank"` (a caravan venture, the
## weighing game, a week's grace, the night at the vault) come to handle(). Tunables and every word are in that
## `bank` object; this file names no kind and no good.
##
## The rules are pure static functions on the slot's part record (TownLifeLog.part(slot, "bank")), so the test runs
## them without a world; the instance methods only read the world (day, seed, crises, friendship, fame), move coin
## through the one purse (TownLife.pay) and show pages (TownLife.show_page).
##
## The record (PLYR town_life.parts.bank, per slot):
##   accounts  sid -> {bal, day (interest paid to), rob_day (robberies settled to), guard_until (day, -1 none)}
##   debts     sid -> {bid, principal, owed, due (day), late_weeks, deed (bool: gone to the law), told (the day he was reminded of
##             it, -1), call ({} or the collector's own record, ValleyDebtCollector), fine (the fine it became, -1)}
##   robbed    [day, coin] of the last robbery nobody has yet spoken of, or []
##   notes     [{id, from (sid), amount, day}]       letters of credit carried, cashed in another town only
##   ventures  [{sid, stake, due (day), pay}]         the return is drawn when bought, credited to the account at due
##   marks     int                                    marks carried (the changer's)
##   weigh     {sid, day, serial} or {}               the weighing game on the bench now
##   serial    int                                    this part's draw counter (ids, ventures, the game)
##   tick_day  int                                    the last day debts were settled on the frame
##
## Bounded (VISION 2.1): a balance stops at balance_cap and earns on at most interest_cap; borrowing stops at
## credit_cap and a late debt at late_cap_bp of what was lent; a town's vault is robbed at most once in each
## rob_quiet_days window (the window is the recovery), drawn from the seed and the day on STREAM_TWN_ACT.

const PART := "bank"
const BP := 10000
const MAX_WEEKS := 520
const DAY := 1440
const MORNING := 7.0
const CLERKS := "clerk-"      # before the number of a letter that the clerk of the home market wrote
const _ChronicleFmt := preload("res://core/chronicle_format.gd")


# ------------------------------------------------------------------ the record (pure)

## The record with every key present and every number an int (a save's JSON numbers come back as floats).
static func norm(rec: Dictionary) -> Dictionary:
	var acc: Dictionary = {}
	for k: Variant in (rec.get("accounts", {}) as Dictionary).keys():
		var a: Dictionary = (rec["accounts"] as Dictionary)[k]
		acc[String(k)] = {"bal": int(a.get("bal", 0)), "day": int(a.get("day", -1)), "rob_day": int(a.get("rob_day", -1)),
			"guard_until": int(a.get("guard_until", -1))}
	var debts: Dictionary = {}
	for k: Variant in (rec.get("debts", {}) as Dictionary).keys():
		var d: Dictionary = (rec["debts"] as Dictionary)[k]
		debts[String(k)] = {"bid": String(d.get("bid", "")), "principal": int(d.get("principal", 0)), "owed": int(d.get("owed", 0)),
			"due": int(d.get("due", 0)), "late_weeks": int(d.get("late_weeks", 0)), "deed": bool(d.get("deed", false)),
			"told": int(d.get("told", -1)), "fine": int(d.get("fine", -1)), "call": _norm_call(d.get("call", {}))}
	var notes: Array = []
	for n_v: Variant in (rec.get("notes", []) as Array):
		var n: Dictionary = n_v
		notes.append({"id": String(n.get("id", "")), "from": String(n.get("from", "")), "amount": int(n.get("amount", 0)), "day": int(n.get("day", 0))})
	var vents: Array = []
	for v_v: Variant in (rec.get("ventures", []) as Array):
		var v: Dictionary = v_v
		vents.append({"sid": String(v.get("sid", "")), "stake": int(v.get("stake", 0)), "due": int(v.get("due", 0)), "pay": int(v.get("pay", 0))})
	var wg: Dictionary = {}
	var w_v: Variant = rec.get("weigh", {})
	if w_v is Dictionary and not (w_v as Dictionary).is_empty():
		wg = {"sid": String((w_v as Dictionary).get("sid", "")), "day": int((w_v as Dictionary).get("day", 0)), "serial": int((w_v as Dictionary).get("serial", 0))}
	rec["accounts"] = acc
	rec["debts"] = debts
	rec["notes"] = notes
	rec["ventures"] = vents
	rec["marks"] = int(rec.get("marks", 0))
	rec["weigh"] = wg
	rec["serial"] = int(rec.get("serial", 0))
	rec["tick_day"] = int(rec.get("tick_day", -1))
	var rb: Variant = rec.get("robbed", [])
	rec["robbed"] = [int((rb as Array)[0]), int((rb as Array)[1])] if rb is Array and (rb as Array).size() == 2 else []
	return rec


static func _norm_call(v: Variant) -> Dictionary:
	if not (v is Dictionary) or (v as Dictionary).is_empty():
		return {}
	var c: Dictionary = v
	return {"stage": String(c.get("stage", "due")), "from": int(c.get("from", 0)), "until": int(c.get("until", 0)), "paid": int(c.get("paid", 0)),
		"asked": bool(c.get("asked", false)), "extra": int(c.get("extra", 0))}


## The account at `sid` (opened empty, settled from `today`, when there is none).
static func account(rec: Dictionary, sid: String, today: int) -> Dictionary:
	var accs: Dictionary = rec["accounts"]
	if not accs.has(sid):
		accs[sid] = {"bal": 0, "day": today, "rob_day": today, "guard_until": -1}
	return accs[sid]


static func balance(rec: Dictionary, sid: String) -> int:
	return int(((rec["accounts"] as Dictionary).get(sid, {}) as Dictionary).get("bal", 0))


static func _ent(sid: String) -> int:
	return absi(("bank:" + sid).hash()) + 1


## Interest for the whole weeks since the account's `day`: interest_bp_week on at most interest_cap, the balance
## never past balance_cap. Returns the copper added.
static func accrue(acc: Dictionary, cfg: Dictionary, today: int) -> int:
	var weeks := (today - int(acc["day"])) / 7
	if weeks <= 0:
		return 0
	var gain := 0
	var cap := int(cfg.get("balance_cap", 5000))
	for i in mini(weeks, MAX_WEEKS):
		var bal := int(acc["bal"])
		var g := mini(bal, int(cfg.get("interest_cap", 2000))) * int(cfg.get("interest_bp_week", 50)) / BP
		g = mini(g, maxi(0, cap - bal))
		if g <= 0:
			break
		acc["bal"] = bal + g
		gain += g
	acc["day"] = int(acc["day"]) + weeks * 7
	return gain


## The robbery multiplier for a town's crises now: the largest of rob_crisis_x over them (1 with none).
static func rob_mult(cfg: Dictionary, crises: Array) -> float:
	var m := 1.0
	var x: Dictionary = cfg.get("rob_crisis_x", {}) as Dictionary
	for c: Variant in crises:
		m = maxf(m, float(x.get(String(c), 1.0)))
	return m


## The day in window `bucket` (rob_quiet_days long) on which `sid`'s vault is robbed, -1 for none: at most one a
## window, drawn from the seed (STREAM_TWN_ACT), more likely while the town is in unrest or at war.
static func rob_day_in(seed: int, sid: String, bucket: int, crises: Array, cfg: Dictionary) -> int:
	var quiet := maxi(1, int(cfg.get("rob_quiet_days", 30)))
	var p := clampf(float(cfg.get("rob_p_day", 0.003)) * float(quiet) * rob_mult(cfg, crises), 0.0, 0.5)
	if RealmRng.draw_f01(seed, _ent(sid), RealmRng.STREAM_TWN_ACT, bucket, 0x7B) >= p:
		return -1
	return bucket * quiet + RealmRng.draw_int_range(seed, _ent(sid), RealmRng.STREAM_TWN_ACT, bucket, 0x7C, 0, quiet - 1)


static func robbed_on(seed: int, sid: String, day: int, crises: Array, cfg: Dictionary) -> bool:
	var quiet := maxi(1, int(cfg.get("rob_quiet_days", 30)))
	return day >= 0 and rob_day_in(seed, sid, day / quiet, crises, cfg) == day


## The days in (from_day, to_day] on which `sid`'s vault was robbed (looking back at most rob_lookback_days).
static func robberies(seed: int, sid: String, from_day: int, to_day: int, crises: Array, cfg: Dictionary) -> Array:
	var out: Array = []
	var quiet := maxi(1, int(cfg.get("rob_quiet_days", 30)))
	var lo := maxi(maxi(from_day, to_day - int(cfg.get("rob_lookback_days", 90))), -1)
	if to_day <= lo:
		return out
	for b in range(maxi(0, (lo + 1) / quiet), to_day / quiet + 1):
		var d := rob_day_in(seed, sid, b, crises, cfg)
		if d > lo and d <= to_day:
			out.append(d)
	return out


## A robbery's toll on one account on `day`: rob_share_bp of the balance, none while the guarantee runs.
static func rob_account(acc: Dictionary, cfg: Dictionary, day: int) -> int:
	if int(acc.get("guard_until", -1)) >= day:
		return 0
	var loss := int(acc["bal"]) * int(cfg.get("rob_share_bp", 2500)) / BP
	acc["bal"] = int(acc["bal"]) - loss
	return loss


## Brings the account at `sid` up to `today`: robberies since it was last settled, interest, matured ventures.
## Returns {interest, lost, guarded (robberies the guarantee covered), venture_paid, venture_lost}.
static func settle_account(rec: Dictionary, cfg: Dictionary, seed: int, sid: String, today: int, crises: Array) -> Dictionary:
	var out := {"interest": 0, "lost": 0, "guarded": 0, "venture_paid": 0, "venture_lost": 0}
	var accs: Dictionary = rec["accounts"]
	if accs.has(sid):
		var acc: Dictionary = accs[sid]
		for d: int in robberies(seed, sid, int(acc["rob_day"]), today, crises, cfg):
			var l := rob_account(acc, cfg, d)
			if int(acc.get("guard_until", -1)) >= d:
				out["guarded"] = int(out["guarded"]) + 1
			out["lost"] = int(out["lost"]) + l
		acc["rob_day"] = maxi(int(acc["rob_day"]), today)
		out["interest"] = accrue(acc, cfg, today)
	var keep: Array = []
	for v: Dictionary in (rec["ventures"] as Array):
		if String(v["sid"]) == sid and int(v["due"]) <= today:
			if int(v["pay"]) > 0:
				var a := account(rec, sid, today)
				a["bal"] = mini(int(cfg.get("balance_cap", 5000)), int(a["bal"]) + int(v["pay"]))
				out["venture_paid"] = int(out["venture_paid"]) + int(v["pay"])
			else:
				out["venture_lost"] = int(out["venture_lost"]) + 1
		else:
			keep.append(v)
	rec["ventures"] = keep
	return out


## Deposits `amount` (the caller holds `money`). {ok, n, why}: n is what went in (capped at balance_cap).
static func deposit(rec: Dictionary, cfg: Dictionary, sid: String, amount: int, money: int, today: int) -> Dictionary:
	if amount <= 0 or amount > money:
		return {"ok": false, "n": 0, "why": "no_money"}
	var acc := account(rec, sid, today)
	var n := mini(amount, int(cfg.get("balance_cap", 5000)) - int(acc["bal"]))
	if n <= 0:
		return {"ok": false, "n": 0, "why": "balance_full"}
	acc["bal"] = int(acc["bal"]) + n
	return {"ok": true, "n": n, "why": ""}


static func withdraw(rec: Dictionary, sid: String, amount: int) -> Dictionary:
	var accs: Dictionary = rec["accounts"]
	if amount <= 0 or not accs.has(sid) or amount > int((accs[sid] as Dictionary)["bal"]):
		return {"ok": false, "n": 0, "why": "no_balance"}
	var acc: Dictionary = accs[sid]
	acc["bal"] = int(acc["bal"]) - amount
	return {"ok": true, "n": amount, "why": ""}


static func guard_fee(rec: Dictionary, cfg: Dictionary, sid: String) -> int:
	return maxi(int(cfg.get("guard_fee_min", 5)), balance(rec, sid) * int(cfg.get("guard_fee_bp", 200)) / BP)


## Buys the house's guarantee for guard_days from today. {ok, fee, until, why}.
static func buy_guard(rec: Dictionary, cfg: Dictionary, sid: String, today: int, money: int) -> Dictionary:
	if not (rec["accounts"] as Dictionary).has(sid):
		return {"ok": false, "fee": 0, "until": -1, "why": "no_balance"}
	var fee := guard_fee(rec, cfg, sid)
	if fee > money:
		return {"ok": false, "fee": fee, "until": -1, "why": "no_money"}
	var acc: Dictionary = (rec["accounts"] as Dictionary)[sid]
	acc["guard_until"] = today + int(cfg.get("guard_days", 28))
	return {"ok": true, "fee": fee, "until": int(acc["guard_until"]), "why": ""}


# ------------------------------------------------------------------ borrowing (pure)

## How much a house at a town of `wealth` lends on a name of `fame` and a friendship of `friend` (a soured house
## lends less), 0..credit_cap.
static func credit_limit(cfg: Dictionary, wealth: int, fame: int, friend: int) -> int:
	var base: Array = cfg.get("credit_base", [20, 40, 80, 120]) as Array
	var b := int(base[clampi(wealth, 0, base.size() - 1)]) if not base.is_empty() else 0
	return clampi(b + fame * int(cfg.get("credit_per_fame", 4)) + friend * int(cfg.get("credit_per_friend", 2)), 0, int(cfg.get("credit_cap", 400)))


static func has_default(rec: Dictionary) -> bool:
	for d: Dictionary in (rec["debts"] as Dictionary).values():
		if bool(d["deed"]):
			return true
	return false


## Borrows `amount` at `sid` (business `bid`) within `limit`. {ok, n, owed, due, why}.
static func borrow(rec: Dictionary, cfg: Dictionary, sid: String, bid: String, amount: int, limit: int, today: int) -> Dictionary:
	if (rec["debts"] as Dictionary).has(sid):
		return {"ok": false, "why": "credit_open"}
	if amount <= 0 or amount > limit or has_default(rec):
		return {"ok": false, "why": "credit_refused"}
	var owed := amount + amount * int(cfg.get("credit_fee_bp", 1000)) / BP
	var due := today + int(cfg.get("credit_days", 14))
	(rec["debts"] as Dictionary)[sid] = {"bid": bid, "principal": amount, "owed": owed, "due": due, "late_weeks": 0, "deed": false, "told": -1, "fine": -1, "call": {}}
	return {"ok": true, "n": amount, "owed": owed, "due": due, "why": ""}


## Brings the debt at `sid` up to `today`: each whole week late adds late_bp_week of the principal (up to
## late_cap_bp of it in all) and sours the house (late_friend each). Once the collector is out for it, it stands still: what he
## asks is what was said. {late_new (weeks), friend, owed}.
static func settle_debt(rec: Dictionary, cfg: Dictionary, sid: String, today: int) -> Dictionary:
	var out := {"late_new": 0, "friend": 0, "owed": 0}
	var debts: Dictionary = rec["debts"]
	if not debts.has(sid):
		return out
	var d: Dictionary = debts[sid]
	var late_days := today - int(d["due"])
	if late_days > 0 and not bool(d["deed"]) and (d["call"] as Dictionary).is_empty():
		var weeks := (late_days + 6) / 7   # the first late day counts as a late week
		var add := weeks - int(d["late_weeks"])
		if add > 0:
			var cap := int(d["principal"]) * int(cfg.get("late_cap_bp", 20000)) / BP
			var grow := int(d["principal"]) * int(cfg.get("late_bp_week", 1000)) / BP * add
			if int(d["owed"]) < cap:
				d["owed"] = mini(cap, int(d["owed"]) + grow)
			d["late_weeks"] = weeks
			out["late_new"] = add
			out["friend"] = int(cfg.get("late_friend", -5)) * add
	out["owed"] = int(d["owed"])
	return out


## What the house does today about the debt at `sid`: "remind" (the day before it is due, or the first day after it that he can
## be told: once, where and when), "send" (its collector sets out: call_after days late, and never before the day after he was
## told), "" else. Nobody is called a debtor who was not told first, and the watch never comes before a person has.
static func step(rec: Dictionary, cfg: Dictionary, sid: String, today: int) -> String:
	var d: Dictionary = (rec["debts"] as Dictionary).get(sid, {})
	if d.is_empty() or bool(d["deed"]) or not (d["call"] as Dictionary).is_empty():
		return ""
	if int(d["told"]) < 0:
		return "remind" if today >= int(d["due"]) - 1 else ""
	return "send" if today >= int(d["due"]) + int(cfg.get("call_after", 3)) and today > int(d["told"]) else ""


## Repays up to `amount` of the debt at `sid` (the caller holds `money`). {ok, n, left, why}.
static func repay(rec: Dictionary, sid: String, amount: int, money: int) -> Dictionary:
	var debts: Dictionary = rec["debts"]
	if not debts.has(sid):
		return {"ok": false, "n": 0, "left": 0, "why": "credit_none"}
	var d: Dictionary = debts[sid]
	var n := mini(amount, int(d["owed"]))
	if n <= 0 or n > money:
		return {"ok": false, "n": 0, "left": int(d["owed"]), "why": "no_money"}
	d["owed"] = int(d["owed"]) - n
	var left := int(d["owed"])
	if left <= 0:
		debts.erase(sid)
	return {"ok": true, "n": n, "left": left, "why": ""}


## A friend's week of grace: the due day of the debt at `sid` moves grace_days later. {ok, due}.
static func grace(rec: Dictionary, cfg: Dictionary, sid: String) -> Dictionary:
	var debts: Dictionary = rec["debts"]
	if not debts.has(sid):
		return {"ok": false, "due": -1}
	var d: Dictionary = debts[sid]
	d["due"] = int(d["due"]) + int(cfg.get("grace_days", 7))
	d["told"] = -1                       # he is told the new day in its time, and the collector goes home
	if not bool(d["deed"]):
		d["call"] = {}
	return {"ok": true, "due": int(d["due"])}


# ------------------------------------------------------------------ letters of credit (pure)

static func note_fee(cfg: Dictionary, amount: int) -> int:
	return maxi(int(cfg.get("note_fee_min", 3)), amount * int(cfg.get("note_fee_bp", 500)) / BP)


## Buys a letter for `amount` at `sid`: costs amount + the fee. {ok, cost, id, why}.
static func write_note(rec: Dictionary, cfg: Dictionary, sid: String, amount: int, money: int, today: int) -> Dictionary:
	if (rec["notes"] as Array).size() >= int(cfg.get("notes_max", 5)):
		return {"ok": false, "cost": 0, "id": "", "why": "notes_full"}
	var cost := amount + note_fee(cfg, amount)
	if amount <= 0 or cost > money:
		return {"ok": false, "cost": cost, "id": "", "why": "no_money"}
	rec["serial"] = int(rec["serial"]) + 1
	var id := "%s-%d-%d" % [sid, today, int(rec["serial"])]
	(rec["notes"] as Array).append({"id": id, "from": sid, "amount": amount, "day": today})
	return {"ok": true, "cost": cost, "id": id, "why": ""}


## Cashes letter `id` at `sid`: refused for a letter the slot does not carry (a forgery) and in the town that wrote
## it. {ok, n, why}.
static func cash_note(rec: Dictionary, sid: String, id: String) -> Dictionary:
	var notes: Array = rec["notes"]
	for i in notes.size():
		var n: Dictionary = notes[i]
		if String(n["id"]) != id:
			continue
		if String(n["from"]) == sid:
			return {"ok": false, "n": 0, "why": "note_same_town"}
		notes.remove_at(i)
		return {"ok": true, "n": int(n["amount"]), "why": ""}
	return {"ok": false, "n": 0, "why": "note_unknown"}


# ------------------------------------------------------------------ ventures, the vault (pure)

## Puts `stake` on a caravan from `sid`: its return (nothing at venture_fail_p, else venture_win_bp of the stake) is
## drawn now and credited to the account at `sid` venture_days later. {ok, due, why}.
static func venture(rec: Dictionary, cfg: Dictionary, seed: int, sid: String, stake: int, today: int) -> Dictionary:
	if (rec["ventures"] as Array).size() >= int(cfg.get("ventures_max", 3)):
		return {"ok": false, "due": -1, "why": "venture_full"}
	rec["serial"] = int(rec["serial"]) + 1
	var k := int(rec["serial"])
	var pay := 0
	if RealmRng.draw_f01(seed, _ent(sid), RealmRng.STREAM_TWN_ACT, k, 0x7E) >= float(cfg.get("venture_fail_p", 0.4)):
		var wb: Array = cfg.get("venture_win_bp", [12000, 22500]) as Array
		pay = stake * RealmRng.draw_int_range(seed, _ent(sid), RealmRng.STREAM_TWN_ACT, k, 0x7F, int(wb[0]), int(wb[1])) / BP
	var due := today + int(cfg.get("venture_days", 3))
	(rec["ventures"] as Array).append({"sid": sid, "stake": stake, "due": due, "pay": pay})
	return {"ok": true, "due": due, "why": ""}


## What a cracked vault at a town of `wealth` yields: half to all of `vault[wealth]`.
static func vault_take(cfg: Dictionary, seed: int, sid: String, wealth: int, serial: int) -> int:
	var v: Array = cfg.get("vault", [80, 200, 400, 800]) as Array
	var top := int(v[clampi(wealth, 0, v.size() - 1)]) if not v.is_empty() else 0
	return top * RealmRng.draw_int_range(seed, _ent(sid), RealmRng.STREAM_TWN_ACT, serial, 0x80, 5000, 10000) / BP


# ------------------------------------------------------------------ the changer (pure)

## A mark's worth in copper at `sid` on `day`: base x a seeded rate_bp per town and day x the crisis's crisis_bp.
static func fx_rate(fx: Dictionary, seed: int, sid: String, day: int, crises: Array = []) -> int:
	var rb: Array = fx.get("rate_bp", [9000, 11000]) as Array
	var bp := RealmRng.draw_int_range(seed, _ent(sid), RealmRng.STREAM_TWN_ACT, day, 0x81, int(rb[0]), int(rb[1]))
	var cbp := BP
	var cx: Dictionary = fx.get("crisis_bp", {}) as Dictionary
	for c: Variant in crises:
		cbp = maxi(cbp, int(cx.get(String(c), BP)))
	return maxi(1, int(fx.get("base", 100)) * bp / BP * cbp / BP)


static func fx_buy_cost(fx: Dictionary, rate: int, n: int, favour: bool) -> int:
	var raw := rate * n
	return raw + (0 if favour else (raw * int(fx.get("fee_bp", 400)) + BP - 1) / BP)


static func fx_sell_got(fx: Dictionary, rate: int, n: int, favour: bool) -> int:
	var raw := rate * n
	return raw - (0 if favour else (raw * int(fx.get("fee_bp", 400)) + BP - 1) / BP)


## Buys `n` marks at `rate` (the caller holds `money`). {ok, n, cost, why}.
static func buy_marks(rec: Dictionary, fx: Dictionary, rate: int, n: int, money: int, favour: bool) -> Dictionary:
	n = mini(n, int(fx.get("cap", 20)) - int(rec["marks"]))
	if n <= 0:
		return {"ok": false, "n": 0, "cost": 0, "why": "marks_full"}
	var cost := fx_buy_cost(fx, rate, n, favour)
	if cost > money:
		return {"ok": false, "n": 0, "cost": cost, "why": "no_money"}
	rec["marks"] = int(rec["marks"]) + n
	return {"ok": true, "n": n, "cost": cost, "why": ""}


static func sell_marks(rec: Dictionary, fx: Dictionary, rate: int, n: int, favour: bool) -> Dictionary:
	n = mini(n, int(rec["marks"]))
	if n <= 0:
		return {"ok": false, "n": 0, "got": 0, "why": "no_marks"}
	rec["marks"] = int(rec["marks"]) - n
	return {"ok": true, "n": n, "got": fx_sell_got(fx, rate, n, favour), "why": ""}


## The weighing game's coins: {coins [{grains, edge (index)}], clipped (index)}. Good coins weigh 58..60 grains
## (wear), the clipped one 55..57: the scales tell the truth, the edges do not.
static func weigh_puzzle(seed: int, sid: String, day: int, serial: int, n: int, edges: int) -> Dictionary:
	var ent := _ent(sid)
	var key := day * 64 + (serial & 63)
	var clipped := RealmRng.draw_int_range(seed, ent, RealmRng.STREAM_TWN_ACT, key, 0x90, 0, maxi(0, n - 1))
	var coins: Array = []
	for i in n:
		var g := 60 - RealmRng.draw_int_range(seed, ent, RealmRng.STREAM_TWN_ACT, key, 0x91 + i, 3 if i == clipped else 0, 5 if i == clipped else 2)
		coins.append({"grains": g, "edge": RealmRng.draw_int_range(seed, ent, RealmRng.STREAM_TWN_ACT, key, 0xA0 + i, 0, maxi(0, edges - 1))})
	return {"pieces": coins, "clipped": clipped}


## Sets the game on the bench at `sid` today.
static func weigh_start(rec: Dictionary, sid: String, day: int) -> Dictionary:
	rec["serial"] = int(rec["serial"]) + 1
	rec["weigh"] = {"sid": sid, "day": day, "serial": int(rec["serial"])}
	return rec["weigh"]


## The player picks coin `pick`. {ok, right, clipped}: refused when no game is on this bench today; the game ends.
static func weigh_answer(rec: Dictionary, seed: int, sid: String, day: int, pick: int, n: int, edges: int) -> Dictionary:
	var w: Dictionary = rec.get("weigh", {}) as Dictionary
	if w.is_empty() or String(w["sid"]) != sid or int(w["day"]) != day:
		return {"ok": false, "right": false, "clipped": -1}
	var pz := weigh_puzzle(seed, sid, day, int(w["serial"]), n, edges)
	rec["weigh"] = {}
	return {"ok": true, "right": pick == int(pz["clipped"]), "clipped": int(pz["clipped"])}


# ------------------------------------------------------------------ the world side

static func cfg_of(biz: Dictionary) -> Dictionary:
	return TownCatalog.kind(String(biz.get("kind", ""))).get(PART, {}) as Dictionary


static func _session(lv: Node) -> Object:
	return lv.get(&"session") if lv != null else null


static func _slot(lv: Node) -> int:
	return int(lv.get(&"local_slot")) if lv != null else 0


static func _seed(lv: Node) -> int:
	var s := _session(lv)
	return int(s.get(&"world_seed")) if s != null else 1


static func rec_of(lv: Node) -> Dictionary:
	return norm(TownLifeLog.of(_session(lv)).part(_slot(lv), PART))


static func _money_word() -> String:
	return String(TownCatalog.top().get("money_word", ""))


static func _w(cfg: Dictionary, key: String, v: Dictionary = {}) -> String:
	var vv := v.duplicate()
	vv["money"] = _money_word()
	var own: Dictionary = cfg.get("words", {}) as Dictionary
	if not own.has(key):                 # a hall that cashes letters has the bank's words for what is the same
		own = (TownCatalog.kind(PART).get(PART, {}) as Dictionary).get("words", {})
	return TownModel.fill(String(own.get(key, "")), vv)


## A day as people say it: "day 24 of Ciderfall".
static func day_name(d: int) -> String:
	var said := _ChronicleFmt.format_calendar_tick(d * DAY).get_slice(",", 0)
	return said.left(1).to_lower() + said.substr(1)


static func cfg_word(key: String) -> String:
	return _w({}, key)


func _day_w(cfg: Dictionary, d: int) -> String:
	return _w(cfg, "day_fmt", {"d": day_name(d)})


## The due day with the days left to it.
func _due_w(cfg: Dictionary, lv: Node, d: int) -> String:
	var left := d - int(TownLife.today(lv))
	return _day_w(cfg, d) if left < 1 else _w(cfg, "due_tomorrow" if left == 1 else "due_in", {"day": _day_w(cfg, d), "n": left})


static func _town_name(tl: Object, lv: Node, sid: String) -> String:
	return String((tl.call(&"town_of", lv, sid) as Dictionary).get("name", ""))


## In his journal: after a night or a wait many lines come at once, and a day he owes by must not be the one he missed.
static func write_down(s: Object, slot: int, title: String, line: String) -> void:
	var sf: Object = s.get(&"surfaces") if s != null else null
	if sf != null and sf.has_method(&"submit"):
		sf.call(&"submit", slot, &"add_journal", {"kind": &"road", "title": title, "body": line})
		sf.call(&"flush")


## The debts of `slot` its houses' collector is out for, or that stand on the name for him (ValleyDebtCollector.debts): the
## records themselves, each with its `sid`.
static func called(s: Object, slot: int) -> Array:
	var log := TownLifeLog.of(s)
	if log == null or log.part(slot, PART).is_empty():
		return []
	var debts: Dictionary = log.part(slot, PART).get("debts", {})
	var out: Array = []
	for sid: String in debts.keys():
		var d: Dictionary = debts[sid]
		if d.get("call") is Dictionary and not (d["call"] as Dictionary).is_empty():
			d["sid"] = sid
			out.append(d)
	return out


## Whether `slot` owes any house of the towns but the one at `but_sid`: the houses write to one another.
static func owes(s: Object, slot: int, but_sid := "") -> bool:
	var log := TownLifeLog.of(s)
	return log != null and (log.part(slot, PART).get("debts", {}) as Dictionary).keys().any(func(k: Variant) -> bool: return String(k) != but_sid)


## Whether he owes another house than this one: a town's, or the clerk's at the home market.
static func owes_elsewhere(lv: Node, sid: String) -> bool:
	var s := _session(lv)
	return owes(s, _slot(lv), sid) or (s is ValleySession and ValleyDebtCollector.owes_clerk(s as ValleySession, _slot(lv)))


## The debt is closed, whoever took the coin.
static func strike(s: Object, slot: int, sid: String) -> void:
	(TownLifeLog.of(s).part(slot, PART).get("debts", {}) as Dictionary).erase(sid)


## Whether this house keeps accounts (a bank, not a changer or a hall that only cashes letters).
static func keeps(biz: Dictionary) -> bool:
	return "account" in (cfg_of(biz).get("services", []) as Array)


## He was robbed of `taken` on the road (ValleyDefeat.pay): the next morning he hears where coin is safe.
static func robbed(s: Object, slot: int, taken: int) -> void:
	var log := TownLifeLog.of(s)
	var ch: Object = s.get(&"chronicle") if s != null else null
	if log != null and ch != null:
		log.part(slot, PART)["robbed"] = [int(ch.call(&"get_tick")) / DAY, taken]


## The morning after: the nearest house that keeps coin, by name; "" when he keeps coin at one, or the time is not come.
func _after_robbery(tl: Object, lv: Node, rec: Dictionary) -> String:
	var r: Array = rec["robbed"]
	if r.is_empty() or int(TownLife.today(lv)) <= int(r[0]) or TownLife.hour_of(lv) < MORNING:
		return ""
	rec["robbed"] = []
	if (rec["accounts"] as Dictionary).values().any(func(a: Dictionary) -> bool: return int(a["bal"]) > 0):
		return ""
	var pa: Variant = lv.get(&"player_actor")
	if not (pa is Node3D):
		return ""
	var at := (pa as Node3D).global_position
	var best: Dictionary = {}
	for b: Dictionary in tl.call(&"businesses", lv) as Array:
		if keeps(b) and (best.is_empty() or (b["pos"] as Vector3).distance_to(at) < (best["pos"] as Vector3).distance_to(at)):
			best = b
	var cfg: Dictionary = TownCatalog.kind(PART).get(PART, {}) as Dictionary
	var table: Variant = ValleyTravelPlaces.ensure(lv).use_point("counting_house") if lv is LivingValley else null      # theme-lint: ok (a place id)
	if table is Vector3 and (best.is_empty() or (table as Vector3).distance_to(at) < (best["pos"] as Vector3).distance_to(at)):
		return _w(cfg, "after_robbery_clerk", {"n": int(r[1]), "town": String((_session(lv) as ValleySession).settlement_name(AwayTown.home_of(lv)))})
	return _w(cfg, "after_robbery", {"n": int(r[1]), "house": String(best["name"]), "town": _town_name(tl, lv, String(best["sid"]))}) if not best.is_empty() else ""


## Settles the account and the debt at `biz`'s town and applies what the house now thinks of you. Returns the news.
func _settle(tl: Object, lv: Node, biz: Dictionary) -> String:
	var cfg := cfg_of(biz)
	var rec := rec_of(lv)
	var sid := String(biz["sid"])
	var today := int(TownLife.today(lv))
	var r := settle_account(rec, cfg, _seed(lv), sid, today, tl.call(&"crises_at", lv, sid) as Array)
	var news: Array = []
	if int(r["lost"]) > 0:
		news.append(_w(cfg, "news_robbed", {"n": int(r["lost"])}))
	if int(r["guarded"]) > 0:
		news.append(_w(cfg, "news_guarded"))
	if int(r["interest"]) > 0:
		news.append(_w(cfg, "news_interest", {"n": int(r["interest"])}))
	if int(r["venture_paid"]) > 0:
		news.append(_w(cfg, "news_venture", {"n": int(r["venture_paid"])}))
	if int(r["venture_lost"]) > 0:
		news.append(_w(cfg, "news_venture_lost"))
	var t := _settle_debt_at(tl, lv, rec, cfg, sid, today, biz)
	if t != "":
		news.append(t)
	return "\n".join(PackedStringArray(news))


func _settle_debt_at(tl: Object, lv: Node, rec: Dictionary, cfg: Dictionary, sid: String, today: int, biz: Dictionary) -> String:
	var d := settle_debt(rec, cfg, sid, today)
	var effs: Array = []
	var text := ""
	if int(d["late_new"]) > 0:
		effs.append({"friend": int(d["friend"])})
		text = _w(cfg, "news_late", {"n": int(d["owed"])})
	if not effs.is_empty() and not biz.is_empty():
		var st: Dictionary = tl.call(&"state_of", lv, biz) as Dictionary
		tl.call(&"apply_effects", lv, biz, st, effs)
		TownLifeLog.of(_session(lv)).set_biz(_slot(lv), String(biz["bid"]), st)
	return text


## What a house does about its debt today (`step`), and what he is told of it.
func _step_at(tl: Object, lv: Node, rec: Dictionary, cfg: Dictionary, sid: String, today: int, biz: Dictionary) -> String:
	var d: Dictionary = (rec["debts"] as Dictionary).get(sid, {})
	var said := {"n": int(d.get("owed", 0)), "house": String(biz.get("name", "")), "keeper": String(biz.get("keeper", "")), "town": _town_name(tl, lv, sid)}
	match step(rec, cfg, sid, today):
		"remind":
			d["told"] = today
			said["due"] = _due_w(cfg, lv, int(d["due"]))
			return _w(cfg, "told" if today <= int(d["due"]) else "told_late", said)
		"send":
			var now := int(_session(lv).get(&"chronicle").call(&"get_tick"))
			d["call"] = {"stage": "due", "from": now, "until": now + int(cfg.get("call_days", 21)) * DAY, "paid": 0, "asked": false, "extra": 0}
			d["sid"] = sid                   # the one who is named is the one who comes
			return ValleyDebtCollector.word("sent", {"place": said["town"], "name": ValleyDebtCollector.name_of(_session(lv), d)})
	return ""


## The debt at `sid` stands on his name now, as the fine `fid` the watch asks for (ValleyRoadTravel.post_debt).
static func posted(s: Object, slot: int, sid: String, fid: int) -> void:
	var log := TownLifeLog.of(s)
	var d: Dictionary = (log.part(slot, PART).get("debts", {}) as Dictionary).get(sid, {})
	if d.is_empty():
		return
	d["deed"] = true
	d["fine"] = fid
	var bid := String(d["bid"])
	var st := log.biz(slot, bid)
	if not st.is_empty():
		st["friend"] = maxi(-100, int(st.get("friend", 0)) + int((TownCatalog.kind(bid.get_slice(":", 1)).get(PART, {}) as Dictionary).get("default_friend", -30)))


## The fine a debt has become: {} when it has not, or it is not on the list any more.
static func fine_of(s: Object, slot: int, d: Dictionary) -> Dictionary:
	var sf: Object = s.get(&"surfaces") if s != null else null
	if int(d.get("fine", -1)) < 0 or sf == null or not sf.has_method(&"player_state"):
		return {}
	for f: Dictionary in (sf.call(&"player_state", slot) as Dictionary).get("fines", []):
		if int(f.get("id", -1)) == int(d["fine"]):
			return f
	return {}


## On the frame: once a valley day, every debt is brought up to date (a debt runs late whether or not you visit).
func tick(tl: Object, lv: Node, _dt: float) -> void:
	var s := _session(lv)
	if s == null:
		return
	var log := TownLifeLog.of(s)
	if log == null:
		return
	var raw := log.part(_slot(lv), PART)
	if raw.is_empty():
		return
	var today := int(TownLife.today(lv))
	if int(raw.get("tick_day", -1)) == today and (raw.get("robbed", []) as Array).is_empty():
		return
	var rec := norm(raw)
	var morning := _after_robbery(tl, lv, rec)
	if morning != "":
		tl.call(&"_toast", lv, morning)
		write_down(s, _slot(lv), String(cfg_word("robbed_title")), morning)
	if int(rec["tick_day"]) == today or TownLife.hour_of(lv) < MORNING:      # no boy brings a note at midnight
		return
	rec["tick_day"] = today
	for sid: String in (rec["debts"] as Dictionary).keys():
		var d: Dictionary = (rec["debts"] as Dictionary)[sid]
		var biz: Dictionary = tl.call(&"business", lv, String(d["bid"])) as Dictionary
		var cfg := cfg_of(biz) if not biz.is_empty() else (TownCatalog.kind(String(d["bid"]).get_slice(":", 1)).get(PART, {}) as Dictionary)
		if cfg.is_empty():
			continue
		if bool(d["deed"]) and bool(fine_of(s, _slot(lv), d).get("paid", false)):      # paid to the watch: the house has its money
			strike(s, _slot(lv), sid)
			continue
		var t := _settle_debt_at(tl, lv, rec, cfg, sid, today, biz)
		var told := _step_at(tl, lv, rec, cfg, sid, today, biz)
		for line: String in [t, told]:
			if line != "":
				tl.call(&"_toast", lv, line)
		if told != "":
			write_down(s, _slot(lv), String(biz.get("name", _town_name(tl, lv, sid))), told)


## The services on a served kind's main card.
func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	var cfg := cfg_of(biz)
	var out: Array = []
	if cfg.is_empty() or bool(tl.call(&"banned", st)) or not bool(tl.call(&"is_open_now", lv, biz)):
		return out
	for sv: Variant in (cfg.get("services", []) as Array):
		var k := String(sv)
		if k == "note" and not keeps(biz) and letters(lv, String(biz["sid"])).is_empty():
			continue                         # a hall cashes letters and writes none
		out.append({"id": "bank:" + k, "text": _w(cfg, k), "enabled": true, "hint": _w(cfg, k + "_hint")})
	return out


## An act with `"handler": "bank"`: by its role (thief: the vault; friend: grace) or its id (venture, weigh).
func handle(tl: Object, lv: Node, biz: Dictionary, act: Dictionary, ctx: Dictionary) -> Dictionary:
	var cfg := cfg_of(biz)
	var sid := String(biz["sid"])
	var today := int(ctx.get("day", TownLife.today(lv)))
	var rec := rec_of(lv)
	var k := TownCatalog.kind(String(biz["kind"]))
	if k.get("thief", {}) is Dictionary and String((k.get("thief", {}) as Dictionary).get("id", "")) == String(act.get("id", "")):
		return _crack(tl, lv, biz, act, rec, cfg)
	if k.get("friend", {}) is Dictionary and String((k.get("friend", {}) as Dictionary).get("id", "")) == String(act.get("id", "")):
		_settle(tl, lv, biz)
		var g := grace(rec, cfg, sid)
		return {"ok": bool(g["ok"]), "text": _w(cfg, "grace_done", {"due": _day_w(cfg, int(g["due"]))}) if bool(g["ok"]) else _w(cfg, "grace_none"), "effects": []}
	if cfg.has("weigh"):
		weigh_start(rec, sid, today)
		_present_weigh(tl, lv, biz, "")
		return {"ok": true, "text": "", "effects": []}
	# the venture: the act's cost is the stake
	var stake := int(act.get("cost", 0))
	var v := venture(rec, cfg, _seed(lv), sid, stake, today)
	if not bool(v["ok"]):
		return {"ok": false, "text": _w(cfg, String(v["why"])), "effects": []}
	return {"ok": true, "text": _w(cfg, "venture_done", {"n": stake, "days": int(cfg.get("venture_days", 3))}), "effects": [{"coin": -stake}]}  # theme-lint: ok (the contract's effect key / core word key)


func _crack(tl: Object, lv: Node, biz: Dictionary, act: Dictionary, rec: Dictionary, cfg: Dictionary) -> Dictionary:
	var st: Dictionary = tl.call(&"state_of", lv, biz) as Dictionary
	var serial := int(st.get("serial", 0))
	var res := TownModel.resolve(biz, act, {"seed": _seed(lv), "slot": _slot(lv), "serial": serial, "friend": int(st.get("friend", 0)), "busy": 0.0})
	if res.get("won", false) == true:
		var sid := String(biz["sid"])
		var take := vault_take(cfg, _seed(lv), sid, int(biz.get("wealth", 1)), serial)
		(res["effects"] as Array).append({"coin": take})  # theme-lint: ok (the contract's effect key / core word key)
		var text := String(res["text"]) + " " + _w(cfg, "vault_take", {"n": take})
		if (rec["accounts"] as Dictionary).has(sid):
			var lost := rob_account((rec["accounts"] as Dictionary)[sid], cfg, int(TownLife.today(lv)))
			if lost > 0:
				text += " " + _w(cfg, "vault_hit_you", {"n": lost})
		res["text"] = text
	return res


## Card choices "bank:...".
func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var cfg := cfg_of(biz)
	var parts := id.split(":")
	var op := parts[1] if parts.size() > 1 else ""
	var arg := parts[2] if parts.size() > 2 else ""
	if cfg.is_empty() or bool(tl.call(&"banned", tl.call(&"state_of", lv, biz))) or not bool(tl.call(&"is_open_now", lv, biz)):
		return {"ok": false, "text": ""}
	var s := _session(lv)
	var slot := _slot(lv)
	var money := TownLife.money_of(s, slot)
	var sid := String(biz["sid"])
	var today := int(TownLife.today(lv))
	var rec := rec_of(lv)
	var r: Dictionary = {}
	var text := ""
	match op:
		"account", "credit", "note", "fx":
			text = _settle(tl, lv, biz) if op != "fx" else ""
		"dep":
			_settle(tl, lv, biz)
			r = deposit(rec, cfg, sid, money if arg == "all" else int(arg), money, today)
			if bool(r["ok"]):
				tl.call(&"pay", lv, -int(r["n"]))
				text = _w(cfg, "done_deposit", {"n": int(r["n"])})
			op = "account"
		"wd":
			_settle(tl, lv, biz)
			r = withdraw(rec, sid, balance(rec, sid) if arg == "all" else int(arg))
			if bool(r["ok"]):
				tl.call(&"pay", lv, int(r["n"]))
				text = _w(cfg, "done_withdraw", {"n": int(r["n"])})
			op = "account"
		"guard":
			_settle(tl, lv, biz)
			r = buy_guard(rec, cfg, sid, today, money)
			if bool(r["ok"]):
				tl.call(&"pay", lv, -int(r["fee"]))
				text = _w(cfg, "done_guard", {"until": _day_w(cfg, int(r["until"]))})
			op = "account"
		"borrow":
			_settle(tl, lv, biz)
			r = {"ok": false, "why": "credit_elsewhere"} if owes_elsewhere(lv, sid) else borrow(rec, cfg, sid, String(biz["bid"]), int(arg), _limit(tl, lv, biz, cfg), today)
			if bool(r["ok"]):
				tl.call(&"pay", lv, int(r["n"]))
				text = _w(cfg, "done_borrow", {"n": int(r["n"]), "owed": int(r["owed"]), "due": _due_w(cfg, lv, int(r["due"])), "house": String(biz["name"]), "town": _town_name(tl, lv, sid)})
			op = "credit"
		"repay":
			_settle(tl, lv, biz)
			var debt: Dictionary = (rec["debts"] as Dictionary).get(sid, {})
			var fine := fine_of(s, slot, debt)
			if fine.is_empty() or bool(fine.get("paid", false)):
				r = repay(rec, sid, int(debt.get("owed", 0)) if arg == "all" else int(arg), money)
				if bool(r["ok"]):
					tl.call(&"pay", lv, -int(r["n"]))
			else:
				r = _lift_fine(s, slot, sid, fine, money)
			if bool(r["ok"]):
				text = _w(cfg, "done_repaid" if int(r["left"]) <= 0 else "done_repay", {"n": int(r["n"]), "left": int(r["left"])})
			op = "credit"
		"write":
			r = write_note(rec, cfg, sid, int(arg), money, today)
			if bool(r["ok"]):
				tl.call(&"pay", lv, -int(r["cost"]))
				text = _w(cfg, "done_write", {"n": int(arg)})
			op = "note"
		"cash":
			var nid := id.substr(("bank:cash:").length())
			r = _cash_clerks(s, slot, int(biz.get("sid", "").trim_prefix("s")), nid) if nid.begins_with(CLERKS) else cash_note(rec, sid, nid)
			if bool(r["ok"]):
				tl.call(&"pay", lv, int(r["n"]))
				text = _w(cfg, "done_cash", {"n": int(r["n"])})
			op = "note"
		"mbuy", "msell":
			var fx: Dictionary = cfg.get("fx", {}) as Dictionary
			var rate := fx_rate(fx, _seed(lv), sid, today, tl.call(&"crises_at", lv, sid) as Array)
			var fav := _favour(lv, fx)
			if op == "mbuy":
				r = buy_marks(rec, fx, rate, int(arg), money, fav)
				if bool(r["ok"]):
					tl.call(&"pay", lv, -int(r["cost"]))
					text = _w(cfg, "done_buy", {"n": int(r["n"]), "cost": int(r["cost"])})
			else:
				r = sell_marks(rec, fx, rate, int(rec["marks"]) if arg == "all" else int(arg), fav)
				if bool(r["ok"]):
					tl.call(&"pay", lv, int(r["got"]))
					text = _w(cfg, "done_sell", {"n": int(r["n"]), "got": int(r["got"])})
			op = "fx"
		"weigh":
			var wg: Dictionary = cfg.get("weigh", {}) as Dictionary
			var edges := ((cfg.get("words", {}) as Dictionary).get("edges", []) as Array).size()
			r = weigh_answer(rec, _seed(lv), sid, today, int(arg), int(wg.get("n", 3)), edges)
			if not bool(r["ok"]):
				text = _w(cfg, "weigh_gone")
			else:
				var n := int(wg.get("reward", 10)) if bool(r["right"]) else int(wg.get("miss_cost", 3))
				var effs: Array = [{"coin": n if bool(r["right"]) else -mini(n, money)},  # theme-lint: ok (the contract's effect key / core word key)
					{"friend": int(wg.get("friend_win", 2)) if bool(r["right"]) else int(wg.get("friend_miss", -1))}]
				var st: Dictionary = tl.call(&"state_of", lv, biz) as Dictionary
				tl.call(&"apply_effects", lv, biz, st, effs)
				TownLifeLog.of(s).set_biz(slot, String(biz["bid"]), st)
				text = _w(cfg, "weigh_win" if bool(r["right"]) else "weigh_miss", {"n": n})
			tl.call(&"present_main", lv, text)
			return {"ok": bool(r["ok"]), "text": text, "right": bool(r.get("right", false))}
		_:
			return {"ok": false, "text": ""}
	if not r.is_empty() and not bool(r.get("ok", false)):
		text = _w(cfg, String(r.get("why", "")), {"n": int(cfg.get("balance_cap", 0))})
	match op:
		"account": _present_account(tl, lv, biz, text)
		"credit": _present_credit(tl, lv, biz, text)
		"note": _present_note(tl, lv, biz, text)
		"fx": _present_fx(tl, lv, biz, text)
	return {"ok": r.get("ok", true) == true, "text": text}


## A debt that stands on his name is paid where he owes it, and is off his name.
func _lift_fine(s: Object, slot: int, sid: String, fine: Dictionary, money: int) -> Dictionary:
	var n := int(fine["amount"])
	if money < n:
		return {"ok": false, "why": "no_money"}
	var sf: Object = s.get(&"surfaces")
	sf.call(&"submit", slot, &"pay", {"kind": &"fine", "fine_id": int(fine["id"])})
	sf.call(&"flush")
	if s.has_method(&"reconcile_purses"):
		s.call(&"reconcile_purses")
	strike(s, slot, sid)
	return {"ok": true, "n": n, "left": 0}


## The letters he carries that this house of `sid` could cash: [{id, n, from, here (it wrote it itself)}], the towns' own and
## those of the clerk at the home market.
static func letters(lv: Node, sid: String, tl: Object = null) -> Array:
	var out: Array = []
	for nt: Dictionary in rec_of(lv)["notes"] as Array:
		out.append({"id": String(nt["id"]), "n": int(nt["amount"]), "from": _town_name(tl, lv, String(nt["from"])) if tl != null else "", "here": String(nt["from"]) == sid})
	var s := _session(lv)
	if s is ValleySession and (s as ValleySession).hub_m8 != null:
		var all: Dictionary = (s as ValleySession).hub_m8.civic.letters_of_credit
		for lid: Variant in all.keys():
			var l: Dictionary = all[lid]
			if int(l["owner_slot"]) == _slot(lv) and not bool(l["redeemed"]):
				out.append({"id": CLERKS + str(int(lid)), "n": int(l["net_payout"]), "from": (s as ValleySession).settlement_name(int(l["issuer_branch_id"])),
					"here": "s%d" % int(l["issuer_branch_id"]) == sid})
	return out


## Cashes a letter the clerk of the home market wrote. {ok, n, why}: the caller pays.
static func _cash_clerks(s: Object, slot: int, sid: int, id: String) -> Dictionary:
	if s is ValleySession and (s as ValleySession).hub_m8 != null:
		var l: Dictionary = (s as ValleySession).hub_m8.civic.letters_of_credit.get(id.trim_prefix(CLERKS).to_int(), {})
		if not l.is_empty() and int(l["owner_slot"]) == slot and not bool(l["redeemed"]):
			if int(l["issuer_branch_id"]) == sid:
				return {"ok": false, "n": 0, "why": "note_same_town"}
			l["redeemed"] = true
			l["redeemed_branch_id"] = sid
			return {"ok": true, "n": int(l["net_payout"]), "why": ""}
	return {"ok": false, "n": 0, "why": "note_unknown"}


func _favour(lv: Node, fx: Dictionary) -> bool:
	var b := String(fx.get("favour_buff", ""))
	return b != "" and b in TownLifeLog.of(_session(lv)).buffs_at(_slot(lv), TownLife.now_min(lv))


func _limit(tl: Object, lv: Node, biz: Dictionary, cfg: Dictionary) -> int:
	var st: Dictionary = tl.call(&"state_of", lv, biz) as Dictionary
	var fame := TownLifeLog.of(_session(lv)).fame(_slot(lv), String(biz["sid"]))
	return credit_limit(cfg, int(biz.get("wealth", 1)), fame, int(st.get("friend", 0)))


func _purse_fact(lv: Node) -> Dictionary:
	return {"k": TownCatalog.word("fact_purse"), "v": "%d %s" % [TownLife.money_of(_session(lv), _slot(lv)), _money_word()]}  # theme-lint: ok (the contract's effect key / core word key)


func _back() -> Dictionary:
	return {"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""}


func _page(tl: Object, lv: Node, biz: Dictionary, title_key: String, body: String, facts: Array, choices: Array) -> Dictionary:
	var cfg := cfg_of(biz)
	choices.append(_back())
	return tl.call(&"show_page", lv, PART, {"title": _w(cfg, title_key, {"name": String(biz["name"])}), "subtitle": String(biz["keeper"]),
		"body": body, "facts": facts, "choices": choices, "show_hints": true}) as Dictionary


static func _join(a: String, b: String) -> String:
	return a + ("\n\n" + b if a != "" and b != "" else b)


func _present_account(tl: Object, lv: Node, biz: Dictionary, extra: String) -> Dictionary:
	var cfg := cfg_of(biz)
	var rec := rec_of(lv)
	var sid := String(biz["sid"])
	var money := TownLife.money_of(_session(lv), _slot(lv))
	var bal := balance(rec, sid)
	var cap := int(cfg.get("balance_cap", 5000))
	var ch: Array = []
	for a_v: Variant in (cfg.get("amounts", [10, 50]) as Array):
		var n := int(a_v)
		ch.append({"id": "bank:dep:%d" % n, "text": _w(cfg, "deposit", {"n": n}), "enabled": money >= n and bal + n <= cap, "hint": ""})
	ch.append({"id": "bank:dep:all", "text": _w(cfg, "deposit_all"), "enabled": money > 0 and bal < cap, "hint": ""})
	for a_v: Variant in (cfg.get("amounts", [10, 50]) as Array):
		var n := int(a_v)
		ch.append({"id": "bank:wd:%d" % n, "text": _w(cfg, "withdraw", {"n": n}), "enabled": bal >= n, "hint": ""})
	ch.append({"id": "bank:wd:all", "text": _w(cfg, "withdraw_all"), "enabled": bal > 0, "hint": ""})
	var fee := guard_fee(rec, cfg, sid)
	ch.append({"id": "bank:guard", "text": _w(cfg, "guard", {"days": int(cfg.get("guard_days", 28)), "fee": fee}),
		"enabled": bal > 0 and money >= fee, "hint": _w(cfg, "guard_hint")})
	var facts: Array = [{"k": _w(cfg, "fact_balance"), "v": "%d %s" % [bal, _money_word()]}, _purse_fact(lv)]
	var gu := int(((rec["accounts"] as Dictionary).get(sid, {}) as Dictionary).get("guard_until", -1))
	if gu >= int(TownLife.today(lv)):
		facts.append({"k": _w(cfg, "fact_guard"), "v": _day_w(cfg, gu)})
	var rate := "%.1f" % (float(int(cfg.get("interest_bp_week", 50))) / 100.0)
	return _page(tl, lv, biz, "account_title", _join(extra, _w(cfg, "account_body", {"rate": rate})), facts, ch)


func _present_credit(tl: Object, lv: Node, biz: Dictionary, extra: String) -> Dictionary:
	var cfg := cfg_of(biz)
	var rec := rec_of(lv)
	var sid := String(biz["sid"])
	var money := TownLife.money_of(_session(lv), _slot(lv))
	var limit := _limit(tl, lv, biz, cfg)
	var ch: Array = []
	var body := _w(cfg, "credit_body", {"limit": limit, "days": int(cfg.get("credit_days", 14)),
		"fee": int(cfg.get("credit_fee_bp", 1000)) / 100})
	var facts: Array = [{"k": _w(cfg, "fact_limit"), "v": "%d %s" % [limit, _money_word()]}, _purse_fact(lv)]
	var debts: Dictionary = rec["debts"]
	if debts.has(sid):
		var d: Dictionary = debts[sid]
		var owed := int(d["owed"])
		var late := int(TownLife.today(lv)) > int(d["due"])
		var fine := fine_of(_session(lv), _slot(lv), d)
		if not fine.is_empty():
			owed = int(fine["amount"])
		body = _join(body, _w(cfg, "credit_posted" if not fine.is_empty() else ("credit_late" if late else "credit_owed"), {"owed": owed, "due": _due_w(cfg, lv, int(d["due"]))}))
		facts.push_front({"k": _w(cfg, "fact_owed"), "v": "%d %s" % [owed, _money_word()]})
		for a_v: Variant in (cfg.get("amounts", [10, 50]) as Array):
			var n := int(a_v)
			if n < owed and fine.is_empty():
				ch.append({"id": "bank:repay:%d" % n, "text": _w(cfg, "repay", {"n": n}), "enabled": money >= n, "hint": ""})
		ch.append({"id": "bank:repay:all", "text": _w(cfg, "repay_all", {"n": owed}), "enabled": money >= owed, "hint": ""})
	else:
		var elsewhere := owes_elsewhere(lv, sid)
		var refused := has_default(rec) or elsewhere
		for a_v: Variant in (cfg.get("credit_amounts", [20, 50, 100]) as Array):
			var n := int(a_v)
			var owed2 := n + n * int(cfg.get("credit_fee_bp", 1000)) / BP
			ch.append({"id": "bank:borrow:%d" % n, "text": _w(cfg, "borrow", {"n": n}), "enabled": n <= limit and not refused,
				"hint": _w(cfg, "borrow_hint", {"owed": owed2, "due": _due_w(cfg, lv, int(TownLife.today(lv)) + int(cfg.get("credit_days", 14)))})})
		if refused or limit <= 0:
			body = _join(body, _w(cfg, "credit_elsewhere" if elsewhere else "credit_refused"))
	return _page(tl, lv, biz, "credit_title", _join(extra, body), facts, ch)


func _present_note(tl: Object, lv: Node, biz: Dictionary, extra: String) -> Dictionary:
	var cfg := cfg_of(biz)
	var rec := rec_of(lv)
	var sid := String(biz["sid"])
	var money := TownLife.money_of(_session(lv), _slot(lv))
	var ch: Array = []
	var full := (rec["notes"] as Array).size() >= int(cfg.get("notes_max", 5))
	for a_v: Variant in (cfg.get("note_amounts", [50, 100]) as Array if keeps(biz) else []):
		var n := int(a_v)
		var cost := n + note_fee(cfg, n)
		ch.append({"id": "bank:write:%d" % n, "text": _w(cfg, "write", {"n": n, "cost": cost}), "enabled": money >= cost and not full, "hint": ""})
	var carried := letters(lv, sid, tl)
	for nt: Dictionary in carried:
		ch.append({"id": "bank:cash:" + String(nt["id"]), "text": _w(cfg, "cash_here" if bool(nt["here"]) else "cash", {"n": int(nt["n"]), "from": String(nt["from"])}),
			"enabled": not bool(nt["here"]), "hint": ""})
	var facts: Array = [{"k": _w(cfg, "fact_notes"), "v": str(carried.size())}, _purse_fact(lv)]
	var body := _w(cfg, "note_body", {"fee": int(cfg.get("note_fee_bp", 500)) / 100})
	return _page(tl, lv, biz, "note_title", _join(extra, body), facts, ch)


func _present_fx(tl: Object, lv: Node, biz: Dictionary, extra: String) -> Dictionary:
	var cfg := cfg_of(biz)
	var fx: Dictionary = cfg.get("fx", {}) as Dictionary
	var rec := rec_of(lv)
	var sid := String(biz["sid"])
	var money := TownLife.money_of(_session(lv), _slot(lv))
	var rate := fx_rate(fx, _seed(lv), sid, int(TownLife.today(lv)), tl.call(&"crises_at", lv, sid) as Array)
	var fav := _favour(lv, fx)
	var marks := int(rec["marks"])
	var room := int(fx.get("cap", 20)) - marks
	var ch: Array = []
	for n: int in [1, 5]:
		var cost := fx_buy_cost(fx, rate, n, fav)
		ch.append({"id": "bank:mbuy:%d" % n, "text": _w(cfg, "buy_marks", {"n": n, "cost": cost}), "enabled": room >= n and money >= cost, "hint": ""})
	ch.append({"id": "bank:msell:1", "text": _w(cfg, "sell_marks", {"n": 1, "got": fx_sell_got(fx, rate, 1, fav)}), "enabled": marks >= 1, "hint": ""})
	if marks > 1:
		ch.append({"id": "bank:msell:all", "text": _w(cfg, "sell_marks", {"n": marks, "got": fx_sell_got(fx, rate, marks, fav)}), "enabled": true, "hint": ""})
	var facts: Array = [{"k": _w(cfg, "fact_rate"), "v": "%d %s" % [rate, _money_word()]}, {"k": _w(cfg, "fact_marks"), "v": str(marks)}, _purse_fact(lv)]
	var body := _w(cfg, "fx_body", {"rate": rate, "fee": 0 if fav else int(fx.get("fee_bp", 400)) / 100})
	return _page(tl, lv, biz, "fx_title", _join(extra, body), facts, ch)


func _present_weigh(tl: Object, lv: Node, biz: Dictionary, extra: String) -> Dictionary:
	var cfg := cfg_of(biz)
	var wg: Dictionary = cfg.get("weigh", {}) as Dictionary
	var words: Dictionary = cfg.get("words", {}) as Dictionary
	var edges: Array = words.get("edges", []) as Array
	var nth: Array = words.get("nth", []) as Array
	var rec := rec_of(lv)
	var w: Dictionary = rec["weigh"]
	var ch: Array = []
	if not w.is_empty():
		var pz := weigh_puzzle(_seed(lv), String(w["sid"]), int(w["day"]), int(w["serial"]), int(wg.get("n", 3)), edges.size())
		var i := 0
		for c_v: Variant in (pz["pieces"] as Array):
			var c: Dictionary = c_v
			ch.append({"id": "bank:weigh:%d" % i, "text": _w(cfg, "weigh_piece", {"nth": String(nth[i]) if i < nth.size() else str(i + 1),
				"grains": int(c["grains"]), "edge": String(edges[int(c["edge"])]) if int(c["edge"]) < edges.size() else ""}), "enabled": true, "hint": ""})
			i += 1
	return _page(tl, lv, biz, "weigh_title", _join(extra, _w(cfg, "weigh_body")), [_purse_fact(lv)], ch)
