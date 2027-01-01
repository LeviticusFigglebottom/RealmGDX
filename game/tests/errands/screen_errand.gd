extends SceneTree
## One errand, taken and followed by somebody who knows nothing but the screen (SPEC_LEDGER S32; the lead, 30 December). A journey
## from New Journey by keys; he gets an errand of the kind `kind`, and from then on he reads only: the line under the sky, the mark
## on the compass, the journal's page, the prompt, the rows of a card or a talk. Every step is printed with the game's clock.
##   godot --headless --path game --script res://tests/errands/screen_errand.gd -- kind=town [seed=11] [preset=dark_age] [max_min=14] [pick=0] [mouse=1]
##   kind   town | shortage | story[:line] | hamlet | wish | plea[:situation kind] | asked[:errand] | giver:<resident> | muster | below | line:<great line>
##   then=<great line>  the errand done, he lives on: the great line that comes of it has to come to him by itself within eight days, its asker
##          has to say that it is because of the errand, and he follows that one, too, to its end and nine days after (small grown into large)
##   pick   which of the ways open to him he takes, when several are as good (0: the first)
## What of the code it uses beyond the screen: which notice is of which kind, to get one of the kind; the errand's state, to know
## that it is over. Prints "ERRAND <kind> ENDED|LOST|LATE|NEVER GOT" and leaves with 0 when it ended, 1 when it did not, 3 when he got none.

const HL := preload("res://tests/hamlets/hamlet_play_lib.gd")
const QuestGoal := preload("res://quests/quest_goal.gd")
const Reader := preload("res://tests/errands/screen_reader.gd")

var p: HL
var opt := {"kind": "town", "seed": "11", "preset": "dark_age", "max_min": "14", "pick": "0"}
var qid := ""
var title := ""
var told := ""                   # all he has been told of it: the notice, the journal's page
var pressed := {}
var stands := {}                 # line -> [first tick, times he went for it]
var losses: Array[String] = []
var clicks := [0, 0]              # mouse=1: buttons the pointer pressed, buttons it did not reach
var t_took := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_begin_with()
	for a: String in OS.get_cmdline_user_args():
		if a == "planted":                                  # the board, the line and the stalls as they were on 30 December: he must fail
			ValleyErrands.planted_notice_line = true
			QuestGoal.planted_any_goods = true
			ValleyDeedsPresenter.planted_no_errand_goods = true
			ValleyDeedsPresenter.planted_deaf_counter = true
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	_run.call_deferred()


## A row of the card on the screen.
func _choose(id: String) -> void:
	var card: Control = p.v.hud_orchestrator.interaction_card
	for i in (card.call(&"choice_ids") as PackedStringArray).size():
		var b := card.call(&"choice_button_at", i) as Button
		if b != null and String(b.get_meta(&"choice_id", "")) == id and not b.disabled:
			await _click(b)
			return


## mouse=1: the pointer goes to the button through the window and the left button is pressed there, after the wheel where it is not in
## sight. What the mouse cannot reach is not done for him: it is written down, and he goes on without. Else as the other plays do.
func _click(b: Button) -> void:
	if String(opt.get("mouse", "0")) != "1":
		b.pressed.emit()
		return
	if root.content_scale_mode != Window.CONTENT_SCALE_MODE_CANVAS_ITEMS:      # headless the window has no size and the HUD takes the scale off: then nothing can be pointed at
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		await p.frames(6)
	var hit := [0]
	var name_ := b.text if b.text != "" else p.screen_words(b)
	var count := func() -> void: hit[0] += 1
	b.pressed.connect(count)
	for _i in 40:
		var box := b.get_parent()
		while box != null and not (box is ScrollContainer):
			box = box.get_parent()
		var mid := _on_screen(b, b.size * 0.5)
		if box == null or Rect2(_on_screen(box as Control, Vector2.ZERO), _on_screen(box as Control, (box as Control).size) - _on_screen(box as Control, Vector2.ZERO)).has_point(mid):
			break
		var by := _on_screen(box as Control, (box as Control).size * 0.5)
		await _mouse(by, MOUSE_BUTTON_WHEEL_DOWN if mid.y > by.y else MOUSE_BUTTON_WHEEL_UP)
	var at := _on_screen(b, b.size * 0.5)
	var seen := root.get_visible_rect().has_point(at)
	await _mouse(at, MOUSE_BUTTON_LEFT)
	if is_instance_valid(b) and b.pressed.is_connected(count):
		b.pressed.disconnect(count)
	clicks[0 if hit[0] == 1 else 1] += 1
	if hit[0] != 1:
		_lost("the mouse at %s %s '%s' and it was pressed %d times; under it: %s" % [at, "on" if seen else "outside the window for", name_.replace("\n", " ").left(60), hit[0], root.gui_get_hovered_control()])


static func _on_screen(c: Control, local: Vector2) -> Vector2:
	return c.get_global_transform_with_canvas() * local


func _mouse(at: Vector2, button: MouseButton) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	root.push_input(mv, true)
	await p.frames(2)
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down and button == MOUSE_BUTTON_LEFT else 0
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)
		await p.frames(2)


## For the test that plays one of them (test_errands_by_screen.gd).
func _begin_with() -> void:
	pass


func _say(what: String, more := "") -> void:
	print("  %s (%04.1f) %s%s" % [p.clock_str(), WildEncounters.hour_of(p.v), what, "" if more == "" else "  {%s}" % more.replace("\n", " ").left(420)])


func _lost(why: String) -> void:
	losses.append("%s %s" % [p.clock_str(), why])
	_say("LOST: " + why)


func _entry() -> Dictionary:
	return p.v.session.quest_log.get_entry(p.v.local_slot, qid)


func _run() -> void:
	p = HL.new(self, "screen_%s_%s" % [String(opt.kind).replace(":", "_"), opt.seed])
	var code := 3
	if await p.boot(int(opt.seed), "", KEY_1, true, String(opt.preset)):
		ValleyOrientation.of(p.v).choose("skip")
		await p.close_all()
		await p.idle(2.0)
		if await _obtain():
			t_took = p.chron()
			title = String(_entry().get("title", ""))
			code = 0 if await _follow() else 1
			if code == 0 and opt.has("then"):
				code = 0 if await _grown(String(opt.then)) else 1
			if code == 0 and (String(opt.kind).begins_with("line:") or opt.has("then")):
				await _afterwards()
	var how := "NEVER GOT" if code == 3 else ("ENDED" if code == 0 else ("LATE" if String(_entry().get("status", "active")) != "active" else "LOST"))
	print("ERRAND %s %s '%s' seed %s %s: %d min of the clock, status %s, '%s'" % [opt.kind, how, title, opt.seed, opt.preset, p.chron() - t_took, _entry().get("status", "-") if qid != "" else "-", String(_entry().get("outcome_note", "")).left(200) if qid != "" else ""])
	if String(opt.get("mouse", "0")) == "1":
		print("MOUSE pressed %d, did not reach %d" % clicks)
	for g: String in stands:
		print("  stood %5d min, gone for %d times: %s" % [stands[g][1], stands[g][2], g])
	for l: String in losses:
		print("  lost: " + l)
	var errs: Array = (p.trap.lines as Array).filter(func(l: String) -> bool: return l.contains(".gd"))
	print("  script errors: %d %s" % [errs.size(), str(errs.slice(0, 3))])
	await p.finish()
	quit(code)


# ------------------------------------------------------------------ how he gets one

func _obtain() -> bool:
	var kind := String(opt.kind).get_slice(":", 0)
	var of_kind := String(opt.kind).get_slice(":", 1) if String(opt.kind).contains(":") else ""
	if kind == "line":                                   # a great line, begun by hand as if its asker had just told him (they come weeks in)
		var e := StoryEngine.of(p.v.session)
		await p.to_daytime(8.5, 16.0)
		if e.run_of(p.v.local_slot, of_kind).is_empty():
			e._begin_run(ValleyStories.snapshot(p.v.session), p.v.local_slot, of_kind, e.day)
		var run := e.run_of(p.v.local_slot, of_kind)
		run["state"] = "active"
		qid = "story:" + of_kind
		told = String(StoryEngine.line(of_kind).get("summary", ""))
		(ValleyLife.of(p.v).provider("stories") as ValleyStories).sync(p.v)
		await p.idle(1.0)
		_say("BEGUN BY HAND '%s'" % of_kind)
		return not _entry().is_empty()
	for _day in 9:
		await p.to_daytime(8.5, 18.0)
		if kind == "asked" or kind == "giver":
			if await _get_in_talk(kind, of_kind):
				return true
		elif await _get_from_board(kind, of_kind):
			return true
		await p.wait_for(["wait_dusk", "wait_dawn", "wait_hour"])
		await p.wait_for(["wait_dawn", "wait_hour"])
	return false


func _is_kind(n: Dictionary, kind: String, of_kind: String) -> bool:
	var id := String(n["quest_id"])
	match kind:
		"town":
			return id.begins_with(ValleyErrands.ERRAND_PREFIX + ValleyErrands.TOWN_PREFIX)
		"story":
			return id.begins_with("story:") and (of_kind == "" or id == "story:" + of_kind)
		"hamlet":
			return id.begins_with(HamletBook.QUEST) and (of_kind == "" or id.contains(of_kind))
		"wish":
			return String(n["source"]) == "wish"
		"muster", "below":
			return String(n["source"]) == kind or id.begins_with(AnySword.PREFIX if kind == "muster" else WaysDown.PREFIX)
	if not String(n["source"]) in ["chronicle", "m5"]:
		return false
	var sk := String(ValleyPleas.quest(p.v.session, id).get("situation_kind", ""))
	return sk == "shortage" if kind == "shortage" else (sk != "shortage" and (of_kind == "" or sk == of_kind))


func _get_from_board(kind: String, of_kind: String) -> bool:
	await p.go(ValleyDeeds.NOTICE_BOARD_POS, 2.0)
	await p.find_prompt(ValleyDeeds.NOTICE_BOARD_POS, "otice")
	await p.key(KEY_E)
	await p.frames(8)
	var on := p.card_enabled()
	var all := (p.v.session.quest_board as ValleyQuestBoard).notices(p.v.local_slot)
	_say("the board", str(all.map(func(n: Dictionary) -> String: return "%s [%s]" % [n["title"], n["quest_id"]])))
	for n: Dictionary in all:
		if on.has("accept:" + String(n["quest_id"])) and _is_kind(n, kind, of_kind):
			var before := {}
			for e: Dictionary in p.v.session.quest_log.get_entries(p.v.local_slot, "active"):
				before[String(e["quest_id"])] = true
			await _choose("accept:" + String(n["quest_id"]))
			await p.frames(8)
			var says := p.screen_words(p.card()) if p.card_open() else ""
			qid = String(n["quest_id"])
			for e: Dictionary in p.v.session.quest_log.get_entries(p.v.local_slot, "active"):
				if not before.has(String(e["quest_id"])) and _entry().is_empty():
					qid = String(e["quest_id"])
			told = "%s %s %s" % [n["title"], n["offer"], n["objective"]]
			_say("TOOK '%s' (%s), %s" % [n["title"], qid, n["clock"]], String(n["offer"]))
			_say("the card then", says)
			await p.close_all()
			return not _entry().is_empty()
	await p.close_all()
	return false


func _get_in_talk(kind: String, of_kind: String) -> bool:
	var book := p.v.session.quest_board.errand_book()
	var keys: Array = [of_kind] if kind == "giver" else book.asked_rows().filter(func(r: Dictionary) -> bool: return of_kind == "" or String(r["id"]) == of_kind).map(func(r: Dictionary) -> String: return String(r["giver"]))
	for k: String in keys:
		if not await _greet(k):
			continue
		var pn: DialoguePanel = ValleyTalk.of(p.v).panel
		_say("talk with %s" % k, pn.speech_text())
		var before := {}
		for e: Dictionary in p.v.session.quest_log.get_entries(p.v.local_slot, "active"):
			before[String(e["quest_id"])] = true
		for want: String in ([ValleyErrandTalk.PREFIX + "ask", ValleyErrandTalk.PREFIX + "take:"] if kind == "asked" else ["topic:work", "hook:accept"]):
			for b: Button in pn.choice_buttons():
				if String(b.get_meta(&"choice_id", "")).begins_with(want) and not b.disabled:
					var lb := b.text
					await _click(b)
					await p.frames(14)
					_say("he says '%s'" % lb, pn.speech_text() if pn.visible else "")
					told += " " + (pn.speech_text() if pn.visible else "")
					break
		await p.close_all()
		for e: Dictionary in p.v.session.quest_log.get_entries(p.v.local_slot, "active"):
			if not before.has(String(e["quest_id"])) and ValleyErrands.is_errand_quest(String(e["quest_id"])):
				qid = String(e["quest_id"])
				_say("TOOK '%s' (%s)" % [e["title"], qid])
				return true
	return false


func _greet(key: String) -> bool:
	for _t in 4:
		var a := p.v.ai_director.residents.agent(key)
		if a == null or not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]):
			return false
		await p.go(a.pos, 1.7)
		for _k in 6:
			a = p.v.ai_director.residents.agent(key)
			if p.pos().distance_to(a.pos) > 2.4:
				await p.walk_keys(a.pos, 1.6, 8.0)
			p.look_at(a.pos)
			await p.frames(4)
			if p.prompt().contains(String(a.speaker).get_slice(" ", 0)):
				await p.key(KEY_E)
				await p.frames(12)
				if ValleyTalk.of(p.v).is_open() and ValleyTalk.of(p.v).talking_key == key:
					return true
				await p.close_all()
	return false


# ------------------------------------------------------------------ how he reads

## The mark the compass draws, {} when it draws none.
func _mark() -> Dictionary:
	return p.v.hud.get(&"goal") as Dictionary


func _named(pr: String, g: String) -> bool:
	return Reader.shared(pr.get_slice("]", 1), g + " " + title + " " + String(_entry().get("objective", ""))) > 0


## The journal opened with J, his errand clicked, "Follow" clicked.
func _follow_in_journal() -> bool:
	await p.key(KEY_J)
	await p.frames(12)
	for n: Node in root.find_children("*", "", true, false):
		if n.has_method(&"pin_selected_quest") and n is CanvasItem and (n as CanvasItem).is_visible_in_tree():
			var ok: bool = n.call(&"select_entry_by_id", qid)
			if p.v.session.quest_log.get_pinned_quest_id(p.v.local_slot) != qid:
				ok = ok and bool(n.call(&"pin_selected_quest"))
			await p.frames(6)
			_say("the journal: he follows '%s' (%s)" % [title, ok])
			await p.close_all()
			return ok
	_say("the journal did not open")
	await p.close_all()
	return false


## Small into large, nothing by hand: the days pass, somebody asks for him, he goes there by the map's pin and says yes.
func _grown(lid: String) -> bool:
	var e := StoryEngine.of(p.v.session)
	var name_ := String(StoryEngine.line(lid)["title"])
	_say("THE SMALL MATTER IS DONE", str(ValleyStories.done_by(p.v.session)))
	for d in 8:
		await p.wait_for(["wait_dusk", "wait_dawn", "wait_hour"])
		await p.to_daytime(8.5, 16.0)
		var t := p.lead_named(name_)
		var toast: Variant = p.v.hud.get(&"_status_toast_lbl")
		_say("day %d after the small one: line '%s', lead '%s'" % [d + 1, p.goal(), String(e.slots[p.v.local_slot]["lead"])], "last told: " + (String(toast.text) if toast is Label else ""))
		if t.is_empty():
			continue
		var at := Vector3(float(t["x"]), 0.0, float(t["z"]))
		await p.go(at, 1.7)
		await p.find_prompt(at, String(t["label"]).get_slice(" asks", 0))
		await p.key(KEY_E)
		await p.frames(12)
		var him := e.why_him(p.v.local_slot, e.run_of(p.v.local_slot, lid))
		var says := p.screen_words(p.card()) if p.card_open() else ""
		_say("E on '%s'" % t["label"], says)
		if him == "" or not says.contains(him.left(30)):
			_lost("nobody says why it is him: '%s'" % him)
			return false
		title = name_
		qid = "story:" + lid
		told = String(StoryEngine.line(lid).get("summary", ""))
		await _answer(p.goal())
		await p.close_all()
		await p.idle(1.5)
		if _entry().is_empty():
			_lost("he said yes and it stands nowhere in the journal")
			return false
		return await _follow()
	_lost("eight days, and nothing came of it")
	return false


## What the town and the land show him of it in the nine days after: the line under the sky, what is told him, what stands there.
func _afterwards() -> void:
	var e := StoryEngine.of(p.v.session)
	var lid := qid.trim_prefix("story:")
	_say("THE END", str(e.run_of(p.v.local_slot, lid).get("ending", "")) + " | marks " + str(e.marks))
	var ev := int(p.v.session.chronicle.call(&"latest_event_id")) if p.v.session.chronicle.has_method(&"latest_event_id") else 0
	for d in 9:
		await p.wait_for(["wait_dawn", "wait_dusk", "wait_hour"])
		await p.to_daytime(9.0, 16.0)
		var toast: Variant = p.v.hud.get(&"_status_toast_lbl")
		_say("day %d after: line '%s'" % [d + 1, p.goal()], "last told: " + (String(toast.text) if toast is Label else ""))
		if d in [0, 4, 8]:
			await _greet("wendel_marsh")
			var tk := ValleyTalk.of(p.v)
			if tk != null and tk.is_open():
				_say("Wendel says", tk.panel.speech_text())
			await p.close_all()


# ------------------------------------------------------------------ how he goes about it

func _follow() -> bool:
	var end := Time.get_ticks_msec() + int(float(opt.max_min) * 60000.0)
	var same := 0
	var last := ""
	var rounds := 0
	while Time.get_ticks_msec() < end:
		await p.close_all()
		await p.idle(1.5)
		if p.v.player_actor.is_down():
			await p.idle(4.0)
			continue
		var e := _entry()
		if String(e.get("status", "")) != "active":
			return String(e.get("status", "")) == "completed"
		var tr := QuestGoal.tracked(p.v, p.v.local_slot)
		if String(tr.get("quest_id", "")) != qid:
			_say("the line speaks of something else: '%s'" % p.goal())
			if not await _follow_in_journal():
				_lost("the journal cannot follow it")
			await p.idle(1.5)
		var g := p.goal()
		rounds += 1
		var mk := _mark()
		if g != last:
			_say("LINE '%s'" % g, "journal: " + String(e.get("objective", "")))
			same = 0
		last = g
		same += 1
		var t0 := p.chron()
		if not Reader.now_fits(g, WildEncounters.hour_of(p.v)):
			_say("not now, he waits")
			await p.wait_for(["wait_dawn", "wait_hour"] if WildEncounters.hour_of(p.v) >= 18.0 or WildEncounters.hour_of(p.v) < 5.0 else ["wait_hour"])
		elif same > 6:
			_lost("the same words after six tries, he gives it up for some hours: '%s'" % g)
			await p.wait_for(["wait_dawn", "wait_dusk", "wait_hour"])
			same = 3
		else:
			await _go_for(g, mk)
			stands[g] = [t0, 0, 0] if not stands.has(g) else stands[g]
			stands[g][2] += 1
		if stands.has(g):
			stands[g][1] += p.chron() - t0
	_lost("the clock of the test ran out")
	return false


func _go_for(g: String, mk: Dictionary) -> void:
	if mk.is_empty():
		var low := g.to_lower()
		var to := Vector3.INF
		if low.contains("board"):
			to = ValleyDeeds.NOTICE_BOARD_POS
		elif low.contains("granary"):
			to = ValleyDeeds.GRANARY_POS
		if to == Vector3.INF:
			_lost("no mark on the compass, and no place he knows in the words: '%s'" % g)
			await p.wait_for(["wait_hour"])
			return
		_say("no mark; he knows the place from the words")
		mk = {"pos": to}
	for _i in 4:
		var at: Vector3 = mk["pos"]
		if p.prompt().contains("Step outside"):        # he stands in somebody's house: out by the door first
			await p.key(KEY_E)
			await p.frames(20)
		var far := Vector2(at.x - p.pos().x, at.z - p.pos().z).length()
		if far > 110.0 and not p.v._in_dungeon:
			_say("he walks, %d m" % roundi(far))
			await p.travel(at, 3.0, 240.0)
		else:
			await p.go(at, 1.7)
		await _hit_out()
		var now := _mark()                              # whoever it is may have walked on
		if now.is_empty():
			break
		mk = now
		if Vector2(now["pos"].x - p.pos().x, now["pos"].z - p.pos().z).length() < 2.6:
			break
	var at2: Vector3 = mk["pos"]
	p.look_at(at2)
	await p.frames(12)
	var pr := p.prompt()
	if not _named(pr, g):
		for k in 6:
			var a := TAU * float(k) / 6.0
			await p.walk_keys(at2 + Vector3(cos(a), 0, sin(a)) * 1.5, 0.5, 3.0)
			p.look_at(at2)
			await p.frames(8)
			if _named(p.prompt(), g):
				break
		pr = p.prompt() if _named(p.prompt(), g) or p.prompt() != "" else pr
	var off := Vector2(at2.x - p.pos().x, at2.z - p.pos().z).length()
	if pr == "":
		_lost("at the mark (%.1f m) and nothing to press" % off)
		await p.wait_for(["wait_hour"])
		return
	if not _named(pr, g):
		_say("the prompt names nothing of the line; he presses all the same", pr)
	var below: bool = p.v._in_dungeon
	await p.key(KEY_E)
	await p.frames(12)
	_say("E on '%s' (%.1f m off the mark)" % [pr, off])
	if below != p.v._in_dungeon or pr.contains("Go down"):
		await p.idle(4.0)
		_say("he is below" if p.v._in_dungeon else "he is above ground")
	await _answer(g)
	await _hit_out()


## What opened: he reads it and takes the row that has to do with what he is about.
func _answer(g: String) -> void:
	for _d in 9:
		if _d > 0:
			await p.idle(1.2)
			g = p.goal()                                   # what he has done may have changed the line: he glances up
		var rows_: Array = []                            # [id, words, button or null]
		var says := ""
		var tk := ValleyTalk.of(p.v)
		var st := SettlementTalk.of(p.v)
		if tk != null and tk.is_open():
			says = tk.panel.speech_text()
			for b: Button in tk.panel.choice_buttons():
				if not b.disabled:
					rows_.append([String(b.get_meta(&"choice_id", "")), b.text if b.text != "" else p.screen_words(b), b])
		elif st != null and st.is_open():
			says = st.panel.speech_text()
			for b: Button in st.panel.choice_buttons():
				if not b.disabled:
					rows_.append([String(b.get_meta(&"choice_id", "")), b.text if b.text != "" else p.screen_words(b), b])
		elif p.card_open():
			says = p.card_line()
			var on := p.card_enabled()
			for c: Dictionary in p.card_spec().get("choices", []):
				if on.has(String(c.get("id", ""))):
					rows_.append([String(c["id"]), String(c.get("text", "")) + " " + String(c.get("hint", "")), null])
		else:
			if _d == 0:
				_say("nothing opened", (p.v.hud.get(&"_status_toast_lbl").text if p.v.hud.get(&"_status_toast_lbl") != null else "") + " | the talk: %s %s" % [tk.talking_key, str(tk.get(&"last_response")).left(500)])
			return
		var about := "%s %s %s %s" % [g, title, _entry().get("objective", ""), told if p.card_open() else ""]
		var picked := Reader.choose(rows_, about, pressed.get(g, {}))
		var best: Array = picked[0]
		var score: int = picked[1]
		var words := rows_.map(func(r: Array) -> String: return String(r[1]).replace("\n", " ").left(70))
		if best.is_empty() or score < (0 if p.card_open() else 1):
			if _d == 0:
				_lost("nothing to say or choose about it. They say '%s', he may say %s" % [says.replace("\n", " ").left(260), str(words)])
			return
		var under: Dictionary = pressed.get_or_add(g, {})
		under[String(best[0])] = int(under.get(String(best[0]), 0)) + 1
		_say("reads", says)
		_say("chooses '%s' [%s] of %s" % [String(best[1]).replace("\n", " ").left(120), best[0], str(words)])
		if best[2] is Button:
			await _click(best[2] as Button)
		else:
			await _choose(String(best[0]))
		await p.frames(14)
		if String(_entry().get("status", "")) != "active":
			_say("and it is over", String(_entry().get("outcome_note", "")))
			return


## Somebody means him harm: cut until nobody does.
func _hit_out() -> void:
	var vp := ValleyLife.of(p.v).provider(ValleyPleas.NAME) as ValleyPleas
	for _i in 240:
		var foe := vp.fight_id() if vp != null else ""
		if foe == "" and String(_entry().get("situation_kind", "")) == "threat" and p.v.is_in_fight():
			foe = QuestGoal.CAPTAIN
		var t: Dictionary = p.v.combat_encounters.get_target_status(foe) if foe != "" else {}
		if t.is_empty() or not bool(t.get("alive", false)) or p.v.player_actor.is_down():
			return
		if _i == 0:
			_say("a fight with %s" % foe)
		if p.pos().distance_to(t["pos"]) > 1.9:
			await p.walk_keys(t["pos"], 1.6, 2.0)
		p.look_at(t["pos"])
		for down: bool in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = down
			Input.parse_input_event(ev)
			await p.frames(3)
		await p.frames(14)
