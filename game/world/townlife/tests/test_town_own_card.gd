extends SceneTree
## Cloud CT part `own` on the card: a stand-in valley (session, purse, clock, landmarks) drives TownLife's card through
## the part's choices: ask to buy, look over the business, set prices, hire, collect a week's takings, found a second
## one at the frontage. Headless, no world scene.
##   XDG_DATA_HOME="$(mktemp -d)" "$GODOT" --headless --path game --script res://world/townlife/tests/test_town_own_card.gd

var _fails := 0


class Surf:
	extends RefCounted
	var coin := 5000

	func has_player(_s: int) -> bool:
		return true

	func coin_of(_s: int) -> int:  # theme-lint: ok (the one purse's API name)
		return coin

	func credit_coin(_s: int, d: int) -> int:  # theme-lint: ok (the one purse's API name)
		coin += d
		return coin


class Chron:
	extends RefCounted
	var tick := 1440 * 30 + 600

	func get_tick() -> int:
		return tick


class Sess:
	extends RefCounted
	var world_seed := 777
	var surfaces := Surf.new()
	var chronicle := Chron.new()
	var deeds: Object = null
	var purse: Object = null  # theme-lint: ok (the one purse's field name)
	var game_session: Object = null

	func display_town_name() -> String:
		return "Testford"

	func ensure_election_sim(_slot: int) -> Object:
		return null             # no campaign here


class World:
	extends RefCounted

	func get_landmarks() -> Dictionary:
		return {"market_cross": Vector3(10, 0, 10)}


class Lv:
	extends Node
	var session := Sess.new()
	var local_slot := 0
	var world := World.new()
	var hud_orchestrator: Object = null
	var ai_director: Object = null


func _ok(cond: bool, what: String) -> void:
	print("PASS " if cond else "FAIL ", what)
	if not cond:
		_fails += 1


func _ids() -> Array:
	var out: Array = []
	for c: Dictionary in (_tl.last_card.get("choices", []) as Array):
		out.append(String(c["id"]))
	return out


var _tl: TownLife


func _initialize() -> void:
	var lv := Lv.new()
	root.add_child(lv)
	_tl = TownLife.new()
	_ok(_tl.handlers.has("own"), "the part is registered")
	var shop: Dictionary = {}
	for b: Dictionary in _tl.businesses(lv):
		if String(b["kind"]) == String(TownOwn.cfg("found").get("host_kinds", ["", ""])[1]):
			shop = b
	_ok(not shop.is_empty(), "the valley has its general business")
	var bid := String(shop["bid"])
	var log := TownLifeLog.of(lv.session)
	var st := _tl.state_of(lv, shop)
	st["friend"] = 40
	log.set_biz(0, bid, st)
	_tl.open_card(lv, shop)
	var ids := _ids()
	_ok(("own:buy:" + bid) in ids, "a friendly keeper offers to sell (%s)" % ", ".join(ids))
	_ok(("own:found:" + String(shop["sid"])) in ids, "the host offers a frontage to rent")
	var before: int = lv.session.surfaces.coin
	var price := TownOwn.sale_price(shop)
	var out := _tl.choose(lv, "own:buy:" + bid)
	_ok(bool(out.get("ok", false)) and int(lv.session.surfaces.coin) == before - price, "buying takes %d from the purse" % price)
	_ok(String(_tl.last_card.get("title", "")).contains(String(shop["name"])), "the business's page opens")
	_ok(("own:collect:" + bid) in _ids() and ("own:staff:" + bid) in _ids(), "the page offers the till and the staff")
	_tl.choose(lv, "own:markup:low:" + bid)
	_ok(String(TownOwn.entry(log.part(0, "own"), bid)["markup"]) == "low", "prices are set low")
	_tl.choose(lv, "own:staff:" + bid)
	_tl.choose(lv, "own:hire:0:" + bid)
	_ok((TownOwn.entry(log.part(0, "own"), bid)["staff"] as Array).size() == 2, "a hand is hired")
	lv.session.chronicle.tick += 1440 * 15
	_tl.open_card(lv, shop)
	_ok(("own:manage:" + bid) in _ids(), "the owner's card offers to look over the business")
	_tl.choose(lv, "own:manage:" + bid)
	var e := TownOwn.entry(log.part(0, "own"), bid)
	_ok((e["ledger"] as Array).size() >= 2, "the weeks were settled lazily (%d)" % (e["ledger"] as Array).size())
	print(_tl.last_card.get("body", ""))
	var till := int(e["till"])
	var c0: int = lv.session.surfaces.coin
	_tl.choose(lv, "own:collect:" + bid)
	_ok(till > 0 and int(lv.session.surfaces.coin) == c0 + till and int(e["till"]) == 0, "collecting the till pays %d into the purse" % till)
	var no := _tl.choose(lv, "own:collect:valley:nothing")
	_ok(not bool(no.get("ok", true)), "planted fault: collecting at a business not owned is refused")
	_tl.choose(lv, "back")
	_tl.choose(lv, "own:found:" + String(shop["sid"]))
	var opens: Array = _ids().filter(func(x: String) -> bool: return x.begins_with("own:open:"))
	_ok(not opens.is_empty(), "the frontage page lists what you can open (%s)" % ", ".join(opens))
	if not opens.is_empty():
		var c1: int = lv.session.surfaces.coin
		_tl.choose(lv, String(opens[0]))
		var fbid := "valley:own:" + String(opens[0]).split(":")[3]
		_ok(TownOwn.owns(log.part(0, "own"), fbid) and int(lv.session.surfaces.coin) < c1, "founding takes the rent and records it")
		_ok(not _tl.business(lv, fbid).is_empty(), "the founded business stands in the town")
		_ok(not _tl.interact_candidates(lv, Vector3(4, 0, 13), Vector3.FORWARD).filter(func(t: Dictionary) -> bool: return String(t["id"]) == "town:" + fbid).is_empty(),
			"its door is walked to like any other")
	lv.session.chronicle.tick += 1440 * 2
	_tl.on_valley_tick(lv, 0.1)
	lv.free()
	print("test_town_own_card: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
