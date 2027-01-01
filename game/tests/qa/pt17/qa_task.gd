extends "res://tests/errands/screen_errand.gd"
## QA AUDIT_17 (the lead, 1 January 2027): does a quest tell plainly what he does, why, for whom, how big it is and by when, and does something
## SHOW when an aim is done or changes? MQ's screen player (screen_errand.gd) gets and follows it; here stands beside it what an auditor asks:
##   [first]   the words he reads first, whole            [journal] the journal's page as it stands on the screen
##   [record]  who, why, scale, due, if_late as the game keeps them (the card and the journal draw them)
##   [aim]     the aim or the state has changed           [card]/[toast]  what then came up on the screen, with its words
##   [silent]  an aim changed and within 20 s of play neither card, toast nor an open page spoke of it
##   [seen]    things of the world that stand there after the end and did not when he took it, and the other way round
##   [after]   what giver and the one it was about say one, three and eight days later
## kind= as in screen_errand.gd, and  life:<noble|beggar|guard|ruler|merchant|craft|priest>  an existing life: whoever wakes him, his matter,
## followed. kind=none: nothing is taken; the board and the first day's words alone. By keys and clicks. seed= preset= max_min= after=0 (no days after)
const TD := preload("res://tests/townlife/town_drive.gd")
const StallHand := preload("res://tests/life/stall_hand.gd")
const SHOW_WITHIN := 20.0

var aims: Array = []              # {t, aim, status, shown}
var last_aim := "\n"
var last_toast := ""
var hooked: Object = null
var before_world := {}
var took_pos := Vector3.ZERO
var next_look := 0.0
var over := false
var D_: RefCounted


func wall() -> float:
	return float(Engine.get_physics_frames()) / float(Engine.physics_ticks_per_second)


func _begin_with() -> void:
	(load("res://ui/kit/modal_card.gd") as GDScript).set(&"force", true)          # the cards a player with a window sees
	process_frame.connect(_watch)


func _watch() -> void:
	if p == null or p.v == null or not is_instance_valid(p.v) or p.v.hud_orchestrator == null or p.v.session == null:
		return
	var tc: Control = p.v.hud_orchestrator.task_card
	if tc != null and tc != hooked:
		hooked = tc
		tc.connect(&"shown", func(c: Dictionary) -> void:
			_shown("card")
			print("[card] %s wall %.0f kind=%s task=%s :: %s / %s / %s" % [p.clock_str(), wall(), c.get("kind"), str(c.get("task", {})).left(300), c.get("title"), c.get("paragraph"), c.get("aim")]))
	var t: Variant = p.v.hud.get(&"_status_toast_lbl")
	if t is Label and (t as Label).is_visible_in_tree() and (t as Label).text != last_toast:
		last_toast = (t as Label).text
		_shown("toast")
		print("[toast] %s wall %.0f :: %s" % [p.clock_str(), wall(), last_toast.replace("\n", " ")])
	if not over and wall() > next_look:          # all he has ever stood near so far: what is new after the end was not there before
		next_look = wall() + 8.0
		before_world.merge(_things())
	if qid == "":
		return
	var e := _entry()
	var a := "%s | %s" % [e.get("status", "-"), String((e.get("task", {}) as Dictionary).get("aim", "")) if String((e.get("task", {}) as Dictionary).get("aim", "")) != "" else String(e.get("objective", ""))]
	if a != last_aim:
		last_aim = a
		var page := _page_open()
		aims.append({"t": wall(), "aim": a, "shown": "page" if page else ""})
		_roofs("as the aim changes")
		print("[aim] %s wall %.0f :: %s%s" % [p.clock_str(), wall(), a, "  (a page is open)" if page else ""])


func _page_open() -> bool:
	return p.card_open() or ValleyTalk.of(p.v) != null and ValleyTalk.of(p.v).is_open() or SettlementTalk.of(p.v) != null and SettlementTalk.of(p.v).is_open()


func _shown(how: String) -> void:
	for a: Dictionary in aims:
		if wall() - float(a.t) < SHOW_WITHIN and not String(a.shown).contains(how):
			a["shown"] = (String(a.shown) + " " + how).strip_edges()


func _run() -> void:
	p = HL.new(self, "qa17_%s_%s" % [String(opt.kind).replace(":", "_"), opt.seed])
	var life := String(opt.kind).get_slice(":", 1) if String(opt.kind).begins_with("life:") else ""
	var code := 3
	var up: bool = (await _boot_life(life)) if life != "" else (await p.boot(int(opt.seed), "", KEY_1, true, String(opt.preset)))
	if up:
		print("[start] %s | goal '%s' | prompt '%s' | the screen: %s" % [p.clock_str(), p.goal(), p.prompt(), p.screen_words(p.v.hud).left(900)])
		if life == "":
			ValleyOrientation.of(p.v).choose("skip")
			await p.close_all()
		await p.idle(2.0)
		_roofs("at the beginning")
		var got: bool = (await _life_matter()) if life != "" else (await _obtain())
		if got:
			t_took = p.chron()
			took_pos = p.pos()
			title = String(_entry().get("title", ""))
			await _audit_taken()
			var won: bool = (await _follow()) if qid != "duty" else (await _follow_duty())
			code = 0 if won else 1
			await p.idle(4.0)
			print("[end] status %s note '%s' journal %s" % [_entry().get("status", "-"), _entry().get("outcome_note", ""), str((_entry().get("notes", []) as Array).slice(-2)).left(700)])
			_world_diff("at once")
			if String(opt.get("after", "1")) != "0":
				await _after_days()
		else:
			print("[first] he got none; the board: %s" % str(_board_rows()))
	_sum(code)
	await p.finish()
	quit(code)


func _sum(code: int) -> void:
	var how := "NEVER GOT" if code == 3 else ("ENDED" if code == 0 else "NOT ENDED")
	print("AUDIT17 %s %s '%s' seed %s %s: %d min of the clock, status %s" % [opt.kind, how, title, opt.seed, opt.preset, (p.chron() - t_took) if t_took > 0 else 0, _entry().get("status", "-") if qid != "" else "-"])
	for a: Dictionary in aims:
		print("  %s shown=[%s] %s" % ["[silent]" if String(a.shown) == "" else "        ", a.shown, a.aim])
	for g: String in stands:
		print("  stood %5d min, gone for %d times: %s" % [stands[g][1], stands[g][2], g])
	for l: String in losses:
		print("  lost: " + l)
	var errs: Array = (p.trap.lines as Array).filter(func(l: String) -> bool: return l.contains(".gd"))
	print("  script errors: %d %s" % [errs.size(), str(errs.slice(0, 5))])


func _board_rows() -> Array:
	return (p.v.session.quest_board as ValleyQuestBoard).notices(p.v.local_slot).map(func(n: Dictionary) -> String: return "%s [%s]: %s" % [n["title"], n["quest_id"], n["offer"]])


func _audit_taken() -> void:
	print("[first] told: %s" % told.replace("\n", " "))
	await p.close_all()
	await p.idle(3.0)
	print("[mark] goal '%s' compass %s" % [p.goal(), str(_mark()).left(300)])
	for t: Dictionary in p.v.session.quest_log.tasks(p.v.local_slot, p.chron() / 1440):
		if String(t["quest_id"]) == qid:
			print("[record] %s (today %d)" % [JSON.stringify(t), p.chron() / 1440])
	print("[settled] %s" % str(p.v.session.quest_log.get_entries(p.v.local_slot).filter(func(e: Dictionary) -> bool: return String(e["status"]) != "active").map(func(e: Dictionary) -> Array: return [e["quest_id"], e["title"], e["status"]])))
	await p.key(KEY_J)
	await p.frames(14)
	for n: Node in root.find_children("*", "", true, false):
		if n.has_method(&"pin_selected_quest") and n is CanvasItem and (n as CanvasItem).is_visible_in_tree():
			n.call(&"select_entry_by_id", qid)
			await p.frames(8)
			print("[journal] %s" % p.screen_words(n).left(2600))
			break
	await p.close_all()


# ------------------------------------------------------------------ the world, before and after

## Names of what stands within 140 m, people and effects left out: name -> how many.
func _things() -> Dictionary:
	var out := {}
	for n: Node in p.v.find_children("*", "Node3D", true, false):
		if not (n as Node3D).is_visible_in_tree() or n.name.begins_with("@") or (n as Node3D).global_position.distance_to(p.pos()) > 140.0:
			continue
		var s := RegEx.create_from_string("[0-9@]+").sub(String(n.name), "", true)
		out[s] = int(out.get(s, 0)) + 1
	return out


func _world_diff(when: String) -> void:
	over = true
	var sn := ValleyStories.snapshot(p.v.session)
	var rl := (sn["realms"] as Array).filter(func(r: Variant) -> bool: return int((r as Dictionary).get("id", 0)) == int(sn["realm"]))
	print("[owner] %s: the town belongs to %s, ruler %s, at war with %s" % [when, rl[0].get("name") if not rl.is_empty() else "nobody", rl[0].get("leader_name", rl[0].get("leader")) if not rl.is_empty() else "-", str(rl[0].get("at_war_with")) if not rl.is_empty() else "-"])
	_roofs(when)
	var d: Array = []
	for k: String in _things():
		if not before_world.has(k):
			d.append("+%s" % k)
			before_world[k] = 1
	print("[seen] %s: %s" % [when, str(d).left(1500)])


## Roofs burnt and not built up again (Settlement.ruined), and whether a host stands before the town.
func _roofs(when: String) -> void:
	for x: Dictionary in p.v.session.chronicle.call(&"get_settlements"):
		if int(x["id"]) == int(p.v.session.active_settlement_id):
			print("[roofs] %s %s: ruined %s, besieged %s, owner %s, people %s" % [p.clock_str(), when, x.get("ruined"), x.get("besieged"), x.get("owner"), x.get("population")])


func _after_days() -> void:
	var gv := String(_entry().get("giver_name", ""))
	var names := [gv, String((_entry().get("task", {}) as Dictionary).get("who", ""))]
	var whole := "%s %s %s" % [told, _entry().get("objective", ""), str(_entry().get("notes", []))]
	var d0 := p.chron() / 1440
	for d: int in [1, 3, 8]:
		while p.chron() / 1440 < d0 + d:
			var was := p.chron()
			await p.wait_for(["wait_dawn", "wait_dusk", "wait_hour"])
			if p.chron() == was:
				break
		await p.to_daytime(9.0, 16.0)
		if p.pos().length() > 160.0:
			await p.travel(Vector3(0, 0, -2.5), 4.0, 240.0)
		_world_diff("%d days after" % d)
		print("[after] day %d goal '%s'" % [d, p.goal()])
		var n := 0
		for a: ValleyResidents.Agent in p.v.ai_director.residents.agents.duplicate():
			var nm := String(a.speaker)
			if n < 3 and nm.length() > 2 and (names.has(nm) or whole.contains(nm) or whole.contains(nm.get_slice(" ", 0))):
				n += 1
				if await _greet(String(a.key)):
					print("[after] day %d %s says: %s" % [d, nm, ValleyTalk.of(p.v).panel.speech_text().replace("\n", " ").left(500)])
					await p.close_all()
					if String(opt.get("twice", "0")) == "1" and await _greet(String(a.key)):
						print("[after] day %d %s, the SECOND talk of the day: %s" % [d, nm, ValleyTalk.of(p.v).panel.speech_text().replace("\n", " ").left(500)])
						await p.close_all()
				else:
					print("[after] day %d %s not to be spoken with" % [d, nm])


# ------------------------------------------------------------------ an existing life

func _boot_life(which: String) -> bool:
	OS.set_environment("REALM_REGION", "1")
	D_ = TD.new(self, "qa17_" + which)
	var crowned := which == "ruler"
	D_.takes = "" if crowned else ("artisan" if which == "craft" else which)
	var j: Dictionary = await D_.boot("ruler" if crowned else "", int(opt.seed), {"preset": String(opt.preset)})
	print("[life] %s" % str(j).left(400))
	p.launcher = D_.launcher
	p.v = D_.v
	if p.v == null or p.v.session == null:
		return false
	p.t0_tick = p.chron()
	await p.idle(1.0)
	return bool(j.get("ok", false)) and (crowned or bool(j.get("takes", false)))


## He looks round, goes to whoever waits, by keys, hears them, asks the three things, says yes.
func _life_matter() -> bool:
	var ol := ValleyOwnLife.of(p.v)
	for k in 8:
		await p.idle(2.0)
		if ValleyTalk.of(p.v).is_open():
			break
		print("[wakes] +%d s: goal '%s' prompt '%s' compass %s waits %s page '%s'" % [(k + 1) * 2, p.goal(), p.prompt(), str(_mark()).left(160), str(ValleyOwnLife.waits(p.v)).left(200), p.card_line() if p.card_open() else ""])
	if p.card_open():
		await p.close_all()
	for _t in 6:
		if ValleyTalk.of(p.v).is_open():
			break
		if is_instance_valid(ol.figure):
			var at: Vector3 = ol.figure.global_position
			var left := await p.walk_keys(at, 1.5, 12.0)
			p.look_at(at)
			await p.frames(20)
			print("[wakes] he goes to who waits: %.1f m left, prompt '%s'" % [left, p.prompt()])
		if not ValleyTalk.of(p.v).is_open():
			await p.key(KEY_E)
			await p.frames(20)
	if not ValleyTalk.of(p.v).is_open():
		_lost("nobody speaks to him")
		return false
	var pn: DialoguePanel = ValleyTalk.of(p.v).panel
	told = pn.speech_text()
	print("[first] %s" % told.replace("\n", " "))
	print("[rows] %s" % str(pn.choice_buttons().map(func(b: Button) -> String: return b.text if b.text != "" else p.screen_words(b))))
	var before := {}
	for e: Dictionary in p.v.session.quest_log.get_entries(p.v.local_slot, "active"):
		before[String(e["quest_id"])] = true
	for _turn in 4:                                # X's morning in three turns: he lets them go on till the matter is on the table
		var on: Button = null
		for b: Button in pn.choice_buttons():
			var lb := (b.text if b.text != "" else p.screen_words(b)).to_lower()
			if lb.contains("go on") or lb.contains("anything that will not wait") or lb.contains("anything that won't wait"):
				on = b
		if on == null or not pn.visible:
			break
		var lb2 := on.text
		await _click(on)
		await p.frames(14)
		print("[first] he says '%s' -> %s" % [lb2, pn.speech_text().replace("\n", " ")])
		print("[rows] %s" % str(pn.choice_buttons().map(func(b: Button) -> String: return b.text if b.text != "" else p.screen_words(b))))
	for want: String in ["money", "home", "people", "yes"]:
		for b: Button in pn.choice_buttons():
			if String(b.get_meta(&"choice_id", b.name)).ends_with(want):
				await _click(b)
				await p.frames(14)
				var s := pn.speech_text() if pn.visible else "(shut)"
				print("[life] %s -> %s" % [want, s.replace("\n", " ")])
				told += " " + s
				break
	await p.idle(3.0)
	await p.close_all()
	var m := String(ValleyOwnLife.record(p.v).get("matter", ""))
	for e: Dictionary in p.v.session.quest_log.get_entries(p.v.local_slot, "active"):
		if not before.has(String(e["quest_id"])) or String(e["quest_id"]) == m:
			qid = String(e["quest_id"])
	if qid == "":
		qid = "duty" if m == "duty" or p.goal() != "" else ""
	print("[life] his matter '%s', in the journal as '%s', goal '%s'" % [m, qid, p.goal()])
	return qid != ""


## A matter that is no entry of the journal: he does what the line says till it says nothing more, or the same for long.
func _follow_duty() -> bool:
	var g0 := "\n"
	var same := 0
	for _i in 24:
		var g := p.goal()
		if g == "":
			return true
		same = same + 1 if g == g0 else 0
		if g != g0:
			_say("LINE '%s'" % g)
		g0 = g
		if same > 5:
			_lost("the same words after six tries: '%s'" % g)
			return false
		await _go_for(g, _mark())
		await p.close_all()
		await p.idle(2.0)
	return false


## A giver's own work lies behind "hook:ask" in the talk's menu of the one next build; then "hook:accept".
func _get_in_talk(kind: String, of_kind: String) -> bool:
	if kind != "giver":
		return await super._get_in_talk(kind, of_kind)
	if not await _greet(of_kind):
		return false
	var pn: DialoguePanel = ValleyTalk.of(p.v).panel
	var was := p.v.session.quest_log.get_entries(p.v.local_slot, "active").map(func(e: Dictionary) -> String: return String(e["quest_id"]))
	told = pn.speech_text()
	print("[first] %s\n[rows] %s" % [told.replace("\n", " "), str(pn.choice_buttons().map(func(b: Button) -> String: return "%s [%s]" % [b.text if b.text != "" else p.screen_words(b), b.get_meta(&"choice_id", "")]))])
	for want: String in ["hook:ask", "hook:accept"]:
		for b: Button in pn.choice_buttons():
			if String(b.get_meta(&"choice_id", "")) == want and not b.disabled:
				var lb := b.text
				await _click(b)
				await p.frames(14)
				_say("he says '%s'" % lb, pn.speech_text() if pn.visible else "")
				told += " " + (pn.speech_text() if pn.visible else "")
				break
	await p.close_all()
	for e: Dictionary in p.v.session.quest_log.get_entries(p.v.local_slot, "active"):
		if not was.has(String(e["quest_id"])):
			qid = String(e["quest_id"])
			return true
	return false


## The stall's window (E opens it at once): he buys what the line names, piece by piece, till the line speaks of something else. And where the
## line names a thing to buy and no mark stands, he goes to the market: that much he knows.
func _go_for(g: String, mk: Dictionary) -> void:
	if mk.is_empty() and g.to_lower().contains("buy ") and p.v.session.deeds.pack_grain(p.v.local_slot) == 0:
		var b := {}
		for t: Dictionary in p.v.session.valley_map.markets if p.v.session.valley_map.get(&"markets") is Array else []:
			b = t
		_say("no mark and something to buy; he goes to the market by himself", str(b).left(100))
		mk = {"pos": Vector3(-5.5, 3.25, -8.6)}
	await super._go_for(g, mk)


func _answer(g: String) -> void:
	if not StallHand.is_open(p.v):
		await super._answer(g)
		return
	_say("the stall's window", str(StallHand.spec(p.v).get("body", "")))
	var bought := 0
	for _i in 8:
		var best := ""
		var score := 0
		for r: Dictionary in StallHand.spec(p.v).get("choices", []):
			if String(r["id"]).begins_with("buy") and bool(r["enabled"]) and Reader.shared(String(r["text"]), g) > score:
				best = String(r["id"])
				score = Reader.shared(String(r["text"]), g)
		if best == "":
			if bought == 0:
				_lost("the stall has nothing the line names; it has %s" % str((StallHand.spec(p.v).get("choices", []) as Array).map(func(r: Dictionary) -> String: return "%s (%s)" % [r["text"], r["hint"] if not bool(r["enabled"]) else "ok"])).left(900))
			break
		var was := p.purse()
		StallHand.press(p.v, best)
		await p.frames(20)
		bought += 1
		_say("he buys '%s': purse %d -> %d" % [best, was, p.purse()])
		if p.purse() == was or p.goal() != g and not g.contains("Grain for"):
			break
	StallHand.shut(p.v)
	await p.frames(10)
