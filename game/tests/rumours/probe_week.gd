extends "res://tests/z/probe_reach.gd"
## Cloud U, the lead's order of 1 January (docs/cloud/u/WEEK.md): a week that begins where it is not Belorgard. A tool, NOT a CI test: it
## judges nothing. New Journey by its buttons, the realm's card, the seed, the place pressed; then seven days by feet, E and buttons:
##   morning   the house notices, three people spoken to and asked for news, the goal line, the map's marks
##   noon      day by day: the newest rumour's place, else the road to the next settlement and back
##   evening   two people, a supper, the inn's own talk, a bed
##   day 5     with kill=1: he strikes somebody of the place down with the left button, and lives with it
## Every word that reaches him is one line, with its day and hour: WEEK <day> <hour> <channel> <who>: <text>
##   channels: notice (the HUD's line), card (a page that opened of itself), said (in a talk, unasked), news (asked for), bark (heard in
##   the street), goal (the goal line), mark (a new mark on his map), act (what the driver does), state (what the world knows; not seen)
## tools/week/week_table.py reads it into the table of days.
##   godot --headless --fixed-fps 60 --path game --script res://tests/rumours/probe_week.gd -- --preset=old_empire --seed=5 --kind=town --days=7

const FAR_M := 1500.0                # no farther from his bed than this in one noon's walk

var day0 := -1
var tw: Variant = null
var asked := {}
var _line := ""
var _goal := ""
var _bark := {}
var _marks := {}
var _was_open := false
var _mine_open := false              # the driver has opened this card itself
var _dist := 0.0
var _foe_hp := -1.0


func _initialize() -> void:
	opt.merge({"preset": "", "kind": "", "days": "7", "kill": "0"}, true)
	super()


func day() -> int:
	var t := TownLife.now_min(v)
	if day0 < 0:
		day0 = floori(t / 1440.0)
	return floori(t / 1440.0) - day0 + 1


func out(ch: String, who: String, text: String) -> void:
	text = text.strip_edges().replace("\n", " / ")
	if text != "":
		print("WEEK %d %05.2f %s %s: %s" % [day(), TownLife.hour_of(v), ch, who.replace(" ", "_") if who != "" else "-", text.left(900)])


# ------------------------------------------------------------------ the beginning

## The realm's card and the place by its size, by the page's own buttons; the rest is probe_reach's.
func _begin() -> bool:
	process_frame.connect(_choose_realm)
	if String(opt["kind"]) != "":
		opt["place"] = "drawn"
	return await super()


var _realm_done := false


func _choose_realm() -> void:
	if v != null:
		return
	OS.delay_msec(8)                     # the page plans the country on a worker, in real time: with --fixed-fps the frames would run past it
	if _realm_done or D == null or D.launcher == null or D.launcher.menu_node == null:
		return
	var menu: Node = D.launcher.menu_node
	var b: Button = (menu.get("_preset_cards_buttons") as Dictionary).get(String(opt["preset"]), null) as Button if menu.get("_preset_cards_buttons") is Dictionary else null
	if b != null and menu.find_child("SeedSpin", true, false) != null:
		_realm_done = true
		b.pressed.emit()
		print("PAGE realm pressed: %s" % opt["preset"])


# ------------------------------------------------------------------ ears: every frame

func _ears() -> void:
	if v == null or not is_instance_valid(v) or v.session == null or v.hud == null:
		return
	var lbl: Label = v.hud.get(&"_status_toast_lbl")
	var txt := lbl.text if lbl != null and lbl.is_visible_in_tree() else ""
	if txt != _line:
		var old := _line.split("\n")
		for l: String in txt.split("\n"):
			if l.strip_edges() != "" and not old.has(l):
				out("notice", "", l)
		_line = txt
	var g := String(v.hud.goal_text()) if bool(v.hud.is_goal_visible()) else _goal
	if g != _goal:
		_goal = g
		out("goal", "", g if g != "" else "(no goal line)")
	if v.ai_director != null and v.ai_director.gate != null:
		var r: Dictionary = v.ai_director.gate.last_record
		if not r.is_empty() and not is_same(r, _bark):
			_bark = r
			out("bark", String(r.get("speaker", "")), String(r.get("text", "")))
	var mk := MapKnowledge.of(v.session)
	if mk != null and Engine.get_process_frames() % 20 == 0:
		var ms: Dictionary = mk.slot(v.local_slot)["marks"]
		for id: String in ms:
			var m: Dictionary = ms[id]
			var key := "%s|%s|%s" % [id, m.get("state", ""), m.get("words", "")]
			if not _marks.has(key):
				_marks[key] = true
				var at := Vector2(float(m["pos"][0]), float(m["pos"][1]))
				out("mark", String(m.get("kind", "")), "%s [%s] %.0f m from home" % [m.get("words", ""), m.get("state", ""), at.distance_to(rec.get("pos", Vector2.ZERO))])
	var c: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	var open: bool = c != null and bool(c.call(&"is_open"))
	if open and not _was_open and not _mine_open:
		out("card", "", " | ".join(_words_of(c)))
	_was_open = open


func _words_of(n: Node) -> PackedStringArray:
	var w := PackedStringArray()
	for x: Node in n.find_children("*", "Control", true, false):
		if not (x as Control).is_visible_in_tree():
			continue
		var t := (x as Label).text if x is Label else ((x as RichTextLabel).get_parsed_text() if x is RichTextLabel else ((x as Button).text if x is Button else ""))
		t = t.strip_edges()
		if t != "" and not w.has(t):
			w.append(t)
	return w


# ------------------------------------------------------------------ hands

func _run() -> void:
	E = Eyes.new(self)
	if not await _begin() or opt.has("list"):      # list=1 with a place nobody has: only what the page offers in that world
		say("NO JOURNEY", lives)
		quit(1)
		return
	v.enable_autosave = false
	await D.wait_ground()
	rec = SettlementPlanner.start_record(SettlementServices.design_of(v), String(opt["place"]))
	_neighbours()
	process_frame.connect(_ears)
	out("state", "", "begins in %s, a %s of %s, %.0f m from Belorgard; %s, seed %s" % [rec.get("name"), rec.get("tier"), rec.get("people", "?"), (rec["pos"] as Vector2).length(), opt["preset"], opt["seed"]])
	await D.frames(240)
	await _read_card()
	for d in int(opt["days"]):
		await _day(d + 1)
	_world("the end")
	for k: String in E.found:
		say("FOUND", [E.found[k], k])
	print("WEEK over")
	await D.finish()
	quit(0)


func _read_card() -> void:
	await D.frames(30)
	if ValleyOrientation.is_asking(v):
		var p := ValleyOrientation.of(v).get(&"_choice") as Control
		out("card", "", " | ".join(_words_of(p)))
		for b: Node in p.find_children("*", "Button", true, false):
			if (b as Button).is_visible_in_tree() and not (b as Button).disabled:
				(b as Button).pressed.emit()
				break
		await D.frames(10)


func _clear() -> void:
	await _read_card()
	if not _card().is_empty() and not _mine_open:          # a page that came of itself: he answers the first thing that is no fight
		for id: String in _card():
			if not ["leave", "close", "resist", "fight"].any(func(w: String) -> bool: return id.contains(w)) and await D.click(id):
				out("act", "", "answers the card: " + id)
				break
	await _shut()
	_mine_open = false


func _mine() -> Dictionary:
	for e: Dictionary in (ValleyLife.of(v).provider("townlife") as TownLife).towns(v):
		if int((e["town"] as Dictionary).get("settlement_id", -1)) == int(rec["settlement_id"]):
			return e
	return {}


## A long way, at a horse's trot (14 m/s: half the frames of a run); what comes of itself stops him, and is read and answered.
func _ride(to: Vector2) -> void:
	for _leg in 40:
		var me := Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)
		if me.distance_to(to) < 1.0:
			return
		var n := ceili(minf(me.distance_to(to), 120.0) / 14.0 * Engine.physics_ticks_per_second)
		var end := me.move_toward(to, 120.0)
		for i in range(1, n + 1):
			var p := me.lerp(end, float(i) / n)
			LJ.stand(v, Vector3(p.x, 0.0, p.y), Vector3(to.x, 0.0, to.y))
			await physics_frame
			await D.wait_ground()
			if v._is_any_modal_open():
				await _clear()
				break


func _home() -> void:
	await _ride(rec["pos"])
	var cr: Object = ValleyLawLife.of(v).towns_of(v)
	for _i in 900:
		tw = cr.call(&"town", int(rec["settlement_id"])) if cr != null else null
		if tw != null and tw.live and not tw.agents.is_empty():
			return
		await physics_frame


func _until(hour: float) -> void:
	for _n in 9:
		if TownLife.hour_of(v) >= hour:
			return
		await _clear()
		await D.press(&"rest_wait")
		await D.frames(3)
		var rq := ValleyRest.of(v)
		if not rq.card_open() or not rq.choice_ids().has("wait_hour"):
			out("act", "", "cannot wait: %s" % rq.wait_refusal())
			await _shut()
			await D.frames(240)
			continue
		_mine_open = true
		rq._card.choice_selected.emit("wait_hour")
		await D.frames(8)
		_mine_open = false


## Speaks with `n` of the place by E, hears what they say of themselves, asks for the news when the page offers it.
func _people(n: int, when: String) -> void:
	await _clear()
	var st := SettlementTalk.of(v)
	var got := 0
	var tried := 0
	for a: Variant in (tw.agents if tw != null else []):
		if got >= n or tried >= n + 8:
			break
		if String(a.age) == "child" or a.phase == SettlementCrowd.PH_INDOORS or int(asked.get(a.key, 0)) == day():
			continue
		tried += 1
		await D.run_to(Vector3(a.pos.x, 0.0, a.pos.z), a.pos, 1.3)
		v.hud.ask_prompt_now()
		await D.press(&"interact")
		await D.frames(6)
		if not st.is_open():
			await _shut()
			if not st.use_key(String(a.key)):
				continue
			await D.frames(6)
		got += 1
		asked[a.key] = day()
		var who := "%s(%s)" % [a.name, a.r.get("role", "")]
		_hear("said", who, st.last_response)
		var menu: Array = st.last_response.get("menu", [])
		out("state", "menu", ", ".join(PackedStringArray(menu.map(func(m: Dictionary) -> String: return String(m["label"])))))
		if not menu.any(func(m: Dictionary) -> bool: return String(m["id"]) == "topic:rumours"):      # it may stand behind "I have some questions"
			for m: Dictionary in menu:
				if String(m["id"]) == "menu:questions":
					await _pick(st, m)
					break
		var news := false
		for m: Dictionary in st.last_response.get("menu", []):
			if String(m["id"]) == "topic:rumours":
				news = true
				await _pick(st, m)
				_hear("news", who, st.last_response)
				break
		if not news:
			out("state", "no-news", "%s has no news to be asked for" % who)
		E.look("talk %s" % when)
		if st.is_open():
			st.close()
		await D.frames(6)
	if got < n:
		out("state", "people", "%d of %d found to speak to, %s" % [got, n, when])


func _pick(st: SettlementTalk, m: Dictionary) -> void:
	st.panel.call(&"_pick", String(m["id"]), String(m["label"]))
	await D.frames(10)


func _hear(ch: String, who: String, r: Dictionary) -> void:
	for l: Dictionary in r.get("lines", []):
		out(ch, who, "[%s] %s" % [l.get("kind", ""), l.get("text", "")])


func _house(kind: String, path: Array) -> void:
	var b: Dictionary = TD.kinds_of(_mine()).get(kind, {})
	if b.is_empty():
		return
	await _clear()
	await D.go_to(b)
	_mine_open = true
	await D.press(&"interact")
	await D.frames(5)
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	for id: String in path:
		if _card().has(id):
			await D.click(id)
			await D.frames(8)
			out("news" if id.begins_with("about") or id.contains("notices") else "act", kind, "%s: %s" % [id, String(tl.last_card.get("body", ""))])
	E.look(kind)
	await _shut()
	_mine_open = false


# ------------------------------------------------------------------ a day

func _day(d: int) -> void:
	out("act", "", "---- day %d" % d)
	await _home()
	await _until(9.0)
	await _people(3, "morning")
	await _house("town_hall", ["act:read_notices"])
	await _house("inn", ["about:rumour", "about:town"])
	_world("noon")
	if d == 5 and String(opt["kill"]) == "1":
		await _strike()
	else:
		await _walk_out(d)
	await _clear()
	await _home()
	await _people(2, "evening")
	await _bed()


## The newest rumour's place within a walk; else the next settlement, a different one each day.
func _walk_out(d: int) -> void:
	var c := Vector2(rec["pos"])
	var to := Vector2.INF
	var why := ""
	var ru := ValleyLife.of(v).provider("rumours") as ValleyRumours
	for r: Dictionary in ru.book(v).open_rumours(v.local_slot):
		var at := Vector2(float(r["pos"][0]), float(r["pos"][1]))
		if at.distance_to(c) < FAR_M:
			to = at
			why = "follows the rumour: " + String(r["text"])
	if to == Vector2.INF:
		var near: Array = SettlementServices.design_of(v).settlement_recs.filter(func(r: Dictionary) -> bool: return String(r["id"]) != String(rec["id"]))
		near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["pos"] as Vector2).distance_to(c) < (b["pos"] as Vector2).distance_to(c))
		near = near.filter(func(r: Dictionary) -> bool: return (r["pos"] as Vector2).distance_to(c) < 2500.0).slice(0, 3)
		if near.is_empty():
			return
		var r: Dictionary = near[d % near.size()]
		to = r["pos"]
		why = "walks to %s, %.0f m" % [r["name"], to.distance_to(c)]
		to = c + (to - c).limit_length(FAR_M)
	out("act", "", why)
	var h0 := TownLife.hour_of(v)
	await _ride(to)
	await D.frames(240)
	E.look("out")
	out("act", "", "arrived, prompt '%s', %.1f h on the way, hp %.0f" % [D.prompt(), TownLife.hour_of(v) - h0, v.player_actor.hp])
	for _i in 2:
		await _clear()


func _strike() -> void:
	var best: Variant = null
	for a: Variant in tw.agents:
		if String(a.age) == "adult" and a.phase != SettlementCrowd.PH_INDOORS:
			best = a
			break
	if best == null:
		out("act", "", "nobody out of doors to strike")
		return
	out("act", "", "strikes %s (%s) down" % [best.name, best.r.get("role", "")])
	await D.run_to(Vector3(best.pos.x, 0.0, best.pos.z), best.pos, 1.3)
	for _i in 24:
		LJ.face(v, best.pos)
		await D.press(&"attack_light" if InputMap.has_action(&"attack_light") else &"attack")
		await D.frames(36)
		if v._is_any_modal_open():
			break
	E.look("after the blows")


func _bed() -> void:
	await _clear()
	var inn: Dictionary = TD.kinds_of(_mine()).get("inn", {})
	if inn.is_empty():
		out("state", "bed", "no inn in this place")
		await _until(23.0)
		return
	if TownLife.money_of(v.session, v.local_slot) < 40:                # (scaffolding: a week's beds; the purse is N's question, not this one)
		v.session.surfaces.credit_coin(v.local_slot, 60)
	await D.go_to(inn)
	await D.to_dusk()
	await _clear()
	await D.go_to(inn)
	_mine_open = true
	await D.press(&"interact")
	await D.frames(5)
	var t0 := TownLife.now_min(v)
	if await D.click("beds"):
		for id: String in _card():
			if id.begins_with("buy:") and (TownModel.row_of(inn, id.substr(4)).get("use", {}) as Dictionary).has("sleep"):
				await D.click(id)
				break
	await D.frames(20)
	out("act", "", "slept %.0f minutes" % (TownLife.now_min(v) - t0))
	await _shut()
	_mine_open = false
	if TownLife.now_min(v) - t0 < 200.0:
		await D.frames(600)


## What the world knows at this hour and the player may not: wars, sieges, plots, the realm he is in.
func _world(when: String) -> void:
	var s: Object = v.session
	var ch: Object = s.get(&"chronicle")
	var here := int(s.get(&"active_settlement_id"))
	var row := ["%s: followed town %s" % [when, s.call(&"settlement_name", here)], "home is %s" % rec["name"]]
	var pt: Dictionary = PlotLife.thread(v).slot(v.local_slot)
	row.append("plot %s/%s" % [pt.get("plot", 0), pt.get("stage", "")])
	if ch != null and ch.has_method(&"get_wars"):
		row.append("wars %d" % (ch.call(&"get_wars") as Array).size())
	var vs := ValleySiege.of(v)
	row.append("siege ring %d" % (ValleyWarCampaign.of(v).messenger.ring() if ValleyWarCampaign.of(v) != null and ValleyWarCampaign.of(v).messenger != null else -1))
	row.append("open rumours %d, subjects %d" % [(ValleyLife.of(v).provider("rumours") as ValleyRumours).book(v).open_count(v.local_slot), (ValleyLife.of(v).provider("rumours") as ValleyRumours).subjects(v).size()])
	row.append("law %s" % (ValleyLaw.of(s).bounty(v.local_slot) if ValleyLaw.of(s) != null else -1))
	out("state", "world", " ; ".join(PackedStringArray(row)))
