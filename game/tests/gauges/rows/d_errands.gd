extends SceneTree
## SP, the whole measure, rows D: why an errand taken is not ended (S32, S10, V87, A72, G126). A new player from New Journey, by keys
## and clicks (story_play_lib.gd, hamlet_play_lib.gd): he takes every notice the board offers, then goes for each by its pin on the map
## and by nothing else, reads the words at the bottom of the screen, presses E, chooses the first row that is no way out. Whoever is not
## there is asked for again after a wait by N, up to `tries` times a notice. Each notice gets one line at the end: ERRAND ...
##   godot --headless --path game --script res://tests/gauges/rows/d_errands.gd -- seed=11 preset=old_empire days=3 [plant=mute] [once=1]
## only=errand_town   takes no other notice than those whose id begins so
## once=1       he goes to each pin once, as the fun gauge's player does
## follow=compass   he pins the notice in his journal (the page's own pin, by its call) and goes where the compass, the sign and the map's
##              mark for the goal lead (QuestGoal), not where the map's list of pins says; the default, follow=marks, is the fun gauge's way
## plant=mute   he never chooses a row: no notice may be ended, so ER1 must be red
##   ER1 at least one notice ended   ER2 no script error   ER3 what is ended leaves the goal line and the map
## What the harness does that a player cannot: the seed is typed, the clicks press the button without the pointer, the walker sees walls.

const HL := preload("res://tests/hamlets/hamlet_play_lib.gd")
const AP := preload("res://tests/gauges/as_player.gd")
const CARD := preload("res://ui/kit/modal_card.gd")
const GOAL := preload("res://quests/quest_goal.gd")
const WHERE := preload("res://quests/quest_where.gd")
const OUT := ["close", "leave", "later", "no", "refuse", "cancel", "farewell", "story:leave", "back", "wait_hour", "decline", "not_now"]
const CRIMES := ["break_in", "steal", "lift", "rob", "raid", "resist", "bribe", "threat", "burn", "attack", "kill", "skim"]
const HOUSE := ["act:", "about:", "service:", "board:", "buy", "sell", "lease", "own:", "room", "bed", "laws"]      # what a house or a stall offers anybody: not his errand's business
const OURS := ["hamlet:", "errand:", "story:", "turn_in:", "say:", "plea"]
const TALK := ["topic:", "attitude:", "people:", "rumours:", "farewell", "trade", "gift", "arrest", "company", "court:", "bond", "teach", "bank", "round:"]

var p: HL
var opt := {"seed": "11", "preset": "", "days": "3", "plant": "", "once": "0", "tries": "5", "follow": "marks", "only": ""}
var log_ := {}            # quest id -> {title, source, taken, tries: [], end}
var used := {}            # card or person + row -> times chosen
var fails := 0
var stays: Array = []      # titles that stood on the goal line or the map after their end


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String, more: Variant = "") -> void:
	fails += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(more).left(900)])


func status(q: String) -> String:
	return String(p.v.session.quest_log.get_entry(p.v.local_slot, q).get("status", ""))


func hour() -> float:
	return posmod(p.chron(), 1440) / 60.0


## A build with a window asks this by itself (ValleyArrival), headless it does not: "I know these roads", by its number key.
func own_way() -> String:
	ValleyOrientation.of(p.v).ask_road_choice()
	await p.frames(20)
	if not ValleyOrientation.is_asking(p.v):
		return "not asked"
	var words: String = p.screen_words(ValleyOrientation.of(p.v)._choice)
	for _i in 20:
		await p.idle(0.6)
		if not ValleyOrientation.is_asking(p.v):
			break
		await p.key(KEY_2)
	await p.frames(20)
	return "%s => still asking %s, step '%s', goal '%s'" % [words, ValleyOrientation.is_asking(p.v), ValleyOrientation.of(p.v).current_step_id(), p.goal()]


func _run() -> void:
	p = HL.new(self, "derr%s%s" % [opt.seed, opt.preset])
	AP.before()
	CARD.force = true
	var up: bool = await p.boot(int(opt.seed), "", KEY_2, true, String(opt.preset))
	AP.after()
	_ok("ER0", up and AP.wrong(p.v) == "", "New Journey, a player's own", AP.wrong(p.v) if up else "")
	if not up:
		quit(1)
		return
	print("ROAD %s" % await own_way())
	await p.close_all()
	var d0: int = p.day()
	while p.day() < d0 + int(opt.days):
		var today: int = p.day()
		if hour() < 8.0:
			await p.to_daytime(8.0, 17.0)
		await board()
		await read_map()
		var todo: Array = log_.keys()
		if opt.follow == "compass":                    # what is in the town before what is a walk away
			todo.sort_custom(func(a: String, b: String) -> bool: return int(a.begins_with("hamlet")) < int(b.begins_with("hamlet")))
		for q: String in todo:
			if status(q) != "active" or p.day() != today:
				continue
			for t in int(opt.tries):
				if status(q) != "active" or hour() > 20.0 or p.day() != today:
					break
				await step(q)
				if opt.once == "1":
					break
				if status(q) == "active" and hour() < 19.0 and log_[q].get("miss", false):
					var w: String = await p.wait_for(["wait_meeting", "wait_hour"])
					log_[q].tries.append("waited:%s to %s" % [w, p.clock_str()])
		if p.day() == today:
			if p._flat(p.pos(), ValleyDeeds.NOTICE_BOARD_POS) > 150.0:
				await p.wait_for(["wait_dawn", "wait_dusk", "wait_hour"])
			else:
				await p.sleep_flagon("the night of day %d" % today)
		for q: String in log_:
			if status(q) != "active" and not log_[q].has("end"):
				log_[q]["end"] = "%s on %s" % [status(q), p.clock_str()]
	var n := 0
	for q: String in log_:
		var r: Dictionary = log_[q]
		var e: Dictionary = p.v.session.quest_log.get_entry(p.v.local_slot, q)
		n += int(status(q) == "completed" and (r.tries as Array).any(func(t: String) -> bool: return t.contains("=> [\"")))      # by something he did: a story may end without him
		print("ERRAND %s | %s | %s | %s | note: %s | %s" % [r.source, r.title, status(q), r.get("end", "open"), String(e.get("outcome_note", "")).left(160), " > ".join(PackedStringArray(r.tries))])
	_ok("ER1", n > 0, "%d of %d notices taken are ended in %s days" % [n, log_.size(), opt.days])
	_ok("ER3", stays.is_empty(), "what is ended leaves the goal line and the map", stays)
	_ok("ER2", p.trap.count == 0, "no script error", p.trap.lines)
	print("D ERRANDS seed %s %s: %d failed; keys %s" % [opt.seed, opt.preset, fails, p.keys_used])
	await p.finish()
	quit(fails)


## M: what the page draws of his notices, against the list of pins behind it (the list the older players go by).
func read_map() -> void:
	await p.key(KEY_M)
	await p.frames(40)
	for m: Node in root.find_children("*", "MapScreen", true, false):
		if m is CanvasItem and (m as CanvasItem).is_visible_in_tree():
			var cv: Object = m.get(&"_map_canvas")
			print("MAP drawn: pins %s | goal %s | in the list behind it: %s" % [str((cv.get(&"pins") as Array).map(func(x: Dictionary) -> String: return "%s %s %s" % [x.get("label", ""), x.get("kind", ""), str(x.get("at", ""))])).left(900), str(cv.get(&"goal")).left(300),
				str(p.pins().map(func(x: Dictionary) -> String: return "%s (%d,%d)" % [x.label, roundi(x.x), roundi(x.z)])).left(900)])
	await p.close_all()


## The board read whole, every row that can be taken taken, every row that can be handed in handed in.
func board() -> void:
	for round_ in 7:
		await p.close_all()
		if p._flat(p.pos(), ValleyDeeds.NOTICE_BOARD_POS) > 150.0:
			await p.travel(ValleyDeeds.NOTICE_BOARD_POS, 6.0, 240.0)
		if p._flat(p.pos(), ValleyDeeds.NOTICE_BOARD_POS) > 150.0:
			print("  he is %.0f m from home and does not go back for the board" % p._flat(p.pos(), ValleyDeeds.NOTICE_BOARD_POS))
			return
		await p.go(ValleyDeeds.NOTICE_BOARD_POS, 1.8)
		var pr: String = await p.find_prompt(ValleyDeeds.NOTICE_BOARD_POS, "otice")
		await p.key(KEY_E)
		await p.frames(10)
		if not p.card_open():
			print("  the board did not open: '%s'" % pr)
			return
		var rows: Array = (p.card_spec() as Dictionary).get("choices", [])
		if round_ == 0:
			print("BOARD %s: %s" % [p.clock_str(), rows.map(func(c: Dictionary) -> String: return "[%s%s] %s: %s" % [c.id, "" if c.enabled else " off", c.text, String(c.get("hint", "")).left(200)])])
			for n: Dictionary in p.v.session.quest_board.notices(p.v.local_slot):
				print("  NOTICE %s src %s kind %s days %s local %s" % [n.quest_id, n.source, p.v.session.quest_director.get_quest(String(n.quest_id)).get("situation_kind", "-"), n.days_remaining, n.local])
		var hit := ""
		for c: Dictionary in rows:
			var id := String(c.id)
			if hit == "" and bool(c.enabled) and (id.begins_with("accept:" + String(opt.only)) or id.begins_with("turn_in:")):
				hit = id
		if hit == "":
			break
		var q := hit.get_slice(":", 1) if hit.begins_with("turn_in") else hit.trim_prefix("accept:")
		await p.press_card(hit)
		await p.frames(10)
		if hit.begins_with("accept:"):
			var src := ""
			for n: Dictionary in p.v.session.quest_board.notices(p.v.local_slot):
				if String(n.quest_id) == q:
					src = String(n.source)
			var e: Dictionary = p.v.session.quest_log.get_entry(p.v.local_slot, q)
			log_[q] = {"title": String(e.get("title", (e.get("surfaces", {}) as Dictionary).get("title", q))), "source": src if src != "" else q.get_slice("_", 0), "tries": []}
			print("TAKE %s => status '%s'; toast '%s'; goal '%s'; journal '%s'; pins %s" % [q, status(q), p.v.hud.get(&"_status_toast_lbl").text.left(120), p.goal(), String(e.get("objective", "")).left(200), pins_of(q)])
		else:
			print("HAND IN %s => %s" % [hit, status(q)])
	await p.close_all()


func pins_of(q: String) -> Array:
	var t: String = log_[q].title if log_.has(q) else ""
	return p.pins().filter(func(x: Dictionary) -> bool: return t != "" and String(x.label).contains(t))


## One walk to where the map says this notice goes on, and whatever can be done there.
func step(q: String) -> void:
	if opt.follow == "compass":
		await by_compass(q)
		return
	var r: Dictionary = log_[q]
	r["miss"] = true
	await p.close_all()
	var pn := pins_of(q)
	var e: Dictionary = p.v.session.quest_log.get_entry(p.v.local_slot, q)
	if pn.is_empty():
		r.tries.append("NO PIN (%s; journal: %s)" % [preload("res://quests/quest_where.gd").why_none(p.v, p.v.local_slot, e), String(e.get("objective", "")).left(140)])
		print("  STEP %s: %s" % [r.title, r.tries[-1]])
		return
	var x: Dictionary = pn[0]
	var at := Vector3(float(x.x), 0, float(x.z))
	var far: float = p._flat(p.pos(), at)
	var who := String(x.label).get_slice(" (", 0)
	var t0 := Time.get_ticks_msec()
	var left := 0.0
	if far > 90.0:
		left = await p.travel(at, 2.0, 420.0)
	else:
		left = await p.go(at, 1.8)
	for x2: Dictionary in pins_of(q):              # they walk about: where the pin is now
		var at2 := Vector3(float(x2.x), 0, float(x2.z))
		if p._flat(p.pos(), at2) > 2.5 and p._flat(at, at2) > 1.0:
			at = at2
			left = await p.go(at, 1.6)
		break
	var pr: String = await p.find_prompt(at, who.get_slice(",", 0).get_slice(" ", 0))
	var line := "%s pin '%s' %.0f m off, %.1f left, words '%s'" % [p.clock_str(), x.label, far, left, pr]
	if pr == "":
		r.tries.append(line + " => nothing to press")
		print("  STEP %s: %s | journal: %s | goal %s" % [r.title, r.tries[-1], String(e.get("objective", "")).left(160), p.goal()])
		return
	var first := who.get_slice(",", 0).get_slice(" ", 0)
	if not pr.contains(first) and ["Speak", "Talk", "Hear", "Trade"].any(func(w: String) -> bool: return pr.contains(w)):
		r.tries.append(line + " => the key is another's, he lets it be")
		print("  STEP %s: %s | journal: %s | goal %s" % [r.title, r.tries[-1], String(e.get("objective", "")).left(160), p.goal()])
		return
	await p.key(KEY_E)
	await p.frames(12)
	var did: Array = []
	if opt.plant != "mute":
		for _d in 5:
			var c := await choose()
			if c == "":
				break
			did.append(c)
			if status(q) != "active":
				break
	await p.close_all()
	var vp := ValleyLife.of(p.v).provider("pleas") as ValleyPleas
	if vp.fight_id() != "":
		await fight(vp)
		did.append("fought, health %d" % roundi(p.v.player_actor.hp))
	await p.idle(1.0)
	r["miss"] = did.is_empty()
	r.tries.append(line + " => " + str(did))
	if status(q) != "active":                       # O24: what is done stands no more on the goal line nor on the map
		await p.idle(2.0)
		var left_over := pins_of(q)
		print("  DONE %s: %s | goal now '%s' | pins left %s" % [r.title, status(q), p.goal(), left_over])
		if p.goal().begins_with(String(r.title)) or not left_over.is_empty():
			stays.append(r.title)
	print("  STEP %s: %s (%d s) | now %s | journal: %s" % [r.title, r.tries[-1], (Time.get_ticks_msec() - t0) / 1000, status(q), String(p.v.session.quest_log.get_entry(p.v.local_slot, q).get("objective", "")).left(160)])


## The first row that is no way out and that he has not chosen here twice. What it was, "" when there is none.
func choose() -> String:
	if p.card_open():
		var sp: Dictionary = p.card_spec()
		var title := String(sp.get("title", ""))
		var en: PackedStringArray = p.card_enabled()
		var off: Array = []
		for c: Dictionary in sp.get("choices", []):
			if not (String(c.id) in en):
				off.append("%s: %s" % [c.text, String(c.get("hint", "")).left(90)])
		print("    CARD %s | %s | on %s | off %s" % [title, String(sp.get("body", "")).replace("\n", " ").left(300), en, off])
		var order: Array = Array(en).filter(func(i: String) -> bool: return OURS.any(func(o: String) -> bool: return i.begins_with(o))) + Array(en).filter(func(i: String) -> bool: return not OURS.any(func(o: String) -> bool: return i.begins_with(o)))
		if "arrest:pay" in en:
			order = ["arrest:pay"]
		for id: String in order:
			if id in OUT or OUT.any(func(o: String) -> bool: return id.ends_with(":" + o)) or int(used.get(title + id, 0)) >= 2 or CRIMES.any(func(o: String) -> bool: return id.contains(o)) or HOUSE.any(func(o: String) -> bool: return id.begins_with(o)):
				continue
			used[title + id] = int(used.get(title + id, 0)) + 1
			await p.press_card(id)
			while ValleyPassage.is_running(p.v):
				await p.frames(1)
			await p.frames(8)
			return "card:" + id
		return ""
	for tk: Object in [ValleyTalk.of(p.v), SettlementTalk.of(p.v)]:
		if tk == null or not tk.is_open():
			continue
		var pn: DialoguePanel = tk.panel
		var key_ := str(tk.talking_key)
		var ids: Array = []
		var hit: Button = null
		for b: Button in pn.choice_buttons():
			var id := String(b.get_meta(&"choice_id", ""))
			ids.append(id)
			if hit == null and not b.disabled and not TALK.any(func(t: String) -> bool: return id.begins_with(t)) and not (id in OUT) and int(used.get(key_ + id, 0)) < 1:
				hit = b
		print("    TALK %s: %s | rows %s" % [key_, pn.speech_text().replace("\n", " ").left(260), ids])
		if hit == null:
			return ""
		var id2 := String(hit.get_meta(&"choice_id", ""))
		used[key_ + id2] = 1
		hit.pressed.emit()
		await p.frames(12)
		return "talk:" + id2
	return ""


func fight(vp: ValleyPleas) -> void:
	var enc: Object = p.v.combat_encounters
	for _i in 300:
		var fid := vp.fight_id()
		if fid == "" or p.v.player_actor.is_down():
			break
		var t: Dictionary = (enc.get(&"_targets_by_id") as Dictionary).get(fid, {})
		if t.is_empty() or t.get("actor") == null:
			break
		var foe: Vector3 = (t["actor"] as Node3D).global_position
		if p._flat(p.pos(), foe) > 1.9:
			await p.walk_keys(foe, 1.6, 2.0)
		p.look_at(foe)
		for down: bool in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = down
			Input.parse_input_event(ev)
			for _f in 5:
				await physics_frame
		for _f in 14:
			await physics_frame


## The same by the compass: the notice pinned, then to the goal's own mark, which moves with a living person.
func by_compass(q: String) -> void:
	var r: Dictionary = log_[q]
	r["miss"] = true
	await p.close_all()
	p.v.session.quest_log.pin_quest(p.v.local_slot, q)
	await p.frames(20)
	var e: Dictionary = p.v.session.quest_log.get_entry(p.v.local_slot, q)
	var obj := String(e.get("objective", ""))
	var g: Dictionary = GOAL.goal(p.v, p.v.local_slot)
	if g.is_empty() or String(g["key"]) != q:
		r.tries.append("%s NO MARK (%s; the goal line: %s)" % [p.clock_str(), "the compass keeps '%s'" % g["title"] if not g.is_empty() else "why: '%s'" % WHERE.why_none(p.v, p.v.local_slot, e), p.goal().left(120)])
		print("  STEP %s: %s | journal: %s" % [r.title, r.tries[-1], obj.left(200)])
		return
	var at: Vector3 = g["pos"]
	var far: float = p._flat(p.pos(), at)
	var t0 := Time.get_ticks_msec()
	var left := 0.0
	if far > 90.0:
		left = await p.travel(at, 4.0, 240.0)
	for _i in 4:
		g = GOAL.goal(p.v, p.v.local_slot)
		if g.is_empty() or String(g["key"]) != q:
			break
		at = g["pos"]
		left = await p.go(at, 1.7) if far <= 90.0 or p._flat(p.pos(), at) < 60.0 else await p.travel(at, 2.0, 200.0)
		p.look_at(at)
		await p.frames(12)
		if left < 2.6 and p.prompt() != "":
			break
	var pr: String = p.prompt()
	var known := func(w: String) -> bool: return w.length() > 2 and obj.contains(w)
	var named: bool = Array(pr.replace(",", " ").split(" ", false)).any(func(w: String) -> bool: return w[0] == w[0].to_upper() and w[0] != "[" and not (w in ["Speak", "Talk", "Trade", "Read", "The", "Look", "Listen"]) and known.call(w))
	if not named and (pr == "" or pr.contains("Speak") or pr.contains("Talk")):          # round to the other side
		for ang: float in [0.0, PI * 0.5, PI, PI * 1.5]:
			await p.walk_keys(at + Vector3(cos(ang), 0, sin(ang)) * 1.5, 0.6, 4.0)
			p.look_at(at)
			await p.frames(6)
			pr = p.prompt()
			if Array(pr.replace(",", " ").split(" ", false)).any(func(w: String) -> bool: return w[0] == w[0].to_upper() and known.call(w)):
				break
	var line := "%s mark %.0f m off, %.1f left, words '%s'" % [p.clock_str(), far, left, pr]
	if pr == "":
		r.tries.append(line + " => nothing to press")
		print("  STEP %s: %s | journal: %s | goal %s" % [r.title, r.tries[-1], obj.left(200), p.goal()])
		return
	await p.key(KEY_E)
	await p.frames(12)
	var did: Array = []
	if opt.plant != "mute":
		if p.card_open() and Array(p.card_ids()).any(func(i: String) -> bool: return i.begins_with("buy:")):
			did = await buy(obj)
		else:
			for _d in 6:
				var c := await choose()
				if c == "":
					break
				did.append(c)
				if status(q) != "active":
					break
	await p.close_all()
	var vp := ValleyLife.of(p.v).provider("pleas") as ValleyPleas
	if vp.fight_id() != "":
		await fight(vp)
		did.append("fought, health %d" % roundi(p.v.player_actor.hp))
	await p.idle(1.5)
	r["miss"] = did.is_empty()
	r.tries.append(line + " => " + str(did))
	print("  STEP %s: %s (%d s) | now %s | journal: %s" % [r.title, r.tries[-1], (Time.get_ticks_msec() - t0) / 1000, status(q), String(p.v.session.quest_log.get_entry(p.v.local_slot, q).get("objective", "")).left(200)])
	if status(q) != "active":
		var g2: Dictionary = GOAL.goal(p.v, p.v.local_slot)
		print("  DONE %s: %s | goal now '%s' | compass '%s' | pins left %s" % [r.title, status(q), p.goal(), g2.get("title", ""), pins_of(q)])
		if p.goal().begins_with(String(r.title)) or String(g2.get("key", "")) == q:
			stays.append(r.title)


## At a stall: the thing the journal asks for, as many as it says ("Bring 2 bolts of cloth"), one click each.
func buy(obj: String) -> Array:
	var n := 1
	for w: String in obj.split(" ", false):
		if w.is_valid_int():
			n = int(w)
			break
	var out: Array = []
	print("    STALL %s | purse %d" % [(p.card_spec().get("choices", []) as Array).map(func(c: Dictionary) -> String: return "%s%s" % [c.text, "" if c.enabled else " (off)"]).filter(func(t: String) -> bool: return t.begins_with("Buy")), p.purse()])
	for _i in n:
		var hit := ""
		for c: Dictionary in p.card_spec().get("choices", []):
			if String(c.id).begins_with("buy") and bool(c.enabled) and Array(String(c.text).to_lower().replace(",", " ").split(" ", false)).any(func(w: String) -> bool: return w.length() > 3 and not (w in ["measure", "copper", "coppers"]) and obj.to_lower().contains(w)):
				hit = String(c.id)
				break
		if hit == "":
			out.append("this stall has none of it")
			break
		await p.press_card(hit)
		await p.frames(10)
		out.append(hit)
	return out
