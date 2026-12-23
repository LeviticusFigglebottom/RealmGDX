extends SceneTree
## B2 property rules (cloud X), headless on a booted ValleySession (no scene): the regulated, bounded parts of the
## walked town's houses that the New Journey test (tests/life/test_life_property.gd) cannot reach in a few minutes.
##   H1 the houses are registered on the deed roll from the site plan's cottages; no lot overlaps
##   H2 one owner: a second slot is refused the bought house and its door; the stash refuses a stranger
##   H3 arrears: a week the purse cannot pay is warned (weeks_late, delinquent, the toast line)
##   H4 repossession after repossess_weeks: the door is locked to the owner, the lodger leaves, upkeep stops (the
##      debt is bounded), the chest is kept and can be emptied
##   H5 recovery: paying the arrears lifts the notice and opens the door again
##   H6 bounded catch-up: a long absence charges at most max_catchup_weeks
##   H7 the slot's state round-trips through to_dict / from_dict (PLYR section)
##   godot --headless --path game --script res://tests/world/test_m_valley_homes_rules.gd

const SEED := 42

var checks := 0
var fails := 0


class FakePlan extends RefCounted:
	var sites: Array = []


class FakeLand extends RefCounted:
	var site_plan := FakePlan.new()
	func ground_y_at(_x: float, _z: float) -> float:
		return 1.0


class FakeWorld extends RefCounted:
	var landscape := FakeLand.new()
	var off := Vector3(-384.0, 0.0, -384.0)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _days(s: ValleySession, h: ValleyHomes, slot: int, n: int) -> void:
	s.chronicle.call(&"advance_days", n)
	h.reckon(slot, h.today())


func _run() -> void:
	var s := ValleySession.new()
	var r := s.boot({"preset": "old_empire", "seed": SEED, "jump_in_year": 2, "player_slots": [0, 1], "threads": 2})
	if not bool(r.get("ok", false)):
		_gate("H0", false, "session boots", str(r.get("error", "")))
		_end()
		return
	var w := FakeWorld.new()
	w.landscape.site_plan.sites = [
		{"id": "cottage_e", "type": "cottage", "pos": Vector2(32.75, -11.75), "rot": 3, "half": Vector2(3.1, 3.5)},
		{"id": "cottage_back_se", "type": "cottage", "pos": Vector2(37.0, 32.0), "rot": 2, "half": Vector2(3.5, 3.1)},
	]
	var h := ValleyHomes.of(s)
	var n := h.ensure_houses(w)
	var book := h.deeds_book()
	var bid := int(h.house("cottage_e").get("bid", 0))
	_gate("H1", n == 2 and book.properties.has(bid) and book.lot_overlaps() == 0 and h.ensure_houses(w) == 2,
		"the town's cottages are registered once from the site plan", "n=%d overlaps=%d" % [n, book.lot_overlaps()])

	for sl: int in [0, 1]:
		s.purse.reconcile(sl)
		s.surfaces.credit_coin(sl, 1000)
		s.purse.reconcile(sl)
	var b0 := h.buy(0, bid)
	var b1 := h.buy(1, bid)
	var st1 := h.stash_move(1, bid, ValleyHomes.MONEY_KEY, 10, true)
	_gate("H2", bool(b0.get("ok", false)) and not bool(b1.get("ok", false)) and String(b1.get("error", "")) == "already_owned"
		and h.door_open_for(0, bid) and not h.door_open_for(1, bid) and not bool(st1.get("ok", false)),
		"one owner: the other slot is refused the house, its door and its chest", String(b1.get("text", "")))

	h.furnish(0, bid)
	h.let_room(0, bid)
	h.stash_move(0, bid, ValleyHomes.MONEY_KEY, 10, true)
	# player.property_upkeep at 2.0 (the knob): the upkeep (24) is more than a one-set lodger's rent (16). The purse is
	# spent down to nothing and the lodger leaves, so the first week cannot be paid.
	book.configure_upkeep(2.0)
	h.evict(0, bid)
	s.purse.reconcile(0)
	s.surfaces.credit_coin(0, -s.surfaces.coin_of(0))
	s.purse.reconcile(0)
	h.take_news(0)
	_days(s, h, 0, 7)
	var news := h.take_news(0)
	var d := h.deed(bid)
	_gate("H3", int(h.home_state(0, bid)["weeks_late"]) == 1 and String(d.get("tax_status", "")) == "delinquent"
		and int(d.get("tax_arrears_cp", 0)) == h.upkeep_of(bid) and str(news).contains("arrears"),
		"a week the purse cannot pay is warned", str(news))

	h.let_room(0, bid)
	_days(s, h, 0, 14)
	news = h.take_news(0)
	var owed := int(h.deed(bid).get("tax_arrears_cp", 0))
	_days(s, h, 0, 7)
	var owed2 := int(h.deed(bid).get("tax_arrears_cp", 0))
	var stash_kept := int(h.stash_of(0, bid).get(ValleyHomes.MONEY_KEY, 0)) == 10
	var took := h.stash_move(0, bid, ValleyHomes.MONEY_KEY, 10, false)
	_gate("H4", h.is_seized(0, bid) and not h.door_open_for(0, bid) and String(h.home_state(0, bid)["lodger"]) == ""
		and owed2 == owed and stash_kept and bool(took.get("ok", false)) and str(news).contains("Repossession"),
		"repossessed after the weeks unpaid: door locked, lodger gone, debt bounded, chest kept",
		"owed %d -> %d; %s" % [owed, owed2, str(news)])

	s.purse.reconcile(0)
	s.surfaces.credit_coin(0, 200)
	s.purse.reconcile(0)
	var before := h.purse_of(0)
	var pay := h.pay_arrears(0, bid)
	_gate("H5", bool(pay.get("ok", false)) and h.door_open_for(0, bid) and h.purse_of(0) == before - owed2
		and int(h.deed(bid).get("tax_arrears_cp", -1)) == 0, "paying the arrears gives the house back", String(pay.get("text", "")))

	var weeks0 := int(h.to_dict(0)["weeks_done"])
	var p6 := h.purse_of(0)
	s.chronicle.call(&"advance_days", 70)
	var ran := h.reckon(0, h.today())
	_gate("H6", ran == ValleyHomes.num("max_catchup_weeks", 4) and h.purse_of(0) == p6 - ran * h.upkeep_of(bid)
		and int(h.to_dict(0)["weeks_done"]) == weeks0 + 10, "a long absence charges at most the catch-up cap",
		"ran=%d purse %d -> %d" % [ran, p6, h.purse_of(0)])

	h.furnish(0, bid)
	var snap := h.to_dict(0)
	var hash0 := h.state_hash()
	var h2 := ValleyHomes.new()
	var fr := h2.from_dict(0, JSON.parse_string(JSON.stringify(snap)))
	_gate("H7", bool(fr.get("ok", false)) and h2.state_hash() == hash0 and not bool(h2.from_dict(0, {"schema_version": 9}).get("ok", true)),
		"the slot's state round-trips (and a bad section is refused)")
	_end()


func _end() -> void:
	print("VALLEY HOMES RULES: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
