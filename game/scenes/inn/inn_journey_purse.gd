class_name InnJourneyPurse
extends Node
## Lane inn-purse: inside the Sunken Flagon entered through Belorgard's door, the player's purse and satchel are
## the journey's (the valley's WS7 purse and ItemLedger), not the inn's own.
##
## One node under InnEvening (`InnJourneyPurse.of(inn)`), made only on a door entry (`journey_purse` in the travel
## config). `--scene inn` and F7 launches never make it and keep their standalone purse.
##
## The inn has two places that hold the player's money:
##   - the scene's ItemLedger slot `coin` (copper pennies; the hearth, the dice table, the bounty post and the
##     peddler all spend and pay into it, and the HUD's Inventory and Market read it);
##   - the player's Person `wealth` in the inn's PersonStore (crowns in E.FX_ONE fixed point; thefts, fines, bribes
##     and being robbed move it).
## This node keeps one authority (`coin`, copper pennies) for the slot: each frame (and before any read-out, save or
## the walk out) the change made in either holder since the last reconcile is carried into it exactly once, and both
## holders are set back to it. One crown = JourneyPurse.CP_PER_CROWN copper pennies.
## Per player slot; no singletons; no RNG.

const NODE_NAME := "InnJourneyPurse"

var scene: Node = null
var slot := 0
var person := 0
var ledger: ItemLedger = null
var store: Object = null
## The purse in copper pennies (the authority while inside).
var coin := 0
## What came in through the door (handed back with the change on the way out).
var coin_in := 0
var ledger_in: Dictionary = {}
var reconcile_count := 0
## ws7b: the inn's deed_log index at the door; the player's deeds from here on go out with the purse.
var deeds_since := 0
var _base_ledger := 0
var _base_wealth := 0
var _active := false


static func of(inn: Node) -> InnJourneyPurse:
	var n := inn.get_node_or_null(NODE_NAME)
	if n is InnJourneyPurse:
		return n as InnJourneyPurse
	var p := InnJourneyPurse.new()
	p.name = NODE_NAME
	p.scene = inn
	inn.add_child(p)
	return p


## The node under `inn` when it exists (door entries only), else null.
static func find(inn: Node) -> InnJourneyPurse:
	if inn == null:
		return null
	var n := inn.get_node_or_null(NODE_NAME)
	return n as InnJourneyPurse if n is InnJourneyPurse else null


func is_active() -> bool:
	return _active and ledger != null and ledger.is_slot_active(slot)


## Takes the journey's purse and satchel (`jp` = JourneyPurse.capture: {slot, coin_cp, ledger}) into the inn's
## ledger slot and the player's Person. Call after the ledger slot joined and after Opening.apply set the
## background's own coin.
func seed_from(jp: Dictionary, p_ledger: ItemLedger, p_store: Object, p_person: int, p_slot: int) -> Dictionary:
	ledger = p_ledger
	store = p_store
	person = p_person
	slot = p_slot
	coin_in = maxi(0, int(jp.get("coin_cp", 0)))
	ledger_in = (jp.get("ledger", {}) as Dictionary).duplicate(true) if jp.get("ledger") is Dictionary else {}
	if ledger == null:
		return {"ok": false, "reason": "no_ledger"}
	if not ledger_in.is_empty():
		var r: Dictionary = ledger.from_slot_save_dict(slot, ledger_in)
		if not bool(r.get("ok", false)):
			push_warning("InnJourneyPurse: the journey's satchel could not be taken in: %s" % String(r.get("error", "")))
			ledger_in = ledger.to_slot_save_dict(slot)
	_active = true
	_set_all(coin_in)
	var b: Variant = scene.get("bubble") if scene != null else null
	deeds_since = (b.get("deed_log") as Array).size() if b != null else 0
	_leave_empty(jp.get("town_gone", []) as Array, b as Object if b != null else null)
	_keep(jp.get("town_needed", {}) as Dictionary, b as Object if b != null else null)
	return {"ok": true, "coin": coin}


## A regular who has died in the valley (TownLives) keeps their seat no more: the place at the table stays empty.
func _leave_empty(gone: Array, bubble: Object) -> void:
	if store == null or gone.is_empty():
		return
	var any := false
	for id: int in (store.get("persons") as Dictionary):
		var p: Dictionary = (store.get("persons") as Dictionary)[id]
		if String(store.call(&"display_name", id)) in gone and (int(p.flags) & ValleyPeople.E.P_ALIVE) != 0:
			p.flags = int(p.flags) & ~ValleyPeople.E.P_ALIVE
			(store.get("schedule") as Dictionary).erase(id)
			any = true
	if any and bubble != null and not (bubble.get("npcs") as Dictionary).is_empty():
		bubble.call(&"refresh_schedule", true)


## Whom the evening or a running matter still needs (TownDead.needs, by name -> its title) is struck down here and does not die.
func _keep(who: Dictionary, bubble: Object) -> void:
	if bubble == null or store == null:
		return
	for id: int in (bubble.get("npcs") as Dictionary):
		(bubble.get("npcs") as Dictionary)[id].set(&"needed", String(who.get(String(store.call(&"display_name", id)), "")))


func _wealth() -> int:
	if store == null or not (store.get("persons") as Dictionary).has(person):
		return 0
	return int((store.get("persons") as Dictionary)[person].wealth)


func _set_all(c: int) -> void:
	coin = maxi(0, c)
	if ledger != null and ledger.is_slot_active(slot):
		ledger.slot_state(slot)["coin"] = coin
	_base_ledger = coin
	if store != null and (store.get("persons") as Dictionary).has(person):
		var w := JourneyPurse.cp_to_wealth_fx(coin)
		if int((store.get("persons") as Dictionary)[person].wealth) != w:
			(store.get("persons") as Dictionary)[person].wealth = w
			store.call(&"_touch", "persons", person)
	_base_wealth = _wealth()


## Carries the change made in the ledger or the Person since the last call into the purse, then sets both back to
## it. Returns the purse (copper pennies).
func reconcile() -> int:
	if not is_active():
		return coin
	var dl := int(ledger.slot_state(slot).get("coin", 0)) - _base_ledger
	var dw := JourneyPurse.wealth_fx_delta_to_cp(_wealth() - _base_wealth)
	if dl != 0 or dw != 0:
		reconcile_count += 1
		_set_all(coin + dl + dw)
	return coin


func _process(_dt: float) -> void:
	if _active:
		reconcile()


## Every reading of the purse inside: the authority, the ledger (Inventory / Market), the Person's crowns in
## pennies, the hearth's and the peddler's purses.
func readings() -> Dictionary:
	reconcile()
	var r := {
		"authority": coin,
		"ledger": int(ledger.slot_state(slot).get("coin", -1)) if is_active() else -1,
		"person": JourneyPurse.wealth_fx_delta_to_cp(_wealth()),
	}
	for k: String in ["hearth_activities", "patron_tales_gear"]:
		var n: Variant = scene.get(k) if scene != null else null
		if n is Node and is_instance_valid(n) and (n as Node).has_method(&"get_slot_silver"):
			r[k] = int((n as Node).call(&"get_slot_silver", slot))
	return r


## What goes back out through the door: {slot, coin_in, coin_out, ledger_in, ledger_out, cp_per_crown}.
func export_out() -> Dictionary:
	if not is_active():
		return {}
	reconcile()
	return {
		"slot": slot,
		"coin_in": coin_in,
		"coin_out": coin,
		"ledger_in": ledger_in.duplicate(true),
		"ledger_out": ledger.to_slot_save_dict(slot),
		"cp_per_crown": JourneyPurse.CP_PER_CROWN,
		"deeds": InnDeedsBridge.export_from_inn(scene.get("bubble") if scene != null else null, slot, person, deeds_since),
	}


## For a save made inside (the inn's BUBL/PSTR section): the door's purse and the satchel as they are now.
func to_save_dict() -> Dictionary:
	var out := export_out()
	if out.is_empty():
		return {}
	out["schema"] = 1
	return out


## A save made inside, loaded inside: the purse and satchel as they were saved; the walk out hands back the change
## from the purse that came in through the door.
func from_save_dict(d: Dictionary) -> Dictionary:
	if ledger == null or int(d.get("schema", 0)) != 1 or int(d.get("slot", slot)) != slot:
		return {"ok": false, "reason": "bad_journey_purse"}
	var lout: Dictionary = d.get("ledger_out", {}) if d.get("ledger_out") is Dictionary else {}
	if not lout.is_empty():
		var r: Dictionary = ledger.from_slot_save_dict(slot, lout)
		if not bool(r.get("ok", false)):
			return {"ok": false, "reason": String(r.get("error", "ledger"))}
	coin_in = int(d.get("coin_in", coin_in))
	if d.get("ledger_in") is Dictionary:
		ledger_in = (d["ledger_in"] as Dictionary).duplicate(true)
	_active = true
	_set_all(int(d.get("coin_out", coin)))
	return {"ok": true, "coin": coin}
