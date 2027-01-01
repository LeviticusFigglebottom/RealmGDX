extends SceneTree
## Cloud X rank (docs/cloud/x/rank.md): from nobody to a man of rank, felt in how people speak to him, what they ask of
## him and what doors open. From New Journey, by player commands (walk, E, the talk's and the cards' buttons, K, the
## Flagon's night, F5, F9). Standing is CREDITED BY CODE between the steps (test_life_factions earns it), and so are the
## warrant of RG11 and one man's dislike of RG4; every rank is given at the hall, by its card, with its dues.
##   RG1  an outsider is greeted by the grammar's own words; nothing is asked of him as one who is known
##   RG2  page K gives no rank: it says where the hall is and what it asks; nothing changes
##   RG3  joined at the hall; the first who speaks to him says so, once; the same resident greets one he knows now; the
##        realm's bread is drawn there, one a day; nothing is asked of him in the first hour
##   RG4  raised to Warden: the news said once; the same resident, a trader and a guard greet the Warden each in their
##        own kind of words; one who dislikes him says so; the grammar's address knows his title
##   RG5  the Flagon's door says its terms and the night costs a Warden half
##   RG6  a word in the street for the Warden, through the bark gate as he passes
##   RG7  a guard's ask: refused, and it costs his opinion; nothing is written in the journal
##   RG8  a guard's ask taken: in the journal; F5, two nights without it: broken, the guard thinks worse of him; F9: the
##        promise stands again, and one shift at the checkpoint keeps it
##   RG9  an Elder is asked to put a motion: yes puts it before the council; no more than the day's asks
##   RG10 standing lost: told once, though two more days pass; the same resident speaks to the fallen; the Flagon's
##        terms are gone; standing regained: told once
##   RG11 with a warrant out he is spoken to as a wanted man whatever his rank; under a hood nobody knows him
##   RG12 no greeting twice in a day (LineMemory), and a pool that is spent gives way to the grammar
##   RG13 the reading, by table: ruler, born, fallen, wanted before all
##   RG14 planted fault: the regard fixed at nobody: RG4's rule is red
##   RG15 planted fault: LineMemory passed by: RG12's rule is red
##   RG16 0 script errors, 0 orphan nodes
##
## Run: godot --headless --path game --script res://tests/life/test_life_regard.gd

const LJ := preload("res://tests/life/life_journey.gd")


class _Log extends Logger:
	var errs: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _n: bool, type: int, _b: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_SCRIPT:
			errs.append("%s:%d %s %s %s" % [file.get_file(), line, function, code.left(120), rationale.left(120)])

	func _log_message(_m: String, _e: bool) -> void:
		pass


var checks := 0
var fails := 0
var v: LivingValley = null
var slot := 0
var _log := _Log.new()
var same := ""                       # the resident greeted at every stage


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(_log)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> bool:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(2)


func rv() -> ValleyRankVerbs:
	return ValleyRankVerbs.of(v.session)


func council() -> ValleyCouncil:
	return ValleyCouncil.of(v.session)


func talk() -> ValleyTalk:
	return ValleyTalk.of(v)


func hall() -> ValleyFactionHall:
	return ValleyLife.of(v).provider(ValleyFactionHall.NAME) as ValleyFactionHall


func residents() -> ValleyResidents:
	return v.ai_director.residents


func purse() -> int:
	return council().coin_of(slot)


## By code: the standing, trust and deeds the next step needs.
func _credit(standing: int, trust: int, deeds: int) -> void:
	var fl := council().ledger()
	var r: Dictionary = (fl._slots[slot]["factions"] as Dictionary)[council().home(slot)]
	r["standing"] = standing
	r["trust"] = trust
	r["positive_deeds"] = deeds


func _press(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await _frames(2)
	return ok


func _open_hall() -> bool:
	await LJ.walk_to(self, v, hall().hall_pos(v), 1.0)
	await _key(KEY_E)
	return LJ.card_ids(v).has("door")


## Asks at the hall to be raised until rank `to`; true when it stands.
func _rise(to: int) -> bool:
	if not await _open_hall():
		return false
	for _i in 6:
		if int(rv().rep(slot).get("rank_index", 0)) >= to or not await _press("rank"):
			break
	await _press("leave")
	return int(rv().rep(slot).get("rank_index", 0)) == to


## Walks up to resident `key` (when he is about) and presses E; true when the talk is with him.
func _talk_to(key: String) -> bool:
	if talk().is_open():
		await _end_talk()
	for _try in 6:
		var a := residents().agent(key)
		if a == null or (a.phase != ValleyResidents.PH_AT and a.phase != ValleyResidents.PH_WALK) or a.activity == "stall_front":
			return false
		var p := a.pos + Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 1.1
		if v.player_actor.global_position.distance_to(a.pos) > 1.3:
			await LJ.walk_to(self, v, p, 0.0)
		LJ.face(v, residents().agent(key).pos)
		await LJ.press(self, v, &"interact")
		await _frames(1)
		if talk().is_open() and talk().talking_key == key:
			return true
		if talk().is_open():
			await _end_talk()
		elif not LJ.card_ids(v).is_empty():
			await _key(KEY_ESCAPE)
		await _frames(20)
	return false


func _end_talk() -> void:
	if talk().is_open():
		talk().close()
	await _frames(2)


## The first of `keys` who can be spoken to: his key, "" when none.
func _talk_any(keys: Array) -> String:
	for k: String in keys:
		if await _talk_to(k):
			return k
	return ""


## Speaks with somebody of one of `kinds` (as the talk itself takes them), waiting for people to be about.
func _talk_kind(kinds: Array, skip := "") -> String:
	for _i in 60:
		for kind: String in ["trader", "common", "guard", "old"]:
			for k: String in _about(kind):
				var id := _npc(k)
				if k == skip or (id != 0 and not kinds.has(talk()._kind_of_speaker(id))):
					continue
				if await _talk_to(k):
					if kinds.has(talk()._kind_of_speaker(talk().talking)) and not _greet().is_empty():      # (Marta's first word is the opening's)
						return k
					await _end_talk()
		await _frames(30)
	return ""


## Speaks with the resident greeted at every stage, waiting for them.
func _talk_same() -> bool:
	for _i in 200:
		if await _talk_to(same):
			return true
		await _frames(30)
	return false


## The people about now of one kind of speaker, the nearest first.
func _about(kind: String) -> Array:
	var out: Array = []
	for a: ValleyResidents.Agent in residents().agents:
		if (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK) and a.activity != "stall_front" \
				and ValleyRegard.kind_of(String(a.person.get("role", "")), a.age) == kind:
			out.append(a)
	var me := v.player_actor.global_position
	out.sort_custom(func(x: ValleyResidents.Agent, y: ValleyResidents.Agent) -> bool: return x.pos.distance_to(me) < y.pos.distance_to(me))
	return out.map(func(a: ValleyResidents.Agent) -> String: return a.key)


func _greet() -> Dictionary:
	for l: Dictionary in talk().last_response.get("lines", []):
		if String(l.get("kind", "")) == "greet":
			return l
	return {}


func _row(id: String) -> Button:
	for b: Button in talk().panel.choice_buttons():
		if String(b.get_meta(&"choice_id", "")) == id:
			return b
	return null


func _answer(id: String) -> bool:
	var b := _row(id)
	if b == null:
		return false
	b.pressed.emit()
	await _frames(2)
	return true


func _npc(key: String) -> int:
	return v.session.deeds.person_by_key(key)


func _op(key: String) -> int:
	return int(v.session.deeds.store.opinion(_npc(key), v.session.deeds.person_of(slot)))


## Whether `text` is a line of the pool for this regard and kind.
func _in(group: String, regard: String, kind: String, text: String) -> bool:
	var place := String(v.session.settlement_name())
	return ValleyRegard.pool(group, regard, kind).any(func(l: String) -> bool: return l.format({"place": place}) == text)


func _in_news(key: String, text: String) -> bool:
	var nd: Dictionary = ValleyRegard.data()["news"]
	var p: Array = nd[key] if nd.has(key) else (nd["rise"] as Dictionary)[key]
	return p.any(func(l: String) -> bool: return l.format({"place": String(v.session.settlement_name())}) == text)


## A night at the Flagon; what it cost, -1 when none was taken.
func _night() -> int:
	await _end_talk()
	if not await LJ.stand_for_rest(self, v):
		return -1
	await LJ.press(self, v, &"interact")
	await LJ.wait_to_night(self, v)
	var p0 := purse()
	if not await LJ.answer_inn(self, v):
		return -1
	await _frames(4)
	v.session.flush_p5_day()
	return p0 - purse()


## Waits until people are about in the morning.
func _until_about(kind: String, n := 1) -> void:
	for _i in 200:
		if _about(kind).size() >= n:
			return
		await _frames(20)


const WAY_BACK := "What was shut to you is open"        # (rank_privileges.json recovery_told; "holds a" alone is in any line that holds against, holds all, ...)


## Told: in the journal, or waiting for its turn on the HUD (one line in so many seconds; the journal has it only then).
func _told(what: String) -> int:
	var n := 0
	var feed: NoticeFeed = v.session.notice_feed
	for e: Dictionary in feed.get_journal(slot) + feed.get_pending_toasts(slot):
		n += int(e.get("count", 1)) if String(e.get("text", "")).contains(what) else 0
	return n


func _errand() -> Dictionary:
	for q: Dictionary in v.session.quest_log.get_entries(slot):
		if String(q.get("quest_id", "")).begins_with("watch_promise_"):
			return q
	return {}


## Talks with people of `kind` until one brings an ask of `want`; his key. The town draws who asks on a day, so on a day
## when none does, the player sleeps and tries the next.
func _find_ask(kinds: Array, want: String) -> String:
	for _day in 6:
		for kind: String in kinds:
			for k: String in _about(kind):
				if not await _talk_to(k):
					continue
				if String((talk()._ask.get(talk().talking, {}) as Dictionary).get("kind", "")) == want:
					return k
				await _end_talk()
		if await _night() < 0:
			return ""
		await _until_about(kinds[0])
	return ""


func _run() -> void:
	await _frames(2)
	var base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "life_regard")
	v = j.get("v")
	if not _gate("RG0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", ""))):
		_end(j, base)
		return
	slot = v.local_slot
	await _frames(6)
	# His standing is a matter of weeks. While the first line is open nobody asks a shift of him, the town's other doors come up one
	# at a time, and one who stands before the hall has no key there: so here the line waits (by code).
	ValleyOrientation.of(v).choose("skip")
	var fid := council().home(slot)
	v.session.surfaces.credit_coin(slot, 400)          # by code: the dues and the nights
	v.session.purse.reconcile(slot)

	# ---- RG1 a stranger
	for k: String in _about("common") + _about("old") + _about("trader"):
		if not talk().GIVER_KEYS.has(k) and k != "marta_quillfeather" and await _talk_to(k):
			same = k
			break
	var g1: Dictionary = (talk().last_response.get("lines", [{}]) as Array)[0]      # (a word of their own may stand where the greeting was)
	_gate("RG1", same != "" and ValleyRegard.of(v.session, slot) == "nobody" and String(g1.get("text", "")) != "" and String(g1.get("kind", "")) in ["greet", "voice", "place", "town", "news"] and not g1.has("regard")
		and _row("regard:no") == null, "a stranger is greeted as strangers are, and asked nothing", "%s, %s: %s" % [same, g1.get("kind", ""), g1.get("text", "")])
	await _end_talk()

	# ---- RG2 page K
	_credit(120, 60, 1)
	await _key(KEY_K)
	await _frames(4)
	var page: CharacterScreen = null
	for n: Node in root.find_children("*", "", true, false):
		if n is CharacterScreen and (n as Control).is_visible_in_tree():
			page = n
	var said := ""
	var bread_btn := true
	if page != null:
		page.select_tab(&"factions")
		page.select_faction(fid)
		await _frames(2)
		var b := page.find_child("PromoteRankBtn", true, false) as Button
		if b != null:
			b.pressed.emit()
		await _frames(2)
		var hw := page.find_child("HallWord", true, false) as Label
		said = hw.text if hw != null else ""
		bread_btn = page.find_child("InvokeSupplyBtn", true, false) != null
	var purse_k := purse()
	_gate("RG2", page != null and said.contains("Hall of") and said.contains(VoiceWords.money(ValleyCouncil.dues_for(1))) and not bread_btn
		and int(rv().rep(slot).get("rank_index", 0)) == 0, "page K gives no rank: it sends him to the hall, with its dues", said)
	await _key(KEY_ESCAPE)
	await _frames(4)

	# ---- RG3 joined
	var joined := await _rise(1)
	var dues := purse_k - purse()
	await _open_hall()
	var bread0 := v.session.m9_world.item_ledger.list_items(slot).size()
	await _press("rations")
	var bread1 := v.session.m9_world.item_ledger.list_items(slot).size()
	await _press("rations")
	var bread2 := v.session.m9_world.item_ledger.list_items(slot).size()
	var again := LJ.hint_of(v, "rations")        # the row is shut by now, and says why
	await _press("leave")
	await _talk_kind(["trader", "common", "guard", "old"])
	var g3n := _greet()
	await _end_talk()
	var ok3 := await _talk_same()
	var g3 := _greet()
	var kind := talk()._kind_of_speaker(talk().talking) if ok3 else ""
	var asked3 := _row("regard:no") != null
	_gate("RG3", joined and dues == ValleyCouncil.dues_for(1) and String(g3n.get("news", "")) == "known" and _in_news("known", g3n.get("text", ""))
		and ok3 and String(g3.get("regard", "")) == "known" and String(g3.get("news", "x")) == "" and _in("talk", "known", kind, g3.get("text", "")) and not asked3,
		"joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour",
		"news: %s | %s: %s" % [g3n.get("text", ""), same, g3.get("text", "")])
	_gate("RG3b", bread1 == bread0 + 1 and bread2 == bread1 and again != "", "the realm's bread is real, one a day", "%d %d %d, %s" % [bread0, bread1, bread2, again])
	await _end_talk()

	# ---- RG5 (before the night) the Flagon's terms, RG4 the Warden
	var full := v.session.surfaces.room_rate(FlagonRoom.INN_ID, slot)
	_credit(460, 245, 4)
	var warden := await _rise(3)
	await LJ.stand_for_rest(self, v)
	await LJ.press(self, v, &"interact")
	await LJ.wait_to_night(self, v)
	var card := String(ValleyRest.of(v).card_spec().get("body", ""))
	var p0 := purse()
	var slept := await LJ.answer_inn(self, v)
	await _frames(4)
	v.session.flush_p5_day()
	_gate("RG5", warden and slept and p0 - purse() == maxi(1, full / 2) and card.contains("Warden"), "the Flagon keeps a Warden's room at half, and says so at the door",
		"%d, was %d; %s" % [p0 - purse(), full, card])
	await _until_about("guard", 1)
	await _until_about("trader", 1)
	await _talk_kind(["trader", "common", "guard", "old"])
	var g4n := _greet()
	await _end_talk()
	var texts := {}
	for kd: String in ["guard", "trader"]:
		var who := await _talk_kind([kd])
		if who != "":
			texts[kd] = String(_greet().get("text", "")) if _in("talk", "warden", kd, _greet().get("text", "")) else "NOT OF THE POOL: " + String(_greet().get("text", ""))
		await _end_talk()
	await _talk_same()
	var g4 := _greet()
	var title := String((v.session.deeds.store.extra[v.session.deeds.person_of(slot)] as Dictionary).get("rank_title", ""))
	await _end_talk()
	var sour_key := ""
	var g4s := {}
	for key: String in _about("trader") + _about("guard") + _about("common"):      # the first who has time for him: one who has none leaves the last talk's words standing
		sour_key = key
		var npc_s := _npc(key)
		var op0 := _op(key)
		v.session.deeds.store.nudge_rel(npc_s, v.session.deeds.person_of(slot), -300 - op0)       # by code: he dislikes him
		if await _talk_to(key):
			g4s = _greet()
		await _end_talk()
		v.session.deeds.store.nudge_rel(npc_s, v.session.deeds.person_of(slot), 300 + op0)
		if not g4s.is_empty():
			break
	var all4: bool = String(g4n.get("news", "")) == "warden" and texts.size() == 2 and not str(texts).contains("NOT OF THE POOL") and String(g4.get("regard", "")) == "warden" \
		and _in("talk", "warden", kind, g4.get("text", "")) and title == "Warden" and _in("talk", "warden", "sour", g4s.get("text", ""))
	_gate("RG4", all4, "a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases",
		"news: %s | %s | %s: %s | sour %s: %s" % [g4n.get("text", ""), str(texts), same, g4.get("text", ""), sour_key, g4s.get("text", "")])

	# ---- RG6 in the street
	var gate: AmbientBarkGate = v.ai_director.gate
	var heard := ""
	for _i in 60:
		for k: String in _about("common") + _about("trader") + _about("guard") + _about("child"):
			var a := residents().agent(k)
			await LJ.walk_to(self, v, a.pos, 1.8)
			await _frames(6)
			for row: Dictionary in gate.log:
				for kd: String in ["common", "trader", "guard", "child"]:
					if _in("street", "warden", kd, String(row["text"])):
						heard = "%s: %s" % [row["speaker"], row["text"]]
			if heard != "":
				break
			await _frames(30)
		if heard != "":
			break
	_gate("RG6", heard != "", "passing people, a word for the Warden through the bark gate", heard)

	# ---- RG7 an ask refused
	var g7 := await _find_ask(["guard"], "watch")
	var op7 := _op(g7) if g7 != "" else 0
	var line7 := String((talk().last_response.get("lines", [{}]) as Array)[-1].get("text", ""))
	var two := _row("regard:yes") != null and _row("regard:no") != null
	await _answer("regard:no")
	await _end_talk()
	await _frames(4)
	_gate("RG7", g7 != "" and two and _op(g7) < op7 and _errand().is_empty() and rv().promise(slot).is_empty(), "a guard asks the Warden for a shift; a no costs his good opinion",
		"%s: %s | %d -> %d" % [g7, line7, op7, _op(g7) if g7 != "" else 0])

	# ---- RG8 taken, broken, and by F9 kept
	var g8 := await _find_ask(["guard"], "watch")
	var yes8 := await _answer("regard:yes")
	await _end_talk()
	var q8 := _errand()
	var qpath := v.quick_save_path()
	if FileAccess.file_exists(qpath):
		DirAccess.remove_absolute(qpath)
	await _key(KEY_F5)
	var op8 := _op(g8)
	await _night()
	await _night()
	var broken := String(_errand().get("status", ""))
	var op8b := _op(g8)
	await _key(KEY_F9)
	await _frames(8)
	slot = v.local_slot
	var back := String(_errand().get("status", "")) == "active" and not rv().promise(slot).is_empty() and _op(g8) == op8
	var cp := Vector3.INF
	for rh: Dictionary in ValleyEconomyBinding.of(v).rehost_points(v.player_actor.global_position):
		if String(rh["id"]) == "road_patrol":
			cp = rh["pos"]
	await LJ.walk_to(self, v, cp, 1.0)
	await _key(KEY_E)
	await _press("rank_watch_shift")
	await _key(KEY_ESCAPE)
	_gate("RG8", g8 != "" and yes8 and String(q8.get("status", "")) == "active" and broken == "failed" and op8b < op8 and back
		and String(_errand().get("status", "")) == "completed" and _op(g8) > op8,
		"a promise to the watch: in the journal, broken by two idle nights, whole again after F9, kept by a shift",
		"%s, then %s (%d -> %d), after F9 %s, then %s (%d)" % [q8.get("status", ""), broken, op8, op8b, str(back), _errand().get("status", ""), _op(g8)])

	# ---- RG9 an Elder is asked for a motion
	_credit(700, 400, 6)
	var elder := await _rise(4)
	await _night()
	await _until_about("trader", 2)
	var m0 := council().open_motions(fid).size()
	var g9 := await _find_ask(["trader", "common", "old", "guard"], "motion_put")
	var line9 := String((talk().last_response.get("lines", [{}]) as Array)[-1].get("text", ""))
	await _answer("regard:yes")
	await _end_talk()
	var m1 := council().open_motions(fid)
	var asks := rv().asks_today(slot)
	for k: String in _about("trader") + _about("common") + _about("guard") + _about("old"):
		await _talk_to(k)
		await _end_talk()
	_gate("RG9", elder and g9 != "" and m1.size() == m0 + 1 and int((m1[-1] as Dictionary).get("sponsor_slot", -1)) == slot and asks <= 2 and rv().asks_today(slot) <= 2,
		"a townsman asks the Elder for a motion; his yes puts it before the council; two asks a day at most",
		"%s: %s | motions %d -> %d | asks %d" % [g9, line9, m0, m1.size(), rv().asks_today(slot)])

	# ---- RG10 the fall and the way back
	var fell0 := _told("has fallen to")
	_credit(560, 400, 6)
	for _n in 3:
		await _night()
	var fell := _told("has fallen to") - fell0
	var rate_f := v.session.surfaces.room_rate(FlagonRoom.INN_ID, slot)
	await _until_about("trader", 1)
	await _talk_kind(["trader", "common", "guard", "old"])
	var g10n := _greet()
	await _end_talk()
	await _talk_same()
	var g10 := _greet()
	await _end_talk()
	await _open_hall()
	var body := String((v.hud_orchestrator.interaction_card.get(&"_spec") as Dictionary).get("body", ""))
	await _press("leave")
	_credit(700, 400, 6)
	var rec0 := _told(WAY_BACK)
	for _n in 2:
		await _night()
	var rec := _told(WAY_BACK) - rec0
	if rec != 1:                         # which lines, and of which hour, for whoever reads a red row
		print("  INFO RG10 waiting: %d; the way back in the journal: %s" % [v.session.notice_feed.get_pending_toasts(slot).size(), str(v.session.notice_feed.get_journal(slot).filter(func(e: Dictionary) -> bool: return String(e.get("text", "")).contains("holds a")))])
	_gate("RG10", fell == 1 and rec == 1 and rate_f == full and String(g10n.get("news", "")) == "fall" and String(g10.get("regard", "")) == "fallen"
		and _in("talk", "fallen", kind, g10.get("text", "")), "a fall is told once and heard in the talk, its door shuts; the way back is told once",
		"told %d and %d; room %d; news: %s | %s: %s | hall: %s" % [fell, rec, rate_f, g10n.get("text", ""), same, g10.get("text", ""), body.left(80)])

	# ---- RG11 wanted
	var cc := ValleyLaw.of(v.session).cc(slot)
	cc.trials.wanted_by_slot[slot] = true                      # by code: a warrant for thirty coppers
	cc.trials.bounty_by_slot[slot] = 30
	await _until_about("common", 1)
	await _talk_same()
	var g11 := _greet()
	var ask11 := _row("regard:no") != null
	await _end_talk()
	var hooded := ValleyRegard.reading(rv().rep(slot), true, true)
	_gate("RG11", String(g11.get("regard", "")) == "wanted" and _in("talk", "wanted", kind, g11.get("text", "")) and not ask11 and hooded == "nobody",
		"an Elder with a warrant out is spoken to as a wanted man, and asked nothing", "%s: %s" % [same, g11.get("text", "")])
	cc.trials.wanted_by_slot[slot] = false
	cc.trials.bounty_by_slot[slot] = 0

	# ---- RG12, RG15 no line twice a day
	var heard12 := await _hear_as_played()
	_gate("RG12", int(heard12["talks"]) >= 12 and int(heard12["mute"]) == 0 and int(heard12["repeats"]) == 0 and int(heard12["known"]) >= 1,
		"as the player hears it, the menu's own rules on: twelve talks, each opens with a word, none of them said twice", str(heard12))
	print("  the same day, after those twelve talks: ", await _hear_twelve())
	await _night()                            # (a day's greetings of his rank are few, and those twelve talks have used them up)
	await _until_about("common", 2)
	var r12 := await _hear_twelve()
	_gate("RG12", int(r12["known"]) >= 3 and int(r12["repeats"]) == 0 and int(r12["grammar"]) >= 1, "no greeting twice in a day; when they are spent the old words serve", str(r12))
	LineMemory.planted_off = true
	var r15 := await _hear_twelve()
	LineMemory.planted_off = false
	_gate("RG15", int(r15["repeats"]) > 0, "planted fault: the memory passed by, and RG12 is red", str(r15))

	# ---- RG13 the table
	var w := {"rank_index": 3, "standing": 460}
	var table := [ValleyRegard.reading({"rank_index": 0, "standing": 0}), ValleyRegard.reading({"rank_index": 0, "standing": 60}), ValleyRegard.reading(w),
		ValleyRegard.reading({"rank_index": 3, "standing": 440}), ValleyRegard.reading(w, true), ValleyRegard.reading({}, false, false, "born"),
		ValleyRegard.reading(w, false, false, "ruler"), ValleyRegard.reading({"rank_index": 5, "standing": 900})]
	_gate("RG13", table == ["nobody", "known", "warden", "fallen", "wanted", "born", "ruler", "councillor"], "the reading, by table", str(table))

	# ---- RG14 planted
	ValleyRegard.planted_nobody = true
	await _night()
	await _until_about("trader", 1)
	await _talk_kind(["trader", "common", "guard", "old"])
	var g14 := _greet()
	await _end_talk()
	ValleyRegard.planted_nobody = false
	_gate("RG14", not g14.is_empty() and not g14.has("regard"), "planted fault: the regard fixed at nobody, and RG4's rule is red", g14.get("text", ""))
	_end(j, base)


## Twelve talks as they are played, with one after the other of those about, and again with the first ones when there are no more.
func _hear_as_played() -> Dictionary:
	var said := {}
	var out := {"talks": 0, "known": 0, "repeats": 0, "mute": 0, "twice": []}
	for _round in 12:
		for k: String in _about("trader") + _about("common") + _about("guard") + _about("old"):
			if int(out["talks"]) >= 12:
				return out
			if not await _talk_to(k):
				continue
			out["talks"] += 1
			var lines: Array = talk().last_response.get("lines", [])
			out["mute"] += int(lines.is_empty())
			for l: Dictionary in lines:
				out["known"] += int(l.has("regard"))
				if said.has(l["text"]) and String(l.get("kind", "")) != "scene":      # (a scene he left half done opens where it stood, with its own word for that)
					out["repeats"] += 1
					(out["twice"] as Array).append(l["text"])
				said[l["text"]] = true
			await _end_talk()
		await _frames(20)
	return out


## Twelve talks with whoever is nearest: how many greetings by regard, how many of them were said twice.
func _hear_twelve() -> Dictionary:
	var said := {}
	var out := {"known": 0, "repeats": 0, "grammar": 0}
	TalkMenu.planted = "all"                  # (what his standing gives them to say, told by the regard alone: whoever is met again today has other words, TalkMenu)
	var who := await _talk_kind(["trader", "common", "guard", "old"])
	for _i in 12:
		if who == "" or not await _talk_to(who):
			who = await _talk_kind(["trader", "common", "guard", "old"])
		var g := _greet()
		if g.has("regard"):
			out["known"] += 1
			if said.has(g["text"]):
				out["repeats"] += 1
			said[g["text"]] = true
		elif not g.is_empty():
			out["grammar"] += 1
		await _end_talk()
	TalkMenu.planted = ""
	return out


func _end(j: Dictionary, base: int) -> void:
	v = null
	await LJ.finish(self, j)
	await _frames(4)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base
	_gate("RG16", _log.errs.is_empty() and orphans <= 0, "no script error, no orphan node", "%d errors, %d orphans %s" % [_log.errs.size(), orphans, str(_log.errs.slice(0, 6))])
	print("test_life_regard: %d checks, %d failed" % [checks, fails])
	quit(mini(fails, 125))
