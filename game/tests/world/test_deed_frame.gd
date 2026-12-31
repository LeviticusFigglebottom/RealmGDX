extends SceneTree
## A deed's blow does not word the whole realm's quests in its own frame (ValleySession.sync_deed): the place it was done in now,
## the others in the clock's small shares.
##   DF1  the deed is done, and in its frame no other settlement's quests were worded again
##   DF2  the shares run to their end: quests, journal, prices and Chronicle are what they are when all is done at once
##   DF3  a session no clock runs does all at once, as ever
##   DF4  what each costs (reported)
##   DF5  he saves in the very frame of the deed: the journey loaded from that file comes to the same end
##   DF6  he talks, reads the board or asks a price in the frame after: every word of the town is as when all is done at once
##   godot --headless --path game --script res://tests/world/test_deed_frame.gd [-- plant=all]     (plant=all: DF1 must fail)

const BOOT := {"preset": "old_empire", "seed": 1, "jump_in_year": 2, "player_slots": [0]}
const VOLATILE := ["synced_tick", "last_sync_tick", "materialized_tick"]
const DEEDS := ["kill_bandit_captain", "clear_lair", "deliver_grain", "burn_granary"]

var fails := 0


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _boot(days: int) -> ValleySession:
	var s := ValleySession.new()
	if not bool(s.boot(BOOT).get("ok", false)):
		return null
	for q: Dictionary in s.quest_director.get_quests_by_state("active"):
		s.quest_log.accept_quest(0, q, int(s.chronicle.call(&"get_tick")))
	s.chronicle.call(&"run_to_tick", int(s.chronicle.call(&"get_tick")) + days * 1440)
	s.sync_all()
	s.chronicle.call(&"run_to_tick", int(s.chronicle.call(&"get_tick")) + 120)
	return s


static func _plain(d: Dictionary) -> Dictionary:
	var c := d.duplicate(true)
	for k: String in VOLATILE:
		c.erase(k)
		if c.get("quest") is Dictionary:
			(c["quest"] as Dictionary).erase(k)
	return c


func _state(s: ValleySession) -> Dictionary:
	var out := {"chronicle": s.chronicle.call(&"state_hash"), "prices": str(s.surfaces.market.price_mult_bp), "map": s.valley_map.map_state_hash()}
	for q: Dictionary in s.quest_director.get_all_quests():
		out["quest " + String(q["quest_id"])] = str(_plain(q))
	for e: Dictionary in s.quest_log.get_entries(0):
		out["journal " + String(e.get("quest_id", ""))] = str(_plain(e))
	return out


## The quests of other places than `sid`: id -> the very dictionary (a sync puts a new one in its place).
func _others(s: ValleySession, sid: int) -> Dictionary:
	var out := {}
	var all: Dictionary = s.quest_director.get(&"_quests")
	for id: String in all:
		if int((all[id] as Dictionary).get("settlement_id", 0)) != sid:
			out[id] = all[id]
	return out


func _worded(was: Dictionary, now: Dictionary) -> int:
	var n := 0
	for id: String in now:
		n += 0 if was.has(id) and is_same(was[id], now[id]) else 1
	return n


## Everything the town says of itself: the talk of its people (who asks for something among them), its board, prices, troubles.
func _told(s: ValleySession, sid: int) -> Dictionary:
	var out := {"talk": str(s.build_dialogue_snapshot(0, sid)), "prices": str(s.deeds.dialogue_prices()), "why": str(s.deeds.dialogue_reasons(0)),
		"shortage": str(ValleyDeedConsequences.snapshot(s, sid))}
	for q: Dictionary in s.quest_director.get_all_quests():
		if int(q.get("settlement_id", 0)) == sid:
			out["quest " + String(q["quest_id"])] = str(_plain(q))
	var ids: Array = s.deeds.store.persons.keys()
	ids.sort()
	for id: int in ids.slice(0, 80):
		for purpose: String in ["talk", "notice"]:
			out["%s %d" % [purpose, id]] = str(s.deeds.town_line(0, id, purpose))
	return out


static func _apart(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for k: Variant in a:
		if a[k] != b.get(k):
			out.append("%s: %s / %s" % [k, String(a[k]).left(160), String(b.get(k, "missing")).left(160)])
	for k: Variant in b:
		if not a.has(k):
			out.append("%s extra" % k)
	return out


func _drain(clock: LivingClock) -> Array:
	var frames := 0
	var most := 0.0
	while not clock.pending_jobs().is_empty() and frames < 5000:
		var t := Time.get_ticks_usec()
		clock.call(&"_run_job", (clock.get(&"_jobs") as Array).pop_front())
		most = maxf(most, (Time.get_ticks_usec() - t) / 1000.0)
		frames += 1
	return [frames, most]


func _run() -> void:
	ValleySession.planted_deed_syncs_all = "plant=all" in OS.get_cmdline_user_args()
	for deed: String in DEEDS:
		var at_once := _boot(30)
		var spread := _boot(30)
		if at_once == null or spread == null:
			_ok("DF0", false, "the Chronicle boots")
			break
		var clock := LivingClock.new(spread)
		var sid := spread.active_settlement_id
		var t := Time.get_ticks_usec()
		var was_a := _others(at_once, sid)
		t = Time.get_ticks_usec()
		var ra: Dictionary = at_once.deeds._chronicle_deed(0, deed, {}, 0)
		var ms_a := (Time.get_ticks_usec() - t) / 1000.0
		var all_at_once := _worded(was_a, _others(at_once, sid))
		var was := _others(spread, sid)
		t = Time.get_ticks_usec()
		var rs: Dictionary = spread.deeds._chronicle_deed(0, deed, {}, 0)
		var ms_s := (Time.get_ticks_usec() - t) / 1000.0
		var worded := _worded(was, _others(spread, sid))
		_ok("DF1", bool(ra.get("ok")) and bool(rs.get("ok")) and was.size() > 20 and worded == 0, "%s: %d of the %d quests of other places were worded in the deed's own frame" % [deed, worded, was.size()])
		# DF5: saved now, with the other places' shares still to come
		var file := OS.get_user_data_dir().path_join("deed_frame_%s.sav" % deed)
		var saved := spread.save_valley(file)
		# DF6: what he would hear now
		var says_a := _told(at_once, sid)
		var says_b := _told(spread, sid)
		var off := _apart(says_a, says_b)
		_ok("DF6", says_a.size() > 40 and off.is_empty(), "%s: %d things the town says are the same (%d apart %s)" % [deed, says_a.size(), off.size(), str(off.slice(0, 2))])
		var ran := _drain(clock)
		var frames: int = ran[0]
		var most: float = ran[1]
		var a := _state(at_once)
		var b := _state(spread)
		var apart := _apart(a, b)
		var back := ValleySession.new()
		var clock2 := LivingClock.new(back)
		var loaded := back.load_valley(file) if bool(saved.get("ok")) else {}
		_drain(clock2)
		var gone := _apart(a, _state(back)) if bool(loaded.get("ok", false)) else ["not saved or not loaded: %s %s" % [saved.get("error"), loaded.get("error")]]
		_ok("DF5", gone.is_empty(), "%s: saved in the deed's frame and loaded: the same end (%d apart %s)" % [deed, gone.size(), str(gone.slice(0, 2))])
		clock2.free()
		for f: String in [file, file + ".bak"]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(f)
		_ok("DF2", a.size() == b.size() and apart.is_empty() and (frames > 5 or ValleySession.planted_deed_syncs_all), "%s: %d things are as when all is done at once, %d frames later (%d apart %s)" % [deed, a.size(), frames, apart.size(), str(apart.slice(0, 2))])
		_ok("DF3", all_at_once > 20, "%s: with no clock %d quests of other places are worded at once" % [deed, all_at_once])
		print("     DF4 %s: at once %.1f ms, in the deed's frame now %.1f ms, the largest share after it %.1f ms" % [deed, ms_a, ms_s, most])
		clock.free()
	print("DEED FRAME %s" % ("OK" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
