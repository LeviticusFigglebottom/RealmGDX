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
	var zzt := Time.get_ticks_usec()
	return ValleyRoadTravel.cfg("collector")


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return VoiceWords.fill(String((cfg().get("words", {}) as Dictionary).get(key, "")), args)


## The slot's debts themselves, not a copy.
static func debts(s: ValleySession, slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	if s == null or s.hub_m8 == null or s.hub_m8.civic == null:
		return []
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd debts:28")
	return (s.hub_m8.civic.bank_slots.get(slot, {}) as Dictionary).get("debt_situations", [])


static func open_count(s: ValleySession, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return debts(s, slot).filter(func(d: Dictionary) -> bool: return String((d.get("call", {}) as Dictionary).get("stage", "posted")) != "settled").size()


static func _now(s: ValleySession) -> int:
	var zzt := Time.get_ticks_usec()
	return int(s.chronicle.call(&"get_tick"))


## A new debt: he sets out the same day.
static func begin(s: ValleySession, d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var now := _now(s)
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd begin:42")
	d["call"] = {"stage": "due", "from": now, "until": now + int(cfg().get("days", 2)) * TICKS_PER_DAY, "paid": 0, "asked": false, "extra": 0}


static func owed(d: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var c: Dictionary = d.get("call", {})
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd owed:47")
	return maxi(0, int(d.get("bounty_coin", 0)) + int(c.get("extra", 0)) - int(c.get("paid", 0)))


## The debt he is out for now, {} when none (or it is night: he keeps the counting house's hours).
static func calling(s: ValleySession, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if s == null or s.chronicle == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd calling:54")
	var now := _now(s)
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd calling:55")
	var m := posmod(now, TICKS_PER_DAY)
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd calling:56")
	if m < int(cfg().get("from_minute", 420)) or m >= int(cfg().get("to_minute", 1260)):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd calling:58")
	for d: Dictionary in debts(s, slot):
		var c: Dictionary = d.get("call", {})
		if String(c.get("stage", "")) == "due" and now >= int(c.get("from", 0)):
			return d
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd calling:62")
	return {}


## The debts whose time has run out without him: they go on the player's name.
static func overdue(s: ValleySession, slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var now := _now(s)
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd overdue:68")
	return debts(s, slot).filter(func(d: Dictionary) -> bool:
		var c: Dictionary = d.get("call", {})
		return String(c.get("stage", "")) == "due" and now >= int(c.get("until", 0)))


## His name: one of the counting house's people, the same for one debt.
static func name_of(s: ValleySession, d: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var names: Array = cfg().get("names", [""])
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd name_of:76")
	return String(names[posmod(int(s.world_seed) + int(d.get("loan_id", 0)), names.size())])


## The body the arrivals' view draws: {} when he is not out.
static func walker(s: ValleySession, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := calling(s, slot)
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd walker:82")
	if d.is_empty() or planted_nobody:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd walker:84")
	return {"id": "debt:%d" % int(d.get("loan_id", 0)), "role": "debt", "name": name_of(s, d), "road": String(cfg().get("road", "east_caravan_highroad")),
		"phase": "stay", "stand": Vector2.INF, "seed": int(d.get("loan_id", 0)) * 31 + 7, "sex": "m"}


static func card(s: ValleySession, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := calling(s, slot)
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd card:90")
	if d.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd card:92")
	var c: Dictionary = d["call"]
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd card:93")
	var due := owed(d)
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd card:94")
	var purse := s.surfaces.coin_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd card:95")
	var part := part_of(d, purse)
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd card:96")
	var place := s.settlement_name(int(d.get("branch_id", 0)))
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd card:97")
	var again := int(c.paid) > 0 or bool(c.asked)
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd card:98")
	var choices: Array = [
		{"id": "pay", "text": word("pay", {"sum": due}), "enabled": purse >= due, "hint": word("pay_hint") if purse >= due else word("pay_short", {"sum": purse})},
		{"id": "part", "text": word("part", {"sum": part if part > 0 else least_part(d)}), "enabled": part > 0 and part < due, "hint": word("part_hint", {"days": int(cfg().get("part_days", 3))})},
	]
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd card:102")
	if not bool(c.asked):
		choices.append({"id": "time", "text": word("time"), "enabled": true, "hint": word("time_hint", {"days": int(cfg().get("time_days", 2)), "sum": time_price(d)})})
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd card:104")
	choices.append({"id": "refuse", "text": word("refuse"), "enabled": true, "hint": word("refuse_hint")})
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd card:105")
	return {"title": name_of(s, d), "subtitle": word("subtitle", {"place": place}), "body": word("body_again" if again else "body", {"sum": due, "place": place}),
		"facts": [{"k": word("k_owed"), "v": VoiceWords.money(due)}, {"k": word("k_purse"), "v": VoiceWords.money(purse)}],
		"choices": choices, "show_hints": true, "realm_material": "manuscript"}


static func least_part(d: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(1, ceili(float(owed(d)) * float(cfg().get("part_least_bp", 2500)) / 10000.0))


## What he would take today of a purse that cannot pay it all: half of what is owed, or what there is, never under a quarter.
static func part_of(d: Dictionary, purse: int) -> int:
	var zzt := Time.get_ticks_usec()
	var least := least_part(d)
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd part_of:117")
	return clampi(purse, least, maxi(least, ceili(owed(d) / 2.0))) if purse >= least else 0


static func time_price(d: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(1, ceili(float(owed(d)) * float(cfg().get("time_bp", 1000)) / 10000.0))


## The player's answer. {ok, outcome ("paid" | "part" | "time" | "refused"), text}; "refused" leaves the posting to the caller.
static func act(s: ValleySession, slot: int, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := calling(s, slot)
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd act:127")
	if d.is_empty():
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd act:129")
	var c: Dictionary = d["call"]
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd act:130")
	var now := _now(s)
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd act:131")
	var purse := s.surfaces.coin_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd act:132")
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
			_wait(c, now, int(cfg().get("part_days", 3)))
			return {"ok": true, "outcome": "part", "text": word("said_part", {"sum": part, "rest": owed(d), "days": int(cfg().get("part_days", 3))})}
		"time":
			if bool(c.asked):
				return {"ok": false, "text": ""}
			c["asked"] = true
			c["extra"] = int(c.extra) + time_price(d)
			_wait(c, now, int(cfg().get("time_days", 2)))
			return {"ok": true, "outcome": "time", "text": word("said_time", {"sum": owed(d), "days": int(cfg().get("time_days", 2))})}
		"refuse":
			return {"ok": true, "outcome": "refused", "text": word("said_refused")}
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd act:158")
	return {"ok": false, "text": ""}


static func _wait(c: Dictionary, now: int, days: int) -> void:
	var zzt := Time.get_ticks_usec()
	c["from"] = now + days * TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd _wait:163")
	c["until"] = int(c["from"]) + int(cfg().get("days", 2)) * TICKS_PER_DAY


static func _take(s: ValleySession, slot: int, sum: int) -> void:
	var zzt := Time.get_ticks_usec()
	s.surfaces.credit_coin(slot, -sum)
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd _take:168")
	if s.purse != null:
		s.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd _take:170")
	if s.deeds != null:
		s.deeds.reconcile_purse(slot)


## Paid: the loan is closed, and the price on his head for it comes down.
static func _settle(s: ValleySession, slot: int, d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	(d["call"] as Dictionary)["stage"] = "settled"
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd _settle:177")
	var bs: Dictionary = s.hub_m8.civic.bank_slots.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd _settle:178")
	for l: Dictionary in bs.get("loans", []):
		if int(l.get("loan_id", -1)) == int(d.get("loan_id", 0)):
			l["balance"] = 0.0
			l["status"] = "repaid"
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd _settle:182")
	var by: Dictionary = bs.get("bounty_by_faction", {})
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd _settle:183")
	var fid := int(d.get("faction_id", 0))
	zzt = LoadTrace.zz(zzt, "valley_debt_collector.gd _settle:184")
	by[fid] = maxi(0, int(by.get(fid, 0)) - int(d.get("bounty_coin", 0)))
