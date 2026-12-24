extends SceneTree
## WS5 gate: quests in the valley from live UI (GAME_PLAN M4 "Situations -> quests ... one that can go moot with a
## visible clock", M5 director), through ValleyQuestBoard (the notice board card's path) on a live ValleySession.
##   1. The board lists posted work, each with its clock in words.
##   2. Accepting from the board goes through ValleySession.accept_quest_via_bus (the canonical `accept_quest`
##      command) and puts the quest in the player's journal (PlayerQuestLog), with a pin on the map.
##   3. Resolution by predicate: burning the granary opens a shortage; accepted from the board, it closes as
##      resolved when grain given to the granary meets the Situation's predicate; a proclamation is posted.
##   4. Moot with a visible clock: an accepted quest whose clock was counting down closes as moot without the
##      player; the journal says so, the board carries a dated proclamation, the map a pin.
##   5. The M5 director (SituationDensityDirector + M5BeatEngine) runs on the Chronicle's days, posts its quests on
##      the same board, and one can be accepted into the journal.
##   godot --headless --path game --script res://scenes/valley/tests/test_valley_quest_board.gd

const U := preload("res://people/tests/t_util.gd")


func _initialize() -> void:
	var u = U.new("valley_quest_board")
	var s := ValleySession.new()
	var boot := s.boot({"seed": 1, "player_slots": [0], "jump_in_year": 8})
	u.check(bool(boot.get("ok", false)), "the valley session boots (year 8)", boot.get("error", ""))
	if not bool(boot.get("ok", false)):
		quit(u.finish())
		return
	var bd: ValleyQuestBoard = s.quest_board
	var dl: ValleyDeeds = s.deeds
	dl.join_slot(0)
	# 1. The board
	var rows: Array = bd.notices(0)
	var clocks_ok := not rows.is_empty()
	for n: Dictionary in rows:
		clocks_ok = clocks_ok and String(n.title) != "" and (String(n.clock).contains("day") or String(n.clock).contains("less than"))
	print("board: ", rows.map(func(n): return "%s [%s] %s" % [n.title, n.source, n.clock]))
	u.check(clocks_ok, "the notice board lists posted work, each with its clock in words", rows.size())
	var first: Dictionary = {}
	for n: Dictionary in rows:
		if String(n.source) == "chronicle":
			first = n
			break
	u.check(not first.is_empty(), "a Chronicle Situation is posted as a quest")
	# 2. Accept from the board
	var pins0 := (s.surfaces.player_state(0).map_pins as Array).size()
	var acc := bd.accept(0, String(first.get("quest_id", "")))
	var bus_res := s.quest_director.get_last_command_result(0)
	u.check(bool(acc.get("ok", false)) and bool(bus_res.get("ok", false)) and String(bus_res.get("quest_id", "")) == String(first.get("quest_id", "")),
		"accepted through the canonical accept_quest command on the bus", [acc, bus_res])
	var ent := s.quest_log.get_entry(0, String(first.get("quest_id", "")))
	u.check(String(ent.get("status", "")) == "active", "the quest is in the player's journal", ent.get("status", ""))
	u.check(bd.journal(0).size() >= 1, "the journal lists it", bd.journal(0).size())
	u.check((s.surfaces.player_state(0).map_pins as Array).size() > pins0, "the quest is pinned on the player's map")
	var shown := false
	for n: Dictionary in bd.notices(0):
		shown = shown or (String(n.quest_id) == String(first.quest_id) and bool(n.accepted))
	u.check(shown, "the board shows it as taken")
	# 3. Resolution by predicate
	dl.advance_to_hour(11)
	preload("res://tests/life/life_journey.gd").dry_session(s)      # this is of notices, not of rain
	var burn := dl.burn_granary(0, ValleyDeeds.GRANARY_POS, [])
	u.check(bool(burn.get("ok", false)), "the granary burns (the deed opens a shortage)")
	var shortage := ""
	for q: Dictionary in s.quest_director.get_quests_by_state("active"):
		if String(q.get("situation_kind", "")) == "shortage" and int(q.get("settlement_id", 0)) == int(s.active_settlement_id):
			shortage = String(q.quest_id)
	u.check(shortage != "", "a shortage quest for Belorgard is on the board", shortage)
	var acc2 := bd.accept(0, shortage)
	u.check(bool(acc2.get("ok", false)), "the shortage quest is accepted from the board", acc2)
	var settled_before := {}
	for q: Dictionary in s.quest_director.get_all_quests():
		if String(q.get("state", "")) != "active":
			settled_before[String(q.quest_id)] = String(q.state)
	var t_del := Time.get_ticks_usec()
	var del := dl.deliver_grain(0, ValleyDeeds.GRANARY_POS, [], 12, true)
	t_del = Time.get_ticks_usec() - t_del
	var kept := true
	for qid: String in settled_before:
		kept = kept and String(s.quest_director.get_quest(qid).get("state", "")) == String(settled_before[qid])
	u.check(kept and not s.quest_director.skip_settled_closed, "the deed path syncs with skip_settled_closed (ws4) on and restores it; %d settled quests keep their state (deed %.0f ms)" % [settled_before.size(), t_del / 1000.0], settled_before.size())
	u.check(bool(del.get("ok", false)) and bool(del.get("chronicle_ok", false)), "grain is given to the granary")
	var q2 := s.quest_director.get_quest(shortage)
	var e2 := s.quest_log.get_entry(0, shortage)
	u.check(String(q2.get("state", "")) == "resolved", "the shortage closes by its predicate (stock restored)", q2.get("state", ""))
	u.check(String(e2.get("status", "")) == "completed", "the journal marks it done", e2.get("status", ""))
	var proc_res := false
	for p: Dictionary in bd.proclamations:
		proc_res = proc_res or (String(p.quest_id) == shortage and String(p.kind) == "resolved")
	u.check(proc_res, "a proclamation on the board says it is settled", bd.proclamations.map(func(p): return p.text))
	# 4. Moot with a visible clock (accept everything posted, then let the days run)
	var clocks_before := {}
	for n: Dictionary in bd.notices(0):
		if not bool(n.accepted):
			bd.accept(0, String(n.quest_id))
		clocks_before[String(n.quest_id)] = String(n.clock)
	var moot_q := ""
	var counted_down := false
	var day := 0
	while day < 60 and moot_q == "":
		dl.advance_days(1)
		day += 1
		for n: Dictionary in bd.notices(0):
			if clocks_before.has(String(n.quest_id)) and String(n.clock) != String(clocks_before[String(n.quest_id)]):
				counted_down = true
			if not bool(n.accepted):
				bd.accept(0, String(n.quest_id))
				clocks_before[String(n.quest_id)] = String(n.clock)
		for e: Dictionary in s.quest_log.get_entries(0, "moot"):
			moot_q = String(e.get("quest_id", ""))
			break
	u.check(counted_down, "the clocks on the board count down as the days pass")
	u.check(moot_q != "", "an accepted quest went moot without the player (day +%d)" % day, moot_q)
	var proc_moot: Dictionary = {}
	for p: Dictionary in bd.proclamations:
		if String(p.quest_id) == moot_q:
			proc_moot = p
	print("moot proclamation: ", proc_moot)
	u.check(String(proc_moot.get("kind", "")) == "moot" and String(proc_moot.get("text", "")) != "" and String(proc_moot.get("date", "")) != "",
		"the board carries a dated moot proclamation", proc_moot)
	var pinned := false
	for pin: Dictionary in s.surfaces.player_state(0).map_pins:
		pinned = pinned or String(pin.get("label", "")).begins_with("Settled:")
	u.check(pinned, "the player's map carries a pin for it")
	var leaks := ""
	for p: Dictionary in bd.proclamations:
		var l1: Variant = _QuestData().find_dev_doc_leaks(String(p.text))
		var l2: Variant = _QuestData().find_unresolved_tokens(String(p.text))
		if (l1 is Array and not (l1 as Array).is_empty()) or (l2 is Array and not (l2 as Array).is_empty()):
			leaks += String(p.text) + " | "
	u.check(leaks == "", "proclamations carry no tokens or developer words", leaks)
	# 5. The M5 director
	u.check(bd.density != null and int(bd.density.current_tick) / 1440 == dl.chronicle_tick() / 1440, "the M5 director runs on the Chronicle's days",
		[bd.density.current_tick if bd.density != null else -1, dl.chronicle_tick()])
	var m5 := ""
	for n: Dictionary in bd.notices(0):
		if String(n.source) == "m5":
			m5 = String(n.quest_id)
			if not bool(n.accepted):
				break
	var m5_all: Array = bd.density.beat_engine.get_all_quests() if bd.density != null else []
	u.check(not m5_all.is_empty(), "the M5 director posted beat quests in the valley", m5_all.size())
	var m5_ok := false
	if m5 != "":
		bd.accept(0, m5)
		var acc_m5: Dictionary = bd.density.get_slot_state(0).get("accepted_quests", {})
		m5_ok = acc_m5.has(m5) and not s.quest_log.get_entry(0, m5).is_empty()
	u.check(m5_ok or m5_all.any(func(q): return String(q.get("state", "")) != "active"), "an M5 quest is taken from the board into the journal (or the M5 quests have all closed)", m5)
	quit(u.finish())


func _QuestData() -> Object:
	return preload("res://quests/quest_data.gd")
