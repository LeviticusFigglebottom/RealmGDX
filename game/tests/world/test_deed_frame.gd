extends SceneTree
## A deed's blow does not word the whole realm's quests in its own frame (ValleySession.sync_deed): the place it was done in now,
## the others in the clock's small shares.
##   DF1  the deed is done, and in its frame no other settlement's quests were worded again
##   DF2  the shares run to their end: quests, journal, prices and Chronicle are what they are when all is done at once
##   DF3  a session no clock runs does all at once, as ever
##   DF4  what each costs (reported)
##   DF5  he saves in the very frame of the deed: the journey loaded from that file comes to the same end
##   DF6  he talks, reads the board or asks a price in the frame after: every word of the town is as when all is done at once
##   DF7  and the deed is heard in them: they are not the words of before it
##   DF8  the watch captain, who had nothing to say of it before, speaks of Gorm's death in the very next frame, in the same words
##   godot --headless --path game --script res://tests/world/test_deed_frame.gd [-- plant=all]     (plant=all: DF1 must fail)

const BOOT := {"preset": "old_empire", "seed": 1, "jump_in_year": 100, "player_slots": [0]}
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
	s.set_meta(&"valley_service", weakref(RefCounted.new()))      # (nobody serves here)
	s.ensure_hub_models(0)                                        # the full game has them from its first pages on: the deed is not to pay for them
	s.deeds.ensure()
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


## The deed as play does it: Gorm falls by the player's hand, with all that hangs on it; the others by the Chronicle's own door.
func _do(s: ValleySession, deed: String) -> bool:
	if deed == "kill_bandit_captain":
		return bool(s.deeds.bandit_slain(0, ValleyDeeds.CAPTAIN_KEY, Vector3.ZERO, []).get("chronicle_ok", false))
	return bool(s.deeds._chronicle_deed(0, deed, {}, 0).get("ok", false))


## What the watch captain, who hears it from the player, has to say of it to his face ("" while there is nothing to say).
func _reed(s: ValleySession) -> String:
	var reed := int(s.deeds.store.person_by_key(StringName(ValleyDeeds.WATCH_CAPTAIN_KEY)))
	if reed == 0 or (int(s.deeds.store.persons[reed].flags) & ValleyDeeds.E.P_ALIVE) == 0:
		return "nobody"
	return ValleyDeedConsequences.talk_line(s, 0, true) if ValleyDeedConsequences.knows_newest(s, 0, reed) else ""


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


## `s` written to a file now, loaded into a new session and lived on until nothing is owed: how things stand there.
func _through_a_file(s: ValleySession, file: String) -> Dictionary:
	var saved := s.save_valley(file)
	if not bool(saved.get("ok", false)):
		return {"not saved": str(saved.get("error"))}
	var back := ValleySession.new()
	back.deeds = ValleyDeeds.new(back)
	var clock := LivingClock.new(back)
	var loaded := back.load_valley(file)
	_drain(clock)
	clock.free()
	for f: String in [file, file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	return _state(back) if bool(loaded.get("ok", false)) else {"not loaded": str(loaded.get("error"))}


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
		at_once.deeds.join_slot(0)
		spread.deeds.join_slot(0)
		var mute := _reed(spread)
		var silent := _told(at_once, sid)
		_told(spread, sid)                                    # (both asked alike: who has talked remembers it)
		t = Time.get_ticks_usec()
		var ra := _do(at_once, deed)
		var ms_a := (Time.get_ticks_usec() - t) / 1000.0
		var all_at_once := _worded(was_a, _others(at_once, sid))
		var was := _others(spread, sid)
		t = Time.get_ticks_usec()
		var rs := _do(spread, deed)
		var ms_s := (Time.get_ticks_usec() - t) / 1000.0
		var worded := _worded(was, _others(spread, sid))
		_ok("DF1", ra and rs and was.size() > 20 and worded == 0, "%s: %d of the %d quests of other places were worded in the deed's own frame" % [deed, worded, was.size()])
		# DF5: saved now, with the other places' shares still to come
		var file := OS.get_user_data_dir().path_join("deed_frame_%s.sav" % deed)
		var kept := _through_a_file(spread, file)
		var kept_a := _through_a_file(at_once, file)
		var gone := _apart(kept_a, kept)
		_ok("DF5", kept.size() > 20 and gone.is_empty(), "%s: saved in the deed's frame and loaded, %d things are as when all was done before the save (%d apart %s)" % [deed, kept.size(), gone.size(), str(gone.slice(0, 2))])
		# DF6: what he would hear now
		var says_a := _told(at_once, sid)
		var says_b := _told(spread, sid)
		var off := _apart(says_a, says_b)
		_ok("DF6", says_a.size() > 40 and off.is_empty(), "%s: %d things the town says are the same (%d apart %s)" % [deed, says_a.size(), off.size(), str(off.slice(0, 2))])
		_ok("DF7", spread.deeds.store.persons.size() > 0 and not _apart(silent, says_b).is_empty(), "%s: the deed is heard: %d of the town's things are other than before it (%d people asked)" % [deed, _apart(silent, says_b).size(), mini(80, spread.deeds.store.persons.size())])
		if deed == "kill_bandit_captain":
			var reed_a := _reed(at_once)
			var reed_b := _reed(spread)
			_ok("DF8", mute == "" and reed_b.length() > 20 and reed_a == reed_b, "Torwald Reed, told by the player, speaks of it in the next frame as when all is done at once: '%s' (before: '%s'; at once: '%s')" % [reed_b, mute, reed_a])
		var ran := _drain(clock)
		var frames: int = ran[0]
		var most: float = ran[1]
		var a := _state(at_once)
		var b := _state(spread)
		var apart := _apart(a, b)
		_ok("DF2", a.size() == b.size() and apart.is_empty() and (frames > 1 or ValleySession.planted_deed_syncs_all), "%s: %d things are as when all is done at once, %d frames later (%d apart %s)" % [deed, a.size(), frames, apart.size(), str(apart.slice(0, 2))])
		_ok("DF3", all_at_once > 0, "%s: with no clock %d quests of other places are worded at once" % [deed, all_at_once])
		print("     DF4 %s: at once %.1f ms, in the deed's frame now %.1f ms, the largest share after it %.1f ms" % [deed, ms_a, ms_s, most])
		if deed == DEEDS[0]:
			var parts := {"state_hash": func() -> void: spread.chronicle.call(&"state_hash"), "price_board": func() -> void: spread.price_board(sid),
				"map": func() -> void: spread.valley_map.sync_from_chronicle(spread.chronicle, spread.structure_states), "map_hash": func() -> void: spread.valley_map.map_state_hash(),
				"sync_place": func() -> void: spread.sync_place(), "sync_all": func() -> void: spread.sync_all(), "snapshot": func() -> void: ValleyDeedConsequences.snapshot(spread, sid),
				"events": func() -> void: spread.chronicle.call(&"events_since", 0, 0.0, false), "take_in": func() -> void: spread.deeds.take_in_deed()}
			for k: String in parts:
				t = Time.get_ticks_usec()
				(parts[k] as Callable).call()
				print("     DF4 one %s: %.1f ms" % [k, (Time.get_ticks_usec() - t) / 1000.0])
		clock.free()
	print("DEED FRAME %s" % ("OK" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
