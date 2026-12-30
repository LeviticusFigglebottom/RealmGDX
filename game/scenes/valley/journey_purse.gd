class_name JourneyPurse
extends RefCounted
## Lane inn-purse: the player's one journey purse and item ledger across the Sunken Flagon's door, and the wizard
## background's starting coin and kit, applied once when a journey starts.
##
## Units: the valley purse (WS7, ValleySurfaces and every mirror) counts copper pennies (cp). The New Journey
## wizard and the inn's people (PersonStore `wealth`, fixed point E.FX_ONE) count crowns. One crown is
## CP_PER_CROWN copper pennies, everywhere.
##
## Across the door (RealmLauncher.enter_interior / leave_interior, FlagonDoor):
##   - in: `capture(session, slot)` is the `journey_purse` key of the door's travel config: the purse in cp and the
##     slot's ItemLedger as its save dict. The inn seeds its own ledger and the player's PersonStore wealth from it
##     (InnJourneyPurse);
##   - out: the inn hands back `{coin_in, coin_out, ledger_in, ledger_out}` (InnJourneyPurse.export_out) and
##     `apply_return(session, slot, ret)` puts the change into the valley's purse and ledger, so the six readings
##     (authority, ledger, deeds, Market, Inventory, Companions) equal the inn's at the threshold.
## Per player slot; no singletons; no RNG.

const CP_PER_CROWN := 10
const FX_ONE := 65536
const KIT_PREFIX := "kit."
const KIT_FRESHNESS := "kept"
const KIT_QUALITY := "common"
const KIT_UNIT_KG := 1.0


## Crowns (whole) to copper pennies.
static func crowns_to_cp(crowns: int) -> int:
	return maxi(0, crowns) * CP_PER_CROWN


## A purse in copper pennies as PersonStore wealth (crowns in E.FX_ONE fixed point; fractions of a crown kept).
static func cp_to_wealth_fx(cp: int) -> int:
	return (maxi(0, cp) * FX_ONE) / CP_PER_CROWN


## A change of PersonStore wealth (fixed-point crowns) in copper pennies, rounded to the nearest penny.
static func wealth_fx_delta_to_cp(dw: int) -> int:
	var num := dw * CP_PER_CROWN
	if num >= 0:
		return (num + FX_ONE / 2) / FX_ONE
	return -((-num + FX_ONE / 2) / FX_ONE)


# ------------------------------------------------------------------ across the door

static func _ledger(session: Object) -> ItemLedger:
	if session == null:
		return null
	var m9: Variant = session.get("m9_world")
	if m9 == null:
		return null
	var led: Variant = (m9 as Object).get("item_ledger")
	return led as ItemLedger if led is ItemLedger else null


## The purse and ledger `slot` carries through the door: {slot, coin_cp, ledger}. Empty when the slot has no purse.
static func capture(session: Object, slot: int) -> Dictionary:
	if session == null or session.get("purse") == null:
		return {}
	var purse: ValleyPurse = session.get("purse") as ValleyPurse
	var c := purse.reconcile(slot)
	if c < 0:
		return {}
	var led := _ledger(session)
	var ld: Dictionary = led.to_slot_save_dict(slot) if led != null and led.is_slot_active(slot) else {}
	var dl: Variant = session.get("deeds")
	var st: Variant = (dl as Object).get("store") if dl is Object else null
	var out := {"slot": slot, "coin_cp": c, "ledger": ld, "cp_per_crown": CP_PER_CROWN,
		"town_gone": TownLives.gone_names((st as Object).get("lives") as Dictionary) + InnDeedsBridge.slain(st as Object) if st is Object else []}      # who will not be at their table
	if session is ValleySession and st is Object:
		out["town_needed"] = TownDead.all_needed(session as ValleySession)      # who may not die at their table
	if session.has_meta(&"tie_partners") and (session.get_meta(&"tie_partners") as Dictionary).has(slot):
		out["tie_partner"] = String((session.get_meta(&"tie_partners") as Dictionary)[slot])     # who of Belorgard he has a past with (Opening.apply)
	return out


static func _goods_in(ledger_dict: Dictionary, good: StringName) -> int:
	var comms: Dictionary = ledger_dict.get("commodities", {}) if ledger_dict.get("commodities") is Dictionary else {}
	var row: Variant = comms.get(ValleyPurse.stack_key(good), null)
	return int((row as Dictionary).get("count", 0)) if row is Dictionary else 0


## The inn's purse and ledger back in the valley (after the travel snapshot is restored). The coin and market-goods
## changes made inside go into ValleySurfaces (the authority), the ledger becomes the inn's, then every mirror is
## set to the authority. Returns {ok, coin_before, coin_after, delta_cp, goods_delta, readings}.
static func apply_return(session: Object, slot: int, ret: Dictionary) -> Dictionary:
	if session == null or ret.is_empty() or session.get("purse") == null or session.get("surfaces") == null:
		return {"ok": false, "reason": "no_purse"}
	if int(ret.get("slot", slot)) != slot:
		return {"ok": false, "reason": "other_slot"}
	var purse: ValleyPurse = session.get("purse") as ValleyPurse
	var surfaces: ValleySurfaces = session.get("surfaces") as ValleySurfaces
	if not surfaces.has_player(slot):
		return {"ok": false, "reason": "slot_not_joined"}
	var before := purse.reconcile(slot)
	var delta := int(ret.get("coin_out", 0)) - int(ret.get("coin_in", 0))
	var lin: Dictionary = ret.get("ledger_in", {}) if ret.get("ledger_in") is Dictionary else {}
	var lout: Dictionary = ret.get("ledger_out", {}) if ret.get("ledger_out") is Dictionary else {}
	var goods_delta := {}
	for g: StringName in ValleyPurse.GOODS:
		var dg := _goods_in(lout, g) - _goods_in(lin, g)
		if dg != 0:
			surfaces.credit_goods(slot, g, dg)
			goods_delta[String(g)] = dg
	if delta != 0:
		surfaces.credit_coin(slot, delta)
	var led := _ledger(session)
	var led_ok := true
	if led != null and not lout.is_empty():
		led_ok = bool(led.from_slot_save_dict(slot, lout).get("ok", false))
	purse.adopt(slot)
	return {"ok": led_ok, "coin_before": before, "coin_after": purse.coin(slot), "delta_cp": delta,
		"goods_delta": goods_delta, "readings": purse.readings(slot)}


# ------------------------------------------------------------------ the background's start (New Journey)

## A gear name from the wizard ("Iron Arming Sword") as a ledger commodity id ("kit.iron_arming_sword").
static func kit_id(gear_name: String) -> String:
	var out := ""
	var last_us := true
	for ch: String in gear_name.strip_edges().to_lower():
		var ok := (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9")
		if ok:
			out += ch
			last_us = false
		elif not last_us:
			out += "_"
			last_us = true
	out = out.trim_suffix("_")
	return KIT_PREFIX + out if out != "" else ""


static func kit_stack_key(id: String) -> String:
	return "%s|%s|%s" % [id, KIT_FRESHNESS, KIT_QUALITY]


## Applies the wizard background's starting coin and kit to `slot` once, on a fresh journey: the purse becomes
## `starting_coin` crowns in copper pennies (replacing the default starting purse). The `starting_gear` is in the ledger
## already, as real items (StartGear). Returns the record kept in `journey["background_start"]`; empty when the background
## carries neither.
static func apply_background_start(session: Object, slot: int, bg: Dictionary) -> Dictionary:
	if session == null or bg.is_empty() or session.get("purse") == null or session.get("surfaces") == null:
		return {}
	var has_coin := bg.has("starting_coin")
	var gear: Array = bg.get("starting_gear", []) if bg.get("starting_gear") is Array else []
	if not has_coin and gear.is_empty():
		return {}
	var purse: ValleyPurse = session.get("purse") as ValleyPurse
	var surfaces: ValleySurfaces = session.get("surfaces") as ValleySurfaces
	if not surfaces.has_player(slot):
		return {}
	var before := purse.reconcile(slot)
	var rec := {"slot": slot, "cp_per_crown": CP_PER_CROWN, "purse_before_cp": before}
	if has_coin:
		var crowns := maxi(0, int(bg["starting_coin"]))
		var want := crowns_to_cp(crowns)
		surfaces.credit_coin(slot, want - surfaces.coin_of(slot))
		rec["starting_coin_crowns"] = crowns
	var kit: Array = []
	var led := _ledger(session)
	if led != null and led.is_slot_active(slot):
		# Items lane: the things themselves came with the person (StartGear, as the slot joined); this keeps their names.
		for g: Variant in gear:
			var id := kit_id(String(g))
			if id != "":
				kit.append(id)
		if led.has_method(&"_recompute_encumbrance"):
			led.call(&"_recompute_encumbrance", led.slot_state(slot))
	purse.adopt(slot)
	rec["kit"] = kit
	rec["purse_cp"] = purse.coin(slot)
	return rec
