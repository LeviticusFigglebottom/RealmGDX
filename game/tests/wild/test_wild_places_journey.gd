extends SceneTree
## Cloud Y parts 3/4, end to end from New Journey by player commands only (walk, face, the interact key, the card's
## buttons, quick save / quick load):
##   WJ0  New Journey boots the valley; the "places" provider is registered
##   WJ1  the valley has its wild places (bounded), the wayside shrine among them, and its nests and grounds
##   WJ2  walking out to the wayside shrine finds it (journal line and map pin queued, remembered for the slot)
##   WJ3  the HUD prompt there names it: "[@interact] Kneel at the wayside shrine"
##   WJ4  E opens its card (offer / pray / leave)
##   WJ5  the offering: the purse pays, the body heals, the blessing is the slot's, the shrine is tended, a rumour
##   WJ6  a second offering the same day is refused (once a day)
##   WJ7  walking to Stag Hollow, E reads the prints (the hunt itself: test_wild_hunt_journey)
##   WJ8  at the millpond reeds the card: reading the sign, then a stalk: fowl in the pack, one fewer on the ground
##   WJ9  quick save; snares are set; quick load brings back the saved ground without them, the blessing,
##        the tended shrine and the discovery
##   WJ10 the nests offer the roads their beasts (encounter_hooks) and hear back (on_encounter_outcome)
##   WJ11 at the wolf den: watch it, drive the pack off; the den's beasts leave the roads for days
##   WJ12 planted fault: a forged candidate for a place that does not exist is refused, not run
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_places_journey.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


static func _places(v: LivingValley) -> ValleyPlaces:
	return ValleyLife.of(v).provider("places") as ValleyPlaces


func _meat(v: LivingValley, id: String) -> int:
	var led := ValleyEconomyBinding.of(v).ledger()
	if led == null:
		return -1
	var n := 0
	for k: Variant in (led.slot_state(v.local_slot)["commodities"] as Dictionary).keys():
		var c: Dictionary = (led.slot_state(v.local_slot)["commodities"] as Dictionary)[k]
		if String(c.get("id", "")) == id:
			n += int(c.get("count", 0))
	return n


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "wild_places")
	var v: LivingValley = j.get("v")
	var pl := _places(v) if bool(j.get("ok", false)) else null
	_gate("WJ0", bool(j.get("ok", false)) and pl != null, "New Journey boots the valley with the places provider", String(j.get("error", "")))
	if pl == null:
		_end(j)
		return
	var slot := v.local_slot
	pl.ensure_plan(v)
	var shrine_id := ""
	var names: Array[String] = []
	for p: Dictionary in pl.plan_list:
		names.append("%s@(%d,%d)" % [String(p.id), int((p.pos as Vector3).x), int((p.pos as Vector3).z)])
		if String(p.poi) == "wayshrine" and shrine_id == "":
			shrine_id = String(p.id)
	for n: Dictionary in pl.nest_list:
		names.append("%s@(%d,%d)" % [String(n.id), int((n.pos as Vector3).x), int((n.pos as Vector3).z)])
	print("  places: ", ", ".join(names))
	var own := pl.plan_list.size() - pl.country_list.size()      # with the open country on, its places are in the list too, under their own rule
	_gate("WJ1", own >= 6 and own <= int(pl.wp.valley["max_places"]) and shrine_id != "" and pl.nest_list.size() == pl.wn.ids.size(),
		"the valley's wild places, the shrine among them, and its nests and grounds", "%d places, %d of them the country's, %d nests/grounds" % [pl.plan_list.size(), pl.country_list.size(), pl.nest_list.size()])

	# WJ2-WJ6: the wayside shrine.
	var shrine := pl.pos_of(v, shrine_id)
	await LJ.walk_to(self, v, shrine, 1.4)
	await _frames(40)
	_gate("WJ2", pl.is_discovered(v, shrine_id) and pl.toast_log.has("Found: The wayside shrine") and String((pl.finds.get(shrine_id, {}) as Dictionary).get("id", "")) == shrine_id
		and String((pl.finds.get(shrine_id, {}) as Dictionary).get("journal", "x")) == "" and String((pl.finds.get(shrine_id, {}) as Dictionary).get("pin", "x")) == "",
		"walking out to the shrine finds it: a toast, a journal line and a map pin", "toasts %s found %s" % [str(pl.toast_log), str((pl.finds.get(shrine_id, {}) as Dictionary))])
	var t := v.interact_target()
	_gate("WJ3", String(t.get("provider", "")) == "places" and LJ.prompt(v) == "[@interact] Kneel at the wayside shrine", "the prompt names the shrine", LJ.prompt(v))
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp * 0.5     # the road has hurt them (setup, not a command)
	await LJ.press(self, v, &"interact")
	var ids := LJ.card_ids(v)
	_gate("WJ4", "offer" in ids and "pray" in ids and "leave" in ids, "E opens the shrine's card", str(ids))
	var purse0: int = v.session.surfaces.coin_of(slot)
	var hp0 := v.player_actor.vitals.hp
	var store := WildPlacesStore.of(v.session)
	LJ.press_card(v, "offer")
	await _frames(3)
	var day := ValleyPlaces.today(v)
	var rumours: Array = v.session.quest_log.get_rumors(slot)
	_gate("WJ5", bool(pl.last_outcome.get("ok", false)) and v.session.surfaces.coin_of(slot) == purse0 - 2 and v.player_actor.vitals.hp > hp0
		and int((store.slot(slot)["boons"] as Dictionary).get("wayfarers_grace", -1)) >= day and int(store.place(shrine_id).get("tended_until", -1)) > day
		and rumours.any(func(r: Dictionary) -> bool: return String(r.get("rumor_id", "")).begins_with("wild_place:")),
		"the offering: paid, healed, blessed, tended, talked of", "%s purse %d->%d hp %.0f->%.0f" % [String(pl.last_outcome.get("text", "")), purse0, v.session.surfaces.coin_of(slot), hp0, v.player_actor.vitals.hp])
	var lit := LJ.press_card(v, "offer")            # its button is shut now, and says why (cloud CT, S12)
	pl.choose(v, "offer")                           # planted: asked for directly it is refused all the same
	await _frames(3)
	_gate("WJ6", not lit and String(pl.last_outcome.get("refused", "")) == "today" and v.session.surfaces.coin_of(slot) == purse0 - 2, "once a day", String(pl.last_outcome.get("text", "")))
	LJ.press_card(v, "leave")
	await _frames(3)

	# WJ7: Stag Hollow is hunted with bow and body (test_wild_hunt_journey): E reads the prints and opens no card.
	var hollow := pl.pos_of(v, "stag_hollow")
	await LJ.walk_to(self, v, hollow, 1.4)
	await _frames(10)
	await LJ.press(self, v, &"interact")
	_gate("WJ7", LJ.card_ids(v).is_empty() and String(pl.last_outcome.get("choice", "")) == "track" and String(pl.last_outcome.get("text", "")) != "",
		"E at Stag Hollow reads the prints, no card", "%s prompt %s" % [String(pl.last_outcome.get("text", "")), LJ.prompt(v)])

	# WJ8: the millpond reeds, whose fowl have no body to hunt yet, keep their card.
	const REEDS := "millpond_reeds"
	await LJ.walk_to(self, v, pl.pos_of(v, REEDS), 1.4)
	await _frames(10)
	await LJ.press(self, v, &"interact")
	ids = LJ.card_ids(v)
	var ns: Dictionary = store.nests.get(REEDS, {})
	var n0 := float(ns.get("n", 0.0))
	var meat0 := _meat(v, "fowl")
	LJ.press_card(v, "track")
	await _frames(3)
	var took := 0
	var tries := 0
	while took == 0 and tries < 2:
		LJ.press_card(v, "stalk")
		await _frames(3)
		took = int(pl.last_outcome.get("taken", 0))
		tries += 1
	var n1 := float(store.nests[REEDS]["n"])
	_gate("WJ8", "stalk" in ids and "track" in ids and "snares" in ids and "leave" in ids and took == 1 and _meat(v, "fowl") == meat0 + 1 and n1 < n0,
		"a tracked stalk on the card: fowl in the pack, one fewer", "%s %s fowl %d->%d n %.2f->%.2f" % [str(ids), String(pl.last_outcome.get("text", "")), meat0, _meat(v, "fowl"), n0, n1])

	# WJ9: save, change, load.
	LJ.press_card(v, "leave")
	await _frames(3)
	await LJ.press(self, v, &"quick_save")
	await _frames(3)
	await LJ.press(self, v, &"interact")
	LJ.press_card(v, "snares")
	await _frames(3)
	var set_mid := (store.slot(slot)["snares"] as Dictionary).has(REEDS)
	LJ.press_card(v, "leave")
	await _frames(3)
	await LJ.press(self, v, &"quick_load")
	await _frames(30)
	store = WildPlacesStore.of(v.session)
	pl = _places(v)
	var hunts_back: Array = (store.slot(slot)["hunts"] as Dictionary).get(REEDS, [-1, 0])
	_gate("WJ9", set_mid and not (store.slot(slot)["snares"] as Dictionary).has(REEDS) and int(hunts_back[1]) == tries and absf(float(store.nests[REEDS]["n"]) - n1) < 0.01
		and int((store.slot(slot)["boons"] as Dictionary).get("wayfarers_grace", -1)) >= day and int(store.place(shrine_id).get("tended_until", -1)) > day
		and pl.is_discovered(v, shrine_id),
		"quick load brings back the ground, the blessing, the tended shrine, the discovery",
		"snares set %s, hunts %s n %.2f" % [str(set_mid), str(hunts_back), float(store.nests[REEDS]["n"])])

	# WJ10: the roads.
	var den := pl.pos_of(v, "deepwood_wolf_den")
	var hooks := pl.encounter_hooks(v, den)
	var beast: Dictionary = {}
	for h: Dictionary in hooks:
		if String(h.kind) == "beast_on_kill" and String(h.ref) == "deepwood_wolf_den":
			beast = h
	var nd0 := float(store.nests["deepwood_wolf_den"]["n"])
	if not beast.is_empty():
		pl.on_encounter_outcome(v, beast, "fight", {"won": true, "killed": 1})
	_gate("WJ10", not beast.is_empty() and String(beast.source) == "places" and float(store.nests["deepwood_wolf_den"]["n"]) == nd0 - 1.0,
		"a swollen den sends beasts to the roads, and a beast killed there is one fewer", "%d hooks, den %.2f -> %.2f" % [hooks.size(), nd0, float(store.nests["deepwood_wolf_den"]["n"])])

	# WJ11: the den itself: E, watch it, drive the pack off; its beasts leave the roads for days.
	#   (In a fight a place is not offered, ValleyKeyGate: he creeps up to where its prompt begins, as its words say.)
	Input.action_press(&"crouch")
	await LJ.walk_to(self, v, den, pl.reach_of("deepwood_wolf_den") - 1.0)
	await _frames(10)
	var noticed := ValleyKeyGate.fight_on(v) != &""
	print("  at the den's edge, crouched: noticed %s" % noticed)
	if noticed:
		v.combat_encounters.set_wolves_lie_low(true)
		for i in 600:
			if ValleyKeyGate.fight_on(v) == &"":
				break
			await _frames(1)
	await LJ.press(self, v, &"interact")
	Input.action_release(&"crouch")
	ids = LJ.card_ids(v)
	var scout_ok := LJ.press_card(v, "scout")
	await _frames(3)
	var scout_line := String(pl.last_outcome.get("text", ""))
	LJ.press_card(v, "drive")
	await _frames(3)
	var drive_line := String(pl.last_outcome.get("text", ""))
	var after := pl.encounter_hooks(v, den).filter(func(h: Dictionary) -> bool: return String(h.kind) == "beast_on_kill" and String(h.ref) == "deepwood_wolf_den")
	LJ.press_card(v, "leave")
	await _frames(3)
	_gate("WJ11", "fight" in ids and scout_ok and scout_line != "" and int(store.nests["deepwood_wolf_den"].get("paused_until", -1)) > ValleyPlaces.today(v) and after.is_empty(),
		"at the den: scout it, drive the pack off, and the roads are quiet of it", "%s | %s | %s" % [str(ids), scout_line, drive_line])

	var forged := {"kind": ValleyLife.KIND, "provider": "places", "id": "places:wp:nowhere"}
	_gate("WJ12", not v.use_interact_target(forged), "planted fault: a candidate for a place that does not exist is refused")
	_end(j)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("WILD PLACES JOURNEY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
