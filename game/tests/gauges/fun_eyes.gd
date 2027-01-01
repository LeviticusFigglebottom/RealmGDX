extends "res://tests/gauges/fun_qa_lib.gd"
## Fun gauge: QA's eyes and hands with a journal. Everything the player is shown, offered, told, given or hurt by goes
## into one file, a JSON row each, with the second of play and the minute of the game's clock. tools/gauges/fun.py
## counts it; nothing is judged here. Each frame's time goes to exactly one of these:
##   walking  the hero's body moves more than half a metre a second (feet or horse) with no page open
##   reading  a page, card or talk is open; the driver keeps it open for its new words at 200 words a minute
##   acting   a foe is on him, he swung in the last three seconds, or pressed a key in the last second
##   waiting  none of these: he stands
##   helped   the harness carried the body (QA's "step", a teleport or a call): this is not play and is shown apart
##   skipped  the game passes hours by itself (sleep, "until dusk", a trip, a scene that loads)

const CARD := preload("res://ui/interaction_card.gd")
const WPS := 200.0 / 60.0           # reading speed, words a second
const PAGE_MAX_S := 45.0            # nobody reads a whole codex page: a page takes at most this long
const FAST := 4.0                   # time runs this much faster while he only stands or reads (fewer frames)
const DANGER_M := 15.0
const ALDRIC := "duelist_ser_aldric"

var out: FileAccess = null
var span := {}                      # the running stretch of one class: {cls, t, s, m}
var last_press := -99.0
var last_swing := -99.0
var helped := false
var in_inn := false
var cur_prompt := ""
var texts_read := {}
var words_read := 0
var known_foes := {}
var _st := {}
var _n := 0
var _g := 0
var _g_last := -1
var _pos := Vector3.INF
var _cells := {}
var _strip: Object = null
var _talk: Object = null
var _pg := ""
var _pg_goal := ""
var _hp := -1.0
var _defeats := -1
var _inn_panel := false
var let_be_until := -99.0          # a foe that only howls from its ground (it turns back before it bites) is let be until then
var _spar_t := -99.0               # the last second in which Ser Aldric's bout was on
var _toast_t := 0.0
var _toast_was := ""


func open_journal(path: String, head: Dictionary) -> void:
	out = FileAccess.open(path, FileAccess.WRITE)
	ev("head", head)
	tree.process_frame.connect(_frame)


func ev(k: String, d := {}) -> void:
	if out == null:
		return
	var r := {"k": k, "t": snappedf(sim_s, 0.1), "g": _g}
	r.merge(d)
	out.store_line(JSON.stringify(r))
	out.flush()


func in_valley() -> bool:
	return is_instance_valid(v) and v.is_inside_tree() and v.session != null and v.player_actor != null and j.has("launcher") \
		and (j["launcher"] as RealmLauncher).active_world == v


func body() -> RigActor:
	if in_valley():
		return v.player_actor
	var w: Variant = (j["launcher"] as RealmLauncher).active_world if j.has("launcher") else null
	if w is Node and is_instance_valid(w) and (w as Node).get(&"pc") != null:
		return ((w as Node).get(&"pc") as PlayerController).actor
	return null


func _frame() -> void:
	var dt := tree.root.get_process_delta_time()
	sim_s += dt
	_n += 1
	if not j.has("launcher"):
		return
	var a := body()
	var here := in_valley()
	_inn_panel = false
	if in_inn and not here and a != null:
		var pn: Variant = (j["launcher"] as RealmLauncher).active_world.get(&"panel")
		_inn_panel = pn is DialoguePanel and (pn as DialoguePanel).visible
	var moved := 0.0
	if a != null and _pos != Vector3.INF:
		moved = Vector2(a.global_position.x - _pos.x, a.global_position.z - _pos.z).length()
	_pos = a.global_position if a != null else Vector3.INF
	if here:
		_g = played_min()
		if _g_last >= 0 and _g - _g_last > 4:
			ev("skip", {"min": _g - _g_last, "doing": doing})
		_g_last = _g
	var c := _class_of(here, a, moved, dt)
	if c != String(span.get("cls", "")) or float(span.get("s", 0.0)) > 20.0:
		close_span()
		span = {"cls": c, "s": 0.0, "m": 0.0, "g0": _g}
	span.s = float(span.s) + dt
	if moved < 3.0:
		span.m = float(span.m) + moved
	if here:
		_look()
	if int(sim_s / 60.0) != int((sim_s - dt) / 60.0):
		print("    PACE frame %d, %.0f s of play, %.0f s on the wall, %s" % [_n, sim_s, Time.get_ticks_msec() / 1000.0, doing])


func close_span() -> void:
	if not span.is_empty() and float(span.s) > 0.0:
		ev("span", {"cls": span.cls, "s": snappedf(float(span.s), 0.01), "m": snappedf(float(span.m), 0.1), "g0": span.g0})
	span = {}


func _class_of(here: bool, a: RigActor, moved: float, dt: float) -> String:
	if helped:
		return "helped"
	if a == null or (here and ValleyPassage.is_running(v)):
		return "skipped"
	if (here and v._is_any_modal_open()) or _inn_panel:
		return "reading"
	if here and _n % 6 == 0:
		_fighting = _foe_on_him()
	if (here and _fighting) or sim_s - last_swing < 3.0 or sim_s - last_press < 1.0:
		return "acting"
	_speed = lerpf(_speed, moved / maxf(dt, 0.001), minf(1.0, dt * 3.0))      # over about a third of a second
	return "walking" if _speed > 0.5 else "waiting"


var _fighting := false
var _speed := 0.0


## Ser Aldric's friendly bout: asked for, bloodless, and no danger.
func bout_on() -> bool:
	return bool(v.combat_encounters.get_target_status(ALDRIC).get("spar_active", false))


func _foe_on_him() -> bool:
	for r: Dictionary in foes():
		if String(r.get("kind", "")) != "dummy" and (bool(r.get("aggro", false)) or String(r.get("state", "")) == "windup") \
				and v.player_actor.global_position.distance_to(r["pos"]) < DANGER_M:
			return true
	return false


## Nobody strolls on with a wolf at his heels.
func foe_stops() -> bool:
	return _fighting and (sim_s > let_be_until or not nearest_foe(5.0).is_empty())


## What changed for him since the last look: words on the screen, his purse and pack, his errands, his health, his foes.
func _look() -> void:
	observe()
	# QA's eyes see a notice when the words on the line change, so the same notice twice running is one to them. Here the
	# line's own clock tells: wound up again under the same words, it was shown again.
	var tt := float(v.hud.get(&"_status_toast_timer"))
	if tt > _toast_t + 0.2 and _last_toast_text == _toast_was and _toast_was != "":
		_toast(_toast_was.get_slice("\n", 0), "again")
	_toast_t = tt
	_toast_was = _last_toast_text
	if v.caption_strip != _strip and v.caption_strip != null:
		_strip = v.caption_strip
		v.caption_strip.caption_displayed.connect(func(r: Dictionary) -> void:
			if bool(r.get("is_dialogue", false)):          # the rest are captions of sounds
				ev("line", {"who": "", "text": String(r.get("text", "")), "via": "called out"}))
	var tk := ValleyTalk.of(v)
	if tk != _talk:
		_talk = tk
		tk.responded.connect(func(r: Dictionary) -> void: _said(r, "talk"))
	var pr := hud_prompt()
	if pr != cur_prompt:
		cur_prompt = pr
		if pr != "":
			ev("prompt", {"text": pr})
	var g := goal()
	if g != _pg_goal and g != "":
		_pg_goal = g
		ev("goal", {"text": g})
	if bout_on():
		_spar_t = sim_s
	var spar := sim_s - _spar_t < 3.0      # a lost bout ends in the moment of the last blow
	var hp := v.player_actor.hp
	if _hp >= 0.0 and hp < _hp - 0.5:
		ev("hurt", {"hp": roundi(hp), "by": roundi(_hp - hp), "spar": spar})
	_hp = hp
	var ds := int(v.get(&"_defeat_seq"))
	if _defeats >= 0 and ds > _defeats:
		ev("defeat", {"plan": str(v.defeat_plan).left(200), "spar": spar})
	_defeats = ds
	if _n % 10 == 0:
		for r: Dictionary in foes():
			var id := String(r.get("id", ""))
			var d := v.player_actor.global_position.distance_to(r["pos"])
			if d < DANGER_M and not known_foes.has(id) and String(r.get("kind", "")) != "dummy" and (bool(r.get("hostile", false)) or bool(r.get("aggro", false))):
				known_foes[id] = true
				ev("danger", {"name": String(r.get("name", id)), "m": roundi(d), "aggro": bool(r.get("aggro", false)), "spar": id == ALDRIC})
	if _n % 30 == 0:
		note_state()
		var c := Vector2i(floori(_pos.x / 40.0), floori(_pos.z / 40.0))
		if not _cells.has(c) and not helped:
			_cells[c] = true
			ev("ground", {"cell": str(c)})


## His state against the last look; one row for each thing that changed.
func note_state() -> void:
	var led := v.session.quest_log
	var now := {"purse": purse(), "items": items(), "skills": skills(), "markers": markers(), "place": v._last_district_name,
		"rumours": led.get_rumors(v.local_slot).size(), "journal": (v.session.surfaces.player_state(v.local_slot).get("journal", []) as Array).size()}
	var q := {}
	for e: Dictionary in led.get_entries(v.local_slot, ""):
		q[String(e.get("quest_id", e.get("id", "?")))] = [String(e.get("status", "")), String(e.get("title", "")), String(e.get("objective", ""))]
	now["quests"] = q
	if not _st.is_empty():
		if now.purse != _st.purse:
			ev("purse", {"by": int(now.purse) - int(_st.purse), "now": now.purse})
		for k: String in ["items", "skills"]:
			var was: Dictionary = _st[k]
			for i: String in (now[k] as Dictionary):
				var by := float(now[k][i]) - float(was.get(i, 0.0))
				if by > 0.0:
					ev("gain", {"what": k, "id": i, "by": by})
		for m: String in now.markers:
			if not (_st.markers as Array).has(m):
				ev("marker", {"text": m})
		if now.place != _st.place:
			ev("place", {"text": now.place})
		for k2: String in ["rumours", "journal"]:
			if now[k2] > _st[k2]:
				ev(k2, {"by": int(now[k2]) - int(_st[k2])})
		for id: String in q:
			var o: Variant = (_st.quests as Dictionary).get(id)
			if o == null or (o as Array)[0] != q[id][0]:
				ev("quest", {"id": id, "status": q[id][0], "title": q[id][1], "was": "" if o == null else o[0]})
	_st = now


func _toast(line: String, ch: String) -> void:
	super._toast(line, ch)
	ev("notice", {"text": line, "ch": ch, "since_key": snappedf(sim_s - last_press, 0.1)})


## What somebody said to him, and what he may answer.
func _said(r: Dictionary, via: String) -> void:
	for l: Variant in r.get("lines", []):
		if l is Dictionary:
			ev("line", {"who": str((l as Dictionary).get("who", "")), "text": String((l as Dictionary).get("text", "")), "via": via})
	_offer("talk", "talk with %s" % str(r.get("npc", "")), r.get("menu", []))


func _offer(kind: String, title: String, rows: Array) -> void:
	var opts: Array = []
	for m: Variant in rows:
		if m is Dictionary:
			opts.append({"id": String((m as Dictionary).get("id", "")), "text": String((m as Dictionary).get("text", (m as Dictionary).get("label", ""))).left(90),
				"on": bool((m as Dictionary).get("enabled", true))})
	ev("offer", {"kind": kind, "title": title, "opts": opts})


# ------------------------------------------------------------------ hands

func key(name: String, hold_frames := 1) -> void:
	last_press = sim_s
	ev("press", {"key": name, "prompt": cur_prompt if name == "E" else ""})
	await super.key(name, hold_frames)


func click_left(hold := 2) -> void:
	last_swing = sim_s
	await super.click_left(hold)


## Standing or reading for `sec` seconds of the game, with time running faster (the clock and the people run with it).
func pass_s(sec: float) -> void:
	var end := sim_s + sec
	Engine.time_scale = FAST if sec > 0.5 else 1.0
	while sim_s < end:
		await tree.process_frame
	Engine.time_scale = 1.0


## Reads what is on the open page: only the words he has not read before take time.
func read(text: String) -> void:
	var n := 0
	for part: String in text.split("\n"):
		var p := part.strip_edges()
		if p == "" or texts_read.has(p):
			continue
		texts_read[p] = true
		n += p.split(" ", false).size()
	words_read += n
	if n > 0:
		ev("read", {"words": n})
		await pass_s(minf(n / WPS, PAGE_MAX_S))


## The open choices, whatever system drew them: [{node, title, body, choices: [{id, text, enabled}]}]
func open_cards() -> Array:
	var got: Array = []
	if in_valley() and LJ.StallHand.is_open(v):
		var w := LJ.StallHand.spec(v)
		got.append({"node": LJ.StallHand.window(v), "title": w["title"], "body": w["body"], "notice": "", "choices": w["choices"]})
	for c: Node in tree.root.find_children("*", "Control", true, false):
		if c.get_script() == CARD and bool(c.call(&"is_open")) and (c as Control).is_visible_in_tree():
			var s: Dictionary = c.get(&"_spec")
			got.append({"node": c, "title": String(s.get("title", "")), "body": String(s.get("body", "")), "notice": String((s.get("notice", {}) as Dictionary).get("text", "")),
				"choices": s.get("choices", [])})
	return got


func panel_words(root: Node) -> String:
	var bits: Array = []
	_collect_text(root, bits)
	return "\n".join(bits)


## Clicks a card's button; says what became of it: what changed in his state and what he was told.
func click_choice(card: Dictionary, id: String) -> void:
	note_state()
	var s0 := str(_st)
	var n0 := toasts.size()
	var g0 := tick()
	last_press = sim_s
	var at_stall: bool = in_valley() and LJ.StallHand.is_open(v) and card.node == LJ.StallHand.window(v)
	var b: Button = null if at_stall else (card.node as CARD).choice_button(id)
	keys_used["click"] = int(keys_used.get("click", 0)) + 1
	var label := ""
	for c: Dictionary in card.choices:
		if String(c.get("id", "")) == id:
			label = String(c.get("text", ""))
	ev("press", {"key": "click", "prompt": "%s: %s" % [card.title, label]})
	if at_stall:
		LJ.StallHand.press(v, id)
	elif b != null:
		b.pressed.emit()
		LJ.through_counter(v)
	await settle()
	var said := " / ".join(PackedStringArray(toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text))))
	for c2: Dictionary in open_cards():
		said += " / " + String(c2.notice)
	if in_valley():
		note_state()
		ev("outcome", {"card": card.title, "id": id, "label": label, "changed": str(_st) != s0, "clock": tick() - g0, "said": said.left(300)})


func settle() -> void:
	await wait_frames(12)
	var g := 0
	while (not in_valley() or ValleyPassage.is_running(v)) and g < 6000 and (j["launcher"] as RealmLauncher).active_scene_id != "inn":
		g += 1
		await tree.process_frame
	await wait_frames(8)


## `n` sixtieths of a second of the game, whatever the frame rate of the run (at least one frame).
func wait_frames(n: int) -> void:
	var end := sim_s + float(n) / 60.0 - 0.001
	await tree.process_frame
	while sim_s < end:
		await tree.process_frame


## QA's frames() are sixtieths too.
func frames(n: int) -> void:
	await wait_frames(n)


# ------------------------------------------------------------------ feet

## Walks by keys: round the town's walls by the residents' own route corners (a person sees the wall and walks round
## it), then QA's straight walk, then a try to either side; only then does the harness carry him the rest ("helped").
func go(to: Vector3, stop := 1.5, sprint := true) -> String:
	_stopped_for = ""
	var a := v.player_actor.global_position
	if not v._in_dungeon and v.ai_director != null and v.ai_director.nav != null:
		var path: PackedVector2Array = v.ai_director.nav.find_path(Vector2(a.x, a.z), Vector2(to.x, to.z))
		for i in maxi(0, path.size() - 1):
			if path[i].distance_to(Vector2(a.x, a.z)) < 1.0:
				continue
			var l := await walk_keys(Vector3(path[i].x, 0, path[i].y), 0.8, 60.0, sprint)
			if l > 2.0 or _stopped_for != "" or v._is_any_modal_open():
				break
	if _stopped_for != "":
		return "keys(stopped for prompt)"
	var left := await walk_keys(to, stop, 90.0, sprint)
	if left > stop + 0.5 and _stopped_for == "" and not v._is_any_modal_open() and not v.player_actor.is_down():
		left = await round_it(to, stop)
	if left <= stop + 0.5:
		return "keys"
	if _stopped_for != "":
		return "keys(stopped for prompt)"
	if v._is_any_modal_open() or v.player_actor.is_down() or not in_valley():
		return "keys(interrupted)"
	helped = true
	ev("helped", {"m": roundi(left), "at": place(), "to": "(%d,%d)" % [roundi(to.x), roundi(to.z)], "on": _what_blocks(to).left(160)})
	await _step_to(to, stop)
	helped = false
	how["step"] += 1
	return "keys+step(%.0f m)" % left


## Against something: a few steps to each side in turn, then on again.
func round_it(to: Vector3, stop: float) -> float:
	var left := 999.0
	for off: float in [60.0, -60.0, 100.0, -100.0]:
		var p := v.player_actor.global_position
		var d := Vector2(to.x - p.x, to.z - p.z).normalized().rotated(deg_to_rad(off)) * 7.0
		await walk_keys(Vector3(p.x + d.x, 0, p.z + d.y), 0.6, 4.0, true)
		if _stopped_for != "" or v._is_any_modal_open() or v.player_actor.is_down():
			return 999.0
		var q := v.player_actor.global_position
		var was := Vector2(to.x - q.x, to.z - q.z).length()
		left = await walk_keys(to, stop, 90.0, true)
		if left <= stop + 0.5 or _stopped_for != "":
			return left
		if was - left > 15.0:              # past it, and against the next thing: it counts as a new try
			return await round_it(to, stop)
	return left


# ------------------------------------------------------------------ QA's duel (game/tests/qa/pt2/pt_lib.gd of origin/claude/cloud-qa-one 982fd4b3f)

func mouse(button: int, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button as MouseButton
	ev.pressed = pressed
	Input.parse_input_event(ev)


func raw_key(kc: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = kc as Key
	ev.physical_keycode = kc as Key
	ev.pressed = pressed
	Input.parse_input_event(ev)


## Seconds until the nearest winding-up foe's blow (999: none), as the telegraph shows it.
func blow_in(max_m := 5.0) -> Dictionary:
	var best := {"t": 999.0}
	var p := v.player_actor.global_position
	for r: Dictionary in foes():
		if String(r.get("state", "")) != "windup" or p.distance_to(r["pos"]) > max_m:
			continue
		var w := float(r.get("windup_sec", 0.6))
		var t := w * (1.0 - float(r.get("windup_frac", 0.0)))
		if t < float(best.t):
			best = {"t": t, "seen": w - t, "id": r.id, "heavy": bool(r.get("heavy", false)), "name": r.get("name", "")}
	return best


## One fight. style: "mash" (left mouse whenever in reach), "guard" (right mouse held, a cut after each blow),
## "parry" (right mouse tapped just before the blow lands, then a cut), "dodge" (Alt with a side key, then a cut).
## Answers a tell only once it has been on show for `react` seconds. Ends when no hostile foe is within `max_m`, the
## hero is down or the time is up. Counts are of what happened, not of what was meant.
func duel(style: String, max_s := 60.0, note := "", max_m := 30.0, react := 0.2) -> Dictionary:
	doing = "fight (%s) %s" % [style, note]
	var a := v.player_actor
	for _w in 40:                         # not begun lying down
		if not a.is_down():
			break
		await idle(0.25)
	var hp0 := a.hp
	var start := _now()
	var st := {"swings": 0, "guards": 0, "dodges": 0, "blows_seen": 0, "hurt_times": 0, "hurt_hp": 0.0, "foe_hp_taken": 0.0,
		"foe_hits": 0, "staggered_foes": 0, "kills": 0, "walk_frames": 0, "no_foe_reach_s": 0.0, "states": {}}
	var foe_hp := {}
	var foe_state := {}
	var foe_names := {}
	var answered := {}
	var last_hp := a.hp
	var res := {}                        # what each blow that met him did: blocked, parried, dodged, hit...
	var seen_ev := {str(a.last_hit): true}   # the last blow of the duel before is not this one's (the weapons lane's find)
	var guard := false
	var side := KEY_A
	var next_swing := 0
	var last_raise := 0
	var last_open := _now()
	var tl: PackedStringArray = []
	var last_contact := start
	var downed := false
	var seq := 0
	while _now() - start < int(max_s * 1000.0):
		var now := _now()
		if a.downed_t >= 0.0 or a.dead or a.is_down():
			downed = true
			break
		if v._is_any_modal_open():
			tl.append("%.1f modal %s" % [(now - start) / 1000.0, panel()])
			break
		var f := {}
		var bd := max_m
		for r: Dictionary in foes():
			var id := String(r.id)
			var fhp := float(r.get("hp", 0.0))
			foe_names[id] = String(r.get("name", ""))
			if foe_hp.has(id) and fhp < float(foe_hp[id]) - 0.01:
				st.foe_hits += 1
				st.foe_hp_taken += float(foe_hp[id]) - fhp
				last_contact = now
			foe_hp[id] = fhp
			var s1 := String(r.get("state", ""))
			if s1 != String(foe_state.get(id, "")):
				if s1 == "windup":
					st.blows_seen += 1
					answered[id] = false
				if s1 == "staggered":
					st.staggered_foes += 1
				foe_state[id] = s1
				if tl.size() < 60:
					tl.append("%.1f %s:%s" % [(now - start) / 1000.0, id.right(12), s1])
			st.states[s1] = int(st.states.get(s1, 0)) + 1
			var d := a.global_position.distance_to(r["pos"])
			if String(r.get("kind", "")) == "dummy" or (v._in_dungeon and not bool(r.get("aggro", false)) and d > 6.0):
				continue
			if d < bd and (bool(r.get("hostile", false)) or bool(r.get("aggro", false)) or note.contains("start")):
				bd = d
				f = r
		if a.last_hit is Dictionary and not (a.last_hit as Dictionary).is_empty():
			var lk := str(a.last_hit)
			if not seen_ev.has(lk):
				seen_ev[lk] = true
				var rk := String((a.last_hit as Dictionary).get("result", "?"))
				res[rk] = int(res.get(rk, 0)) + 1
		if a.hp < last_hp - 0.01:
			st.hurt_times += 1
			st.hurt_hp += last_hp - a.hp
			last_contact = now
			if tl.size() < 60:
				tl.append("%.1f HURT %.0f (hp %.0f)" % [(now - start) / 1000.0, last_hp - a.hp, a.hp])
		last_hp = a.hp
		if f.is_empty():
			break
		if note.contains("start") and now - start > 1500 and (String(f.id) == ALDRIC and not bout_on() or bd < 3.0 and now - last_contact > 10000):
			break                         # the bout is over, or he and the other have stood face to face for ten seconds: nobody waits on (the gauge's change)
		look_at(f["pos"])
		var reach := 1.9 + float(f.get("radius", 0.45)) * 0.5
		if bd > reach:
			Input.action_press(&"move_forward")
			st.walk_frames += 1
		else:
			Input.action_release(&"move_forward")
		var b := blow_in(5.0)
		var landing := false                  # a blow on its way: the guard stays up until it is past
		for r2: Dictionary in foes():
			if String(r2.get("state", "")) in ["active", "attack"] and a.global_position.distance_to(r2["pos"]) < 5.0:
				landing = true
		var tell: bool = float(b.t) < 90.0 and float(b.get("seen", 0.0)) >= react
		match style:
			"guard":
				var want := (float(b.t) < 90.0 and tell) or (guard and landing)
				if want != guard:
					mouse(MOUSE_BUTTON_RIGHT, want)
					guard = want
					st.guards += int(want)
			"parry":
				if landing and not guard and now - last_raise > 500:
					last_raise = now
					mouse(MOUSE_BUTTON_RIGHT, true)
					guard = true
					st.guards += 1
				elif guard and float(b.t) > 90.0 and not landing:
					mouse(MOUSE_BUTTON_RIGHT, false)
					guard = false
			"dodge":
				if tell and float(b.t) < 0.22 and not bool(answered.get(b.get("id", ""), false)):
					answered[b.id] = true
					st.dodges += 1
					side = KEY_D if side == KEY_A else KEY_A
					raw_key(side, true)
					raw_key(KEY_ALT, true)
					await tree.physics_frame
					observe()
					raw_key(KEY_ALT, false)
					await tree.physics_frame
					raw_key(side, false)
		var may := bd <= reach + 0.2 and now >= next_swing and not guard
		if style != "mash" and (float(b.t) < 90.0 or landing):
			may = false
		if may and style in ["guard", "parry"] and String(f.get("state", "")) not in ["recover", "staggered", "reel"] and now - last_open > 3500:
			pass                          # (nothing has come for a while: he opens)
		elif may and style in ["guard", "parry"] and String(f.get("state", "")) not in ["recover", "staggered", "reel"]:
			may = false                   # a careful man strikes when the other has struck
		if style in ["guard", "parry"] and String(f.get("state", "")) in ["recover", "staggered", "reel"]:
			last_open = now
		if may:
			mouse(MOUSE_BUTTON_LEFT, true)
			await tree.physics_frame
			observe()
			await tree.physics_frame
			mouse(MOUSE_BUTTON_LEFT, false)
			st.swings += 1
			next_swing = now + 380
		await tree.physics_frame
		observe()
		seq += 1
	Input.action_release(&"move_forward")
	if guard:
		mouse(MOUSE_BUTTON_RIGHT, false)
	await frames(4)
	var alive: Array = foes().map(func(r: Dictionary) -> String: return String(r.id))
	for id2: String in foe_hp:
		if not alive.has(id2):
			st.kills += 1
	st["foe_hp_left"] = foe_hp.duplicate()
	st.merge({"style": style, "note": note, "hp0": roundi(hp0), "hp1": roundi(a.hp), "downed": downed, "secs": (_now() - start) / 1000.0,
		"foes": foe_names, "blows_met": res, "since_contact_s": (_now() - last_contact) / 1000.0, "timeline": tl, "at": place()})
	duels.append(st)
	log_row("DUEL %s %s" % [style, note], JSON.stringify(st), "keys")
	return st


var duels: Array = []
