extends "res://tests/life/test_fix_defeat.gd"
## Lane N: the pen by his own house (docs/cloud/n/reach/heirs.md, "The pen"; ledger A10), from New Journey. E, the cards' buttons, F5, F9 are his.
## HARNESS: he is set down at the places, the purse and the grain and timber in his pack are filled, the builders' days are worked by the homestead's
## own function, the days go by through the valley's clock, and the raid's day is set (that men look the pen over).
##   HP1 BUILT   no pen is offered before his house stands; then E by the house puts one up for its timber and time
##   HP2 DRIVEN  a hen and a goat bought at the farm are driven over; the farm's pen is empty, and no more than the most is sold him in all
##   HP3 WEEK    seven days, fed each day from his grain: they give what the farm's rules say, in whole baskets; unfed they give nothing
##   HP4 KEPT    F5 and F9: the pen, the animals, what is waiting; the same after the title and Continue; an older save opens without one
##   HP5 RAID    they are seen the day before; animals driven back to the farm are safe; one left in the pen is taken
## Planted, N_PEN_PLANT: barren (HP3 red), forgets (HP4 red), guarded (HP5 red)
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_home_pen_e2e.gd [-- seed=11]

const PLAN := "plot_cottage"

var land: ValleyLand = null
var slot := 0


func _shut() -> void:
	for _i in 6:
		if not v._is_any_modal_open():
			return
		await key(KEY_ESCAPE)
		await _frames(6)


## E at the land's place `id`: its card.
func _at(id: String) -> bool:
	await _shut()
	if not land.places.has(id):
		return false
	var at := land.place_pos(id)
	for t in 8:
		LJ.stand(v, at + Vector3(1.0, 0, 0).rotated(Vector3.UP, t * PI * 0.25), at)
		await _frames(10)
		await key(KEY_E)
		await _frames(10)
		if land.card_open() and land._card_place == id:
			return true
		await _shut()
	return false


func _click(id: String) -> String:
	if not LJ.press_card(v, id):
		return ""
	await _frames(10)
	return land.last_line


func _hour(h: int) -> void:
	await _shut()
	ValleyOrientation.pass_minutes(v, posmod(h * 60 - ValleyOrientation.visible_minute(v), 1440))
	await _frames(60)


func _morrow() -> void:
	await _shut()
	ValleyOrientation.pass_minutes(v, 1440 - posmod(ValleyOrientation.visible_minute(v), 1440) + 9 * 60)
	await _frames(60)


func _give(good: StringName, n: int) -> void:
	land._give(slot, good, n)


func _pen() -> Dictionary:
	return land.pen_of(slot, HomePen.PLACE)


func _load() -> void:
	await _shut()
	await key(KEY_F9)
	await _idle(1.0)
	for _i in 1800:
		await process_frame
		if not paused and not ValleyPassage.is_running(v) and not v.world.is_held(v.player_actor):
			break
	await _frames(90)
	land = ValleyLand.of(v)


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var seed_v := 11
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.trim_prefix("seed="))
	HomePen.planted = OS.get_environment("N_PEN_PLANT")
	var j: Dictionary = await ZJ.begin(self, "n_pen_%d" % OS.get_process_id(), "old_empire", seed_v, "market_craft", {})
	v = j.get("v")
	if _gate("HP0", bool(j.get("ok", false)), "a journey boots", String(j.get("error", ""))):
		land = ValleyLand.of(v)
		slot = v.local_slot
		await _frames(60)
		ValleyOrientation.of(v).choose("skip")
		LJ.dry_sky(v)
		await _frames(30)
		await _play(j["launcher"])
	HomePen.planted = ""
	await _end(j, base_orphans)


## A house of his own: plot and plan by the board's card, the builders' work by the homestead's own day.
func _house() -> bool:
	var hs := ValleyHomestead.of(v)
	var table: Vector3 = hs.sites[hs.site_of(slot)]["table"]
	await _shut()
	LJ.stand(v, table + Vector3(0, 0, 1.4), table)
	await _frames(20)
	await key(KEY_E)
	await _frames(10)
	LJ.press_card(v, "buy_plot")
	await _frames(10)
	LJ.press_card(v, "plan:" + PLAN)
	await _frames(10)
	for _d in 60:
		if hs.phase(slot) != "building":
			break
		var stg := hs.stage(slot)
		var need := hs.missing(slot)
		for g: String in need:
			hs._add_pile(slot, g, int(need[g]))
		hs.state[slot]["paid_stage"] = stg
		hs._work_day(slot)
	hs.finish_house(slot)
	await _shut()
	await _frames(60)
	return hs.phase(slot) == "home"


func _play(l: RealmLauncher) -> void:
	v.session.surfaces.credit_coin(slot, 2000)
	v.session.purse.reconcile(slot)
	await _hour(9)
	var before := land.places.has(HomePen.PLACE)
	var home := await _house()
	var offered := await _at(HomePen.PLACE)
	var prompt := land.words_for(slot, HomePen.PLACE)
	var bare := land.choice_index("pen:build")
	await _shut()
	_give(&"timber", 5)
	_give(&"grain", 30)
	var t0 := land.now_minutes()
	var wood := land._goods(slot, &"timber")
	await _at(HomePen.PLACE)
	var said := await _click("pen:build")
	var need := int(HomePen.cfg()["timber"])
	print("    pen before %s, home %s, offered %s, bare %d, timber %d -> %d, minutes %d" % [before, home, offered, bare, wood, land._goods(slot, &"timber"), land.now_minutes() - t0])
	_gate("HP1", not before and home and offered and bare < 0 and not _pen().is_empty() and land._goods(slot, &"timber") == wood - need and land.now_minutes() - t0 >= HomePen.minutes_of("pen:build"),
		"once his house stands a pen is put up by it, for its timber and time", "'%s'; '%s'; %.0f m from the house" % [prompt, said, flat(land.place_pos(HomePen.PLACE), ValleyHomestead.of(v).sites[ValleyHomestead.of(v).site_of(slot)]["pos"])])
	if _pen().is_empty():
		return
	await _hour(11)
	var at_farm := await _at("pen")
	await _click("buy:hen")
	await _click("buy:goat")
	said = await _click("pen:drive")
	var drove := _pen().duplicate()
	await _hour(13)
	await _at("pen")
	for _i in 6:
		await _click("buy:hen")
	var farm_hens := int(land.slot_state(slot)["hens"])
	var most := int(ValleyLand.cfg("pen")["max_hens"])
	await _click("pen:drive")
	print("    %s; the pen %s" % [said, str(_pen())])
	_gate("HP2", at_farm and int(drove.get("hens", 0)) == 1 and int(drove.get("goats", 0)) == 1 and farm_hens == most - 1 and int(_pen()["hens"]) == most and int(land.slot_state(slot)["hens"]) == 0,
		"bought at the farm, driven home; the most is counted over both pens", "%d more hens sold, %d of %d at home" % [farm_hens, int(_pen()["hens"]), most])
	var goods0 := land._goods(slot, &"meat_fish")
	var pc := ValleyLand.cfg("pen")
	var laid := 0
	var had := int(_pen()["eggs"]) + int(_pen()["milk"])
	for d in 7:
		_pen()["warn"] = 0                       # (HARNESS: no raid in this week)
		await _at(HomePen.PLACE)
		if land.choice_index("feed") >= 0:
			await _click("feed")
		await _morrow()
		await _at(HomePen.PLACE)
		if land.choice_index("collect") >= 0:
			await _click("collect")
		print("    day %d of the land's %d, minute %d: %s, goods %d, '%s'" % [land._day(), int(land.shared["day"]), ValleyOrientation.visible_minute(v), str(_pen()), land._goods(slot, &"meat_fish"), land.last_line])
		laid += int(_pen()["hens"]) * int(pc["egg_per_hen"]) + int(_pen()["goats"]) * int(pc["milk_per_goat"])
	var baskets := land._goods(slot, &"meat_fish") - goods0
	var over := int(_pen()["eggs"]) + int(_pen()["milk"])
	await _morrow()                              # fed yesterday: a last day of it
	await _morrow()
	var full := int(_pen()["eggs"]) + int(_pen()["milk"])
	await _morrow()
	var hungry := int(_pen()["eggs"]) + int(_pen()["milk"])
	_gate("HP3", baskets >= 7 and baskets * int(pc["per_measure"]) + over == laid + had and full == over and hungry == over, "a week of eggs and milk in baskets, fed from his grain; unfed they give nothing",
		"%d baskets and %d over, of %d laid; unfed %d and then %d" % [baskets, over, laid, full, hungry])
	_pen()["warn"] = 0
	var kept := _pen().duplicate(true)
	await _shut()
	await key(KEY_F5)
	await _frames(120)
	await _at(HomePen.PLACE)
	await _click("pen:drive")
	await _load()
	var one := JSON.stringify(_pen(), "", true) == JSON.stringify(kept, "", true) and land.places.has(HomePen.PLACE)
	var where := land.place_pos(HomePen.PLACE)
	AutosaveManager.settle_all()
	l.return_to_menu()
	for _i in 1200:
		await process_frame
		if l.active_world == null and l.menu_node != null and l.menu_node.visible:
			break
	l.menu_node.refresh_save_discovery()
	l.menu_node.trigger_continue()
	v = null
	for _i in 3000:
		await process_frame
		if l.active_world is LivingValley and (l.active_world as LivingValley).player_actor != null:
			v = l.active_world
			break
	if v == null:
		_gate("HP4", false, "Continue finds the journey")
		return
	await _frames(120)
	land = ValleyLand.of(v)
	var two := JSON.stringify(_pen(), "", true) == JSON.stringify(kept, "", true) and flat(land.place_pos(HomePen.PLACE), where) < 0.01
	var old := ValleyLandSave.make_slot(land.slots[slot])
	old.erase(HomePen.PLACE)
	var opens := ValleyLandSave.validate_slot(old) == "" and not ValleyLandSave.read_slot(old).has(HomePen.PLACE)
	_gate("HP4", one and two and opens, "the pen and all in it after F9, and after Continue; an older save has none and opens", "F9 %s, Continue %s, older %s: %s" % [one, two, opens, str(_pen())])
	if _pen().is_empty():
		return
	land.home_pen._shown.clear()
	# The day men looked it over is set; what follows is the pen's own day.
	_pen()["warn"] = 1
	await _hour(10)
	await _at(HomePen.PLACE)
	var told := String(land.card_spec(slot, HomePen.PLACE)["body"]) == HomePen.word("warned")
	var n0 := HomePen.beasts(_pen())
	await _click("pen:drive")
	var safe0 := HomePen.beasts(land.slot_state(slot))
	for _d in 6:
		await _morrow()
	var safe := HomePen.beasts(land.slot_state(slot)) == safe0 and safe0 == n0
	await _at("pen")
	await _click("pen:drive")
	var news := 0
	var lost := 0
	for _d in 12:
		if lost > 0:
			break
		_pen()["warn"] = 1
		await _morrow()
		print("    day %d: %s" % [land._day(), str(_pen())])
		lost = n0 - HomePen.beasts(_pen())
	for t: String in land.hands.log_lines:
		news += int(t in [HomePen.word("news_hen"), HomePen.word("news_goat")])
	_gate("HP5", told and safe and lost == 1 and news == 1, "seen the day before; safe at the farm; one left at home is taken, and he is told", "warned %s, safe %s, lost %d, told %d" % [told, safe, lost, news])
