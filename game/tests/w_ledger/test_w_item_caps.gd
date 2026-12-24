extends SceneTree
## Cloud W, spec rows G164 and G165: what the player reads on his things' cards when a rule of the smithy bites.
##   IC1  sixty-four things of his are named in the chronicle, and each card says so
##   IC2  the sixty-fifth is named too; the one longest out of mind loses that line and nothing else (name, story, stats)
##   IC3  touched again, it is named again, and the next oldest gives way
##   IC4  a town keeps eight
##   IC5  a blade of bog iron: its card warns of the frost with the rule on, and does not with it off
##   IC6  planted: without a cap the count grows past sixty-four and IC2's check sees it
##   godot --headless --path game --script res://tests/w_ledger/test_w_item_caps.gd   (exit = failures)
const NAMED := "Named in the chronicle"

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_failed += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(400)])


func _ledger() -> ItemLedger:
	var l := ItemLedger.new(null, 4242, 5, 1440 * 21)
	l.join_player(0, 1001, "Smith")
	return l


func _blade(l: ItemLedger, iron: String) -> ItemModel:
	var r: Dictionary = l.submit_command(0, "forge_item", {"base": "wpn.blade.arming", "inputs": [{"material": iron, "share": 1.0}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.water", "temper": "t.none", "folds": 1, "skill": 45, "tool_q": 0.5, "station": "st.forge"}})
	return l.get_item(0, int(r.get("item_id", 0)))


func _slay(l: ItemLedger, it: ItemModel, who: String) -> void:
	l.submit_command(0, "record_slay", {"item_id": it.item_id, "victim_name": who})


func _named(all: Array[ItemModel]) -> int:
	return all.filter(func(it: ItemModel) -> bool: return NAMED in ItemCard.warnings(it)).size()


## `n` blades, each of which has slain; the ledger's own rule decides whose card says so.
func _armoury(l: ItemLedger, n: int) -> Array[ItemModel]:
	var out: Array[ItemModel] = []
	for i in n:
		var it := _blade(l, "ferrous.bloom")
		_slay(l, it, "Raider %d" % i)
		out.append(it)
	return out


func _run() -> void:
	var l := _ledger()
	var all := _armoury(l, 64)
	_ok("IC1", l.promoted_cap == 64 and _named(all) == 64, "sixty-four things are named", _named(all))
	var first := all[0]
	var was := [first.display_name, ItemCard.story(first, 0), first.craft_profile.duplicate(true)]
	all.append_array(_armoury(l, 1))
	_ok("IC2", _named(all) == 64 and NAMED in ItemCard.warnings(all[64]) and not NAMED in ItemCard.warnings(first)
		and was == [first.display_name, ItemCard.story(first, 0), first.craft_profile], "the sixty-fifth is named, the oldest only loses the line",
		[_named(all), first.display_name, ItemCard.warnings(first)])
	_slay(l, first, "Raider again")
	_ok("IC3", _named(all) == 64 and NAMED in ItemCard.warnings(first) and not NAMED in ItemCard.warnings(all[1]), "used again, it is named again",
		[ItemCard.warnings(first), ItemCard.warnings(all[1])])
	var town := (3 << 56) | 42
	for k in 10:
		l.promote_settlement_item(town, 9000 + k)
	_ok("IC4", l.settlement_promoted_count(town) == 8, "a town keeps eight", l.get_settlement_promoted_items(town))

	l.apply_knobs({"crafting.cold_short": true})
	var on := ItemCard.warnings(_blade(l, "ferrous.bog"))
	l.apply_knobs({"crafting.cold_short": false})
	var off := ItemCard.warnings(_blade(l, "ferrous.bog"))
	var cold := func(rows: Array[String]) -> bool: return rows.any(func(s: String) -> bool: return s.to_lower().replace("-", " ").contains("cold short"))
	_ok("IC5", cold.call(on) and not cold.call(off), "bog iron's card with the rule and without", [on, off])

	var loose := _ledger()
	loose.promoted_cap = 9999
	_ok("IC6", _named(_armoury(loose, 65)) == 65, "planted: without a cap sixty-five are named")
	print("W_ITEM_CAPS: %d failed" % _failed)
	quit(_failed)
