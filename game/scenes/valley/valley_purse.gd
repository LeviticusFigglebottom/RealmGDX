class_name ValleyPurse
extends RefCounted
## One purse per player slot in the valley (WS7). ValleySurfaces holds the authoritative copper and market goods
## (day labour, rent, fines and the bus-routed market trades all change it, and its ECON chunk saves it). The
## hub's other ledgers keep a copy that this class keeps equal to it:
##   - ItemLedger slot "coin" and its honest commodity stacks for the eight market goods, counted over every
##     freshness (new goods join the "<good>|fresh|common" stack; Inventory, Market, Crafting read these);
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
var hub_m8: M8Session = null
var maritime: MaritimeShippingSim = null
var shipyard: ShipyardArmadaSim = null
var hub_cc: CcSession = null
var family: FamilyHeirPetsSim = null
var political: PoliticalActions = null
var m13_civic: LordElectionModding = null

var _base: Dictionary = {}   # player_slot -> {"ledger": int, "deeds": int, "m8": int, ..., "goods": {good: int}}
var reconcile_count := 0


func _init(p_surfaces: ValleySurfaces = null, p_ledger: ItemLedger = null, p_progression: ProgressionWorld = null) -> void:
	var zzt := Time.get_ticks_usec()
	surfaces = p_surfaces
	zzt = LoadTrace.zz(zzt, "valley_purse.gd _init:36")
	ledger = p_ledger
	zzt = LoadTrace.zz(zzt, "valley_purse.gd _init:37")
	progression = p_progression


func bind(p_surfaces: ValleySurfaces, p_ledger: ItemLedger, p_progression: ProgressionWorld) -> void:
	var zzt := Time.get_ticks_usec()
	if p_surfaces != surfaces or p_ledger != ledger or p_progression != progression:
		_base.clear()
	zzt = LoadTrace.zz(zzt, "valley_purse.gd bind:43")
	surfaces = p_surfaces
	zzt = LoadTrace.zz(zzt, "valley_purse.gd bind:44")
	ledger = p_ledger
	zzt = LoadTrace.zz(zzt, "valley_purse.gd bind:45")
	progression = p_progression
	zzt = LoadTrace.zz(zzt, "valley_purse.gd bind:46")
	if p_progression != null and p_progression.property_deeds != null and p_ledger != null:
		p_progression.property_deeds.bind_ledger(p_ledger)   # house chests are ledger containers (cloud W ledger)


## Binds optional extended coin-mirror subsystems (lazily created M8, Maritime, Shipyard, Crime/Underworld,
## Family, Political, and M13 Civic). Mirrors not yet active for a slot adopt authority coin on first sight
## without injecting their constructor defaults as deltas.
func bind_extended(mirrors: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if mirrors.has("hub_m8"):
		var v: Variant = mirrors["hub_m8"]
		if v != hub_m8:
			hub_m8 = v as M8Session if v is M8Session else null
			_clear_mirror_base("m8")
	zzt = LoadTrace.zz(zzt, "valley_purse.gd bind_extended:59")
	if mirrors.has("maritime"):
		var v: Variant = mirrors["maritime"]
		if v != maritime:
			maritime = v as MaritimeShippingSim if v is MaritimeShippingSim else null
			_clear_mirror_base("maritime")
	zzt = LoadTrace.zz(zzt, "valley_purse.gd bind_extended:64")
	if mirrors.has("shipyard"):
		var v: Variant = mirrors["shipyard"]
		if v != shipyard:
			shipyard = v as ShipyardArmadaSim if v is ShipyardArmadaSim else null
			_clear_mirror_base("shipyard")
	zzt = LoadTrace.zz(zzt, "valley_purse.gd bind_extended:69")
	if mirrors.has("hub_cc"):
		var v: Variant = mirrors["hub_cc"]
		if v != hub_cc:
			hub_cc = v as CcSession if v is CcSession else null
			_clear_mirror_base("trials")
			_clear_mirror_base("underworld")
	zzt = LoadTrace.zz(zzt, "valley_purse.gd bind_extended:75")
	if mirrors.has("family"):
		var v: Variant = mirrors["family"]
		if v != family:
			family = v as FamilyHeirPetsSim if v is FamilyHeirPetsSim else null
			_clear_mirror_base("family")
	zzt = LoadTrace.zz(zzt, "valley_purse.gd bind_extended:80")
	if mirrors.has("political"):
		var v: Variant = mirrors["political"]
		if v != political:
			political = v as PoliticalActions if v is PoliticalActions else null
			_clear_mirror_base("political")
	zzt = LoadTrace.zz(zzt, "valley_purse.gd bind_extended:85")
	if mirrors.has("m13_civic"):
		var v: Variant = mirrors["m13_civic"]
		if v != m13_civic:
			m13_civic = v as LordElectionModding if v is LordElectionModding else null
			_clear_mirror_base("m13_civic")


func _clear_mirror_base(key: String) -> void:
	var zzt := Time.get_ticks_usec()
	for s: Variant in _base.keys():
		if _base[s] is Dictionary:
			(_base[s] as Dictionary)[key] = -1


static func stack_key(good: StringName) -> String:
	var zzt := Time.get_ticks_usec()
	return "%s|fresh|common" % String(good)


## The purse every surface must show for `slot` (-1 when the slot has not joined the valley).
func coin(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return surfaces.coin_of(slot) if surfaces != null else -1


func _ledger_ok(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return ledger != null and ledger.is_slot_active(slot)


func _deeds_ok(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return progression != null and progression.property_deeds != null and progression.property_deeds.has_slot(slot)


func _m8_ok(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return hub_m8 != null and hub_m8.travel != null and hub_m8.travel.slots.has(slot)


func _maritime_ok(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return maritime != null and maritime.is_slot_active(slot) and maritime.slots.has(slot)


func _shipyard_ok(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return shipyard != null and shipyard.has_slot(slot) and shipyard.slots.has(slot)


func _trials_ok(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return hub_cc != null and hub_cc.trials != null and hub_cc.trials.coin_by_slot.has(slot)


func _underworld_ok(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return hub_cc != null and hub_cc.underworld != null and hub_cc.underworld.coin_by_slot.has(slot)


func _family_ok(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return family != null and family.has_slot(slot) and family._slots.has(slot)


func _political_ok(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return political != null and political.slot_ledgers.has(slot)


func _m13_civic_ok(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return m13_civic != null and m13_civic._slots.has(slot)


func _read_ext(key: String, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	match key:
		"m8":
			return int((hub_m8.travel.slots[slot] as Dictionary).get("coin", 0)) if _m8_ok(slot) else -1
		"maritime":
			return int((maritime.slots[slot] as Dictionary).get("coin_cp", 0)) if _maritime_ok(slot) else -1
		"shipyard":
			return int((shipyard.slots[slot] as Dictionary).get("coin_cp", 0)) if _shipyard_ok(slot) else -1
		"trials":
			return int(hub_cc.trials.coin_by_slot.get(slot, 0)) if _trials_ok(slot) else -1
		"underworld":
			return int(hub_cc.underworld.coin_by_slot.get(slot, 0)) if _underworld_ok(slot) else -1
		"family":
			return int((family._slots[slot] as Dictionary).get("coin_cp", 0)) if _family_ok(slot) else -1
		"political":
			return int((political.slot_ledgers[slot] as Dictionary).get("coin", 0)) if _political_ok(slot) else -1
		"m13_civic":
			return int((m13_civic._slots[slot] as Dictionary).get("coin", 0)) if _m13_civic_ok(slot) else -1
	zzt = LoadTrace.zz(zzt, "valley_purse.gd _read_ext:165")
	return -1


func _write_ext(key: String, slot: int, val: int) -> int:
	var zzt := Time.get_ticks_usec()
	var c := maxi(0, val)
	zzt = LoadTrace.zz(zzt, "valley_purse.gd _write_ext:170")
	match key:
		"m8":
			if _m8_ok(slot):
				(hub_m8.travel.slots[slot] as Dictionary)["coin"] = c
				return c
		"maritime":
			if _maritime_ok(slot):
				(maritime.slots[slot] as Dictionary)["coin_cp"] = c
				return c
		"shipyard":
			if _shipyard_ok(slot):
				(shipyard.slots[slot] as Dictionary)["coin_cp"] = c
				return c
		"trials":
			if _trials_ok(slot):
				hub_cc.trials.coin_by_slot[slot] = c
				return c
		"underworld":
			if _underworld_ok(slot):
				hub_cc.underworld.coin_by_slot[slot] = c
				return c
		"family":
			if _family_ok(slot):
				(family._slots[slot] as Dictionary)["coin_cp"] = c
				return c
		"political":
			if _political_ok(slot):
				(political.slot_ledgers[slot] as Dictionary)["coin"] = c
				return c
		"m13_civic":
			if _m13_civic_ok(slot):
				(m13_civic._slots[slot] as Dictionary)["coin"] = c
				return c
	zzt = LoadTrace.zz(zzt, "valley_purse.gd _write_ext:203")
	return -1


const _EXT_MIRROR_KEYS: Array[String] = [
	"m8", "maritime", "shipyard", "trials", "underworld", "family", "political", "m13_civic",
]


## Every honest stack of `good` the slot carries, whatever its freshness (cloud W: the land's fish are `fresh` or
## `salted` stacks with the tick they were caught; a stolen stack is the law's, not the purse's).
func _ledger_goods(slot: int, good: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	return ledger.goods_count(slot, String(good), "", 0)


## Brings the slot's honest `good` to `n`: what is missing joins the plain stack, what is too much leaves the oldest
## stacks first (a sale, a meal, a theft at the authority takes the stalest fish), so the stacks' marks are kept.
func _set_ledger_goods(slot: int, good: StringName, n: int) -> void:
	var zzt := Time.get_ticks_usec()
	var have := _ledger_goods(slot, good)
	zzt = LoadTrace.zz(zzt, "valley_purse.gd _set_ledger_goods:221")
	if n > have:
		ledger.add_goods(slot, String(good), n - have, {"unit_kg": 0.5})
	elif n < have:
		ledger.take_goods(slot, String(good), have - n, "", 0)


## Makes every mirror equal the authority without carrying any delta (on bind and after a load, where the
## mirrors were restored from the same save as the authority).
func adopt(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if surfaces == null or not surfaces.has_player(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_purse.gd adopt:232")
	var c := surfaces.coin_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_purse.gd adopt:233")
	var goods := {}
	zzt = LoadTrace.zz(zzt, "valley_purse.gd adopt:234")
	if _ledger_ok(slot):
		ledger.slot_state(slot)["coin"] = c
		for g: StringName in GOODS:
			var n := surfaces.goods_of(slot, g)
			_set_ledger_goods(slot, g, n)
			goods[g] = n
		_recompute_load(slot)
	zzt = LoadTrace.zz(zzt, "valley_purse.gd adopt:241")
	var dc := -1
	zzt = LoadTrace.zz(zzt, "valley_purse.gd adopt:242")
	if _deeds_ok(slot):
		var cur := progression.property_deeds.get_coin(slot)
		progression.property_deeds.adjust_coin(slot, c - cur)
		dc = progression.property_deeds.get_coin(slot)
	zzt = LoadTrace.zz(zzt, "valley_purse.gd adopt:246")
	var row := {"ledger": c, "deeds": dc, "goods": goods}
	zzt = LoadTrace.zz(zzt, "valley_purse.gd adopt:247")
	for ek: String in _EXT_MIRROR_KEYS:
		row[ek] = _write_ext(ek, slot, c)
	zzt = LoadTrace.zz(zzt, "valley_purse.gd adopt:249")
	_base[slot] = row


## Carries every mirror's change since the last reconcile into the authority, then mirrors it back.
## Returns the purse after reconciling.
func reconcile(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	if surfaces == null or not surfaces.has_player(slot):
		return -1
	zzt = LoadTrace.zz(zzt, "valley_purse.gd reconcile:257")
	if not _base.has(slot):
		adopt(slot)
		return surfaces.coin_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_purse.gd reconcile:260")
	reconcile_count += 1
	zzt = LoadTrace.zz(zzt, "valley_purse.gd reconcile:261")
	var b: Dictionary = _base[slot]
	zzt = LoadTrace.zz(zzt, "valley_purse.gd reconcile:262")
	var delta := 0
	zzt = LoadTrace.zz(zzt, "valley_purse.gd reconcile:263")
	if _ledger_ok(slot):
		var lb := int(b.get("ledger", -1))
		if lb >= 0:
			delta += int(ledger.slot_state(slot).get("coin", 0)) - lb
	zzt = LoadTrace.zz(zzt, "valley_purse.gd reconcile:267")
	if _deeds_ok(slot) and int(b.get("deeds", -1)) >= 0:
		delta += progression.property_deeds.get_coin(slot) - int(b["deeds"])
	zzt = LoadTrace.zz(zzt, "valley_purse.gd reconcile:269")
	for ek: String in _EXT_MIRROR_KEYS:
		var cur_e := _read_ext(ek, slot)
		var base_e := int(b.get(ek, -1))
		if cur_e >= 0 and base_e >= 0:
			delta += cur_e - base_e
	zzt = LoadTrace.zz(zzt, "valley_purse.gd reconcile:274")
	if delta != 0:
		surfaces.credit_coin(slot, delta)
	zzt = LoadTrace.zz(zzt, "valley_purse.gd reconcile:276")
	var c := surfaces.coin_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_purse.gd reconcile:277")
	var goods: Dictionary = b.get("goods", {})
	zzt = LoadTrace.zz(zzt, "valley_purse.gd reconcile:278")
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
	else:
		b["ledger"] = -1
	zzt = LoadTrace.zz(zzt, "valley_purse.gd reconcile:291")
	b["goods"] = goods
	zzt = LoadTrace.zz(zzt, "valley_purse.gd reconcile:292")
	if _deeds_ok(slot):
		var cur := progression.property_deeds.get_coin(slot)
		if cur != c:
			progression.property_deeds.adjust_coin(slot, c - cur)
		b["deeds"] = progression.property_deeds.get_coin(slot)
	else:
		b["deeds"] = -1
	zzt = LoadTrace.zz(zzt, "valley_purse.gd reconcile:299")
	for ek: String in _EXT_MIRROR_KEYS:
		b[ek] = _write_ext(ek, slot, c)
	zzt = LoadTrace.zz(zzt, "valley_purse.gd reconcile:301")
	return c


## Every active reading of the purse the hub surfaces use, for checks.
## Unmounted lazy extended mirrors are omitted so callers asserting all readings equal authority see only live mirrors.
func readings(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {
		"authority": coin(slot),
		"ledger": int(ledger.slot_state(slot).get("coin", -1)) if _ledger_ok(slot) else -1,
		"deeds": progression.property_deeds.get_coin(slot) if _deeds_ok(slot) else -1,
	}
	zzt = LoadTrace.zz(zzt, "valley_purse.gd readings:312")
	for ek: String in _EXT_MIRROR_KEYS:
		var v := _read_ext(ek, slot)
		if v >= 0:
			out[ek] = v
	zzt = LoadTrace.zz(zzt, "valley_purse.gd readings:316")
	return out


func forget(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_base.erase(slot)


func _recompute_load(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if ledger.has_method(&"_recompute_encumbrance"):
		ledger.call(&"_recompute_encumbrance", ledger.slot_state(slot))
