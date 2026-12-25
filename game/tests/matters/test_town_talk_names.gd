extends SceneTree
## Cloud MQ (SPEC_LEDGER G027, G049; QA AUDIT_4 "Drawn in"): what the town's people say when asked.
##   TN1  the Chronicle's line becomes a sentence: no tag, no bookkeeping; planted: a raw line keeps its tag
##   TN2  a hundred days of news: whoever tells of an event tells what it was, with a name in it; never "something bad"
##        planted: without the words the old shrug is back
##   TN3  the wagons that never came have a cause
##   TN4  "Tell me about someone": the rivals' feud, a strong friendship; today's quarrel when there is one; an outlaw or a lover is not told
##   godot --headless --path game --script res://tests/matters/test_town_talk_names.gd

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(900)])


func _asked(s: ValleySession, topic: String, keys: Array) -> Array:
	var out: Array = []
	var svc: Object = s.deeds.dialogue
	var pid := s.deeds.join_slot(0)
	for k: String in keys:
		var npc := s.deeds.person_by_key(k)
		if npc == 0:
			continue
		svc.call(&"choose", pid, npc, "open")
		for _i in 3:
			for l: Dictionary in (svc.call(&"choose", pid, npc, topic) as Dictionary).get("lines", []):
				if String(l.get("kind", "")) in ["rumour", "topic"]:
					out.append(String(l["text"]))
	return out


func _initialize() -> void:
	var w := PeopleTies.news_words("WAR       the Kingdom of Belarmere declares war on the Kingdom of Ithendor")
	var th := PeopleTies.news_words("THREAT    raiders strike Pelliamund (strike 1)")
	var de := PeopleTies.news_words("DEATH     Fulk of Ulubrook (scholar) dies aged 35 at Torunmere")
	_ok("TN1", w == "the Kingdom of Belarmere declares war on the Kingdom of Ithendor" and th == "raiders strike Pelliamund" and de == "Fulk of Ulubrook dies aged 35 at Torunmere" and PeopleTies.news_words("SITUATION feud opens in Yrilgard") == "",
		"the Chronicle's line as somebody would say it", [w, th, de])

	var s := ValleySession.new()
	s.boot({"seed": 11, "preset": "shattered_provinces", "player_slots": [0], "opening_start": true, "config_overrides": {"politics.model": "living", "economy.model": "living"}})
	s.deeds.ensure()
	var keys := ["marta_quillfeather", "orin_forge", "vela_loom", "dain_copper", "tessa_road", "wendel_marsh", "harl_tenpenny", "odile_vane", "torwald_reed", "garren_pike", "rowan_ash", "edyth_barrow"]
	var told := 0
	var shrugs: Array = []
	var good: Array = []
	for d in 100:
		var t := int(s.chronicle.call(&"get_tick"))
		s.chronicle.call(&"run_to_tick", t + 1440)
		s.deeds.take_town_news(t, t + 1440)
		if d % 20 == 19:
			for l: String in _asked(s, "topic:rumours", keys):
				told += 1
				if l.contains("omething bad") or l.contains("omething happened at"):
					shrugs.append(l)
	var words := 0
	for id: Variant in s.deeds.store.names:
		var n := String((s.deeds.store.names[id] as Dictionary).get("news", ""))
		if n != "":
			words += 1
			good.append(n)
	var kept: Dictionary = {}
	var ev_id := 0
	for id: Variant in s.deeds.store.names:
		if (s.deeds.store.names[id] as Dictionary).has("news"):
			ev_id = int(id)
	if ev_id == 0:
		_ok("TN2", false, "no news reached the town in a hundred days", told)
		quit(1)
		return
	var row := {"event": ev_id, "hops": 1, "confidence": 200, "source": 0}
	var with: Dictionary = DialogueContext.fact(s.deeds.store, s.deeds.person_by_key("orin_forge"), row, 0)
	kept = s.deeds.store.names[ev_id]
	s.deeds.store.names.erase(ev_id)
	var without: Dictionary = DialogueContext.fact(s.deeds.store, s.deeds.person_by_key("orin_forge"), row, 0)
	s.deeds.store.names[ev_id] = kept
	_ok("TN2", told >= 20 and shrugs.is_empty() and words >= 1 and String(with["kind"]) == "event.News" and String(without["kind"]) != "event.News", "what happened is said as it happened", [told, shrugs, words, good.slice(0, 6), without["kind"]])

	var raid := ""
	for k: String in ["torwald_reed", "marta_quillfeather", "harl_tenpenny"]:
		var npc := s.deeds.person_by_key(k)
		for r: Dictionary in s.deeds.store.info_of(npc):
			var f: Dictionary = DialogueContext.fact(s.deeds.store, npc, r, 0)
			if String(f.get("kind", "")) == "situation.caravan_missing":
				var c: Dictionary = DialogueContext.build(s.deeds.store, npc, s.deeds.join_slot(0), s.deeds.dialogue.memory(s.deeds.join_slot(0)), {})
				c.fact = f
				for k2 in 12:
					raid += " | " + String(s.deeds.dialogue.grammar.realise("rumour.body", c, 77 * k2 + 5, {"quirk_tics": false}))
	_ok("TN3", raid.contains("the crag had them") and not raid.contains("omething bad"), "the wagons that never came: who had them", raid.left(300))

	var st: Object = s.deeds.store
	var id := func(k: String) -> int: return s.deeds.person_by_key(k)
	var rowan: int = id.call("rowan_ash")
	var rivals: Array = range(6).map(func(k: int) -> String: return PeopleTies.line(st, rowan, id.call("maelis_coin"), k))
	var friend := PeopleTies.line(st, rowan, id.call("harl_tenpenny"), 0)
	var watch: Array = range(6).map(func(k: int) -> String: return PeopleTies.line(st, rowan, id.call("torwald_reed"), k))
	st.set_meta(&"at_odds", {"maelis_coin": {"other": "Torwald", "title": "the watch's pay"}})
	var now := PeopleTies.line(st, rowan, id.call("maelis_coin"), 0)
	st.remove_meta(&"at_odds")
	_ok("TN4", rivals.all(func(l: String) -> bool: return l.contains("Dain")) and friend.contains("Odile") and watch.all(func(l: String) -> bool: return l.contains("Garren")) and now.contains("the watch's pay") and now.contains("Torwald"),
		"asked about somebody they name whom he is close to or cannot stand, and today's quarrel", [rivals[0], friend, watch[0], now])
	s.release()
	print("TOWN TALK NAMES: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _checks, _failed])
	quit(1 if _failed > 0 else 0)
