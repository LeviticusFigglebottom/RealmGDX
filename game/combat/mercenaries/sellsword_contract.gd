class_name SellswordContract
extends RefCounted
## A sellsword company's contract with a player slot (data/combat/sellswords.json): the rules, node-free, applied to
## the slot's WarBand by its commands (warband_contract, warband_break, warband_merc_pay) and at each dawn
## (WarBand.settle_days -> on_dawn). The company's swords are WarBand members with source "sellsword" and
## `contract` = the company id, so the four shouts, the band's morale, its fights and its wages apply to them as to
## any retainer; this script adds only what a contract adds:
##   SIGN     n = min(company swords, room under WarBand.cap_for), never fewer than min_swords; the advance
##            (advance_cp x n x price) out of the one purse; each sword's daily wage (wage_cp_day x price) is the
##            band's own wage (settle_days pays it each dawn, owes it when the purse cannot).
##   END      at the dawn of end_day the company marches off; wages owed then become a debt to the company.
##   BREACH   the player breaks it (warband_break): the advance is lost, owed wages become a debt, the company refuses
##            another contract for refuse_days. Swords unpaid until they desert: the whole company walks off, the same
##            debt and refusal. The company breaks it when it has lost break_losses_frac of its swords: the rest leave
##            at the next dawn and the unearned share of the advance comes back.
##   BOUND    price_mult (data) x the host's player.sellsword_price_mult override (0 = no contracts); the band's cap;
##            at most max_contract_days; one contract at a time per slot.
## State is in the WarBand slot (`contract`, `merc`), saved with it (valley_warband, TRVL). Draws: none.

const SOURCE := "sellsword"


static func doc() -> Dictionary:
	var raw: Variant = HomeCast.told_doc("sellswords", DataRoot.shared_json("combat/sellswords.json"))
	return raw if raw is Dictionary else {}


static func words(key: String) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


static func companies() -> Array:
	return doc().get("companies", []) as Array


static func company(id: String) -> Dictionary:
	for c_v: Variant in companies():
		if c_v is Dictionary and String((c_v as Dictionary).get("id", "")) == id:
			return c_v as Dictionary
	return {}


## The company camped at settlement `sid` (one per town, by world seed and settlement id; no draw).
static func company_for(world_seed: int, sid: int) -> Dictionary:
	var cs := companies()
	if cs.is_empty():
		return {}
	var h := absi(world_seed * 31 + sid * 7919) % cs.size()
	return cs[h] as Dictionary


static func days_offered() -> Array:
	var out: Array = []
	var mx := int(doc().get("max_contract_days", 14))
	for d_v: Variant in doc().get("contract_days", [3, 7]):
		out.append(clampi(int(d_v), 1, mx))
	return out


static func contract(b: WarBand, slot: int) -> Dictionary:
	return b.state(slot).get("contract", {}) as Dictionary


static func merc_row(b: WarBand, slot: int, company_id: String) -> Dictionary:
	var st := b.ensure_slot(slot)
	if not st.has("merc"):
		st["merc"] = {}
	var m: Dictionary = st["merc"]
	if not m.has(company_id):
		m[company_id] = {"refuse_until": -1, "debt_cp": 0, "contracts": 0, "breaches": 0}
	return m[company_id]


static func company_members(b: WarBand, slot: int, company_id: String) -> Array:
	var out: Array = []
	for m: Dictionary in b.living(slot):
		if String(m.get("source", "")) == SOURCE and String(m.get("contract", "")) == company_id:
			out.append(m)
	return out


static func _today(b: WarBand) -> int:
	return int(b.today_fn.call()) if b.today_fn.is_valid() else -1


static func _coin(b: WarBand, slot: int) -> int:
	return int(b.purse_coin_fn.call(slot)) if b.purse_coin_fn.is_valid() else -1


static func _debit(b: WarBand, slot: int, cp: int) -> bool:
	return cp == 0 or (b.purse_debit_fn.is_valid() and bool(b.purse_debit_fn.call(slot, cp)))


## What signing would be now: {ok, error, n, advance, wage, total, room}. Used by the card and by sign().
static func quote(b: WarBand, slot: int, company_id: String, days: int) -> Dictionary:
	var c := company(company_id)
	if c.is_empty():
		return {"ok": false, "error": "no such company"}
	var mult := b.contract_price_mult()
	if mult <= 0.0:
		return {"ok": false, "error": "off"}
	if not (days in days_offered()):
		return {"ok": false, "error": "days"}
	if not contract(b, slot).is_empty():
		return {"ok": false, "error": "busy"}
	var today := _today(b)
	var row := merc_row(b, slot, company_id)
	if int(row.debt_cp) > 0 or today < int(row.refuse_until):
		return {"ok": false, "error": "refused", "refuse_until": int(row.refuse_until), "debt": int(row.debt_cp)}
	var room := b.cap_for(slot) - b.living(slot).size()
	var mn := maxi(1, int(doc().get("min_swords", 2)))
	var n := mini(int(c.get("swords", 4)), room)
	if n < mn:
		return {"ok": false, "error": "full", "room": maxi(0, room), "min": mn}
	var adv := roundi(float(c.get("advance_cp", 20)) * float(n) * mult)
	var wage := maxi(0, roundi(float(c.get("wage_cp_day", 8)) * mult))
	return {"ok": true, "error": "", "n": n, "advance": adv, "wage": wage, "total": adv + wage * n * days, "room": room, "days": days}


## warband_contract {company, days}.
static func sign(b: WarBand, slot: int, company_id: String, days: int) -> Dictionary:
	var q := quote(b, slot, company_id, days)
	if not bool(q.ok):
		return q
	var today := _today(b)
	if today < 0:
		return {"ok": false, "error": "no clock"}
	var have := _coin(b, slot)
	if have < int(q.advance):
		return {"ok": false, "error": "short", "cost": int(q.advance), "purse": have, "line": words("short") % maxi(0, have)}
	if not _debit(b, slot, int(q.advance)):
		return {"ok": false, "error": "purse refused"}
	var c := company(company_id)
	var st := b.ensure_slot(slot)
	var names: Array = c.get("names", [])
	var added: Array = []
	for i in int(q.n):
		var num := int(st["next_num"])
		var nm := "%s of %s" % [String(names[(num + i) % maxi(1, names.size())]) if not names.is_empty() else "Sword %d" % num,
			String(c.get("name", "the company")).trim_prefix("the ")]
		var m := b._make_member(slot, SOURCE, c.get("kit", {}) as Dictionary, {"id": "sw_%d_%d" % [slot, num], "name": nm, "kind": company_id})
		m["contract"] = company_id
		m["wage_cp"] = int(q.wage)
		m["owed_cp"] = 0
		m["unpaid_days"] = 0
		(st["members"] as Array).append(m)
		b.member_joined.emit(slot, m)
		added.append(m)
	if int(st.get("wage_day", -1)) < 0:
		st["wage_day"] = today                  # the first wage falls due at the next dawn
	st["contract"] = {"company": company_id, "swords": int(q.n), "days": days, "start_day": today, "end_day": today + days,
		"advance_cp": int(q.advance), "wage_cp": int(q.wage)}
	var row := merc_row(b, slot, company_id)
	row["contracts"] = int(row.contracts) + 1
	var line := words("signed") % [_cap(String(c.get("name", ""))), int(q.n), today + days]
	var rec := {"ok": true, "event": "signed", "company": company_id, "added": added, "n": int(q.n), "advance": int(q.advance),
		"end_day": today + days, "line": line}
	b.contract_event.emit(slot, rec)
	return rec


static func _cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1) if s != "" else s


static func _release(b: WarBand, slot: int, company_id: String, why: String) -> int:
	var owed := 0
	for m: Dictionary in b.members(slot).duplicate():
		if String(m.get("source", "")) == SOURCE and String(m.get("contract", "")) == company_id:
			owed += int(m.get("owed_cp", 0))
			b._dismiss(slot, String(m["id"]), why)
	return owed


## warband_break: the player ends the contract early.
static func break_contract(b: WarBand, slot: int) -> Dictionary:
	var c := contract(b, slot)
	if c.is_empty():
		return {"ok": false, "error": "no contract"}
	var cid := String(c.company)
	var owed := _release(b, slot, cid, "contract_broken")
	var row := merc_row(b, slot, cid)
	row["debt_cp"] = int(row.debt_cp) + owed
	row["refuse_until"] = maxi(0, _today(b)) + int(doc().get("refuse_days", 10))
	row["breaches"] = int(row.breaches) + 1
	b.state(slot)["contract"] = {}
	var co := company(cid)
	var rec := {"ok": true, "event": "broken_by_you", "company": cid, "debt": owed, "advance_lost": int(c.advance_cp), "breach": true,
		"line": words("broken_by_you") % String(co.get("name", ""))}
	b.contract_event.emit(slot, rec)
	return rec


## warband_merc_pay {company}: pays the whole debt to the company.
static func pay_debt(b: WarBand, slot: int, company_id: String) -> Dictionary:
	var row := merc_row(b, slot, company_id)
	var d := int(row.debt_cp)
	if d <= 0:
		return {"ok": false, "error": "nothing owed"}
	if _coin(b, slot) < d or not _debit(b, slot, d):
		return {"ok": false, "error": "short", "line": words("cannot")}
	row["debt_cp"] = 0
	var rec := {"ok": true, "event": "debt_paid", "company": company_id, "paid": d,
		"line": words("debt_paid") % [String(company(company_id).get("name", "")), d]}
	b.contract_event.emit(slot, rec)
	return rec


## Each dawn after the wages (WarBand.settle_days): `deserted` are the members who deserted this dawn.
static func on_dawn(b: WarBand, slot: int, today: int, deserted: Array) -> Dictionary:
	var c := contract(b, slot)
	if c.is_empty():
		return {}
	var cid := String(c.company)
	var co := company(cid)
	var nm := String(co.get("name", ""))
	var row := merc_row(b, slot, cid)
	var walked_owed := 0
	var walked := false
	for m: Dictionary in deserted:
		if String(m.get("source", "")) == SOURCE and String(m.get("contract", "")) == cid:
			walked = true
			walked_owed += int(m.get("owed_cp", 0))
	var rec: Dictionary = {}
	if walked:
		var owed := walked_owed + _release(b, slot, cid, "walked")
		row["debt_cp"] = int(row.debt_cp) + owed
		row["refuse_until"] = today + int(doc().get("refuse_days", 10))
		row["breaches"] = int(row.breaches) + 1
		rec = {"ok": true, "event": "walked", "company": cid, "debt": owed, "breach": true, "line": words("walked") % [nm, owed]}
	elif today >= int(c.end_day):
		var owed := _release(b, slot, cid, "served")
		row["debt_cp"] = int(row.debt_cp) + owed
		rec = {"ok": true, "event": "served", "company": cid, "debt": owed,
			"line": (words("served_owed") % [nm, owed]) if owed > 0 else (words("served") % nm)}
	else:
		var alive := company_members(b, slot, cid).size()
		var lost := int(c.swords) - alive
		if lost > 0 and float(lost) >= ceilf(float(c.swords) * float(doc().get("break_losses_frac", 0.5))):
			var left_days := maxi(0, int(c.end_day) - today)
			var refund := int(c.advance_cp) * left_days / maxi(1, int(c.days))
			var owed := _release(b, slot, cid, "company_broke")
			row["debt_cp"] = int(row.debt_cp) + owed
			if refund > 0 and b.purse_debit_fn.is_valid():
				b.purse_debit_fn.call(slot, -refund)    # a negative debit is a credit to the one purse
			rec = {"ok": true, "event": "broken_by_them", "company": cid, "debt": owed, "refund": refund,
				"line": words("broken_by_them") % [_cap(nm), refund]}
	if rec.is_empty():
		return {}
	b.state(slot)["contract"] = {}
	b.contract_event.emit(slot, rec)
	return rec


static func validate(c: Variant, merc: Variant) -> String:
	if not (c is Dictionary):
		return "contract must be a Dictionary"
	if not (c as Dictionary).is_empty():
		for k: String in ["swords", "days", "start_day", "end_day", "advance_cp", "wage_cp"]:
			var v: Variant = (c as Dictionary).get(k)
			if not (v is int or (v is float and float(v) == floorf(float(v)))) or int(v) < 0:
				return "contract %s must be a whole number >= 0" % k
		if company(String((c as Dictionary).get("company", ""))).is_empty():
			return "contract: unknown company"
	if not (merc is Dictionary):
		return "merc must be a Dictionary"
	for k_v: Variant in (merc as Dictionary).keys():
		var r: Variant = (merc as Dictionary)[k_v]
		if not (r is Dictionary):
			return "merc row is not a Dictionary"
		for k: String in ["refuse_until", "debt_cp", "contracts", "breaches"]:
			var v: Variant = (r as Dictionary).get(k, 0)
			if not (v is int or (v is float and float(v) == floorf(float(v)))):
				return "merc %s must be a whole number" % k
	return ""


static func to_save(c: Dictionary) -> Dictionary:
	return c.duplicate(true)


static func from_save(c: Variant) -> Dictionary:
	var out: Dictionary = {}
	if c is Dictionary:
		for k: String in (c as Dictionary).keys():
			var v: Variant = (c as Dictionary)[k]
			out[k] = String(v) if v is String else int(v)
	return out


static func merc_from_save(m: Variant) -> Dictionary:
	var out: Dictionary = {}
	if m is Dictionary:
		for k: String in (m as Dictionary).keys():
			out[k] = from_save((m as Dictionary)[k])
	return out
