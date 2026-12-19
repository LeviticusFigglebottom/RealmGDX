extends SceneTree
## Cloud M polish: the P5 day (the faction-rank ledger's daily re-read, ValleyRankVerbs, and the estates' day,
## ValleyManor) is time-sliced across frames (ValleySession.pump_p5_day) with the one-shot result.
## Two twin sessions (same seed, same acts: an estate with a steward and a watchman, an Elder's motion):
##   A runs each day one-shot in one frame (as before: ValleySession._on_p5_day with no clock in the tree);
##   B runs it from a clock in the scene tree: the day is queued and pumped on process_frame, 4 ms of work a frame.
##   D1 both boot; D2 B's day takes more than one frame and its frames stay under 8 ms (the per-job aim);
##   D3 after 8 days (a week's reckoning, a new ruler) the ledger (factions, councils, motions, slots), the realm
##      changes, the manor (state hash, meta) and the notice feeds of both slots are the same in A and B;
##   D4 a save while a day is in its slices finishes it first (the saved state is the whole day);
##   D5 the sliced path keeps the one-shot API: on_day still returns its result at once.
## Prints MEASURE lines: the one-shot frame (before) and the sliced max frame (after), in ms.
##   godot --headless --path game --script res://tests/world/test_m_p5_day_slices.gd

const U := preload("res://people/tests/t_util.gd")
const SEED := 42
const DAYS := 8


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _boot() -> ValleySession:
	var s := ValleySession.new()
	var r := s.boot({"preset": "old_empire", "seed": SEED, "jump_in_year": 2, "player_slots": [0, 1], "threads": 2})
	if not bool(r.get("ok", false)):
		return null
	for sl: int in [0, 1]:
		s.purse.reconcile(sl)
		s.surfaces.credit_coin(sl, 3000)
		s.purse.reconcile(sl)
	var rv := ValleyRankVerbs.of(s)
	var fid := rv.home_faction(0)
	var fl := s.progression.faction_ledger
	var rep: Dictionary = (fl._slots[0]["factions"] as Dictionary)[fid]
	rep["standing"] = 700
	rep["trust"] = 420
	rep["positive_deeds"] = 7
	fl.promote_rank(0, fid, true, 0)
	fl.propose_motion(0, fid, "fund_watch")
	var m := ValleyManor.of(s)
	m.acquire(0, "rustic_cottage")
	m.hire(0, "steward")
	m.hire(0, "watchman")
	m.acquire(1, "rustic_cottage")
	return s


func _state(s: ValleySession) -> Dictionary:
	var fl := s.progression.faction_ledger
	var m := ValleyManor.of(s)
	return {
		"ledger": var_to_str({"factions": fl.factions, "settlements": fl.settlements, "slots": fl._slots}).sha256_text(),
		"changes": ValleyRankVerbs.of(s).last_changes.duplicate(true),
		"manor": m.state_hash(),
		"meta": var_to_str(m.meta).sha256_text(),
		"notices0": JSON.stringify(s.notice_feed.to_dict(0)).sha256_text(),
		"notices1": JSON.stringify(s.notice_feed.to_dict(1)).sha256_text(),
	}


func _run() -> void:
	var u = U.new("m_p5_day_slices")
	var a := _boot()
	var b := _boot()
	u.check(a != null and b != null, "D1 twin sessions boot (estates, staff, an Elder's motion)")
	if a == null or b == null:
		quit(u.finish())
		return
	var fid := ValleyRankVerbs.of(a).home_faction(0)
	# B's clock: a node in the tree with LivingClock's day_rolled signal.
	var clock := Node.new()
	clock.add_user_signal("day_rolled", [{"name": "day_start_tick", "type": TYPE_INT}, {"name": "days_crossed", "type": TYPE_INT}])
	root.add_child(clock)
	b.bind_p5_clock(clock)

	var before_max := 0
	var frames_max := 0
	for day in DAYS:
		if day == 3:
			for s: ValleySession in [a, b]:
				(s.progression.faction_ledger.factions[fid] as Dictionary)["chronicle_leader_id"] = 77   # a new ruler tomorrow
		a.chronicle.call(&"advance_days", 1)
		b.chronicle.call(&"advance_days", 1)
		# A: one frame, as before.
		var t0 := Time.get_ticks_usec()
		a._on_p5_day(0, 1)
		before_max = maxi(before_max, Time.get_ticks_usec() - t0)
		# B: queued, pumped by the frames.
		var f0 := b.p5_frames
		clock.emit_signal("day_rolled", 0, 1)
		var guard := 0
		while b.p5_day_pending() and guard < 400:
			await process_frame
			guard += 1
		frames_max = maxi(frames_max, b.p5_frames - f0)
	var rv_a := ValleyRankVerbs.of(a)
	var mn_a := ValleyManor.of(a)
	print("MEASURE before (one frame): max %.2f ms (rank refresh max %.2f ms, estate day max %.2f ms)" % [before_max / 1000.0,
		rv_a.max_refresh_usec / 1000.0, mn_a.max_day_usec / 1000.0])
	print("MEASURE after (sliced): max %.2f ms in one frame, last frame %.2f ms, up to %d frames a day" % [b.p5_frame_max_usec / 1000.0,
		b.p5_frame_last_usec / 1000.0, frames_max])
	u.check(frames_max > 1 and b.p5_frame_max_usec < 8000, "D2 the sliced day spans frames, each under 8 ms",
		"%d frames, max %d usec (one-shot %d usec)" % [frames_max, b.p5_frame_max_usec, before_max])
	var sa := _state(a)
	var sb := _state(b)
	var diff: Array = []
	for k: String in sa:
		if str(sa[k]) != str(sb[k]):
			diff.append(k)
	u.check(diff.is_empty() and String(sa["ledger"]) != "" and String(sa["meta"]) != "",
		"D3 sliced == one-shot: ledger, realm changes, manor, notices", diff if not diff.is_empty() else sa)
	var weeks := int((mn_a.meta.values()[0] as Dictionary).get("weeks", 0)) if not mn_a.meta.is_empty() else 0
	u.check(weeks >= 1 and rv_a.refresh_count == DAYS and ValleyRankVerbs.of(b).refresh_count == DAYS, "D3b the days ran: a week's reckoning, %d refreshes each" % DAYS,
		[weeks, rv_a.refresh_count, ValleyRankVerbs.of(b).refresh_count])

	# D6: the council order (native sorts per role) is the comparator order the ledger used before.
	var by_liege: Dictionary = {}
	for n_v: Variant in a.chronicle.call(&"get_notables", FactionLedger.COUNCIL_NOTABLE_SCAN):
		var lg := int((n_v as Dictionary).get("liege", 0))
		if lg != 0 and String((n_v as Dictionary).get("role", "")) != "child":
			if not by_liege.has(lg):
				by_liege[lg] = []
			(by_liege[lg] as Array).append(n_v)
	var same := not by_liege.is_empty()
	for lg_k: Variant in by_liege:
		var old_order: Array = (by_liege[lg_k] as Array).duplicate()
		old_order.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			var px := FactionLedger._council_role_priority(String(x.get("role", "")))
			var py := FactionLedger._council_role_priority(String(y.get("role", "")))
			if px != py:
				return px < py
			return int(x.get("id", 0)) < int(y.get("id", 0)))
		if FactionLedger._council_order(by_liege[lg_k]) != old_order:
			same = false
	u.check(same, "D6 the council order is the comparator's order (every realm's sworn notables)", by_liege.size())

	# D4: a save mid-slice finishes the day first.
	a.chronicle.call(&"advance_days", 1)
	b.chronicle.call(&"advance_days", 1)
	a._on_p5_day(0, 1)
	clock.emit_signal("day_rolled", 0, 1)
	var pending := b.p5_day_pending()
	var tmp := OS.get_user_data_dir().path_join("m_p5_day_slices")
	DirAccess.make_dir_recursive_absolute(tmp)
	var sv := b.save_valley(tmp.path_join("b.rlmsav"))
	u.check(pending and bool(sv.get("ok", false)) and not b.p5_day_pending() and _state(b)["manor"] == _state(a)["manor"]
		and _state(b)["ledger"] == _state(a)["ledger"], "D4 a save during the slices finishes the day first", [pending, sv.get("error", "")])

	# D5: the one-shot API is unchanged.
	b.chronicle.call(&"advance_days", 1)
	var r := ValleyRankVerbs.of(b).on_day(0, 1)
	var md := ValleyManor.of(b).on_day(0, 1)
	u.check(bool(r.get("ok", false)) and r.has("changes") and bool(md.get("ok", false)) and int(md.get("estates", 0)) == 2,
		"D5 on_day still returns its result at once (rank and manor)", [r.get("usec", 0), md.get("estates", 0)])
	root.remove_child(clock)
	clock.free()
	a.release()
	b.release()
	quit(u.finish())
