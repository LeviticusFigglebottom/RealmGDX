extends SceneTree
## Cloud SK, part lore: medicine, stewardship, elements and mysteries lived in the walked valley, from New Journey, by
## player commands only (walk, face and look, the interact key, the weapon and spell slot keys, the cast key, card
## buttons, quick save / quick load). To save time the four skills are seeded to level 25 with book.seed_slot (one
## call, said in LORE5) after each has been seen to rise by doing; the choice itself is made on the card a rest opens.
##   LORE0  New Journey (the creator's "hybrid" discipline picked on the wizard's creator step: a sword and a staff)
##          boots the valley; the four lore skills are in the book
##   LORE1  medicine: herbs bought at the wise-woman's bench and a draught brewed there (its card's buttons) raise
##          medicine's XP
##   LORE2  elements: with the staff (its weapon slot key) and Flame (spell slot 1), the cast key casts and elements' XP rises;
##          the Will the cast cost is the spell's own (no perk)
##   LORE3  mysteries: Tide (spell slot 2) cast the same way raises mysteries' XP; its Will cost; Will's comeback rate
##          after a run of casts (no perk)
##   LORE4  stewardship: forge shifts earn the price; Eastgate Cottage bought at its door, a furnishing set and a lodger
##          (the home card's buttons) raise stewardship's XP; the lodger's rent (no perk)
##   LORE5  (levels seeded to 25 to save time) sleeping at home (the card's rest) opens the choice card, which offers a
##          waiting lore tier
##   LORE6  choose_on_card picks Steady Hand at the Still (medicine_1a), Good Landlord (stewardship_1a), Economy of
##          Flame (elements_1a) and Deep Well (mysteries_1b): the book keeps them
##   LORE7  medicine live: the same draught brewed at the bench the same way comes out 15% stronger (its potency and
##          so its quality and worth: StationCraft._make); the first brew before the perk is the planted fault
##   LORE8  stewardship live: the lodger pays 4 more a week (rent_of; the home card's lodger line); planted fault: the
##          furnishing price (the other side's key) is unchanged
##   LORE9  elements live: Flame costs a fifth less Will; planted fault: Tide's cost is unchanged (elements' perk leaves
##          the other school alone, and mysteries chose the other side of its cost perk)
##   LORE10 mysteries live: Will comes back 1.3 x as fast after a run of casts
##   LORE11 quick save and quick load keep the four choices; Flame's cost and the rent still carry them
##   LORE12 no orphan nodes at the end
## Run: godot --headless --path game --script res://tests/sk/test_sk_lore.gd

const LJ := preload("res://tests/life/life_journey.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const LORE: Array[String] = ["medicine", "stewardship", "elements", "mysteries"]

var checks := 0
var fails := 0
var _orphans0 := 0
var _casts: Array[Dictionary] = []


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


func _book(v: LivingValley) -> SkillBook:
	return SkillBook.of(v.session)


func _xp(v: LivingValley) -> Dictionary:
	var b := _book(v)
	var out := {}
	for s: String in LORE:
		out[s] = b.xp(v.local_slot, s)
	return out


# ------------------------------------------------------------------ New Journey with the creator

## Title -> New Journey as LJ.begin, but on the wizard's third step the player opens the character creator and picks
## the "hybrid" discipline (a sword and a staff): the default (blade) carries no staff, so no spell could be cast.
func _begin(tag: String) -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("life_tmp_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher: RealmLauncher = FD.make_launcher(self, tmp, tag)
	await _frames(3)
	var menu := launcher.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(11)
	var booted := menu.start_watch_world(5)
	if not bool(booted.get("ok", false)):
		return {"ok": false, "launcher": launcher, "error": "watch world"}
	var roster := menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)
	var sid := int((roster[0] as Dictionary)["id"]) if not roster.is_empty() else 0
	var gen := menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, sid, 0)
	var bg_id := ""
	for bg: Dictionary in (gen.get("backgrounds", []) as Array):
		if bg_id == "" or String(bg.get("archetype", "")) == "market_craft":
			bg_id = String(bg["id"])
	menu.spawn_picker.select_background(0, bg_id)
	menu.start_character_creator()
	await _frames(2)
	menu._creator_view.choose_discipline("hybrid")
	await _frames(2)
	var cfg := menu.launch_new_world()
	await _frames(4)
	var v := launcher.active_world as LivingValley
	if not bool(cfg.get("ok", false)) or v == null or v.session == null:
		return {"ok": false, "launcher": launcher, "v": v, "error": String(cfg.get("error", "no valley"))}
	return {"ok": true, "launcher": launcher, "v": v, "tmp": tmp}


## Presses the weapon slot keys until the staff is in hand; the slot's action, or &"" when none holds it.
func _staff_key(v: LivingValley) -> StringName:
	for k: StringName in [&"weapon_slot_1", &"weapon_slot_2", &"weapon_slot_3", &"weapon_slot_4"]:
		await LJ.press(self, v, k)
		await _frames(10)
		if v._active_archetype() == "spell_staff":
			return k
	return &""


# ------------------------------------------------------------------ the bench

func _craft_button(v: LivingValley, id: String) -> Button:
	var cs := ValleyCraftStations.of(v)
	var c: Control = cs.card.card() if cs.card != null else null
	for i in 24:
		var b: Button = c.call(&"choice_button_at", i) as Button if c != null else null
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			return b
	return null


func _craft(v: LivingValley, id: String) -> Dictionary:
	var b := _craft_button(v, id)
	if b == null or b.disabled:
		return {"ok": false, "error": "no button " + id}
	ValleyCraftStations.of(v).last_result = {}
	b.pressed.emit()
	await _frames(3)
	return ValleyCraftStations.of(v).last_result


func _go_bench(v: LivingValley) -> bool:
	var at: Variant = null
	for rh: Dictionary in ValleyEconomyBinding.of(v).rehost_points(v.player_actor.global_position):
		if String(rh.get("kind", "")) == "craft" and String(rh["id"]) == "bench":
			at = rh["pos"]
	if not (at is Vector3):
		return false
	var cs := ValleyCraftStations.of(v)
	await LJ.walk_to(self, v, (at as Vector3) + Vector3(0.0, 0.0, 1.2), 0.0)
	LJ.face(v, at as Vector3)
	await physics_frame
	await LJ.press(self, v, &"interact")
	await _frames(2)
	return cs.is_open() and cs.open_station == "bench"


# ------------------------------------------------------------------ casting

func _on_cast(player_slot: int, result: Dictionary) -> void:
	_casts.append({"slot": player_slot, "res": result.duplicate()})


func _will(v: LivingValley) -> Dictionary:
	return v._valley_spells().will_of(v.player_actor.actor_id)


func _wait_full_will(v: LivingValley) -> void:
	var t_end := Time.get_ticks_msec() + 60000
	while float(_will(v).cur) < float(_will(v).max) - 0.0001 and Time.get_ticks_msec() < t_end:
		await process_frame


## One press of the cast key looking down before the feet (a touch on the ground); returns the cast's report.
func _cast(v: LivingValley) -> Dictionary:
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
	v.player_ctrl.cam_pitch = -1.0
	await _frames(3)
	var n0 := _casts.size()
	var ev := LJ.action_event(&"cast_bolt", true)
	v._unhandled_input(ev)
	await process_frame
	v._unhandled_input(LJ.action_event(&"cast_bolt", false))
	var t_end := Time.get_ticks_msec() + 20000
	while _casts.size() == n0 and Time.get_ticks_msec() < t_end:
		await process_frame
	await _frames(20)
	return (_casts[n0]["res"] as Dictionary) if _casts.size() > n0 else {}


## The Will one cast of the readied spell costs, cast from a full pool.
func _cast_cost(v: LivingValley) -> Dictionary:
	await _wait_full_will(v)
	var mx := float(_will(v).max)
	var r := await _cast(v)
	return {"cost": mx - float(r.get("will", mx)), "res": r}


## Will's comeback per second of the caster's own clock, after a run of `n` casts (sampled while it climbs).
func _regen_rate(v: LivingValley, n: int) -> float:
	await _wait_full_will(v)
	for _i in n:
		await _cast(v)
	var sp := v._valley_spells()
	var w := _will(v)
	var t_end := Time.get_ticks_msec() + 30000
	while sp._will_t - float(w.last_cast) < 3.3 and Time.get_ticks_msec() < t_end:
		await process_frame
	var c0 := float(w.cur)
	var t0 := sp._will_t
	while sp._will_t - t0 < 0.8 and Time.get_ticks_msec() < t_end:
		await process_frame
	if float(w.cur) >= float(w.max) - 0.0001:
		return -1.0
	return (float(w.cur) - c0) / maxf(0.001, sp._will_t - t0)


# ------------------------------------------------------------------ the house

func _homes_life(v: LivingValley) -> ValleyHomesLife:
	return ValleyLife.of(v).provider("property") as ValleyHomesLife


func _go_door(v: LivingValley, hs: Dictionary) -> void:
	await LJ.walk_to(self, v, ValleyHomesLife.door_point(hs), 0.9)
	LJ.face(v, hs["door"] as Vector3)
	await physics_frame


func _use(v: LivingValley) -> void:
	await LJ.press(self, v, &"interact")
	await _frames(2)


func _card(v: LivingValley, id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await _frames(3)
	return ok


# ------------------------------------------------------------------ run

func _run() -> void:
	_orphans0 = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await _begin("sk_lore")
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("LORE0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	await _frames(10)
	var slot := v.local_slot
	var sbl := ValleySkillBookLife.of(v)
	var b := _book(v)
	_gate("LORE0", sbl != null and b != null and b.skills.has("medicine") and b.skills.has("stewardship") and b.skills.has("elements")
		and b.skills.has("mysteries") and sbl.hook("lore") != null, "New Journey boots; the lore skills and their hook are bound",
		"levels %s" % str(_xp(v)))
	if sbl == null or b == null:
		await _end(j)
		return

	# ---- LORE1: the bench.
	var x0 := _xp(v)
	var at_bench := await _go_bench(v)
	var buy1 := await _craft(v, "buy")
	var buy2 := await _craft(v, "buy")
	var brew1 := await _craft(v, "make")
	await _frames(4)
	var x1 := _xp(v)
	_gate("LORE1", at_bench and bool(buy1.get("ok", false)) and bool(buy2.get("ok", false)) and bool(brew1.get("ok", false))
		and float(x1["medicine"]) > float(x0["medicine"]), "herbs bought and a draught brewed at the bench raise medicine",
		"bench=%s buy=%s/%s brew=%s q %.3f xp %.1f -> %.1f" % [str(at_bench), str(buy1.get("ok")), str(buy2.get("ok")), str(brew1.get("ok")),
			float(brew1.get("quality01", 0.0)), float(x0["medicine"]), float(x1["medicine"])])
	await _craft(v, "leave")

	# ---- LORE2 / LORE3: the staff, Flame and Tide.
	var sp := v._valley_spells()
	sp.cast_submitted.connect(_on_cast)
	var post: Vector3 = v.combat_encounters.get_target_status("dummy_timber").get("pos")
	await LJ.walk_to(self, v, post + Vector3(4.0, 0.0, 4.0), 0.0)
	var staff := await _staff_key(v)
	await LJ.press(self, v, &"spell_slot_1")
	await _frames(4)
	var xa := _xp(v)
	var flame0 := await _cast_cost(v)
	var xb := _xp(v)
	var fres: Dictionary = flame0["res"]
	_gate("LORE2", staff != &"" and bool(fres.get("ok", false)) and String(fres.get("school", "")) == "heat" and float(xb["elements"]) > float(xa["elements"])
		and float(flame0["cost"]) > 0.0, "the cast key with the staff and Flame casts; elements rises",
		"staff %s cast %s cost %.2f xp %.2f -> %.2f" % [staff, str(fres), float(flame0["cost"]), float(xa["elements"]), float(xb["elements"])])
	await LJ.press(self, v, &"spell_slot_2")
	await _frames(4)
	var tide0 := await _cast_cost(v)
	var xc := _xp(v)
	var regen0 := await _regen_rate(v, 4)
	var tres: Dictionary = tide0["res"]
	_gate("LORE3", bool(tres.get("ok", false)) and String(tres.get("school", "")) == "water" and float(xc["mysteries"]) > float(xb["mysteries"])
		and float(tide0["cost"]) > 0.0 and regen0 > 0.0, "Tide cast the same way raises mysteries; its cost and Will's comeback without a perk",
		"cast %s cost %.2f xp %.2f -> %.2f regen %.3f/s" % [str(tres.get("spell", "")), float(tide0["cost"]), float(xb["mysteries"]), float(xc["mysteries"]), regen0])

	# ---- LORE4: a house in town.
	await LJ.press(self, v, &"weapon_slot_1")
	await _frames(10)
	var homes := ValleyHomes.of(v.session)
	var east := homes.house("cottage_e")
	var bid := int(east.get("bid", 0))
	var forge: Vector3 = v.world.smithy_pos
	await LJ.walk_to(self, v, forge, 4.5)
	var shifts := 0
	while homes.purse_of(slot) < 200 + 60 and shifts < 14:
		await _use(v)
		shifts += 1
	var xd := _xp(v)
	await _go_door(v, east)
	await _use(v)
	await _card(v, "home_buy")
	await _use(v)
	await _card(v, "home_furnish")
	await _card(v, "home_let")
	await _frames(6)
	var xe := _xp(v)
	var rent0 := homes.rent_of(slot, bid)
	var furnish0 := ValleyHomes.furnish_price_for(LoreSk.book(v.session), slot)
	_gate("LORE4", homes.owner_of(bid) == slot and homes.sets_of(slot, bid) == 1 and String(homes.home_state(slot, bid).get("lodger", "")) != ""
		and float(xe["stewardship"]) > float(xd["stewardship"]), "a house bought, furnished and let raises stewardship",
		"shifts %d owner %d sets %d rent %d xp %.1f -> %.1f" % [shifts, homes.owner_of(bid), homes.sets_of(slot, bid), rent0,
			float(xd["stewardship"]), float(xe["stewardship"])])

	# ---- LORE5: (seeded to 25) a rest opens the card.
	b.seed_slot(slot, {"levels": {"medicine": 25, "stewardship": 25, "elements": 25, "mysteries": 25}})
	var waiting: Array[String] = []
	for p: Dictionary in b.pending(slot):
		if String(p["skill"]) in LORE:
			waiting.append(String(p["skill"]))
	var rest0 := int(v.session.surfaces.player_state(slot).get("rest_count", 0))
	await _card(v, "home_rest")
	var t_end := Time.get_ticks_msec() + 20000
	while not sbl.card_open() and Time.get_ticks_msec() < t_end:
		await process_frame
	var rest1 := int(v.session.surfaces.player_state(slot).get("rest_count", 0))
	_gate("LORE5", waiting.size() == 4 and rest1 > rest0 and sbl.card_open(), "(levels seeded to 25) sleeping at home opens the choice card",
		"waiting %s rest %d -> %d card %s" % [str(waiting), rest0, rest1, str(sbl.last_card)])

	# ---- LORE6: the choices.
	for pid: String in ["medicine_1a", "stewardship_1a", "elements_1a", "mysteries_1b"]:
		sbl.choose_on_card("perk:" + pid)
		await _frames(2)
	_gate("LORE6", b.chosen(slot, "medicine", 1) == "medicine_1a" and b.chosen(slot, "stewardship", 1) == "stewardship_1a"
		and b.chosen(slot, "elements", 1) == "elements_1a" and b.chosen(slot, "mysteries", 1) == "mysteries_1b",
		"the card's choices are kept", str(b.chosen_perks(slot)))
	sbl.choose_on_card("later")
	await _frames(4)
	LJ.press_card(v, "home_leave")
	await _frames(4)

	# ---- LORE7: medicine at the bench.
	await _go_bench(v)
	var brew2 := await _craft(v, "make")
	await _craft(v, "leave")
	var led := ValleyEconomyBinding.of(v).ledger()
	var it1 := led.get_item(slot, int(brew1.get("item_id", 0)))
	var it2 := led.get_item(slot, int(brew2.get("item_id", 0)))
	var p1 := float(it1.craft_profile.get("potency", 0.0)) if it1 != null else 0.0
	var p2 := float(it2.craft_profile.get("potency", 0.0)) if it2 != null else 0.0
	_gate("LORE7", bool(brew2.get("ok", false)) and p1 > 0.0 and absf(p2 - p1 * 1.15) <= 0.0011 and float(brew2.get("quality01", 0.0)) > float(brew1.get("quality01", 0.0))
		and int(brew2.get("fair_cp", 0)) >= int(brew1.get("fair_cp", 0)),
		"the same draught comes out 15% stronger with Steady Hand at the Still (quality and worth up); before the perk it did not",
		"potency %.3f -> %.3f q %.3f -> %.3f fair %d -> %d" % [p1, p2, float(brew1.get("quality01", 0)), float(brew2.get("quality01", 0)),
			int(brew1.get("fair_cp", 0)), int(brew2.get("fair_cp", 0))])

	# ---- LORE8: the rent.
	var rent1 := homes.rent_of(slot, bid)
	var furnish1 := ValleyHomes.furnish_price_for(LoreSk.book(v.session), slot)
	_gate("LORE8", rent1 == rent0 + 4 and furnish1 == furnish0, "the lodger pays 4 more a week (Good Landlord); planted fault: the furnishing price is unchanged",
		"rent %d -> %d furnish %d -> %d" % [rent0, rent1, furnish0, furnish1])

	# ---- LORE9 / LORE10: the staff again.
	await LJ.walk_to(self, v, post + Vector3(4.0, 0.0, 4.0), 0.0)
	await LJ.press(self, v, staff)
	await _frames(20)
	await LJ.press(self, v, &"spell_slot_1")
	await _frames(4)
	var flame1 := await _cast_cost(v)
	await LJ.press(self, v, &"spell_slot_2")
	await _frames(4)
	var tide1 := await _cast_cost(v)
	var regen1 := await _regen_rate(v, 4)
	_gate("LORE9", float(flame0["cost"]) > 0.0 and float(tide0["cost"]) > 0.0 and is_equal_approx(float(flame1["cost"]), float(flame0["cost"]) * 0.8) and is_equal_approx(float(tide1["cost"]), float(tide0["cost"])),
		"Flame costs a fifth less Will (Economy of Flame); planted fault: Tide's cost is unchanged",
		"flame %.2f -> %.2f tide %.2f -> %.2f" % [float(flame0["cost"]), float(flame1["cost"]), float(tide0["cost"]), float(tide1["cost"])])
	_gate("LORE10", regen0 > 0.0 and regen1 > 0.0 and absf(regen1 / regen0 - 1.3) < 0.03, "Will comes back 1.3 x as fast (Deep Well)",
		"%.3f -> %.3f /s" % [regen0, regen1])

	# ---- LORE11: save and load.
	await LJ.press(self, v, &"quick_save")
	await _frames(3)
	await LJ.press(self, v, &"quick_load")
	await _frames(40)
	var b2 := _book(v)
	homes = ValleyHomes.of(v.session)
	await LJ.press(self, v, staff)
	await _frames(20)
	await LJ.press(self, v, &"spell_slot_1")
	await _frames(4)
	_casts.clear()
	var sp2 := v._valley_spells()
	if not sp2.cast_submitted.is_connected(_on_cast):
		sp2.cast_submitted.connect(_on_cast)
	var flame2 := await _cast_cost(v)
	_gate("LORE11", b2 != null and b2.chosen_perks(slot).has("medicine_1a") and b2.chosen_perks(slot).has("stewardship_1a")
		and b2.chosen_perks(slot).has("elements_1a") and b2.chosen_perks(slot).has("mysteries_1b") and homes.rent_of(slot, bid) == rent1
		and float(flame2["cost"]) > 0.0 and is_equal_approx(float(flame2["cost"]), float(flame1["cost"])), "quick save and load keep the choices and what they do",
		"perks %s rent %d flame %.2f" % [str(b2.chosen_perks(slot) if b2 != null else []), homes.rent_of(slot, bid), float(flame2["cost"])])
	await _end(j)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	await _frames(30)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - _orphans0
	if orphans > 0:
		Node.print_orphan_nodes()
	_gate("LORE12", orphans <= 0, "no orphan nodes at the end", "delta=%d" % orphans)
	print("SK LORE: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
