extends SceneTree
## Cloud SK magic, spec G124 (docs/cloud/sk/reach/magic_tutors.md): a school learned from a person, from a book and as a
## story's pay, in the walked valley from New Journey (hybrid), by keys, talk rows, pack and card buttons.
## Helps, said here: Elements and Mysteries are put to 0, and to 5 once a beginner has been refused; the purse to 200; six herbs are put
## in the pack as gathered; the hour is moved on (pass_minutes, the clock every wait uses) until the tutor is out of doors;
## how the tutor regards him is set where a check is about regard; who is dead is said to the town's people store.
##   MT0  the table teaches no school and says who does, and where the day has them
##   MT1  the tutor is a person met in talk: the row is there, the card opens, a beginner is refused in words
##   MT2  a lesson costs what the regard makes it: 40 to a stranger, 20 to a friend, and nothing is taught to one disliked,
##        nor to one the watch wants, nor to a hand that did rot today; Cold is learned for coin and an hour
##        MT2c: what takes half an hour adds up: the Chronicle and the sky stay together
##   MT3  Earth is not for strangers; six herbs are a favour: they go, the regard warms, Earth is taught for no coin
##   MT4  a grave in the barrow, a chest and the market can hold a tome; one from the barrow's hoard is in the pack
##   MT5  it is read from the pack by its button: too hard, then not in the dark below, then read: the shape known, three
##        hours gone, the book still there; an honest one sells, one from a grave is another's
##   MT6  quick save and load keep the favour, the regard, what was learned and the book
##   MT7  when the tutor is dead the next one teaches; when all are, nobody does
##   MT8  the story of the guilds, taken up by its own meetings, pays with a book as a choice beside the coin; that very
##        book is read from the pack and teaches its shape
##   MT9  in a week when the market has a tome (the days are waited out) it is bought over the stall's own card and boards,
##        put on a quick key from the pack and read by that key, laid down and taken up again, and sold back at the stall
## Planted: SK_MAGIC_FAULT (sk_magic_journey.gd), e.g. tutor.favour.gives=0 fails MT3, tutor.refuse_below=-1000 fails MT2,
## schools.earth.regard fails MT3, tomes.tome_mantle fails MT8, schools.cold.at="table" fails MT0,
## tomes.tome_sigil.level=9 fails MT9b.
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_tutor.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley
var slot := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	var d := str(detail)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + d.left(700) + "]") if d != "" else ""])


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("sk_magic_tutor: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 19 else 0)


func _c() -> SpellCraft:
	return ValleyMagicLife.craft(v)


func _ml() -> ValleyMagicLife:
	return ValleyMagicLife.of(v)


func _store() -> PersonStore:
	return v.session.deeds.ensure() as PersonStore


func _regard(id: int, to: int) -> void:
	_store().set_rel(id, ValleyTalk.of(v)._player_person(), to, 20, 0)


func _row(id: String) -> Dictionary:
	return _pick(_spec(), id)


func _run() -> void:
	J.plant()
	var j: Dictionary = await J.begin(self, "sk_magic_tutor")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("MT0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	await J.frames(self, 10)
	slot = v.local_slot
	var only := OS.get_environment("SK_TUTOR_ONLY")      # one part by itself, while working on it (then it cannot pass)
	for part: String in ["_person", "_favour", "_tome", "_saved", "_dead", "_story", "_stall"]:
		if only == "" or part in only.split(","):
			await call(part)
	await _end(j)


func _person() -> void:
	var c := _c()
	var opened := await J.open_place(self, v, "table")
	var ids := LJ.card_ids(v)
	var tells := str(_spec().get("facts", []))
	_ml().close_card()
	var who := ValleyMagicLife.tutor_of(v)
	_gate("MT0", opened and not Array(ids).any(func(s: String) -> bool: return s.begins_with("learn:schools")) and Array(ids).has("learn:forms:cone")
		and tells.contains(String(who.get("name", "?"))), "the table teaches shapes and says who teaches the schools", "%s %s" % [ids, tells.right(200)])

	v.session.surfaces.credit_coin(slot, 200 - c.coin(slot))
	v.session.purse.reconcile(slot)
	SkillBook.of(v.session).seed_slot(slot, {"levels": {"elements": 0, "mysteries": 0}})
	_regard(int(who["id"]), 0)
	var asked := await J.ask_tutor(self, v)
	var cold := _row("learn:schools:cold")
	var shut := not await J.click(self, v, "learn:schools:cold")
	_gate("MT1", asked and shut and not cold.is_empty() and not bool(cold["enabled"]) and String(cold["hint"]).contains("practice") and not c.knows(slot, "schools", "cold"),
		"%s is met in talk and refuses a beginner, saying why" % who["name"], cold)
	_ml().close_card()

	SkillBook.of(v.session).seed_slot(slot, {"levels": {"elements": 5, "mysteries": 5}})
	var said := {}
	for at: Array in [["friend", 400], ["stranger", 0], ["disliked", -400]]:
		_regard(int(who["id"]), int(at[1]))
		_ml().open_place(v)
		said[at[0]] = {"row": _row("learn:schools:cold"), "price": int(c.check(slot, "schools", "cold", "tutor", ValleyMagicLife.terms_of(v, who))["price_cp"]),
			"body": String(_spec().get("body", ""))}
		_ml().close_card()
	_regard(int(who["id"]), 0)
	c.note_rot(slot)
	var rot := String(ValleyMagicLife.terms_of(v, who)["refuses"])
	c._st(slot)["rot_day"] = -1
	_gate("MT2a", int(said.friend.price) == 20 and int(said.stranger.price) == 40 and bool(said.friend.row.enabled) and bool(said.stranger.row.enabled)
		and not bool(said.disliked.row.enabled) and String(said.disliked.body).begins_with("\"No.") and said.friend.body != said.stranger.body and rot == "rot_today"
		and String(c.tutor_terms(slot, 0, true)["refuses"]) == "wanted", "the price follows the regard, and some are refused in words", said)

	_regard(int(who["id"]), 0)
	var coin0 := c.coin(slot)
	var t0 := c.now_tick()
	asked = await J.ask_tutor(self, v)
	t0 = c.now_tick()
	var took := await J.click(self, v, "learn:schools:cold")
	await J.frames(self, 3)
	_gate("MT2b", asked and took and c.knows(slot, "schools", "cold") and c.coin(slot) == coin0 - 40 and c.now_tick() - t0 >= 50, "Cold is learned of a person for coin and an hour",
		"coin %d -> %d, %d minutes, '%s'" % [coin0, c.coin(slot), c.now_tick() - t0, _ml().last_line])
	t0 = c.now_tick()
	for _i in 4:
		ValleyLawLife.pass_minutes(v, 30)
	await J.frames(self, 4)                        # (the people's clock is read once a frame)
	var apart := posmod(ValleyLawLife.of(v).minute_of_day(v) - c.now_tick() % 1440, 1440)
	_gate("MT2c", c.now_tick() - t0 >= 60 and apart < 60, "half an hour four times (a spell written, Rot learned) is two hours for the town too, not for the sky alone", "%d minutes, the sky %d ahead" % [c.now_tick() - t0, apart])


func _favour() -> void:
	var c := _c()
	var who := ValleyMagicLife.tutor_of(v)
	_regard(int(who["id"]), 0)
	await J.ask_tutor(self, v)
	var no := _row("learn:schools:earth")
	var short := _row("favour")
	_ml().close_card()
	StationCraft.add_flora(v.session, slot, "herbs", 6)
	var coin0 := c.coin(slot)
	await J.ask_tutor(self, v)
	var gave := await J.click(self, v, "favour")
	var left := StationCraft.flora_count(v.session, slot, "herbs")
	var warm := _store().opinion(int(who["id"]), ValleyTalk.of(v)._player_person())
	var owed := c.owed(slot)
	var again := _row("favour")
	var took := await J.click(self, v, "learn:schools:earth")
	_gate("MT3", not bool(no.get("enabled", true)) and String(no.get("hint", "")).contains("good turn") and not bool(short.get("enabled", true)) and gave and left == 0
		and warm >= 60 and owed == 1 and not bool(again.get("enabled", true)) and took and c.knows(slot, "schools", "earth") and c.owed(slot) == 0 and c.coin(slot) == coin0,
		"Earth is not for strangers; a favour opens it and pays for it", "'%s' gave %s left %d regard %d owed %d took %s" % [no.get("hint", ""), gave, left, warm, owed, took])


## The pack by its key, the thing chosen, its own button pressed. {opened, verb, card}
func _use_from_pack(iid: int) -> Dictionary:
	await J.press(self, &"open_inventory")
	await J.frames(self, 12)
	var inv := v.hud_orchestrator.screens_host.inventory_screen as InventoryScreen
	var out := {"opened": inv != null and inv.is_visible_in_tree(), "verb": "", "card": false}
	if inv == null:
		return out
	inv.select_item(iid)
	await J.frames(self, 3)
	var b := inv.find_child("EquipActionButton", true, false) as Button
	if b != null:
		out["verb"] = b.text
		b.pressed.emit()
		await J.frames(self, 6)
	out["held"] = v.hud_orchestrator.get_active_suppression_reasons()
	out["card"] = _ml().card() != null and _ml().step() == "tome"
	return out


func _tomes() -> Array[ItemModel]:
	var out: Array[ItemModel] = []
	for it: ItemModel in v.valley_gear.gear.ledger.list_items(slot):
		if it.base_id.begins_with("kit.tome_"):
			out.append(it)
	return out


## A tome as the world's own tables make it.
func _tome() -> void:
	var c := _c()
	var led := v.valley_gear.gear.ledger
	var seen := {"market": 0, "chest": 0}
	for n in 400:
		for e: Dictionary in ItemSources.shop_plan("market", 7, n, v.session.world_seed, 400):
			seen["market"] += 1 if String(e["base"]).begins_with("tome_") else 0
		for e: Dictionary in ItemSources.chest_plan(2, n, v.session.world_seed)["plan"]:
			seen["chest"] += 1 if String(e["base"]).begins_with("tome_") else 0
	var barrow := v.world.dungeon_bestiary
	var ctx := GearMaker.context(v.session, 0)
	var from: Dictionary = {}
	for o: Dictionary in barrow.occupants:
		var hoard := String(o.hoard) if String(o.hoard) != "" else "victims_pile"
		var r := LootRoller.roll_hoard(led.data, hoard, barrow.world_seed, 0x3B00 + int(o.uid), "underdeep", "Hollowbone Barrow", 300, 0, {})
		for it: ItemModel in r.get("items", []):
			var real := ItemSources.real_thing(it, led.data, hoard, ctx)
			print("barrow %s %s: %s -> %s" % [o.id, hoard, it.base_id, real.base_id])
			if real.base_id.begins_with("kit.tome_") and from.is_empty():
				from = o
	_gate("MT4a", int(seen.market) >= 20 and int(seen.market) <= 200 and int(seen.chest) > 20, "in 400 weeks a stall has a tome now and then; of 400 deep chests some hold one", seen)
	if not from.is_empty():
		ValleyEconomyBinding.of(v)._wire_barrow()
		barrow._damage_occupant(from, 1e6, "crush", slot, Vector3.FORWARD, 0, "test")
	await J.frames(self, 4)
	var got := _tomes()
	_gate("MT4b", got.size() >= 1, "one of the barrow's dead had a tome in his grave goods, and it is in the pack", "%s: %s" % [from.get("id", "nobody"), got.map(func(i: ItemModel) -> String: return i.display_name)])
	if got.is_empty():
		return
	var it := got[0]
	var id := it.base_id.trim_prefix("kit.")
	var row := SpellCraft.tome(id)
	var kind := String(row["kind"])
	SkillBook.of(v.session).seed_slot(slot, {"levels": {"elements": 0, "mysteries": 0}})
	(c._st(slot)[kind] as Array).erase(String(row["id"]))
	var hard := await _use_from_pack(it.item_id)
	var shut := _row("read")
	_ml().close_card()
	SkillBook.of(v.session).seed_slot(slot, {"levels": {"elements": 5, "mysteries": 5}})
	v._in_dungeon = true
	_ml()._show_tome(v)
	var dark := _row("read")
	_ml().close_card()
	v._in_dungeon = false
	var coin0 := c.coin(slot)
	var use := await _use_from_pack(it.item_id)
	var page := str((_spec().get("facts", []) as Array))
	var t0 := c.now_tick()
	var read := await J.click(self, v, "read")
	await J.frames(self, 3)
	_gate("MT5a", bool(hard.card) and not bool(shut.get("enabled", true)) and String(shut.get("hint", "")).contains("practice") and not bool(dark.get("enabled", true))
		and String(dark.get("hint", "")).contains("dark"), "a page too hard for him, or read in the dark below, teaches nothing and says so", [hard, shut.get("hint", ""), dark.get("hint", "")])
	_gate("MT5b", bool(use.opened) and String(use.verb) == "Read it" and bool(use.card) and page.contains("It teaches") and read and c.knows(slot, kind, String(row["id"]))
		and c.now_tick() - t0 >= int(row["minutes"]) - 10 and c.coin(slot) == coin0 and led.get_item(slot, it.item_id) != null,
		"%s is read from the pack: the page says what it teaches, the hours go, the book stays" % it.display_name, [use, page, c.now_tick() - t0, _ml().last_line])
	var shop := ItemTrade.open(v.session, slot, "market")
	var mine := led.get_item(slot, c.give_thing(slot, id))
	var marked := shop.refuses(it)
	coin0 = c.coin(slot)
	var sold := shop.sell(mine.item_id)
	_gate("MT5c", marked.contains("mark") and bool(sold.get("ok", false)) and c.coin(slot) > coin0 and led.get_item(slot, mine.item_id) == null and GearCatalog.quickable(it),
		"the stall buys an honest one, and will not have one out of a grave: it is another's", "'%s' %s" % [marked, sold])


func _spec() -> Dictionary:
	var c: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	return c.get(&"_spec") if c != null and bool(c.call(&"is_open")) else {}


func _saved() -> void:
	var c := _c()
	var who := ValleyMagicLife.tutor_of(v)
	c._st(slot)["favour_day"] = -1
	StationCraft.add_flora(v.session, slot, "herbs", 6)
	_regard(int(who["id"]), 100)
	await J.ask_tutor(self, v)
	var before := _store().opinion(int(who["id"]), ValleyTalk.of(v)._player_person())     # (days of waiting cool a regard a little)
	if ValleyMagicLife.of(v).card() == null:      # nothing left to ask for: the row is gone, the favour is not
		_ml()._favour(v)
	else:
		await J.click(self, v, "favour")
	_ml().close_card()
	var was := {"owed": c.owed(slot), "open": c.favour_open(slot), "cold": c.knows(slot, "schools", "cold"), "earth": c.knows(slot, "schools", "earth"),
		"tomes": _tomes().size(), "regard": _store().opinion(int(who["id"]), ValleyTalk.of(v)._player_person())}
	await J.press(self, &"quick_save")
	await J.frames(self, 30)
	c.from_dict(slot, {})
	_regard(int(who["id"]), -300)
	for it: ItemModel in _tomes():
		v.valley_gear.gear.ledger.remove_item(slot, it.item_id)
	await J.press(self, &"quick_load")
	await J.frames(self, 60)
	c = _c()
	who = ValleyMagicLife.tutor_of(v)
	var now := {"owed": c.owed(slot), "open": c.favour_open(slot), "cold": c.knows(slot, "schools", "cold"), "earth": c.knows(slot, "schools", "earth"),
		"tomes": _tomes().size(), "regard": _store().opinion(int(who["id"]), ValleyTalk.of(v)._player_person())}
	_gate("MT6", was == now and int(was.owed) == 1 and not bool(was.open) and bool(was.cold) and int(was.tomes) >= 1 and int(was.regard) == before + 80,
		"quick save and load keep the favour, the regard, the schools and the book", "%s -> %s" % [was, now])


func _dead() -> void:
	var st := _store()
	var first := ValleyMagicLife.tutor_of(v)
	st.persons[int(first["id"])].flags = int(st.persons[int(first["id"])].flags) & ~PersonStore.E.P_ALIVE
	var second := ValleyMagicLife.tutor_of(v)
	(_c()._st(slot)["schools"] as Array).erase("cold")
	var asked := await J.ask_tutor(self, v)
	var by := String(_spec().get("title", ""))
	_ml().close_card()
	st.persons[int(second["id"])].flags = int(st.persons[int(second["id"])].flags) & ~PersonStore.E.P_ALIVE
	var none := ValleyMagicLife.tutor_of(v)
	var line := ValleyMagicLife.tutor_line(v, _c())
	_gate("MT7", first.key == "edyth_barrow" and second.key == "odile_vane" and asked and by == String(second["name"]) and none.is_empty() and line.contains("nobody"),
		"the next one teaches when the first is dead, and nobody when both are", "%s, %s, '%s'" % [first.name, by, line])
	for t: Dictionary in [first, second]:
		st.persons[int(t["id"])].flags = int(st.persons[int(t["id"])].flags) | PersonStore.E.P_ALIVE


## Leads are turned down by their own cards until the guilds' comes, then its meetings are walked to the guild master's.
func _story() -> void:
	var e := StoryEngine.of(v.session)
	var trail: Array[String] = []
	var no := {"past": "refuse"}
	var go := {"g1": "ask", "g2": "look", "g3": "work_book"}
	var before := _tomes().size()
	var coin := {"id": "", "text": ""}
	var c := _c()
	var purse0 := 0
	for _i in 40:
		var ms := e.meetings(slot)
		var m: Dictionary = {}
		for x: Dictionary in ms:
			if m.is_empty() or String(x["line"]) == "guilds":
				m = x
		if m.is_empty():
			ValleyLawLife.pass_minutes(v, 720)
			await J.frames(self, 80)
			continue
		if not await _meet(String(m["at"]), String(m["line"])):
			trail.append("no card at %s for %s" % [m["at"], m["line"]])
			ValleyLawLife.pass_minutes(v, 60)
			await J.frames(self, 80)
			continue
		var stage := String(m["stage"])
		var pick := String(go.get(stage, "")) if String(m["line"]) == "guilds" else String(no.get(String(m["line"]), "no"))
		if stage == "g3":
			coin = _pick(_spec(), "work")
			purse0 = c.coin(slot)
		var ok := LJ.press_card(v, pick)
		await J.frames(self, 3)
		LJ.press_card(v, "close")
		await J.frames(self, 80)
		trail.append("%s/%s:%s %s" % [m["line"], stage, pick, ok])
		if stage == "g3":
			break
	var got := _tomes()
	var run := e.run_of(slot, "guilds")
	_gate("MT8", not coin.is_empty() and got.size() == before + 1 and got.any(func(i: ItemModel) -> bool: return i.base_id == "kit.tome_mantle") and String(run.get("stage", "")) == "g4"
		and c.coin(slot) == purse0, "the guild master's work is paid with a book, a choice beside the coin", "%s; %d -> %d tomes, coin choice '%s'" % [trail, before, got.size(), coin.get("text", "")])
	var paid := got.filter(func(i: ItemModel) -> bool: return i.base_id == "kit.tome_mantle")
	if paid.is_empty():
		return
	_practised("forms", "aura")
	var use := await _use_from_pack((paid[0] as ItemModel).item_id)
	var read := await J.click(self, v, "read")
	await J.frames(self, 3)
	_gate("MT8b", bool(use.card) and read and c.knows(slot, "forms", "aura") and _tomes().size() == got.size(), "the book the story paid with is read from the pack and teaches the mantle", [use, _ml().last_line])


## A little practice, and a shape or school forgotten again: what a book is to teach.
func _practised(kind: String, id: String) -> void:
	SkillBook.of(v.session).seed_slot(slot, {"levels": {"elements": 5, "mysteries": 5}})
	(_c()._st(slot)[kind] as Array).erase(id)


## A stall's boards by E and "wares", at whichever stall front is kept now. Null when none is.
func _boards(want := "") -> ExchangeWindow:
	var dp := v._deeds_presenter()
	var places: Object = v.ai_director.residents.get(&"places")
	for i in int(places.call(&"anchor_count", "market", "stall_front")):
		await LJ.walk_to(self, v, dp.stall_front_at(i, v.player_actor.global_position.y), 0.3)
		for _k in 4:                              # weeks have gone by: a notice or a card that waited for him is read and closed first
			if LJ.card_ids(v).is_empty():
				break
			print("a card before the stall: '%s' %s" % [_spec().get("title", ""), LJ.card_ids(v)])
			if not LJ.press_card(v, "close"):
				break
			await J.frames(self, 6)
		await J.press(self, &"interact")
		await J.frames(self, 5)
		print("stall %d: '%s' says '%s', minute %d, '%s', cards %s, held %s, input %s, window %s, pause %s" % [i, _spec().get("title", ""), String(_spec().get("body", "")).left(120), ValleyLawLife.of(v).minute_of_day(v), v.interact_prompt(), LJ.card_ids(v),
			v.hud_orchestrator.get_active_suppression_reasons(), v.player_ctrl.input_enabled, v.valley_gear.is_exchange_open(), v.pause_menu.visible])
		if LJ.card_ids(v).has("wares"):
			LJ.press_card(v, "wares")
			await J.frames(self, 5)
			if want != "" and v.valley_gear.is_exchange_open() and not v.valley_gear._exchange.their_things().any(func(t: ItemModel) -> bool: return t.base_id.begins_with(want)):
				await _shut(v.valley_gear._exchange)          # each stall has its own wares: on to the next
				continue
			return v.valley_gear._exchange if v.valley_gear.is_exchange_open() else null
		if ValleyTalk.of(v).is_open():            # somebody stands before the stall and has the key
			ValleyTalk.of(v).close()
			await J.frames(self, 3)
		if not LJ.card_ids(v).is_empty():
			dp.close_card()
			await J.frames(self, 3)
	return null


## On the boards: a thing pressed, then the one button (Buy or Sell).
func _deal(w: ExchangeWindow, key: String) -> bool:
	if not w._socks.has(key):
		return false
	(w._socks[key] as ItemSocket).pressed.emit()
	await J.frames(self, 2)
	var act := w._acts.get_node_or_null("ActButton") as Button
	if act == null or act.disabled:
		return false
	act.pressed.emit()
	await J.frames(self, 3)
	return true


func _shut(w: ExchangeWindow) -> void:
	w.win.close_button.pressed.emit()
	await J.frames(self, 6)


## The minutes until ten in the morning of the first day on which the market has a tome (0: it has one now).
func _until_a_tome() -> int:
	var shop := ItemTrade.open(v.session, slot, "market")
	var ctx := GearMaker.context(v.session, shop.place & 0x7FFFFFFF)
	for k in 40:
		var week := shop._week() + k
		var plan := ItemSources.shop_plan("market", shop.place & 0x7FFFFFFF, week, v.session.world_seed, shop.population(), String(ctx["biome"]), String(ctx["culture"]))
		if plan.any(func(e: Dictionary) -> bool: return String(e["base"]).begins_with("tome_")):
			var day := maxi(week * ItemSources.DAYS, shop.p_day() + (0 if ValleyLawLife.of(v).minute_of_day(v) < 600 else 1))
			if day / ItemSources.DAYS == week:
				return day * 1440 + 600 - _c().now_tick()
	return -1


## The boards of the first stall that somebody keeps, now or some hours on.
func _any_boards(want := "") -> ExchangeWindow:
	for _i in 10:
		var w := await _boards(want)
		if w != null:
			return w
		ValleyLawLife.pass_minutes(v, 150)
		await J.frames(self, 40)
	return null


func _stall() -> void:
	var c := _c()
	_ml().close_card()
	var wait := _until_a_tome()
	var left := wait
	while left > 0:
		ValleyLawLife.pass_minutes(v, mini(left, 720))
		left -= 720
		await J.frames(self, 20)
	ValleyLawLife.pass_minutes(v, posmod(600 - ValleyLawLife.of(v).minute_of_day(v), 1440))      # ten in the morning by the sky
	await J.frames(self, 80)
	v.session.surfaces.credit_coin(slot, maxi(0, 300 - c.coin(slot)))
	v.session.purse.reconcile(slot)
	var w := await _any_boards("kit.tome_")
	var had := _tomes().map(func(i: ItemModel) -> int: return i.item_id)
	var paid := c.coin(slot)
	var key := ""
	var kept := w != null
	if kept:
		var things := w.their_things()
		for i in things.size():
			if things[i].base_id.begins_with("kit.tome_"):
				key = "their:%d" % i
		await _deal(w, key)
		await _shut(w)
	paid -= c.coin(slot)
	var new := _tomes().filter(func(i: ItemModel) -> bool: return not had.has(i.item_id))
	_gate("MT9a", new.size() == 1 and paid > 0, "a tome is bought at a stall of the market, over its card and boards", "waited %d days, boards %s, '%s', paid %d, got %s" % [wait / 1440, kept, key, paid,
		new.map(func(i: ItemModel) -> String: return i.display_name)])
	if new.is_empty():
		return
	var it := new[0] as ItemModel
	var row := SpellCraft.tome(it.base_id.trim_prefix("kit."))
	_practised(String(row["kind"]), String(row["id"]))
	await J.press(self, &"open_inventory")
	await J.frames(self, 12)
	var inv := v.hud_orchestrator.screens_host.inventory_screen as InventoryScreen
	(inv._sockets["pack:%d" % it.item_id] as Control).grab_focus()
	await J.frames(self, 3)
	await _code(KEY_7)
	var cell := v.valley_gear.gear.quick_cell_of(it.item_id)
	await _code(KEY_ESCAPE)
	await J.frames(self, 6)
	await _code(KEY_7)
	await J.frames(self, 6)
	var page := _ml().card() != null and _ml().step() == "tome"
	var read := await J.click(self, v, "read")
	await J.frames(self, 3)
	_gate("MT9b", cell == 7 and page and read and c.knows(slot, String(row["kind"]), String(row["id"])), "put on a quick key from the pack, the key opens its page and it is read", [cell, page, read, _ml().last_line])

	await J.press(self, &"open_inventory")
	await J.frames(self, 12)
	inv.select_item(it.item_id)
	await J.frames(self, 3)
	var down := inv.find_child("DropActionButton", true, false) as Button
	var could := down != null and not down.disabled
	if could:
		down.pressed.emit()
	await _code(KEY_ESCAPE)
	await J.frames(self, 6)
	var ledger := v.valley_gear.gear.ledger
	var lies := ledger.is_away(slot, it.item_id) and v.valley_gear.gear.heaps().size() == 1
	await J.press(self, &"interact")
	await J.frames(self, 4)
	var back := not ledger.is_away(slot, it.item_id) and ledger.get_item(slot, it.item_id) != null
	_gate("MT9c", could and lies and back, "the book is laid down from the pack, lies on the ground and is taken up with the interact key", [could, lies, back, v.interact_prompt()])
	var coin0 := c.coin(slot)
	w = await _any_boards()
	var sold := w != null and await _deal(w, "mine:%d" % it.item_id)
	if w != null:
		await _shut(w)
	_gate("MT9d", sold and ledger.get_item(slot, it.item_id) == null and c.coin(slot) > coin0, "and it is sold at the stall once it is read", "coin %d -> %d" % [coin0, c.coin(slot)])


func _code(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
		await J.frames(self, 2)


static func _pick(spec: Dictionary, id: String) -> Dictionary:
	for ch: Dictionary in spec.get("choices", []):
		if String(ch["id"]) == id:
			return ch
	return {}


func _meet(anchor: String, line: String) -> bool:
	var at := ValleyStories.anchor_pos(anchor)
	var f: Array = (StoryEngine.anchors().get(anchor, {}) as Dictionary).get("face", [at.x, at.z + 1.0])
	var away := Vector3(at.x - float(f[0]), 0.0, at.z - float(f[1]))
	away = away.normalized() if away.length() > 0.1 else Vector3(1, 0, 0)
	for d: float in [1.3, 0.8, 1.8]:
		await LJ.walk_to(self, v, at + away * d, 0.0)
		LJ.face(v, at)
		await J.frames(self, 3)
		if String(v.interact_target().get("line", "")) == line:
			await J.press(self, &"interact")
			await J.frames(self, 3)
			return not _spec().is_empty()
		print("no key to %s at %s: he stands at %s, minute %d, target %s, '%s', near %s" % [line, anchor, v.player_actor.global_position, ValleyLawLife.of(v).minute_of_day(v),
			v.interact_target(), v.interact_prompt(), v.interact_candidates().map(func(x: Dictionary) -> String: return "%s %.1f" % [x.get("id", ""), (x["pos"] as Vector3).distance_to(v.player_actor.global_position)])])
	return false
