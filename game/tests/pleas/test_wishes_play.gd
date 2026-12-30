extends SceneTree
## Cloud MQ, spec G047, by keys and clicks from New Journey (docs/cloud/mq/WISHES.md): one wish of the town's own people that
## somebody stops, through both ways and the word a week later. Arranged is one row: Garren's hope of the captain's post stands
## at 800 of 1000 and has not moved for four days, as after a season; that Torwald stops it, and when, is the people's own nights.
##   WP1  after some nights at the Flagon the board has it; "Take on" writes it in the journal; the goal line names who and where
##   WP2  he goes where the pin is, finds Garren on his rounds, E, asks what it is about; the pin moves on to Torwald; he
##        too is found on his rounds and says why not
##   WP3  F5; the one way (tell Garren that Torwald stays), its price in his purse; F9: it is as it was; the other way (two captains)
##   WP4  a week later the map says who has a word for him; he goes, E, and it is said on greeting
##   WP5  0 SCRIPT ERROR
##   godot --headless --path game --script res://tests/pleas/test_wishes_play.gd      (exit = failures; about twelve minutes)

const SP := preload("res://tests/stories/story_play_lib.gd")
const E := preload("res://people/people_enums.gd")
const TITLE := "The Captain's Post"

var _failed := 0
var _checks := 0
var p: Variant
var qid := ""


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(1200)])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	p = SP.new(self, "wishes")
	if await p.boot(11, "sandbox"):
		await _run()
		_ok("WP5", p.trap.count == 0, "0 SCRIPT ERROR", p.trap.lines)
		await p.finish()
	else:
		_ok("WP0", false, "New Journey")
	print("WISHES PLAY: %d/%d passed" % [_checks - _failed, _checks])
	quit(_failed)


func _talk() -> ValleyTalk:
	return ValleyTalk.of(p.v)


func _status() -> String:
	return String(p.v.session.quest_log.get_entry(p.v.local_slot, qid).get("status", ""))


func _pin(words: String) -> Dictionary:
	for q: Dictionary in p.pins():
		if String(q["label"]).contains(words) and String(q["label"]).ends_with("(" + TITLE + ")"):
			return q
	return {}


## To the pin that has `words`; there he sees them at their work and walks up; E. What is said on greeting, "" when they were not met.
func _find(words: String, who: String) -> String:
	for tries in 6:
		await p.idle(2.0)                                       # he has just woken, or come out: the map as it is now
		var q := _pin(words)
		if q.is_empty():
			return ""
		await p.go(Vector3(float(q["x"]), 0.0, float(q["z"])), 2.0)
		for turn in 8:
			var a: ValleyResidents.Agent = null
			for x: ValleyResidents.Agent in p.v.ai_director.residents.agents:
				if x.speaker.contains(who) and x.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and x.pos.distance_to(p.pos()) < 30.0:
					a = x                                       # he sees them from here
			if a == null:
				break
			if p.pos().distance_to(a.pos) > 2.2:
				if p.pos().distance_to(a.pos) > 7.0:
					await p.go(a.pos, 2.0)
				await p.walk_keys(a.pos, 1.5, 8.0)
			p.look_at(a.pos)
			await p.frames(4)
			print("  sees %s %s at %.1f m, prompt '%s'" % [who, a.phase, p.pos().distance_to(a.pos), p.prompt()])
			if p.prompt().contains(who):
				await p.key(KEY_E)
				await p.frames(12)
				if _talk().is_open() and _talk().talking_key == a.key:
					var said := " / ".join((_talk().last_response["lines"] as Array).map(func(l: Dictionary) -> String: return String(l["text"])))
					p.step("E: %s, at the pin '%s'" % [who, q["label"]], said)
					return said
				await p.close_all()
		p.step("looked for %s at the pin '%s'" % [who, q["label"]], "not about; goal: %s" % p.goal())
		for x: ValleyResidents.Agent in p.v.ai_director.residents.agents:
			if x.speaker.contains(who):
				print("  %s is %s, %s in %s at %s (%.0f m), summoned %s" % [who, x.phase, x.activity, x.zone, x.pos, x.pos.distance_to(p.pos()), x.summoned])
		await p.sleep_flagon("(%s is not about)" % who)
	return ""


## A row of the open talk, clicked: what is answered, "" when there is no such row.
func _click(starts: String) -> String:
	for b: Button in _talk().panel.choice_buttons():
		if b.text.contains(starts) and not b.disabled:
			var label := b.text
			b.pressed.emit()
			await p.frames(12)
			var said := " / ".join((_talk().last_response["lines"] as Array).map(func(l: Dictionary) -> String: return String(l["text"])))
			p.step("click '%s'" % label, said)
			return said
	return ""


func _run() -> void:
	await p.close_all()
	var st: Object = p.v.session.deeds.ensure()
	var garren := int(st.person_by_key(&"garren_pike"))
	st.persons[garren]["ambitions"][0].merge({"template": int(PeopleAmbitions.cfg()["templates"]["captains_post"]["n"]), "target": int(st.person_by_key(&"torwald_reed")), "progress": 800, "since": st.tick, "moved": st.tick - 4 * 1440, "cause": 0, "sit": 0}, true)
	var first: int = p.day()
	var offer := ""
	for night in 14:
		await p.go(ValleyDeeds.NOTICE_BOARD_POS, 2.0)
		await p.find_prompt(ValleyDeeds.NOTICE_BOARD_POS, "otice")
		await p.key(KEY_E)
		await p.frames(8)
		for ch: Dictionary in (p.card_spec() as Dictionary).get("choices", []):
			if String(ch["id"]).begins_with("accept:") and String(ch["text"]).contains(TITLE):
				qid = String(ch["id"]).trim_prefix("accept:")
				offer = String(ch["hint"])
		if qid != "":
			await p.press_card("accept:" + qid)
			await p.close_all()
			break
		await p.close_all()
		await p.sleep_flagon("(night %d)" % night)
	await p.idle(1.5)
	_ok("WP1", qid != "" and p.day() - first >= 2 and _status() == "active" and offer.contains("Garren") and not _pin("Garren").is_empty(), "the board has it on day %d, and he takes it" % p.day(), [offer, p.goal(), _pin("Garren")])
	if qid == "":
		return
	await _find("Garren", "Garren")
	var a: String = await _click("What is it between you and Torwald")
	await p.close_all()
	await p.idle(1.5)
	var moved: bool = not _pin("Torwald").is_empty() and p.v.session.quest_log.get_entry(p.v.local_slot, qid)["objective"].contains("Torwald")
	await _find("Torwald", "Torwald")
	var b: String = await _click("What is it between you and Garren")
	await p.close_all()
	await p.idle(1.5)
	_ok("WP2", a.contains("boots") and moved and b.contains("good chair"), "both are found at their work by the pins, and say their side", [a, b])

	await p.key(KEY_F5)
	await p.frames(20)
	var money: int = p.purse()
	# the one way: nobody's pin says so, but he knows Garren by now
	var one := await _up_to("Garren")
	await _click("What is it between you and Torwald")
	var let := await _click("is staying")
	await p.close_all()
	await p.idle(1.5)
	var after_one := [_status(), p.purse() - money, _ends()]
	await p.key(KEY_F9)
	await p.frames(40)
	p.v = p.launcher.get(&"active_world")
	await p.idle(1.5)
	var back := [_status(), p.purse() - money, _ends()]
	await _find("Torwald", "Torwald")
	await _click("What is it between you and Garren")
	var nights := await _click("Two captains")
	await p.close_all()
	await p.idle(1.5)
	var after_two := [_status(), _ends()]
	_ok("WP3", one and let != "" and after_one == ["completed", 18, ["AmbitionThwarted"]] and back == ["active", 0, []] and nights.contains("Captain by night") and after_two == ["completed", ["AmbitionFulfilled"]],
		"both ways, each with its price", [let, after_one, back, nights, after_two])

	var said := ""
	var ended: int = p.day()
	for night in 14:
		if not _pin("has a word for you").is_empty():
			said = await _find("has a word for you", "Torwald")
			break
		await p.sleep_flagon("(a week on)")
	_ok("WP4", said.contains("I slept. The whole night.") and not said.contains("on the board") and p.day() - ended >= 6, "a week later Torwald says what came of it, on greeting", [ended, p.day(), said])
	await p.close_all()


func _up_to(who: String) -> bool:
	for tries in 4:
		for x: ValleyResidents.Agent in p.v.ai_director.residents.agents:
			if x.speaker.contains(who):
				await p.go(x.pos, 2.0)
				for turn in 6:
					if p.pos().distance_to(x.pos) > 2.2:
						await p.walk_keys(x.pos, 1.5, 8.0)
					p.look_at(x.pos)
					await p.frames(4)
					if p.prompt().contains(who):
						await p.key(KEY_E)
						await p.frames(12)
						if _talk().is_open() and _talk().talking_key == x.key:
							return true
						await p.close_all()
		await p.wait_key()
	return false


## How the wish ended by the people's own events.
func _ends() -> Array:
	var st: Object = p.v.session.deeds.ensure()
	var w := int(st.person_by_key(&"garren_pike"))
	return st.events.values().filter(func(e: Dictionary) -> bool: return E.EVENT_KINDS[int(e["kind"])] in [&"AmbitionFulfilled", &"AmbitionThwarted"] and int(e["actors"][0][0]) == w) \
		.map(func(e: Dictionary) -> String: return String(E.EVENT_KINDS[int(e["kind"])]))
