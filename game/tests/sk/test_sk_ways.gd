extends SceneTree
## Cloud SK, the three first lessons (docs/cloud/sk/reach/ways.md), from New Journey with a sword and shield, by the keys: E on a person,
## the rows of their talk pressed with the mouse, the staff cast with its key, the bow drawn with the mouse, the lock's card, F5 and F9.
## Helps, said here: whoever is looked for is waited for with the clock (pass_minutes), and walked to by the test's own step; the purse is
## filled for the licence; Marta, where she is in her hall, is spoken to by the talk's own call when the key does not reach her.
##   WY0  before he asks: one row on Marta's page and one on each teacher's; nothing in the journal, no heap, no stag
##   WY1  Marta says who and where; the journal has it, and the compass stays on what it was
##   WY2  Matron Edyth: he says yes, has her staff, and the straw lies outside the town's law; the goal is the straw
##   WY3  Tide at the straw does nothing; Flame from ten paces sets it alight, and nobody calls the watch
##   WY4  saved and read again between the yes and the fire: it stands where it stood
##   WY5  told: he knows the Fan, the staff is his, the entry is closed, the compass has his older quest again
##   WY6  Warden Lyra: her bow and arrows; the stag is there, limps, and falls to an arrow of his; the string comes sooner after it
##   WY7  Dain's box: a wrong place says which side, the lid opens, no crime; more of the side counts as the back after it
##   WY8  the clerk: what it costs, what happens without it; no coin, no licence; with it he has one
##   WY12 Dain is away with the levy: his box is under Marta's bar, and the scene is hers
##   WY9  whoever is dead is not spoken of
##   WY11 the spell book's page (Realm Ledger) offers the schools and shapes he was taught, not all there are
##   WY10 every row and every button of it all was pressed with a real mouse
## Planted (SK_WAYS_FAULT): cold (any school lights the straw) -> WY3; deaf (the save forgets) -> WY4; dead (the dead are named) -> WY9;
##   holds (a talk he walks away from keeps their page) -> WY1; step (no step is given) -> WY6, WY7
##   godot --headless --path game --script res://tests/sk/test_sk_ways.gd [-- only=magic,bow,hand,paper,dead]

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const Mouse := preload("res://tests/ui/mouse_reach_audit.gd")

var v: LivingValley = null
var slot := 0
var checks := 0
var fails := 0
var fault := OS.get_environment("SK_WAYS_FAULT")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("  [%s] %s %s -- %s" % ["PASS" if ok else "FAIL", id, what, str(detail).left(900)])


func _w() -> ValleyWays:
	return ValleyWays.of(v)


func _b() -> WaysBook:
	return ValleyWays.book(v)


func _log() -> PlayerQuestLog:
	return v.session.quest_log as PlayerQuestLog


func _ids() -> Array:
	return (ValleyTalk.of(v).last_response.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m["id"]))


func _said() -> String:
	return " ".join((ValleyTalk.of(v).last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"])))


## The realm's levy marches again as the days of this test go by: whoever is looked for is home, as peace has it.
func _home() -> void:
	var rw: Object = v.session.get(&"realm_watch")
	if not (rw.get(&"absent_keys") as Dictionary).is_empty():
		(rw.get(&"absent_keys") as Dictionary).clear()
		rw.call(&"_apply_absence")


## Up to `key` and E. "key" when the key opened their talk, "call" when the test had to open it, "" when they cannot be met.
func _meet(key: String) -> String:
	var talk := ValleyTalk.of(v)
	for _i in 40:
		if key != ValleyWays.MARTA:
			_home()
		for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			var a := talk._residents().agent(key)
			if a == null or not a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] or FlagonDoor.of(v).hall_box().has_point(a.pos):
				break
			await LJ.walk_to(self, v, a.pos + side * 1.1, 0.0)
			LJ.face(v, talk._residents().agent(key).pos)
			await J.frames(self, 3)
			var t := v.interact_target()
			if String(t.get("key", "")) != key and not (key == "edyth_barrow" and String(t.get("id", "")) == "needs:healer"):
				continue
			await J.press(self, &"interact")
			await J.frames(self, 3)
			if talk.is_open() and talk.talking_key == key:
				return "key"
			if Array(LJ.card_ids(v)).any(func(i: String) -> bool: return i.begins_with("scene:keep:")):
				return "key"                       # the healer's card, with the same rows on it
			talk.close()
			LJ.press_card(v, "leave")
			await J.frames(self, 2)
		var b := talk._residents().agent(key)
		if b != null and FlagonDoor.of(v).hall_box().has_point(b.pos) and key == ValleyWays.MARTA:
			talk.talking_key = key
			talk.talk_to(v.session.deeds.person_by_key(key))
			await J.frames(self, 3)
			return "call"
		if _i % 10 == 0:
			print("INFO not met yet: %s, %s" % [key, _state(key)])
		await LJ.answer_official(self, v)
		ValleyLawLife.pass_minutes(v, 30)
		await J.frames(self, 6)
	return ""


## What stands between him and somebody, for the log.
func _state(key: String) -> String:
	var a := ValleyTalk.of(v)._residents().agent(key)
	return "at %s, phase %s, %s; before him %s; card %s, a talk open %s, something open %s; he is at %s, hour %s; charged with: %s" % [a.pos if a != null else null, a.phase if a != null else null,
		a.zone if a != null else "", v.interact_target(), LJ.card_ids(v), ValleyTalk.of(v).is_open(), v._is_any_modal_open(), v.player_actor.global_position, ValleyOrientation.visible_minute(v) % 1440 / 60,
		_charged()]


## What the watch has against him: none of the three lessons may bring anything.
func _charged() -> String:
	var st := v.session.deeds.ensure() as PersonStore
	return "%s %s" % [ValleyLaw.of(v.session).charge_words(slot, ValleyLaw.of(v.session).open_charges(slot)),
		ValleyLaw.of(v.session).open_charges(slot).map(func(ch: Dictionary) -> Variant: return st.events.get(int(ch.ev)))]


## Up to them and the kept row `id` said. Somebody with a matter of their own (Marta's slate) is put off first, as a player does.
func _ask(key: String, id: String) -> Array:
	var how := await _meet(key)
	if not _ids().has(id) and not Array(LJ.card_ids(v)).has(id):
		for put: String in ["scene:row:later", "scene:row:refuse"]:
			if _ids().has(put):
				await _row(put)
				break
		await _shut()
		how = await _meet(key)
	return [how, await _row(id)]


## What the crosshair rests on, for the log.
func _under() -> String:
	var ray := v._player_aim_ray()
	var ap := AimSolver.aim_point(v.player_actor.get_world_3d().direct_space_state, ray["origin"], (ray["forward"] as Vector3).normalized(), v._player_shot_exclude(),
		v.player_actor.global_position + Vector3(0.0, 1.2, 0.0))
	var c: Variant = ap.get("collider")
	return "%s (%s) at %s, he at %s" % [(c as Node).get_path() if c is Node else str(c), (c as Node).get_class() if c is Node else "", ap.get("point"), v.player_actor.global_position]


## A real mouse: the wheel until it is in sight, there, press and let go. "" or why it could not be pressed.
var clicks := 0
var missed: Array = []

func _click(b: Control, id: String) -> bool:
	var was := root.content_scale_mode            # (the valley draws unscaled, and a window without a screen is 2 by 2)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	await J.frames(self, 2)
	var why := await Mouse.click(b.get_viewport(), b)
	root.content_scale_mode = was
	clicks += 1
	if why != "":
		missed.append("%s: %s" % [id, why])
		print("INFO the mouse cannot press %s: %s" % [id, why])
	await J.frames(self, 4)
	return why == ""


func _card_button(id: String) -> Button:
	for b: Node in root.find_children("*", "Button", true, false):
		if String(b.get_meta(&"choice_id", "")) == id and (b as Button).is_visible_in_tree():
			return b as Button
	return null


## The row's button, pressed with the mouse. False when it is not there.
func _row(id: String) -> bool:
	if not ValleyTalk.of(v).is_open() and Array(LJ.card_ids(v)).has(id):
		await _click(_card_button(id), id)
		await J.frames(self, 8)
		return ValleyTalk.of(v).is_open()
	if await _press_row(id):
		return true
	if not _ids().has(id):
		return false
	# It is hers to say, but behind a page (the talk's menu of 31 December): what is only asked, then something else, as a player leafs.
	for turn: String in [TalkMenu.QUESTIONS, TalkMenu.MORE, TalkMenu.MORE, TalkMenu.MORE]:
		if await _press_row(turn) and await _press_row(id):
			return true
	return false


func _press_row(id: String) -> bool:
	for b: Button in ValleyTalk.of(v).panel.choice_buttons():
		if String(b.get_meta(&"choice_id", "")) == id:
			return await _click(b, id)
	return false


func _shut() -> void:
	if ValleyTalk.of(v).is_open():
		ValleyTalk.of(v).close()
	await J.frames(self, 6)
	await _beat()


## Long enough for the ways to look again.
func _beat() -> void:
	for _i in 40:
		await physics_frame


func _run() -> void:
	ValleyWays.planted_holds = fault == "holds"
	var j: Dictionary = await J.begin(self, "sk_ways", "blade")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("WY0", false, "New Journey boots the valley", String(j.get("error", "")))
	else:
		await J.frames(self, 30)
		slot = v.local_slot
		LJ.dry_sky(v)
		_home()                                       # the levy that is away as this world begins (as in teachers_live)
		await _beat()
		var only := ""
		for a: String in OS.get_cmdline_user_args():
			only = a.trim_prefix("only=") if a.begins_with("only=") else only
		for part: String in ["magic", "bow", "hand", "paper", "levy", "dead"]:
			if only == "" or part in only.split(","):
				await call(&"_" + part)
	_gate("WY10", clicks > 0 and missed.is_empty(), "every row and every place of the lock was pressed with the mouse", [clicks, missed])
	await LJ.finish(self, j)
	print("TEST sk_ways %s: %d of %d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(mini(fails, 100))


func _has_arm(kind: String) -> bool:
	return ValleyWays._has(v, kind)


func _magic() -> void:
	var ts := TalkScenes.of(v.session)
	var rows := {}
	for k: String in [ValleyWays.MARTA, "edyth_barrow", "lyra_fenwick", "dain_copper"]:
		rows[k] = ts.kept(slot, k).filter(func(r: Dictionary) -> bool: return String(r["id"]).contains("ways_")).size()
	_gate("WY0", rows.values() == [1, 1, 1, 1] and WaysBook.WAYS.all(func(w: String) -> bool: return _b().stage(slot, w) == "" and _log().get_entry(slot, "way:" + w).is_empty())
		and not is_instance_valid(_w()._heap) and _w()._beast(v) == null, "one row each, nothing else", rows)

	_log().accept_quest(slot, {"quest_id": "older", "surfaces": {"title": "Something older", "objective": "See to it."}}, 0)      # he has another matter in hand
	_log().pin_quest(slot, "older")
	var pin0 := _log().get_pinned_quest_id(slot)
	var met := await _ask(ValleyWays.MARTA, "scene:keep:ways_marta")
	var how := String(met[0])
	var asked := bool(met[1])
	var page := _ids()
	var told := await _row("scene:row:magic")
	var words := _said()
	await _shut()
	_gate("WY1", ts.running(slot, ValleyWays.MARTA) == "", "he walks off in the middle, and her page is her own again: she lets beds", ts.running(slot, ValleyWays.MARTA))
	var e := _log().get_entry(slot, "way:magic")
	_gate("WY1", how != "" and asked and page.has("scene:row:bow") and page.has("scene:row:hand") and told and words.contains("Edyth") and not words.contains("{")
		and String(e.get("status", "")) == "active" and String(e.get("giver_name", "")).contains("Edyth") and _log().get_pinned_quest_id(slot) in [pin0, "way:magic"] and (pin0 == "" or _log().get_pinned_quest_id(slot) == pin0),
		"Marta says who and where", [how, page, words, e.get("objective", ""), pin0])

	how = await _meet("edyth_barrow")
	asked = await _row("scene:keep:ways_ask_magic")
	page = _ids()
	var why := _said()
	await _row("scene:row:law")
	var law := _said()
	await _shut()                                    # he walks off in the middle; her healer's card takes it up again
	LJ.stand(v, ValleyTalk.of(v)._residents().agent("edyth_barrow").pos + Vector3.RIGHT * 1.2)
	await J.frames(self, 3)
	var on := ValleyWays.healer_rows(v, "edyth_barrow")
	ValleyWays.open_kept(v, "edyth_barrow", "scene:keep:ways_ask_magic")
	await J.frames(self, 4)
	_gate("WY2", on.size() == 1 and String(on[0]["id"]) == "scene:keep:ways_ask_magic" and _ids().has("scene:row:yes"), "a talk broken off goes on from her healer's card", [on, _ids()])
	var yes := await _row("scene:row:yes")
	var left := _ids()
	await _shut()
	var at := _b().spot(slot, "magic")
	var g := preload("res://quests/quest_goal.gd").goal(v, slot)
	_gate("WY2", how == "key" and asked and why.contains("straw") and law.contains("Rowan Ash") and not law.contains("{") and yes and not left.has("scene:keep:ways_ask_magic") and _has_arm("staff") and _b().has(slot, "magic", "lent")
		and is_instance_valid(_w()._heap) and not MagicLaw.in_town(v, _w()._heap.global_position) and String(g.get("key", "")) == "way:magic"
		and Vector2((g["pos"] as Vector3).x, (g["pos"] as Vector3).z).distance_to(at) < 1.0, "her staff, the straw outside the town, the goal there", [how, page, law, at, g])

	await J.press(self, &"quick_save")
	await J.frames(self, 30)
	_b()._slots.erase(slot)
	await J.press(self, &"quick_load")
	await J.frames(self, 90)
	if fault == "deaf":
		_b()._slots.erase(slot)
	await _beat()
	_gate("WY4", _b().stage(slot, "magic") == "taken" and _b().spot(slot, "magic").distance_to(at) < 0.02 and is_instance_valid(_w()._heap) and _has_arm("staff"),
		"read back: it lies there still, and he is to burn it", [_b().facts(slot, "magic"), at])
	if not is_instance_valid(_w()._heap):
		return

	var heap := _w()._heap.global_position
	var from := heap + (Vector3(-heap.x, 0.0, -heap.z)).normalized() * 7.0
	await LJ.walk_to(self, v, from, 0.3)
	var near := ValleyWays.in_the_way(v, Vector2(heap.x, heap.z), 7.5)
	_gate("WY3", near == 0, "nothing stands about the straw that would take a spell", near)
	var staffed := await J.staff(self, v)
	var ok_t := await J.ready(self, v, "Tide")
	await J.look(self, v, heap + Vector3.UP * 0.3)
	J.fill(v)
	var c1 := await J.cast(self, v)
	await _beat()
	var wet := _b().stage(slot, "magic")
	if fault == "cold":
		ValleyWays.on_cast(v, slot, {"substance": "heat"}, from, heap)
		wet = _b().stage(slot, "magic")
	var ok_f := await J.ready(self, v, "Flame")
	var c2 := {}
	var n := 0
	while n < 3 and _b().stage(slot, "magic") == "taken":
		await J.look(self, v, heap + Vector3.UP * 0.3)
		print("INFO under the crosshair: ", _under())
		J.fill(v)
		c2 = await J.cast(self, v)
		await _beat()
		n += 1
	_gate("WY3", staffed and ok_t and ok_f and wet == "taken" and _b().stage(slot, "magic") == "did" and n <= 2 and not bool(ValleyLaw.of(v.session).record(slot)["wanted"]),
		"water does nothing, Flame lights it, nobody minds", {"staff": staffed, "after tide": wet, "casts": n, "at": v.player_actor.global_position, "heap": heap, "tide": c1, "flame": c2})

	how = await _meet("edyth_barrow")
	asked = await _row("scene:keep:ways_did_magic")
	words = _said()
	var learnt := await _row("scene:row:learn")
	await _shut()
	_gate("WY5", how == "key" and asked and words.contains("smoke") and learnt and ValleyMagicLife.craft(v).knows(slot, "forms", "cone") and _b().stage(slot, "magic") == "done" and _has_arm("staff")
		and String(_log().get_entry(slot, "way:magic").get("status", "")) == "completed" and _log().get_pinned_quest_id(slot) == pin0, "the Fan is his, and the older quest is back",
		[how, asked, words, learnt, _w().last_line, _log().get_entry(slot, "way:magic").get("status", ""), _log().get_pinned_quest_id(slot), pin0])
	await _fan()


## Flame's Fan, in his book since Edyth's lesson: readied with the spell key, cast with the cast key.
func _fan() -> void:
	var staffed := await J.staff(self, v)
	var name_ := ""
	for sp: Dictionary in v._valley_spells().spells_of(slot):
		name_ = String(sp.get("name", "")) if String(sp.get("name", "")).contains("Fan") else name_
	var is_ready := name_ != "" and await J.ready(self, v, name_)
	J.fill(v)
	_face_away()                             # (it burns whoever stands in it: the first version had Edyth before him, and the watch came)
	await J.frames(self, 4)
	var c := await J.cast(self, v)
	print("INFO after the Fan at %s (in town: %s) he is charged with: %s" % [v.player_actor.global_position, MagicLaw.in_town(v, v.player_actor.global_position), _charged()])
	_gate("WY5", staffed and is_ready and bool(c.get("ok", false)) and not _w().last_line.contains("@"), "and he can cast it as he walks away", [name_, c, _w().last_line, v._valley_spells().spells_of(slot)])
	var page: SpellComposerModel = (load("res://ui/ledger/ledger_specs.gd") as GDScript).call(&"make_model", &"spells", {"session": v.session, "slot": slot, "strings": null})
	var said := " ".join(PackedStringArray(page.preview()["lines"]))
	_gate("WY11", page.schools() == ["heat", "charge", "water"] and page.forms().size() == 3 and page.forms().has("cone") and said.contains("3 of 7"), "the spell book's page offers what he knows and says how much there is",
		[page.schools(), page.forms(), said])


## To the side where the nearest of the town's people is farthest off.
func _face_away() -> void:
	var me := v.player_actor.global_position
	var best := Vector3.FORWARD
	var most := -1.0
	for k in 16:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * float(k) / 16.0)
		var near := 99.0
		for a: ValleyResidents.Agent in ValleyTalk.of(v)._residents().agents:
			near = minf(near, a.pos.distance_to(me + d * 5.0))
		if near > most:
			most = near
			best = d
	LJ.face(v, me + best * 5.0)


func _bow() -> void:
	var sk := SkillBook.of(v.session)
	var draw0 := sk.fx(slot, "ranged.draw_mult")
	var met := await _ask("lyra_fenwick", "scene:keep:ways_ask_bow")
	var how := String(met[0])
	var asked := bool(met[1])
	var yes := await _row("scene:row:yes")
	var words := _said()
	await _shut()
	_gate("WY6", v._active_archetype() == "recurve_bow", "her bow is in his hand, however full his belt is", v._active_archetype())
	var a := _w()._beast(v)
	if a == null:
		_gate("WY6", false, "the stag is out there", [how, asked, yes, words, _b().facts(slot, "bow")])
		return
	var speed := 0.0
	var shots := 0
	var bow := 0
	var g: PlayerGear = v.valley_gear.gear
	for c in range(1, 8):
		var it := g.item(int(g.quick(c).get("item_id", 0)))
		if it != null and GearCatalog.archetype_of(it) == "recurve_bow":
			bow = c
	while shots < (3 if OS.has_environment("SK_WAYS_DBG") else 14) and _b().stage(slot, "bow") == "taken":
		a = _w()._beast(v)
		if a == null:
			await _beat()
			continue
		var p := Vector3(a.pos.x, a.y, a.pos.y)
		var me := v.player_actor.global_position
		if Vector2(me.x - p.x, me.z - p.z).length() > 13.0:
			await LJ.walk_to(self, v, p + Vector3(me.x - p.x, 0.0, me.z - p.z).normalized() * 11.0, 0.3)
		if v._active_archetype() != "recurve_bow" and bow > 0:
			await J.press(self, QuickBar.action_of(bow))
			await J.frames(self, 15)
		await J.look(self, v, p + Vector3.UP * 0.8)
		v.last_projectile_fired = {}
		Input.action_press(&"attack")
		for k in 55:
			await physics_frame
			speed = maxf(speed, a.flee_speed)
			if k in [30, 50]:                      # the lens goes out over his shoulder as he draws: the crosshair is laid on again
				await J.look(self, v, Vector3(a.pos.x, a.y + 0.8, a.pos.y))
		var ray := v._player_aim_ray()
		var o: Vector3 = ray["origin"]
		print("INFO under the crosshair: ", _under(), "; the beast at ", Vector3(a.pos.x, a.y, a.pos.y), " state ", a.state, "; by the eye ",
			ValleyWays._hunt(v).projectile_sweep(o, o + (ray["forward"] as Vector3).normalized() * 30.0), "; shot ", v._solve_shot(34.0, 9.8))
		Input.action_release(&"attack")
		await J.frames(self, 30)
		var pr: Variant = v.last_projectile_fired.get("projectile")
		print("INFO shot %d: in hand %s, let go %s, it stands %.1f m off, met %s" % [shots, v._active_archetype(), v.last_projectile_fired.get("variant", "nothing"),
			Vector2(a.pos.x - v.player_actor.global_position.x, a.pos.y - v.player_actor.global_position.z).length(),
			str((pr as RangedArrowProjectile).last_hit_info).left(160) if is_instance_valid(pr) else "?"])
		shots += 1
		await _beat()
		await _beat()
	var fell := _b().stage(slot, "bow")
	how += "," + await _meet("lyra_fenwick")
	var back := await _row("scene:keep:ways_did_bow")
	if fault != "step":
		await _row("scene:row:learn")
	await _shut()
	_gate("WY6", how == "key,key" and asked and yes and not words.contains("{") and _b().has(slot, "bow", "lent") and fell == "did" and speed <= ValleyWays.LIMP_MPS + 0.01 and back
		and sk.fx(slot, "ranged.draw_mult") > draw0 and String(_log().get_entry(slot, "way:bow").get("status", "")) == "completed", "the stag falls to his arrow; the string comes sooner",
		{"met": how, "said": words, "cell": bow, "shots": shots, "stage": fell, "speed": speed, "draw": [draw0, sk.fx(slot, "ranged.draw_mult")], "hit": ValleyWays._hunt(v).last_hit})
	_gate("WY6", shots <= 2, "the first arrow that meets it ends it", shots)


func _hand() -> void:
	print("INFO before the box he is charged with: %s" % _charged())
	var sk := SkillBook.of(v.session)
	var arc0 := sk.fx(slot, "short.backstab_arc_deg")
	var met := await _ask("dain_copper", "scene:keep:ways_ask_hand")
	var how := String(met[0])
	var asked := bool(met[1])
	var yes := await _row("scene:row:yes")
	for _i in 200:                            # nothing pressed: the talk gives way to the box by itself
		if _w().card() != null:
			break
		await physics_frame
	if _w().card() == null:
		print("INFO no lock after his yes: %s, due %s" % [_state("dain_copper"), _w()._card_due])
	var side := ""
	var tries := 0
	while _w().card() != null and tries < 30:
		var body := String((v.hud_orchestrator.interaction_card.get(&"_spec") as Dictionary).get("body", ""))
		var pin: Dictionary = ValleyWays._heist(v).get_lock_state(ValleyWays.LOCK_ID)
		var sweet := int(((pin["pins"] as Array)[int(pin["active_pin_index"])] as Dictionary)["sweet_spot_mdeg"])
		var right := clampi(roundi(float(sweet - 18000) / 36000.0), 0, 4)
		var pick := (right + 2) % 5 if side == "" else right
		await _click(_card_button("try:%d" % pick), "try:%d" % pick)
		tries += 1
		await J.frames(self, 6)
		if side == "" and _w().card() != null:
			side = String((v.hud_orchestrator.interaction_card.get(&"_spec") as Dictionary).get("body", "")).trim_prefix(body.left(20))
	var open := _b().stage(slot, "hand")
	how += "," + await _meet("dain_copper")
	var back := await _row("scene:keep:ways_did_hand")
	if fault != "step":
		await _row("scene:row:learn")
	await _shut()
	_gate("WY7", how == "key,key" and asked and yes and side != "" and open == "did" and back and ValleyThiefLife.picks_left(v) > 0 and not bool(ValleyLaw.of(v.session).record(slot)["wanted"])
		and sk.fx(slot, "short.backstab_arc_deg") > arc0, "the box opens to his hand, and it is no crime",
		{"met": how, "side": side, "tries": tries, "stage": open, "picks": ValleyThiefLife.picks_left(v), "arc": [arc0, sk.fx(slot, "short.backstab_arc_deg")]})


func _paper() -> void:
	var c := ValleyMagicLife.craft(v)
	if not _has_arm("staff"):
		_w()._give(v, "wpn.blunt.staff", {"tier": "iron", "focus": true})
	v.session.surfaces.credit_coin(slot, 5 - c.coin(slot))
	v.session.purse.reconcile(slot)
	await _beat()
	var met := await _ask(ValleyWays.CLERK, "scene:keep:ways_licence")
	var how := String(met[0])
	var asked := bool(met[1])
	var poor := _ids()
	await _row("scene:row:without")
	var without := _said()
	await _row("scene:row:cost")
	var cost := _said()
	await _row("scene:row:poor")
	await _shut()
	v.session.surfaces.credit_coin(slot, 200)
	v.session.purse.reconcile(slot)
	var coin := c.coin(slot)
	how += "," + await _meet(ValleyWays.CLERK)
	await _row("scene:keep:ways_licence")
	var bought := await _row("scene:row:buy")
	await _shut()
	_gate("WY8", how == "key,key" and asked and not poor.has("scene:row:buy") and poor.has("scene:row:poor") and without.contains("watch") and not (without + cost).contains("{") and bought and c.licensed(slot)
		and c.coin(slot) == coin - MagicLaw.price() and TalkScenes.of(v.session).kept(slot, ValleyWays.CLERK).is_empty(), "why, how much, and what happens without it",
		{"met": how, "poor": poor, "without": without, "cost": cost, "coin": [coin, c.coin(slot)], "kept": TalkScenes.of(v.session).kept(slot, ValleyWays.CLERK)})


## Dain is away with the levy: his box is under Marta's bar, and the whole of it is hers.
func _levy() -> void:
	_b()._slots.erase(slot)
	(_log().ensure_slot(slot)["accepted"] as Dictionary).erase("way:hand")      # (as one who has not had it from Dain)
	ValleyWays._heist(v)._locks.erase(ValleyWays.LOCK_ID)
	var st := v.session.deeds.ensure() as PersonStore
	var dain := int(st.person_by_key(&"dain_copper"))
	if not st.extra.has(dain):
		st.extra[dain] = {}
	st.extra[dain]["away"] = 1
	await _beat()
	await _ask(ValleyWays.MARTA, "scene:keep:ways_marta")
	var asked := await _row("scene:row:hand_here")
	var words := _said()
	var page := _ids()
	var yes := await _row("scene:row:yes")
	await _shut()
	var q := _log().get_entry(slot, "way:hand")
	var tries := 0
	while _w().card() != null and tries < 30:
		var pin: Dictionary = ValleyWays._heist(v).get_lock_state(ValleyWays.LOCK_ID)
		var sweet := int(((pin["pins"] as Array)[int(pin["active_pin_index"])] as Dictionary)["sweet_spot_mdeg"])
		await _click(_card_button("try:%d" % clampi(roundi(float(sweet - 18000) / 36000.0), 0, 4)), "try")
		tries += 1
	await _beat()
	var open := _b().stage(slot, "hand")
	var back := await _ask(ValleyWays.MARTA, "scene:keep:ways_did_hand_marta")
	await _row("scene:row:learn")
	var taught := _said()
	await _shut()
	(st.extra[dain] as Dictionary).erase("away")
	_gate("WY12", asked and page.has("scene:row:yes") and words.contains("levy") and not (words + taught).contains("{") and yes and String(q.get("objective", "")).contains("Marta") and open == "did" and bool(back[1])
		and taught.contains("Half a turn") and _b().stage(slot, "hand") == "done", "with Dain at the war the box is Marta's to offer", [words, page, q.get("objective", ""), q.get("status", ""), tries, open, back, taught])


func _dead() -> void:
	_b()._slots.erase(slot)
	var st := v.session.deeds.ensure() as PersonStore
	var id := int(st.person_by_key(&"lyra_fenwick"))
	if fault != "dead":
		st.persons[id].flags = int(st.persons[id].flags) & ~PersonStore.E.P_ALIVE
	await _beat()
	var how := String((await _ask(ValleyWays.MARTA, "scene:keep:ways_marta"))[0])
	var page := _ids()
	await _shut()
	_gate("WY9", how != "" and page.has("scene:row:magic") and page.has("scene:row:hand") and not page.has("scene:row:bow"), "nobody is sent to the dead", page)
