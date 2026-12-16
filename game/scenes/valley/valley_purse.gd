class_name ValleyPurse
extends RefCounted
## One purse per player slot in the valley (WS7). ValleySurfaces holds the authoritative copper and market goods
## (day labour, rent, fines and the bus-routed market trades all change it, and its ECON chunk saves it). The
## hub's other ledgers keep a copy that this class keeps equal to it:
##   - ItemLedger slot "coin" and its "<good>|fresh|common" commodity stacks for the eight market goods
##     (Inventory, Market, Crafting read these);
##   - ProgressionWorld property-deeds coin (Companions and Property reads it).
## Any change made in a mirror since the last reconcile (loot rolled into the ledger, a deed bought with deeds
## coin) is applied to the authority as a delta, then every mirror is set to the authority's value again. So all
## surfaces show one number, and a change made anywhere is kept exactly once.
## Per slot; no singletons.

const GOODS: Array[StringName] = [
	&"grain", &"meat_fish", &"timber", &"stone",
	&"iron", &"tools_weapons", &"cloth", &"luxury",
]

var surfaces: ValleySurfaces = null
var ledger: ItemLedger = null
var progression: ProgressionWorld = null

var _base: Dictionary = {}   # player_slot -> {"ledger": int, "deeds": int, "goods": {good: int}}
var reconcile_count := 0


func _init(p_surfaces: ValleySurfaces = null, p_ledger: ItemLedger = null, p_progression: ProgressionWorld = null) -> void:
	surfaces = p_surfaces
	ledger = p_ledger
	progression = p_progression


func bind(p_surfaces: ValleySurfaces, p_ledger: ItemLedger, p_progression: ProgressionWorld) -> void:
	if p_surfaces != surfaces or p_ledger != ledger or p_progression != progression:
		_base.clear()
	surfaces = p_surfaces
	ledger = p_ledger
	progression = p_progression


static func stack_key(good: StringName) -> String:
	return "%s|fresh|common" % String(good)


## The purse every surface must show for `slot` (-1 when the slot has not joined the valley).
func coin(slot: int) -> int:
	return surfaces.coin_of(slot) if surfaces != null else -1


func _ledger_ok(slot: int) -> bool:
	return ledger != null and ledger.is_slot_active(slot)


func _deeds_ok(slot: int) -> bool:
	return progression != null and progression.property_deeds != null and progression.property_deeds.has_slot(slot)


func _ledger_goods(slot: int, good: StringName) -> int:
	var comms: Dictionary = ledger.slot_state(slot).get("commodities", {})
	var row: Variant = comms.get(stack_key(good), null)
	return int((row as Dictionary).get("count", 0)) if row is Dictionary else 0


func _set_ledger_goods(slot: int, good: StringName, n: int) -> void:
	var st: Dictionary = ledger.slot_state(slot)
	var comms: Dictionary = st.get("commodities", {})
	var key := stack_key(good)
	if n <= 0:
		comms.erase(key)
	elif comms.get(key) is Dictionary:
		(comms[key] as Dictionary)["count"] = n
	else:
		comms[key] = {"id": String(good), "count": n, "freshness_state": "fresh", "quality_band": "common", "unit_kg": 0.5}


## Makes every mirror equal the authority without carrying any delta (on bind and after a load, where the
## mirrors were restored from the same save as the authority).
func adopt(slot: int) -> void:
	if surfaces == null or not surfaces.has_player(slot):
		return
	var c := surfaces.coin_of(slot)
	var goods := {}
	if _ledger_ok(slot):
		ledger.slot_state(slot)["coin"] = c
		for g: StringName in GOODS:
			var n := surfaces.goods_of(slot, g)
			_set_ledger_goods(slot, g, n)
			goods[g] = n
		_recompute_load(slot)
	var dc := -1
	if _deeds_ok(slot):
		var cur := progression.property_deeds.get_coin(slot)
		progression.property_deeds.adjust_coin(slot, c - cur)
		dc = progression.property_deeds.get_coin(slot)
	_base[slot] = {"ledger": c, "deeds": dc, "goods": goods}


## Carries every mirror's change since the last reconcile into the authority, then mirrors it back.
## Returns the purse after reconciling.
func reconcile(slot: int) -> int:
	if surfaces == null or not surfaces.has_player(slot):
		return -1
	if not _base.has(slot):
		adopt(slot)
		return surfaces.coin_of(slot)
	reconcile_count += 1
	var b: Dictionary = _base[slot]
	var delta := 0
	if _ledger_ok(slot):
		delta += int(ledger.slot_state(slot).get("coin", 0)) - int(b.get("ledger", 0))
	if _deeds_ok(slot) and int(b.get("deeds", -1)) >= 0:
		delta += progression.property_deeds.get_coin(slot) - int(b["deeds"])
	if delta != 0:
		surfaces.credit_coin(slot, delta)
	var c := surfaces.coin_of(slot)
	var goods: Dictionary = b.get("goods", {})
	if _ledger_ok(slot):
		for g: StringName in GOODS:
			var dg := _ledger_goods(slot, g) - int(goods.get(g, 0))
			if dg != 0:
				surfaces.credit_goods(slot, g, dg)
			var n := surfaces.goods_of(slot, g)
			_set_ledger_goods(slot, g, n)
			goods[g] = n
		ledger.slot_state(slot)["coin"] = c
		_recompute_load(slot)
	b["ledger"] = c
	b["goods"] = goods
	if _deeds_ok(slot):
		var cur := progression.property_deeds.get_coin(slot)
		if cur != c:
			progression.property_deeds.adjust_coin(slot, c - cur)
		b["deeds"] = progression.property_deeds.get_coin(slot)
	return c


## Every reading of the purse the hub surfaces use, for checks: {authority, ledger, deeds}.
func readings(slot: int) -> Dictionary:
	return {
		"authority": coin(slot),
		"ledger": int(ledger.slot_state(slot).get("coin", -1)) if _ledger_ok(slot) else -1,
		"deeds": progression.property_deeds.get_coin(slot) if _deeds_ok(slot) else -1,
	}


func forget(slot: int) -> void:
	_base.erase(slot)


func _recompute_load(slot: int) -> void:
	if ledger.has_method(&"_recompute_encumbrance"):
		ledger.call(&"_recompute_encumbrance", ledger.slot_state(slot))
