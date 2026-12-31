extends SceneTree
## Cloud SK, part lore: medicine, stewardship, elements and mysteries lived in the walked valley, from New Journey, by
## player commands only (New Journey by its buttons; walk, face and look; every key through Input.parse_input_event:
## interact, the quick bar's cells for the staff and the spells as the bar holds them, the cast key, quick save / quick
## load; card buttons by their pressed). To save time the four skills are seeded to level 25 with book.seed_slot (one
## call, said in LORE5) after each has been seen to rise by doing; the choice itself is made on the card a rest opens.
##   LORE0  New Journey by its buttons, "The Open World", the creator's "hybrid" discipline (a sword and a staff)
##          boots the valley; the four lore skills are in the book
##   LORE1  medicine: herbs bought at the wise-woman's bench and a draught brewed there (its card's buttons) raise
##          medicine's XP
##   LORE2  elements: the staff and Flame by their quick-bar keys, the cast key casts and elements' XP rises;
##          the Will the cast cost is the spell's own (no perk)
##   LORE3  mysteries: Tide (not on a hybrid's bar: readied by the spell key) cast the same way raises mysteries'
##          XP; its Will cost; Will's comeback rate
##          after a run of casts (no perk)
##   LORE4  stewardship: the day's forge shift; then (the one top-up: one shift a day cannot earn a house on the first
##          day, so the purse is raised once to the price, a set and a margin) Eastgate Cottage bought at its door, a
##          furnishing set and a lodger
##          (the home card's buttons) raise stewardship's XP; the lodger's rent (no perk)
##   LORE5  (levels seeded to 25 to save time) sleeping at home (the card's rest) opens the choice card, which offers a
##          waiting lore tier
##   LORE6  the card's buttons pick Steady Hand at the Still (medicine_1a), Good Landlord (stewardship_1a), Economy of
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

## Title -> New Journey by the buttons (audit 1 rule 1): New Journey, seed 11, "The Open World", the wizard's Next
## until the creator opens ("Who You Are"), its Next to the discipline page, the "hybrid" discipline's card (a sword
## and a staff: the default blade start carries no staff), Next to the end, which begins the journey.
func _begin(tag: String) -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("life_tmp_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher: RealmLauncher = FD.make_launcher(self, tmp, tag)
	await _frames(4)
	var menu := launcher.menu_node
	var fail := func(why: String) -> Dictionary: return {"ok": false, "launcher": launcher, "error": why}
	var ng := menu.find_child("NewGameButton", true, false) as Button
	if ng == null:
		return fail.call("no New Journey button")
	ng.pressed.emit()
	await _frames(3)
	var spin := menu.find_child("SeedSpin", true, false)
	if spin is SpinBox:
		(spin as SpinBox).value = 11
	await _frames(2)
	var eb := menu.find_child("Experience_sandbox", true, false) as Button
	if eb == null:
		return fail.call("no experience button")
	eb.pressed.emit()
	await _frames(2)
	var cv: CharacterCreator = null
	for _i in 6:
		cv = menu.find_child("CharacterCreatorView", true, false) as CharacterCreator
		if cv != null and cv.visible:
			break
		var nx := menu.find_child("WizardNextButton", true, false) as Button
		if nx == null:
			return fail.call("no wizard Next")
		nx.pressed.emit()
		await _frames(6)
	if cv == null or not cv.visible:
		return fail.call("the creator did not open")
	var cnext := cv.find_child("CreatorNextButton", true, false) as Button
	for _i in 12:
		if cv.page == "discipline":
			break
		cnext.pressed.emit()
		await _frames(3)
	var card := cv.find_child("Discipline_hybrid", true, false)
	var pick := card.find_child("Choose", true, false) as Button if card != null else null
	if pick == null:
		return fail.call("no hybrid card on page %s" % cv.page)
	pick.pressed.emit()
	await _frames(3)
	for _i in 4:
		if launcher.active_world != null:
			break
		cnext = cv.find_child("CreatorNextButton", true, false) as Button
		cnext.pressed.emit()
		await _frames(6)
	for _i in 30:
		await physics_frame
	var v := launcher.active_world as LivingValley
	if v == null or v.session == null:
		return {"ok": false, "launcher": launcher, "v": v, "error": "no valley (page %s)" % cv.page}
	return {"ok": true, "launcher": launcher, "v": v, "tmp": tmp}


## A key, as the player presses it (Input.parse_input_event: the viewport routes it to every handler).
func _press(action: StringName, hold_frames := 2) -> void:
	Input.parse_input_event(LJ.action_event(action, true))
	await _frames(hold_frames)
	Input.parse_input_event(LJ.action_event(action, false))
	await _frames(2)


## The quick bar as the HUD shows it: the cell holding the staff, and the cell of each readied spell by name.
func _bar(v: LivingValley) -> Dictionary:
	var out := {"staff": 0, "spells": {}}
	var g: PlayerGear = v.valley_gear.gear if v.valley_gear != null else null
	if g == null:
		return out
	for c in range(1, 8):
		var e := g.quick(c)
		if String(e.get("kind", "")) == "spell":
			(out["spells"] as Dictionary)[String(e["name"])] = c
		else:
			var it := g.item(int(e.get("item_id", 0)))
			if it != null and GearCatalog.is_focus(it):
				out["staff"] = c
	return out


## The staff to hand by its quick key (not pressed when it is already in hand: pressed again it is put away).
func _staff_in_hand(v: LivingValley) -> StringName:
	var c := int(_bar(v)["staff"])
	if c == 0:
		return &""
	if v._active_archetype() != "spell_staff":
		await _press(QuickBar.action_of(c))
		await _frames(10)
	return QuickBar.action_of(c) if v._active_archetype() == "spell_staff" else &""


## Readies a spell ("Flame", "Tide", "Storm") by its quick key when the bar holds it (a hybrid starts with Flame on
## cell 5), else by the spell key (spell_radial: the next spell the staff answers to), as a player without it on the bar.
func _ready_spell(v: LivingValley, spell_name: String) -> bool:
	var c := int((_bar(v)["spells"] as Dictionary).get(spell_name, 0))
	if c != 0:
		await _press(QuickBar.action_of(c))
		await _frames(4)
	for _i in 4:
		if String(v._valley_spells().spell_of(v.local_slot).name) == spell_name:
			return true
		await _press(&"spell_radial")
		await _frames(4)
	return String(v._valley_spells().spell_of(v.local_slot).name) == spell_name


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
	await _press(&"interact")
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
	await _press(&"cast_bolt")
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


## The use key; somebody who has walked up to him with a favour to ask (TownKin) has it first: he says no, and waits until they are gone.
func _use(v: LivingValley) -> void:
	for _i in 12:
		await _press(&"interact")
		await _frames(4)
		var ids := LJ.card_ids(v)
		if not (ids.has("pay") and ids.has("leave")):
			return
		print("INFO a caller has the key: %s, %s" % [LJ.prompt(v), ids])
		if ids.has("refuse"):
			await _card(v, "refuse")
		await _card(v, "leave")
		await _frames(300)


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
	var staff := await _staff_in_hand(v)
	var rf := await _ready_spell(v, "Flame")
	var xa := _xp(v)
	var flame0 := await _cast_cost(v)
	var xb := _xp(v)
	var fres: Dictionary = flame0["res"]
	_gate("LORE2", staff != &"" and rf and bool(fres.get("ok", false)) and String(fres.get("school", "")) == "heat" and float(xb["elements"]) > float(xa["elements"])
		and float(flame0["cost"]) > 0.0, "the cast key with the staff and Flame casts; elements rises",
		"staff %s cast %s cost %.2f xp %.2f -> %.2f" % [staff, str(fres), float(flame0["cost"]), float(xa["elements"]), float(xb["elements"])])
	var rt := await _ready_spell(v, "Tide")
	var tide0 := await _cast_cost(v)
	var xc := _xp(v)
	var regen0 := await _regen_rate(v, 4)
	var tres: Dictionary = tide0["res"]
	_gate("LORE3", rt and bool(tres.get("ok", false)) and String(tres.get("school", "")) == "water" and float(xc["mysteries"]) > float(xb["mysteries"])
		and float(tide0["cost"]) > 0.0 and regen0 > 0.0, "Tide cast the same way raises mysteries; its cost and Will's comeback without a perk",
		"cast %s cost %.2f xp %.2f -> %.2f regen %.3f/s" % [str(tres.get("spell", "")), float(tide0["cost"]), float(xb["mysteries"]), float(xc["mysteries"]), regen0])

	# ---- LORE4: a house in town.
	await _press(staff)                       # the staff put away (empty hands at the forge and the door)
	await _frames(10)
	var homes := ValleyHomes.of(v.session)
	var east := homes.house("cottage_e")
	var bid := int(east.get("bid", 0))
	var forge: Vector3 = v.world.smithy_pos
	await LJ.walk_to(self, v, forge, 4.5)
	var p_shift := homes.purse_of(slot)
	await _use(v)                             # the day's one forge shift (audit 1 item 4: a shift takes its hours)
	LJ.take_shift(v)                          # the smith asks first
	await _frames(4)
	var shifts := 1 if homes.purse_of(slot) > p_shift else 0
	# The purse is topped up once to the house's price, a furnishing set and a margin (said in the header): one shift a
	# day cannot earn 200 on the first day, and a week of shifts and nights is out of this test's time.
	var topped := maxi(0, 200 + 30 + 30 - homes.purse_of(slot))
	if topped > 0:
		v.session.surfaces.credit_coin(slot, topped)
		v.session.purse.reconcile(slot)
	var xd := _xp(v)
	await _go_door(v, east)
	await _use(v)
	await _card(v, "home_buy")
	await LJ.at_home(self, v, east, "deed")
	await _card(v, "home_furnish")
	await _card(v, "home_let")
	await _frames(6)
	var xe := _xp(v)
	var rent0 := homes.rent_of(slot, bid)
	var furnish0 := ValleyHomes.furnish_price_for(LoreSk.book(v.session), slot)
	_gate("LORE4", homes.owner_of(bid) == slot and homes.sets_of(slot, bid) == 1 and String(homes.home_state(slot, bid).get("lodger", "")) != ""
		and float(xe["stewardship"]) > float(xd["stewardship"]), "a house bought, furnished and let raises stewardship",
		"shifts %d (purse topped up by %d) owner %d sets %d rent %d xp %.1f -> %.1f" % [shifts, topped, homes.owner_of(bid), homes.sets_of(slot, bid), rent0,
			float(xd["stewardship"]), float(xe["stewardship"])])

	# ---- LORE5: (seeded to 25) a rest opens the card.
	b.seed_slot(slot, {"levels": {"medicine": 25, "stewardship": 25, "elements": 25, "mysteries": 25}})
	var waiting: Array[String] = []
	for p: Dictionary in b.pending(slot):
		if String(p["skill"]) in LORE:
			waiting.append(String(p["skill"]))
	var rest0 := int(v.session.surfaces.player_state(slot).get("rest_count", 0))
	await _card(v, "home_leave")
	await LJ.at_home(self, v, east, "bed")
	if LJ.card_ids(v).has("home_leave"):
		await _card(v, "home_leave")          # the home card closed: the choice waits for a quiet moment
	var perk_ids := func() -> Array:
		return Array(LJ.card_ids(v)).filter(func(id: String) -> bool: return id.begins_with("perk:"))
	var t_end := Time.get_ticks_msec() + 60000
	var fr := 0
	while (perk_ids.call() as Array).is_empty() and Time.get_ticks_msec() < t_end and fr < 900:
		await process_frame
		fr += 1
	var rest1 := int(v.session.surfaces.player_state(slot).get("rest_count", 0))
	var shown: Array = perk_ids.call()
	_gate("LORE5", waiting.size() == 4 and rest1 > rest0 and not shown.is_empty(), "(levels seeded to 25) sleeping at home opens the choice card",
		"waiting %s rest %d -> %d after %d frames, card %s" % [str(waiting), rest0, rest1, fr, str(LJ.card_ids(v))])

	# ---- LORE6: the choices, by the card's buttons (a tier of another skill shown first gets its side a).
	var want: Array[String] = ["perk:medicine_1a", "perk:stewardship_1a", "perk:elements_1a", "perk:mysteries_1b"]
	var clicked: Array[String] = []
	for _n in 24:
		var ids: Array = perk_ids.call()
		if ids.is_empty():
			break
		var pick := ""
		for id: Variant in ids:
			if want.has(String(id)):
				pick = String(id)
		if pick == "":
			pick = String(ids[0])
		if not LJ.press_card(v, pick):
			break
		clicked.append(pick)
		await _frames(4)
	if LJ.card_ids(v).has("later"):
		await _card(v, "later")
	_gate("LORE6", b.chosen(slot, "medicine", 1) == "medicine_1a" and b.chosen(slot, "stewardship", 1) == "stewardship_1a"
		and b.chosen(slot, "elements", 1) == "elements_1a" and b.chosen(slot, "mysteries", 1) == "mysteries_1b",
		"the card's buttons choose; the choices are kept", "clicked %s chosen %s" % [str(clicked), str(b.chosen_perks(slot))])
	await _frames(4)

	# ---- LORE7: medicine at the bench.
	await LJ.out_of_house(self, v, east)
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
	await _staff_in_hand(v)
	await _ready_spell(v, "Flame")
	var flame1 := await _cast_cost(v)
	await _ready_spell(v, "Tide")
	var tide1 := await _cast_cost(v)
	var regen1 := await _regen_rate(v, 4)
	_gate("LORE9", float(flame0["cost"]) > 0.0 and float(tide0["cost"]) > 0.0 and is_equal_approx(float(flame1["cost"]), float(flame0["cost"]) * 0.8) and is_equal_approx(float(tide1["cost"]), float(tide0["cost"])),
		"Flame costs a fifth less Will (Economy of Flame); planted fault: Tide's cost is unchanged",
		"flame %.2f -> %.2f tide %.2f -> %.2f" % [float(flame0["cost"]), float(flame1["cost"]), float(tide0["cost"]), float(tide1["cost"])])
	_gate("LORE10", regen0 > 0.0 and regen1 > 0.0 and absf(regen1 / regen0 - 1.3) < 0.03, "Will comes back 1.3 x as fast (Deep Well)",
		"%.3f -> %.3f /s" % [regen0, regen1])

	# ---- LORE11: save and load.
	await _press(&"quick_save")
	await _frames(3)
	await _press(&"quick_load")
	await _frames(40)
	var b2 := _book(v)
	homes = ValleyHomes.of(v.session)
	await _staff_in_hand(v)
	await _ready_spell(v, "Flame")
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
