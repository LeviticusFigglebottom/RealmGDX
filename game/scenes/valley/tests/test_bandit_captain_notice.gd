extends SceneTree
## The bandit captain's death reaches the player (INBOX_C 2026-12-17 22:51): ValleySession.perform_deed maps
## `kill_bandit_captain` to the notice-feed event `event.BanditCaptainSlain` (data/surfacing/channels.json, urgency
## next_visit, listed under notice_only_events: no Chronicle EventKind, no digest change).
##   BC-01  the deed is accepted (year 8, the organic threat, two player slots)
##   BC-02  no toast: the kill is not `now` news for the actor
##   BC-03  the acting slot gets exactly one BanditCaptainSlain notice, queued for its next visit to that settlement
##   BC-04  that notice is the settlement's board paper too (notice_board channel)
##   BC-05  the visit consumes it: a second arrival there brings no second notice
##   BC-06  the other slot gets none (no queue item, no board paper, no toast, nothing in its saved feed)
##   BC-07  the Chronicle holds no event of that name (a surfacing entry only)
##   BC-08  a chief killed in an open fight brings no notice of a crime, a murder does
## godot --headless --path game --script res://scenes/valley/tests/test_bandit_captain_notice.gd

const NAME := "BanditCaptainSlain"

var fails := 0
var passes := 0


func _ok(c: bool, id: String, what: String) -> void:
	print("[%s] [%s] %s" % ["PASS" if c else "FAIL", id, what])
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


static func _named(items: Array) -> Array:
	var out: Array = []
	for it: Variant in items:
		if it is Dictionary and String((it as Dictionary).get("entry_key", "")).contains(NAME):
			out.append(it)
	return out


func _run() -> void:
	var s := ValleySession.new()
	var boot := s.boot({preset = "old_empire", seed = 1, jump_in_year = 8, auto_target = "threat", player_slots = [0, 1]})
	if not bool(boot.get("ok", false)) or s.notice_feed == null or not s.notice_feed.has_slot(1):
		_ok(false, "BC-00", "the session boots with slots 0 and 1: %s" % str(boot.get("error", "")))
		_finish()
		return
	var nf: NoticeFeed = s.notice_feed
	var sid := int(s.active_settlement_id)
	_ok(not nf.entry_for_event(NAME).is_empty() and String(nf.entry_for_event(NAME).get("urgency", "")) == "next_visit",
		"BC-00", "channels.json maps event.%s, urgency next_visit" % NAME)
	var toasts0_before := _named(nf.get_toasts(0)).size()

	var res := s.perform_deed(0, "kill_bandit_captain", {advance_days = 3})
	_ok(bool(res.get("ok", false)), "BC-01", "kill_bandit_captain accepted at %s (%s)" % [s.settlement_name(sid), str(res.get("error", ""))])

	_ok(_named(nf.get_toasts(0)).size() == toasts0_before and _named(nf.get_pending_toasts(0)).is_empty(), "BC-02",
		"no toast for the kill (toasts named %s: %d)" % [NAME, _named(nf.get_toasts(0)).size()])

	var board0 := _named(nf.get_notice_board(0, sid))
	var digest0 := _named(nf.pop_arrival_digest(0, sid, 99))
	var it0: Dictionary = digest0[0] if digest0.size() == 1 else {}
	_ok(digest0.size() == 1 and String(it0.get("urgency", "")) == "next_visit" and bool(it0.get("player_caused", false))
		and int(it0.get("settlement_id", 0)) == sid and String(it0.get("text", "")) != "",
		"BC-03", "acting slot: %d notice on arrival at %s: \"%s\"" % [digest0.size(), s.settlement_name(sid), String(it0.get("text", ""))])
	_ok(board0.size() == 1, "BC-04", "acting slot: %d paper on %s's board" % [board0.size(), s.settlement_name(sid)])
	var again := _named(nf.pop_arrival_digest(0, sid, 99))
	_ok(again.is_empty(), "BC-05", "the next arrival brings %d more" % again.size())

	var digest1 := _named(nf.pop_arrival_digest(1, sid, 99))
	var board1 := _named(nf.get_notice_board(1, sid))
	var toasts1 := _named(nf.get_toasts(1)) + _named(nf.get_pending_toasts(1))
	var saved1 := JSON.stringify(nf.to_dict(1))
	_ok(digest1.is_empty() and board1.is_empty() and toasts1.is_empty() and not saved1.contains(NAME), "BC-06",
		"other slot: digest %d, board %d, toasts %d, in its saved feed %s" % [digest1.size(), board1.size(), toasts1.size(), str(saved1.contains(NAME))])

	var in_chron := false
	for e: Variant in res.get("worldline_events", []):
		if JSON.stringify(e).contains(NAME):
			in_chron = true
	_ok(not in_chron, "BC-07", "no Chronicle event named %s among the deed's %d worldline events" % [NAME, (res.get("worldline_events", []) as Array).size()])

	# An open fight with an outlaw is no murder: nothing says "Blood on your hands. You were seen." Who kills for a story's sake is told.
	var fair := _crimes(nf, 0)
	s.quest_director.deed_kill_bandit_captain(s.chronicle, 1, sid, 0, s.quest_log)
	var murder := _crimes(nf, 1)
	_ok(fair == 0 and murder == 1, "BC-08", "told of blood on his hands: after the fight %d, after a murder %d" % [fair, murder])
	QuestDirector.planted_all_murder = true
	s.quest_director.deed_kill_bandit_captain(s.chronicle, 0, sid, 0, s.quest_log, true)
	QuestDirector.planted_all_murder = false
	_ok(_crimes(nf, 0) == 1, "BC-08", "planted, the fight is told as a murder (%d)" % _crimes(nf, 0))
	_finish()


func _crimes(nf: NoticeFeed, slot: int) -> int:
	return (nf.get_toasts(slot) + nf.get_pending_toasts(slot)).filter(func(t: Variant) -> bool: return t is Dictionary and String((t as Dictionary).get("entry_key", "")) == "deed.Kill").size()


func _finish() -> void:
	print("BANDIT CAPTAIN NOTICE: %s (%d passed, %d failed)" % ["PASS" if fails == 0 else "FAILED", passes, fails])
	quit(0 if fails == 0 else 1)
