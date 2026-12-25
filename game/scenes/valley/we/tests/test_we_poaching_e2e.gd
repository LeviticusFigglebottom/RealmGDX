extends SceneTree
## Cloud WE, the kept hunting (docs/cloud/we/poaching.md), from New Journey in the walked valley, by the player's key and
## the cards' own buttons.
##   KNOW   the post can be read, the words on the key and the hunt's card say whose deer they are and that it is poaching;
##          planted: the warren, which nobody keeps, says nothing
##   SEEN   a kill with the forester by is a Poach charge on the town's own sheet; planted: in fog and dark he does not see
##   HUSH   the forester forgets it for coin
##   FOUND  an unseen kill is no charge; found on his round, a stall's row warns, and selling then is found out; planted:
##          snow on the ground covers it
##   DRESS  a deer shot on the ground (the valley's own herd) is the same deed, and can be dressed
##   QUIET  the hooded man asks nothing
##   LICENCE bought of the clerk, a kill is no deed and a stall does not ask
##   HUNGER the townsfolk look away, and the assize hears it as grounds; planted: a fed town's kill has no such plea
##   SAVE   licence and kill come back with quick save and quick load
## Run: godot --headless --path game --script res://scenes/valley/we/tests/test_we_poaching_e2e.gd

const LJ := preload("res://tests/life/life_journey.gd")
const G := "stag_hollow"

var _passed := 0
var _failed := 0
var v: LivingValley = null
var hl: ValleyHuntingLaw = null
var planted_blind := false
var slot := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail := "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	return cond


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _key(action: StringName) -> void:
	root.push_input(LJ.action_event(action, true))
	await _frames(1)
	root.push_input(LJ.action_event(action, false))
	await _frames(2)


func _press(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await _frames(3)
	return ok


func _law() -> ValleyLaw:
	return ValleyLaw.of(v.session)


func _purse(n: int) -> void:
	_law().pay(slot, n - _law().purse(slot))


func _until(hour: int) -> void:
	ValleyLawLife.pass_minutes(v, posmod(hour * 60 - posmod(_law().now_tick(), 1440), 1440))
	await _frames(20)


func _sky(state: String, rain := 0, snow := 0) -> void:
	var ws := v.session.weather_sim
	ws.weather_state = state
	ws.precipitation_bps = rain
	ws.ground_snow_bps = snow


func _words() -> String:
	return v.hud.prompt_text()


func _meat() -> int:
	return hl._game_count(v, slot)


## One of the ground's own herd falls to his bow where he stands, and he dresses it (WildHunt and ValleyHunt do the rest; how a deer is come up to and
## shot by keys is test_wild_hunt_journey's). The deed's answer ({} none).
func _kill() -> Dictionary:
	var h := WildHunt.of(v)
	var hunt := ValleyLand.of(v).hunt
	hl.last_kill = {}
	ValleyHuntingLaw.places(v).nest_state(v, G)["n"] = 10.0
	for i in 60:
		if not h.members(hunt.herds(), G).is_empty():
			break
		await _frames(10)
	var ms := h.members(hunt.herds(), G)
	if ms.is_empty():
		return {}
	var me := v.player_actor.global_position
	ms[0].pos = Vector2(me.x, me.z)                  # HARNESS: it stood before him
	ms[0].y = me.y
	hunt._fall(ms[0])
	if planted_blind:
		h._seen[ms[0].id] = true                       # as it was: nobody told the law of a herd's beast
	h.tick(v, 10.0)
	hunt.dress(slot, hunt.PREFIX + str(ms[0].id))
	ValleyHuntingLaw.places(v).give(v, [{"id": "beast_meat", "count": 2}])      # HARNESS: fresh meat as the dens leave it, for the stalls
	return hl.last_kill


func _stand_in_hollow() -> void:
	LJ.stand(v, hl._ground_pos(v, G))
	await _frames(6)


func _run() -> void:
	var j := await LJ.begin(self, "we_poach", "old_empire", 11)
	v = j.get("v") as LivingValley
	if not _ok("KNOW", "New Journey begins in the valley", bool(j["ok"]), String(j.get("error", ""))):
		quit(1)
		return
	slot = v.local_slot
	hl = ValleyHuntingLaw.of(v)
	hl.hungry_force = 0
	await _frames(30)
	await _know()
	await _seen()
	await _found()
	await _dress_and_quiet()
	await _hunger()
	await _licence_and_save()
	await LJ.finish(self, j)
	await _frames(4)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok("ORPHANS", "no orphan nodes", orphans == 0, str(orphans))
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)


func _know() -> void:
	await _until(12)
	_sky("clear")
	var c := hl._ground_pos(v, G)
	_ok("KNOW", "the hollow is one of the valley's grounds", c != Vector3.INF, str(c))
	LJ.stand(v, hl.post_at(v, G) + Vector3(1.4, 0.0, 0.0), hl.post_at(v, G))
	await _frames(6)
	_ok("KNOW", "a post stands on the town's side of it, and the key reads it", _words().contains("Read the post"), _words())
	await _key(&"interact")
	_ok("KNOW", "it says whose the deer are", hl._kind == "post" and hl.word(v, "post_body").contains("Aldric"))
	await _press("leave")
	await _stand_in_hollow()
	await _frames(40)
	_ok("KNOW", "coming into the hollow he is told", hl.last_line.contains("crime"), hl.last_line)
	_ok("KNOW", "the words on the key say whose deer", _words().contains("tracks") and _words().contains("Aldric"), _words())
	var free := ValleyHuntingLaw.places(v)._nest_spec(v, "east_warren", {})
	_ok("KNOW", "planted: the warren nobody keeps says nothing of the kind", not str(free).contains("poaching") and hl.prompt_tail(v, "east_warren") == "")


func _seen() -> void:
	await _until(8)
	_sky("clear")
	var day := ValleyPlaces.today(v)
	var f := hl.forester_at(v, G, day, ValleyPlaces.hour(v))
	_ok("SEEN", "the forester is on his round at eight, not at noon", f != Vector3.INF and hl.forester_at(v, G, day, 12.0) == Vector3.INF)
	# Somewhere in the hollow he can see.
	var c := hl._ground_pos(v, G)
	LJ.stand(v, f.lerp(c, 0.4))
	await _frames(6)
	var here := v.player_actor.global_position
	_ok("SEEN", "by day he sees a man in the hollow", not hl.eyes(v, slot, G, here).is_empty())
	var ws := v.session.weather_sim
	var knob := ws.knob_consequences
	ws.knob_consequences = 2.0
	_sky("fog")
	var far := f + (c - f).normalized() * 30.0
	far.y = float(v.world.ground_y_at(far.x, far.z))
	var fogged := hl.eyes(v, slot, G, far).size()
	_ok("SEEN", "planted: thirty metres off in fog he does not", fogged == 0, "sight %.2f" % WeatherActs.sight(v, 480.0))
	ws.knob_consequences = knob
	_sky("clear")
	planted_blind = true
	_ok("SEEN", "planted: with nobody told of the herd's beasts it is no deed", (await _kill()).is_empty())
	planted_blind = false
	var r := await _kill()
	_ok("SEEN", "a kill before his eyes is a Poach deed with a witness", bool(r.get("seen", false)) and String(hl.last_deed["kind"]) == "Poach", str(r))
	_ok("SEEN", "it stands on the town's own sheet, by its name", _law().bounty(slot) > 0 and _law().charge_words(slot) == "poaching", "%d %s" % [_law().bounty(slot), _law().charge_words(slot)])
	f = hl.forester_at(v, G, ValleyPlaces.today(v), ValleyPlaces.hour(v))
	LJ.stand(v, f + Vector3(1.8, 0.0, 0.0), f)
	await _frames(6)
	_ok("HUSH", "he can be spoken to", _words().contains("Hob"), _words())
	_purse(10)
	await _key(&"interact")
	_ok("HUSH", "planted: not for coin he has not", LJ.card_ids(v).has("hush") and not LJ.press_card(v, "hush"))
	await _press("leave")
	_purse(200)
	await _key(&"interact")
	await _press("hush")
	_ok("HUSH", "for coin he took him for somebody else", _law().bounty(slot) == 0 and _law().open_charges(slot).is_empty() and _law().purse(slot) == 155, str(_law().purse(slot)))


func _keeper() -> int:
	return v.session.deeds.person_by_key("dain_copper")


func _found() -> void:
	await _until(12)
	await _stand_in_hollow()
	_sky("clear")
	var r := await _kill()
	_ok("FOUND", "with nobody by, no charge", not bool(r.get("seen", true)) and _law().bounty(slot) == 0, hl.last_line)
	var row: Dictionary = hl.stall_rows(v, slot, _keeper())[0]
	_ok("FOUND", "before it is found a stall has heard nothing", String(row["hint"]).contains("Nobody has said"), String(row["hint"]))
	hl._acc = -1.0e9                      # the forester's own look waits until the test has laid the snow
	await _until(17)
	_sky("clear", 0, 9000)
	hl._look_for_carcass(v, slot)
	_ok("FOUND", "planted: under snow there is nothing to find", not hl.asked(v, slot) and int(hl.page(v, slot)["found"]) == 1)
	await _until(12)
	_sky("clear")
	r = await _kill()
	_ok("FOUND", "another, unseen", not bool(r.get("seen", true)))
	hl._look_for_carcass(v, slot)
	_ok("FOUND", "it is not found at once", not hl.asked(v, slot))
	await _until(17)
	_sky("clear")
	hl._look_for_carcass(v, slot)
	hl._acc = 0.0
	_ok("FOUND", "on his evening round he finds what is left", hl.asked(v, slot), hl.last_line)
	row = hl.stall_rows(v, slot, _keeper())[0]
	_ok("FOUND", "now the stall's row warns him beforehand", String(row["hint"]).contains("licence"), String(row["hint"]))
	v.session.surfaces.market.merchant_coin = 500
	var p0 := _law().purse(slot)
	var n := _meat()
	var s := hl.sell_game(v, slot, _keeper())
	_ok("FOUND", "he is paid for it, and found out", bool(s["ok"]) and bool(s["found_out"]) and _law().purse(slot) == p0 + n * 6 and _meat() == 0, str(s))
	ValleyLawLife.pass_minutes(v, 60)
	await _frames(40)
	_ok("FOUND", "within the hour it is on the sheet", _law().charge_words(slot) == "poaching" and _law().bounty(slot) > 0, "%d" % _law().bounty(slot))
	_ok("HUNGER", "planted: a fed town's kill has no plea of hunger", hl.court_rows(v, slot).is_empty())
	_law().forgive(slot, hl.charge(v, slot))


func _dress_and_quiet() -> void:
	await _until(12)
	await _stand_in_hollow()
	var n0 := (v.session.deeds.log as Array).size()
	var last := int((v.session.deeds.log as Array).back()["seq"])
	var stag: Dictionary = (v.combat_encounters.get(&"_stags") as Array)[0]
	var at := hl._ground_pos(v, G) + Vector3(-12.0, 0.0, -9.0)
	at.y = float(v.world.ground_y_at(at.x, at.z))
	stag["pos"] = at
	stag["hurt_by_slot"] = slot
	stag["hp"] = 0.0
	stag["alive"] = false
	stag["corpse_t"] = 60.0
	hl._warned = false                       # shot from so far off that he could not know whose deer it was
	hl.last_line = ""
	hl._watch_the_herd(v, slot)
	_ok("DRESS", "one shot by a man who was never told is no deed: he is told", int((v.session.deeds.log as Array).back()["seq"]) == last and hl.last_line.contains("crime"), hl.last_line)
	hl._dead.clear()
	hl._watch_the_herd(v, slot)
	_ok("DRESS", "a deer of the herd shot on the ground is the same deed", int((v.session.deeds.log as Array).back()["seq"]) == last + 1 and String(hl.last_deed["kind"]) == "Poach", "%d" % n0)
	hl._watch_the_herd(v, slot)
	_ok("DRESS", "planted: once, not every look", int((v.session.deeds.log as Array).back()["seq"]) == last + 1)
	LJ.stand(v, at + Vector3(1.2, 0.0, 0.0), at)
	await _frames(4)
	_ok("DRESS", "and can be dressed", _words().contains("Dress the deer"), _words())
	await _key(&"interact")
	_ok("DRESS", "the meat is in the pack", _meat() == 2)
	await _until(22)
	var life := ValleyLawLife.of(v)
	var den: Vector3 = life.places(v)["fence"]
	LJ.stand(v, den + Vector3(1.0, 0.0, 0.0), den)
	await _frames(4)
	life.open_fence(v)
	await _frames(2)
	var p0 := _law().purse(slot)
	await _press("we_game")
	_ok("QUIET", "the hooded man takes it at half and asks nothing", _meat() == 0 and _law().purse(slot) == p0 + 6 and _law().bounty(slot) == 0, "%d" % (_law().purse(slot) - p0))


func _hunger() -> void:
	await _until(8)
	_sky("clear")
	hl.hungry_force = 1
	var c := hl._ground_pos(v, G)
	var f := hl.forester_at(v, G, ValleyPlaces.today(v), ValleyPlaces.hour(v))
	LJ.stand(v, f.lerp(c, 0.4))
	for _i in 60:                            # until he has been told whose deer they are: who was not is warned and not charged, and the law looks by its own clock
		await _frames(6)
		if hl._warned:
			break
	_ok("HUNGER", "he is told whose deer they are when he comes", hl._warned)
	var r := await _kill()
	_ok("HUNGER", "the forester sees it in a hungry month too", bool(r.get("seen", false)) and bool(r.get("hungry", false)) and _law().bounty(slot) > 0, str(r))
	_ok("HUNGER", "but no stall asks", not hl.asked(v, slot) and String((hl.stall_rows(v, slot, _keeper())[0] as Dictionary)["hint"]).contains("this month"))
	var life := ValleyLawLife.of(v)
	life.open_court(v)
	await _frames(2)
	_ok("HUNGER", "the assize offers the plea", LJ.card_ids(v).has("plead_hunger"), str(LJ.card_ids(v)))
	await _press("plead_hunger")
	_ok("HUNGER", "and there is no charge that day", _law().bounty(slot) == 0 and _law().open_charges(slot).is_empty(), life.last_line)
	life.close_card()
	# Bribed beforehand he is not there to see.
	hl.hungry_force = 0
	_purse(200)
	_ok("HUSH", "paid beforehand he walks another way", bool(hl.pay_forester(v, slot, "bribe")["ok"]) and hl.eyes(v, slot, G, v.player_actor.global_position).is_empty())


func _licence_and_save() -> void:
	_purse(200)
	var t := ValleyTalk.of(v)
	var resp := t.talk_to(v.session.deeds.person_by_key("rowan_ash"))
	_ok("LICENCE", "the clerk writes licences", str(resp["menu"]).contains("hunt:licence"))
	t.choose("hunt:licence")
	_ok("LICENCE", "for sixty he has one for a month", _law().purse(slot) == 140 and hl.licence_days(v, slot) == 30, "%d, %d" % [_law().purse(slot), hl.licence_days(v, slot)])
	t.close()
	await _stand_in_hollow()
	var last := int((v.session.deeds.log as Array).back()["seq"])
	var r := await _kill()
	_ok("LICENCE", "with it a kill is no deed", bool(r.get("licensed", false)) and int((v.session.deeds.log as Array).back()["seq"]) == last)
	_ok("LICENCE", "and the key says so", hl.prompt_tail(v, G).contains("licence"))
	# One lies undressed over the save: it is still the lord's, so dressing it is no second deed under the realm's forest law.
	var st := ValleyHuntingLaw.places(v).store(v)
	var lie := {"id": 77, "species": "deer", "x": 1.0, "z": 2.0, "yaw": 0.0, "at": 5}
	var was: Array = st.lies.duplicate(true)
	st.lies = [WildHunt._lie(77, {"species": "deer", "pos": Vector3(1, 0, 2), "yaw": 0.0, "at": 5, "kept": true}), lie]
	var copy := WildPlacesStore.new()
	copy.load_shared_dict(JSON.parse_string(JSON.stringify(st.save_shared_dict())))
	st.lies = was
	_ok("SAVE", "whose deer it was is kept with what lies there; one that was nobody's has no such mark (planted)", copy.lies.size() == 2 and int(copy.lies[0].get("kept", 0)) == 1 and not (copy.lies[1] as Dictionary).has("kept"), str(copy.lies))
	hl.page(v, slot)["asked_until"] = ValleyPlaces.today(v) + 4
	_ok("LICENCE", "a stall does not ask him", not hl.asked(v, slot))
	var before := RealmRng.canonical_json(hl.page(v, slot))
	var sr: Dictionary = v.action_quick_save(true)
	hl.page(v, slot).clear()
	var lr: Dictionary = v.action_quick_load(true)
	await _frames(30)
	hl = ValleyHuntingLaw.of(v)
	_ok("SAVE", "quick save, quick load: licence and kill as they were", bool(sr.get("ok", false)) and bool(lr.get("ok", false)) and RealmRng.canonical_json(hl.page(v, slot)) == before, before)
