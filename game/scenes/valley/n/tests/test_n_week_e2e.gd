extends SceneTree
## Lane N: can a stranger live by one trade for a week? (INBOX_N 11:45 ET). For each livelihood a New Journey with
## Needs: full, the start purse, and seven days of: up at first light, the trade's work by its card's buttons, the sale
## at the produce buyer while she is there, a meal at the hatch, a drink at the well, a room at the Flagon by night.
## Prints a row a day (purse, what was earned and spent, the hours worked, what was refused and in which words).
##   WK01 PAYS     after seven days the purse holds more than on day one: the trade feeds, lodges and leaves something
##   WK02 BOUNDED  no trade earns more than EARN_MAX_CP a day over the week (a loop that prints money)
##   WK03 STEADY   the last three days earn at least STEADY_MIN of the first three (a trade does not dry up)
##   WK04 ALIVE    no day ends with a need at its worst (hunger, thirst, fatigue < 85)
##   WK05 VARIED   a week's work does not say one same line more than SAME_MAX of its times
##   WK07 PURSE    (fish) the market's purse emptied (code): the buyer says so and keeps the goods in your pack; two nights
##                 on she buys again, as many as her purse stretches to
##   WK06 ERRORS   0 script errors
## The hero is placed at each place (code); keys and card buttons do the rest. N_WEEK=fish,quarry,hunt,farm,forge picks
## trades (default all), N_WEEK_SEASON=spring.. the season the journey begins in, N_WEEK_PLANT=nostock keeps the river, face and wood from growing back (WK03 must go red).
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_week_e2e.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const LJ := preload("res://tests/life/life_journey.gd")
const DAYS := 7
const EARN_MAX_CP := 110.0      # four of the forge's wages (27), on a board that holds meat and stone at 3.4-4 times base
const STEADY_MIN := 0.4
const NEED_WORST := 85.0
const SAME_MAX := 0.6
const TRADES: Array[String] = ["fish", "quarry", "hunt", "farm", "forge"]


class ErrorTrap extends Logger:
	var lines: Array[String] = []
	var count := 0

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		count += 1
		if lines.size() < 20:
			lines.append("%s:%d %s %s %s" % [file.get_file(), line, function, code.left(160), rationale.left(160)])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var _passed := 0
var _failed := 0
var v: LivingValley = null
var land: ValleyLand = null
var n: ValleyNeeds = null
var trap := ErrorTrap.new()
var said := {}            # the work's lines this week -> times
var refused: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(trap)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


func _frames(k: int) -> void:
	for _i in k:
		await physics_frame
		await process_frame


func _press() -> void:
	await LJ.read_first(self, v)
	for down: bool in [true, false]:
		Input.parse_input_event(LJ.action_event(&"interact", down))
		Input.flush_buffered_events()
		await _frames(2)


func purse() -> int:
	v.session.purse.reconcile(v.local_slot)
	return int(v.session.surfaces.coin_of(v.local_slot))


func goods() -> Dictionary:
	var out := {}
	for g: StringName in ValleyLand.LAND_GOODS:
		var q := land._goods(v.local_slot, g)
		if q > 0:
			out[String(g)] = q
	return out


func hour() -> float:
	return float(posmod(ValleyOrientation.visible_minute(v), 1440)) / 60.0


func need(k: String) -> float:
	return float(v.session.livelihoods.needs_disease.state_of(v.local_slot).get(k, 0.0)) if n.active() else 0.0


func refuse(what: String) -> void:
	if not refused.has(what):
		refused.append(what)


## Puts the hero at `p`, facing `to` (here by code; test_n_mixed_week_e2e walks there by keys).
func be_at(p: Vector3, to: Vector3) -> void:
	LJ.stand(v, p, to)
	await _frames(3)


## Opens `id`'s card: beside it on level ground, E.
func open(id: String) -> bool:
	var at := land.place_pos(id)
	for r: float in [1.2, 2.0]:
		for k in 8:
			var a := TAU * float(k) / 8.0
			var p := at + Vector3(sin(a), 0.0, cos(a)) * r
			if absf(v.world.ground_y_at(p.x, p.z) - at.y) >= 0.6:
				continue
			await be_at(p, at)
			if String((v.key_use().get("pick", {}) as Dictionary).get("ref", "")) != id and String((v.key_use().get("pick", {}) as Dictionary).get("id", "")) != "land:" + id:
				continue
			await _press()
			if land.card_open() and land._card_place == id:
				return true
	return false


func offered(id: String) -> bool:
	return land.card_choices.any(func(c: Dictionary) -> bool: return String(c["id"]) == id and bool(c.get("enabled", true)))


## Presses a button of the land's open card; the result, {} when it is not offered.
func pick(id: String) -> Dictionary:
	if not offered(id):
		return {}
	land.last_result = {}
	land.card().choice_button_at(land.choice_index(id)).pressed.emit()
	await _frames(2)
	return land.last_result


func leave() -> void:
	if land.card_open():
		await pick("leave")
	await _frames(2)


func breath(want: float) -> void:
	for _i in 1800:
		if v.player_actor.vitals.stamina >= want and v.player_actor.vitals.winded <= 0.0:
			return
		await physics_frame


func work(place: String, id: String, stamina: float) -> Dictionary:
	await breath(stamina + 1.0)
	if not land.card_open() and not await open(place):
		refuse("E does not open " + place)
		return {}
	if not offered(id):
		return {}
	var r := await pick(id)
	var line := String(r.get("line", ""))
	said[line] = int(said.get(line, 0)) + 1
	return r


func trade(place: String, id: String) -> bool:
	if not await open(place):
		refuse("E does not open " + place)
		return false
	var done := offered(id) and bool((await pick(id)).get("ok", false))
	if not done:
		refuse("%s/%s not to be had (purse %d, %.1f h)" % [place, id, purse(), hour()])
	await leave()
	return done


func sell_all() -> int:
	if goods().is_empty():
		return 0
	var c0 := purse()
	if not await open("buyer"):
		refuse("E does not open the buyer at %.1f h" % hour())
		return 0
	for g: String in goods().keys():
		if (g == "grain" and _keep_grain) or not offered("sell:" + g):
			continue
		var r := await pick("sell:" + g)
		if not bool(r.get("ok", false)):
			refuse("buyer: " + String(r.get("line", "")))
	await leave()
	return purse() - c0


var _keep_grain := false


func drink() -> void:
	var w := n.point("well")
	await be_at(w + Vector3(1.6, 0.0, 0.0), w)
	for _i in 2:
		if need("thirst") > 15.0:
			await _press()


func eat() -> void:
	var h := n.point("hatch")
	for _i in 2:
		if need("hunger") < 30.0:
			break
		await be_at(h, h)
		if n.card_open_kind() != "hatch":
			await _press()
		if n.card_open_kind() != "hatch" or not LJ.press_card(v, "meal"):
			refuse("no meal at the hatch (purse %d, HUD '%s')" % [purse(), v.interact_prompt()])
			LJ.press_card(v, "leave")
			return
		await _frames(3)
	LJ.press_card(v, "leave")
	await _frames(2)


func sleep() -> bool:
	var f: Dictionary = FlagonDoor.of(v).entry()
	await be_at((f.get("outside", n.point("hatch")) as Vector3) + (f.get("out_dir", Vector3.BACK) as Vector3) * 2.0, f.get("door", n.point("hatch")))
	var rq := ValleyRest.of(v)
	for _i in 3:
		if hour() >= float(ValleyOrientation.SLEEP_FROM_HOUR) or hour() < 5.0:
			break
		rq.open_wait()
		await _frames(2)
		var id := "wait_dusk" if rq.choice_ids().has("wait_dusk") else "wait_hour"
		LJ.press_card(v, id)
		await _frames(3)
	if FlagonDoor.of(v).own_hall() and await LJ.stand_for_rest(self, v):      # the town's own hall: the bed is asked for at the bar
		await LJ.press(self, v, &"interact")
	else:
		rq.ask_inn()
	await _frames(3)
	if LJ.press_card(v, "sleep"):
		await _frames(6)
		return true
	refuse("no room (purse %d, %.1f h)" % [purse(), hour()])
	LJ.press_card(v, "leave")
	await _frames(2)
	# Without a room: the night on one's feet, as the wait key gives it.
	rq.open_wait()
	await _frames(2)
	LJ.press_card(v, "wait_dawn")
	await LJ.through_night(self, v)
	await _frames(4)
	return false


# ------------------------------------------------------------------ the trades' days

func day_fish(_d: int) -> void:
	if not land.has_tool(v.local_slot, "rod"):
		await trade("fishing", "buy:rod")
	var dry := 0
	while hour() < 18.0 and hour() >= 5.0 and dry < 4:
		var r := await work("fishing", "cast", 6.0)
		if r.is_empty():
			break
		dry = 0 if int(r.get("caught", 0)) > 0 else dry + 1
	await leave()


func day_quarry(_d: int) -> void:
	if not land.has_tool(v.local_slot, "pick"):
		if not await trade("quarry", "buy:pick"):
			return
	while hour() < 17.5 and hour() >= 5.0:
		var r := await work("quarry", "dig", 30.0)
		if r.is_empty() or int(r.get("qty", 0)) <= 0:
			break
	await leave()


## An honest man reads the card at the wood: where the game is the ruler's (cloud U's forest law) he buys the hunter's leave
## at the notice board first. Without it the watch took him for a poacher and the inn let him no bed. The clerk's own call.
func hunters_leave() -> void:
	var book := RealmLawBook.of(v.session)
	if book != null and book.stands("forest_law") and book.days_left(v.local_slot, "hunt_until") <= 0:
		var c0 := purse()
		if bool(book.ask(v.local_slot, "hunt").get("ok", false)):
			print("      the hunter's leave (%d)" % (c0 - purse()))
		else:
			refuse("no hunter's leave (purse %d)" % purse())


func day_hunt(_d: int) -> void:
	await hunters_leave()
	if not land.has_tool(v.local_slot, "bow"):
		if not await trade("hunt", "buy:bow"):
			return
	for _i in 4:
		if hour() >= 17.0 or hour() < 5.0:
			break
		var r := await work("hunt", "hunt", 35.0)
		if r.is_empty() or String(r.get("line", "")) == ValleyLand.line("hunt_out"):
			break
	await leave()


var _alone := true                   # the farm is this week's trade, not one of all


func day_farm(d: int) -> void:
	_keep_grain = true
	if not land.rented(v.local_slot):
		await trade("field", "rent")
	if await open("field"):
		if offered("harvest"):
			await work("field", "harvest", 15.0)
		if offered("till"):
			await work("field", "till", 25.0)
		for c: String in land.crops_in_season():
			if offered("sow:" + c):
				await work("field", "sow:" + c, 1.0)
				break
		if offered("water"):
			await work("field", "water", 1.0)
	await leave()
	while int(land.slot_state(v.local_slot)["hens"]) < 4 and purse() >= 15 + 30:
		if not await trade("pen", "buy:hen"):
			break
	if d >= 2 and int(land.slot_state(v.local_slot)["goats"]) < 2 and purse() >= 60 + 30:
		await trade("pen", "buy:goat")
	if await open("pen"):
		if offered("collect"):
			await work("pen", "collect", 1.0)
		if offered("feed"):
			await work("pen", "feed", 1.0)
		elif offered("fodder"):
			await work("pen", "fodder", 1.0)
	await leave()
	if _alone:
		await day_forge(d)          # strip and pen take the first hour of his day, and nobody lives by that hour: the rest of it is a shift at the forge


## Everything the land gives, one after another (N_WEEK=all; measured, not in the default list).
func day_all(d: int) -> void:
	_alone = false
	await day_farm(d)
	_keep_grain = false
	await day_fish(d)
	await day_quarry(d)
	await day_hunt(d)


func day_forge(_d: int) -> void:
	var sm: Vector3 = v.world.smithy_pos if v.world.smithy_pos != Vector3.ZERO else v.world.world_pos(Vector3(v.world.anchors.smithy_yard))
	await be_at(sm + Vector3(4.0, 0.0, 0.0), sm)
	var c0 := purse()
	await _press()
	await _frames(4)
	load("res://tests/life/life_journey.gd").call(&"take_shift", v)      # the smith asks first
	await _frames(4)
	if purse() <= c0:
		refuse("forge: no shift (HUD '%s')" % v.interact_prompt())


# ------------------------------------------------------------------ a week

func _week(trade_id: String) -> void:
	said = {}
	refused = []
	_keep_grain = false
	var j := await _boot(trade_id)
	if v == null:
		_ok("BOOT", "New Journey reaches the valley (%s)" % trade_id, false)
		return
	var start := purse()
	var earned: Array[float] = []
	var worst := {"hunger": 0.0, "thirst": 0.0, "fatigue": 0.0}
	print("== a week by '%s': purse %d, season %s, %s" % [trade_id, start, land.season(), ValleyRest.clock_text(ValleyOrientation.visible_minute(v))])
	if OS.get_environment("N_WEEK_PLANT") == "nostock":
		for k: String in ["fishing", "quarry", "hunt"]:
			ValleyLand.cfg(k)["regen_per_day"] = 0
	await sleep()                                   # the journey begins at dusk: the first night first
	for d in DAYS:
		var c0 := purse()
		var h0 := hour()
		await drink()
		await call(&"day_" + trade_id, d)
		var h1 := hour()
		print("    meat: %d measures, board %d bp, glut %d, in want %s, first unit %d" % [int(goods().get("meat_fish", goods().get(&"meat_fish", 0))), land.base_bp(&"meat_fish"), land.glut_bp(&"meat_fish"), str(land.in_want("meat_fish")), int(v.session.surfaces.sell_price(&"meat_fish"))])
		var inc := await sell_all()
		if trade_id == "forge":
			inc = purse() - c0
		earned.append(float(inc))
		var before_sleep := purse()
		await eat()
		await drink()
		for k: String in worst.keys():
			worst[k] = maxf(float(worst[k]), need(k))
		var slept := await sleep()
		print("  day %d: %.1f-%.1f h, earned %d, purse %d -> %d (evening %d), left %s, slept %s, hunger %.0f thirst %.0f fatigue %.0f" % [
			d + 1, h0, h1, inc, c0, purse(), before_sleep, str(goods()), str(slept), need("hunger"), need("thirst"), need("fatigue")])
	var total := 0.0
	for e: float in earned:
		total += e
	var first := earned[0] + earned[1] + earned[2]
	var last := earned[DAYS - 1] + earned[DAYS - 2] + earned[DAYS - 3]
	var times := 0
	var most := 0
	var most_line := ""
	for l: String in said.keys():
		times += int(said[l])
		if int(said[l]) > most:
			most = int(said[l])
			most_line = l
	print("  the town's purse stands at %d" % int(v.session.surfaces.market.get("merchant_coin", 0)))
	print("  week: earned %s = %.0f (%.1f a day), purse %d -> %d, refused: %s" % [str(earned), total, total / DAYS, start, purse(), " | ".join(refused)])
	for l: String in said.keys():
		print("    %2dx %s" % [said[l], l])
	# What he put into beasts that go on giving counts at its price: until V110's strip repair one measure of moonleaf (240
	# copper for 10 of seed) paid for the herd in its first week, and that was the loop.
	var herd := 0
	if trade_id == "farm":
		var fs := land.slot_state(v.local_slot)
		herd = int(fs["hens"]) * int(ValleyLand.cfg("pen").get("hen_cp", 15)) + int(fs["goats"]) * int(ValleyLand.cfg("pen").get("goat_cp", 60))
	_ok("WK01", "a week by '%s' leaves more than it began with" % trade_id, purse() + herd > start, "%d -> %d, and beasts for %d" % [start, purse(), herd])
	_ok("WK02", "it does not print money", total / DAYS <= EARN_MAX_CP, "%.1f a day" % (total / DAYS))
	_ok("WK03", "it does not dry up", last >= first * STEADY_MIN and last > 0.0, "first three days %.0f, last three %.0f" % [first, last])
	_ok("WK04", "no need at its worst", worst.values().all(func(x: float) -> bool: return x < NEED_WORST), str(worst))
	_ok("WK05", "the work has more than one thing to say", times < 6 or float(most) / times <= SAME_MAX, "%d of %d: %s" % [most, times, most_line])
	if trade_id == "fish":
		await _gate_purse()
	await LJ.finish(self, j)
	v = null


func _gate_purse() -> void:
	var m: Dictionary = v.session.surfaces.market
	var unit := int(v.session.surfaces.sell_price(&"meat_fish"))
	var have := 120                                        # (more than two nights' purse stretches to, also at the glut's lowest price)
	land._give(v.local_slot, &"meat_fish", have)           # code: a cartload
	have = land._goods(v.local_slot, &"meat_fish")
	if hour() >= 19.0 or hour() < 6.0:
		await sleep()
	await open("buyer")                 # the days that passed are counted when the land is next looked at
	await leave()
	m["merchant_coin"] = 0
	var ok_open := await open("buyer")
	var r0 := await pick("sell:meat_fish")
	await leave()
	var kept := land._goods(v.local_slot, &"meat_fish") == have
	await sleep()
	await sleep()
	var c0 := purse()
	await open("buyer")
	var coin := int(m["merchant_coin"])
	var r1 := await pick("sell:meat_fish")
	await leave()
	var sold := have - land._goods(v.local_slot, &"meat_fish")
	_ok("WK07", "an empty purse is said and costs nothing", ok_open and not bool(r0.get("ok", true)) and kept, "%s (unit %d)" % [String(r0.get("line", "")), unit])
	_ok("WK07", "two nights on she buys as many as her purse stretches to", coin > 0 and bool(r1.get("ok", false)) and sold > 0 and sold < have
		and purse() - c0 <= coin, "purse %d, sold %d of %d for %d: %s" % [coin, sold, have, purse() - c0, String(r1.get("line", ""))])


func _boot(tag: String) -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("n_week_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(tmp.path_join("prefs"))
	var launcher: RealmLauncher = (ResourceLoader.load(LAUNCHER_SCENE) as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = tmp.path_join("saves")
	launcher.prefs_dir = tmp.path_join("prefs")
	launcher.slot = 0
	root.add_child(launcher)
	await _frames(3)
	var menu := launcher.menu_node
	menu.schema_config.set_knob("player.needs", "full")
	if OS.get_environment("N_WEEK_SEASON") != "":
		menu.schema_config.set_knob("time.start_season", OS.get_environment("N_WEEK_SEASON"))
	var cfg: Dictionary = menu.launch_new_world()
	await _frames(6)
	v = launcher.active_world as LivingValley
	if v == null or v.session == null or not bool(cfg.get("ok", false)):
		v = null
		return {"launcher": launcher}
	v.enable_autosave = false
	await _frames(60)
	land = ValleyLand.of(v)
	n = ValleyNeeds.of(v)
	return {"launcher": launcher}


func _run() -> void:
	print("test_n_week_e2e: a stranger lives a week by one trade")
	var pick_env := OS.get_environment("N_WEEK")
	var list: Array = Array(pick_env.split(",", false)) if pick_env != "" else TRADES
	for t: String in list:
		await _week(t)
	_ok("WK06", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_week_e2e: %d passed, %d failed" % [_passed, _failed])
	quit(_failed)
