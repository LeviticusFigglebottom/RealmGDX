class_name ValleyManorDues
extends RefCounted
## The manor's tax day (cloud W; spec A49: "households pay taxes ... directives"). The week's reckoning (ValleyManor._week)
## was one line in the notices. Now the rents and the tenants' produce are brought: the reeve of the land walks up to the
## lord with the coin and says who paid. In hard times a household is short; the lord lets it go or has it paid, and may
## set next week's rents higher or lower. The tenants are people of the town: they remember it, and so do their kin.
## State: meta[estate]["dues"] {day, until, sum, short, who, names, rent_bp, done} and meta["rent_bp"], saved with the
## manor. A lord nobody finds in two days gets the coin put in the chest. Words and numbers: progression/manor_live.json
## `dues`. The body is RealmArrivalsView's (role "dues").

const TICKS_PER_DAY := 1440
const BP := 10000

static var planted_deaf := false      # tests: nobody minds what the lord does


static func cfg() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyManor.live_cfg().get("dues", {})


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return VoiceWords.fill(String((cfg().get("words", {}) as Dictionary).get(key, "")), args)


## The households of the estate: grown people of the town, the same ones for one estate ([[person, name], ...]).
static func tenants(m: ValleyManor, eid: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var dl: Object = m.session.get(&"deeds") if m.session != null else null
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd tenants:28")
	var st: Object = dl.get(&"store") if dl != null else null
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd tenants:29")
	if st == null or not is_instance_valid(st):
		return []          # the town's people are not there yet (a journey just loaded): they are asked when the reeve speaks
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd tenants:31")
	var ids: Array = []
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd tenants:32")
	var me: int = m.session.deeds.person_of(int((m.sim.estates[eid] as Dictionary)["owner_slot"]))
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd tenants:33")
	for p: Variant in st.persons:
		if int(p) != me and not st.is_visitor(int(p)) and String((st.extra.get(int(p), {}) as Dictionary).get("key", "")) != "":
			ids.append(int(p))
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd tenants:36")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd tenants:37")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd tenants:38")
	for k in mini(ids.size(), maxi(1, int((m.sim.estates[eid] as Dictionary)["tenant_holdings"]))):
		var id: int = ids[posmod((eid & 0xFFFF) + k * 7, ids.size())]
		out.append([id, String(st.display_name(id))])
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd tenants:41")
	return out


## After a week's reckoning: what came in is on its way to the lord, not in the chest yet.
static func begin(m: ValleyManor, eid: int, gross: int) -> void:
	var zzt := Time.get_ticks_usec()
	var est: Dictionary = m.sim.estates[eid]
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd begin:47")
	var me: Dictionary = m.meta[eid]
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd begin:48")
	settle(m, eid)                       # last week's, if it still stands
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd begin:49")
	var bp := int(me.get("rent_bp", BP))
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd begin:50")
	@warning_ignore("integer_division")
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd begin:51")
	var extra := gross * (bp - BP) / BP
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd begin:52")
	est["treasury_cp"] = maxi(0, int(est["treasury_cp"]) + extra)
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd begin:53")
	var sum := mini(maxi(0, gross + extra), int(est["treasury_cp"]))
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd begin:54")
	if sum <= 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd begin:56")
	var ten := tenants(m, eid)
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd begin:57")
	var short := 0
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd begin:58")
	if hard_times(m) or bp > BP:
		@warning_ignore("integer_division")
		short = maxi(1, sum / maxi(1, int(est["tenant_holdings"])) / 2)
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd begin:61")
	est["treasury_cp"] = int(est["treasury_cp"]) - sum
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd begin:62")
	var now := m.now_tick()
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd begin:63")
	me["dues"] = {"from": now, "until": now + 2 * TICKS_PER_DAY, "sum": sum - short, "short": short, "week": int(me.get("weeks", 0)), "rent_bp": bp, "done": false}
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd begin:64")
	if bp != BP:                         # the rents themselves are felt by all who pay them
		for t: Array in ten:
			_mind(m, eid, int(t[0]), int(cfg().get("opinion_high" if bp > BP else "opinion_low", 0)))


## Is it a hard week in the town: hunger, or bread at half as much again?
static func hard_times(m: ValleyManor) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Object = m.session
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd hard_times:72")
	var rs: Array = s.deeds.store.town_reasons if s.deeds != null and s.deeds.store != null else []
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd hard_times:73")
	if rs.any(func(r: Variant) -> bool: return String(r) in ["hunger", "famine", "want", "fire", "siege"]):
		return true
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd hard_times:75")
	return s.surfaces != null and int((s.surfaces.market.price_mult_bp as Dictionary).get(&"grain", BP)) >= 15000


static func _mind(m: ValleyManor, eid: int, person: int, d: int) -> void:
	var zzt := Time.get_ticks_usec()
	if planted_deaf or d == 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd _mind:81")
	var st: Object = m.session.deeds.store
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd _mind:82")
	st.nudge_rel(person, m.session.deeds.person_of(int((m.sim.estates[eid] as Dictionary)["owner_slot"])), d)


## The dues on their way to `slot`: {eid, dues}, {} when none.
static func waiting(m: ValleyManor, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if m == null or m.sim == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd waiting:89")
	for eid: int in m.meta:
		var d: Dictionary = (m.meta[eid] as Dictionary).get("dues", {})
		if not d.is_empty() and not bool(d.get("done", true)) and int((m.sim.estates.get(eid, {}) as Dictionary).get("owner_slot", -1)) == slot:
			if m.now_tick() >= int(d.until):
				settle(m, eid)
				continue
			if not d.has("households"):
				var ten := tenants(m, eid)
				if ten.is_empty():
					return {}
				var who: Array = ten[posmod(int(d.get("week", 0)), ten.size())]
				d["who"] = int(who[0])
				d["name"] = String(who[1])
				d["households"] = ten.map(func(t: Array) -> int: return int(t[0]))
			return {"eid": eid, "dues": d}
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd waiting:104")
	return {}


## Nobody answered: the coin that was brought goes into the chest, and the short household is let be.
static func settle(m: ValleyManor, eid: int) -> void:
	var zzt := Time.get_ticks_usec()
	var d: Dictionary = (m.meta[eid] as Dictionary).get("dues", {})
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd settle:110")
	if d.is_empty() or bool(d.get("done", true)):
		return
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd settle:112")
	(m.sim.estates[eid] as Dictionary)["treasury_cp"] = int((m.sim.estates[eid] as Dictionary)["treasury_cp"]) + int(d.sum)
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd settle:113")
	d["done"] = true
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd settle:114")
	m._sync_page(eid)


static func walker(s: ValleySession, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var m := ValleyManor.of(s) if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd walker:119")
	var w := waiting(m, slot)
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd walker:120")
	if w.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd walker:122")
	var mn := posmod(m.now_tick(), TICKS_PER_DAY)
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd walker:123")
	if mn < int(cfg().get("from_minute", 480)) or mn >= int(cfg().get("to_minute", 1200)):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd walker:125")
	return {"id": "reeve:%d" % (int(w.eid) & 0xFFFF), "role": "dues", "name": reeve_name(int(w.eid)), "road": "north_quarry_road",
		"phase": "stay", "stand": Vector2.INF, "seed": (int(w.eid) & 0xFFFF) * 13 + 3, "sex": "m"}


static func reeve_name(eid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var names: Array = cfg().get("reeves", [""])
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd reeve_name:131")
	return String(names[posmod(eid, names.size())])


static func card(s: ValleySession, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var m := ValleyManor.of(s)
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd card:136")
	var w := waiting(m, slot)
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd card:137")
	if w.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd card:139")
	var d: Dictionary = w.dues
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd card:140")
	var est: Dictionary = m.sim.estates[int(w.eid)]
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd card:141")
	var n := (d.households as Array).size()
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd card:142")
	var body := word("body", {"sum": int(d.sum), "n": n, "estate": String(est["name"])})
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd card:143")
	if int(d.short) > 0:
		body += "\n" + word("body_short", {"name": String(d.name), "short": int(d.short)})
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd card:145")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd card:146")
	if int(d.short) > 0:
		choices.append({"id": "forgive", "text": word("forgive", {"name": String(d.name)}), "enabled": true, "hint": word("forgive_hint")})
		choices.append({"id": "press", "text": word("press"), "enabled": true, "hint": word("press_hint", {"short": int(d.short)})})
	else:
		choices.append({"id": "chest", "text": word("chest"), "enabled": true, "hint": word("chest_hint")})
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd card:151")
	var bp := int(d.rent_bp)
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd card:152")
	var step := int(cfg().get("rent_step_bp", 2500))
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd card:153")
	if bp < BP + step:
		choices.append({"id": "raise", "text": word("raise"), "enabled": true, "hint": word("raise_hint")})
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd card:155")
	if bp > BP - step:
		choices.append({"id": "lower", "text": word("lower"), "enabled": true, "hint": word("lower_hint")})
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd card:157")
	return {"title": reeve_name(int(w.eid)), "subtitle": word("subtitle", {"estate": String(est["name"])}), "body": body,
		"facts": [{"k": word("k_brought"), "v": VoiceWords.money(int(d.sum))}, {"k": word("k_chest"), "v": VoiceWords.money(int(est["treasury_cp"]))},
			{"k": word("k_rents"), "v": word("rents_%s" % ("high" if bp > BP else "low" if bp < BP else "fair"))}],
		"choices": choices, "show_hints": true, "realm_material": "manuscript"}


## The lord's answer. "raise" and "lower" set next week's rents and leave the matter open; the others close it.
static func act(s: ValleySession, slot: int, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var m := ValleyManor.of(s)
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd act:166")
	var w := waiting(m, slot)
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd act:167")
	if w.is_empty():
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd act:169")
	var eid := int(w.eid)
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd act:170")
	var d: Dictionary = w.dues
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd act:171")
	var me: Dictionary = m.meta[eid]
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd act:172")
	var c := cfg()
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd act:173")
	match choice:
		"raise", "lower":
			var step := int(c.get("rent_step_bp", 2500))
			me["rent_bp"] = clampi(int(d.rent_bp) + (step if choice == "raise" else -step), BP - step, BP + step)
			d["rent_bp"] = int(me.rent_bp)
			return {"ok": true, "open": true, "text": word("said_" + choice)}
		"forgive":
			for p: int in d.households:
				_mind(m, eid, p, int(c.get("opinion_kin", 20)))
			_mind(m, eid, int(d.who), int(c.get("opinion_forgiven", 120)))
			settle(m, eid)
			return {"ok": true, "text": word("said_forgive", {"name": String(d.name)})}
		"press":
			d["sum"] = int(d.sum) + int(d.short)
			for p2: int in d.households:
				_mind(m, eid, p2, -int(c.get("opinion_kin", 20)))
			_mind(m, eid, int(d.who), -int(c.get("opinion_pressed", 180)))
			settle(m, eid)
			return {"ok": true, "text": word("said_press", {"name": String(d.name)})}
		"chest":
			settle(m, eid)
			return {"ok": true, "text": word("said_chest", {"sum": int(d.sum)})}
	zzt = LoadTrace.zz(zzt, "valley_manor_dues.gd act:195")
	return {"ok": false, "text": ""}
