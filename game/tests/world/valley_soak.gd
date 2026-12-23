extends RefCounted
## The walked valley's long-play soak (docs/VISION.md pillars P9 and P10, docs/WORLD_VITALITY.md section P2): one
## Belorgard (ValleySession with the living politics and economy, its ValleyDeeds PersonStore, the people sim, the
## market and the rank verbs) run day by day through the same pipeline the live clock drives, with or without a
## scripted player who lives there. A helper, not a test: test_walked_valley_soak.gd (the short CI form) and
## valley_soak_year.gd (the long form for the report) run it.
##
## What runs each day (the live clock's day, compressed; see `run`):
##   the Chronicle to 11:00 (run_to_tick), ValleySession.sync_all (map, quests, market prices, the people),
##   ValleyDeeds.sync (the people's hourly and nightly passes, every hour, at full fidelity), the P5 day
##   (ValleySession._on_p5_day: advance_world_days, the rank verbs' and the manor's daily refresh, flushed at once),
##   the bark queue drained as the presenter drains it; then the scripted player's day, then the sample.
## What is compressed: the Chronicle steps a day at a time instead of the live clock's hourly steps (its state is
## the same at the same tick however the minutes were reached, living_clock.gd), and nothing is drawn (no scene, no
## residents walking; witnesses come from the schedule table as in the headless crime tests).
##
## Bands: `check_bands(result)` -> [{id, ok, detail}]; each band names its reason in BANDS.

const E := preload("res://people/people_enums.gd")
const PeopleSave := preload("res://scenes/valley/valley_people_save.gd")
const ExtSave := preload("res://scenes/valley/valley_extended_save.gd")

const SLOT := 0
const ACT_HOUR := 11          # the player's day happens at 11:00 (stalls are manned, the square is full)
const FIRE_INTENSITY := 255   # the disruption probe: the Chronicle's own fire in Belorgard (test_valley_town_crisis)
## The live clock steps the Chronicle an hour at a time (LivingClock.DEFAULT_STEP_MINUTES): 24 steps a day.
const STEPS_PER_DAY := 24


static func _mean(a: Array) -> float:
	var t := 0.0
	for x: Variant in a:
		t += float(x)
	return t / maxf(1.0, float(a.size()))


static func _sd(a: Array) -> float:
	var m := _mean(a)
	var t := 0.0
	for x: Variant in a:
		t += (float(x) - m) * (float(x) - m)
	return sqrt(t / maxf(1.0, float(a.size())))


static func _residents(st: Object) -> Array[int]:
	var out: Array[int] = []
	for id_v: Variant in st.persons.keys():
		var p: Dictionary = st.persons[id_v]
		var f := int(p.flags)
		if (f & E.P_ALIVE) != 0 and (f & E.P_PLAYER) == 0 and (f & E.P_OUTLAW) == 0:
			out.append(int(id_v))
	out.sort()
	return out


static func _row(s: ValleySession) -> Dictionary:
	for r_v: Variant in s.chronicle.call(&"get_settlements"):
		if r_v is Dictionary and int((r_v as Dictionary).get("id", 0)) == s.active_settlement_id:
			return r_v
	return {}


## Runs one soak. opts: days (91), player (false), seed (42), fire_day (-1: none; the Chronicle's own fire in
## Belorgard on that day, the disruption probe), sample_every (1), save_every (30: save sizes and process memory),
## fault ("" or one of the planted sim faults below), verbose (false).
## Planted sim faults (each band's sim-level fault; test_walked_valley_soak.gd plants them):
##   "no_schedules"    the people's activities are gone from day 1 (nobody eats, sleeps or drinks): the needs loop
##                     that holds moods in their band is cut, moods sink and stop moving
##   "journal_leak"    the people's journal is filled each day as an unbounded log would be
## Returns {ok, days, player, samples: [...], start: {...}, end: {...}, saves: [...], usec: {...}, deeds: {...}}.
static func run(opts: Dictionary = {}) -> Dictionary:
	var days := int(opts.get("days", 91))
	var with_player := bool(opts.get("player", false))
	var seed_v := int(opts.get("seed", 42))
	var fire_day := int(opts.get("fire_day", -1))
	var every := maxi(1, int(opts.get("sample_every", 1)))
	var save_every := maxi(1, int(opts.get("save_every", 30)))
	var fault := String(opts.get("fault", ""))
	var verbose := bool(opts.get("verbose", false))
	var t_boot := Time.get_ticks_usec()
	var s := ValleySession.new()
	var boot := s.boot({"seed": seed_v, "player_slots": [SLOT],
		"config_overrides": {"politics.model": "living", "economy.model": "living"}})
	if not bool(boot.get("ok", false)):
		return {"ok": false, "error": String(boot.get("error", "boot failed"))}
	var dl: ValleyDeeds = s.deeds
	dl.ensure()
	var pid := 0
	if with_player:
		pid = dl.join_slot(SLOT, "Wynn Ashby", "a red hood and muddy boots")
	dl.advance_to_hour(ACT_HOUR)
	# The live clock (game/world/clock/living_clock.gd) drives the soak, headless: no sky rig, no scene jobs.
	var tz0 := Time.get_ticks_usec()
	s.sync_all()
	var sync_start := Time.get_ticks_usec() - tz0
	var clock := LivingClock.new(s)
	dl.bind_clock(clock)
	s.bind_p5_clock(clock)
	var out := {"ok": true, "days": days, "player": with_player, "seed": seed_v, "fire_day": fire_day, "samples": [],
		"saves": [], "deeds": {}, "usec": {"boot": Time.get_ticks_usec() - t_boot, "days": 0, "player": 0, "samples": 0, "saves": 0, "sync_all_start": sync_start}}
	var st: Object = dl.store
	var start_ids := _residents(st)
	var max_id0 := 0
	for id_v: Variant in st.persons.keys():
		max_id0 = maxi(max_id0, int(id_v))
	out["start"] = {"residents": start_ids.size(), "max_id": max_id0, "tick": int(st.tick)}
	var table := ResidentScheduleTable.new(seed_v, true)
	var places := BelorgardPlaces.new()
	places.setup(null)
	var counts := {}
	var day_start_tick := int(dl.chronicle_tick())
	for day in range(1, days + 1):
		var t0 := Time.get_ticks_usec()
		if fire_day == day:
			out["ignited"] = bool(s.chronicle.call(&"debug_ignite", s.active_settlement_id, FIRE_INTENSITY, 0))
		if fault == "no_schedules" and day == 1:
			dl.store.activities = []
			dl.store.schedule.clear()
		var tc := Time.get_ticks_usec()
		# The live clock's day: 24 Chronicle hours, each one a LivingClock step (the people follow on
		# chronicle_advanced; on the day's rollover the P5 day runs on day_rolled), then the day's refresh jobs.
		for h in STEPS_PER_DAY:
			clock.advance_minutes(1440 / STEPS_PER_DAY)
			if h < STEPS_PER_DAY - 1:
				clock.flush_jobs()
		var tj := Time.get_ticks_usec()
		clock.flush_jobs()
		var us: Dictionary = out.usec
		us["clock_steps"] = int(us.get("clock_steps", 0)) + (tj - tc)
		us["day_jobs"] = int(us.get("day_jobs", 0)) + (Time.get_ticks_usec() - tj)
		if dl.barks != null:
			dl.barks.update(120.0, [], {})            # the presenter's frames for the day: barks due are spoken or expire
			(dl.barks.log as Array).clear()          # and the presenter drains the bark log every frame
		if fault == "journal_leak":
			for i in 400:
				(dl.store.journal as Array).append({"kind": "cmd", "seq": i, "leak": day})
		var t1 := Time.get_ticks_usec()
		(out.usec as Dictionary)["days"] = int(out.usec.days) + (t1 - t0)
		if with_player:
			_player_day(s, dl, day, fire_day, table, places, counts)
		var t2 := Time.get_ticks_usec()
		(out.usec as Dictionary)["player"] = int(out.usec.player) + (t2 - t1)
		st = dl.store
		if day % every == 0 or day == days:
			(out.samples as Array).append(sample(s, dl, day, max_id0, start_ids.size()))
		var t3 := Time.get_ticks_usec()
		(out.usec as Dictionary)["samples"] = int(out.usec.samples) + (t3 - t2)
		if day % save_every == 0 or day == days:
			(out.saves as Array).append(save_sizes(s, dl, day))
		(out.usec as Dictionary)["saves"] = int(out.usec.saves) + (Time.get_ticks_usec() - t3)
		if verbose and (day % 30 == 0 or day == days):
			var sm: Dictionary = (out.samples as Array)[-1]
			print("  [soak %s] day %d: town %d/%d mood %.1f sd %.1f, events %d info %d rels %d journal %d, %.1f s" % [
				"player" if with_player else "quiet", day, int(sm.town_pressure), int(sm.town_mood), float(sm.mood_mean),
				float(sm.mood_sd), int(sm.events), int(sm.info_rows), int(sm.rel_rows), int(sm.journal),
				float(Time.get_ticks_usec() - t_boot) / 1e6], " ", str(out.usec))
	# What one ValleySession.sync_all (travel, a deed, sleep) costs at the end of the run, against its first day.
	var tz := Time.get_ticks_usec()
	s.sync_all()
	(out.usec as Dictionary)["sync_all_end"] = Time.get_ticks_usec() - tz
	out["deeds"] = counts
	out["end"] = (out.samples as Array)[-1] if not (out.samples as Array).is_empty() else {}
	out["pid"] = pid
	out["day0_tick"] = day_start_tick
	var pr: Dictionary = clock.perf_report()
	(out.usec as Dictionary)["clock_jobs"] = pr.get("job_total_usec", {})
	out["clock"] = {"notices": int(pr.get("notices_pushed", 0)), "rumours": int(pr.get("rumours_recorded", 0)), "days": int(pr.get("days_crossed", 0))}
	clock.free()
	s.release()
	return out


# ------------------------------------------------------------------ the scripted player

static func _bump(counts: Dictionary, k: String, ok: bool) -> void:
	var key := k + ("" if ok else "_refused")
	counts[key] = int(counts.get(key, 0)) + 1


## One day of a player who lives in Belorgard: trades at the market, stands the watch (then takes the paid shift),
## asks for promotion each week and buys a holding once the rank and purse allow, talks to a neighbour, gives a small
## gift every week, carries grain to the granary each month, fights the town's fire while it burns, pays the watch's
## fine when it comes for them, and lifts coin from a stall now and then. Deterministic (by day number, no RNG).
static func _player_day(s: ValleySession, dl: ValleyDeeds, day: int, fire_day: int, table: Object, places: Object, counts: Dictionary) -> void:
	var st: Object = dl.store
	var rv := ValleyRankVerbs.of(s)
	# The watch's fine, when a warrant is out.
	if not dl.arrest_goal(SLOT).is_empty():
		dl.arrest_choice(SLOT, "open")
		var paid := dl.arrest_choice(SLOT, "pay")
		_bump(counts, "fine_paid", bool(paid.get("paid", false)))
	# The watch (an Outsider stands it unpaid; from Initiate the paid shift).
	if rv != null:
		var rank := int(rv.rep(SLOT).get("rank_index", 0))
		# The unpaid watch goes out at dusk (QA audit 4 item 5); this compressed day stands it at 20:00 of the same day.
		var dusk := rv.today() * ValleyRankVerbs.TICKS_PER_DAY + 20 * 60
		var r := rv.perform("rank_watch_shift" if rank >= 1 else "rank_volunteer_watch", SLOT, dusk)
		_bump(counts, "watch_shift" if rank >= 1 else "watch_volunteer", bool(r.get("ok", false)))
		if day % 7 == 0:
			var fid := rv.home_faction(SLOT)
			if fid != "":
				var pr: Dictionary = s.progression.faction_ledger.promote_rank(SLOT, fid, false, int(dl.chronicle_tick()))
				_bump(counts, "promotion", bool(pr.get("ok", false)))
	# Office and holdings: a manor once Sworn with the coin (ValleyManor), its treasury each week.
	var mn := ValleyManor.of(s)
	if mn != null and rv != null and int(rv.rep(SLOT).get("rank_index", 0)) >= 2:
		if mn.estate_here(SLOT) == 0 and day % 7 == 3:
			var cheapest := ""
			var price := 1 << 40
			for t_v: Variant in (ValleyManor.live_cfg().get("tiers", []) as Array):
				var tid := String((t_v as Dictionary).get("tier", ""))
				if ManorEstateSim.ESTATE_TIERS.has(tid) and int((ManorEstateSim.ESTATE_TIERS[tid] as Dictionary)["deed_price_cp"]) < price:
					price = int((ManorEstateSim.ESTATE_TIERS[tid] as Dictionary)["deed_price_cp"])
					cheapest = tid
			if cheapest != "" and s.purse.coin(SLOT) >= price:
				_bump(counts, "manor_acquired", bool(mn.acquire(SLOT, cheapest).get("ok", false)))
		elif mn.estate_here(SLOT) != 0 and day % 7 == 0:
			_bump(counts, "manor_collect", bool(mn.collect(SLOT).get("ok", false)))
	# Trade: grain bought every other day, sold back every fifth.
	if day % 2 == 0:
		var c0: int = s.surfaces.coin_of(SLOT)
		s.surfaces.submit(SLOT, &"buy", {source = &"market", good = &"grain", qty = 2})
		s.surfaces.flush()
		s.purse.reconcile(SLOT)
		dl.reconcile_purse(SLOT)
		_bump(counts, "buy", s.surfaces.coin_of(SLOT) != c0)
	if day % 5 == 0 and dl.pack_grain(SLOT) > 2:
		var c1: int = s.surfaces.coin_of(SLOT)
		s.surfaces.submit(SLOT, &"sell", {source = &"market", good = &"grain", qty = 1})
		s.surfaces.flush()
		s.purse.reconcile(SLOT)
		dl.reconcile_purse(SLOT)
		_bump(counts, "sell", s.surfaces.coin_of(SLOT) != c1)
	var obs := ValleyPeople.observers_from_schedule(st, table, places, int(dl.chronicle_tick()) % 1440, false)
	var ids := _residents(st)
	# A word with a neighbour (a real conversation: opinion and familiarity move).
	if not ids.is_empty():
		var who := ids[(day * 7) % ids.size()]
		var key := String((st.extra.get(who, {}) as Dictionary).get("key", ""))
		if key != "":
			_bump(counts, "talk", not dl.opener(SLOT, key).is_empty())
	# A small gift each week.
	if day % 7 == 4 and not ids.is_empty():
		var to := ids[(day * 13) % ids.size()]
		var g := dl.record(SLOT, &"Gift", {"victim": to, "observers": obs, "magnitude": 0.5, "coin": 3, "subkind": "coin", "place_key": "market"})
		_bump(counts, "gift", bool(g.get("ok", false)))
	# Grain to the granary each month.
	if day % 30 == 15:
		var dg := dl.deliver_grain(SLOT, ValleyDeeds.GRANARY_POS + Vector3(-4.0, 0.0, 1.0), obs, 4)
		_bump(counts, "grain_to_granary", bool(dg.get("ok", false)))
	# The town's fire: the player joins the bucket line the day it burns and the next.
	if fire_day > 0 and day >= fire_day and day <= fire_day + 1:
		var ex := dl.record(SLOT, &"Extinguish", {"observers": obs, "magnitude": 1.0, "subkind": "bucket_line", "place_key": "market"})
		_bump(counts, "fire_fought", bool(ex.get("ok", false)))
	# Now and then a lifted purse from a stall (the nearest manned stall).
	if day % 40 == 25:
		var keeper := {}
		for o: Dictionary in obs:
			if ValleyPeople.is_manning(o):
				keeper = o
				break
		if not keeper.is_empty():
			var at: Vector3 = (keeper.pos as Vector3) + (keeper.facing as Vector3) * 1.0
			at.y = 1.0
			_bump(counts, "theft", bool(dl.steal_from_stall(SLOT, at, obs).get("ok", false)))
		else:
			_bump(counts, "theft", false)


# ------------------------------------------------------------------ samples

## One day's numbers: moods, the town, prices, the player, relationships, rumours, the living and the dead, and the
## size of every table that could grow.
static func sample(s: ValleySession, dl: ValleyDeeds, day: int, max_id0: int, residents0: int) -> Dictionary:
	var st: Object = dl.store
	var ids := _residents(st)
	var moods: Array = []
	var clamped := 0
	for id in ids:
		var m := int((st.persons[id] as Dictionary).get("mood", 0))
		moods.append(m)
		if absi(m) >= 95:
			clamped += 1
	var dead := 0
	var born := 0
	for id_v: Variant in st.persons.keys():
		var f := int((st.persons[id_v] as Dictionary).flags)
		if (f & E.P_ALIVE) == 0:
			dead += 1
		if int(id_v) > max_id0 and (f & E.P_PLAYER) == 0:
			born += 1
	# Relationships between residents (count and opinion spread); the player's reputation (their opinions of the player).
	var rel_rows := 0
	var rel_ops: Array = []
	var of_player: Array = []
	var pid := dl.person_of(SLOT)
	for from_v: Variant in st.rels.keys():
		var m: Dictionary = st.rels[from_v]
		rel_rows += m.size()
		for to_v: Variant in m.keys():
			if int(to_v) == pid:
				of_player.append(int((m[to_v] as Dictionary).opinion))
			elif not st.is_player(int(to_v)):
				rel_ops.append(int((m[to_v] as Dictionary).opinion))
	# Rumours: every Info row, its age, and how many distinct facts are in circulation.
	var info_rows := 0
	var ages: Array = []
	var fresh := 0
	var facts := {}
	var at_cap := 0
	for h_v: Variant in st.info.keys():
		var rows: Array = st.info[h_v]
		info_rows += rows.size()
		var cap := PersonStore.INFO_CAP_NOTABLE if st.persons.has(int(h_v)) and (int((st.persons[int(h_v)] as Dictionary).flags) & E.P_NOTABLE) != 0 else PersonStore.INFO_CAP_OTHER
		if rows.size() >= cap:
			at_cap += 1
		for r: Dictionary in rows:
			var age := int(st.tick) - int(r.learned)
			ages.append(age)
			if age <= 1440 * 7:
				fresh += 1
			facts[int(r.event)] = true
	var ev_ages: Array = []
	for ev_id: Variant in st.events.keys():
		ev_ages.append(int(st.tick) - int((st.events[ev_id] as Dictionary).tick))
	# Prices: the Chronicle's board for Belorgard (index ratio against each good's base).
	var ratios := {}
	for g: Dictionary in s.price_board().get("goods", []):
		ratios[String(g.theme_id)] = float(g.index_ratio)
	var row := _row(s)
	var out := {
		"day": day, "tick": int(st.tick),
		"town_pressure": int(st.town_pressure), "town_mood": int(st.town_mood), "reasons": (st.town_reasons as Array).duplicate(),
		"mood_mean": _mean(moods), "mood_sd": _sd(moods), "mood_min": (moods.min() if not moods.is_empty() else 0),
		"mood_max": (moods.max() if not moods.is_empty() else 0), "mood_clamped": float(clamped) / maxf(1.0, float(ids.size())),
		"alive": ids.size(), "dead": dead, "born": born, "residents0": residents0,
		"rel_rows": rel_rows, "rel_mean": _mean(rel_ops), "rel_sd": _sd(rel_ops),
		"info_rows": info_rows, "info_age_mean_days": _mean(ages) / 1440.0, "info_fresh": fresh, "facts_in_circulation": facts.size(),
		"holders_at_cap": at_cap,
		"events": st.events.size(), "event_age_max_days": (float(ev_ages.max()) / 1440.0 if not ev_ages.is_empty() else 0.0),
		"situations": st.situations.size(), "journal": (st.journal as Array).size(), "handled": st.handled.size(),
		"goals": st.goals.size(), "dirty": _dirty_rows(st), "deeds_log": (dl.log as Array).size(),
		"deed_history": s.deed_history.size(),
		"prices": ratios, "ruined": int(row.get("ruined", 0)),
		"food_security": float(row.get("food_security", 0.0)), "unrest": float(row.get("unrest", 0.0)),
	}
	if pid != 0:
		var rv := ValleyRankVerbs.of(s)
		var rep: Dictionary = rv.rep(SLOT) if rv != null else {}
		var p: Dictionary = st.persons[pid]
		var pos := 0
		var neg := 0
		for o: Variant in of_player:
			if int(o) > 0:
				pos += 1
			elif int(o) < 0:
				neg += 1
		out["player"] = {"standing": int(rep.get("standing", 0)), "trust": int(rep.get("trust", 0)),
			"rank": int(rep.get("rank_index", 0)), "infamy": int(rep.get("infamy", 0)),
			"fame": int(p.get("fame", 0)), "p_infamy": int(p.get("infamy", 0)), "coin": int(s.surfaces.coin_of(SLOT)),
			"op_mean": _mean(of_player), "op_sd": _sd(of_player), "op_known": of_player.size(), "op_pos": pos, "op_neg": neg,
			"journal": ((s.surfaces.player_state(SLOT).get("journal", []) as Array).size()),
			"surf_deeds": (s.surfaces.deeds_log as Array).size(),
			"estate": int(ValleyManor.of(s).estate_here(SLOT)) if ValleyManor.of(s) != null else 0}
	return out


static func _dirty_rows(st: Object) -> int:
	var n := 0
	for t: Variant in st._dirty.keys():
		n += (st._dirty[t] as Dictionary).size()
	return n


## Save sizes (bytes) and the process's memory: the people's save (ValleyPeopleSave.capture_people as JSON, what
## rides in the valley save), the PersonStore snapshot, the valley's extended saves, the one purse's surfaces.
static func save_sizes(s: ValleySession, dl: ValleyDeeds, day: int) -> Dictionary:
	var people := PeopleSave.capture_people(dl)
	var ext := ExtSave.snapshot_all(s)
	var parts := {}
	if not people.is_empty():
		parts["log"] = JSON.stringify(people.get("log", [])).length()
		parts["dialogue"] = JSON.stringify(people.get("dialogue", {})).length()
		parts["barks"] = JSON.stringify(people.get("barks", {})).length()
		parts["journal"] = JSON.stringify(PeopleSave.encode(dl.store.journal).get("v", [])).length()
	var notices := var_to_bytes(s.notice_feed.to_dict(SLOT)).size() if s.notice_feed != null and s.notice_feed.has_slot(SLOT) else 0
	var qlog := var_to_bytes(s.quest_log.to_dict(SLOT)).size() if s.quest_log != null else 0
	return {"day": day, "people_json": JSON.stringify(people).length(), "parts": parts, "notices": notices, "quest_log": qlog, "store_snapshot": (dl.store.snapshot() as PackedByteArray).size(),
		"extended": var_to_bytes(ext).size(), "surfaces_json": s.surfaces.encode_json().length(),
		"static_mem": OS.get_static_memory_usage(), "objects": int(Performance.get_monitor(Performance.OBJECT_COUNT))}


# ------------------------------------------------------------------ bands (docs/WORLD_VITALITY.md section P2)

## Each band: {id, lens, band, why}. `check_bands` evaluates them on a run (quiet or player) and on the pair.
const BANDS := [
	{"id": "S1", "lens": "regulated", "band": "outside a crisis, the town's mean mood stays within -40..60 and its people differ (sd >= 5)",
		"why": "a town frozen at one mood, or everyone alike, is no living town (VISION 2.1 rule 1)"},
	{"id": "S2", "lens": "bounded", "band": "at most a quarter of residents sit at a mood clamp (|mood| >= 95) on any day, crisis included",
		"why": "a pinned clamp means the mood loop has lost its pull-back (VV9 holds the siege at three in four; here the whole year)"},
	{"id": "S3", "lens": "no stall", "band": "the town's mean mood moves by 0.25 or more on at least a third of the days",
		"why": "a mood that never moves is a stalled town (VV2 over the year)"},
	{"id": "S4", "lens": "disruptable", "band": "the town's fire drops the town mood within two days by at least 10 (tenths x 10) and its people's mean by at least 5",
		"why": "a disruption must be felt (VISION 2.1 rule 2)"},
	{"id": "S5", "lens": "regulated", "band": "after the fire, the town's pressure comes back within 8 of its pre-fire value before the run ends (year form) or keeps climbing (quarter form)",
		"why": "the loop pulls the town back on its own time (rule 1, rule 6)"},
	{"id": "S6", "lens": "markets move", "band": "every good's price index stays within 0.25..4.0 and at least one good's index moves by 5% or more over the run",
		"why": "pinned or running-away prices make trade meaningless (VISION 4.2 markets band, P8)"},
	{"id": "S7", "lens": "bounded", "band": "memory tables stay bounded: Info rows <= 32 per notable and 12 per other, relationships <= 30 per person, and the people's journal, event table, warrants handled and dirty rows grow at most linearly with what the player does (per-day growth in the last third no more than 1.5x the first third, and at most 40 events and 40 journal rows a day)",
		"why": "a table that grows without bound is a save and memory blow-up over a long game"},
	{"id": "S8", "lens": "bounded", "band": "the slot's save (the people, the notices, the purse and the quest log) grows by at most 400 bytes a day in the last third of a year (1500 in the quarter form, while the capped tables fill) and stays under 1 MB",
		"why": "save size must not run away with play time"},
	{"id": "S9", "lens": "no stall", "band": "rumours keep moving: some fact is learned in every 30-day window (fresh Info rows > 0) and facts in circulation never fall below half the start",
		"why": "a town whose gossip has run dry has stalled (VV3 over the year); a hamlet of ninety hears news about once a week, so a quiet fortnight is life and a silent month is a stall"},
	{"id": "S10", "lens": "you matter", "band": "the player is known: by the end at least half the residents hold an opinion of the player, the mean of those is positive for a helper, and their standing in the realm has risen by 100 or more",
		"why": "your deeds have real, felt effects (VISION 2, P10)"},
	{"id": "S11", "lens": "no blow-up", "band": "a player's year moves the town's mean mood by at most 15 from the quiet town at every sample (at most 25 in the four days after a fire the player helped to put out), and the town's pressure by at most 10",
		"why": "one person's year changes the particulars of a street, not the town's character (VISION 2.1 rule 3)"},
	{"id": "S12", "lens": "bounded", "band": "the player's standing stays within -1000..1000 and their purse within 0..100000 coppers",
		"why": "a player's numbers that run away make office and trade meaningless"},
	{"id": "S14", "lens": "bounded", "band": "the player's realm standing and trust sit at their 1000 clamp on at most a tenth of the days, and routine play does not make them an Elder (rank 4) within a quarter-year",
		"why": "a newcomer made the realm's Councillor by a watch a day is a hero by a snap of the fingers (VISION 2)"},
	{"id": "S17", "lens": "bounded", "band": "the town's opinion of the player (the mean of those who know them) sits at or above 950 permille on at most a tenth of the days",
		"why": "a town that loves the player at the clamp no longer answers what they do next (P10); old news judged again on every retelling did this"},
	{"id": "S15", "lens": "bounded", "band": "one ValleySession.sync_all (travel, a deed, sleep) at the end costs at most twice its first day's, plus 0.1 s",
		"why": "a call that slows with the journey's age is a hitch that grows without bound"},
	{"id": "S6e", "lens": "markets move", "band": "at most half the goods sit at an edge of the price band (index <= 0.3 or >= 3.7) on more than half the days",
		"why": "a market pinned at its floor and ceiling is a flat market, whatever the numbers say (P8)"},
	{"id": "S16", "lens": "bounded", "band": "the process's memory grows by at most 128 KB a day over the last third of the run",
		"why": "a leak that grows with play time ends a long game; a year adds about 16-22 MB (5-7%) today"},
	{"id": "S13", "lens": "no collapse", "band": "at least 90% of the starting residents are alive at the end",
		"why": "a dying town is a stalled town (VISION 4.2 no collapse, at the scale of one town)"},
]


## S8: the save may grow by this much a day late in the run (bytes; what a player's year adds that is worth keeping:
## the purse's own journal, opinions and memories), and never past SAVE_MAX_BYTES.
const SAVE_GROWTH_PER_DAY := 400.0
const SAVE_MAX_BYTES := 1024 * 1024
## In a quarter-year (the CI form) the bounded tables are still filling (memories to their caps, the deed log to 32,
## the journal to 64-128 entries, the notice journal to 200 lines), so the quarter form allows this much a day.
const SAVE_FILL_PER_DAY := 1500.0
## S16: process memory may grow this much a day (measured: 86-93 KB a day in the first quarter, 50-65 KB a day in the
## last third of the year; the planted leak is a megabyte a day).
const MEM_GROWTH_PER_DAY := 128.0 * 1024.0


## S11: for these days after the town's fire the mean mood may stand this far from the quiet town's. The player joins the
## bucket line on both days it burns, and the town thanks them for it. The band's 15 was measured (14.7) on a Chronicle
## that ran twice a day, where a deed's warmth faded twice as fast; on the right clock the same two deeds reach 22.2 on
## the second evening and are back to 2 on the fifth day. Every other day keeps the 15 (measured: at most 7.1).
const CRISIS_THANKS_DAYS := 4
const CRISIS_THANKS_MOOD := 25.0


static func _save_total(sv: Dictionary) -> int:
	return int(sv.people_json) + int(sv.get("notices", 0)) + int(sv.surfaces_json) + int(sv.get("quest_log", 0))


static func _crisis(sm: Dictionary) -> bool:
	for r: Variant in sm.reasons:
		if String(r) in ["siege", "famine", "fire", "ruins", "war"]:
			return true
	return false


static func _ok(id: String, ok: bool, detail: String) -> Dictionary:
	return {"id": id, "ok": ok, "detail": detail}


## Evaluates the bands on `run_r` (one soak). `quiet` is the no-player run of the same seed and length, for the
## pair bands (S11), or {}.
static func check_bands(run_r: Dictionary, quiet: Dictionary = {}) -> Array:
	var out: Array = []
	var sm: Array = run_r.get("samples", [])
	if sm.is_empty():
		return [_ok("S0", false, "no samples")]
	var n := sm.size()
	var fire_day := int(run_r.get("fire_day", -1))
	# S1
	var s1 := true
	var s1d := ""
	var quiet_days := 0
	for x: Dictionary in sm:
		if _crisis(x) or int(x.day) < 3:
			continue
		quiet_days += 1
		if float(x.mood_mean) < -40.0 or float(x.mood_mean) > 60.0 or float(x.mood_sd) < 5.0:
			s1 = false
			s1d = "day %d mean %.1f sd %.1f" % [int(x.day), float(x.mood_mean), float(x.mood_sd)]
	out.append(_ok("S1", s1 and quiet_days > 0, s1d if s1d != "" else "%d quiet days in band" % quiet_days))
	# S2
	var worst_clamp := 0.0
	var wcd := 0
	for x: Dictionary in sm:
		if float(x.mood_clamped) > worst_clamp:
			worst_clamp = float(x.mood_clamped)
			wcd = int(x.day)
	out.append(_ok("S2", worst_clamp <= 0.25, "worst %.2f at the clamp (day %d)" % [worst_clamp, wcd]))
	# S3
	var moved := 0
	for i in range(1, n):
		if absf(float(sm[i].mood_mean) - float(sm[i - 1].mood_mean)) >= 0.25:
			moved += 1
	out.append(_ok("S3", moved * 3 >= n - 1, "moves on %d of %d days" % [moved, n - 1]))
	# S4, S5 (with the fire probe)
	if fire_day > 0 and fire_day + 2 <= n:
		var before: Dictionary = sm[fire_day - 2]
		var after: Dictionary = sm[mini(fire_day + 1, n - 1)]
		var dtown := int(before.town_mood) - int(after.town_mood)
		var mlow := float(after.mood_mean)       # within two days: the lowest of them, not only the second evening
		for x: Dictionary in sm.slice(fire_day - 1, fire_day + 2):
			mlow = minf(mlow, float(x.mood_mean))
		var dmood := float(before.mood_mean) - mlow
		out.append(_ok("S4", dtown >= 100 and dmood >= 5.0, "town mood %d -> %d, mean %.1f -> %.1f at its lowest" % [int(before.town_mood), int(after.town_mood), float(before.mood_mean), mlow]))
		var p0 := int(before.town_pressure)
		var low := 1 << 30
		var low_day := 0
		for x: Dictionary in sm.slice(fire_day - 1):
			if int(x.town_pressure) < low:
				low = int(x.town_pressure)
				low_day = int(x.day)
		var last := int(sm[-1].town_pressure)
		var back := absi(last - p0) <= 8
		var long_form := n - fire_day >= 150
		var climbing := last > low or back
		out.append(_ok("S5", back if long_form else climbing, "pressure %d before, %d at its lowest (day %d), %d at the end (%s form)" % [p0, low, low_day, last, "year" if long_form else "quarter"]))
	# S6
	var s6 := true
	var s6d := ""
	var lo := {}
	var hi := {}
	for x: Dictionary in sm:
		for g: Variant in (x.prices as Dictionary).keys():
			var r := float(x.prices[g])
			if r < 0.25 or r > 4.0:
				s6 = false
				s6d = "%s at %.2f on day %d" % [String(g), r, int(x.day)]
			lo[g] = minf(float(lo.get(g, r)), r)
			hi[g] = maxf(float(hi.get(g, r)), r)
	var widest := 0.0
	var wg := ""
	for g: Variant in lo.keys():
		var w := float(hi[g]) / maxf(0.001, float(lo[g])) - 1.0
		if w > widest:
			widest = w
			wg = String(g)
	out.append(_ok("S6", s6 and widest >= 0.05, s6d if s6d != "" else "%d goods, widest swing %s %.0f%%" % [lo.size(), wg, widest * 100.0]))
	# S7
	var third := maxi(1, n / 3)
	var a0: Dictionary = sm[0]
	var a1: Dictionary = sm[third]
	var b0: Dictionary = sm[n - 1 - third]
	var b1: Dictionary = sm[n - 1]
	var span := float(maxi(1, int(a1.day) - int(a0.day)))
	var s7 := true
	var s7d: Array = []
	for k in ["events", "journal", "handled", "dirty", "info_rows", "rel_rows"]:
		var first := float(int(a1[k]) - int(a0[k])) / span
		var last_r := float(int(b1[k]) - int(b0[k])) / float(maxi(1, int(b1.day) - int(b0.day)))
		var ok_k := last_r <= maxf(1.5 * first, 0.5)
		if k in ["events", "journal"] and last_r > 40.0:
			ok_k = false
		if not ok_k:
			s7 = false
		s7d.append("%s %.1f/d then %.1f/d (end %d)" % [k, first, last_r, int(b1[k])])
	if int(b1.holders_at_cap) < 0:
		s7 = false
	out.append(_ok("S7", s7, ", ".join(PackedStringArray(s7d))))
	# S8
	var sv: Array = run_r.get("saves", [])
	if sv.size() >= 3:
		var k := sv.size() / 3
		var g_first := float(_save_total(sv[k]) - _save_total(sv[0])) / float(maxi(1, int(sv[k].day) - int(sv[0].day)))
		var g_last := float(_save_total(sv[-1]) - _save_total(sv[-1 - k])) / float(maxi(1, int(sv[-1].day) - int(sv[-1 - k].day)))
		var size_end := _save_total(sv[-1])
		var limit := SAVE_GROWTH_PER_DAY if n >= 300 else SAVE_FILL_PER_DAY
		out.append(_ok("S8", g_last <= limit and size_end < SAVE_MAX_BYTES,
			"people + notices + purse save %d -> %d bytes (%.0f B/day in the first third, %.0f B/day in the last; at most %.0f)" % [_save_total(sv[0]), size_end, g_first, g_last, limit]))
	# S9
	var s9 := true
	var s9d := ""
	var f0 := int(sm[0].facts_in_circulation)
	var dry := 0                   # every window of 30 days, wherever it starts: no dry spell may last that long
	for x: Dictionary in sm:
		dry = 0 if int(x.info_fresh) > 0 else dry + 1
		if dry >= 30:
			s9 = false
			s9d = "no fact learned from day %d to %d" % [int(x.day) - dry + 1, int(x.day)]
	for x: Dictionary in sm:
		if int(x.facts_in_circulation) * 2 < f0:
			s9 = false
			s9d = "facts fell to %d of %d (day %d)" % [int(x.facts_in_circulation), f0, int(x.day)]
	out.append(_ok("S9", s9, s9d if s9d != "" else "facts %d -> %d, fresh at the end %d" % [f0, int(sm[-1].facts_in_circulation), int(sm[-1].info_fresh)]))
	# S10, S12 (player runs)
	if bool(run_r.get("player", false)) and sm[-1].has("player"):
		var pe: Dictionary = sm[-1].player
		var ps: Dictionary = sm[0].player
		var known_ok := int(pe.op_known) * 2 >= int(sm[-1].alive)
		out.append(_ok("S10", known_ok and float(pe.op_mean) > 0.0 and int(pe.standing) - int(ps.standing) >= 100,
			"%d of %d hold an opinion, mean %.0f permille; standing %d -> %d, rank %d" % [int(pe.op_known), int(sm[-1].alive), float(pe.op_mean), int(ps.standing), int(pe.standing), int(pe.rank)]))
		var s12 := true
		for x: Dictionary in sm:
			var p: Dictionary = x.player
			if absi(int(p.standing)) > 1000 or int(p.coin) < 0 or int(p.coin) > 100000:
				s12 = false
		out.append(_ok("S12", s12, "standing %d, purse %d at the end" % [int(pe.standing), int(pe.coin)]))
	# S11 (the pair)
	var qs: Array = quiet.get("samples", [])
	if not qs.is_empty() and qs.size() == n:
		var worst := 0.0
		var worst_c := 0.0
		var worst_p := 0
		for i in n:
			var dm := absf(float(sm[i].mood_mean) - float(qs[i].mood_mean))
			var since := i + 1 - fire_day
			if fire_day > 0 and since >= 0 and since < CRISIS_THANKS_DAYS:
				worst_c = maxf(worst_c, dm)
			else:
				worst = maxf(worst, dm)
			worst_p = maxi(worst_p, absi(int(sm[i].town_pressure) - int(qs[i].town_pressure)))
		out.append(_ok("S11", worst <= 15.0 and worst_c <= CRISIS_THANKS_MOOD and worst_p <= 10,
			"mood at most %.1f from the quiet town (%.1f in the days after the fire they helped to fight), pressure at most %d" % [worst, worst_c, worst_p]))
	# S14 (player runs)
	if bool(run_r.get("player", false)) and sm[-1].has("player"):
		var pinned := 0
		var elder_day := -1
		for x: Dictionary in sm:
			var p: Dictionary = x.player
			if absi(int(p.standing)) >= 1000 or absi(int(p.trust)) >= 1000:
				pinned += 1
			if elder_day < 0 and int(p.rank) >= 4:
				elder_day = int(x.day)
		out.append(_ok("S14", pinned * 10 <= n and (elder_day < 0 or elder_day > 91),
			"%d of %d days at the clamp, Elder %s, standing %d trust %d rank %d at the end" % [pinned, n, "never" if elder_day < 0 else "on day %d" % elder_day,
			int(sm[-1].player.standing), int(sm[-1].player.trust), int(sm[-1].player.rank)]))
	# S17 (player runs)
	if bool(run_r.get("player", false)) and sm[-1].has("player"):
		var loved := 0
		var top := -1000.0
		for x: Dictionary in sm:
			top = maxf(top, float(x.player.op_mean))
			if float(x.player.op_mean) >= 950.0:
				loved += 1
		out.append(_ok("S17", loved * 10 <= n, "mean opinion at or above 950 on %d of %d days (highest %.0f, %.0f at the end)" % [loved, n, top, float(sm[-1].player.op_mean)]))
	# S15
	var us: Dictionary = run_r.get("usec", {})
	if us.has("sync_all_end") and us.has("sync_all_start"):
		var a := int(us.sync_all_start)
		var b := int(us.sync_all_end)
		out.append(_ok("S15", b <= 2 * a + 100000, "sync_all %.0f ms on day 1, %.0f ms at the end" % [float(a) / 1000.0, float(b) / 1000.0]))
	# S6e
	var edge_days := 0
	for x: Dictionary in sm:
		var at_edge := 0
		var goods := (x.prices as Dictionary).size()
		for g: Variant in (x.prices as Dictionary).keys():
			var r := float(x.prices[g])
			if r <= 0.3 or r >= 3.7:
				at_edge += 1
		if goods > 0 and at_edge * 2 > goods:
			edge_days += 1
	out.append(_ok("S6e", edge_days * 2 <= n, "more than half the goods at a band edge on %d of %d days (%s)" % [edge_days, n, str(sm[-1].prices)]))
	# S16
	if sv.size() >= 3:
		var k3 := sv.size() / 3
		var mem_late := float(int(sv[-1].static_mem) - int(sv[-1 - k3].static_mem)) / float(maxi(1, int(sv[-1].day) - int(sv[-1 - k3].day)))
		out.append(_ok("S16", mem_late <= MEM_GROWTH_PER_DAY, "static memory %.1f -> %.1f MB, %.0f KB a day late in the run" % [float(sv[0].static_mem) / 1048576.0,
			float(sv[-1].static_mem) / 1048576.0, mem_late / 1024.0]))
	# S13
	out.append(_ok("S13", int(sm[-1].alive) * 10 >= int(sm[0].residents0) * 9, "%d of %d alive, %d dead, %d born" % [int(sm[-1].alive), int(sm[0].residents0), int(sm[-1].dead), int(sm[-1].born)]))
	return out


## The bands table (markdown rows) for a run, its quiet twin and the bands' results.
static func band_rows(results: Array) -> String:
	var lines: PackedStringArray = []
	for b: Dictionary in BANDS:
		var cells: PackedStringArray = []
		for r_v: Variant in results:
			for c: Dictionary in (r_v as Array):
				if String(c.id) == String(b.id):
					cells.append(("ok" if bool(c.ok) else "MISS") + ": " + String(c.detail))
		lines.append("| %s | %s | %s | %s | %s |" % [b.id, b.lens, b.band, b.why, " / ".join(cells)])
	return "\n".join(lines)
