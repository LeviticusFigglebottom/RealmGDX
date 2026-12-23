extends SceneTree
## Cloud PR, brief items 1 and 6: one player, one world, three days. The same newcomer (seed 11) picks a world preset
## and a way to begin in New Journey by clicks, then plays by keys: the first hour in town (the notice board, a stall,
## the people about, the pages a player opens), then on to the third day with two nights at the Flagon.
##
##   godot --headless --path game --script res://tests/pr/pr_play_worlds.gd -- --preset=dark_age --way=sandbox --tag=w4 --out=/dir
##
## Writes to --out:
##   <tag>.json   {meta, probe, seen, talk, board, stall, pages, toasts, encounters, days, rows}   (compare_worlds.py)
##   <tag>.txt    the BLIND dossier: only words and numbers the player saw after arrival. No preset, no way to begin, no
##                New Journey text. `--tag` must be neutral (w1..w6): it is the file's name and is not printed inside.
## `probe` is what the code knows (never in the dossier): it says whether a difference exists but is not shown.
## How the body moved is counted (keys / step / tp) as QA's lib does. Real time: --day_s (seconds a day, default 150).

const QP := preload("res://tests/qa/qa_play_lib.gd")
const FT := preload("res://tests/qa/qa_play_firsttimer.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")

const PAGES := [&"open_journal", &"open_map", &"open_character", &"open_chronicle", &"open_council", &"open_crime",
	&"open_market", &"open_ledger", &"open_chronicle_book", &"open_worldline"]

var opt := {"preset": "old_empire", "way": "sandbox", "tag": "w0", "out": "user://", "seed": "11", "day_s": "150", "road_s": "210", "days": "3", "night": "0"}
var p: QP
var v: LivingValley
var out := {"meta": {}, "probe": {}, "seen": [], "talk": [], "board": [], "stall": [], "pages": {}, "days": [], "met": [], "road": []}
var _rest := {}          # words on the resting HUD, left out of what a page shows
var _known := {}
var talked := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	_run.call_deferred()


func _boot() -> bool:
	var tmp := OS.get_user_data_dir().path_join("pr_" + String(opt.tag))
	DirAccess.make_dir_recursive_absolute(tmp)
	ValleyArrival.ask_without_window = true          # the arrival card is asked as on screen; the player reads and presses it
	var launcher: RealmLauncher = FD.make_launcher(self, tmp, String(opt.tag))
	await _raw(4)
	var menu := launcher.menu_node
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	await _raw(3)
	(menu.find_child("SeedSpin", true, false) as SpinBox).value = int(opt.seed)
	await _raw(2)
	var way := menu.find_child("Experience_" + String(opt.way), true, false) as Button
	if way != null:
		way.pressed.emit()
		await _raw(3)
	# The way first: "A Land at War" picks its own world, and a world clicked after it stands.
	if String(opt.way) != "war":
		var card := menu.find_child("RealmCard_" + String(opt.preset), true, false)
		var b := card.find_child("Choose", true, false) as Button if card != null else null
		if b == null:
			print("PR BOOT FAILED: no world card")
			return false
		b.pressed.emit()
		await _raw(3)
	var promise: Array = []
	_texts(menu, promise, 200)
	out.meta = {"preset": String(menu.get(&"schema_config").active_preset_id), "way": opt.way, "seed": opt.seed, "new_journey_text": promise}
	if String(opt.way) == "ruler":
		await _raw(400)              # the crowns are counted in the background
		var crowns: Array = []
		_texts(menu.find_child("CrownBox", true, false), crowns, 60)
		out.meta["crowns"] = crowns
	var t0 := Time.get_ticks_msec()
	(menu.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
	await _raw(8)
	for _i in 30:
		await physics_frame
	out.meta["boot_ms"] = Time.get_ticks_msec() - t0
	v = launcher.active_world as LivingValley
	if v == null or v.session == null:
		var st := menu.find_child("WizardStatusLabel", true, false) as Label
		print("PR BOOT FAILED: %s" % (st.text if st != null else "no valley"))
		return false
	p.v = v
	p.j = {"ok": true, "launcher": launcher, "v": v, "tmp": tmp}
	p.t0_tick = p.tick()
	var t1 := Time.get_ticks_msec()
	while not ValleyOrientation.is_asking(v) and Time.get_ticks_msec() - t1 < 60000:
		await p.frames(1)
	if ValleyOrientation.is_asking(v):
		await p.frames(40)
		var panel: RoadChoicePanel = ValleyOrientation.of(v)._choice
		var card: Array = []
		_texts(panel, card, 40)
		note_seen("The card I arrive with", card)
		out["arrival_card"] = card
		p.log_row("the arrival card", " / ".join(PackedStringArray(card)))
		panel.buttons[0].pressed.emit()
		await p.frames(20)
	else:
		p.log_row("the arrival card", "none was asked")
	await p.frames(90)
	p._prev = p.state()
	return true


func _raw(n: int) -> void:
	for _i in n:
		await process_frame


# ------------------------------------------------------------------ eyes

func _texts(n: Node, into: Array, cap: int) -> void:
	if n == null or into.size() >= cap:
		return
	if (n is CanvasItem and not (n as CanvasItem).visible) or (n is CanvasLayer and not (n as CanvasLayer).visible):
		return
	var t := ""
	if n is Label:
		t = (n as Label).atr((n as Label).text)          # as it is drawn: the town's record name is shown as Belorgard (TownName)
	elif n is RichTextLabel:
		t = (n as RichTextLabel).atr((n as RichTextLabel).get_parsed_text())
	elif n is Button:
		t = (n as Button).atr((n as Button).text)
		if (n as Button).tooltip_text != "" and (n as Button).tooltip_text != t:
			t += " (" + (n as Button).tooltip_text + ")"
	t = t.strip_edges().replace("\n", " ")
	if t.length() > 1 and not into.has(t):
		into.append(t)
	for c: Node in n.get_children():
		_texts(c, into, cap)


## Every word on the screen now, less the resting HUD's.
func screen_words(cap := 220) -> Array:
	var all: Array = []
	_texts(p.j.launcher, all, 600)
	return all.filter(func(t: String) -> bool: return not _rest.has(t)).slice(0, cap)


func note_seen(src: String, words: Array) -> void:
	for t: String in words:
		var k := src + "|" + t
		if _known.has(k):
			continue
		_known[k] = true
		out.seen.append({"at": p.clock_str(), "played": p.played_min(), "src": src, "text": t})


# ------------------------------------------------------------------ hands

func press(action: StringName) -> void:
	for down: bool in [true, false]:
		Input.parse_input_event(QP.LJ.action_event(action, down))
		await p.frames(2)


func close() -> void:
	if await p.close_all() == 99:
		p.log_row("Esc x6", "STUCK: " + p.panel(), "key")


## Stands within the thing's reach by keys, turns to it, and presses E when E would use a thing of `kind`.
func use(kind: String, at: Vector3, stop := 1.6) -> bool:
	p.stop_on_prompt = false
	await p.go(at, stop)
	for k in 9:
		p.look_at(at)
		await p.frames(3)
		if String(v.interact_target().get("kind", "")) == kind and p.hud_prompt() != "":
			await p.key("E")
			await p.frames(8)
			return v._is_any_modal_open()
		var a := TAU * k / 8.0
		await p.walk_keys(at + Vector3(sin(a), 0, cos(a)) * stop, 0.5, 2.0)
	return false


func read_board(day: int) -> void:
	p.doing = "reading the notice board"
	if await use("deeds_board", ValleyDeeds.NOTICE_BOARD_POS):
		var w := screen_words()
		out.board.append({"day": day, "words": w})
		note_seen("The notice board, day %d" % day, w)
		p.log_row("the notice board", " / ".join(PackedStringArray(w)).left(900), "key")
	else:
		p.log_row("the notice board", "E never answered there", "key")
	await close()


func read_stall(day: int) -> void:
	p.doing = "at a stall"
	var dp := v._deeds_presenter()
	for i in 4:
		var at := dp.stall_front_at(i, v.player_actor.global_position.y)
		if at.x == 0.0 and at.z == 0.0:
			break
		if await use("deeds_stall", at, 1.2):
			var w := screen_words()
			out.stall.append({"day": day, "words": w})
			note_seen("At a market stall, day %d" % day, w)
			p.log_row("a stall", " / ".join(PackedStringArray(w)).left(900), "key")
			await close()
			return
	p.log_row("a stall", "nobody serves", "key")


## The merchant looks in at the shop he owns: its card is read, the owner's page opened, the till emptied.
func own_shop(day: int) -> void:
	var tl: Object = ValleyLife.of(v).provider("townlife")
	var owned: Dictionary = ((TownLifeLog.of(v.session).slot(v.local_slot)["parts"] as Dictionary).get("own", {}) as Dictionary).get("owned", {})
	if tl == null or owned.is_empty():
		p.log_row("his own shop", "he owns none")
		return
	var bid := String(owned.keys()[0])
	var nm := String((owned[bid] as Dictionary).get("name", "?"))
	var at: Vector3 = (tl.call(&"business", v, bid) as Dictionary).get("pos", Vector3.ZERO)
	p.stop_on_prompt = false
	await p.go(at, 1.6)
	for k in 9:
		p.look_at(at)
		await p.frames(3)
		if p.hud_prompt().contains(nm):
			break
		var a := TAU * k / 8.0
		await p.walk_keys(at + Vector3(sin(a), 0, cos(a)) * 2.0, 0.5, 2.0)
	var pr := p.hud_prompt()
	var c0 := p.purse()
	await p.key("E")
	await p.frames(8)
	for step in 3:
		var w := screen_words(80)
		note_seen("In my own shop, day %d" % day, w)
		p.log_row("his own shop (%s)" % pr, "%s | ids %s" % [" / ".join(PackedStringArray(w)).left(900), str(p.card_ids())], "key")
		var next := ""
		for want: String in (["own_collect"] if step > 0 else ["own_collect", "own_page", "own_", "keep"]):
			for id: String in p.card_ids():
				if next == "" and id.begins_with(want):
					next = id
		if next == "":
			break
		await p.press_card(next)
		await p.frames(8)
	p.log_row("out of the shop", "purse %+d" % (p.purse() - c0))
	await close()


## Talks to up to `n` people not yet spoken with: E, every question on the panel once (never charm, bribe, threaten).
func talk_round(n: int, max_s: float) -> void:
	var t0 := Time.get_ticks_msec()
	var done := 0
	var missed := {}
	while done < n and Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		var best := {}
		var bd := 90.0
		for c: Dictionary in ValleyTalk.of(v)._candidates():
			if talked.has(c.key) or missed.has(c.key):
				continue
			var d := v.player_actor.global_position.distance_to(c.pos)
			if d < bd:
				bd = d
				best = c
		if best.is_empty():
			break
		p.doing = "going to speak with " + String(best.name)
		missed[best.key] = true
		p.stop_on_prompt = false
		await p.go(best.pos, 1.8)
		for c: Dictionary in ValleyTalk.of(v)._candidates():   # they walk too
			if c.key == best.key:
				await p.walk_keys(c.pos, 1.6, 6.0)
				p.look_at(c.pos)
		await p.frames(3)
		if String(v.interact_target().get("kind", "")) != "talk" or not p.hud_prompt().containsn("talk"):     # E does what the words say
			p.log_row("wanted to speak with " + String(best.name), "E would use: " + str(v.interact_target().get("id", "")) + " " + p.hud_prompt())
			continue
		await p.key("E")
		await p.frames(8)
		if not ValleyTalk.of(v).is_open():
			await close()
			continue
		await _converse(best)
		done += 1


func _panel() -> Node:
	for n: Node in p.j.launcher.find_children("*", "", true, false):
		if n.has_method(&"speech_text") and n.has_method(&"choice_buttons") and bool(n.get(&"visible")):
			return n
	return null


func _converse(who: Dictionary) -> void:
	var dp := _panel()
	if dp == null:
		p.log_row("talk", "no talk panel found")
		await close()
		return
	var nm := (dp.get(&"_name") as Label).text
	talked[who.key] = true
	var rec := {"at": p.clock_str(), "who": nm, "role": String(who.role), "lines": [], "asked": []}
	var tried := {}
	for _q in 12:
		var said := String(tr(String(dp.call(&"speech_text"))))
		for l: String in said.split("\n", false):
			if l.strip_edges() != "" and not rec.lines.has(l.strip_edges()):
				rec.lines.append(l.strip_edges())
		var next: Button = null
		for b: Button in dp.call(&"choice_buttons"):
			var id := String(b.get_meta(&"choice_id", ""))
			if tried.has(id) or b.disabled or ["farewell", "charm", "bribe", "threat", "accept", "insult", "steal", "goad", "back"].any(func(w: String) -> bool: return id.containsn(w)):
				continue
			if next == null or b.text.containsn("ruler"):
				next = b                      # what he makes of the rulers is asked before the rest runs out
		if next == null:
			break
		tried[String(next.get_meta(&"choice_id", ""))] = true
		rec.asked.append(next.text)
		next.pressed.emit()
		await p.frames(8)
		if not ValleyTalk.of(v).is_open():
			break
	out.talk.append(rec)
	note_seen("Talking with " + nm, rec.lines)
	p.log_row("talk with %s (%s)" % [nm, rec.role], " / ".join(PackedStringArray(rec.lines)).left(1200), "click")
	await close()


func read_pages(day: int) -> void:
	for a: StringName in PAGES:
		p.doing = "opening " + String(a)
		await press(a)
		await p.frames(12)
		if v._is_any_modal_open():
			var w := screen_words()
			var nm := String(a).trim_prefix("open_").replace("_", " ")
			out.pages["%s d%d" % [nm, day]] = w
			note_seen("The %s page, day %d" % [nm, day], w)
			p.log_row("page " + nm, " / ".join(PackedStringArray(w)).left(700), "key")
		else:
			p.log_row("page " + String(a), "nothing opened", "key")
		await close()


## A road out of town and back by keys, for `max_s` real seconds: the game sets people on the road only past 85 m from
## the market cross, and only after minutes of walking (data/surfacing/wild_encounters.json pacing), so he keeps to it.
## What waits there is spoken to: the card is read, and the first answer that is not a fight is given.
func road_walk(which: int, max_s: float, until_min := -1) -> void:
	var spl: Dictionary = v.world.landscape.get(&"road_splines")
	var ids: Array = spl.keys().filter(func(id: Variant) -> bool:
		return Array(spl[id]).any(func(q: Vector2) -> bool: return q.length() > 130.0))
	ids.sort()
	if ids.is_empty():
		p.log_row("the road", "no road leads farther than 130 m from the cross")
		return
	var id := String(ids[which % ids.size()])
	var pts: Array = Array(spl[id])
	if (pts[0] as Vector2).length() > (pts[-1] as Vector2).length():
		pts.reverse()
	var way: Array = []
	for q: Vector2 in pts:
		if way.is_empty() or (way[-1] as Vector2).distance_to(q) > 12.0:
			way.append(q)
	var t0 := Time.get_ticks_msec()
	var i := 0
	var step := 1
	var far := 0.0
	var spoke := 0
	var lost := 0
	var hp_lost0 := hp_lost
	while Time.get_ticks_msec() - t0 < int(max_s * 1000.0) and lost < (8 if until_min < 0 else 40):
		if until_min >= 0 and p.tick() >= until_min:
			break
		var to := Vector3((way[i] as Vector2).x, 0, (way[i] as Vector2).y)
		p.doing = "on the road %s, toward (%d,%d)" % [id, int(to.x), int(to.z)]
		p.stop_on_prompt = _out_of_town()
		var left := await p.walk_keys(to, 3.0, 30.0, true)
		if _out_of_town() and p.fresh_prompt() != "":
			spoke += 1
			await _meet()
			continue
		if v._is_any_modal_open():
			note_seen("On the road", screen_words(60))
			await close()
		var foe := p.nearest_foe(18.0)
		if _out_of_town() and not foe.is_empty():
			var r := await p.fight(20.0, "on the road")
			out.met.append({"at": p.clock_str(), "foe": String(foe.get("name", "?")), "fight": r})
		if left > 6.0:                       # something stands in the way: round it by keys, then the next stretch
			left = await p.seek(to, 3.0, 12.0)
			if left > 6.0:
				lost += 1
				p.log_row("the road", "cannot get to (%d,%d): %.0f m short; %s" % [int(to.x), int(to.z), left, p._what_blocks(to)], "keys")
		far = maxf(far, Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z).length())
		if i + step < 0 or i + step >= way.size() or (step < 0 and (way[i] as Vector2).length() < 95.0):
			step = -step
		i = clampi(i + step, 0, way.size() - 1)
	p.stop_on_prompt = false
	var st: Dictionary = WildEncounterLog.of(v.session).slot(v.local_slot)
	var rec := {"road": id, "far_m": roundi(far), "walked_out_m": roundi(float(st.get("walked_m", 0.0))), "checks": st.get("checks", 0),
		"kinds_met": st.get("memory", []), "spoke": spoke, "stuck": lost, "health_lost": roundi(hp_lost - hp_lost0), "until": p.clock_str(), "defeats": p.defeat_events.size(), "real_s": (Time.get_ticks_msec() - t0) / 1000}
	out.road.append(rec)
	p.log_row("the road %s" % id, str(rec), "keys")


## Every drop of health since arrival, summed (a wound that heals again still counts).
var hp_lost := 0.0
var _hp_was := -1.0
var blows: Array = []          # each drop: when, how much, who stood nearest


func _watch_hp() -> void:
	if v == null or not is_instance_valid(v) or v.player_actor == null or not is_instance_valid(v.player_actor):
		return
	var h := float(v.player_actor.hp)
	if _hp_was >= 0.0 and h < _hp_was:
		hp_lost += _hp_was - h
		var by := p.nearest_foe(12.0)
		blows.append({"at": p.clock_str(), "health": snappedf(_hp_was - h, 0.1), "nearest": String(by.get("name", by.get("label", "nobody in sight"))), "place": p.place()})
	_hp_was = h


## A night outside the walls: the Flagon's bench until 20:00, then the wood's road until 23:30, then a bed.
func night_out() -> void:
	await _wait_dusk()
	for _k in 4:
		if posmod(p.tick(), 1440) >= 19 * 60 + 45:
			break
		await _wait_dusk("wait_hour")
	var midnight := p.tick() - posmod(p.tick(), 1440)
	var met0: int = out.met.size()
	p.log_row("out into the night", p.clock_str())
	await road_walk(0, 420.0, midnight + 23 * 60 + 30)
	out["night"] = (out.road[-1] as Dictionary).duplicate()
	out.night["met"] = (out.met as Array).slice(met0)
	note_seen("The night outside", ["I walked until %s; it cost me %d health." % [p.clock_str(), int(out.night.health_lost)]])


func _meet() -> void:
	var pr := p.hud_prompt()
	await p.interact("(on the road)")
	if ValleyTalk.of(v).is_open():
		for c: Dictionary in ValleyTalk.of(v)._candidates():
			if pr.contains(String(c.name)):
				await _converse(c)
				return
	var w := screen_words(60)
	var rec := {"at": p.clock_str(), "prompt": pr, "words": w}
	note_seen("On the road: " + pr, w)
	var ids := p.card_ids()
	var pick := QP.choose(ids, ["talk", "ask", "listen", "help", "share", "pay", "give", "wait"], ["fight", "attack", "steal", "rob", "kill", "burn", "enter", "descend", "sell", "buy"])
	if pick != "" and v._is_any_modal_open():
		await p.press_card(pick)
		await p.frames(8)
		var after := screen_words(60).filter(func(t: String) -> bool: return not w.has(t))
		rec["chose"] = pick
		rec["then"] = after
		note_seen("After I answered", after)
	out.met.append(rec)
	await close()


func _wait_dusk(what := "wait_dusk") -> void:
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await p.go(door + od * 2.0, 0.6)
	for k in 9:
		p.look_at(door + od * 10.0)
		await p.frames(3)
		if p.hud_prompt().containsn("rest"):
			break
		var a := TAU * k / 8.0
		await p.walk_keys(door + od * 2.0 + Vector3(sin(a), 0, cos(a)) * 1.5, 0.4, 3.0)
	if not p.hud_prompt().containsn("rest"):
		return
	await p.key("E")
	await p.frames(10)
	var rq := ValleyRest.of(v)
	if rq.card_open() and rq.choice_ids().has(what):
		rq._card.choice_selected.emit(what)
		await p.frames(10)
	p.log_row("wait at the Flagon (%s)" % what, p.clock_str(), "click")
	await close()


func _out_of_town() -> bool:
	return Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z).length() > 55.0


func to_night() -> void:
	for _k in 6:
		var m := posmod(p.tick(), 1440)
		var d0 := p.tick()
		var slept := await p.sleep_flagon("(toward the night)")
		if slept >= 240 and (m >= 18 * 60 or m < 5 * 60 or posmod(p.tick(), 1440) < 11 * 60):
			return
		if p.tick() - d0 < 20:
			await p.roam(FT.TOWN, p.played_min() + 40, func(_i: PackedStringArray, _t: String) -> String: return "", 25.0)


# ------------------------------------------------------------------ what the code knows (not in the dossier)

func probe(label: String) -> void:
	var s := v.session
	var ch: Object = s.chronicle
	var town := {}
	for x: Variant in ch.call(&"get_settlements"):
		if int((x as Dictionary).get("id", 0)) == s.active_settlement_id:
			town = (x as Dictionary).duplicate()
	var realms: Array = []
	for r: Variant in ch.call(&"get_realms"):
		realms.append(r)
	var pr := {"date": String(ch.call(&"get_date")), "town": town, "realms": realms, "n_settlements": (ch.call(&"get_settlements") as Array).size(),
		"prices": ch.call(&"get_settlement_prices", s.active_settlement_id), "situations": ch.call(&"get_active_situations", s.active_settlement_id),
		"overrides": s.game_session.config_overrides, "climate": String(s.weather_sim.get(&"biome_id")) if s.weather_sim != null else "",
		"purse": p.purse(), "hp": roundi(v.player_actor.hp), "town_shown": s.settlement_name(), "goal": p.goal(), "quests": p.quests(), "items": p.items()}
	out.probe[label] = pr


func day_mark(day: int) -> void:
	out.days.append({"day": day, "at": p.clock_str(), "purse": p.purse(), "hp": roundi(v.player_actor.hp), "needs": p.needs(), "goal": p.goal(), "quests": p.quests(),
		"defeats": p.defeat_events.size()})
	note_seen("My own state", ["Day %d, %s: purse %d, health %d, %s; I am told: %s; my errands: %s" % [day, p.clock_str(), p.purse(), roundi(v.player_actor.hp), p.needs(), p.goal(), ", ".join(PackedStringArray(p.quests()))]])


func write_all() -> void:
	out["toasts"] = p.toasts
	out["prompts"] = p.prompt_log
	out["goal_log"] = p.goal_log
	out["how"] = p.how
	out["blows"] = blows
	out["stuck"] = p.stuck_spots.size()
	out["errors"] = {"count": p.trap.count, "lines": p.trap.lines}
	out["rows"] = p.rows
	var dir := String(opt.out)
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join(String(opt.tag) + ".json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " ", false))
	f.close()
	var rows: Array = out.seen.duplicate()
	for t: Dictionary in p.toasts:
		rows.append({"at": t.at, "played": t.played, "src": "The game told me", "text": t.text})
	for t: Dictionary in p.prompt_log:
		rows.append({"at": t.at, "played": t.played, "src": "I could do", "text": t.text})
	var order := range(rows.size())
	order.sort_custom(func(a: int, b: int) -> bool: return int(rows[a].played) < int(rows[b].played) or (int(rows[a].played) == int(rows[b].played) and a < b))
	var tx := PackedStringArray(["A traveller's three days. Everything below is what was on the screen after arrival, in order.", ""])
	var src := ""
	for i: int in order:
		var r: Dictionary = rows[i]
		if String(r.src) != src:
			src = String(r.src)
			tx.append("\n[%s] %s" % [r.at, src])
		tx.append("  - " + String(r.text))
	var g := FileAccess.open(dir.path_join(String(opt.tag) + ".txt"), FileAccess.WRITE)
	g.store_string("\n".join(tx) + "\n")
	g.close()


func _run() -> void:
	p = QP.new(self, String(opt.tag))
	var wall := Time.get_ticks_msec()
	if not await _boot():
		quit(1)
		return
	var rest: Array = []
	_texts(p.j.launcher, rest, 600)
	note_seen("On arrival", rest)
	if v._is_any_modal_open():             # who you are, your place: read, then Esc
		await close()
		rest.clear()
		_texts(p.j.launcher, rest, 600)
	for t: String in rest:
		_rest[t] = true
	process_frame.connect(_watch_hp)
	probe("arrival")
	day_mark(1)
	var day_s := float(opt.day_s)
	await read_board(1)
	await read_stall(1)
	if String(opt.way) == "trade":
		await own_shop(1)
	await talk_round(6, day_s * 0.6)
	await read_pages(1)
	probe("hour1")
	write_all()
	print("== FIRST HOUR done: played %d min, wall %d s" % [p.played_min(), (Time.get_ticks_msec() - wall) / 1000])
	if int(opt.days) == 1:                 # the first day alone (the seeds compared): the road, then the evening
		await road_walk(0, float(opt.road_s))
	else:
		if int(opt.night) == 1:
			await night_out()
		await to_night()
	for day: int in [2, 3] if int(opt.days) > 1 else []:
		day_mark(day)
		await read_board(day)
		await talk_round(5, day_s * 0.5)
		await read_stall(day)                 # the stalls open at half past seven
		if String(opt.way) == "trade":
			await own_shop(day)
		await road_walk(day - 2, float(opt.road_s))
		if day == 3:
			await read_pages(3)
		probe("day%d" % day)
		write_all()
		if day == 2:
			await to_night()
	# The last evening: to the Flagon, wait for dusk there, and speak with whoever is about.
	for _k in 3:
		if posmod(p.tick(), 1440) >= 18 * 60:
			break
		await _wait_dusk()
	talked.clear()
	await p.go(Vector3(0, 0, -8), 3.0)          # away from the Flagon's door, where E would take him in
	await talk_round(4, day_s * 0.4)
	probe("evening")
	day_mark(4)
	write_all()
	print("== DONE %s: played %d min, wall %d s, errors %d, how %s, clock %s" % [opt.tag, p.played_min(), (Time.get_ticks_msec() - wall) / 1000, p.trap.count, str(p.how), p.clock_str()])
	await p.finish()
	quit(0)
