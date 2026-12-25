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
##   debts     sid -> {bid, principal, owed, due (day), late_weeks, deed (bool: gone to the law)}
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


# ------------------------------------------------------------------ the record (pure)

## The record with every key present and every number an int (a save's JSON numbers come back as floats).
static func norm(rec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var acc: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:38")
	for k: Variant in (rec.get("accounts", {}) as Dictionary).keys():
		var a: Dictionary = (rec["accounts"] as Dictionary)[k]
		acc[String(k)] = {"bal": int(a.get("bal", 0)), "day": int(a.get("day", -1)), "rob_day": int(a.get("rob_day", -1)),
			"guard_until": int(a.get("guard_until", -1))}
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:42")
	var debts: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:43")
	for k: Variant in (rec.get("debts", {}) as Dictionary).keys():
		var d: Dictionary = (rec["debts"] as Dictionary)[k]
		debts[String(k)] = {"bid": String(d.get("bid", "")), "principal": int(d.get("principal", 0)), "owed": int(d.get("owed", 0)),
			"due": int(d.get("due", 0)), "late_weeks": int(d.get("late_weeks", 0)), "deed": bool(d.get("deed", false))}
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:47")
	var notes: Array = []
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:48")
	for n_v: Variant in (rec.get("notes", []) as Array):
		var n: Dictionary = n_v
		notes.append({"id": String(n.get("id", "")), "from": String(n.get("from", "")), "amount": int(n.get("amount", 0)), "day": int(n.get("day", 0))})
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:51")
	var vents: Array = []
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:52")
	for v_v: Variant in (rec.get("ventures", []) as Array):
		var v: Dictionary = v_v
		vents.append({"sid": String(v.get("sid", "")), "stake": int(v.get("stake", 0)), "due": int(v.get("due", 0)), "pay": int(v.get("pay", 0))})
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:55")
	var wg: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:56")
	var w_v: Variant = rec.get("weigh", {})
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:57")
	if w_v is Dictionary and not (w_v as Dictionary).is_empty():
		wg = {"sid": String((w_v as Dictionary).get("sid", "")), "day": int((w_v as Dictionary).get("day", 0)), "serial": int((w_v as Dictionary).get("serial", 0))}
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:59")
	rec["accounts"] = acc
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:60")
	rec["debts"] = debts
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:61")
	rec["notes"] = notes
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:62")
	rec["ventures"] = vents
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:63")
	rec["marks"] = int(rec.get("marks", 0))
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:64")
	rec["weigh"] = wg
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:65")
	rec["serial"] = int(rec.get("serial", 0))
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:66")
	rec["tick_day"] = int(rec.get("tick_day", -1))
	zzt = LoadTrace.zz(zzt, "town_bank.gd norm:67")
	return rec


## The account at `sid` (opened empty, settled from `today`, when there is none).
static func account(rec: Dictionary, sid: String, today: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var accs: Dictionary = rec["accounts"]
	zzt = LoadTrace.zz(zzt, "town_bank.gd account:73")
	if not accs.has(sid):
		accs[sid] = {"bal": 0, "day": today, "rob_day": today, "guard_until": -1}
	zzt = LoadTrace.zz(zzt, "town_bank.gd account:75")
	return accs[sid]


static func balance(rec: Dictionary, sid: String) -> int:
	var zzt := Time.get_ticks_usec()
	return int(((rec["accounts"] as Dictionary).get(sid, {}) as Dictionary).get("bal", 0))


static func _ent(sid: String) -> int:
	var zzt := Time.get_ticks_usec()
	return absi(("bank:" + sid).hash()) + 1


## Interest for the whole weeks since the account's `day`: interest_bp_week on at most interest_cap, the balance
## never past balance_cap. Returns the copper added.
static func accrue(acc: Dictionary, cfg: Dictionary, today: int) -> int:
	var zzt := Time.get_ticks_usec()
	var weeks := (today - int(acc["day"])) / 7
	zzt = LoadTrace.zz(zzt, "town_bank.gd accrue:90")
	if weeks <= 0:
		return 0
	zzt = LoadTrace.zz(zzt, "town_bank.gd accrue:92")
	var gain := 0
	zzt = LoadTrace.zz(zzt, "town_bank.gd accrue:93")
	var cap := int(cfg.get("balance_cap", 5000))
	zzt = LoadTrace.zz(zzt, "town_bank.gd accrue:94")
	for i in mini(weeks, MAX_WEEKS):
		var bal := int(acc["bal"])
		var g := mini(bal, int(cfg.get("interest_cap", 2000))) * int(cfg.get("interest_bp_week", 50)) / BP
		g = mini(g, maxi(0, cap - bal))
		if g <= 0:
			break
		acc["bal"] = bal + g
		gain += g
	zzt = LoadTrace.zz(zzt, "town_bank.gd accrue:102")
	acc["day"] = int(acc["day"]) + weeks * 7
	zzt = LoadTrace.zz(zzt, "town_bank.gd accrue:103")
	return gain


## The robbery multiplier for a town's crises now: the largest of rob_crisis_x over them (1 with none).
static func rob_mult(cfg: Dictionary, crises: Array) -> float:
	var zzt := Time.get_ticks_usec()
	var m := 1.0
	zzt = LoadTrace.zz(zzt, "town_bank.gd rob_mult:109")
	var x: Dictionary = cfg.get("rob_crisis_x", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_bank.gd rob_mult:110")
	for c: Variant in crises:
		m = maxf(m, float(x.get(String(c), 1.0)))
	zzt = LoadTrace.zz(zzt, "town_bank.gd rob_mult:112")
	return m


## The day in window `bucket` (rob_quiet_days long) on which `sid`'s vault is robbed, -1 for none: at most one a
## window, drawn from the seed (STREAM_TWN_ACT), more likely while the town is in unrest or at war.
static func rob_day_in(seed: int, sid: String, bucket: int, crises: Array, cfg: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var quiet := maxi(1, int(cfg.get("rob_quiet_days", 30)))
	zzt = LoadTrace.zz(zzt, "town_bank.gd rob_day_in:119")
	var p := clampf(float(cfg.get("rob_p_day", 0.003)) * float(quiet) * rob_mult(cfg, crises), 0.0, 0.5)
	zzt = LoadTrace.zz(zzt, "town_bank.gd rob_day_in:120")
	if RealmRng.draw_f01(seed, _ent(sid), RealmRng.STREAM_TWN_ACT, bucket, 0x7B) >= p:
		return -1
	zzt = LoadTrace.zz(zzt, "town_bank.gd rob_day_in:122")
	return bucket * quiet + RealmRng.draw_int_range(seed, _ent(sid), RealmRng.STREAM_TWN_ACT, bucket, 0x7C, 0, quiet - 1)


static func robbed_on(seed: int, sid: String, day: int, crises: Array, cfg: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var quiet := maxi(1, int(cfg.get("rob_quiet_days", 30)))
	zzt = LoadTrace.zz(zzt, "town_bank.gd robbed_on:127")
	return day >= 0 and rob_day_in(seed, sid, day / quiet, crises, cfg) == day


## The days in (from_day, to_day] on which `sid`'s vault was robbed (looking back at most rob_lookback_days).
static func robberies(seed: int, sid: String, from_day: int, to_day: int, crises: Array, cfg: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_bank.gd robberies:133")
	var quiet := maxi(1, int(cfg.get("rob_quiet_days", 30)))
	zzt = LoadTrace.zz(zzt, "town_bank.gd robberies:134")
	var lo := maxi(maxi(from_day, to_day - int(cfg.get("rob_lookback_days", 90))), -1)
	zzt = LoadTrace.zz(zzt, "town_bank.gd robberies:135")
	if to_day <= lo:
		return out
	zzt = LoadTrace.zz(zzt, "town_bank.gd robberies:137")
	for b in range(maxi(0, (lo + 1) / quiet), to_day / quiet + 1):
		var d := rob_day_in(seed, sid, b, crises, cfg)
		if d > lo and d <= to_day:
			out.append(d)
	zzt = LoadTrace.zz(zzt, "town_bank.gd robberies:141")
	return out


## A robbery's toll on one account on `day`: rob_share_bp of the balance, none while the guarantee runs.
static func rob_account(acc: Dictionary, cfg: Dictionary, day: int) -> int:
	var zzt := Time.get_ticks_usec()
	if int(acc.get("guard_until", -1)) >= day:
		return 0
	zzt = LoadTrace.zz(zzt, "town_bank.gd rob_account:148")
	var loss := int(acc["bal"]) * int(cfg.get("rob_share_bp", 2500)) / BP
	zzt = LoadTrace.zz(zzt, "town_bank.gd rob_account:149")
	acc["bal"] = int(acc["bal"]) - loss
	zzt = LoadTrace.zz(zzt, "town_bank.gd rob_account:150")
	return loss


## Brings the account at `sid` up to `today`: robberies since it was last settled, interest, matured ventures.
## Returns {interest, lost, guarded (robberies the guarantee covered), venture_paid, venture_lost}.
static func settle_account(rec: Dictionary, cfg: Dictionary, seed: int, sid: String, today: int, crises: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {"interest": 0, "lost": 0, "guarded": 0, "venture_paid": 0, "venture_lost": 0}
	zzt = LoadTrace.zz(zzt, "town_bank.gd settle_account:157")
	var accs: Dictionary = rec["accounts"]
	zzt = LoadTrace.zz(zzt, "town_bank.gd settle_account:158")
	if accs.has(sid):
		var acc: Dictionary = accs[sid]
		for d: int in robberies(seed, sid, int(acc["rob_day"]), today, crises, cfg):
			var l := rob_account(acc, cfg, d)
			if int(acc.get("guard_until", -1)) >= d:
				out["guarded"] = int(out["guarded"]) + 1
			out["lost"] = int(out["lost"]) + l
		acc["rob_day"] = maxi(int(acc["rob_day"]), today)
		out["interest"] = accrue(acc, cfg, today)
	zzt = LoadTrace.zz(zzt, "town_bank.gd settle_account:167")
	var keep: Array = []
	zzt = LoadTrace.zz(zzt, "town_bank.gd settle_account:168")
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
	zzt = LoadTrace.zz(zzt, "town_bank.gd settle_account:178")
	rec["ventures"] = keep
	zzt = LoadTrace.zz(zzt, "town_bank.gd settle_account:179")
	return out


## Deposits `amount` (the caller holds `money`). {ok, n, why}: n is what went in (capped at balance_cap).
static func deposit(rec: Dictionary, cfg: Dictionary, sid: String, amount: int, money: int, today: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if amount <= 0 or amount > money:
		return {"ok": false, "n": 0, "why": "no_money"}
	zzt = LoadTrace.zz(zzt, "town_bank.gd deposit:186")
	var acc := account(rec, sid, today)
	zzt = LoadTrace.zz(zzt, "town_bank.gd deposit:187")
	var n := mini(amount, int(cfg.get("balance_cap", 5000)) - int(acc["bal"]))
	zzt = LoadTrace.zz(zzt, "town_bank.gd deposit:188")
	if n <= 0:
		return {"ok": false, "n": 0, "why": "balance_full"}
	zzt = LoadTrace.zz(zzt, "town_bank.gd deposit:190")
	acc["bal"] = int(acc["bal"]) + n
	zzt = LoadTrace.zz(zzt, "town_bank.gd deposit:191")
	return {"ok": true, "n": n, "why": ""}


static func withdraw(rec: Dictionary, sid: String, amount: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var accs: Dictionary = rec["accounts"]
	zzt = LoadTrace.zz(zzt, "town_bank.gd withdraw:196")
	if amount <= 0 or not accs.has(sid) or amount > int((accs[sid] as Dictionary)["bal"]):
		return {"ok": false, "n": 0, "why": "no_balance"}
	zzt = LoadTrace.zz(zzt, "town_bank.gd withdraw:198")
	var acc: Dictionary = accs[sid]
	zzt = LoadTrace.zz(zzt, "town_bank.gd withdraw:199")
	acc["bal"] = int(acc["bal"]) - amount
	zzt = LoadTrace.zz(zzt, "town_bank.gd withdraw:200")
	return {"ok": true, "n": amount, "why": ""}


static func guard_fee(rec: Dictionary, cfg: Dictionary, sid: String) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(int(cfg.get("guard_fee_min", 5)), balance(rec, sid) * int(cfg.get("guard_fee_bp", 200)) / BP)


## Buys the house's guarantee for guard_days from today. {ok, fee, until, why}.
static func buy_guard(rec: Dictionary, cfg: Dictionary, sid: String, today: int, money: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (rec["accounts"] as Dictionary).has(sid):
		return {"ok": false, "fee": 0, "until": -1, "why": "no_balance"}
	zzt = LoadTrace.zz(zzt, "town_bank.gd buy_guard:211")
	var fee := guard_fee(rec, cfg, sid)
	zzt = LoadTrace.zz(zzt, "town_bank.gd buy_guard:212")
	if fee > money:
		return {"ok": false, "fee": fee, "until": -1, "why": "no_money"}
	zzt = LoadTrace.zz(zzt, "town_bank.gd buy_guard:214")
	var acc: Dictionary = (rec["accounts"] as Dictionary)[sid]
	zzt = LoadTrace.zz(zzt, "town_bank.gd buy_guard:215")
	acc["guard_until"] = today + int(cfg.get("guard_days", 28))
	zzt = LoadTrace.zz(zzt, "town_bank.gd buy_guard:216")
	return {"ok": true, "fee": fee, "until": int(acc["guard_until"]), "why": ""}


# ------------------------------------------------------------------ borrowing (pure)

## How much a house at a town of `wealth` lends on a name of `fame` and a friendship of `friend` (a soured house
## lends less), 0..credit_cap.
static func credit_limit(cfg: Dictionary, wealth: int, fame: int, friend: int) -> int:
	var zzt := Time.get_ticks_usec()
	var base: Array = cfg.get("credit_base", [20, 40, 80, 120]) as Array
	zzt = LoadTrace.zz(zzt, "town_bank.gd credit_limit:225")
	var b := int(base[clampi(wealth, 0, base.size() - 1)]) if not base.is_empty() else 0
	zzt = LoadTrace.zz(zzt, "town_bank.gd credit_limit:226")
	return clampi(b + fame * int(cfg.get("credit_per_fame", 4)) + friend * int(cfg.get("credit_per_friend", 2)), 0, int(cfg.get("credit_cap", 400)))


static func has_default(rec: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	for d: Dictionary in (rec["debts"] as Dictionary).values():
		if bool(d["deed"]):
			return true
	zzt = LoadTrace.zz(zzt, "town_bank.gd has_default:233")
	return false


## Borrows `amount` at `sid` (business `bid`) within `limit`. {ok, n, owed, due, why}.
static func borrow(rec: Dictionary, cfg: Dictionary, sid: String, bid: String, amount: int, limit: int, today: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if (rec["debts"] as Dictionary).has(sid):
		return {"ok": false, "why": "credit_open"}
	zzt = LoadTrace.zz(zzt, "town_bank.gd borrow:240")
	if amount <= 0 or amount > limit or has_default(rec):
		return {"ok": false, "why": "credit_refused"}
	zzt = LoadTrace.zz(zzt, "town_bank.gd borrow:242")
	var owed := amount + amount * int(cfg.get("credit_fee_bp", 1000)) / BP
	zzt = LoadTrace.zz(zzt, "town_bank.gd borrow:243")
	var due := today + int(cfg.get("credit_days", 14))
	zzt = LoadTrace.zz(zzt, "town_bank.gd borrow:244")
	(rec["debts"] as Dictionary)[sid] = {"bid": bid, "principal": amount, "owed": owed, "due": due, "late_weeks": 0, "deed": false}
	zzt = LoadTrace.zz(zzt, "town_bank.gd borrow:245")
	return {"ok": true, "n": amount, "owed": owed, "due": due, "why": ""}


## Brings the debt at `sid` up to `today`: each whole week late adds late_bp_week of the principal (up to
## late_cap_bp of it in all) and sours the house (late_friend each); default_days late it goes to the law once.
## {late_new (weeks), friend, defaulted (newly), owed}.
static func settle_debt(rec: Dictionary, cfg: Dictionary, sid: String, today: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {"late_new": 0, "friend": 0, "defaulted": false, "owed": 0}
	zzt = LoadTrace.zz(zzt, "town_bank.gd settle_debt:253")
	var debts: Dictionary = rec["debts"]
	zzt = LoadTrace.zz(zzt, "town_bank.gd settle_debt:254")
	if not debts.has(sid):
		return out
	zzt = LoadTrace.zz(zzt, "town_bank.gd settle_debt:256")
	var d: Dictionary = debts[sid]
	zzt = LoadTrace.zz(zzt, "town_bank.gd settle_debt:257")
	var late_days := today - int(d["due"])
	zzt = LoadTrace.zz(zzt, "town_bank.gd settle_debt:258")
	if late_days > 0:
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
		if late_days >= int(cfg.get("default_days", 28)) and not bool(d["deed"]):
			d["deed"] = true
			out["defaulted"] = true
	zzt = LoadTrace.zz(zzt, "town_bank.gd settle_debt:272")
	out["owed"] = int(d["owed"])
	zzt = LoadTrace.zz(zzt, "town_bank.gd settle_debt:273")
	return out


## Repays up to `amount` of the debt at `sid` (the caller holds `money`). {ok, n, left, why}.
static func repay(rec: Dictionary, sid: String, amount: int, money: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var debts: Dictionary = rec["debts"]
	zzt = LoadTrace.zz(zzt, "town_bank.gd repay:279")
	if not debts.has(sid):
		return {"ok": false, "n": 0, "left": 0, "why": "credit_none"}
	zzt = LoadTrace.zz(zzt, "town_bank.gd repay:281")
	var d: Dictionary = debts[sid]
	zzt = LoadTrace.zz(zzt, "town_bank.gd repay:282")
	var n := mini(amount, int(d["owed"]))
	zzt = LoadTrace.zz(zzt, "town_bank.gd repay:283")
	if n <= 0 or n > money:
		return {"ok": false, "n": 0, "left": int(d["owed"]), "why": "no_money"}
	zzt = LoadTrace.zz(zzt, "town_bank.gd repay:285")
	d["owed"] = int(d["owed"]) - n
	zzt = LoadTrace.zz(zzt, "town_bank.gd repay:286")
	var left := int(d["owed"])
	zzt = LoadTrace.zz(zzt, "town_bank.gd repay:287")
	if left <= 0:
		debts.erase(sid)
	zzt = LoadTrace.zz(zzt, "town_bank.gd repay:289")
	return {"ok": true, "n": n, "left": left, "why": ""}


## A friend's week of grace: the due day of the debt at `sid` moves grace_days later. {ok, due}.
static func grace(rec: Dictionary, cfg: Dictionary, sid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var debts: Dictionary = rec["debts"]
	zzt = LoadTrace.zz(zzt, "town_bank.gd grace:295")
	if not debts.has(sid):
		return {"ok": false, "due": -1}
	zzt = LoadTrace.zz(zzt, "town_bank.gd grace:297")
	var d: Dictionary = debts[sid]
	zzt = LoadTrace.zz(zzt, "town_bank.gd grace:298")
	d["due"] = int(d["due"]) + int(cfg.get("grace_days", 7))
	zzt = LoadTrace.zz(zzt, "town_bank.gd grace:299")
	return {"ok": true, "due": int(d["due"])}


# ------------------------------------------------------------------ letters of credit (pure)

static func note_fee(cfg: Dictionary, amount: int) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(int(cfg.get("note_fee_min", 3)), amount * int(cfg.get("note_fee_bp", 500)) / BP)


## Buys a letter for `amount` at `sid`: costs amount + the fee. {ok, cost, id, why}.
static func write_note(rec: Dictionary, cfg: Dictionary, sid: String, amount: int, money: int, today: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if (rec["notes"] as Array).size() >= int(cfg.get("notes_max", 5)):
		return {"ok": false, "cost": 0, "id": "", "why": "notes_full"}
	zzt = LoadTrace.zz(zzt, "town_bank.gd write_note:312")
	var cost := amount + note_fee(cfg, amount)
	zzt = LoadTrace.zz(zzt, "town_bank.gd write_note:313")
	if amount <= 0 or cost > money:
		return {"ok": false, "cost": cost, "id": "", "why": "no_money"}
	zzt = LoadTrace.zz(zzt, "town_bank.gd write_note:315")
	rec["serial"] = int(rec["serial"]) + 1
	zzt = LoadTrace.zz(zzt, "town_bank.gd write_note:316")
	var id := "%s-%d-%d" % [sid, today, int(rec["serial"])]
	zzt = LoadTrace.zz(zzt, "town_bank.gd write_note:317")
	(rec["notes"] as Array).append({"id": id, "from": sid, "amount": amount, "day": today})
	zzt = LoadTrace.zz(zzt, "town_bank.gd write_note:318")
	return {"ok": true, "cost": cost, "id": id, "why": ""}


## Cashes letter `id` at `sid`: refused for a letter the slot does not carry (a forgery) and in the town that wrote
## it. {ok, n, why}.
static func cash_note(rec: Dictionary, sid: String, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var notes: Array = rec["notes"]
	zzt = LoadTrace.zz(zzt, "town_bank.gd cash_note:325")
	for i in notes.size():
		var n: Dictionary = notes[i]
		if String(n["id"]) != id:
			continue
		if String(n["from"]) == sid:
			return {"ok": false, "n": 0, "why": "note_same_town"}
		notes.remove_at(i)
		return {"ok": true, "n": int(n["amount"]), "why": ""}
	zzt = LoadTrace.zz(zzt, "town_bank.gd cash_note:333")
	return {"ok": false, "n": 0, "why": "note_unknown"}


# ------------------------------------------------------------------ ventures, the vault (pure)

## Puts `stake` on a caravan from `sid`: its return (nothing at venture_fail_p, else venture_win_bp of the stake) is
## drawn now and credited to the account at `sid` venture_days later. {ok, due, why}.
static func venture(rec: Dictionary, cfg: Dictionary, seed: int, sid: String, stake: int, today: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if (rec["ventures"] as Array).size() >= int(cfg.get("ventures_max", 3)):
		return {"ok": false, "due": -1, "why": "venture_full"}
	zzt = LoadTrace.zz(zzt, "town_bank.gd venture:343")
	rec["serial"] = int(rec["serial"]) + 1
	zzt = LoadTrace.zz(zzt, "town_bank.gd venture:344")
	var k := int(rec["serial"])
	zzt = LoadTrace.zz(zzt, "town_bank.gd venture:345")
	var pay := 0
	zzt = LoadTrace.zz(zzt, "town_bank.gd venture:346")
	if RealmRng.draw_f01(seed, _ent(sid), RealmRng.STREAM_TWN_ACT, k, 0x7E) >= float(cfg.get("venture_fail_p", 0.4)):
		var wb: Array = cfg.get("venture_win_bp", [12000, 22500]) as Array
		pay = stake * RealmRng.draw_int_range(seed, _ent(sid), RealmRng.STREAM_TWN_ACT, k, 0x7F, int(wb[0]), int(wb[1])) / BP
	zzt = LoadTrace.zz(zzt, "town_bank.gd venture:349")
	var due := today + int(cfg.get("venture_days", 3))
	zzt = LoadTrace.zz(zzt, "town_bank.gd venture:350")
	(rec["ventures"] as Array).append({"sid": sid, "stake": stake, "due": due, "pay": pay})
	zzt = LoadTrace.zz(zzt, "town_bank.gd venture:351")
	return {"ok": true, "due": due, "why": ""}


## What a cracked vault at a town of `wealth` yields: half to all of `vault[wealth]`.
static func vault_take(cfg: Dictionary, seed: int, sid: String, wealth: int, serial: int) -> int:
	var zzt := Time.get_ticks_usec()
	var v: Array = cfg.get("vault", [80, 200, 400, 800]) as Array
	zzt = LoadTrace.zz(zzt, "town_bank.gd vault_take:357")
	var top := int(v[clampi(wealth, 0, v.size() - 1)]) if not v.is_empty() else 0
	zzt = LoadTrace.zz(zzt, "town_bank.gd vault_take:358")
	return top * RealmRng.draw_int_range(seed, _ent(sid), RealmRng.STREAM_TWN_ACT, serial, 0x80, 5000, 10000) / BP


# ------------------------------------------------------------------ the changer (pure)

## A mark's worth in copper at `sid` on `day`: base x a seeded rate_bp per town and day x the crisis's crisis_bp.
static func fx_rate(fx: Dictionary, seed: int, sid: String, day: int, crises: Array = []) -> int:
	var zzt := Time.get_ticks_usec()
	var rb: Array = fx.get("rate_bp", [9000, 11000]) as Array
	zzt = LoadTrace.zz(zzt, "town_bank.gd fx_rate:366")
	var bp := RealmRng.draw_int_range(seed, _ent(sid), RealmRng.STREAM_TWN_ACT, day, 0x81, int(rb[0]), int(rb[1]))
	zzt = LoadTrace.zz(zzt, "town_bank.gd fx_rate:367")
	var cbp := BP
	zzt = LoadTrace.zz(zzt, "town_bank.gd fx_rate:368")
	var cx: Dictionary = fx.get("crisis_bp", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_bank.gd fx_rate:369")
	for c: Variant in crises:
		cbp = maxi(cbp, int(cx.get(String(c), BP)))
	zzt = LoadTrace.zz(zzt, "town_bank.gd fx_rate:371")
	return maxi(1, int(fx.get("base", 100)) * bp / BP * cbp / BP)


static func fx_buy_cost(fx: Dictionary, rate: int, n: int, favour: bool) -> int:
	var zzt := Time.get_ticks_usec()
	var raw := rate * n
	zzt = LoadTrace.zz(zzt, "town_bank.gd fx_buy_cost:376")
	return raw + (0 if favour else (raw * int(fx.get("fee_bp", 400)) + BP - 1) / BP)


static func fx_sell_got(fx: Dictionary, rate: int, n: int, favour: bool) -> int:
	var zzt := Time.get_ticks_usec()
	var raw := rate * n
	zzt = LoadTrace.zz(zzt, "town_bank.gd fx_sell_got:381")
	return raw - (0 if favour else (raw * int(fx.get("fee_bp", 400)) + BP - 1) / BP)


## Buys `n` marks at `rate` (the caller holds `money`). {ok, n, cost, why}.
static func buy_marks(rec: Dictionary, fx: Dictionary, rate: int, n: int, money: int, favour: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	n = mini(n, int(fx.get("cap", 20)) - int(rec["marks"]))
	zzt = LoadTrace.zz(zzt, "town_bank.gd buy_marks:387")
	if n <= 0:
		return {"ok": false, "n": 0, "cost": 0, "why": "marks_full"}
	zzt = LoadTrace.zz(zzt, "town_bank.gd buy_marks:389")
	var cost := fx_buy_cost(fx, rate, n, favour)
	zzt = LoadTrace.zz(zzt, "town_bank.gd buy_marks:390")
	if cost > money:
		return {"ok": false, "n": 0, "cost": cost, "why": "no_money"}
	zzt = LoadTrace.zz(zzt, "town_bank.gd buy_marks:392")
	rec["marks"] = int(rec["marks"]) + n
	zzt = LoadTrace.zz(zzt, "town_bank.gd buy_marks:393")
	return {"ok": true, "n": n, "cost": cost, "why": ""}


static func sell_marks(rec: Dictionary, fx: Dictionary, rate: int, n: int, favour: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	n = mini(n, int(rec["marks"]))
	zzt = LoadTrace.zz(zzt, "town_bank.gd sell_marks:398")
	if n <= 0:
		return {"ok": false, "n": 0, "got": 0, "why": "no_marks"}
	zzt = LoadTrace.zz(zzt, "town_bank.gd sell_marks:400")
	rec["marks"] = int(rec["marks"]) - n
	zzt = LoadTrace.zz(zzt, "town_bank.gd sell_marks:401")
	return {"ok": true, "n": n, "got": fx_sell_got(fx, rate, n, favour), "why": ""}


## The weighing game's coins: {coins [{grains, edge (index)}], clipped (index)}. Good coins weigh 58..60 grains
## (wear), the clipped one 55..57: the scales tell the truth, the edges do not.
static func weigh_puzzle(seed: int, sid: String, day: int, serial: int, n: int, edges: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ent := _ent(sid)
	zzt = LoadTrace.zz(zzt, "town_bank.gd weigh_puzzle:408")
	var key := day * 64 + (serial & 63)
	zzt = LoadTrace.zz(zzt, "town_bank.gd weigh_puzzle:409")
	var clipped := RealmRng.draw_int_range(seed, ent, RealmRng.STREAM_TWN_ACT, key, 0x90, 0, maxi(0, n - 1))
	zzt = LoadTrace.zz(zzt, "town_bank.gd weigh_puzzle:410")
	var coins: Array = []
	zzt = LoadTrace.zz(zzt, "town_bank.gd weigh_puzzle:411")
	for i in n:
		var g := 60 - RealmRng.draw_int_range(seed, ent, RealmRng.STREAM_TWN_ACT, key, 0x91 + i, 3 if i == clipped else 0, 5 if i == clipped else 2)
		coins.append({"grains": g, "edge": RealmRng.draw_int_range(seed, ent, RealmRng.STREAM_TWN_ACT, key, 0xA0 + i, 0, maxi(0, edges - 1))})
	zzt = LoadTrace.zz(zzt, "town_bank.gd weigh_puzzle:414")
	return {"pieces": coins, "clipped": clipped}


## Sets the game on the bench at `sid` today.
static func weigh_start(rec: Dictionary, sid: String, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	rec["serial"] = int(rec["serial"]) + 1
	zzt = LoadTrace.zz(zzt, "town_bank.gd weigh_start:420")
	rec["weigh"] = {"sid": sid, "day": day, "serial": int(rec["serial"])}
	zzt = LoadTrace.zz(zzt, "town_bank.gd weigh_start:421")
	return rec["weigh"]


## The player picks coin `pick`. {ok, right, clipped}: refused when no game is on this bench today; the game ends.
static func weigh_answer(rec: Dictionary, seed: int, sid: String, day: int, pick: int, n: int, edges: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w: Dictionary = rec.get("weigh", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_bank.gd weigh_answer:427")
	if w.is_empty() or String(w["sid"]) != sid or int(w["day"]) != day:
		return {"ok": false, "right": false, "clipped": -1}
	zzt = LoadTrace.zz(zzt, "town_bank.gd weigh_answer:429")
	var pz := weigh_puzzle(seed, sid, day, int(w["serial"]), n, edges)
	zzt = LoadTrace.zz(zzt, "town_bank.gd weigh_answer:430")
	rec["weigh"] = {}
	zzt = LoadTrace.zz(zzt, "town_bank.gd weigh_answer:431")
	return {"ok": true, "right": pick == int(pz["clipped"]), "clipped": int(pz["clipped"])}


# ------------------------------------------------------------------ the world side

static func cfg_of(biz: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return TownCatalog.kind(String(biz.get("kind", ""))).get(PART, {}) as Dictionary


static func _session(lv: Node) -> Object:
	var zzt := Time.get_ticks_usec()
	return lv.get(&"session") if lv != null else null


static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot")) if lv != null else 0


static func _seed(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _seed:450")
	return int(s.get(&"world_seed")) if s != null else 1


static func rec_of(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return norm(TownLifeLog.of(_session(lv)).part(_slot(lv), PART))


static func _money_word() -> String:
	var zzt := Time.get_ticks_usec()
	return String(TownCatalog.top().get("money_word", ""))


static func _w(cfg: Dictionary, key: String, v: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	var vv := v.duplicate()
	zzt = LoadTrace.zz(zzt, "town_bank.gd _w:463")
	vv["money"] = _money_word()
	zzt = LoadTrace.zz(zzt, "town_bank.gd _w:464")
	return TownModel.fill(String((cfg.get("words", {}) as Dictionary).get(key, "")), vv)


func _day_w(cfg: Dictionary, d: int) -> String:
	var zzt := Time.get_ticks_usec()
	return _w(cfg, "day_fmt", {"d": d})


## Settles the account and the debt at `biz`'s town and applies what the house now thinks of you. Returns the news.
func _settle(tl: Object, lv: Node, biz: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var cfg := cfg_of(biz)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle:474")
	var rec := rec_of(lv)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle:475")
	var sid := String(biz["sid"])
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle:476")
	var today := int(TownLife.today(lv))
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle:477")
	var r := settle_account(rec, cfg, _seed(lv), sid, today, tl.call(&"crises_at", lv, sid) as Array)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle:478")
	var news: Array = []
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle:479")
	if int(r["lost"]) > 0:
		news.append(_w(cfg, "news_robbed", {"n": int(r["lost"])}))
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle:481")
	if int(r["guarded"]) > 0:
		news.append(_w(cfg, "news_guarded"))
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle:483")
	if int(r["interest"]) > 0:
		news.append(_w(cfg, "news_interest", {"n": int(r["interest"])}))
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle:485")
	if int(r["venture_paid"]) > 0:
		news.append(_w(cfg, "news_venture", {"n": int(r["venture_paid"])}))
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle:487")
	if int(r["venture_lost"]) > 0:
		news.append(_w(cfg, "news_venture_lost"))
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle:489")
	var t := _settle_debt_at(tl, lv, rec, cfg, sid, today, biz)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle:490")
	if t != "":
		news.append(t)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle:492")
	return "\n".join(PackedStringArray(news))


func _settle_debt_at(tl: Object, lv: Node, rec: Dictionary, cfg: Dictionary, sid: String, today: int, biz: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var d := settle_debt(rec, cfg, sid, today)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle_debt_at:497")
	var effs: Array = []
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle_debt_at:498")
	var text := ""
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle_debt_at:499")
	if int(d["late_new"]) > 0:
		effs.append({"friend": int(d["friend"])})
		text = _w(cfg, "news_late", {"n": int(d["owed"])})
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle_debt_at:502")
	if bool(d["defaulted"]):
		effs.append({"friend": int(cfg.get("default_friend", -30))})
		effs.append({"law": String(cfg.get("default_law", "Theft"))})
		text = _w(cfg, "news_default")
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle_debt_at:506")
	if not effs.is_empty() and not biz.is_empty():
		var st: Dictionary = tl.call(&"state_of", lv, biz) as Dictionary
		tl.call(&"apply_effects", lv, biz, st, effs)
		TownLifeLog.of(_session(lv)).set_biz(_slot(lv), String(biz["bid"]), st)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _settle_debt_at:510")
	return text


## On the frame: once a valley day, every debt is brought up to date (a debt runs late whether or not you visit).
func tick(tl: Object, lv: Node, _dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "town_bank.gd tick:516")
	if s == null:
		return
	zzt = LoadTrace.zz(zzt, "town_bank.gd tick:518")
	var log := TownLifeLog.of(s)
	zzt = LoadTrace.zz(zzt, "town_bank.gd tick:519")
	if log == null:
		return
	zzt = LoadTrace.zz(zzt, "town_bank.gd tick:521")
	var raw := log.part(_slot(lv), PART)
	zzt = LoadTrace.zz(zzt, "town_bank.gd tick:522")
	if raw.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "town_bank.gd tick:524")
	var rec := norm(raw)
	zzt = LoadTrace.zz(zzt, "town_bank.gd tick:525")
	var today := int(TownLife.today(lv))
	zzt = LoadTrace.zz(zzt, "town_bank.gd tick:526")
	if int(rec["tick_day"]) == today:
		return
	zzt = LoadTrace.zz(zzt, "town_bank.gd tick:528")
	rec["tick_day"] = today
	zzt = LoadTrace.zz(zzt, "town_bank.gd tick:529")
	for sid: String in (rec["debts"] as Dictionary).keys():
		var d: Dictionary = (rec["debts"] as Dictionary)[sid]
		var biz: Dictionary = tl.call(&"business", lv, String(d["bid"])) as Dictionary
		var cfg := cfg_of(biz) if not biz.is_empty() else (TownCatalog.kind(String(d["bid"]).get_slice(":", 1)).get(PART, {}) as Dictionary)
		if cfg.is_empty():
			continue
		var t := _settle_debt_at(tl, lv, rec, cfg, sid, today, biz)
		if t != "":
			tl.call(&"_toast", lv, t)


## The services on a served kind's main card.
func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var cfg := cfg_of(biz)
	zzt = LoadTrace.zz(zzt, "town_bank.gd extra_choices:543")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_bank.gd extra_choices:544")
	if cfg.is_empty() or bool(tl.call(&"banned", st)) or not bool(tl.call(&"is_open_now", lv, biz)):
		return out
	zzt = LoadTrace.zz(zzt, "town_bank.gd extra_choices:546")
	for sv: Variant in (cfg.get("services", []) as Array):
		var k := String(sv)
		out.append({"id": "bank:" + k, "text": _w(cfg, k), "enabled": true, "hint": _w(cfg, k + "_hint")})
	zzt = LoadTrace.zz(zzt, "town_bank.gd extra_choices:549")
	return out


## An act with `"handler": "bank"`: by its role (thief: the vault; friend: grace) or its id (venture, weigh).
func handle(tl: Object, lv: Node, biz: Dictionary, act: Dictionary, ctx: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cfg := cfg_of(biz)
	zzt = LoadTrace.zz(zzt, "town_bank.gd handle:555")
	var sid := String(biz["sid"])
	zzt = LoadTrace.zz(zzt, "town_bank.gd handle:556")
	var today := int(ctx.get("day", TownLife.today(lv)))
	zzt = LoadTrace.zz(zzt, "town_bank.gd handle:557")
	var rec := rec_of(lv)
	zzt = LoadTrace.zz(zzt, "town_bank.gd handle:558")
	var k := TownCatalog.kind(String(biz["kind"]))
	zzt = LoadTrace.zz(zzt, "town_bank.gd handle:559")
	if k.get("thief", {}) is Dictionary and String((k.get("thief", {}) as Dictionary).get("id", "")) == String(act.get("id", "")):
		return _crack(tl, lv, biz, act, rec, cfg)
	zzt = LoadTrace.zz(zzt, "town_bank.gd handle:561")
	if k.get("friend", {}) is Dictionary and String((k.get("friend", {}) as Dictionary).get("id", "")) == String(act.get("id", "")):
		_settle(tl, lv, biz)
		var g := grace(rec, cfg, sid)
		return {"ok": bool(g["ok"]), "text": _w(cfg, "grace_done", {"due": _day_w(cfg, int(g["due"]))}) if bool(g["ok"]) else _w(cfg, "grace_none"), "effects": []}
	zzt = LoadTrace.zz(zzt, "town_bank.gd handle:565")
	if cfg.has("weigh"):
		weigh_start(rec, sid, today)
		_present_weigh(tl, lv, biz, "")
		return {"ok": true, "text": "", "effects": []}
	# the venture: the act's cost is the stake
	zzt = LoadTrace.zz(zzt, "town_bank.gd handle:570")
	var stake := int(act.get("cost", 0))
	zzt = LoadTrace.zz(zzt, "town_bank.gd handle:571")
	var v := venture(rec, cfg, _seed(lv), sid, stake, today)
	zzt = LoadTrace.zz(zzt, "town_bank.gd handle:572")
	if not bool(v["ok"]):
		return {"ok": false, "text": _w(cfg, String(v["why"])), "effects": []}
	zzt = LoadTrace.zz(zzt, "town_bank.gd handle:574")
	return {"ok": true, "text": _w(cfg, "venture_done", {"n": stake, "days": int(cfg.get("venture_days", 3))}), "effects": [{"coin": -stake}]}  # theme-lint: ok (the contract's effect key / core word key)


func _crack(tl: Object, lv: Node, biz: Dictionary, act: Dictionary, rec: Dictionary, cfg: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = tl.call(&"state_of", lv, biz) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_bank.gd _crack:579")
	var serial := int(st.get("serial", 0))
	zzt = LoadTrace.zz(zzt, "town_bank.gd _crack:580")
	var res := TownModel.resolve(biz, act, {"seed": _seed(lv), "slot": _slot(lv), "serial": serial, "friend": int(st.get("friend", 0)), "busy": 0.0})
	zzt = LoadTrace.zz(zzt, "town_bank.gd _crack:581")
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
	zzt = LoadTrace.zz(zzt, "town_bank.gd _crack:591")
	return res


## Card choices "bank:...".
func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cfg := cfg_of(biz)
	zzt = LoadTrace.zz(zzt, "town_bank.gd choose:597")
	var parts := id.split(":")
	zzt = LoadTrace.zz(zzt, "town_bank.gd choose:598")
	var op := parts[1] if parts.size() > 1 else ""
	zzt = LoadTrace.zz(zzt, "town_bank.gd choose:599")
	var arg := parts[2] if parts.size() > 2 else ""
	zzt = LoadTrace.zz(zzt, "town_bank.gd choose:600")
	if cfg.is_empty() or bool(tl.call(&"banned", tl.call(&"state_of", lv, biz))) or not bool(tl.call(&"is_open_now", lv, biz)):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_bank.gd choose:602")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "town_bank.gd choose:603")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "town_bank.gd choose:604")
	var money := TownLife.money_of(s, slot)
	zzt = LoadTrace.zz(zzt, "town_bank.gd choose:605")
	var sid := String(biz["sid"])
	zzt = LoadTrace.zz(zzt, "town_bank.gd choose:606")
	var today := int(TownLife.today(lv))
	zzt = LoadTrace.zz(zzt, "town_bank.gd choose:607")
	var rec := rec_of(lv)
	zzt = LoadTrace.zz(zzt, "town_bank.gd choose:608")
	var r: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_bank.gd choose:609")
	var text := ""
	zzt = LoadTrace.zz(zzt, "town_bank.gd choose:610")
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
			r = borrow(rec, cfg, sid, String(biz["bid"]), int(arg), _limit(tl, lv, biz, cfg), today)
			if bool(r["ok"]):
				tl.call(&"pay", lv, int(r["n"]))
				text = _w(cfg, "done_borrow", {"n": int(r["n"]), "owed": int(r["owed"]), "due": _day_w(cfg, int(r["due"]))})
			op = "credit"
		"repay":
			_settle(tl, lv, biz)
			var owed := int(((rec["debts"] as Dictionary).get(sid, {}) as Dictionary).get("owed", 0))
			r = repay(rec, sid, owed if arg == "all" else int(arg), money)
			if bool(r["ok"]):
				tl.call(&"pay", lv, -int(r["n"]))
				text = _w(cfg, "done_repaid" if int(r["left"]) <= 0 else "done_repay", {"n": int(r["n"]), "left": int(r["left"])})
			op = "credit"
		"write":
			r = write_note(rec, cfg, sid, int(arg), money, today)
			if bool(r["ok"]):
				tl.call(&"pay", lv, -int(r["cost"]))
				text = _w(cfg, "done_write", {"n": int(arg)})
			op = "note"
		"cash":
			r = cash_note(rec, sid, id.substr(("bank:cash:").length()))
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
	zzt = LoadTrace.zz(zzt, "town_bank.gd choose:694")
	if not r.is_empty() and not bool(r.get("ok", false)):
		text = _w(cfg, String(r.get("why", "")), {"n": int(cfg.get("balance_cap", 0))})
	zzt = LoadTrace.zz(zzt, "town_bank.gd choose:696")
	match op:
		"account": _present_account(tl, lv, biz, text)
		"credit": _present_credit(tl, lv, biz, text)
		"note": _present_note(tl, lv, biz, text)
		"fx": _present_fx(tl, lv, biz, text)
	zzt = LoadTrace.zz(zzt, "town_bank.gd choose:701")
	return {"ok": r.get("ok", true) == true, "text": text}


func _favour(lv: Node, fx: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var b := String(fx.get("favour_buff", ""))
	zzt = LoadTrace.zz(zzt, "town_bank.gd _favour:706")
	return b != "" and b in TownLifeLog.of(_session(lv)).buffs_at(_slot(lv), TownLife.now_min(lv))


func _limit(tl: Object, lv: Node, biz: Dictionary, cfg: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = tl.call(&"state_of", lv, biz) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_bank.gd _limit:711")
	var fame := TownLifeLog.of(_session(lv)).fame(_slot(lv), String(biz["sid"]))
	zzt = LoadTrace.zz(zzt, "town_bank.gd _limit:712")
	return credit_limit(cfg, int(biz.get("wealth", 1)), fame, int(st.get("friend", 0)))


func _purse_fact(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"k": TownCatalog.word("fact_purse"), "v": "%d %s" % [TownLife.money_of(_session(lv), _slot(lv)), _money_word()]}  # theme-lint: ok (the contract's effect key / core word key)


func _back() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""}


func _page(tl: Object, lv: Node, biz: Dictionary, title_key: String, body: String, facts: Array, choices: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cfg := cfg_of(biz)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _page:725")
	choices.append(_back())
	zzt = LoadTrace.zz(zzt, "town_bank.gd _page:726")
	return tl.call(&"show_page", lv, PART, {"title": _w(cfg, title_key, {"name": String(biz["name"])}), "subtitle": String(biz["keeper"]),
		"body": body, "facts": facts, "choices": choices, "show_hints": true}) as Dictionary


static func _join(a: String, b: String) -> String:
	var zzt := Time.get_ticks_usec()
	return a + ("\n\n" + b if a != "" and b != "" else b)


func _present_account(tl: Object, lv: Node, biz: Dictionary, extra: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cfg := cfg_of(biz)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_account:736")
	var rec := rec_of(lv)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_account:737")
	var sid := String(biz["sid"])
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_account:738")
	var money := TownLife.money_of(_session(lv), _slot(lv))
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_account:739")
	var bal := balance(rec, sid)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_account:740")
	var cap := int(cfg.get("balance_cap", 5000))
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_account:741")
	var ch: Array = []
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_account:742")
	for a_v: Variant in (cfg.get("amounts", [10, 50]) as Array):
		var n := int(a_v)
		ch.append({"id": "bank:dep:%d" % n, "text": _w(cfg, "deposit", {"n": n}), "enabled": money >= n and bal + n <= cap, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_account:745")
	ch.append({"id": "bank:dep:all", "text": _w(cfg, "deposit_all"), "enabled": money > 0 and bal < cap, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_account:746")
	for a_v: Variant in (cfg.get("amounts", [10, 50]) as Array):
		var n := int(a_v)
		ch.append({"id": "bank:wd:%d" % n, "text": _w(cfg, "withdraw", {"n": n}), "enabled": bal >= n, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_account:749")
	ch.append({"id": "bank:wd:all", "text": _w(cfg, "withdraw_all"), "enabled": bal > 0, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_account:750")
	var fee := guard_fee(rec, cfg, sid)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_account:751")
	ch.append({"id": "bank:guard", "text": _w(cfg, "guard", {"days": int(cfg.get("guard_days", 28)), "fee": fee}),
		"enabled": bal > 0 and money >= fee, "hint": _w(cfg, "guard_hint")})
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_account:753")
	var facts: Array = [{"k": _w(cfg, "fact_balance"), "v": "%d %s" % [bal, _money_word()]}, _purse_fact(lv)]
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_account:754")
	var gu := int(((rec["accounts"] as Dictionary).get(sid, {}) as Dictionary).get("guard_until", -1))
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_account:755")
	if gu >= int(TownLife.today(lv)):
		facts.append({"k": _w(cfg, "fact_guard"), "v": _day_w(cfg, gu)})
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_account:757")
	var rate := "%.1f" % (float(int(cfg.get("interest_bp_week", 50))) / 100.0)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_account:758")
	return _page(tl, lv, biz, "account_title", _join(extra, _w(cfg, "account_body", {"rate": rate})), facts, ch)


func _present_credit(tl: Object, lv: Node, biz: Dictionary, extra: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cfg := cfg_of(biz)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_credit:763")
	var rec := rec_of(lv)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_credit:764")
	var sid := String(biz["sid"])
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_credit:765")
	var money := TownLife.money_of(_session(lv), _slot(lv))
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_credit:766")
	var limit := _limit(tl, lv, biz, cfg)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_credit:767")
	var ch: Array = []
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_credit:768")
	var body := _w(cfg, "credit_body", {"limit": limit, "days": int(cfg.get("credit_days", 14)),
		"fee": int(cfg.get("credit_fee_bp", 1000)) / 100})
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_credit:770")
	var facts: Array = [{"k": _w(cfg, "fact_limit"), "v": "%d %s" % [limit, _money_word()]}, _purse_fact(lv)]
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_credit:771")
	var debts: Dictionary = rec["debts"]
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_credit:772")
	if debts.has(sid):
		var d: Dictionary = debts[sid]
		var owed := int(d["owed"])
		var late := int(TownLife.today(lv)) > int(d["due"])
		body = _join(body, _w(cfg, "credit_late" if late else "credit_owed", {"owed": owed, "due": _day_w(cfg, int(d["due"]))}))
		facts.push_front({"k": _w(cfg, "fact_owed"), "v": "%d %s" % [owed, _money_word()]})
		for a_v: Variant in (cfg.get("amounts", [10, 50]) as Array):
			var n := int(a_v)
			if n < owed:
				ch.append({"id": "bank:repay:%d" % n, "text": _w(cfg, "repay", {"n": n}), "enabled": money >= n, "hint": ""})
		ch.append({"id": "bank:repay:all", "text": _w(cfg, "repay_all", {"n": owed}), "enabled": money >= owed, "hint": ""})
	else:
		var refused := has_default(rec)
		for a_v: Variant in (cfg.get("credit_amounts", [20, 50, 100]) as Array):
			var n := int(a_v)
			var owed2 := n + n * int(cfg.get("credit_fee_bp", 1000)) / BP
			ch.append({"id": "bank:borrow:%d" % n, "text": _w(cfg, "borrow", {"n": n}), "enabled": n <= limit and not refused,
				"hint": _w(cfg, "borrow_hint", {"owed": owed2, "due": _day_w(cfg, int(TownLife.today(lv)) + int(cfg.get("credit_days", 14)))})})
		if refused or limit <= 0:
			body = _join(body, _w(cfg, "credit_refused"))
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_credit:792")
	return _page(tl, lv, biz, "credit_title", _join(extra, body), facts, ch)


func _present_note(tl: Object, lv: Node, biz: Dictionary, extra: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cfg := cfg_of(biz)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_note:797")
	var rec := rec_of(lv)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_note:798")
	var sid := String(biz["sid"])
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_note:799")
	var money := TownLife.money_of(_session(lv), _slot(lv))
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_note:800")
	var ch: Array = []
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_note:801")
	var full := (rec["notes"] as Array).size() >= int(cfg.get("notes_max", 5))
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_note:802")
	for a_v: Variant in (cfg.get("note_amounts", [50, 100]) as Array):
		var n := int(a_v)
		var cost := n + note_fee(cfg, n)
		ch.append({"id": "bank:write:%d" % n, "text": _w(cfg, "write", {"n": n, "cost": cost}), "enabled": money >= cost and not full, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_note:806")
	for n_v: Variant in (rec["notes"] as Array):
		var nt: Dictionary = n_v
		var here := String(nt["from"]) == sid
		var from_town: Dictionary = tl.call(&"town_of", lv, String(nt["from"])) as Dictionary
		var from_name := String(from_town.get("name", String(nt["from"])))
		ch.append({"id": "bank:cash:" + String(nt["id"]), "text": _w(cfg, "cash_here" if here else "cash", {"n": int(nt["amount"]), "from": from_name}),
			"enabled": not here, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_note:813")
	var facts: Array = [{"k": _w(cfg, "fact_notes"), "v": str((rec["notes"] as Array).size())}, _purse_fact(lv)]
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_note:814")
	var body := _w(cfg, "note_body", {"fee": int(cfg.get("note_fee_bp", 500)) / 100})
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_note:815")
	return _page(tl, lv, biz, "note_title", _join(extra, body), facts, ch)


func _present_fx(tl: Object, lv: Node, biz: Dictionary, extra: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cfg := cfg_of(biz)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_fx:820")
	var fx: Dictionary = cfg.get("fx", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_fx:821")
	var rec := rec_of(lv)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_fx:822")
	var sid := String(biz["sid"])
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_fx:823")
	var money := TownLife.money_of(_session(lv), _slot(lv))
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_fx:824")
	var rate := fx_rate(fx, _seed(lv), sid, int(TownLife.today(lv)), tl.call(&"crises_at", lv, sid) as Array)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_fx:825")
	var fav := _favour(lv, fx)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_fx:826")
	var marks := int(rec["marks"])
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_fx:827")
	var room := int(fx.get("cap", 20)) - marks
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_fx:828")
	var ch: Array = []
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_fx:829")
	for n: int in [1, 5]:
		var cost := fx_buy_cost(fx, rate, n, fav)
		ch.append({"id": "bank:mbuy:%d" % n, "text": _w(cfg, "buy_marks", {"n": n, "cost": cost}), "enabled": room >= n and money >= cost, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_fx:832")
	ch.append({"id": "bank:msell:1", "text": _w(cfg, "sell_marks", {"n": 1, "got": fx_sell_got(fx, rate, 1, fav)}), "enabled": marks >= 1, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_fx:833")
	if marks > 1:
		ch.append({"id": "bank:msell:all", "text": _w(cfg, "sell_marks", {"n": marks, "got": fx_sell_got(fx, rate, marks, fav)}), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_fx:835")
	var facts: Array = [{"k": _w(cfg, "fact_rate"), "v": "%d %s" % [rate, _money_word()]}, {"k": _w(cfg, "fact_marks"), "v": str(marks)}, _purse_fact(lv)]
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_fx:836")
	var body := _w(cfg, "fx_body", {"rate": rate, "fee": 0 if fav else int(fx.get("fee_bp", 400)) / 100})
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_fx:837")
	return _page(tl, lv, biz, "fx_title", _join(extra, body), facts, ch)


func _present_weigh(tl: Object, lv: Node, biz: Dictionary, extra: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cfg := cfg_of(biz)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_weigh:842")
	var wg: Dictionary = cfg.get("weigh", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_weigh:843")
	var words: Dictionary = cfg.get("words", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_weigh:844")
	var edges: Array = words.get("edges", []) as Array
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_weigh:845")
	var nth: Array = words.get("nth", []) as Array
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_weigh:846")
	var rec := rec_of(lv)
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_weigh:847")
	var w: Dictionary = rec["weigh"]
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_weigh:848")
	var ch: Array = []
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_weigh:849")
	if not w.is_empty():
		var pz := weigh_puzzle(_seed(lv), String(w["sid"]), int(w["day"]), int(w["serial"]), int(wg.get("n", 3)), edges.size())
		var i := 0
		for c_v: Variant in (pz["pieces"] as Array):
			var c: Dictionary = c_v
			ch.append({"id": "bank:weigh:%d" % i, "text": _w(cfg, "weigh_piece", {"nth": String(nth[i]) if i < nth.size() else str(i + 1),
				"grains": int(c["grains"]), "edge": String(edges[int(c["edge"])]) if int(c["edge"]) < edges.size() else ""}), "enabled": true, "hint": ""})
			i += 1
	zzt = LoadTrace.zz(zzt, "town_bank.gd _present_weigh:857")
	return _page(tl, lv, biz, "weigh_title", _join(extra, _w(cfg, "weigh_body")), [_purse_fact(lv)], ch)
