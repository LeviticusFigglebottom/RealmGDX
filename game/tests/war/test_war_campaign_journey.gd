extends SceneTree
## Cloud U (INBOX_U 2026-12-22 09:55 ET, AUDIT_2 #1): a declared war that happens, played from New Journey.
##
## Three journeys, each Title -> New Journey -> "Rule a Realm" (seed 11) -> Quick Begin by button clicks; then the
## player walks (LifeJourney's stepping walk), presses the interact key and clicks card buttons:
##   MARCH  declare war at the map table (the price in numbers on the row; a second war refused for its cost), pledge at
##          the muster rail, F5/F9 in mid-war, sleep at the Flagon, an hour in the common room; at 08:00 the host
##          marches and asks; "March with the host now"; the hours pass to the battle; the four shouts (CHARGE); the
##          battle closes; the envoy's terms card; take the tribute; peace: the treasury, the board, the rumours.
##   STAY   declare, stay; the envoys' card, open across a save and a load; the neighbours join at the march; the Flagon's hours; scouts' warning; the news of the battle fought without the player;
##          "Fight on" on the terms card; the map table's decrees page offers the terms; a plain peace or tribute there.
##   RECALL declare; the envoys' card names who will answer beside the enemy; the heralds are called back: no war, the
##          crown's standing falls.
##   LOSE   no setup at all: "Rule a Realm" with the beset crown; declare war on its strongest neighbour; stay; the battle
##          is lost; their herald's terms: the tribute is paid; the crown's standing falls and the reign goes on.
##   WALLS  the beset crown again: the battle lost, "Fight on" each time, night after night at the inn, until the victor
##          stands under the walls and dictates a peace: land or coin is gone, the crown is still the player's. Then
##          war after war until nothing is left: the realm falls, and the life goes on without a crown (FALL).
## Every check names what the player saw or what changed. Run:
##   godot --headless --path game --script res://tests/war/test_war_campaign_journey.gd
## Planted faults (by hand, reverted; docs/cloud/u/WAR.md): the campaign never asks to march -> MARCH fails; terms never
## offered -> TERMS fails; the war row's price in words only -> PRICE fails; the battle opening at the inn while
## asleep (the march rule without on_march) -> ASLEEP fails.

const LJ := preload("res://tests/life/life_journey.gd")
const QP := preload("res://tests/qa/qa_play_common.gd")     # QA's driver: buttons, the town survey, walking to a use point
const WW := preload("res://tests/war/war_worlds.gd")

var _fails := 0
var _checks := 0
var _launcher: RealmLauncher = null
var v: LivingValley = null
var p: QP = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail := "") -> void:
	_checks += 1
	if not cond:
		_fails += 1
	print("%s [%s] %s%s" % ["PASS" if cond else "FAIL", gate, label, ("  (" + detail + ")") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


# ------------------------------------------------------------------ the player's means

## Title -> New Journey -> "Rule a Realm" -> Quick Begin, by the buttons (QA's driver); then the town's use points
## are surveyed once (where each prompt is: a map the player would learn by walking, not a player act).
## `seed_val` 0: the first world whose crown can do what the journey asks of it (WarWorlds): the great one wins the war it begins,
## the beset one loses it, the middling one is at peace.
const OPENED_MIN := 15 * 60


func _boot(tag: String, crown := "", seed_val := 0, preset := "") -> bool:
	if seed_val == 0:
		seed_val = _world(crown, preset)
		if seed_val == 0:
			print("  no world of twenty has such a crown")
			return false
	p = QP.new(self, "u_war_" + tag)
	var b: Dictionary = await p.boot("ruler", seed_val, crown, preset)
	_launcher = p.launcher
	v = p.v
	if not bool(b.get("ok", false)) or v == null:
		return false
	v.enable_autosave = false
	await _frames(20)
	await p.survey("arrival")
	# A ruler wakes at six in his own life (cloud X). These wars were fought beforehand on a copy of the world from the afternoon a journey opened
	# on, and go by it: declared at half past six the hosts march at eight, and no hourly look ever sees the envoys' card between.
	var early := OPENED_MIN - int(v.session.chronicle.call(&"get_tick")) % 1440
	if early > 0:
		(v.living_clock as LivingClock).advance_minutes(early)
		(v.living_clock as LivingClock).flush_jobs()
		await _frames(30)
	return true


func _world(crown: String, preset: String) -> int:
	# The war is fought once beforehand on a copy of the world (WW.fought); a setting that has no such war takes the next best.
	var best: Callable = WW.march_and_win
	var next: Callable = WW.can_win
	var first := 8
	match crown:
		"beset":
			best = WW.march_and_lose
			next = WW.will_lose
			first = 4
		"middling":
			best = WW.has_outsider
			next = func(ch: Object, r: Dictionary) -> bool: return WW.in_peace(ch, r) and not WW.targets(ch, r).is_empty()
			first = 11
	var row := crown if crown != "" else "great"
	var sd := WW.crown_where(preset, row, best, first)
	return sd if sd != 0 else WW.crown_where(preset, row, next, first)


func _quit_journey() -> void:
	if _launcher != null and is_instance_valid(_launcher):
		_launcher.queue_free()
	_launcher = null
	v = null
	await _frames(6)


## A key press as the player's key sends it (Input.parse_input_event: every node's _unhandled_input sees it, as the
## war band's rail and the campaign's cards do).
func _press(action: StringName) -> void:
	await p.press(action)


func _card_ids() -> PackedStringArray:
	return LJ.card_ids(v)


func _card_text() -> String:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return ""
	var out: Array = []
	_texts(card, out)
	return " / ".join(out).replace("coppers", "coin")      # every card says its sums in coppers (VoiceWords.say); the rows ask for the numbers


func _texts(n: Node, out: Array) -> void:
	if n is Label:
		out.append((n as Label).text)
	elif n is Button:
		out.append((n as Button).text)
	elif n is RichTextLabel:
		out.append((n as RichTextLabel).get_parsed_text())
	for c: Node in n.get_children():
		_texts(c, out)


## Clicks the card's first enabled button whose id begins with `id_prefix` (the decrees page holds more than the 12
## buttons LifeJourney.press_card looks at).
func _click(id_prefix: String) -> String:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null:
		return ""
	for i in 48:
		var b: Button = card.call(&"choice_button_at", i) as Button
		if b == null:
			continue
		var id := String(b.get_meta(&"choice_id", ""))
		if id.begins_with(id_prefix) and not b.disabled:
			b.pressed.emit()
			await _frames(3)
			return id
	return ""


func _hint_of(id: String) -> String:
	var card: Control = v.hud_orchestrator.interaction_card
	for i in 16:
		var b: Button = card.call(&"choice_button_at", i) as Button
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			return b.tooltip_text + " " + String(b.get_meta(&"hint", ""))
	return ""


func _close_cards() -> void:
	for _i in 4:
		if not v._is_any_modal_open():
			return
		# A talk (somebody took the key at the Flagon's door) is left by the back key's own action, as Esc and the pad's B
		# send it: `ui_cancel` alone, which no real key sends by itself, says nothing to it.
		var talking := v.hud_orchestrator != null and v.hud_orchestrator.is_dialogue_open()
		await _press(&"menu_back" if talking else &"ui_cancel")
		await _frames(2)
	if v._is_any_modal_open():
		print("  STILL OPEN after four cancels: %s; card %s %s" % [_open_things(), str(_card_ids()), _card_text().left(200)])


## What holds the screen, by name (for the log: a journey that cannot go on says why).
func _open_things() -> String:
	var out: Array = []
	if v.pause_menu != null and v.pause_menu.visible:
		out.append("pause")
	if v.hud != null and v.hud.is_any_overlay_open():
		out.append("overlay")
	if v.activity_stations != null and v.activity_stations.is_modal_open():
		out.append("station")
	if v.is_road_encounter_open():
		out.append("road encounter")
	if v.is_wilderness_site_open():
		out.append("wild site")
	var o: Object = v.hud_orchestrator
	for q: String in ["is_screens_open", "is_dev_console_open", "is_photo_mode_open", "is_codex_open", "is_notice_board_open", "is_atlas_open", "is_interaction_card_open", "is_dialogue_open"]:
		if o != null and o.has_method(q) and bool(o.call(q)):
			out.append(q)
	if v._exchange_open():
		out.append("exchange")
	if ValleyOrientation.is_asking(v):
		out.append("orientation")
	return ", ".join(out) if not out.is_empty() else "nothing"


func _walk(to: Vector3, short := 1.2) -> void:
	await LJ.walk_to(self, v, to, short)
	await _frames(4)


func _table() -> void:
	var cands := p.find(["war_council_table"])
	if cands.is_empty():
		return
	# Somebody passing by may hold the key for a moment: a player waits for the table's own words, and so does this.
	for i in 6:
		if await p.go_to_point(cands[0]) and v.interact_prompt().contains("map table"):
			break
		print("  .. the map table has not the key (%s): words '%s', a page open %s, in a fight '%s', card %s" % [p.clock(), v.interact_prompt(), str(v._is_any_modal_open()),
			str(ValleyKeyGate.fight_on(v)), str(_card_ids())])
		var me := v.player_actor.global_position
		var near := ValleyEconomyBinding.of(v).nearest_rehost(me, 50.0)
		print("     he stands at %s, the table %s; the pick %s; alive %s, in the tree %s" % [str(me), str(near.get("pos", "?")) + " " + str(near.get("id", "")), str(v.interact_target()).left(200),
			str(v.player_actor.get(&"health")), str(v.is_inside_tree())])
		await _close_cards()
		await p.idle(1.0)
	await _press(&"interact")
	await _frames(4)


func _decrees_page() -> void:
	await _table()
	if not _card_ids().has("realm_decrees"):
		return
	await _click("realm_decrees")


func _pledge() -> String:
	var cands := p.find(["side:warband_muster"])
	var wb := ValleyWarBand.of(v)
	if not cands.is_empty():
		await p.go_to_point(cands[0])
	else:                                      # the rail reads the interact key itself: walk to it, wait for its words
		await _walk(wb._yard_pos() + Vector3(1.0, 0.0, 0.0), 0.0)
	for _i in 240:
		await _frames(1)
		if wb.last_prompt != "":
			break
	await _press(&"interact")
	await _frames(4)
	var got := await p.click_choice(["march:"])          # the muster card is the war band's own (QA's reader clicks it)
	print("  muster: prompt '%s', clicked '%s'" % [wb.last_prompt, got])
	await _close_cards()
	return got


## The Flagon by its door: E, then a choice of the inn's card ("sleep", waiting for dusk first when it is day, or
## "wait_hour").
func _flagon(choice: String) -> bool:
	if not await LJ.stand_for_rest(self, v):       # where the HUD offers the room (no words, no act)
		print("  the inn's words never came: HUD '%s', open: %s, player %s, hour %d, battle %s" % [v.hud.prompt_text(), _open_things(), str(v.player_actor.global_position), _hour(), str(ValleyBattle.of(v).is_active())])
		return false
	await _press(&"interact")
	await _frames(3)
	var rq := ValleyRest.of(v)
	for _i in 6:
		if rq.card_open():
			break
		await _frames(1)
	if choice == "sleep":            # a journey opens at 15:00 and rooms are let from dusk: he waits in the common room first
		var slept := await LJ.answer_inn(self, v)
		for _try in 3:                    # a card of the war came while he waited for dusk: he reads it, and asks for his bed again
			if slept or _wc().card_kind() in ["dictated", "fallen"] or not _wc().is_card_open() and not v._is_any_modal_open():
				break
			await _close_cards()
			if await LJ.stand_for_rest(self, v):
				await _press(&"interact")
				await _frames(6)
				slept = await LJ.answer_inn(self, v)
		if not slept:
			print("  no sleep: inn card open %s, choices %s, hour %d" % [str(rq.card_open()), str(rq.card_choices.map(func(c: Dictionary) -> String: return "%s:%s" % [c["id"], str(c.get("enabled", true))])), _hour()])
		for _i in 10:
			await _frames(1)
		if rq.card_open() or not _wc().is_card_open():      # a card of the war that came in the night is left for the journey to read
			await _close_cards()
		return slept
	if not rq.card_open() or not rq.choice_ids().has(choice):
		if not rq.card_open():
			print("  the inn did not ask: player %s, door %s, open: %s, battle %s" % [str(v.player_actor.global_position), str(FlagonDoor.of(v).entry()["door"]), _open_things(), str(ValleyBattle.of(v).is_active())])
		await _close_cards()
		return false
	rq._card.choice_selected.emit(choice)
	await _frames(4)
	if rq.card_open():
		await _close_cards()
	return true


## The messenger from the host: he comes to wherever the player stands; the interact key hears him, a click sends him back.
func _hear(gate: String) -> void:
	await _close_cards()
	var m := _wc().messenger
	var from := Vector3.INF
	var t_end := Time.get_ticks_msec() + 90000
	while Time.get_ticks_msec() < t_end:
		await _frames(2)
		if from == Vector3.INF and m.state == "coming":
			from = m.pos
		if m.last_prompt != "" and m.state == "here":
			break
		await _turn_to_him()
	var said := m.last_prompt
	var board0: int = (v.session.quest_board.get(&"proclamations") as Array).size()
	await _press(&"interact")
	await _frames(4)
	var text := _card_text()
	var news := String(_told("battle")[0].text) if not _told("battle").is_empty() else "?"
	_ok(gate, "MESSENGER: a runner from the host finds the ruler, and his own mouth tells the battle", said.contains("messenger") and m.is_card_open() and text.contains(news)
		and from != Vector3.INF and from.distance_to(v.player_actor.global_position) > 15.0, "prompt '%s', from %s, state '%s', %s | told %s, word %s" % [said, str(from), m.state, text.left(260), str(_wc().log_lines.map(func(l: Dictionary) -> String: return "%s@%d" % [l.kind, int(l.t) % 1440])), str(_wc().slot_state(v.local_slot).get("word", {}))])
	await _click("messenger_go")
	await _frames(6)
	_ok(gate, "MESSENGER: heard once; then the board has it", not _told("word_heard").is_empty() and (v.session.quest_board.get(&"proclamations") as Array).size() >= board0 and not m.is_card_open(), str(_told("word_heard")).left(200))


## Whoever stands before him with something to say, and no prompt: he has his eyes on the bar or a door, which has the key then
## (ValleyKeyGate.yields). He turns to him, as a player does.
func _turn_to_him() -> void:
	var m := _wc().messenger
	var w := m.walker()
	if w != null and w.state == "here" and m.last_prompt == "" and not v._is_any_modal_open():
		LJ.face(v, w.pos)
		await _frames(4)


## Somebody brings the war's card `kind` (WarMessenger.ROLES): he sets out where the player does not see him, walks up, says
## who he is by the prompt, and the interact key opens the card. No card may open before that. `off_m`: how far off he has to
## set out, at least. {ok, text, detail}.
func _hear_person(kind: String, says: String, sec := 120.0, off_m := 15.0) -> Dictionary:
	var m := _wc().messenger
	var from := Vector3.INF
	var far := 0.0
	var here_ms := 0
	var alone := true
	var t_end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < t_end and _wc().card_kind() != kind:
		await _frames(2)
		alone = alone and m.people.filter(func(q: WarMessenger.Person) -> bool: return q.state != "waiting").size() <= 1
		var w := m.walker()
		if w == null or w.kind != kind:
			if m.state == "here" and m.last_prompt.contains("Hear the messenger"):    # the host's own runner came first: he is heard, and goes
				await _press(&"interact")
				await _frames(4)
				await _click("messenger_go")
			continue
		if from == Vector3.INF:
			from = w.pos
			far = from.distance_to(v.player_actor.global_position)
		if w.state != "here":
			here_ms = 0
			continue
		if m.last_prompt.contains(says):
			break
		here_ms = Time.get_ticks_msec() if here_ms == 0 else here_ms
		await _turn_to_him()
		if m.last_prompt.contains(says):
			break
		if Time.get_ticks_msec() - here_ms > 1500:          # something else has the key where he stands: a few steps on
			here_ms = 0
			await _walk(v.player_actor.global_position + Vector3(4.0, 0.0, 0.0), 0.0)
	var said := m.last_prompt
	var popped := _wc().card_kind() == kind
	await _press(&"interact")
	await _frames(4)
	return {"ok": said.contains(says) and not popped and alone and _wc().card_kind() == kind and far > off_m, "text": _card_text(), "from": from,
		"detail": "prompt '%s', set out %.0f m off, alone %s, opened by itself %s, card '%s', state '%s', pending %s" % [said, far, str(alone), str(popped), _wc().card_kind(), m.state, str(_wc().pending())]}


## The enemy's envoy with the terms of peace.
func _envoy(gate: String) -> void:
	var r := await _hear_person("terms", "Hear the envoy")
	_ok(gate, "ENVOY: their envoy walks up to the ruler, and the interact key opens the terms", bool(r.ok), String(r.detail))


func _wc() -> ValleyWarCampaign:
	return ValleyWarCampaign.of(v)


func _told(kind: String) -> Array:
	return _wc().log_lines.filter(func(l: Dictionary) -> bool: return String(l.kind) == kind)


func _pol() -> Dictionary:
	return v.session.directive_desk().realm_state(v.local_slot)


func _treasury() -> int:
	return int(float(_pol().get("treasury", 0.0)))


func _hour() -> int:
	return int(posmod(int(v.session.chronicle.call(&"get_tick")), 1440) / 60)


## Waits in the common room an hour at a time until `pred` holds or `cap` hours pass; the campaign's card, when one
## opens, is left open for the caller.
func _hours_until(pred: Callable, cap: int) -> int:
	for h in cap:
		if bool(pred.call()):
			return h
		await _flagon("wait_hour")
		for _i in 90:                       # the hour passes over some frames, and what it brings asks after that
			await _frames(1)
			if _wc().is_card_open() or bool(pred.call()):
				break
		if bool(pred.call()):
			return h + 1
	return cap


func _declare(gate: String, strongest := false, near := false) -> Dictionary:
	await _decrees_page()
	var ids := _card_ids()
	var wars: Array = Array(ids).filter(func(id: String) -> bool: return id.begins_with("decree_declare_war:"))
	var rows := v.session.directive_desk().options(v.local_slot)
	_ok(gate, "the map table's decrees page has a row of war for each bordering realm", not wars.is_empty() and wars.size() == rows.filter(func(o: Dictionary) -> bool: return String(o.id).begins_with("declare_war:")).size(), str(wars.size()))
	wars = wars.filter(func(id: String) -> bool: return rows.any(func(o: Dictionary) -> bool: return "decree_" + String(o.id) == id and bool(o.enabled)))
	if wars.is_empty():
		return {}
	if near:                                     # a war one can ride to: its town a place of this country
		wars = wars.filter(func(id: String) -> bool: return _wc().in_reach(int(id.get_slice(":", 1))))
		if wars.is_empty():
			return {}
	if strongest:                                # the card's own number: who calls out the most men
		var ch0: Object = v.session.chronicle
		var men := {}
		for t: Dictionary in DirectiveDesk.targets_of(ch0, v.session.directive_desk().person_of(v.local_slot)):
			men["decree_declare_war:%d" % int(t.settlement)] = int(t.enemy_levy)
		wars.sort_custom(func(a: String, b: String) -> bool: return int(men.get(a, 0)) > int(men.get(b, 0)))
	var row: Dictionary = rows.filter(func(o: Dictionary) -> bool: return String(o.id) == String(wars[0]).trim_prefix("decree_"))[0]
	var hint := String(row.get("hint", ""))
	_ok(gate, "PRICE: the war row names its price in numbers before the click", hint.contains("from the treasury now") and hint.contains("a week") and (hint.contains("calls out about") or hint.contains("in the field already")), hint)
	var t0 := _treasury()
	await _click(String(wars[0]))
	var pol := _pol()
	_ok(gate, "declared: at war, the host raised and paid", int(pol.get("wars", 0)) == 1 and int(pol.get("army_troops", 0)) > 0 and _treasury() < t0,
		"wars %s troops %s treasury %d -> %d" % [str(pol.get("wars")), str(pol.get("army_troops")), t0, _treasury()])
	# the second war, refused for its cost, with the numbers
	var rows2 := v.session.directive_desk().options(v.local_slot)
	var second: Array = rows2.filter(func(o: Dictionary) -> bool: return String(o.id).begins_with("declare_war:") and String(o.id) != String(wars[0]).trim_prefix("decree_"))
	var refused := second.filter(func(o: Dictionary) -> bool: return String(o.get("reason", "")) == "cant_feed")
	_ok(gate, "COST: a second war is refused while the treasury cannot keep two hosts, in numbers",
		_feed_rule_holds(second),
		String(refused[0].reason_text) if not refused.is_empty() else str(second.map(func(o: Dictionary) -> String: return String(o.get("reason", "")))))
	await _close_cards()
	await _frames(10)
	var ch: Object = v.session.chronicle
	var vr := int(pol.get("faction", 0))
	var enemy := 0
	var enemy_army := 0
	for r: Dictionary in ch.call(&"get_realms"):
		if int(r.id) == vr and not Array(r.get("enemies", PackedInt64Array())).is_empty():
			enemy = int(Array(r.enemies)[0])
	for r2: Dictionary in ch.call(&"get_realms"):
		if int(r2.id) == enemy:
			enemy_army = int(r2.get("army", 0))
	_ok(gate, "their realm answers in arms at once", enemy_army != 0, "enemy %d army %d" % [enemy, enemy_army])
	var decl := _told("declared")
	_ok(gate, "the town is told when the host marches and what the war costs a day", decl.size() == 1 and String(decl[0].text).contains("08:00") and String(decl[0].text).contains("a day"),
		String(decl[0].text) if not decl.is_empty() else "nothing told")
	return {"enemy": enemy, "enemy_army": enemy_army, "treasury0": t0, "realm": vr}


## In another realm of the settings (docs/cloud/u/PRESETS.md) a treasury of 110,000 may keep two hosts, and a pact may bind the rest: there
## each war that no pact forbids is refused for its cost, with the numbers, exactly when the treasury is short of the Chronicle's own sum.
func _feed_rule_holds(second: Array) -> bool:
	var short := {}
	for t: Dictionary in DirectiveDesk.targets_of(v.session.chronicle, v.session.directive_desk().person_of(v.local_slot)):
		short["declare_war:%d" % int(t.settlement)] = int(t.feed_need) > int(t.treasury)
	return second.all(func(o: Dictionary) -> bool:
		return String(o.reason) in ["pacted", "at_war"] or (String(o.reason) == "cant_feed" and String(o.reason_text).contains("coin")) == bool(short[String(o.id)]))


# ------------------------------------------------------------------ the three journeys

## One journey alone: the CI rows of their own (test_war_<journey>.gd) name it, or U_WAR_ONLY; "" plays them all.
func _only() -> String:
	return OS.get_environment("U_WAR_ONLY")


func _run() -> void:
	print("== a declared war that happens: march and win, stay and win, stay and lose ==")
	var only := _only()                       # march | stay | recall | lose | walls
	if only == "" or only == "march":
		await _journey_march()
	if only == "" or only == "stay":
		await _journey_stay()
	if only == "" or only == "recall":
		await _journey_recall()
	if only == "" or only == "lose":
		await _journey_lose()
	if only == "" or only == "walls":
		await _journey_walls()
	print("war_campaign_journey: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)


func _journey_march() -> void:
	print("-- MARCH")
	if not await _boot("march", "", WW.crown_where("", "great", WW.long_road, 14)):
		_ok("MARCH", "New Journey boots the valley", false)
		return
	var d := await _declare("MARCH")
	if d.is_empty():
		await _quit_journey()
		return
	var got := await _pledge()
	_ok("MARCH", "the muster rail's card takes the pledge to march", got.begins_with("march:") and got != "march:0", got)
	for _i in 900:                                    # told at the next game minute
		await _frames(1)
		if not _told("pledge").is_empty():
			break
	_ok("MARCH", "the campaign says when and where to be", not _told("pledge").is_empty(), str(_told("pledge")))
	# F5 / F9 in mid-war
	await _press(&"quick_save")
	await _frames(4)
	await _press(&"quick_load")
	await _frames(20)
	var pol := _pol()
	_ok("SAVE", "after F5/F9 in mid-war the war, the host and the pledge are there",
		int(pol.get("wars", 0)) == 1 and int(pol.get("army_troops", 0)) > 0 and int(ValleyBattle.of(v).marching.get(v.local_slot, 0)) != 0,
		"wars %s troops %s marching %s" % [str(pol.get("wars")), str(pol.get("army_troops")), str(ValleyBattle.of(v).marching)])
	await _frames(10)
	_ok("SAVE", "nothing is told twice after the load (the war's own log is saved)", _wc().slot_state(v.local_slot)["told"].has("decl|%d|%d|%d" % [int(d.realm), int(d.enemy), _war_since(int(d.realm), int(d.enemy))]),
		str((_wc().slot_state(v.local_slot)["told"] as Dictionary).keys()))
	# the night
	var slept := await _flagon("sleep")
	_ok("MARCH", "a night at the Flagon", slept and _hour() == 7, "hour %d" % _hour())
	_ok("ASLEEP", "no battle opened around the sleeper, and the hosts are still at home at 07:00", not ValleyBattle.of(v).is_active() and _told("marched").is_empty())
	await _close_cards()
	var waited := await _hours_until(func() -> bool: return _wc().card_kind() == "march", 3)
	_ok("MARCH", "at 08:00 the host marches out and asks the pledged player to fall in", _wc().card_kind() == "march" and not _told("marched").is_empty(),
		"after %d h; card '%s'; told %s" % [waited, _wc().card_kind(), str(_told("marched"))])
	var card := _card_text()
	_ok("MARCH", "the march card names both hosts and the war's daily cost", card.contains("men") and card.contains("coin a day"), card.left(300))
	await _click("march_now")
	var vb := ValleyBattle.of(v)
	for _i in 2400:
		await _frames(1)
		if vb.is_active():
			break
	_ok("MARCH", "on the march the hours pass and the battle opens around the player", vb.is_active(),
		"told %s" % str(_wc().log_lines.map(func(l: Dictionary) -> String: return String(l.kind))))
	var sky := ValleyOrientation.visible_minute(v)
	_ok("MARCH", "the sky's hour goes with the Chronicle's on the road", absi(sky - int(v.session.chronicle.call(&"get_tick"))) <= 62 and sky / 60 % 24 >= 9, "sky %02d:%02d, Chronicle %02d:%02d" % [
		sky / 60 % 24, sky % 60, int(v.session.chronicle.call(&"get_tick")) / 60 % 24, int(v.session.chronicle.call(&"get_tick")) % 60])
	await _one_clock("at the first blow")
	await _press(&"warband_charge")
	var t_end := Time.get_ticks_msec() + 240000
	while vb.is_active() and Time.get_ticks_msec() < t_end:
		await _frames(10)
	var last: Dictionary = vb.history.back() if not vb.history.is_empty() else {}
	_ok("BATTLE", "the battle is fought to its end and the Chronicle takes it", not vb.is_active() and bool(last.get("ok", false)), str(last).left(300))
	_ok("BATTLE", "the player's part is counted within his standing (WarTip)", (last.get("tip", {}) as Dictionary).has("cap"), str(last.get("tip", {})))
	await _one_clock("after the battle")
	await _envoy("TERMS")
	_ok("TERMS", "after the battle won, their envoy sues for peace on a card", _wc().card_kind() == "terms", "card '%s' pending %s" % [_wc().card_kind(), str(_wc().pending())])
	var ids := _card_ids()
	var take: Array = Array(ids).filter(func(id: String) -> bool: return id.begins_with("terms_take_tribute:"))
	_ok("TERMS", "the card offers a tribute in coin and to fight on", not take.is_empty() and ids.has("fight_on"), str(ids))
	var t0 := _treasury()
	var amount := 0
	for o: Dictionary in v.session.directive_desk().terms_options(v.local_slot):
		if not take.is_empty() and String(o.id) == String(take[0]):
			amount = int(o.amount)
	if not take.is_empty():
		await _click(String(take[0]))
	await _frames(20)
	_ok("PEACE", "peace: no war, and the tribute is in the treasury", int(_pol().get("wars", 0)) == 0 and amount > 0 and _treasury() >= t0 + amount - 200,
		"treasury %d -> %d, tribute %d" % [t0, _treasury(), amount])
	await _one_clock("after the terms")
	var peace := _told("peace")
	_ok("PEACE", "the town is told what the war cost, the levy's hire included, from the declaration to the peace",
		not peace.is_empty() and String(peace[0].text).contains("from %d to" % int(d.treasury0)), "before the decree %d: %s" % [int(d.treasury0), str(peace)])
	var board: Array = v.session.quest_board.get(&"proclamations")
	_ok("PEACE", "the notice board carries the war's news", board.any(func(p: Dictionary) -> bool: return String(p.get("text", "")).contains("Peace with")))
	await _quit_journey()


## Sky and Chronicle are one clock (QA ROWS_1, lead 2026-12-23): what the sky shows is the Chronicle's minute and what the living
## clock still owes it, never more. An order that ran the Chronicle on is owed back to the sky. Planted fault: without the
## `_pending_minutes` line of LivingClock.pump's external move, the battle's and the terms' orders each leave a gap here.
func _one_clock(where: String) -> void:
	await _frames(3)
	var t := int(v.session.chronicle.call(&"get_tick"))
	var owed := (v.living_clock as LivingClock).pending_minutes()
	var sky := ValleyOrientation.visible_minute(v)
	# Three whole-minute roundings meet here (the sky's minute when an order settled the clock, the sky's minute and the
	# Chronicle's tick now), each worth up to one: 3.0 is no drift. The fault this row was made for was 40 to 61 minutes.
	_ok("CLOCK", "sky and Chronicle are one clock " + where, absf(float(sky - t) - owed) <= 3.0, "sky %02d:%02d, Chronicle %02d:%02d, owed %.1f min" % [
		posmod(sky, 1440) / 60, posmod(sky, 60), posmod(t, 1440) / 60, posmod(t, 60), owed])


func _war_since(vr: int, enemy: int) -> int:
	for r: Dictionary in v.session.chronicle.call(&"get_realms"):
		if int(r.id) == vr:
			var en: Array = Array(r.get("enemies", PackedInt64Array()))
			var ws: Array = Array(r.get("war_since", PackedInt64Array()))
			var i := en.find(enemy)
			return int(ws[i]) if i >= 0 and i < ws.size() else 0
	return 0


func _journey_stay() -> void:
	print("-- STAY")
	if not await _boot("stay"):
		_ok("STAY", "New Journey boots the valley", false)
		return
	if (await _declare("STAY")).is_empty():
		await _quit_journey()
		return
	if await _envoys("STAY"):
		var before := _card_text()
		# The autosave's own path, with the card open (F5 is shut under a card).
		var sv: Dictionary = v.action_quick_save(true)
		var ld: Dictionary = v.action_quick_load(true)
		for _i in 300:
			await _frames(1)
			if _wc().card_kind() == "answer":
				break
		_ok("SAVE", "a campaign card open at the save is asked again after the load, in the same words", bool(sv.get("ok", false)) and bool(ld.get("ok", false))
			and _wc().card_kind() == "answer" and _card_text() == before, "card '%s'" % _wc().card_kind())
		await _click("stand")
	# Pledged, but never falling in: he stays at the inn and closes the march card each time. No battle opens there.
	var pledged := await _pledge()
	await _flagon("sleep")
	await _close_cards()
	var asked := false
	var h := 0
	while h < 30 and _told("battle").is_empty() and not ValleyBattle.of(v).is_active():
		await _flagon("wait_hour")
		await _frames(10)
		asked = asked or _wc().card_kind() == "march"
		if _wc().card_kind() == "march":
			await _close_cards()
		h += 1
	_ok("ASLEEP", "pledged but never on the road: the hosts fight without him, and no battle opens around the inn",
		pledged.begins_with("march:") and asked and not ValleyBattle.of(v).is_active() and ValleyBattle.of(v).history.is_empty() and not _told("battle").is_empty(),
		"pledge '%s', asked %s, battles here %d" % [pledged, asked, ValleyBattle.of(v).history.size()])
	_ok("STAY", "at the march the neighbours stand with the enemy, as the envoys said", not _told("answered").is_empty(), str(_told("answered")))
	_ok("STAY", "scouts warn the town before the hosts meet", not _told("warning").is_empty(), str(_told("warning")))
	_ok("STAY", "the battle fought without the player reaches the town as news", not _told("battle").is_empty(), "after %d h: %s" % [h, str(_told("battle"))])
	await _hear("STAY")
	await _envoy("STAY")
	_ok("STAY", "ONE AT A TIME: the envoy waits until the runner is heard and gone, and brings the terms", _wc().card_kind() == "terms", "card '%s'" % _wc().card_kind())
	await _click("fight_on")
	_ok("STAY", "Fight on: the war goes on", int(_pol().get("wars", 0)) == 1 and not _told("fight_on").is_empty())
	await _decrees_page()
	var tids: Array = Array(_card_ids()).filter(func(id: String) -> bool: return id.begins_with("decree_terms_"))
	_ok("STAY", "the map table's decrees page offers the terms too", not tids.is_empty(), str(_card_ids()))
	var t0 := _treasury()
	if not tids.is_empty():
		await _click(String(tids[0]))
	print("  the court's answer: %s" % str(v.session.directive_desk().last_result(v.local_slot)).left(400))
	await _close_cards()
	await _frames(20)
	_ok("STAY", "peace made at the table; the treasury moved by its terms", int(_pol().get("wars", 0)) == 0, "treasury %d -> %d (%s)" % [t0, _treasury(), String(tids[0]) if not tids.is_empty() else "-"])
	await _quit_journey()


## The envoys' card, an hour or so after the declaration: names and numbers, before the war is certain.
func _envoys(gate: String) -> bool:
	await _hours_until(func() -> bool: return _wc().card_kind() == "answer", 4)
	var told := _told("envoys")
	var names := 0
	var wars: Array = v.session.directive_desk().wars(v.local_slot)
	for a: Dictionary in (wars[0].get("answer", []) if not wars.is_empty() else []):
		if _card_text().contains(String(a.realm_name)):
			names += 1
	_ok(gate, "ENVOYS: before the war is certain a card names each neighbour that will answer, with its men", _wc().card_kind() == "answer" and names > 0 and not told.is_empty(),
		"named %d; %s" % [names, _card_text().left(420)])
	return _wc().card_kind() == "answer"


func _journey_recall() -> void:
	print("-- RECALL")
	if not await _boot("recall"):
		_ok("RECALL", "New Journey boots the valley", false)
		return
	if (await _declare("RECALL")).is_empty():
		await _quit_journey()
		return
	await _frames(90)
	var war: Array = v.session.quest_log.tasks(v.local_slot).filter(func(t: Dictionary) -> bool: return String(t["quest_id"]).begins_with("word_war_"))      # cloud W: one standard for every quest
	_ok("RECALL", "a war of his own stands in his journal: against whom, that it is his, and when the hosts march", war.size() == 1 and String(war[0]["why"]).begins_with("You made this war") and int(war[0]["due"]) >= 0
		and int(war[0]["due_hour"]) == 8 and String(war[0]["if_late"]) != "", str(war))
	var leg0 := float(_pol().get("legitimacy", 0.0))
	if await _envoys("RECALL"):
		var got := await _click("terms_recall_war:")
		await _frames(20)
		print("  clicked '%s': %s" % [got, str(v.session.directive_desk().last_result(v.local_slot)).left(400)])
	_ok("RECALL", "the heralds are called back: no war, and the crown's standing pays", int(_pol().get("wars", 0)) == 0 and float(_pol().get("legitimacy", 0.0)) < leg0,
		"wars %s, legitimacy %.3f -> %.3f" % [str(_pol().get("wars")), leg0, float(_pol().get("legitimacy", 0.0))])
	await _frames(90)
	_ok("RECALL", "and it is closed there when there is peace", not war.is_empty() and String(v.session.quest_log.accepted_entry(v.local_slot, String(war[0]["quest_id"])).get("status", "")) == "completed")
	await _quit_journey()


## Declares war on the strongest realm the map table offers (a beset crown's neighbour), and stays at home until the
## battle is over. True when it was lost.
func _lose_a_battle(gate: String) -> bool:
	var d := await _declare(gate, true)
	if d.is_empty():
		return false
	await _flagon("sleep")
	await _close_cards()
	var vb := ValleyBattle.of(v)
	await _hours_until(func() -> bool: return not _told("battle").is_empty() or vb.is_active() or not vb.history.is_empty(), 30)
	if _told("battle").is_empty() and (vb.is_active() or not vb.history.is_empty()):   # they met before his own door: he sees it, no runner
		var t_end := Time.get_ticks_msec() + 180000
		while vb.is_active() and Time.get_ticks_msec() < t_end:
			await _frames(10)
		await _frames(30)
		var h: Dictionary = vb.history.back() if not vb.history.is_empty() else {}
		_ok(gate, "with no setup, by the crown chosen on New Journey: the battle before his own door is lost, and the end is told there",
			String(h.get("outcome", "")) == "theirs" and not String(h.get("text", "")).is_empty(), str(h).left(400))
		await _close_cards()
		return String(h.get("outcome", "")) == "theirs"
	_ok(gate, "with no setup, by the crown chosen on New Journey: the battle is lost, and the town hears it",
		not _told("battle").is_empty() and String(_told("battle")[0].text).contains("beaten"), str(_told("battle")))
	if not _told("battle").is_empty():
		await _hear(gate)
	return not _told("battle").is_empty()


func _journey_lose() -> void:
	print("-- LOSE")
	if not await _boot("lose", "beset"):
		_ok("LOSE", "New Journey boots the valley", false)
		return
	var leg0 := float(_pol().get("legitimacy", 0.0))
	if not await _lose_a_battle("LOSE"):
		await _quit_journey()
		return
	await _envoy("LOSE")
	var ids := _card_ids()
	_ok("LOSE", "their herald names the price of peace: a tribute to pay", Array(ids).any(func(id: String) -> bool: return id.begins_with("terms_pay_tribute:")) and _card_text().contains("names its terms"), str(ids))
	var t0 := _treasury()
	await _click("terms_pay_tribute:")
	await _frames(20)
	_ok("LOSE", "peace bought: the treasury pays, the crown's standing falls, the reign goes on", int(_pol().get("wars", 0)) == 0 and _treasury() < t0
		and float(_pol().get("legitimacy", 0.0)) < leg0 and _is_ruler(), "treasury %d -> %d, legitimacy %.3f -> %.3f" % [t0, _treasury(), leg0, float(_pol().get("legitimacy", 0.0))])
	await _quit_journey()


func _is_ruler() -> bool:
	var me := v.session.directive_desk().person_of(v.local_slot)
	for r: Dictionary in v.session.chronicle.call(&"get_realms"):
		if int(r.leader) == me and bool(r.alive):
			return true
	return false


## A day at the inn as a player spends it: the common room until dusk (by day the room is shut), then the night. True when
## the Chronicle's clock moved on.
func _day_and_night() -> bool:
	var t0 := int(v.session.chronicle.call(&"get_tick"))
	if not await _flagon("sleep"):
		if _wc().card_kind() in ["dictated", "fallen"]:
			return true                           # the war came to its end while he waited for his bed: the card is read first
		await _flagon("wait_dusk")
		await _frames(6)
		if _wc().card_kind() == "dictated" or _wc().card_kind() == "fallen":
			return true                           # the war came to its end in the day: the card is read first
		await _close_cards()                      # a campaign card that came in the day: "Fight on"
		await _flagon("sleep")
	return int(v.session.chronicle.call(&"get_tick")) > t0


func _journey_walls() -> void:
	print("-- WALLS")
	if not await _boot("walls", "beset"):
		_ok("WALLS", "New Journey boots the valley", false)
		return
	if not await _lose_a_battle("WALLS"):
		await _quit_journey()
		return
	var nights := 0
	while nights < 45 and _told("dictated").is_empty() and int(_pol().get("wars", 0)) > 0:
		await _close_cards()                          # a terms card closed is "Fight on"
		await _day_and_night()
		nights += 1
		await _frames(10)
	_ok("WALLS", "the victor stands under the walls and dictates a peace", not _told("dictated").is_empty(), "after %d nights: %s" % [nights, str(_told("dictated"))])
	for _i in 300:
		await _frames(1)
		if _wc().card_kind() == "dictated":
			break
	_ok("WALLS", "a card says what was taken, and the crown is still the player's", _wc().card_kind() == "dictated" and _is_ruler() and int(_pol().get("wars", 0)) == 0, _card_text().left(400))
	await _click("go_on")
	# The same crown, war after war, until nothing is left to buy a peace with: the realm falls and the life goes on.
	var wars_lost := 1
	var spent := 0
	while wars_lost < 12 and _told("fallen").is_empty() and spent < 160:
		await _close_cards()
		var targets: Array = v.session.directive_desk().options(v.local_slot).filter(func(o: Dictionary) -> bool: return String(o.id).begins_with("declare_war:") and bool(o.enabled))
		if int(_pol().get("wars", 0)) == 0:
			if targets.is_empty():
				print("  no war left to declare: rules %s; %s" % [str(_is_ruler()), str(v.session.directive_desk().options(v.local_slot).map(func(o: Dictionary) -> String: return "%s:%s" % [o.id, o.reason]))])
				break
			await _decrees_page()
			await _click("decree_" + String(targets[0].id))
			await _close_cards()
			wars_lost += 1
		var before := _told("dictated").size()
		while spent < 160 and _told("dictated").size() == before and _told("fallen").is_empty() and int(_pol().get("wars", 0)) > 0:
			await _close_cards()
			await _day_and_night()
			spent += 1
			await _frames(10)
			if spent % 20 == 0:             # what a war that will not end stands on
				var w1: Dictionary = _wc().read_world()
				for wr: Dictionary in w1.get("wars", []):
					var sieges: Array[String] = []
					for t: Dictionary in (w1.setl as Dictionary).values():
						if int(t.get("besieger", 0)) != 0 and (int(t.owner) == int(w1.realm) or int(t.owner) == int(wr.enemy)):
							sieges.append("%s %.3f by %d" % [String(t.name), float(t.get("siege_progress", 0.0)), int(t.besieger)])
					print("  night %d: %s, ours %s, theirs %s, won %d lost %d, sieges %s" % [spent, String(wr.enemy_name), str((w1.armies as Dictionary).get(int(w1.army), {})).left(260),
						str((w1.armies as Dictionary).get(int(wr.enemy_army), {})).left(260), int(wr.won), int(wr.lost), str(sieges)])
		print("  war %d: night %d, treasury %d, wars %s, last told %s" % [wars_lost, spent, _treasury(), str(_pol().get("wars", 0)), str(_wc().log_lines.back()).left(260)])
	if _told("fallen").is_empty():       # a reign that would not end: what the town was told, for whoever looks for the cause
		for l: Dictionary in _wc().log_lines.slice(-60):
			print("  told day %d %s: %s" % [int(l.t) / 1440, String(l.kind), String(l.text).left(220)])
	var me := v.session.directive_desk().person_of(v.local_slot)
	print("  the one who ruled: %s" % str((v.session.chronicle.call(&"get_notables", 0) as Array).filter(func(n: Dictionary) -> bool: return int(n.id) == me)).left(300))
	_ok("FALL", "a realm with nothing left falls, and the town hears whose it is now", not _told("fallen").is_empty(), "after %d wars, %d more nights: %s" % [wars_lost, spent, str(_told("fallen"))])
	for _i in 300:
		await _frames(1)
		if _wc().card_kind() == "fallen":
			break
	_ok("FALL", "a card says the crown is gone", _wc().card_kind() == "fallen", _card_text().left(400))
	await _click("go_on")
	await _close_cards()
	var h0 := int(v.session.chronicle.call(&"get_tick"))
	var slept := await _day_and_night()
	var alive := false
	for pl: Dictionary in v.session.chronicle.call(&"players"):
		alive = alive or (int(pl.get("slot", -1)) == v.local_slot and bool(pl.get("active", false)))
	alive = alive and (v.session.chronicle.call(&"get_notables", 0) as Array).any(func(n: Dictionary) -> bool: return int(n.id) == me)
	_ok("FALL", "the life goes on without a crown: he sleeps, wakes and walks, and no longer rules", slept and alive and not _is_ruler() and int(v.session.chronicle.call(&"get_tick")) > h0)
	await _quit_journey()
