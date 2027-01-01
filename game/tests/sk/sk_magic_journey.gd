extends RefCounted
## Cloud SK magic: the player's own way into magic for the live tests (never run alone): New Journey by its buttons with
## the creator's "hybrid" discipline (a sword and a staff), keys through Input.parse_input_event, card buttons pressed.

const LJ := preload("res://tests/life/life_journey.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")


static func frames(tree: SceneTree, n: int) -> void:
	for _i in n:
		await tree.process_frame


## Title -> New Journey by the buttons (audit 1 rule 1): New Journey, seed 11, "The Open World", the wizard's Next
## until the creator opens ("Who You Are"), its Next to the discipline page, the "hybrid" discipline's card (a sword
## and a staff: the default blade start carries no staff), Next to the end, which begins the journey. `slot`: the seat
## the launcher is started for (its own `--slot N`), as a second player at this machine would.
static func begin(tree: SceneTree, tag: String, discipline := "hybrid", seed_v := 11, slot := 0) -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("life_tmp_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher: RealmLauncher = FD.make_launcher(tree, tmp, tag) if slot == 0 else _seat(tree, tmp, slot)
	await frames(tree, 4)
	var menu := launcher.menu_node
	var fail := func(why: String) -> Dictionary: return {"ok": false, "launcher": launcher, "error": why}
	var ng := menu.find_child("NewGameButton", true, false) as Button
	if ng == null:
		return fail.call("no New Journey button")
	ng.pressed.emit()
	await frames(tree, 3)
	var spin := menu.find_child("SeedSpin", true, false)
	if spin is SpinBox:
		(spin as SpinBox).value = seed_v
	await frames(tree, 2)
	var eb := menu.find_child("Experience_sandbox", true, false) as Button
	if eb == null:
		return fail.call("no experience button")
	eb.pressed.emit()
	await frames(tree, 2)
	var cv: CharacterCreator = null
	for _i in 6:
		cv = menu.find_child("CharacterCreatorView", true, false) as CharacterCreator
		if cv != null and cv.visible:
			break
		var nx := menu.find_child("WizardNextButton", true, false) as Button
		if nx == null:
			return fail.call("no wizard Next")
		nx.pressed.emit()
		await frames(tree, 6)
	if cv == null or not cv.visible:
		return fail.call("the creator did not open")
	var cnext := cv.find_child("CreatorNextButton", true, false) as Button
	for _i in 12:
		if cv.page == "discipline":
			break
		cnext.pressed.emit()
		await frames(tree, 3)
	var card := cv.find_child("Discipline_" + discipline, true, false)
	var pick := card.find_child("Choose", true, false) as Button if card != null else null
	if pick == null:
		return fail.call("no such card on page %s" % cv.page)
	pick.pressed.emit()
	await frames(tree, 3)
	for _i in 4:
		if launcher.active_world != null:
			break
		cnext = cv.find_child("CreatorNextButton", true, false) as Button
		cnext.pressed.emit()
		await frames(tree, 6)
	for _i in 30:
		await tree.physics_frame
	var v := launcher.active_world as LivingValley
	if v == null or v.session == null:
		return {"ok": false, "launcher": launcher, "v": v, "error": "no valley (page %s)" % cv.page}
	return {"ok": true, "launcher": launcher, "v": v, "tmp": tmp}


static func _seat(tree: SceneTree, tmp: String, slot: int) -> RealmLauncher:
	var launcher := (ResourceLoader.load(FD.LAUNCHER_SCENE) as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.call(&"_apply_cli_storage_overrides", RealmLauncher.parse_cli_args(PackedStringArray(["--slot=%d" % slot,
		"--saves-root=" + tmp.path_join("saves"), "--prefs-dir=" + tmp.path_join("prefs")])))
	tree.root.add_child(launcher)
	return launcher


## SK_MAGIC_FAULT=<path in data/magic/walked.json>[=<json value>], ";" between: takes that rule out, or sets it.
static func plant() -> void:
	for f: String in OS.get_environment("SK_MAGIC_FAULT").split(";", false):
		var kv := f.split("=", true, 1)
		var parts := kv[0].split(".")
		var d: Dictionary = SpellCraft.rules()
		for i in parts.size() - 1:
			d = d.get(parts[i], {})
		var k := parts[parts.size() - 1]
		var there := d.has(k)
		if kv.size() > 1:
			d[k] = JSON.parse_string(kv[1])
		else:
			d.erase(k)
		print("planted fault: %s (it was there: %s)" % [f, there])


## The card of whoever has the key now, its button pressed by its id.
static func choose(tree: SceneTree, v: LivingValley, id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await frames(tree, 4)
	return ok


## Writes the spells at the wise-woman's table by its cards: rows [school, shape].
static func write(tree: SceneTree, v: LivingValley, rows: Array) -> void:
	for w: Array in rows:
		if ValleyMagicLife.of(v).card() == null:
			await open_place(tree, v, "table")
		await click(tree, v, "write")
		await click(tree, v, "school:" + String(w[0]))
		await click(tree, v, "form:" + String(w[1]))
		await frames(tree, 2)
	ValleyMagicLife.of(v).close_card()


## Seeds, to save hours: Elements and Mysteries at `level`, the purse at `coin`, the schools and shapes named known.
static func grant(v: LivingValley, level: int, coin: int, schools: Array, forms: Array) -> void:
	var slot := v.local_slot
	var c := ValleyMagicLife.craft(v)
	SkillBook.of(v.session).seed_slot(slot, {"levels": {"elements": level, "mysteries": level}})
	v.session.surfaces.credit_coin(slot, maxi(0, coin - c.coin(slot)))
	v.session.purse.reconcile(slot)
	for id: String in schools:
		if not c.knows(slot, "schools", id):
			(c._st(slot)["schools"] as Array).append(id)
	for id: String in forms:
		if not c.knows(slot, "forms", id):
			(c._st(slot)["forms"] as Array).append(id)


static func fill(v: LivingValley) -> void:
	var w := v._valley_spells().will_of(v.player_actor.actor_id)
	w["cur"] = w["max"]


## A key, as the player presses it.
static func press(tree: SceneTree, action: StringName, hold := 2) -> void:
	Input.parse_input_event(LJ.action_event(action, true))
	await frames(tree, hold)
	Input.parse_input_event(LJ.action_event(action, false))
	await frames(tree, 2)


## The staff to hand by its quick key. True when it is there.
static func staff(tree: SceneTree, v: LivingValley) -> bool:
	if v._active_archetype() == "spell_staff":
		return true
	var g: PlayerGear = v.valley_gear.gear
	for c in range(1, 8):
		var it := g.item(int(g.quick(c).get("item_id", 0)))
		if it != null and GearCatalog.is_focus(it):
			await press(tree, QuickBar.action_of(c))
			await frames(tree, 10)
			break
	return v._active_archetype() == "spell_staff"


## Readies a spell by its name with the spell key alone.
static func ready(tree: SceneTree, v: LivingValley, spell_name: String) -> bool:
	var sp := v._valley_spells()
	for _i in sp.spells_of(v.local_slot).size() + 1:
		if String(sp.spell_of(v.local_slot).name) == spell_name:
			return true
		await press(tree, &"spell_radial")
		await frames(tree, 3)
	return false


## Lays the crosshair on a point in the world, as a player does: he turns until it rests there. (The lens glides to its
## place behind him and sways, so an angle worked out once ends beside or above the mark.)
static func look(tree: SceneTree, v: LivingValley, at: Vector3) -> void:
	LJ.face(v, at)
	await frames(tree, 3)
	var still := 0
	var end := Time.get_ticks_msec() + 4000
	while still < 4 and Time.get_ticks_msec() < end:
		var ray := v._player_aim_ray()
		var f := (ray["forward"] as Vector3).normalized()
		var d := (at - (ray["origin"] as Vector3)).normalized()
		var yaw := angle_difference(atan2(f.x, f.z), atan2(d.x, d.z))
		var pitch := asin(clampf(d.y, -1.0, 1.0)) - asin(clampf(f.y, -1.0, 1.0))
		still = still + 1 if absf(yaw) < 0.01 and absf(pitch) < 0.01 else 0
		v.player_ctrl.cam_yaw += yaw
		v.player_ctrl.cam_pitch += pitch
		await tree.physics_frame
		await tree.process_frame


## One press of the cast key; the caster's report of that cast ({} when none came).
static func cast(tree: SceneTree, v: LivingValley, wait_ms := 20000) -> Dictionary:
	var got: Array[Dictionary] = []
	var hear := func(_ps: int, r: Dictionary) -> void: got.append(r)
	v._valley_spells().cast_submitted.connect(hear)
	await press(tree, &"cast_bolt")
	var t_end := Time.get_ticks_msec() + wait_ms
	while got.is_empty() and Time.get_ticks_msec() < t_end:
		await tree.process_frame
	v._valley_spells().cast_submitted.disconnect(hear)
	await frames(tree, 20)
	return got[0] if not got.is_empty() else {}


## Walks to one of the places of magic and presses the interact key. True when its card is open.
static func open_place(tree: SceneTree, v: LivingValley, place: String) -> bool:
	var ml := ValleyMagicLife.of(v)
	var at: Vector3 = ml.places(v).get(place, Vector3.INF)
	if at == Vector3.INF:
		return false
	await LJ.walk_to(tree, v, at, 0.9)
	LJ.face(v, at)
	await tree.physics_frame
	await frames(tree, 3)
	await press(tree, &"interact")
	return ml.card() != null


## Clicks a card's button by its choice id. False when it is not there or shut.
static func click(tree: SceneTree, v: LivingValley, id: String) -> bool:
	var ml := ValleyMagicLife.of(v)
	var c := ml.card()
	if c == null:
		return false
	for i in 24:
		var b := c.choice_button_at(i)
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			if b.disabled:
				return false
			b.pressed.emit()
			await frames(tree, 3)
			return true
	return false


## Down into the barrow by its own mouth and the key (the arch stands off the green since the one tree's fourth line).
static func into_barrow(tree: SceneTree, v: LivingValley) -> void:
	var at := v.world.barrow_pos + v.world.barrow_out() * 4.5
	at.y = v.world.ground_y_at(at.x, at.z)
	await LJ.walk_to(tree, v, at, 0.9)
	LJ.face(v, v.world.barrow_pos)
	await frames(tree, 3)
	await press(tree, &"interact")
	await frames(tree, 40)


## Finds the one who teaches the schools wherever the day has them, walks up from whichever side gives the interact key to
## them (their talk, or the healer's card), and asks for a lesson by the row there. The hour moves on by halves until they
## can be reached. True when the lesson's card is open.
static func ask_tutor(tree: SceneTree, v: LivingValley) -> bool:
	var ml := ValleyMagicLife.of(v)
	var talk := ValleyTalk.of(v)
	ml.close_card()
	await frames(tree, 2)
	var key := String(ValleyMagicLife.tutor_of(v).get("key", ""))
	for _i in 60:
		for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			var a := talk._residents().agent(key)
			if a == null or not a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]:
				break
			await LJ.walk_to(tree, v, a.pos + side * 1.1, 0.0)
			LJ.face(v, talk._residents().agent(key).pos)
			await frames(tree, 3)
			var t := v.interact_target()
			if String(t.get("key", "")) != key and String(t.get("id", "")) != "needs:healer":
				continue
			await press(tree, &"interact")
			await frames(tree, 2)
			if talk.is_open():
				for turn: String in [TalkMenu.QUESTIONS, TalkMenu.GROUP + "lessons", ValleyMagicLife.ASK]:      # lessons stand behind the questions (the talk's menu of 31 Dec)
					for b: Button in talk.panel.choice_buttons():
						if String(b.get_meta(&"choice_id", "")) == turn:
							b.pressed.emit()
							break
					await frames(tree, 2)
			else:
				LJ.press_card(v, ValleyMagicLife.ASK)
			await frames(tree, 5)
			if ml.card() != null:
				return true
			if talk.is_open():
				print("INFO the tutor %s has no row for it: %s" % [key, talk.panel.choice_buttons().map(func(b: Button) -> String: return String(b.get_meta(&"choice_id", "")))])
				for b: Button in talk.panel.choice_buttons():      # a matter of their own comes first: put off, as a player does
					if String(b.get_meta(&"choice_id", "")) in ["scene:row:later", "scene:row:refuse"]:
						b.pressed.emit()
						await frames(tree, 5)
						break
				talk.close()
			LJ.press_card(v, "leave")
			await frames(tree, 2)
			break
		ValleyLawLife.pass_minutes(v, 30)
		await frames(tree, 6)
	return false


## Spec G121: the number of the next road encounter (from the slot's own on) whose own draws put a caster of this mind among
## `count` men: "first" (every spell he has he throws unprovoked), "holds" or "refuses" (the best he would do).
static func next_band(v: LivingValley, kind: String, want: String, count := 3, from := -1) -> int:
	var fs: Dictionary = (WildEncounterDirector.doc().kinds as Dictionary)[kind].fighters
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	var sd := WildEncounters._seed(v.session)
	var id := from if from >= 0 else int(WildEncounterLog.of(v.session).slot(v.local_slot)["seq"])
	for k in 4000:
		var c := FoeCaster.on_road(fs, count, 1, sd, id + k, {})
		if c.is_empty():
			continue
		var whos := range(count).map(func(i: int) -> int: return wild._fighter_seed(v, {"id": id + k}, i))
		var one := FoeCaster.of_band(c, whos, id + k, sd, {}, MagicLaw.regimes(v))
		if one.is_empty():
			continue
		var fc := one.caster as FoeCaster
		if fc.stance() == want and (want != "first" or fc.spells.all(fc.dares)):
			return id + k
	return -1


## Out on the longest road a band with such a caster stands ahead (one fight behind the player: the first is never against
## one); he walks up, presses the key and "Fight them". {id, ids, f (the caster's record), caster}; f {} when none came.
static func meet_caster(tree: SceneTree, v: LivingValley, want: String, count := 3, id := -1) -> Dictionary:
	var slot := v.local_slot
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	if not wild.live_of(slot).is_empty():
		wild._clear(v, slot)
	var roads := wild.roads(v)
	var best := ""
	for r: String in roads.keys():
		if best == "" or float(roads[r].s1) > float(roads[best].s1):
			best = r
	var xz: Vector2 = wild._road_xz(roads[best], minf(150.0, float(roads[best].s1) - 40.0))
	await LJ.walk_to(tree, v, LJ.ground(v, Vector3(xz.x, 0.0, xz.y)), 0.0)
	if not wild.live_of(slot).is_empty():
		wild._clear(v, slot)
	var log := WildEncounterLog.of(v.session)
	if wild._fights_before(v, slot) < 1:
		log.record(slot, {"id": 0, "kind": "highwaymen", "tick": 0, "road": best, "choice": "fight", "outcome": "", "trace": "fought", "money_delta": 0}, WildEncounters._pacing())
	var n := id if id >= 0 else next_band(v, "highwaymen", want, count)
	log.slot(slot)["seq"] = n
	var place := wild.place_info(v, v.player_actor.global_position)
	var e := wild._make(v, "highwaymen", wild.read_world(v, place), place, {}, 9001, WildEncounters.now_min(v))
	(e["cast"] as Dictionary)["count"] = count
	wild._live[slot] = e
	await LJ.walk_to(tree, v, e["pos"], 1.6)
	await LJ.press(tree, v, &"interact")
	LJ.press_card(v, "fight")
	await frames(tree, 4)
	return caster_of(v).merged({"id": n})


static func caster_of(v: LivingValley) -> Dictionary:
	var ids: Array = (ValleyLife.of(v).provider("wild") as WildEncounters).live_of(v.local_slot).get("fighters", [])
	for i: Variant in ids:
		var r: Dictionary = v.combat_encounters._targets_by_id.get(String(i), {})
		if r.has("caster"):
			return {"ids": ids, "f": r, "caster": FoeCaster.of(r), "seat": ids.find(i)}
	return {"ids": ids, "f": {}, "caster": null, "seat": -1}
