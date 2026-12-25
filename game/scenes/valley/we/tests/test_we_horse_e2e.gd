extends SceneTree
## Cloud WE, horses as goods (docs/cloud/we/horse.md), from New Journey in the walked valley, by the player's own key and
## the cards' own buttons. The body is walked and set down as life_journey.gd does; time passes on the living clock.
##   RAILS  three horses stand at three rails, each a named person's; the words on the key say whose
##   AWAY   in another town (the wide country off: the same ground) none of them stands there and no key names one; home again, they do
##   TAKE   leaving her be is no deed (planted: the check would see one); riding off is a Theft on the town's own law
##   HOME   the stable will not have her; tied up again at her rail nothing stands against him
##   KNOWN  her owner knows her under him; the watch's sheet names horse theft; giving her back in talk clears it
##   HOODED the hooded man buys one; after a fortnight she stands at her rail again
##   BUY    the back paddock's horses differ and are sold; the one he bought is the one that comes and is mounted
##   BAGS   saddlebags take goods out of the pack and no more than she carries (planted: full bags), and keep them
##   SAVE   quick save and quick load give it all back
##   LOST   a stabled horse is never taken; one left out is, but only after the sign; the whistle is answered; the stable
##          knows where; had back by word, by coin, by night and by force; in the end the stablemaster has her
##   KEPT   her owner takes a price for Crumb: she is his, no key offers to steal her from him and no deed can be made of it
##   ORPHANS none
## Run: godot --headless --path game --script res://scenes/valley/we/tests/test_we_horse_e2e.gd

const LJ := preload("res://tests/life/life_journey.gd")

var _passed := 0
var _failed := 0
var v: LivingValley = null
var vm: ValleyMounts = null
var hd: ValleyHorseDealings = null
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


## The key as the window gives it: every handler in the tree's own order.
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


func _book() -> HorseBook:
	return HorseBook.of(v.session)


func _purse(n: int) -> void:
	_law().pay(slot, n - _law().purse(slot))


func _until(hour: int) -> void:
	var m := ValleyHorseDealings._minute(v)
	ValleyLawLife.pass_minutes(v, posmod(hour * 60 - m, 1440))
	await _frames(20)


func _by(hid: String, along := 0.2, side := 1.2) -> void:
	var hb := vm.body(slot, hid)
	var f := hb.forward()
	# At the stable's rail the nearer thing has the key, by rule: he stands on her other side, away from the rail (each world's ground turns the yard its own way).
	var aside := Vector3(f.z, 0.0, -f.x) * absf(side)
	if hid == "sale_cob" and (hb.global_position + aside).distance_to(vm.stable_anchor()) < (hb.global_position - aside).distance_to(vm.stable_anchor()):
		side = -side
	LJ.stand(v, hb.global_position + f * along + Vector3(f.z, 0.0, -f.x) * side, hb.global_position + f * along)
	await _frames(6)


func _words() -> String:
	return v.hud.prompt_text()


func _run() -> void:
	var j := await LJ.begin(self, "we_horse", "old_empire", 11)
	v = j.get("v") as LivingValley
	if not _ok("RAILS", "New Journey begins in the valley", bool(j["ok"]), String(j.get("error", ""))):
		quit(1)
		return
	slot = v.local_slot
	vm = ValleyMounts.of(v)
	hd = ValleyHorseDealings.of(v)
	await _frames(30)
	await _rails()
	await _other_town()
	await _take_and_tie()
	await _known()
	await _hooded()
	await _buy_and_bags()
	await _save()
	await _lost()
	await _kept()
	await LJ.finish(self, j)
	await _frames(4)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok("ORPHANS", "no orphan nodes", orphans == 0, str(orphans))
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)


func _rails() -> void:
	await _until(12)
	_ok("RAILS", "three rails stand on this ground", vm.rails.size() == 3, str(vm.rails.keys()))
	for hid: String in vm.rails:
		var hb := vm.body(slot, hid)
		print("    %s %s at %s, road %.1f m, seen by %d" % [hid, hd.owner_name(v, hid), hb.global_position,
			v.world.road_edge_at(hb.global_position.x, hb.global_position.z), hd.eyes_on(v, hb.global_position)])
		await _by(hid)
		_ok("RAILS", "beside %s the words say whose she is" % hb.horse_name, hd.owner_name(v, hid) != "" and _words().contains(hd.owner_name(v, hid))
			and _words().contains(hb.horse_name), _words())
		_ok("RAILS", "she stands clear of what is about her", vm._clear_for(hb) and absf(hb.global_position.y - v.world.ground_y_at(hb.global_position.x, hb.global_position.z)) < 0.05)


func _deeds() -> int:
	return (v.session.deeds.log as Array).size()


func _other_town() -> void:
	if v.world.region != null:              # in the open country the towns are places of one world: home and its rails are where they were
		_ok("AWAY", "in the open country nobody of home is moved when he counts as another town's guest", not AwayTown.is_away(v))
		return
	var home := v.session.active_settlement_id
	var far := 0
	for h: Dictionary in v.session.valley_map.hamlets:
		if int(h["settlement_id"]) != home:
			far = int(h["settlement_id"])
	var hid := String(vm.rails.keys()[0])
	var seen := func() -> int: return vm.rails.keys().filter(func(h: String) -> bool: return vm.body(slot, h).visible).size()
	var asked := func() -> int: return hd.interact_candidates(v, vm.body(slot, hid).global_position, Vector3.FORWARD).size()
	var n0: Array = [seen.call(), asked.call()]
	v.session.active_settlement_id = far
	await _frames(60)
	_ok("AWAY", "in another town nobody of home has a horse at a rail", far != 0 and int(n0[0]) == vm.rails.size() and int(n0[1]) >= 1 and seen.call() == 0 and asked.call() == 0, "%s, then %s" % [n0, [seen.call(), asked.call()]])
	AwayTown.planted_off = true
	await _frames(60)
	_ok("PLANTED", "by the old rule they stood there", seen.call() == vm.rails.size() and asked.call() >= 1)
	AwayTown.planted_off = false
	v.session.active_settlement_id = home
	await _frames(60)
	_ok("AWAY", "home again, each stands at her rail", seen.call() == vm.rails.size() and vm.body(slot, hid).global_position.distance_to(vm.rails[hid]["stand"]) < 0.6)


func _take_and_tie() -> void:
	await _until(3)
	var n0 := _deeds()
	await _by("own_factor")
	await _key(&"interact")
	var ids := LJ.card_ids(v)
	_ok("TAKE", "the key opens her card, not her halter", ids.has("ride") and ids.has("leave") and not vm.is_mounted(slot), str(ids))
	await _press("leave")
	_ok("TAKE", "leaving her be is no deed", _deeds() == n0 and not vm.is_mounted(slot) and (vm.owned.get(slot, {}) as Dictionary).is_empty())
	await _by("own_factor")
	await _key(&"interact")
	await _press("ride")
	var rec: Dictionary = hd.last_take
	if not _ok("TAKE", "riding off is one Theft of a horse on the town's own record", _deeds() == n0 + 1 and vm.is_mounted(slot)
			and String(rec.get("kind", "")) == "Theft" and String(rec.get("subkind", "")) == "horse"):
		return
	_ok("TAKE", "at three in the night nobody saw, and nobody is after him", (rec["witnesses"] as Array).is_empty() and _law().bounty(slot) == 0
		and not bool(_book().other(slot, "own_factor")["known"]))
	_ok("TAKE", "she is not his: the stable does not count her", not vm.owns_horse(slot))
	await _frames(20)
	var hb := vm.body(slot, "own_factor")
	hb.place(vm.stable_anchor() + Vector3(0.0, 0.0, 6.0), 0.0)
	await _frames(4)
	vm.dismount(slot, true)
	LJ.stand(v, vm.stable_anchor())
	await _until(6)
	vm.open_stable_card(slot)
	await _frames(2)
	_ok("HOME", "the card offers to stable her as it would his own", LJ.card_ids(v).has("stable:own_factor"), str(LJ.card_ids(v)))
	await _press("stable:own_factor")
	var line := String(vm.choose(slot, "stable:own_factor").get("line", ""))
	_ok("HOME", "Maud will not have her: she knows whose she is", hb.mode != &"stabled" and line.contains(hd.owner_name(v, "own_factor")), line)
	vm._card.dismiss()
	await _frames(2)
	await _until(2)
	var rail: Dictionary = vm.rails["own_factor"]
	hb.mode = &"idle"
	hb.place((rail["stand"] as Vector3) + Vector3(3.0, 0.0, 3.0), 0.0)
	LJ.stand(v, rail["use"], rail["pos"])
	await _frames(8)
	_ok("HOME", "at her rail the words offer to tie her up again", _words().contains("Tie") and _words().contains("Tally"), _words())
	await _key(&"interact")
	_ok("HOME", "tied up again she is home and nothing stands against him", String(_book().other(slot, "own_factor")["st"]) == "home"
		and not (vm.owned[slot] as Dictionary).has("own_factor") and hb.global_position.distance_to(rail["stand"]) < 0.3 and _law().bounty(slot) == 0
		and _law().is_answered(slot, int(rec["event"])))


func _agent(key: String) -> ValleyResidents.Agent:
	return ValleyHorseDealings._residents(v).agent(key)


## Rides (is set down) before the owner's eyes when she is out of doors; false when she never came out.
func _before(hid: String, hours: Array) -> bool:
	var who := _agent(String(HorseStock.horse(hid)["owner"]))
	for h: int in hours:
		await _until(h)
		await _frames(30)
		if who.phase != ValleyResidents.PH_AT and who.phase != ValleyResidents.PH_WALK:
			continue
		for d: float in [4.0, -4.0, 6.0]:
			var at := who.pos + Vector3(sin(who.yaw), 0.0, cos(who.yaw)) * d
			vm.body(slot, hid).place(at, 0.0)
			await _frames(40)
			if bool(_book().other(slot, hid)["known"]):
				return true
	return bool(_book().other(slot, hid)["known"])


func _known() -> void:
	await _until(3)
	await _by("own_caravaner")
	await _key(&"interact")
	await _press("ride")
	var ev := int(hd.last_take["event"])
	_ok("KNOWN", "a second horse is taken in the night", vm.is_mounted(slot) and String(vm.riding[slot]) == "own_caravaner")
	var seen := await _before("own_caravaner", [12, 6, 18, 14])
	_ok("KNOWN", "her owner knows her under him", seen, hd.last_line)
	ValleyLawLife.pass_minutes(v, 60)
	await _frames(40)
	_ok("KNOWN", "within the hour the watch has it: horse theft on the sheet", _law().bounty(slot) > 0 and _law().charge_words(slot).contains("horse theft"),
		"%d, %s" % [_law().bounty(slot), _law().charge_words(slot)])
	vm.dismount(slot, true)
	await _frames(4)
	var id := v.session.deeds.person_by_key("tessa_road")
	var t := ValleyTalk.of(v)
	var r := t.talk_to(id)
	var menu: Array = (r.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m["id"]))
	_ok("KNOWN", "spoken to, she wants her horse back", menu.has("horse:give") and menu.has("horse:keep") and str(r["lines"]).contains("Crumb"), str(menu))
	_purse(5)
	var short := t.choose("horse:keep")
	_ok("KNOWN", "planted: he cannot keep her for coin he has not", str(short["lines"]).contains("With what") and String(_book().other(slot, "own_caravaner")["st"]) == "taken")
	t.choose("horse:give")
	_ok("KNOWN", "given back, the charge is lifted and she is home", String(_book().other(slot, "own_caravaner")["st"]) == "home" and _law().bounty(slot) == 0
		and _law().is_answered(slot, ev) and v.session.deeds.arrest_goal(slot).is_empty(), str(_law().open_charges(slot)))
	t.close()
	await _frames(4)


func _kept() -> void:
	await _until(3)
	if String(vm.riding.get(slot, "")) != "":
		vm.dismount(slot, true)
	await _by("own_caravaner")
	var before := hd.interact_candidates(v, vm.body(slot, "own_caravaner").global_position, Vector3.FORWARD).filter(func(c: Dictionary) -> bool: return c.get("horse", "") == "own_caravaner")
	_ok("KEPT", "planted: while she is Tessa's the key offers to untie her", before.size() == 1, str(before))
	hd.take(v, slot, "own_caravaner")
	vm.dismount(slot, true)
	await _frames(4)
	_purse(1000)
	var t := ValleyTalk.of(v)
	t.talk_to(v.session.deeds.person_by_key("tessa_road"))
	t.choose("horse:keep")
	t.close()
	await _frames(4)
	_ok("KEPT", "he pays and she is his", _law().purse(slot) == 1000 - hd.keep_price("own_caravaner") and String(vm.owned[slot]["own_caravaner"]) == "bought", str(_law().purse(slot)))
	var seq := int((v.session.deeds.log as Array).back()["seq"])
	var now := hd.interact_candidates(v, vm.body(slot, "own_caravaner").global_position, Vector3.FORWARD).filter(func(c: Dictionary) -> bool: return c.get("horse", "") == "own_caravaner")
	var r := hd.take(v, slot, "own_caravaner")
	_ok("KEPT", "nobody steals his own horse", now.is_empty() and not bool(r["ok"]) and int((v.session.deeds.log as Array).back()["seq"]) == seq
		and String(vm.owned[slot]["own_caravaner"]) == "bought", "%s %s" % [now, r])


func _hooded() -> void:
	await _until(3)
	await _by("own_knight")
	await _key(&"interact")
	await _press("ride")
	var law_life := ValleyLawLife.of(v)
	var at: Vector3 = law_life.places(v)["fence"]
	vm.body(slot, "own_knight").place(at + Vector3(0.0, 0.0, 3.0), 0.0)
	await _frames(4)
	vm.dismount(slot, true)
	LJ.stand(v, at + Vector3(1.0, 0.0, 0.0), at)
	await _frames(6)
	law_life.open_fence(v)
	await _frames(2)
	var quote := hd.fence_quote(v, slot, "own_knight")
	var p0 := _law().purse(slot)
	_ok("HOODED", "the hooded man would have her", LJ.card_ids(v).has("horse_sell:own_knight") and quote > 0, "%d" % quote)
	await _press("horse_sell:own_knight")
	_ok("HOODED", "he pays his cut and she is gone", _law().purse(slot) == p0 + quote and not (vm.owned[slot] as Dictionary).has("own_knight")
		and not vm.body(slot, "own_knight").visible and String(_book().other(slot, "own_knight")["st"]) == "sold", "%d + %d = %d" % [p0, quote, _law().purse(slot)])
	_book().st(slot)["others"]["own_knight"]["tick"] = ValleyHorseDealings._now(v) - 13 * 1440
	await _frames(40)
	_ok("HOODED", "after thirteen days her rail is still empty", not vm.body(slot, "own_knight").visible)
	_book().st(slot)["others"]["own_knight"]["tick"] = ValleyHorseDealings._now(v) - 14 * 1440
	await _frames(40)
	_ok("HOODED", "after a fortnight she stands there again", vm.body(slot, "own_knight").visible and String(_book().other(slot, "own_knight")["st"]) == "home")


func _buy_and_bags() -> void:
	await _until(9)
	_purse(1000)
	LJ.stand(v, vm.stable_anchor())
	await _frames(4)
	vm.open_stable_card(slot)
	await _frames(2)
	await _press("horse_sale")
	_ok("BUY", "the back paddock has its own card", LJ.card_ids(v).has("buy:sale_cob") and LJ.card_ids(v).has("buy:sale_runner"), str(LJ.card_ids(v)))
	await _press("buy:sale_cob")
	_ok("BUY", "the cob is his for her price and stands at the rail", vm.owns_horse(slot) and _law().purse(slot) == 1000 - 190
		and vm.body(slot, "sale_cob").mode == &"idle" and vm.active_horse(slot) == "sale_cob", str(_law().purse(slot)))
	await _by("sale_cob")
	_ok("BUY", "beside her the words name her", _words().contains("Barrel"), _words())
	vm.open_stable_card(slot)
	await _frames(2)
	await _press("horse_bags:sale_cob")
	_ok("BAGS", "saddlebags fitted for their price", _book().has_bags(slot, "sale_cob") and _law().purse(slot) == 1000 - 190 - 35)
	vm._card.dismiss()
	await _frames(2)
	v.session.surfaces.credit_goods(slot, &"grain", 200)
	v.session.purse.reconcile(slot)
	var led := _law().ledger(slot)
	var had := led.goods_count(slot, "grain")
	await _by("sale_cob", -0.9)
	_ok("BAGS", "behind the saddle the words are the bags'", _words().contains("saddlebags"), _words())
	await _key(&"interact")
	_ok("BAGS", "the key opens them", hd.card_kind() == "bags" and LJ.card_ids(v).has("put:grain"), str(LJ.card_ids(v)))
	await _press("put:grain")
	var inb := led.goods_count(slot, "grain", HorseBook.bag_id("sale_cob"))
	_ok("BAGS", "as much goes in as she carries, no more, and none is lost or made", inb > 0 and inb < had
		and hd.bag_kg(v, slot, "sale_cob") <= HorseStock.load_kg("sale_cob") + 0.001 and inb + led.goods_count(slot, "grain") == had
		and v.session.surfaces.goods_of(slot, &"grain") == had - inb, "%d of %d, %.1f kg" % [inb, had, hd.bag_kg(v, slot, "sale_cob")])
	var again := hd._bag_choice(v, slot, "sale_cob", "put:grain")
	_ok("BAGS", "planted: with full bags one more measure is refused", String(again.get("error", "")) == "full"
		and led.goods_count(slot, "grain", HorseBook.bag_id("sale_cob")) == inb)
	_ok("BAGS", "full bags tell on her wind", vm.body(slot, "sale_cob").laden > 0.95)
	hd.close_card()
	await _by("sale_cob")
	await _key(&"interact")
	_ok("BAGS", "at the shoulder the key mounts, as ever", vm.is_mounted(slot))
	await _key(&"interact")


func _save() -> void:
	await _until(2)
	await _by("own_factor")
	await _key(&"interact")
	await _press("ride")
	await _frames(30)
	var before := RealmRng.canonical_json(vm.capture_slot(slot)["goods"])
	var kg := hd.bag_kg(v, slot, "sale_cob")
	var sr: Dictionary = v.action_quick_save(true)
	await _frames(4)
	hd.give_back(v, slot, "own_factor", "tied")
	(_book().st(slot)["bags"] as Dictionary).clear()
	var lr: Dictionary = v.action_quick_load(true)
	var held0 := Time.get_ticks_msec()
	while v.world.is_held(v.player_actor) and Time.get_ticks_msec() - held0 < 90000:   # the open country holds him till the ground is live
		await physics_frame
	await _frames(40)
	vm = ValleyMounts.of(v)
	hd = ValleyHorseDealings.of(v)
	var after := RealmRng.canonical_json((vm.restored_echo[slot] as Dictionary).get("goods", {}))
	_ok("SAVE", "quick save, quick load: whose horse he sits on, his own, her bags", bool(sr.get("ok", false)) and bool(lr.get("ok", false)) and after == before, "%s | %s" % [before, after])
	_ok("SAVE", "he is in the saddle of the horse he took", String(vm.riding.get(slot, "")) == "own_factor", str(vm.riding))
	_ok("SAVE", "the bags hold what they held", absf(hd.bag_kg(v, slot, "sale_cob") - kg) < 0.001 and kg > 1.0, "%.2f" % kg)
	hd.give_back(v, slot, "own_factor", "tied")
	await _frames(4)


## A night in the town, far from her: the clock runs on to six.
func _night_away() -> void:
	LJ.stand(v, Vector3(-14.0, 0.0, -14.0))
	await _frames(4)
	await _until(6)
	await _frames(40)


## Left loose out of the town at seven in the evening.
func _leave_out(hid: String) -> Vector3:
	await _until(19)
	var spot := Vector3.INF
	for i in 80:
		var ang := float(i) * 0.7
		var p := Vector3(cos(ang), 0.0, sin(ang)) * (60.0 + float(i % 6) * 3.0)
		p.y = vm.terrain.ground_y(p.x, p.z)
		if p.distance_to(Vector3(-14.0, p.y, -14.0)) > 50.0 and v.world.is_walkable(p) and not vm.body(slot, hid).refuses_at(p, 0.0):
			spot = p
			break
	vm.show_horse(vm.body(slot, hid), true)
	vm.body(slot, hid).mode = &"idle"
	vm.body(slot, hid).place(spot, 0.0)
	return spot


func _lost() -> void:
	var b := _book()
	var hid := "sale_cob"
	hd.steal_chance = 1.0
	_ok("LOST", "the roads are lawless while the crag's captain has them", hd.lawless(v))
	vm.stall_again(slot, hid)                # she stood loose since the bags: this night would have been the thief's already
	await _until(19)
	b.st(slot)["sign_tick"] = ValleyHorseDealings._now(v)
	b.st(slot)["sign_horse"] = hid
	await _night_away()
	_ok("LOST", "a stabled horse is safe, however sure the thief", b.theft(slot).is_empty())
	b.st(slot)["sign_tick"] = -1
	await _leave_out(hid)
	await _night_away()
	_ok("LOST", "planted: without a sign she is not taken", b.theft(slot).is_empty() and int(b.st(slot)["sign_tick"]) < 0)
	await _leave_out(hid)
	await _by(hid, 0.2, 3.0)
	await _frames(40)
	_ok("LOST", "a stranger looks her over, and he sees it", int(b.st(slot)["sign_tick"]) >= 0 and hd.last_line.contains("Barrel"), hd.last_line)
	_ok("LOST", "Maud warns him too", hd.maud_warning(v, slot) != "")
	var stood := vm.body(slot, hid).global_position
	var kg := hd.bag_kg(v, slot, hid)
	await _night_away()
	var t := b.theft(slot)
	if not _ok("LOST", "in the morning she is gone, some way off, and still his", not t.is_empty() and vm.owns_horse(slot)
			and vm.body(slot, hid).global_position.distance_to(stood) > 60.0, str(t)):
		return
	_ok("LOST", "he cannot mount or open what he has not got", String(vm.can_mount(slot, hid)["error"]) == "stolen" and hd.open_bags(v, slot, hid).is_empty())
	LJ.stand(v, stood + Vector3(2.0, 0.0, 0.0), stood)
	await _frames(40)
	_ok("LOST", "where she stood he is told, and the prints can be read", bool(t["told"]) and _words().contains("hoofprints"), _words())
	await _key(&"interact")
	_ok("LOST", "the prints say which way and how far", hd.card_kind() == "tracks")
	await _press("leave")
	var den := vm.body(slot, hid).global_position
	LJ.stand(v, den + Vector3(40.0, 0.0, 0.0))
	await _frames(4)
	await _key(&"call_horse")
	_ok("LOST", "he whistles near her and she answers", hd.last_line.contains("answers"), hd.last_line)
	await _until(12)
	LJ.stand(v, den + Vector3(1.6, 0.0, 0.0), den)
	await _frames(6)
	_ok("LOST", "the man who has her can be spoken to", _words().contains("Barrel"), _words())
	await _key(&"interact")
	_ok("LOST", "his word alone is worth nothing", LJ.card_ids(v).has("word") and not LJ.press_card(v, "word"))
	await _press("leave")
	_ok("LOST", "Maud has heard, and will swear to her", str(vm.master_answer(slot, "gone")["lines"]).length() > 40 and bool(t["vouched"]))
	await _key(&"interact")
	await _press("word")
	_ok("LOST", "with her word he lets go of the rope: she is his, her bags as they were", b.theft(slot).is_empty()
		and absf(hd.bag_kg(v, slot, hid) - kg) < 0.001 and bool(vm.can_mount(slot, hid)["ok"]), "%s %.1f" % [vm.can_mount(slot, hid), kg])
	for way: String in ["pay", "quiet"]:
		hd.steal(v, slot, hid)
		await _until(12 if way == "pay" else 1)
		den = vm.body(slot, hid).global_position
		_purse(500)
		LJ.stand(v, den + Vector3(1.6, 0.0, 0.0), den)
		await _frames(6)
		await _key(&"interact")
		await _press(way)
		_ok("LOST", "had back: %s" % way, b.theft(slot).is_empty() and _law().purse(slot) == (500 - ValleyHorseDealings.den_price(hid) if way == "pay" else 500), str(_law().purse(slot)))
	hd.steal(v, slot, hid)
	den = vm.body(slot, hid).global_position
	await _until(12)
	LJ.stand(v, den + Vector3(1.6, 0.0, 0.0), den)
	await _frames(6)
	await _key(&"interact")
	await _press("force")
	var ce := v.combat_encounters
	var f: Dictionary = (ce.get(&"_targets_by_id") as Dictionary).get(hd._fight, {})
	_ok("LOST", "he draws steel: a man of flesh in the valley's own fight", not f.is_empty() and bool(f["alive"]))
	if not f.is_empty():
		f["alive"] = false
		await _frames(40)
	_ok("LOST", "with him down she is his again", b.theft(slot).is_empty() and hd._fight == "")
	hd.steal(v, slot, hid)
	b.theft(slot)["tick"] = ValleyHorseDealings._now(v) - 10 * 1440
	await _frames(40)
	_ok("LOST", "after ten days Maud has bought her back", bool(b.theft(slot).get("found", false)) and vm.body(slot, hid).mode == &"stabled")
	await _until(9)
	_purse(500)
	LJ.stand(v, vm.stable_anchor())
	vm.open_stable_card(slot)
	await _frames(2)
	await _press("horse_found")
	_ok("LOST", "and gives her up for what she gave", b.theft(slot).is_empty() and _law().purse(slot) == 500 - ValleyHorseDealings.found_price(hid)
		and LJ.card_ids(v).has("saddle:" + hid), str(LJ.card_ids(v)))
	vm._card.dismiss()
	await _frames(3)
