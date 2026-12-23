extends SceneTree
## Cloud SK magic, spec G124 (docs/cloud/sk/reach/magic_tutors.md): a school learned from a person, from a book and as a
## story's pay, in the walked valley from New Journey (hybrid), by keys, talk rows, pack and card buttons.
## Helps, said here: Elements and Mysteries go to 5 once a beginner has been refused; the purse to 200; six herbs are put
## in the pack as gathered; the hour is moved on (pass_minutes, the clock every wait uses) until the tutor is out of doors;
## how the tutor regards him is set where a check is about regard; who is dead is said to the town's people store.
##   MT0  the table teaches no school and says who does, and where the day has them
##   MT1  the tutor is a person met in talk: the row is there, the card opens, a beginner is refused in words
##   MT2  a lesson costs what the regard makes it: 40 to a stranger, 20 to a friend, and nothing is taught to one disliked,
##        nor to one the watch wants, nor to a hand that did rot today; Cold is learned for coin and an hour
##   MT3  Earth is not for strangers; six herbs are a favour: they go, the regard warms, Earth is taught for no coin
##   MT4  a grave in the barrow, a chest and the market can hold a tome; one from the barrow's hoard is in the pack
##   MT5  it is read from the pack by its button: too hard, then not in the dark below, then read: the shape known, three
##        hours gone, the book still there; it sells
##   MT6  quick save and load keep the favour, the regard, what was learned and the book
##   MT7  when the tutor is dead the next one teaches; when all are, nobody does
##   MT8  the story of the guilds, taken up by its own meetings, pays with a book as a choice beside the coin
## Planted: SK_MAGIC_FAULT (sk_magic_journey.gd), e.g. tutor.favour.gives=0 fails MT3, tutor.refuse_below=-1000 fails MT2,
## schools.earth.regard fails MT3, tomes.tome_mantle fails MT5 and MT8, schools.cold.at="table" fails MT0.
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
	quit(1 if fails > 0 or checks < 13 else 0)


func _c() -> SpellCraft:
	return ValleyMagicLife.craft(v)


func _ml() -> ValleyMagicLife:
	return ValleyMagicLife.of(v)


func _store() -> PersonStore:
	return v.session.deeds.ensure() as PersonStore


func _regard(id: int, to: int) -> void:
	_store().set_rel(id, ValleyTalk.of(v)._player_person(), to, 20, 0)


func _row(id: String) -> Dictionary:
	for ch: Dictionary in (_ml()._card.get(&"_spec") as Dictionary).get("choices", []) if _ml().card() != null else []:
		if String(ch["id"]) == id:
			return ch
	return {}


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
	await _person()
	await _favour()
	await _tome()
	await _saved()
	await _dead()
	await _story()
	await _end(j)


func _person() -> void:
	var c := _c()
	var opened := await J.open_place(self, v, "table")
	var ids := LJ.card_ids(v)
	var tells := str((_ml()._card.get(&"_spec") as Dictionary).get("facts", []))
	_ml().close_card()
	var who := ValleyMagicLife.tutor_of(v)
	_gate("MT0", opened and not Array(ids).any(func(s: String) -> bool: return s.begins_with("learn:schools")) and Array(ids).has("learn:forms:cone")
		and tells.contains(String(who.get("name", "?"))), "the table teaches shapes and says who teaches the schools", "%s %s" % [ids, tells.right(200)])

	v.session.surfaces.credit_coin(slot, 200 - c.coin(slot))
	v.session.purse.reconcile(slot)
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
			"body": String((_ml()._card.get(&"_spec") as Dictionary).get("body", ""))}
		_ml().close_card()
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


## A tome as the world's own tables make it.
func _tome() -> void:
	var c := _c()
	var led := v.session.m9_world.item_ledger
	var seen := {}
	var ctx := GearMaker.context(v.session, 0)
	for n in 400:
		for e: Dictionary in ItemSources.shop_plan("market", 7, n, v.session.world_seed, 400):
			if String(e["base"]).begins_with("tome_"):
				seen["market"] = int(seen.get("market", 0)) + 1
		for e: Dictionary in ItemSources.chest_plan(2, n, v.session.world_seed)["plan"]:
			if String(e["base"]).begins_with("tome_"):
				seen["chest"] = int(seen.get("chest", 0)) + 1
	var barrow := v.world.dungeon_bestiary
	var from: Dictionary = {}
	for o: Dictionary in barrow.occupants:
		var r := LootRoller.roll_hoard(led.data, String(o.hoard) if String(o.hoard) != "" else "victims_pile", barrow.world_seed, 0x3B00 + int(o.uid), "underdeep", "", 300, 0, {})
		for it: ItemModel in r.get("items", []):
			var real := ItemSources.real_thing(it, led.data, String(o.hoard), ctx)
			print("barrow %s %s: %s -> %s" % [o.id, o.hoard, it.base_id, real.base_id])
			if real.base_id.begins_with("kit.tome_") and from.is_empty():
				from = o
	_gate("MT4a", int(seen.get("market", 0)) in range(20, 200) and int(seen.get("chest", 0)) > 20, "a stall has a tome now and then, a deep chest too", seen)
	print("the one who has it: %s" % from.get("id", ""))


func _saved() -> void:
	pass


func _dead() -> void:
	pass


func _story() -> void:
	pass
