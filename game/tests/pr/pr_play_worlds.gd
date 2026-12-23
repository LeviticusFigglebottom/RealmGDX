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

## Out of the walls and back: where a walker meets the road, the wood and whoever waits there.
const COUNTRY := [Vector3(60, 0, 40), Vector3(90, 0, 60), Vector3(110, 0, 0), Vector3(80, 0, -70), Vector3(0, 0, -100),
	Vector3(-80, 0, -60), Vector3(-90, 0, 30), Vector3(-30, 0, 90)]
const PAGES := [&"open_journal", &"open_map", &"open_character", &"open_chronicle", &"open_council", &"open_crime",
	&"open_market", &"open_ledger", &"open_chronicle_book", &"open_worldline"]

var opt := {"preset": "old_empire", "way": "sandbox", "tag": "w0", "out": "user://", "seed": "11", "day_s": "150"}
var p: QP
var v: LivingValley
var out := {"meta": {}, "probe": {}, "seen": [], "talk": [], "board": [], "stall": [], "pages": {}, "days": [], "met": []}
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
		t = (n as Label).text
	elif n is RichTextLabel:
		t = (n as RichTextLabel).get_parsed_text()
	elif n is Button:
		t = (n as Button).text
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
		if String(v.interact_target().get("kind", "")) != "talk":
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
		var said := String(dp.call(&"speech_text"))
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


## Out in the country for `max_s` real seconds: what stops him there is read; what bites is fought.
func country(max_s: float, from_i: int) -> void:
	var t0 := Time.get_ticks_msec()
	var i := from_i
	while Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		p.stop_on_prompt = _out_of_town()     # in the streets he does not stop: that was the town's round
		var to: Vector3 = COUNTRY[i % COUNTRY.size()]
		p.doing = "in the country, toward (%d,%d)" % [int(to.x), int(to.z)]
		await p.walk_keys(to, 3.0, 25.0, true)
		if _out_of_town() and p.fresh_prompt() != "":
			var pr := p.hud_prompt()
			await p.interact("(country)")
			var w := screen_words(60)
			out.met.append({"at": p.clock_str(), "prompt": pr, "words": w})
			note_seen("On the way: " + pr, w)
			await close()
		var foe := p.nearest_foe(18.0)
		if _out_of_town() and not foe.is_empty():
			var fw := String(foe.get("name", foe.get("label", foe.get("kind", "?"))))
			var r := await p.fight(12.0, "in the country")
			out.met.append({"at": p.clock_str(), "foe": fw, "fight": r})
			note_seen("A fight", ["%s: my health %d -> %d%s" % [fw, int(r.hp0), int(r.hp1), ", beaten down" if bool(r.downed) else ""]])
		i += 1
	p.stop_on_prompt = false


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
	probe("arrival")
	day_mark(1)
	var day_s := float(opt.day_s)
	await read_board(1)
	await read_stall(1)
	await talk_round(6, day_s * 0.6)
	await read_pages(1)
	probe("hour1")
	write_all()
	print("== FIRST HOUR done: played %d min, wall %d s" % [p.played_min(), (Time.get_ticks_msec() - wall) / 1000])
	await country(day_s * 0.25, 0)
	await to_night()
	for day: int in [2, 3]:
		day_mark(day)
		await read_board(day)
		await talk_round(5, day_s * 0.5)
		await read_stall(day)                 # the stalls open at half past seven
		await country(day_s * 0.4, 3 * (day - 1))
		if day == 3:
			await read_pages(3)
		probe("day%d" % day)
		write_all()
		if day == 2:
			await to_night()
	day_mark(4)
	write_all()
	print("== DONE %s: played %d min, wall %d s, errors %d, how %s, clock %s" % [opt.tag, p.played_min(), (Time.get_ticks_msec() - wall) / 1000, p.trap.count, str(p.how), p.clock_str()])
	await p.finish()
	quit(0)
