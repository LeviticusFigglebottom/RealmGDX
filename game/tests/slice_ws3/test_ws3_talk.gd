extends SceneTree
## WS3 gates (headless, no rendering): talk in the valley and the hamlet on the real conversation path
## (ValleyTalk / HamletTalk -> DialogueService on the scene's PersonStore -> the S09 DialoguePanel), on a live
## ValleySession booted with the sellsword background (WS2's tie: twelve crowns owed to Marta Quillfeather).
##   T1  two residents' first lines differ by quirk (M2 "tell apart in 30 s"): each first-meeting tic is from the
##       speaker's own quirk's lines, and the two differ
##   T2  talk to Marta (the WS2 tie partner): the tie line comes first
##   T3  a quest giver's request hook names the work; "I'll take it on" accepts it through
##       session.quest_board.accept_from_hook into the journal
##   T4  a deed done yesterday (the granary burned) is brought up second-hand by a townsperson, naming who told them
##   T5  the hamlet's own people: real names (no "House 3 Head"), tics by quirk, a conversation opens
##   T6  barks use real names: every resident's bark speaker passes the bark gate's name rule and is the same person
##       the talk panel names
##   T7  0 orphan nodes after the panel was opened and closed and the controller freed
##   godot --headless --path game --script res://tests/slice_ws3/test_ws3_talk.gd

const U := preload("res://people/tests/t_util.gd")


## The parts of a LivingValley that ValleyTalk and ValleyOpening read (no world, no HUD).
class FakeValley extends Node:
	var session: ValleySession = null
	var local_slot := 0
	var input_binder: InputBinder = null
	var hud_orchestrator: Node = null
	var hud: Node = null
	var ai_director: Node = null
	var player_actor: Node3D = null
	var toasts: Array = []

	func sync_modal_input_state(_recapture := true) -> void:
		pass


## The parts of a HamletDemo that HamletTalk reads.
class FakeHamlet extends Node:
	var residents_info: Dictionary = {}
	var site_data: Dictionary = {}
	var hamlet_seed := 3
	var settlement_name := "Halilbrook"
	var active_culture_id := "hearthfolk"
	var local_slot := 0
	var input_binder: InputBinder = null
	var world_hud: Node = null
	var npc_actors: Array = []
	var player_actor: Node3D = null
	var player_ctrl: Node = null


func _initialize() -> void:
	call_deferred(&"_run")


static func _norm(t: String) -> String:
	var out := ""
	for ch in t.to_lower():
		if ch >= "a" and ch <= "z" or ch == " ":
			out += ch
	return out.strip_edges()


## The quirk symbol (quirk.whistle, quirk.count, ...) whose plain lines contain `text`, "" when none does.
static func _tic_symbol(grammar: Object, text: String) -> String:
	var n := _norm(text)
	var syms: Dictionary = grammar.get(&"symbols")
	for s: String in syms:
		if not s.begins_with("quirk.") or s == "quirk.tic":
			continue
		for f: Dictionary in syms[s]:
			var ft := String(f.t)
			if ft.contains("#") or ft.contains("{"):
				continue
			if _norm(ft) == n:
				return s
	return ""


static func _lines_of(resp: Dictionary, kind: String) -> Array:
	return (resp.get("lines", []) as Array).filter(func(l): return String(l.get("kind", "")) == kind)


func _run() -> void:
	var u = U.new("ws3_talk")
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var s := ValleySession.new()
	var boot := s.boot({"seed": 1, "player_slots": [0], "jump_in_year": 8,
		"background": {"id": "sellsword", "character_name": "Aaron Wayfarer"}})
	u.check(bool(boot.get("ok", false)), "the valley session boots (year 8, sellsword background)", boot.get("error", ""))
	var host := FakeValley.new()
	host.name = "FakeValley"
	host.session = s
	root.add_child(host)
	await process_frame
	var talk := ValleyTalk.of(host)
	var dl: ValleyDeeds = s.deeds
	var st: Object = dl.ensure()
	var grammar: Object = dl.dialogue.grammar

	# ---- T1: two residents told apart by quirk in their first lines.
	var firsts := {}
	TalkMenu.planted = "all"                         # all that they have to say: the page itself is a greeting and one thing more (test_talk_menu)
	for key: String in ["orin_forge", "wendel_marsh", "odile_vane", "harl_tenpenny"]:
		var r := talk.talk_to(dl.person_by_key(key))
		var tics := _lines_of(r, "tic")
		var tic := String(tics[0].text) if not tics.is_empty() else ""
		var quirks: Array = st.call(&"quirk_tokens", dl.person_by_key(key))
		firsts[key] = {"lines": (r.get("lines", []) as Array).map(func(l): return String(l.text)), "tic": tic,
			"symbol": _tic_symbol(grammar, tic), "quirks": quirks, "panel": talk.panel.visible}
		print("  %-14s %s quirks=%s tic=\"%s\" (%s)" % [key, String(r.get("speaker", "")), str(quirks), tic, firsts[key].symbol])
		talk.choose("farewell")
		talk.close()
	TalkMenu.planted = ""
	var a: Dictionary = firsts["orin_forge"]
	var b: Dictionary = firsts["wendel_marsh"]
	u.check(a.tic != "" and b.tic != "" and a.tic != b.tic and str(a.lines) != str(b.lines),
		"T1 two residents' first lines differ, by their quirk tics", [a.tic, b.tic])
	var own := 0
	for k: String in firsts:
		var sym := String(firsts[k].symbol)
		if sym != "" and sym != "quirk.habit_any" and sym != "quirk.vice_any" and String(firsts[k].tic) != "*Fidgets*":
			own += 1
	u.check(own == firsts.size(), "T1 each first-meeting tic is from the speaker's own quirk lines (not the generic \"fidgets\")",
		"%d/%d" % [own, firsts.size()])
	u.check(bool(a.panel), "T1 the talk shows on the slot's DialoguePanel")

	# ---- T2: Marta, the tie partner: the tie line first.
	var vo := ValleyOpening.of(host)
	var partner_key := vo.partner_key(0)
	var marta := dl.person_by_key("marta_quillfeather")
	var rm := talk.talk_to(marta)
	var l0: Dictionary = (rm.get("lines", [{}]) as Array)[0] if not (rm.get("lines", []) as Array).is_empty() else {}
	print("  Marta: [%s] \"%s\"" % [String(l0.get("kind", "")), String(l0.get("text", ""))])
	u.check(partner_key == "marta_quillfeather" and String(l0.get("kind", "")) == "personal_tie" and String(l0.get("text", "")) != "",
		"T2 talk to Marta (the WS2 tie) gives the tie line first", [partner_key, l0])
	u.check(talk.panel.speech_text().contains(String(l0.get("text", "")).replace("*", "").substr(0, 20)),
		"T2 the tie line is on the panel")
	talk.choose("farewell")
	talk.close()

	# ---- T3: a quest giver's hook accepts a quest into the journal.
	var clerk := dl.person_by_key("rowan_ash")
	var rh := talk.talk_to(clerk)
	var hook_l := _lines_of(rh, "hook")
	var offer: Dictionary = talk._hook_quest(clerk)    # (the guild's own work, which only he gives, before the board's: G136)
	rh = talk.choose("hook:ask")                     # what it is about first, then on asking the work itself (the talk's menu of 31 Dec)
	var req_l := _lines_of(rh, "request")
	var menu_ids: Array = (rh.get("menu", []) as Array).map(func(m): return String(m.id))
	print("  Rowan: hook=\"%s\" request=\"%s\" menu=%s" % [String(hook_l[0].text) if not hook_l.is_empty() else "",
		String(req_l[0].text) if not req_l.is_empty() else "", str(menu_ids)])
	u.check(not hook_l.is_empty() and not req_l.is_empty() and String(req_l[0].text).contains(String(offer.get("offer", "?")).trim_prefix("\"").left(60)) and "hook:accept" in menu_ids,
		"T3 the clerk's request hook names the work on the board and offers to take it", [offer.get("objective", ""), offer.get("ask", "")])
	var j0: int = s.quest_board.journal(0).size()
	var ra := talk.choose("hook:accept")
	var acc: Dictionary = ra.get("accept", {})
	var ent: Dictionary = s.quest_log.get_entry(0, String(offer.get("quest_id", "")))
	u.check(bool(acc.get("ok", false)) and String(ent.get("status", "")) == "active" and s.quest_board.journal(0).size() == j0 + 1,
		"T3 \"I'll take it on\" accepts it via accept_from_hook into the journal", [acc.get("quest_id", ""), ent.get("status", "")])
	u.check(not ("hook:accept" in (ra.get("menu", []) as Array).map(func(m): return String(m.id))) and not (ra.get("menu", []) as Array).is_empty(),
		"T3 the conversation goes on without the offer")
	talk.choose("farewell")
	talk.close()

	# ---- T4: a deed done yesterday comes back second-hand with its source.
	dl.advance_to_hour(11)
	var table := ResidentScheduleTable.new(1, true)
	var places := BelorgardPlaces.new()
	places.setup(null)
	var obs := ValleyPeople.observers_from_schedule(st, table, places, dl.chronicle_tick() % 1440, false)
	var burn := dl.burn_granary(0, ValleyDeeds.GRANARY_POS + Vector3(-4.0, 0.0, 1.0), obs)
	u.check(bool(burn.get("ok", false)), "T4 the granary burns (a witnessed Arson)", (burn.get("witnesses", []) as Array).size())
	var next_eve := (dl.chronicle_tick() / 1440 + 1) * 1440 + 19 * 60
	dl.advance_minutes(next_eve - dl.chronicle_tick())
	var named := {}
	var tried := 0
	for h: Dictionary in dl.second_hand_holders(0):
		if bool(h.guard) or String(h.key) == "wendel_marsh":
			continue
		tried += 1
		var r4 := talk.talk_to(int(h.id))
		var deed := _lines_of(r4, "deed")
		var src_first := String(st.call(&"first_name", int(h.source)))
		var line := String(deed[0].text) if not deed.is_empty() else ""
		print("  %s (heard from %s, hops %d): \"%s\"" % [String(h.key), String(h.source_name), int(h.hops), line])
		talk.choose("farewell")
		talk.close()
		if line != "" and line.contains(src_first):
			named = {"key": h.key, "line": line, "source": h.source_name}
			break
	u.check(not named.is_empty(), "T4 a deed done yesterday yields a second-hand line naming its source", named if not named.is_empty() else tried)

	# ---- T6: barks use real names (and are the people the panel names).
	var gate := AmbientBarkGate.new(1)
	var bad: Array = []
	var mismatched: Array = []
	for p: Dictionary in table.people:
		var spk := String(p["speaker"])
		if not gate.is_real_name(spk):
			bad.append(spk)
		var id := dl.person_by_key(String(p["key"]))
		if id != 0:
			var parts := spk.split(" ", false)
			if not String(st.call(&"display_name", id)).contains(parts[parts.size() - 1]):
				mismatched.append([spk, st.call(&"display_name", id)])
	u.check(bad.is_empty() and table.people.size() >= 15, "T6 every resident's bark speaker is a real name", bad)
	u.check(mismatched.is_empty(), "T6 a named resident's bark name and talk name are the same person", mismatched)

	# ---- T5: the hamlet's own people.
	var hres: Array = []
	for hh in 3:
		for m in 3:
			hres.append({"resident_id": "hh%d_m%d" % [100 + hh, m], "name": "House %d %s" % [hh, ["Head", "Spouse", "Child"][m]],
				"is_notable": false, "household_id": 100 + hh, "sex": ["m", "f", "m"][m], "age_band": ["adult", "adult", "child"][m],
				"role": ["farmer", "commoner", "commoner"][m]})
	hres.append({"resident_id": "notable_77", "name": "Reeve Aldous Brightwater", "is_notable": true, "role": "official",
		"sex": "m", "age_band": "elder"})
	var hp: Object = HamletPeople.build(5, 1440 * 30 + 600, hres, {"wealth_tier": 1}, "Halilbrook", "hearthfolk")
	var hnames: Array = []
	for r: Dictionary in hres:
		hnames.append(String(hp.call(&"display_name", hp.call(&"person_by_key", StringName(String(r.resident_id))))))
	var unique := {}
	for n: String in hnames:
		unique[n] = true
	var no_house := hnames.all(func(n): return not String(n).begins_with("House") and String(n).split(" ", false).size() >= 2)
	print("  hamlet names: ", hnames)
	u.check(no_house and unique.size() == hnames.size() and hnames.has("Reeve Aldous Brightwater"),
		"T5 the hamlet's people have real names (kin share a family name; notables keep theirs)", hnames)
	var hb := HamletPeople.build(5, 1440 * 30 + 600, hres, {"wealth_tier": 1}, "Halilbrook", "hearthfolk")
	u.check(hnames == hres.map(func(r): return String(hb.call(&"display_name", hb.call(&"person_by_key", StringName(String(r.resident_id)))))),
		"T5 the hamlet's people are the same on a second build (deterministic)")
	var ham := FakeHamlet.new()
	ham.residents_info = {"residents": hres}
	root.add_child(ham)
	var ht := HamletTalk.of(ham)
	ht.bind_people()
	var hr1 := ht.talk_to(int(ht.store.call(&"person_by_key", &"hh100_m0")))
	ht.close()
	var hr2 := ht.talk_to(int(ht.store.call(&"person_by_key", &"hh101_m1")))
	print("  hamlet: %s %s | %s %s" % [hr1.get("speaker", ""), str((hr1.get("lines", []) as Array).map(func(l): return l.text)),
		hr2.get("speaker", ""), str((hr2.get("lines", []) as Array).map(func(l): return l.text))])
	u.check(String(hr1.get("speaker", "")) != "" and not (hr1.get("menu", []) as Array).is_empty() and ht.panel.visible,
		"T5 hamlet resident talk opens on the panel with topics", hr1.get("speaker", ""))
	var t1 := _lines_of(hr1, "tic")
	var t2 := _lines_of(hr2, "tic")
	u.check(not t1.is_empty() and not t2.is_empty() and str((hr1.lines as Array).map(func(l): return l.text)) != str((hr2.lines as Array).map(func(l): return l.text)),
		"T5 two hamlet residents' first lines differ")
	var hr3 := ht.choose("topic:people")
	u.check(not (hr3.get("lines", []) as Array).is_empty(), "T5 a topic answers in the hamlet")
	ht.choose("farewell")
	ht.close()

	# ---- T7: orphans.
	talk.close()
	root.remove_child(host)
	host.free()
	root.remove_child(ham)
	ham.free()
	await process_frame
	await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	u.check(orphans <= 0, "T7 0 orphan nodes after the panels opened, closed and were freed", orphans)
	quit(u.finish())
