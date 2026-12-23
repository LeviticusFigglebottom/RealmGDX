extends SceneTree
## Two findings of the player-tester in the home valley: a bribe the sergeant took cost a fine the next day and nobody
## said what for; and stage directions ("Fidgets") were read out as words in the talk panel.
##   B1  a greedy sergeant, alone with the player, takes the bribe aloud and keeps his word: two days on nobody holds a
##       warrant, nobody else has heard, and he does not bring it up
##   B2  a watchman stood by and saw it: he brings the warrant, not the one who took the coin, and the card, the
##       guard's words and the talk panel all say "bribing the watch"
##   B3  an honest sergeant says no aloud, whatever the luck, and keeps no coin; the card names the attempt
##   B4  whatever the crime, the arrest names it, also when the charge sheet is empty
##   A1  the talk panel tells an action as something the speaker does, and leaves a habit of one word to the figure
##   A2  no action goes to the captions as speech, nor into the arrest card and its toasts, nor moves the mouth
## Faults put back one at a time, and the checks that then fail: took_bribe() always false (B1); the drawn town
## not asked who saw it (B1); the honest left to luck (B3); no charge line (B2, B4); no fallback for an empty sheet
## (B4); the panel drawing the text between asterisks as it stands (A1); the gate, the card or the mouth given the
## whole line (A2).
##   godot --headless --path game --script res://tests/slice_ws3/test_ws3_bribe_kept.gd

const U := preload("res://people/tests/t_util.gd")
const E := preload("res://people/people_enums.gd")
const Judge := preload("res://people/deed_judge.gd")


class FakeDirector extends Node:
	var residents: ValleyResidents = null


## The parts of a LivingValley that ValleyTalk and ValleyDeedsPresenter read (no world, no HUD).
class FakeValley extends Node:
	var session: ValleySession = null
	var local_slot := 0
	var input_binder: InputBinder = null
	var hud_orchestrator: Node = null
	var hud: Node = null
	var ai_director: Node = null
	var player_actor: Node3D = null

	func sync_modal_input_state(_recapture := true) -> void:
		pass


class Strip extends Node:
	var said: Array = []

	func push_caption(_cue: StringName, text: String, _bus: Variant, _speaker: String, _dialogue: bool) -> void:
		said.append(text)


var u: Variant = null


func _initialize() -> void:
	call_deferred(&"_run")


## A valley with the sergeant at arm's length, and `others` (keys) standing by, all looking at the player.
func _valley(others: Array, traits: Dictionary = {}) -> FakeValley:
	var s := ValleySession.new()
	var boot := s.boot({"seed": 1, "player_slots": [0], "jump_in_year": 8,
		"background": {"id": "sellsword", "character_name": "Aaron Wayfarer"}})
	assert(bool(boot.get("ok", false)))
	var host := FakeValley.new()
	host.session = s
	root.add_child(host)
	host.player_actor = Node3D.new()
	host.add_child(host.player_actor)
	var res := ValleyResidents.new()
	host.ai_director = FakeDirector.new()
	(host.ai_director as FakeDirector).residents = res
	host.add_child(host.ai_director)
	host.ai_director.add_child(res)
	res.set_process(false)
	res.set_physics_process(false)
	var at := 1.0
	for key: String in ["garren_pike"] + others:
		var a := ValleyResidents.Agent.new()
		a.key = key
		a.phase = &"at"
		a.pos = Vector3(0.0, 0.0, at)
		a.yaw = PI
		at += 1.0
		res.agents.append(a)
		res.by_key[key] = a
	var st: Object = s.deeds.ensure()
	var t: Array = st.persons[s.deeds.person_by_key("garren_pike")].traits
	for i: int in traits:
		t[i] = traits[i]
	return host


## The sergeant is offered coin until he takes it or the talk is over; [taken, his words].
func _offer(host: FakeValley, tries := 3) -> Array:
	var talk := ValleyTalk.of(host)
	var dl: ValleyDeeds = host.session.deeds
	talk.talk_to(dl.person_by_key("garren_pike"))
	for i in tries:
		var r := talk.choose("attitude:bribe")
		var words := " ".join((r.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l.text)))
		if bool(dl.dialogue.last_attitude.get("ok", false)) or i == tries - 1 or bool(r.get("closed", false)):
			talk.close()
			return [bool(dl.dialogue.last_attitude.get("ok", false)), words]
	return [false, ""]


## Up to `hours` go by, till somebody holds a warrant on the player.
func _wait(host: FakeValley, hours: int) -> Dictionary:
	var dl: ValleyDeeds = host.session.deeds
	for _h in hours:
		dl.advance_minutes(60)
		var g := dl.arrest_goal(0)
		if not g.is_empty():
			return g
	return {}


static func _texts(n: Node, out: Array) -> String:
	if n is Label:
		out.append((n as Label).text)
	elif n is RichTextLabel:
		out.append((n as RichTextLabel).get_parsed_text())
	elif n is Button:
		out.append((n as Button).text)
	for c: Node in n.get_children():
		_texts(c, out)
	return "\n".join(out)


func _run() -> void:
	u = U.new("ws3_bribe_kept")
	await _bribes()
	await _charges()
	await _actions()
	quit(u.finish())


func _bribes() -> void:
	# ---- B1: taken, and kept. Honest 40 and greedy 10 are his own; here he is made greedy, so that he surely takes it.
	var host := _valley([], {2: -40, 3: 90})
	var dl: ValleyDeeds = host.session.deeds
	var pike := dl.person_by_key("garren_pike")
	var purse := dl.purse_coin(0)
	dl.join_slot(0)
	var got := _offer(host)
	dl.store.advance_ticks(0)
	dl.reconcile_purse(0)
	u.check(bool(got[0]) and String(got[1]) != "" and dl.purse_coin(0) == purse - 10, "B1 a greedy sergeant takes it, and says so", [got, purse, dl.purse_coin(0)])
	var g := _wait(host, 48)
	u.check(g.is_empty(), "B1 what he took is kept: two days on, nobody comes with a warrant", g)
	var ev := dl._last_deed_event(dl.person_of(0), E.deed_kind(&"Bribe"))
	var knows: Array = dl.store.persons.keys().filter(func(id: int) -> bool: return not (dl.store.info_row(id, ev) as Dictionary).is_empty())
	u.check(ev != 0 and knows.size() == 2 and pike in knows, "B1 with nobody by, only the two of them know", knows.map(func(id: int) -> String: return dl.store.display_name(id)))
	var talk := ValleyTalk.of(host)
	var again := talk.talk_to(pike)
	u.check(not (again.get("lines", []) as Array).any(func(l: Dictionary) -> bool: return String(l.kind) in ["deed", "threat"])
		and not (again.get("menu", []) as Array).any(func(m: Dictionary) -> bool: return String(m.id) == "topic:your_deeds"),
		"B1 and he does not speak of it", again.get("lines"))
	talk.close()
	host.queue_free()
	await process_frame

	# ---- B2: the captain of the watch stood by.
	host = _valley(["torwald_reed", "lyra_fenwick", "rowan_ash"], {2: -40, 3: 90})
	dl = host.session.deeds
	pike = dl.person_by_key("garren_pike")
	dl.join_slot(0)
	got = _offer(host)
	g = _wait(host, 48)
	u.check(bool(got[0]) and not g.is_empty() and int(g.get("guard", 0)) != pike, "B2 one who saw it brings the warrant, not the one who took it", g)
	if not g.is_empty():
		var r := dl.arrest_choice(0, "open")
		u.check(String(r.charge_words) == "bribing the watch" and " ".join(r.lines).contains("bribing the watch"), "B2 the arrest says what for", [r.charge_words, r.lines])
		var pres := ValleyDeedsPresenter.new()
		host.add_child(pres)
		pres.set_process(false)
		pres.bind(host, 0)
		pres.open_arrest()
		await process_frame
		var card := _texts(root, [])
		u.check(card.contains("Charged with") and card.contains("bribing the watch") and card.contains("Pay the fine"), "B2 and so does the card on the screen", card.replace("\n", " / ").left(400))
		pres.close_card()
		talk = ValleyTalk.of(host)
		talk.talk_to(int(g.guard))
		await process_frame
		u.check(talk.panel.speech_text().contains("bribing the watch"), "B2 and the talk panel, for one who speaks to him first", talk.panel.speech_text())
		talk.close()
	host.queue_free()
	await process_frame

	# ---- B3: honest. As greedy as can be, so that luck alone would have him take it.
	host = _valley([], {2: 60, 3: 100})
	dl = host.session.deeds
	dl.join_slot(0)
	purse = dl.purse_coin(0)
	var took := 0
	var words: Array = []
	for _d in 6:
		got = _offer(host, 1)
		took += 1 if bool(got[0]) else 0
		words.append(got[1])
		dl.store.advance_ticks(0)
		if not dl.arrest_goal(0).is_empty():
			break
		dl.advance_minutes(5)
	dl.reconcile_purse(0)
	u.check(took == 0 and dl.purse_coin(0) == purse and not words.has(""), "B3 an honest sergeant says no aloud, whatever the luck, and keeps no coin", [took, words])
	g = _wait(host, 24)
	var r3 := dl.arrest_choice(0, "open") if not g.is_empty() else {}
	u.check(String(r3.get("charge_words", "")) == "trying to bribe the watch", "B3 the attempt is what the card names", r3.get("charge_words", ""))
	host.queue_free()
	await process_frame


func _charges() -> void:
	# ---- B4: every crime the watch acts on.
	var host := _valley([])
	var dl: ValleyDeeds = host.session.deeds
	var pid := dl.join_slot(0)
	var law := ValleyLaw.of(host.session)
	var reed := dl.person_by_key("torwald_reed")
	var bad: Array = []
	var said: Array = []
	for kind: StringName in Judge.CRIMES:
		for sheet: bool in [true, false]:
			dl.store.submit_deed({"kind": String(kind), "agent": pid, "targets": [dl.person_by_key("vela_loom")], "place": dl.store.venue,
				"magnitude": 0.3, "payload": [0, 0], "witnesses": [reed], "slot": 0})
			dl.store.advance_ticks(0)
			var ev := dl._last_deed_event(pid, E.deed_kind(kind))
			if not sheet:
				law._mark_answered(0, ev)              # nothing on the sheet, and a guard who comes all the same
			PeopleSim._apply_goal(dl.store, {"issuer": reed, "target": pid, "event": ev})
			var r := dl.arrest_choice(0, "open")
			var w := String(r.get("charge_words", ""))
			if w == "" or w != w.to_lower() or not " ".join(r.get("lines", [])).contains(w) or bool((r.get("charges", []) as Array).is_empty()) == sheet:
				bad.append([kind, sheet, w, r.get("lines")])
			if sheet:
				said.append(w)
			law.answer_all(0)
			PeopleSim._close_warrant(dl.store, ev)
	u.check(bad.is_empty() and said.size() == Judge.CRIMES.size(), "B4 whatever the crime, the arrest names it, with a charge sheet and without", [bad, said])

	# ---- A2, the card's part: a guard who fidgets with every line does not say it.
	dl.dialogue.overrides = {"knobs": {"dialogue.quirk_tics": 1000.0}}
	host.session.surfaces.credit_coin(0, 500)
	var starred := 0
	var loud: Array = []
	dl.dialogue.response.connect(func(_p: int, resp: Dictionary) -> void:
		for l: Dictionary in resp.get("lines", []):
			if String(l.text).contains("*"):
				starred += 1
				_seen.append(String(l.text)))
	for i in 12:
		dl.store.submit_deed({"kind": "Theft", "agent": pid, "targets": [dl.person_by_key("vela_loom")], "place": dl.store.venue,
			"magnitude": 0.3, "payload": [0, 0], "witnesses": [reed], "slot": 0})
		dl.store.advance_ticks(0)
		var ev := dl._last_deed_event(pid, E.deed_kind(&"Theft"))
		PeopleSim._apply_goal(dl.store, {"issuer": reed, "target": pid, "event": ev})
		dl.arrest_choice(0, "open")
		var paid := dl.arrest_choice(0, "pay")
		for t: String in paid.get("lines", []):
			for raw: String in _seen:
				if t.contains("*") or t.contains(SaidGestures.words(raw)):
					loud.append(t)
		law.answer_all(0)
		dl.advance_minutes(1440)
	u.check(_seen.size() > 0 and loud.is_empty(), "A2 what a guard does as he takes the fine is not in his words", [_seen, loud])
	host.queue_free()
	await process_frame


var _seen: Array = []


func _actions() -> void:
	# ---- A1: every action the people's talk has, alone, after a sentence, before one and inside one.
	var panel := DialoguePanel.new()
	panel.player_id = 42
	root.add_child(panel)
	await process_frame
	var show := func(t: String) -> String:
		panel.close()
		panel.show_response({"npc": 7, "player": 42, "speaker": "Marta Quillfeather", "menu": [], "closed": false, "lines": [{"who": 7, "text": t, "kind": "topic"}]})
		return panel.speech_text()
	var got := [show.call("The gods' sense of humour. *Fidgets* (43 coppers now, against 48 in a fair season.)"),
		show.call("What business? Exactly! *Takes a swig from a flask*"), show.call("*sings* Tra-la, tra-lee..."), show.call("*hic* pardon"),
		show.call("Truly, truly, *rattles dice in a pocket* Mind, that's worth a penny.")]
	u.check(got == ["The gods' sense of humour. (43 coppers now, against 48 in a fair season.)",
		"What business? Exactly! Marta takes a swig from a flask.", "Tra-la, tra-lee...", "Pardon",
		"Truly, truly. Mind, that's worth a penny. Marta rattles dice in a pocket."], "A1 the panel says the words and tells the action", got)
	u.check((panel._text as RichTextLabel).text.contains("[i]") and not panel._text.text.contains("*"), "A1 and what is told looks told", panel._text.text)
	var grammar: Object = load("res://dialogue/text_grammar.gd").shared()
	var re := RegEx.create_from_string("[*]([^*]+)[*]")
	var acts := 0
	var loud: Array = []
	for sym: String in grammar.symbols:
		for f: Dictionary in grammar.symbols[sym]:
			for m: RegExMatch in re.search_all(String(f.t)):
				var act := m.get_string(1).strip_edges()
				acts += 1
				var seen: String = show.call("Dull, this town! *%s* So it is." % act)
				var told := "Marta %s." % (act.left(1).to_lower() + act.substr(1)).trim_suffix(".")
				if seen.replace(told, "").strip_edges() != "Dull, this town! So it is.":
					loud.append([act, seen])
	u.check(acts > 40 and loud.is_empty(), "A1 so for every action written in the talk", [acts, loud])
	panel.queue_free()

	# ---- A2: the captions and the mouth.
	var gate := AmbientBarkGate.new()
	var strip := Strip.new()
	gate._strip = strip
	gate.say("Marta Quillfeather", "*Fidgets*")
	var none := strip.said.duplicate()
	gate.say("Marta Quillfeather", "*sings* Tra-la, tra-lee...")
	u.check(none.is_empty() and strip.said == ["Tra-la, tra-lee..."], "A2 no action is captioned as speech", [none, strip.said])
	strip.free()
	if (gate as Object) is Node:
		((gate as Object) as Node).free()
	var rig := VoxelRig.new()
	rig.say([["*Takes a swig from a flask*", "rest"]])
	var still: bool = rig._talk_ms <= Time.get_ticks_msec()
	rig.say([["Well met. *Fidgets*", "rest"]])
	var one: int = rig._talk_ms - Time.get_ticks_msec()
	u.check(still and one > 0 and one <= int(VoxelRig.speech_secs("Well met.") * 1000.0), "A2 the mouth moves for the words only", [still, one])
	rig.free()
	await process_frame
