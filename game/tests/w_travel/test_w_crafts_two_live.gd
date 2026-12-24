extends SceneTree
## Cloud W: weaving and pottery at Belorgard's own loom and wheel (docs/cloud/w/reach/craft.md section 7; spec A112), played as
## QA plays: New Journey -> "A Merchant's Life" by clicks (seed 11), the body walked there, E, card rows clicked, F5 and F9.
##   CT0  the loom and the wheel stand in the town and E opens each one's card in the simple way: one making choice
##   CT1  the loom, simple: a hank of yarn bought, one press, and a cloak is in the ledger; its hours pass
##   CT2  he puts the cloak on off the card: it is on his body, in its own colour
##   CT3  standard: recipe, yarn and dye picked; dye plants and heavier yarn leave his goods once and it is worth more
##   CT4  by hand: threads kept taut, five straight passes, against five crooked ones: the careful piece pays, the rough one is
##        worth less than its stuff; planted: work whose care is not heard is caught by the same check
##   CT5  the weaver buys at the named price, no more than the day's three nor past the day's purse; planted: a buyer who
##        forgets both is caught
##   CT6  the wheel: no clay, no pot; clay bought, a pitcher thrown (a thing to drink from), sold to the potter
##   CT7  half a jar left on the wheel: F5, finished, F9, and it waits as it was with its clay paid once, the buyers' and the
##        hand's state with it; a save from before the loom opens
##   godot --headless --path game --script res://tests/w_travel/test_w_crafts_two_live.gd
const QP := preload("res://tests/qa/qa_play_common.gd")

var p: QP
var pts := {}
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_passed += int(good)
	_failed += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(700)])


func _sc() -> StationCraft:
	return StationCraft.of(p.v.session)


func _has(id: String) -> int:
	if ValleySurfaces.BASE_PRICES.has(StringName(id)):
		return p.v.session.surfaces.goods_of(p.v.local_slot, StringName(id))
	return StationCraft.flora_count(p.v.session, p.v.local_slot, id)


func _items() -> Array:
	return p.v.session.m9_world.item_ledger.list_items(p.v.local_slot)


func _item(r: Dictionary) -> ItemModel:
	return p.v.session.m9_world.item_ledger.get_item(p.v.local_slot, int(r.get("item_id", 0)))


func _row(id: String) -> Dictionary:
	for ch: Dictionary in p.read_card().get("choices", []):
		if String(ch.id) == id:
			return ch
	return {}


## Walks up to a station and presses E.
func _at(station: String) -> bool:
	await p.close_all()
	await p.go_to_point(pts[station])
	await p.press(&"interact")
	await p.frames(4)
	return p.card_open() and ValleyCraftStations.of(p.v).open_station == station


## Clicks the row `id` and gives back what the command answered ({} when there is no such row or it is off).
func _click(id: String) -> Dictionary:
	if not bool(_row(id).get("on", false)):
		return {}
	ValleyCraftStations.of(p.v).last_result = {}
	p._press_on(p.card(), id)
	await p.frames(6)
	return ValleyCraftStations.of(p.v).last_result


## Clicks a picker until the card's row says `label`.
func _pick(what: String, label: String) -> bool:
	for _i in 6:
		if String(_row("cycle:" + what).get("text", "")).contains(label):
			return true
		await _click("cycle:" + what)
	return false


## Buys the keeper's lots until he has `n` of `id`.
func _stock(id: String, n: int) -> bool:
	while _has(id) < n:
		if not bool((await _click("buy")).get("ok", false)):
			return false
	return true


func _gauge(station: String) -> String:
	for f: Dictionary in ValleyCraftStations.of(p.v).facts(station):
		if String(f["k"]) == StationCraft.town_word(station, "gauge"):
			return String(f["v"])
	return ""


## `n` passes by hand: with the measure brought between its marks first, as the card's own words say, or as it comes.
func _passes(station: String, n: int, well: bool) -> void:
	for _i in n:
		for _k in 12:
			if not well or _gauge(station).ends_with(StationCraft.town_word(station, "in")):
				break
			await _click("deep:up" if _gauge(station).ends_with(StationCraft.town_word(station, "low")) else "deep:down")
		await _click("deep:act")


func _by_hand(station: String, well: bool) -> Dictionary:
	var begun := await _click("deep:begin")
	if not bool(begun.get("ok", false)):
		return begun
	await _passes(station, 5, well)
	return await _click("deep:finish")


static func _hears(good: Dictionary, bad: Dictionary) -> bool:
	return int(good.get("fair_cp", 0)) > int(good.get("cost_cp", 1 << 30)) and int(bad.get("fair_cp", 1 << 30)) < int(bad.get("cost_cp", 0))


static func _bounded(prices: Array, purse: int) -> bool:
	return prices.size() <= StationCraft.SALES_PER_DAY and int(prices.reduce(func(a: int, b: int) -> int: return a + b, 0)) <= purse


func _run() -> void:
	p = QP.new(self, "craftstwo")
	var b: Dictionary = await p.boot("trade")
	if not bool(b.get("ok", false)):
		_ok("CT0", false, "A Merchant's Life begins", b)
		quit(1)
		return
	await p.frames(30)
	p.v.enable_autosave = false
	await p.sleep_flagon()
	await p.survey("crafts")
	for st: String in ["loom", "wheel"]:
		var found: Array = p.find([{"loom": "prop:weavers_loom", "wheel": "prop:potters_yard"}[st]])
		if found.is_empty():
			_ok("CT0", false, "the %s is found on foot" % st, ValleyGroundedProps.of(p.v).placed.keys())
			_finish()
			return
		pts[st] = found[0]
		var opened := await _at(st)
		_ok("CT0", opened and not _row("make").is_empty() and _row("cycle:recipe").is_empty() and _row("deep:begin").is_empty(), "E at the %s: \"%s\", one making choice" % [st, found[0].prompt],
			"%s: %s" % [found[0].at, p.read_card()])
	var dl: Object = p.v.session.get(&"deeds")
	var store: PersonStore = dl.call(&"ensure")
	var ctx: Dictionary = load("res://dialogue/dialogue_context.gd").bark_ctx(store, store.person_by_key(&"vela_loom"), 0)
	var said: Array = range(8).map(func(k: int) -> String: return String(dl.get(&"dialogue").grammar.realise("self.role", ctx, k)))
	_ok("CT0", said.any(func(x: String) -> bool: return x.contains("loom")), "the town's weaver speaks of her loom when asked about herself", said)
	await _weave()
	await _wheel()
	_finish()


func _weave() -> void:
	var slot := p.v.local_slot
	await _at("loom")
	var had := _has("cloth")
	var c0 := p.purse()
	var lot := await _click("buy")
	_ok("CT1", _has("cloth") == had + 1 and _has("herbs") >= 1 and p.purse() == c0 - int(lot.get("price_cp", 0)) and p.purse() < c0, "the weaver sells him yarn and dye plants out of his purse", lot)
	var n0 := _items().size()
	var cloth := _has("cloth")
	var t0 := p.fine_tick()
	var made := await _click("make")
	var it := _item(made)
	_ok("CT1", it != null and it.base_id == "clo.cloak" and _items().size() == n0 + 1 and _has("cloth") == cloth - 1 and it.craft_profile.has("w_station"), "one press weaves a cloak out of a hank", made)
	_ok("CT1", p.fine_tick() - t0 >= 170 and String(p.read_card().get("notice", "")).contains("3 hours"), "three hours have gone by and the card says so", "%d min; %s" % [p.fine_tick() - t0, p.read_card().get("notice", "")])
	if it == null:
		return
	await _click("wear")
	var gear := PlayerGear.of(p.v.session, slot)
	var on := gear.worn("cloak:cloak")
	_ok("CT2", on == it and String(WornLook.kit_of(gear).get("over_group", "")) == "gear_undyed" and _row("wear").is_empty(), "he puts it on: it is on his back, undyed", ValleyCraftStations.of(p.v).last_line)

	# ---- standard
	await _click("mode:standard")
	var picked := await _pick("recipe", "tunic") and await _pick("material", "wool") and await _pick("process", "blue")
	await _stock("cloth", 2)
	await _stock("herbs", 2)
	cloth = _has("cloth")
	var herbs := _has("herbs")
	var blue := await _click("make")
	var bit := _item(blue)
	_ok("CT3", picked and bit != null and bit.base_id == "clo.tunic" and String(bit.craft_profile.get("dye_id", "")) == "woad" and String(bit.parts.get("fiber", "")) == "sheep_wool", "he picks a tunic, heavy wool and blue, and that is what comes off", bit.display_name if bit != null else blue)
	_ok("CT3", _has("cloth") == cloth - 2 and _has("herbs") == herbs - 2, "yarn and dye plants leave his goods once", "cloth %d->%d herbs %d->%d" % [cloth, _has("cloth"), herbs, _has("herbs")])
	await _pick("material", "flax")
	await _pick("process", "undyed")
	await _stock("cloth", 1)
	var plain := await _click("make")
	_ok("CT3", int(blue.get("fair_cp", 0)) > int(plain.get("fair_cp", 1 << 30)), "wool and dye are worth more than bare flax", "%s and %s" % [blue.get("fair_cp"), plain.get("fair_cp")])
	await p.sleep_flagon()

	# ---- by hand, well and badly
	await _at("loom")
	await _click("mode:deep")
	await _stock("cloth", 3)
	var good := await _by_hand("loom", true)
	var bad := await _by_hand("loom", false)
	_ok("CT4", _hears(good, bad), "straight cloth is worth more than its yarn, crooked cloth less", "%s / %s" % [good, bad])
	var pay: Dictionary = StationCraft.town_doc()["pay"]
	var kept := pay.duplicate()
	pay["q_lo"] = 0.0
	pay["q_hi"] = 0.01
	var deaf := await _by_hand("loom", false)
	pay.merge(kept, true)
	_ok("CT4", bool(deaf.get("ok", false)) and not _hears(good, deaf), "PLANTED: work whose care nobody hears is caught", "%s of %s" % [deaf.get("fair_cp"), deaf.get("cost_cp")])

	# ---- the weaver buys
	var prices: Array = []
	for _i in 6:
		var ask := String(_row("sell").get("text", ""))
		var coin := p.purse()
		var sold := await _click("sell")
		if not bool(sold.get("ok", false)):
			break
		prices.append(p.purse() - coin)
		if prices.size() == 1:
			_ok("CT5", p.purse() - coin == int(sold["price_cp"]) and ask.contains(VoiceWords.money(int(sold["price_cp"]))) and _item({"item_id": sold["sold_item_id"]}) == null, "sold for the price named, the coin in his purse and the piece gone", ask)
	var purse := _sc().buyer_purse(p.v.session, "loom")
	var refused: Dictionary = p.v.session.submit_sim_command(slot, &"station_sell", {"station": "loom"}).get("result", {})
	_ok("CT5", prices.size() >= 1 and _bounded(prices, purse) and String(refused.get("error", "")) in ["day cap", "buyer purse"], "he stops at three a day or an empty purse", "%s of %d; %s" % [prices, purse, refused.get("error")])
	StationCraft.planted_loose_cap = true
	for _i in 4:
		var over: Dictionary = p.v.session.submit_sim_command(slot, &"station_sell", {"station": "loom"}).get("result", {})
		if bool(over.get("ok", false)):
			prices.append(int(over["price_cp"]))
	StationCraft.planted_loose_cap = false
	_ok("CT5", not _bounded(prices, purse), "PLANTED: a buyer who forgets the day's count and his purse is caught", prices)


func _wheel() -> void:
	var slot := p.v.local_slot
	var sess := p.v.session
	await _at("wheel")
	await _click("mode:simple")
	_ok("CT6", _has("clay") == 0 and not bool(_row("make").get("on", true)), "without clay there is no pot to throw", _row("make"))
	await _stock("clay", 2)
	await _stock("timber", 1)
	var clay := _has("clay")
	var wood := _has("timber")
	var pot := await _click("make")
	var it := _item(pot)
	_ok("CT6", it != null and it.template_kind == "pottery" and _has("clay") == clay - 2 and _has("timber") == wood - 1, "clay and a sack of charcoal make a pitcher", pot)
	_ok("CT6", it != null and GearCatalog.use_of(it) == "drink" and bool(PlayerGear.of(sess, slot).use_item(it.item_id).get("ok", false)), "it is a thing to drink from")
	var coin := p.purse()
	var sold := await _click("sell")
	_ok("CT6", bool(sold.get("ok", false)) and p.purse() == coin + int(sold.get("price_cp", 0)), "the potter buys it", sold)

	# ---- half a jar, saved
	await _click("mode:deep")
	var picked := await _pick("recipe", "jar")
	await _stock("clay", 3)
	await _stock("timber", 1)
	clay = _has("clay")
	var begun := await _click("deep:begin")
	await _passes("wheel", 2, true)
	var left := _sc().deep_state(slot)
	var skill := _sc().skill_of(slot, "wheel")
	var glut := int(_sc().buyer_state(sess, slot, "wheel")["glut"])
	await p.close_all()
	p.v.quick_save_base = OS.get_user_data_dir().path_join("w_crafts_two.rlmsav")
	await p.press(&"quick_save")
	await p.frames(4)
	await _at("wheel")
	await _passes("wheel", 3, true)
	var first := await _click("deep:finish")
	await p.close_all()
	await p.press(&"quick_load")
	await p.frames(20)
	await _at("wheel")
	var back := _sc().deep_state(slot)
	_ok("CT7", picked and bool(begun.get("ok", false)) and bool(first.get("ok", false)) and int(back.get("good_stirs", -1)) == 2 and back == left and _has("clay") == clay - 3, "loaded, half a jar waits on the wheel as he left it, its clay paid once", back)
	_ok("CT7", _sc().skill_of(slot, "wheel") == skill and int(_sc().buyer_state(sess, slot, "wheel")["glut"]) == glut and glut == 1, "his hand and the potter's full shelf are as they were", "hand %d, glut %d" % [skill, glut])
	var pots := func() -> int: return _items().filter(func(x: ItemModel) -> bool: return x.template_kind == "pottery").size()
	var had: int = pots.call()
	await _passes("wheel", 3, true)
	var again := await _click("deep:finish")
	_ok("CT7", bool(again.get("ok", false)) and int(pots.call()) == had + 1 and _sc().deep_state(slot).is_empty(), "and is finished", again)
	var old := _sc().slot_to_dict(slot)
	for k: String in ["skill", "made", "sales", "bought"]:
		for st: String in ["loom", "wheel"]:
			(old[k] as Dictionary).erase(st)
	var fresh := StationCraft.new()
	_ok("CT7", fresh.slot_from_dict(slot, old) == "" and fresh.skill_of(slot, "loom") == StationCraft.SKILL_START, "a save from before the loom opens")


func _finish() -> void:
	print("W CRAFTS TWO: %d passed, %d failed" % [_passed, _failed])
	if p != null and p.launcher != null and is_instance_valid(p.launcher):
		p.launcher.queue_free()
	await process_frame
	quit(1 if _failed > 0 else 0)
