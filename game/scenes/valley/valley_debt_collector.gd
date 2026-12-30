class_name ValleyDebtCollector
extends RefCounted
## The counting house sends somebody (cloud W; spec A62: "collectors are real NPCs"). A loan past its day used to be a
## fine on the player's name that nobody told him of. Now a named collector walks up to him in the town, by day, for two
## days: he takes the money, or a part of it and waits, gives time once for a price, or is refused. Refused or dodged, the
## debt goes on the player's name as before and the watch wants it.
## The state is `call` in M8's own debt record (`debt_situations`, saved with the slot): {stage, from, until, paid, asked,
## extra}. stage: "due" (he comes from `from` to `until`), "settled", "posted". The body is RealmArrivalsView's
## (role "debt"); the words and numbers are data/travel/road_travel_live.json `collector`.

const TICKS_PER_DAY := 1440

static var planted_nobody := false      # tests: the house sends nobody


static func cfg() -> Dictionary:
	return ValleyRoadTravel.cfg("collector")


static func word(key: String, args: Dictionary = {}) -> String:
	return VoiceWords.fill(String((cfg().get("words", {}) as Dictionary).get(key, "")), args)


## The slot's debts that somebody is out for, or was: the clerk's and those of the towns' banks (TownBank.called; cloud X). The
## records themselves, not a copy. One of a town's has `sid` and `owed`, one of the clerk's `branch_id` and `bounty_coin`.
static func debts(s: ValleySession, slot: int) -> Array:
	return clerks(s, slot) + TownBank.called(s, slot)


static func is_town(d: Dictionary) -> bool:
	return d.has("sid")


static func id_of(d: Dictionary) -> int:
	return 100000 + absi(hash(String(d["sid"]))) % 900000 if is_town(d) else int(d.get("loan_id", 0))


## The town whose house he owes.
static func place_of(s: ValleySession, d: Dictionary) -> String:
	return s.settlement_name(String(d["sid"]).trim_prefix("s").to_int() if is_town(d) else int(d.get("branch_id", 0)))


## Whether a loan of the clerk's is open, on its day or past it.
static func owes_clerk(s: ValleySession, slot: int) -> bool:
	if s == null or s.hub_m8 == null or s.hub_m8.civic == null:
		return false
	return ((s.hub_m8.civic.bank_slots.get(slot, {}) as Dictionary).get("loans", []) as Array).any(func(l: Dictionary) -> bool: return String(l.get("status", "")) != "repaid")


static func clerks(s: ValleySession, slot: int) -> Array:
	if s == null or s.hub_m8 == null or s.hub_m8.civic == null:
		return []
	return (s.hub_m8.civic.bank_slots.get(slot, {}) as Dictionary).get("debt_situations", [])


static func open_count(s: ValleySession, slot: int) -> int:
	return debts(s, slot).filter(func(d: Dictionary) -> bool: return String((d.get("call", {}) as Dictionary).get("stage", "posted")) != "settled").size()


static func _now(s: ValleySession) -> int:
	return int(s.chronicle.call(&"get_tick"))


## A new debt: he sets out the same day.
static func begin(s: ValleySession, d: Dictionary) -> void:
	var now := _now(s)
	d["call"] = {"stage": "due", "from": now, "until": now + int(cfg().get("days", 2)) * TICKS_PER_DAY, "paid": 0, "asked": false, "extra": 0}


static func owed(d: Dictionary) -> int:
	var c: Dictionary = d.get("call", {})
	if is_town(d):                       # the house's own book is right to the copper: what he paid is off it already
		return maxi(0, int(d["owed"]))
	return maxi(0, int(d.get("bounty_coin", 0)) + int(c.get("extra", 0)) - int(c.get("paid", 0)))


## The debt he is out for now, {} when none (or it is night: he keeps the counting house's hours).
static func calling(s: ValleySession, slot: int) -> Dictionary:
	if s == null or s.chronicle == null:
		return {}
	var now := _now(s)
	var m := posmod(now, TICKS_PER_DAY)
	if m < int(cfg().get("from_minute", 420)) or m >= int(cfg().get("to_minute", 1260)):
		return {}
	for d: Dictionary in debts(s, slot):
		var c: Dictionary = d.get("call", {})
		if String(c.get("stage", "")) == "due" and now >= int(c.get("from", 0)):
			return d
	return {}


## The debts whose time has run out without him: they go on the player's name.
static func overdue(s: ValleySession, slot: int) -> Array:
	var now := _now(s)
	return debts(s, slot).filter(func(d: Dictionary) -> bool:
		var c: Dictionary = d.get("call", {})
		return String(c.get("stage", "")) == "due" and now >= int(c.get("until", 0)))


## His name: one of the counting house's people, the same for one debt.
static func name_of(s: Object, d: Dictionary) -> String:
	var names: Array = cfg().get("names", [""])
	return String(names[posmod(int(s.get(&"world_seed")) + id_of(d), names.size())])


## The body the arrivals' view draws: {} when he is not out.
static func walker(s: ValleySession, slot: int) -> Dictionary:
	var d := calling(s, slot)
	if d.is_empty() or planted_nobody:
		return {}
	return {"id": "debt:%d" % id_of(d), "role": "debt", "name": name_of(s, d), "road": String(cfg().get("road", "east_caravan_highroad")),
		"phase": "stay", "stand": Vector2.INF, "seed": id_of(d) * 31 + 7, "sex": "m"}


static func card(s: ValleySession, slot: int) -> Dictionary:
	var d := calling(s, slot)
	if d.is_empty():
		return {}
	var c: Dictionary = d["call"]
	var due := owed(d)
	var purse := s.surfaces.coin_of(slot)
	var part := part_of(d, purse)
	var place := place_of(s, d)
	var again := int(c.paid) > 0 or bool(c.asked)
	var choices: Array = [
		{"id": "pay", "text": word("pay", {"sum": due}), "enabled": purse >= due, "hint": word("pay_hint") if purse >= due else word("pay_short", {"sum": purse})},
		{"id": "part", "text": word("part", {"sum": part if part > 0 else least_part(d)}), "enabled": part > 0 and part < due, "hint": word("part_hint", {"days": int(cfg().get("part_days", 3))})},
	]
	if not bool(c.asked):
		choices.append({"id": "time", "text": word("time"), "enabled": true, "hint": word("time_hint", {"days": int(cfg().get("time_days", 2)), "sum": time_price(d)})})
	choices.append({"id": "refuse", "text": word("refuse"), "enabled": true, "hint": word("refuse_hint")})
	return {"title": name_of(s, d), "subtitle": word("subtitle", {"place": place}), "body": word("body_again" if again else "body", {"sum": due, "place": place}),
		"facts": [{"k": word("k_owed"), "v": VoiceWords.money(due)}, {"k": word("k_purse"), "v": VoiceWords.money(purse)}],
		"choices": choices, "show_hints": true, "realm_material": "manuscript"}


static func least_part(d: Dictionary) -> int:
	return maxi(1, ceili(float(owed(d)) * float(cfg().get("part_least_bp", 2500)) / 10000.0))


## What he would take today of a purse that cannot pay it all: half of what is owed, or what there is, never under a quarter.
static func part_of(d: Dictionary, purse: int) -> int:
	var least := least_part(d)
	return clampi(purse, least, maxi(least, ceili(owed(d) / 2.0))) if purse >= least else 0


static func time_price(d: Dictionary) -> int:
	return maxi(1, ceili(float(owed(d)) * float(cfg().get("time_bp", 1000)) / 10000.0))


## The player's answer. {ok, outcome ("paid" | "part" | "time" | "refused"), text}; "refused" leaves the posting to the caller.
static func act(s: ValleySession, slot: int, choice: String) -> Dictionary:
	var d := calling(s, slot)
	if d.is_empty():
		return {"ok": false, "text": ""}
	var c: Dictionary = d["call"]
	var now := _now(s)
	var purse := s.surfaces.coin_of(slot)
	match choice:
		"pay":
			var due := owed(d)
			if purse < due:
				return {"ok": false, "text": word("pay_short", {"sum": purse})}
			_take(s, slot, due)
			c["paid"] = int(c.paid) + due
			_settle(s, slot, d)
			return {"ok": true, "outcome": "paid", "text": word("said_paid", {"sum": due})}
		"part":
			var part := part_of(d, purse)
			if part <= 0:
				return {"ok": false, "text": word("pay_short", {"sum": purse})}
			_take(s, slot, part)
			c["paid"] = int(c.paid) + part
			if is_town(d):
				d["owed"] = int(d["owed"]) - part
			_wait(c, now, int(cfg().get("part_days", 3)))
			return {"ok": true, "outcome": "part", "text": word("said_part", {"sum": part, "rest": owed(d), "days": int(cfg().get("part_days", 3))})}
		"time":
			if bool(c.asked):
				return {"ok": false, "text": ""}
			c["asked"] = true
			var price := time_price(d)
			c["extra"] = int(c.extra) + price
			if is_town(d):
				d["owed"] = int(d["owed"]) + price
			_wait(c, now, int(cfg().get("time_days", 2)))
			return {"ok": true, "outcome": "time", "text": word("said_time", {"sum": owed(d), "days": int(cfg().get("time_days", 2))})}
		"refuse":
			return {"ok": true, "outcome": "refused", "text": word("said_refused")}
	return {"ok": false, "text": ""}


static func _wait(c: Dictionary, now: int, days: int) -> void:
	c["from"] = now + days * TICKS_PER_DAY
	c["until"] = int(c["from"]) + int(cfg().get("days", 2)) * TICKS_PER_DAY


static func _take(s: ValleySession, slot: int, sum: int) -> void:
	s.surfaces.credit_coin(slot, -sum)
	if s.purse != null:
		s.purse.reconcile(slot)
	if s.deeds != null:
		s.deeds.reconcile_purse(slot)


## Paid: the loan is closed, and the price on his head for it comes down.
static func _settle(s: ValleySession, slot: int, d: Dictionary) -> void:
	(d["call"] as Dictionary)["stage"] = "settled"
	if is_town(d):
		TownBank.strike(s, slot, String(d["sid"]))
		return
	var bs: Dictionary = s.hub_m8.civic.bank_slots.get(slot, {})
	for l: Dictionary in bs.get("loans", []):
		if int(l.get("loan_id", -1)) == int(d.get("loan_id", 0)):
			l["balance"] = 0.0
			l["status"] = "repaid"
	var by: Dictionary = bs.get("bounty_by_faction", {})
	var fid := int(d.get("faction_id", 0))
	by[fid] = maxi(0, int(by.get(fid, 0)) - int(d.get("bounty_coin", 0)))
