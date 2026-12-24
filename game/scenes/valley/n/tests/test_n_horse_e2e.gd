extends "res://scenes/valley/n/tests/test_n_week_e2e.gd"
## Lane N (docs/cloud/n/reach/horse_keep.md): a horse kept, and the season's trades, lived through. New Journey in autumn;
## E at the rail and the buyer, the cards' buttons, nights at the Flagon, the reins by the move key. Code places the hero and the
## mare, gives money, and sets how hungry or badly shod she is where weeks would have to pass.
##   HK01 BUY     Maud sells the mare; her card then says how she is fed and shod
##   HK02 STALL   three nights in the stall are on Maud's slate, and it is settled when she is led out
##   HK03 GRASS   three nights out on the grass cost nothing
##   HK04 TOWN    three nights by the market cross take one measure of his own grain; without grain a stall boy is paid
##   HK05 HUNGRY  her words on the prompt and in the saddle; at the trot she is slower than she was well fed
##   HK06 HOME    hungry to the last she says she will go, and the next night walks home; she stands in her stall
##   HK07 SHOES   ridden, a worn shoe is cast, he hears of it; the farrier shoes her for the price on the button
##   HK08 SAVE    F5 and F9 bring back what her keep stood at
##   HK09 BUYER   the buyer, asked, says what the season is good for; the wood's card calls autumn the good time
##   HK10 OFF     with Needs: off she costs nothing and is never slowed
##   WK06 ERRORS  0 script errors
## Planted (N_HORSE_PLANT=deaf): the day's turn of her keep never runs: HK02, HK04 and HK06 must go red.
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/n/tests/test_n_horse_e2e.gd

var mo: ValleyMounts = null


func _nights(k: int) -> void:
	for _i in k:
		v.session.surfaces.credit_coin(v.local_slot, 20)      # code: the night's money
		await sleep()
		if OS.get_environment("N_HORSE_PLANT") == "deaf":
			mo.keep_of(v.local_slot)["day"] = mo._today()
		await _frames(20)


## The nights' spending but for the horse: the purse is set again before each measure, so read it round one night's turn.
func _rail() -> bool:
	if hour() < 6.0 or hour() >= 19.0:
		await sleep()
	await be_at(mo.stable["use"], mo.stable["pos"])
	await _press()
	await _frames(4)
	return LJ.card_ids(v).has("leave")


func _facts() -> String:
	var card: Control = v.hud_orchestrator.interaction_card
	var out := ""
	for l: Node in card.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree():
			out += (l as Label).text + " | "
	for r: Node in card.find_children("*", "RichTextLabel", true, false):
		if (r as RichTextLabel).is_visible_in_tree():
			out += (r as RichTextLabel).get_parsed_text() + " | "
	return out


## The mare set down (code) at `p`, idle.
func _set_mare(p: Vector3) -> HorseBody:
	var hb := mo.body(v.local_slot)
	hb.mode = &"idle"
	hb.place(p, 0.0)
	return hb


## Open grass out of town, found as she sees it.
func _meadow() -> Vector3:
	var hb := mo.body(v.local_slot)
	for r: float in [60.0, 75.0, 90.0, 110.0]:
		for i in 24:
			var a := TAU * float(i) / 24.0
			var c: Vector3 = v.world.landscape.landmarks["market_cross"]
			var p := Vector3(c.x + sin(a) * r, 0.0, c.z + cos(a) * r)
			p.y = float(v.world.ground_y_at(p.x, p.z))
			if hb.refuses_at(p, 0.0, true):
				continue
			_set_mare(p)
			if mo.pasture(hb) == "grass":
				return p
	return Vector3.INF


## Rides `secs` by the move key from where she stands; the best trot reached.
func _ride(secs: float) -> float:
	var hb := mo.body(v.local_slot)
	var best := 0.0
	Input.action_press(&"move_forward")
	for _i in int(secs * 60.0):
		await physics_frame
		best = maxf(best, hb.speed)
	Input.action_release(&"move_forward")
	await _frames(60)
	return best


func _mount_at(p: Vector3) -> bool:
	var hb := _set_mare(p)
	await be_at(p + hb.forward().cross(Vector3.UP) * 1.3, p)
	await _press()
	await _frames(60)
	return mo.is_mounted(v.local_slot)


func _get_off() -> void:
	if mo.is_mounted(v.local_slot):
		await _press()
		await _frames(60)


func _key(kc: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(3)


func _run() -> void:
	print("test_n_horse_e2e: a horse kept")
	if OS.get_environment("N_WEEK_SEASON") == "":
		OS.set_environment("N_WEEK_SEASON", "autumn")
	var j := await _boot("horse")
	if v == null:
		_ok("BOOT", "New Journey reaches the valley", false)
		quit(1)
		return
	var sl := v.local_slot
	mo = ValleyMounts.of(v)
	v.session.surfaces.credit_coin(sl, 400)
	await sleep()

	_ok("HK09", "the journey begins in the season he chose", land.season() == "autumn", land.season())
	# HK01, HK02
	var at_rail := await _rail()
	var bought := LJ.press_card(v, "buy")
	await _frames(3)
	var facts := _facts()
	_ok("HK01", "Maud sells the mare, and her card says how she is fed and shod", at_rail and bought and mo.owns_horse(sl) and facts.contains("well fed") and facts.contains("sound"), facts.left(300))
	LJ.press_card(v, "leave")
	await _nights(3)
	var owed := int(mo.keep_of(sl)["owed"])
	await _rail()
	var body := _facts()
	var c0 := purse()
	LJ.press_card(v, "saddle")
	await _frames(4)
	_ok("HK02", "three nights in the stall stand on the slate and are settled when she is led out", owed == 6 and body.contains("slate") and c0 - purse() == 6 and int(mo.keep_of(sl)["owed"]) == 0 and mo.last_toast.contains("Square"),
		"owed %d, paid %d, '%s'" % [owed, c0 - purse(), mo.last_toast])

	# HK03: the days' turns, watched from her side: what each took.
	var grass := _meadow()
	var hb := mo.body(sl)
	var had := _goods_of(&"grain")
	await _nights(3)
	_ok("HK03", "out on the grass she costs nothing", grass.is_finite() and String(mo.last_keep.get("by", "")) == "grass" and _goods_of(&"grain") == had and int(mo.keep_of(sl)["owed"]) == 0 and int(mo.keep_of(sl)["belly"]) == 100,
		"%s %s %s" % [str(grass), str(mo.last_keep), str(mo.keep_of(sl))])

	# HK04
	var cross: Vector3 = v.world.landscape.landmarks["market_cross"]
	var town := Vector3(cross.x + 6.0, float(v.world.ground_y_at(cross.x + 6.0, cross.z + 6.0)), cross.z + 6.0)
	_set_mare(town)
	land._give(sl, &"grain", 1 - _goods_of(&"grain"))
	await _nights(3)
	var ate := _goods_of(&"grain") == 0 and String(mo.last_keep.get("by", "")) == "grain"
	var by_grain := str(mo.last_keep)
	await _nights(1)
	_ok("HK04", "in town a measure of his grain feeds her three days, then a stall boy for two coppers, and he is told", ate and String(mo.last_keep.get("by", "")) == "boy" and int(mo.last_keep.get("coin", 0)) == 2 and _told("stall boy fed"), "%s then %s" % [by_grain, str(mo.last_keep)])

	# HK05
	if hour() < 7.0 or hour() >= 19.0:
		await sleep()
	var up := await _mount_at(grass)
	var well := await _ride(3.0)
	await _get_off()
	mo.keep_of(sl)["belly"] = 20                           # code: a week with nothing to eat
	mo.keep_of(sl)["nag"] = -1
	await _frames(20)
	hb = _set_mare(grass)
	await be_at(grass + hb.forward().cross(Vector3.UP) * 1.3, grass)
	var words := String((v.get("hud") as Object).call(&"prompt_text"))
	mo.last_toast = ""
	await _press()
	await _frames(60)
	var slow := await _ride(3.0)
	_ok("HK05", "hungry: the prompt and she herself say so, and she trots slower", up and words.contains("hungry") and mo.last_toast.contains("hungry") and slow > 2.0 and slow < well * 0.92, "'%s' / '%s', trot %.2f -> %.2f m/s" % [words, mo.last_toast, well, slow])
	await _get_off()

	# HK06
	_set_mare(town)
	mo.keep_of(sl)["belly"] = 12
	mo.keep_of(sl)["fed"] = 0
	var keep_cp := v.session.surfaces.coin_of(sl)
	v.session.surfaces.credit_coin(sl, -keep_cp)
	ValleyHorseKeep.cfg()["leave_cp"] = 100000              # code: a purse too thin for the stall boy, though the inn is paid
	await _nights(1)
	var word1 := _told("will go home")
	var still := mo.body(sl).mode != &"stabled"
	await _nights(1)
	_ok("HK06", "a word first, a day later she is in her own stall", word1 and still and mo.body(sl).mode == &"stabled" and _told("walked home"), "%s, %s" % [str(mo.keep_of(sl)), String(mo.body(sl).mode)])
	ValleyHorseKeep.cfg()["leave_cp"] = 20
	v.session.surfaces.credit_coin(sl, 200)

	# HK07
	mo.keep_of(sl)["belly"] = 100
	mo.keep_of(sl)["shoes"] = 5                             # code: three weeks of riding
	if hour() < 7.0 or hour() >= 18.0:
		await sleep()
	await _mount_at(grass)
	await _ride(5.0)
	var cast := _told("cast a shoe")
	await _get_off()
	mo.stable_horse(sl)
	_set_mare(mo._stable_point(ValleyMounts.TIE_SPOTS[0]))
	mo.stable_horse(sl)
	await _rail()
	facts = _facts()
	var c1 := purse()
	var shod := LJ.press_card(v, "shoe")
	await _frames(3)
	_ok("HK07", "a shoe is cast on the road and said; the farrier shoes her for the price on the button", cast and facts.contains("one is cast") and shod and c1 - purse() == 12 and int(mo.keep_of(sl)["shoes"]) == ValleyHorseKeep.num("shoes_m"),
		"cast %s, paid %d, %s" % [str(cast), c1 - purse(), facts.left(260)])
	LJ.press_card(v, "leave")

	# HK08
	mo.keep_of(sl)["belly"] = 44
	mo.keep_of(sl)["owed"] = 8
	mo.keep_of(sl)["shoes"] = 7777
	var was := mo.keep_of(sl).duplicate()
	var se_was := land.season()
	await _key(KEY_F5)
	await _frames(20)
	mo.keep_of(sl)["belly"] = 90
	mo.keep_of(sl)["owed"] = 0
	mo.keep_of(sl)["shoes"] = 1
	await _key(KEY_F9)
	await _frames(60)
	land = ValleyLand.of(v)
	n = ValleyNeeds.of(v)
	mo = ValleyMounts.of(v)
	_ok("HK08", "F5 and F9 bring her keep back, in the same season", mo.keep_of(sl) == was and land.season() == se_was, "%s -> %s" % [str(was), str(mo.keep_of(sl))])

	# HK09
	if hour() < 7.0 or hour() >= 18.0:
		await sleep()
	var hunt_facts := str(land.card_spec(sl, "hunt")["facts"])
	await open("buyer")
	var ask := await pick("ask")
	await leave()
	_ok("HK09", "asked, the buyer names the deer of autumn and the winter to come; the wood calls it the good time", String(ask.get("line", "")).contains("deer are fat") and String(ask.get("line", "")).contains("In winter") and hunt_facts.contains("the good time"),
		"%s | %s" % [String(ask.get("line", "")), hunt_facts])

	# HK09: a season on (code: the calendar alone), a Continue does not turn it back.
	var ws := v.session.weather_sim
	ws._season_offset = posmod(ws._season_offset + 1, 4)
	ws._sync_calendar_from_tick()
	await _key(KEY_F5)
	await _frames(20)
	await _key(KEY_F9)
	await _frames(60)
	land = ValleyLand.of(v)
	n = ValleyNeeds.of(v)
	mo = ValleyMounts.of(v)
	hb = mo.body(sl)
	_ok("HK09", "winter stays winter through a load", land.season() == "winter", land.season())

	# HK10
	v.session.set_player_needs_mode(&"off")
	_set_mare(town)
	mo.keep_of(sl)["belly"] = 5
	mo.keep_of(sl)["owed"] = 0
	mo.last_keep = {}
	mo.keep_of(sl)["day"] = mo._today() - 3
	await _frames(40)
	_ok("HK10", "with Needs: off nothing is asked and nothing slows her", mo.last_keep.is_empty() and int(mo.keep_of(sl)["owed"]) == 0 and mo.body(sl).keep_speed == 1.0, str(mo.last_keep))
	_ok("WK06", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_horse_e2e: %d passed, %d failed" % [_passed, _failed])
	await LJ.finish(self, j)
	quit(_failed)


func _goods_of(g: StringName) -> int:
	return v.session.surfaces.goods_of(v.local_slot, g)


## Whether the journal holds these words.
func _told(what: String) -> bool:
	for e: Dictionary in v.session.surfaces.player_state(v.local_slot).get("journal", []):
		if String(e.get("body", "")).contains(what):
			return true
	return false
