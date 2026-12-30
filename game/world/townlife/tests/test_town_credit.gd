extends SceneTree
## Cloud CT: credit at a keeper's (the friend's favour) is owed, settled at the card, and no more is given while it is
## owed. A stand-in valley (as test_town_own_card): the card, the one purse, the slot's state.
## Planted fault: credit asked again before the last is paid is refused.
##
## Run: godot --headless --path game --script res://world/townlife/tests/test_town_credit.gd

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
	func run_to_tick(t: int) -> void:      # an act passes its minutes
		tick = t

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

	func sync_all() -> void:
		pass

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


func _ids(tl: TownLife) -> Array:
	var out: Array = []
	for c: Dictionary in (tl.last_card.get("choices", []) as Array):
		out.append(String(c["id"]))
	return out


func _initialize() -> void:
	var lv := Lv.new()
	root.add_child(lv)
	var tl := TownLife.new()
	var shop: Dictionary = {}
	for b: Dictionary in tl.businesses(lv):
		if String(b["kind"]) == "general_shop":
			shop = b
	var bid := String(shop["bid"])
	var log := TownLifeLog.of(lv.session)
	var st := tl.state_of(lv, shop)
	st["friend"] = 60
	log.set_biz(0, bid, st)
	tl.open_card(lv, shop)
	_ok("act:credit" in _ids(tl) and not ("settle" in _ids(tl)), "a friend may take supplies on credit; nothing is owed yet")
	tl.choose(lv, "act:credit")
	var owed := int(log.biz(0, bid).get("debt", 0))
	_ok(owed > 0 and "settle" in _ids(tl), "the credit is owed (%d) and the card offers to settle it" % owed)
	lv.session.chronicle.tick += 1440
	tl.open_card(lv, shop)
	var again := tl.choose(lv, "act:credit")
	_ok(not bool(again.get("ok", true)) and int(log.biz(0, bid).get("debt", 0)) == owed, "planted: credit again before the last is paid is refused (%s)" % String(again.get("text", "")))
	var c0: int = lv.session.surfaces.coin
	var paid := tl.choose(lv, "settle")
	_ok(bool(paid.get("ok", false)) and int(lv.session.surfaces.coin) == c0 - owed and int(log.biz(0, bid).get("debt", 0)) == 0 and not ("settle" in _ids(tl)),
		"settling pays %d from the purse and clears the slate" % owed)
	lv.session.chronicle.tick += 1440
	tl.open_card(lv, shop)
	var third := tl.choose(lv, "act:credit")
	_ok(bool(third.get("ok", false)), "once paid, the keeper gives credit again")
	print("test_town_credit: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
