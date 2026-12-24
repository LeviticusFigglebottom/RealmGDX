extends "res://scenes/valley/n/tests/test_n_week_e2e.gd"
## Lane N (docs/cloud/n/reach/caravan_share.md): a share in a cart, lived through. New Journey (seed 1, and seed 11, whose
## town has a Chronicle caravan); E at the loader's stand, the card's buttons, the walk beside the cart, the sword, nights at the Flagon.
## Code places the hero, puts the goods in his pack, and says whether men wait for the cart (N: `_men`), so both are met.
##   SH01 STAND     E at the stand opens the card: the town, the day, the road, by the loader; shut words by night
##   SH02 LOAD      goods go from the pack onto the cart and come off again; with coin they are bought at the market first
##   SH03 WALK      on the morning it leaves he may walk with it, not before; the highroad's own cart sets out from the
##                  town's end and rolls
##   SH04 MEN       two men step out, the cart stands, and rolls on when they are beaten; no charge for it
##   SH05 GUARDED   the stretch walked, the load is whole, and the cart is gone from the yard
##   SH06 SAVE      F5 and F9 with the load on the road bring it back
##   SH07 HOME      it is sold at that town's board, that town's stalls are the fuller for it, and the coin waits at the
##                  stand: the purse grows by just the sum less the carriage, the unsold comes back
##   SH08 TOLD      Tessa Merrow says how it went, in the street, once, and it stands in the journal
##   SH09 ALONE     the same men, nobody beside the cart: a third is gone, and the story says so
##   SH10 LOST      he walks with it, the men come, he runs: they take their third
##   SH11 CARAVAN   the Chronicle's caravan takes a load on the day it loads, and brings the coin when it comes home
##   WK06 ERRORS    0 script errors
## Planted (N_SHARE_PLANT=blind): men who wait take nothing from an unguarded cart: SH09 must go red.
## N_SHARE=tessa|caravan runs one of the two journeys.
## Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_share_e2e.gd

var sh: ValleyShare = null


func _choice(id: String) -> Dictionary:
	for c: Dictionary in land.card_choices:
		if String(c["id"]) == id:
			return c
	return {}


func _first(prefix: String) -> String:
	for c: Dictionary in land.card_choices:
		if String(c["id"]).begins_with(prefix) and bool(c.get("enabled", true)):
			return String(c["id"])
	return ""


func _key(kc: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(3)


## Code: men wait for the next cart, or none do.
func _men(wait: bool) -> void:
	var r: Dictionary = ValleyShare.cfg("road")
	r["max"] = 1.0 if wait else 0.0
	r["cart_mult"] = 100.0


func _stone(g: StringName, k: int) -> void:
	land._give(v.local_slot, g, k - land._goods(v.local_slot, g))


func _until_morning_of(leaves: int) -> void:
	for _i in 8:
		if sh.now() >= leaves - 330:
			return
		if leaves / 1440 > sh.now() / 1440:
			v.session.surfaces.credit_coin(v.local_slot, 40)      # code: the night's money
			await sleep()
		else:
			ValleyRest.of(v).wait(60)
		await _frames(4)


func _load() -> Dictionary:
	return sh.load_on(v.local_slot, "valley")


## Walks beside the cart (placed a step beside it, each few frames) until the ride ends or men stand on the road.
func _beside(most_s: float) -> void:
	var tr := sh._traffic()
	for i in int(most_s * 10.0):
		if sh.ride.is_empty() or String(sh.ride["men"]) == "out":
			return
		var at := tr.group_pos(int(sh.ride["tid"]))
		var back: Vector3 = tr.point_ahead(int(sh.ride["tid"]), -4.0)["pos"]
		var side := (at - back).cross(Vector3.UP).normalized() * 3.2
		LJ.stand(v, back + side, at)
		for _k in 6:
			await physics_frame


## The sword, by the mouse, until no man of the ride stands. His health is kept up by code: how a fight is won is
## test_n_fights_e2e's business.
func _fight(most_s: float) -> void:
	var hz := Engine.physics_ticks_per_second
	for i in int(most_s) * hz:
		if sh.ride.is_empty() or String(sh.ride["men"]) != "out":
			break
		v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
		v.player_actor.vitals.stamina = 100.0
		var best: Dictionary = {}
		var me := v.player_actor.global_position
		for id: Variant in (sh.ride["ids"] as Array):
			var f: Dictionary = v.combat_encounters._targets_by_id.get(String(id), {})
			if not f.is_empty() and bool(f["alive"]) and (best.is_empty() or me.distance_to(f["pos"]) < me.distance_to(best["pos"])):
				best = f
		if not best.is_empty():
			var to: Vector3 = best["pos"]
			v.player_ctrl.cam_yaw = atan2(-(to.x - me.x), -(to.z - me.z))
			LJ.face(v, to)
			if Vector2(to.x - me.x, to.z - me.z).length() > 1.9:
				Input.action_press(&"move_forward")
			else:
				Input.action_release(&"move_forward")
				if i % 6 == 0:
					for down: bool in [true, false]:
						var ev := InputEventMouseButton.new()
						ev.button_index = MOUSE_BUTTON_LEFT
						ev.pressed = down
						ev.position = Vector2(640, 360)
						Input.parse_input_event(ev)
						await physics_frame
		await physics_frame
	Input.action_release(&"move_forward")


func _run() -> void:
	print("test_n_share_e2e: a share in a cart")
	var only := OS.get_environment("N_SHARE")
	if only != "caravan":
		await _tessa()
	if only != "tessa":
		var j: Dictionary = await _journey("n_share_car", 11)
		if v != null:
			await _caravan(v.local_slot)
			await LJ.finish(self, j)
	_ok("WK06", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_share_e2e: %d passed, %d failed" % [_passed, _failed])
	quit(_failed)


func _journey(tag: String, seed_val: int) -> Dictionary:
	var j: Dictionary = await LJ.begin(self, tag, "old_empire", seed_val)
	v = j.get("v")
	if v == null or not bool(j.get("ok", false)):
		v = null
		_ok("BOOT", "New Journey reaches the valley", false, String(j.get("error", "")))
		return j
	v.enable_autosave = false
	await _frames(60)
	land = ValleyLand.of(v)
	n = ValleyNeeds.of(v)
	sh = ValleyShare.of(v)
	return j


func _tessa() -> void:
	var j := await _journey("n_share", 1)
	if v == null:
		return
	var sl := v.local_slot
	var sf := v.session.surfaces
	if ValleyRest.of(v) != null and hour() >= 19.0:
		await sleep()
	_men(true)

	# The stand.
	var opened := await open("carter")
	var spec := land.card_spec(sl, "carter")
	var o := sh.valley_offer(sl)
	var town := v.session.settlement_name(int(o.get("to", 0)))
	var fact := {}
	for f: Dictionary in spec["facts"]:
		fact[String(f["k"])] = String(f["v"])
	_ok("SH01", "the stand opens by E, by the east highroad, and names the town, the day and the road", opened and String(fact.get("Bound for", "")) == town and town != "" and fact.has("Leaves") and fact.has("Back")
		and String(fact.get("The road", "")) == ValleyShare.word("road_bad"), "%s at %s | %s" % [str(fact), str(land.place_pos("carter")), String(spec["body"])])

	# Loading and unloading.
	_stone(&"cloth", 6)
	await leave()
	await open("carter")
	var put := await pick("share:valley:put:cloth")
	var on := int((_load().get("goods", {}) as Dictionary).get("cloth", 0))
	var left := land._goods(sl, &"cloth")
	var early := _choice("share:valley:ride")
	var back := await pick("share:valley:back")
	_ok("SH02", "six bales go up and come down again", bool(put.get("ok", false)) and on == 6 and left == 0 and bool(back.get("ok", false)) and land._goods(sl, &"cloth") == 6 and _load().is_empty(),
		"%s | %s" % [String(put.get("line", "")), String(back.get("line", ""))])
	await pick("share:valley:put:cloth")
	sf.credit_coin(sl, 300)            # code
	await leave()
	await open("carter")
	var coin := _first("share:valley:coin:")
	var c0 := purse()
	var glut0 := land.glut_bp(StringName(coin.get_slice(":", 3)))
	if coin != "":
		var bought := await pick(coin)
		var g := coin.get_slice(":", 3)
		_ok("SH02", "coin buys at the market here and goes up beside it", bool(bought.get("ok", false)) and purse() == c0 - int(bought["cost"]) and int(bought["cost"]) > 0 and land.glut_bp(StringName(g)) < glut0,
			"%s | purse %d -> %d, %s glut %d -> %d" % [String(bought.get("line", "")), c0, purse(), g, glut0, land.glut_bp(StringName(g))])
	else:
		_ok("SH02", "nothing here would pay its way there, and the card offers nothing", sh.best_buy(sl, int(o["to"]), 4).is_empty(), "no margin today")
	await leave()

	# The morning it leaves.
	var leaves := int(_load()["leaves"])
	await _until_morning_of(leaves)
	await open("carter")
	var load0 := ValleyShare.count(_load()["goods"])
	var ride := await pick("share:valley:ride")
	var tr := sh._traffic()
	var tid := int(sh.ride.get("tid", 0))
	var s0 := tr.group_pos(tid)
	_ok("SH03", "he may walk with it on its morning, not before; the highroad's cart sets out from the town's end", not bool(early.get("enabled", true)) and bool(ride.get("ok", false)) and not land.card_open()
		and s0.distance_to(land.place_pos("carter")) < 20.0, "early '%s'; cart at %s, stand %s" % [String(early.get("hint", "")), str(s0), str(land.place_pos("carter"))])
	await _beside(90.0)
	var out_at := tr.group_pos(tid)
	var ids: Array = sh.ride.get("ids", [])
	for _i in 40:
		await physics_frame
	var stood := tr.group_pos(tid).distance_to(out_at)
	_ok("SH04", "forty metres on two men step out and the cart stands", ids.size() == 2 and out_at.distance_to(s0) > 30.0 and stood < 1.2, "%d men, rolled %.0f m, then %.2f" % [ids.size(), out_at.distance_to(s0), stood])
	await _fight(120.0)
	var law := ValleyLaw.of(v.session)
	law.charge_known(sl)
	_ok("SH04", "beaten off, the cart rolls on, and nobody charges him", String(sh.ride.get("men", "")) == "done" and not tr.held.has(tid) and law.open_charges(sl).is_empty(), str(law.open_charges(sl)))
	var fee0 := purse()
	await _beside(120.0)
	_ok("SH05", "the stretch walked: the load is whole and on its way", sh.ride.is_empty() and int(_load().get("guarded", 0)) == 1 and String(_load()["stage"]) == "out" and ValleyShare.count(_load()["goods"]) == load0
		and purse() == fee0 + ValleyCaravanParties.ESCORT_FEE_CP, "%s, fee %d" % [str(_load()), purse() - fee0])

	# Saved on the road.
	var was := JSON.stringify(ValleyShareSave.make_slot(sh.slots[sl]))
	await _key(KEY_F5)
	await _frames(20)
	(sh.rec_of(sl)["loads"] as Array).clear()
	await _key(KEY_F9)
	await _frames(60)
	land = ValleyLand.of(v)
	n = ValleyNeeds.of(v)
	sh = ValleyShare.of(v)
	_ok("SH06", "F5 and F9 bring the load back as it was", JSON.stringify(ValleyShareSave.make_slot(sh.rec_of(sl))) == was, was.left(300))
	_men(true)

	# Home again.
	await _home("valley")
	var l := _load().duplicate(true)
	var sold := ValleyShare.count(l["sold"])
	var tglut := 0
	for g3: Variant in (l["sold"] as Dictionary):
		tglut = maxi(tglut, land.glut_bp_of_town(int(l["to"]), StringName(String(g3))))
	await _day()
	await open("carter")
	var body := String(land.card_spec(sl, "carter")["body"])
	var p0 := purse()
	var had := land._goods(sl, &"cloth")
	var got := await pick("share:valley:collect")
	await leave()
	_ok("SH07", "sold in %s, that town's stalls the fuller, the coin counted out" % town, sold > 0 and sold + ValleyShare.count(l["goods"]) == load0 and int(l["paid"]) == int(l["sum"]) - ValleyShare.carriage(int(l["sum"]))
		and purse() == p0 + int(l["paid"]) and land._goods(sl, &"cloth") == had + int((l["goods"] as Dictionary).get("cloth", 0)) and tglut > 0 and _load().is_empty() and bool(got.get("ok", false)),
		"%s | sold %s for %d, paid %d, glut there %d" % [body, str(l["sold"]), int(l["sum"]), int(l["paid"]), tglut])

	# Told in the street.
	var teller := String(ValleyShare.doc()["teller"])
	sh.last_told = ""
	for t in 60:
		for ag: ValleyResidents.Agent in land._residents().agents:
			if ag.key == teller and (ag.phase == ValleyResidents.PH_AT or ag.phase == ValleyResidents.PH_WALK):
				LJ.stand(v, ag.pos + Vector3(1.5, 0.0, 0.0), ag.pos)
		await _frames(30)
		if sh.last_told != "":
			break
		if t % 10 == 9:
			ValleyRest.of(v).wait(60)
	var told := sh.last_told
	await _frames(60)
	var journal: Array = sf.player_state(sl)["journal"]
	_ok("SH08", "Tessa Merrow says how it went, once, and the journal has it", told.begins_with("Tessa Merrow: ") and told.ends_with(ValleyShare.word("tell_guarded")), told)
	_ok("SH08", "it stands in the journal", journal.any(func(e: Dictionary) -> bool: return String(e["body"]) == told) and (sh.rec_of(sl)["tell"] as Dictionary).is_empty())

	# The same men, and nobody beside it.
	await _day()
	_stone(&"stone", 9)
	await open("carter")
	await pick("share:valley:put:stone")
	await leave()
	if OS.get_environment("N_SHARE_PLANT") == "blind":
		ValleyShare.cfg("road")["take_bp"] = 0
	await _home("valley")
	var l2 := _load().duplicate(true)
	var said := sh.story(_load())
	_ok("SH09", "nobody beside it: a third is gone, it is late, and the story says so", int((l2["taken"] as Dictionary).get("stone", 0)) == 4 and ValleyShare.count(l2["sold"]) + ValleyShare.count(l2["goods"]) == 5
		and said.contains(ValleyShare.word("story_taken", {"what": ValleyShare.goods_words(l2["taken"])})), said)
	await _day()
	await open("carter")
	await pick("share:valley:collect")

	# He walks, they come, he runs.
	_stone(&"stone", 9)
	await leave()
	await open("carter")
	await pick("share:valley:put:stone")
	await leave()
	await _until_morning_of(int(_load()["leaves"]))
	await open("carter")
	await pick("share:valley:ride")
	await _beside(90.0)
	var were := String(sh.ride.get("men", ""))
	LJ.stand(v, land.place_pos("buyer") + Vector3(2.0, 0.0, 0.0))
	await _frames(40)
	_ok("SH10", "he runs and they have their third; nobody is left on the road", were == "out" and sh.ride.is_empty() and int((_load()["taken"] as Dictionary).get("stone", 0)) == 4 and String(_load()["stage"]) != "loading"
		and sh._traffic().held.is_empty() and v.combat_encounters._targets_by_id.keys().filter(func(k: Variant) -> bool: return String(k).begins_with("road_toll")).is_empty(), str(_load()))
	await LJ.finish(self, j)


## Daytime, at the stand's hours.
func _day() -> void:
	if hour() < 6.5 or hour() >= 19.0:
		v.session.surfaces.credit_coin(v.local_slot, 40)
		await sleep()


func _home(cart: String) -> void:
	for _i in 16:
		if String(sh.load_on(v.local_slot, cart).get("stage", "")) in ["home", "lost"]:
			return
		v.session.surfaces.credit_coin(v.local_slot, 40)          # code: the night's money
		await sleep()
		await _frames(20)


func _caravan(sl: int) -> void:
	var o := {}
	for _i in 14:
		o = sh.caravan_offer(sl)
		if not o.is_empty():
			break
		v.session.surfaces.credit_coin(sl, 40)
		await sleep()
	if o.is_empty():
		var seen: Array = []
		for c: Dictionary in v.session.chronicle.call(&"view").call(&"get_active_caravans"):
			if int(c["home"]) == sh._home_sid():
				seen.append("%s to %s, %d-%d" % [c["status"], str(c["destination"]), int(c["depart"]), int(c["arrive"])])
		_ok("SH11", "the town's caravan loads within a fortnight", false, "now %d: %s" % [sh.now(), str(seen)])
		return
	_stone(&"cloth", 4)
	await open("carter")
	var put := await pick("share:caravan:put:cloth")
	await leave()
	var l := sh.load_on(sl, "caravan")
	var p := sh._party(int(l.get("party", 0)))
	var rode := int(l.get("party", 0)) != 0 and String(p.get("status", "")) == "trade" and int(p.get("destination", 0)) == int(l["to"])
	await _home("caravan")
	l = sh.load_on(sl, "caravan").duplicate(true)
	await _day()
	await open("carter")
	var p0 := purse()
	var got := await pick("share:caravan:collect")
	await leave()
	_ok("SH11", "the Chronicle's caravan to %s takes a load and brings the coin home when it comes" % v.session.settlement_name(int(o["to"])), bool(put.get("ok", false)) and rode and bool(got.get("ok", false))
		and purse() == p0 + int(l["paid"]) and (String(l["stage"]) == "lost" or int(l["paid"]) > 0), "%s | %s" % [str(l), String(got.get("line", ""))])
