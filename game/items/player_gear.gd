class_name PlayerGear
extends RefCounted
## Items lane: what one player slot does with their things. The ItemLedger holds the truth (items, what is worn, the
## quick bar); this is the rules between a wish and the ledger: what goes in which hand or on which layer, what a two-
## handed weapon asks of a shield, what a press of a quick key means. Every change goes through `submit` (the session's
## command bus when there is one), so a second player or a host sees the same commands. WeaponLoadoutController is only
## ever written from here (sync_loadout). No node, no singleton, no drawing.

signal changed(player_slot: int)

const ERR_WORDS := {
	"broken": "It is broken. A smith must remake it first.",
	"nowhere": "That is not a thing to wear or wield.",
	"away": "You do not have it on you.",
	"gone": "You no longer have that.",
}

var ledger: ItemLedger
var slot: int = 0
## func(op: StringName, args: Dictionary) -> Dictionary; the ledger itself when unset (tests, scenes with no session).
var submit: Callable = Callable()


func _init(p_ledger: ItemLedger = null, p_slot: int = 0, p_submit: Callable = Callable()) -> void:
	ledger = p_ledger
	slot = p_slot
	submit = p_submit


## The gear of `player_slot` in a booted session, through its command bus.
static func of(session: Object, player_slot: int) -> PlayerGear:
	var m9: Object = session.get("m9_world") if session != null else null
	var led: ItemLedger = m9.get("item_ledger") as ItemLedger if m9 != null else null
	if led == null:
		return null
	var g := PlayerGear.new(led, player_slot)
	if session.has_method(&"submit_sim_command"):
		g.submit = func(op: StringName, args: Dictionary) -> Dictionary: return session.call(&"submit_sim_command", player_slot, op, args)
	return g


func active() -> bool:
	return is_instance_valid(ledger) and ledger.is_slot_active(slot)


func _do(op: StringName, args: Dictionary) -> Dictionary:
	var r: Dictionary = submit.call(op, args) if submit.is_valid() else ledger.submit_command(slot, String(op), args)
	return r


func _no(key: String) -> Dictionary:
	return {"ok": false, "error": String(ERR_WORDS.get(key, key)), "why": key}


# ------------------------------------------------------------------------------------------- reading

func item(iid: int) -> ItemModel:
	return ledger.get_item(slot, iid) if active() and iid != 0 else null


func worn(equip_slot: String) -> ItemModel:
	if not active():
		return null
	return item(int((ledger.slot_state(slot)["equipment"] as Dictionary).get(equip_slot, 0)))


func slot_of(iid: int) -> String:
	if active() and iid != 0:
		var eq: Dictionary = ledger.slot_state(slot)["equipment"]
		for k: String in eq:
			if int(eq[k]) == iid:
				return k
	return ""


func in_hand() -> ItemModel:
	return worn("main_hand")


func quick(cell: int) -> Dictionary:
	var q := ledger.quickbar(slot) if active() else ItemLedger.empty_quickbar()
	return q[cell - 1] if cell >= 1 and cell <= q.size() else {}


func quick_cell_of(iid: int) -> int:
	for c in range(1, ItemLedger.QUICK_CELLS + 1):
		if iid != 0 and int(quick(c).get("item_id", 0)) == iid:
			return c
	return 0


## Items that are one thing to a player lie in one stack: the same thing of the same make and state. Worn things and
## weapons stand alone. [{item, ids, count, weight_kg}], in the order they were come by.
func stacks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var at := {}
	for it: ItemModel in (ledger.list_items(slot) if active() else []):
		var key := stack_key(it)
		if key != "" and slot_of(it.item_id) == "" and at.has(key):
			var s: Dictionary = out[int(at[key])]
			(s["ids"] as Array).append(it.item_id)
			s["count"] = int(s["count"]) + 1
			s["weight_kg"] = float(s["weight_kg"]) + it.effective_weight_kg()
			continue
		if key != "" and slot_of(it.item_id) == "":
			at[key] = out.size()
		out.append({"item": it, "ids": [it.item_id], "count": 1, "weight_kg": it.effective_weight_kg()})
	return out


static func stack_key(it: ItemModel) -> String:
	var by_the_handful := it.base_id.begins_with("wpn.thrown.")        # javelins and knives are counted, as arrows are
	if (not GearCatalog.kind(it) in [&"food", &"potion", &"tool"] and not by_the_handful) or it.promoted or it.custom_name != "":
		return ""
	return "%s|%s|%s|%s%s" % [it.base_id, GearCatalog.title(it) if ArrowStock.is_stock(it) else it.display_name, GearCatalog.band(it), it.is_stolen(),
		"|%d" % int(it.craft_profile[TableRules.COOKED_KEY]) if it.craft_profile.has(TableRules.COOKED_KEY) else ""]     # cloud W: one pot, one stack


## Another of the same make of thing in the pack (thrown weapons: the next to hand), or null.
func next_alike(it: ItemModel) -> ItemModel:
	for o: ItemModel in (ledger.list_items(slot) if active() else []):
		if o.item_id != it.item_id and o.base_id == it.base_id and slot_of(o.item_id) == "" and String(o.condition.get("state", "sound")) != "broken":
			return o
	return null


## What is on in each place a new piece would take: the item to compare it with (null = nothing there).
func rival_of(it: ItemModel) -> ItemModel:
	for s: String in GearCatalog.slots_for(it):
		var w := worn(s)
		if w != null and w != it:
			return w
	return null


# ------------------------------------------------------------------------------------------- wearing and wielding

## Puts it on or takes it in hand. `where` "" picks the item's own place. A two-handed weapon leaves the shield on the
## arm's strap: it hangs on the back until a one-handed weapon comes to hand again (WeaponLoadoutController).
func equip(iid: int, where := "") -> Dictionary:
	var it := item(iid)
	if it == null:
		return _no("gone")
	if ledger.is_away(slot, iid):
		return _no("away")
	if String(it.condition.get("state", "sound")) == "broken":
		return _no("broken")
	var may := GearCatalog.slots_for(it)
	if may.is_empty() or (where != "" and not where in may):
		return _no("nowhere")
	var to := where
	if to == "":
		to = may[0]
		if to in GearCatalog.TWO_RING_SLOTS and worn(to) != null and worn("ring_1") == null:
			to = "ring_1"
	var r := _do(&"equip_item", {"item_id": iid, "equip_slot": to})
	if bool(r.get("ok", false)):
		r["equip_slot"] = to
		if GearCatalog.kind(it) == &"weapon" and quick_cell_of(iid) == 0:
			quick_add(iid)
		changed.emit(slot)
	return r


func unequip(where: String) -> Dictionary:
	if worn(where) == null:
		return _no("gone")
	var r := _do(&"unequip_item", {"equip_slot": where})
	if bool(r.get("ok", false)):
		changed.emit(slot)
	return r


func toggle(iid: int) -> Dictionary:
	var on := slot_of(iid)
	return unequip(on) if on != "" else equip(iid)


# ------------------------------------------------------------------------------------------- the quick bar

func set_quick(cell: int, entry: Dictionary) -> Dictionary:
	var args := entry.duplicate()
	args["cell"] = cell
	var r := _do(&"set_quick", args)
	if bool(r.get("ok", false)):
		changed.emit(slot)
	return r


## The spells this hero can ready: a staff that answers to spells is what casts them.
func spells() -> Array[String]:
	var out: Array[String] = []
	if active() and ledger.list_items(slot).any(func(it: ItemModel) -> bool: return GearCatalog.is_focus(it)):
		out.assign(ValleyGear.SPELLS)
	return out


## Puts a spell on a cell: `cell` 0 finds a free one, the last three first.
func quick_spell(spell: String, cell := 0) -> int:
	var to := cell
	if to == 0:
		for c: int in [5, 6, 7, 4, 3, 2, 1]:
			if String(quick(c).get("name", "")) == spell:
				return c
		for c: int in [5, 6, 7, 4, 3, 2, 1]:
			if quick(c).is_empty():
				to = c
				break
	return to if to != 0 and bool(set_quick(to, {"kind": "spell", "name": spell}).get("ok", false)) else 0


## Puts it on the first free cell. A full bar is left as the player made it.
func quick_add(iid: int) -> int:
	if quick_cell_of(iid) != 0:
		return quick_cell_of(iid)
	for c in range(1, ItemLedger.QUICK_CELLS + 1):
		if quick(c).is_empty():
			return c if bool(set_quick(c, {"kind": "item", "item_id": iid}).get("ok", false)) else 0
	return 0


## What pressing a quick cell means now: {do: "hold" | "stow" | "wear" | "use" | "spell" | "", item, name}. The weapon in
## hand, pressed again, is put away: empty hands are a choice.
func quick_verb(cell: int) -> Dictionary:
	var e := quick(cell)
	if String(e.get("kind", "")) == "spell":
		return {"do": "spell", "name": String(e["name"]), "item": null}
	var it := item(int(e.get("item_id", 0)))
	if it == null:
		return {"do": "", "item": null}
	if not GearCatalog.slots_for(it).is_empty():
		var on := slot_of(it.item_id)
		if on == "main_hand":
			return {"do": "stow", "item": it}
		return {"do": "hold" if GearCatalog.kind(it) == &"weapon" else ("take_off" if on != "" else "wear"), "item": it}
	return {"do": "use" if GearCatalog.use_of(it) != "" else "", "item": it}


## Presses quick cell `cell`. Wielding is done here; `use` and `spell` come back for the scene to carry out (use_item).
func press(cell: int) -> Dictionary:
	var v := quick_verb(cell)
	var it: ItemModel = v["item"]
	match String(v["do"]):
		"hold", "wear":
			v.merge(equip(it.item_id), true)
		"stow":
			v.merge(unequip("main_hand"), true)
		"take_off":
			v.merge(unequip(slot_of(it.item_id)), true)
		"use":
			v.merge(use_item(it.item_id), true)
		"spell":
			v["ok"] = true
		_:
			v["ok"] = false
	return v


## The next weapon on the quick bar comes to hand. Returns its cell (0 = there is no other).
func cycle(delta := 1) -> int:
	var here := quick_cell_of(int(in_hand().item_id) if in_hand() != null else 0)
	var n := here
	for _i in ItemLedger.QUICK_CELLS:
		n = wrapi(n + (1 if delta >= 0 else -1), 1, ItemLedger.QUICK_CELLS + 1)
		var it := item(int(quick(n).get("item_id", 0)))
		if n != here and it != null and GearCatalog.kind(it) == &"weapon" and String(it.condition.get("state", "")) != "broken":
			return n if bool(equip(it.item_id, "main_hand").get("ok", false)) else 0
	return 0


# ------------------------------------------------------------------------------------------- using, leaving, taking

## Eats, drinks, binds or whets with it. {ok, use, food, heal, spent}: the scene gives the body what it names.
## The next one of the same stack takes its place on the quick bar.
func use_item(iid: int) -> Dictionary:
	var it := item(iid)
	if it == null:
		return _no("gone")
	if ledger.is_away(slot, iid):
		return _no("away")
	var how := GearCatalog.use_of(it)
	if how == "":
		return {"ok": false, "error": "There is nothing to do with it here.", "why": "no_use"}
	var row := GearCatalog.thing_row(it.base_id)
	var out := {"ok": true, "use": how, "food": GearCatalog.food_of(it), "heal": float(row.get("heal", 0.0)), "title": GearCatalog.title(it), "spent": false, "base": it.base_id, "base_id": it.base_id, "item_id": iid}
	if how == "whet":
		var w := in_hand()
		if w == null or not GearCatalog.kind(w) == &"weapon":
			return {"ok": false, "error": "Take a blade in hand first.", "why": "no_blade"}
		if not MendRules.stone_will_do(w):   # cloud W: a stone keeps an edge; a worn blade wants the forge
			return {"ok": false, "error": MendRules.word("whet_worn"), "why": "worn"}
		if int(w.condition["durability_hits"]) >= int(w.condition["max_durability_hits"]) or not bool(_do(&"repair_item", {"item_id": w.item_id}).get("ok", false)):
			return {"ok": false, "error": "The edge wants nothing.", "why": "sharp"}
		changed.emit(slot)
		return out
	if bool(row.get("keeps", false)):
		return out
	var cell := quick_cell_of(iid)
	var key := stack_key(it)
	var r := {"ok": false}
	if submit.is_valid():
		r = submit.call(&"consume_item", {"item_id": iid})
	else:
		r["ok"] = ledger.remove_item(slot, iid) != null
	if not bool(r.get("ok", false)):
		return r
	out["spent"] = true
	var done: Dictionary = r["result"] if r.get("result") is Dictionary else r
	var ate: Dictionary = (done.get("effect", {}) as Dictionary).get("meal", {}) if done.get("effect") is Dictionary else {}
	if not ate.is_empty():               # cloud W: what a cooked dish did (TableRules)
		out["food"] = float(out["food"]) * float(ate["food_share"])
		out["meal_line"] = String(ate["line"])
	if cell != 0 and key != "":
		for other: ItemModel in ledger.list_items(slot):
			if stack_key(other) == key:
				set_quick(cell, {"kind": "item", "item_id": other.item_id})
				break
	changed.emit(slot)
	return out


## Lays it down in the world. `place`: {settlement, pos: [x, y, z]}; one heap a call unless `heap` names an old one.
func drop(iid: int, place: Dictionary, heap := "") -> Dictionary:
	if item(iid) == null:
		return _no("gone")
	var cid := heap
	if cid == "":
		var n := 1
		while (ledger.slot_state(slot)["containers"] as Dictionary).has("ground.%d" % n):
			n += 1
		cid = "ground.%d" % n
	return put_away(iid, cid, place)


func put_away(iid: int, container_id: String, place: Dictionary = {}) -> Dictionary:
	var r := _do(&"put_away", {"item_id": iid, "container_id": container_id, "place": place})
	if bool(r.get("ok", false)):
		r["container_id"] = container_id
		changed.emit(slot)
	return r


func take_up(iid: int) -> Dictionary:
	var r := _do(&"take_up", {"item_id": iid})
	if bool(r.get("ok", false)):
		changed.emit(slot)
	return r


## Heaps this slot has left on the ground: [{id, place, items}].
func heaps() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if active():
		var conts: Dictionary = ledger.slot_state(slot)["containers"]
		for cid: String in conts:
			if cid.begins_with("ground."):
				out.append({"id": cid, "place": (conts[cid] as Dictionary).get("place", {}), "items": ledger.list_away(slot, cid)})
	return out


## Takes a thing found in the world (loot, a purchase) into the pack. A first weapon goes straight to empty hands; food
## and weapons take a free quick cell.
func take_new(it: ItemModel, to_hand := true) -> Dictionary:
	if not active() or it == null:
		return _no("gone")
	it.holder_id = int(ledger.slot_state(slot).get("person_id", 0))
	var r := ledger.add_item(slot, it)
	if not bool(r.get("ok", false)):
		return r
	var iid := int(r["item_id"])
	if GearCatalog.kind(it) == &"weapon":
		quick_add(iid)
		if to_hand and in_hand() == null:
			r["in_hand"] = bool(equip(iid).get("ok", false))
	changed.emit(slot)
	return r


## A journey saved before the quick bar kept four weapons beside the ledger. They were that hero's, so they become real
## things he owns: any the ledger does not hold yet is made, and the bar and hand are set as they were. Once.
func adopt_old_loadout(d: Dictionary, ctx: Dictionary) -> int:
	if not active() or not d.get("slots") is Dictionary or (d["slots"] as Dictionary).is_empty():
		return 0
	for c in range(1, ItemLedger.QUICK_CELLS + 1):
		if not quick(c).is_empty():
			return 0
	var made := 0
	var held := 0
	var used := {}
	for n in range(1, 5):
		var e: Dictionary = (d["slots"] as Dictionary).get(str(n), {})
		var wid := String(e.get("weapon_id", ""))
		if wid == "" or wid.begins_with("wpn.unarmed."):
			continue
		var iid := 0
		for it: ItemModel in ledger.list_items(slot):
			if it.base_id == wid and not used.has(it.item_id):
				iid = it.item_id
				break
		if iid == 0:
			var c := ctx.duplicate()
			c["salt"] = 40 + n
			var it := GearMaker.make(ledger.data, wid, c, {"tier": String(e.get("material_tier", "steel")), "focus": String(e.get("archetype", "")) == "spell_staff"})
			iid = int(ledger.add_item(slot, it).get("item_id", 0)) if it != null else 0
			made += 1
		used[iid] = true
		ledger.submit_command(slot, "set_quick", {"cell": n, "kind": "item", "item_id": iid})
		if n == int(d.get("active_slot", 1)):
			held = iid
		var sid := String(e.get("shield_id", ""))
		if sid != "" and worn("off_hand") == null:
			var c2 := ctx.duplicate()
			c2["salt"] = 50 + n
			var sh := GearMaker.make(ledger.data, sid, c2, {"tier": String(e.get("material_tier", "steel"))})
			if sh != null:
				ledger.add_item(slot, sh, "off_hand")
				made += 1
	if held != 0:
		ledger.submit_command(slot, "equip_item", {"item_id": held, "equip_slot": "main_hand"})
	changed.emit(slot)
	return made


# ------------------------------------------------------------------------------------------- the hands

## Writes the ledger's truth into the scene's loadout controller: the seven cells, what is in hand, the shield.
func sync_loadout(lo: WeaponLoadoutController) -> void:
	if lo == null:
		return
	var off := worn("off_hand")
	var shield := off if off != null and GearCatalog.kind(off) == &"shield" else null
	var hand := in_hand()
	var on := 0
	for c in range(1, WeaponLoadoutController.SLOT_COUNT + 1):
		var it := item(int(quick(c).get("item_id", 0)))
		lo.set_slot_gear(c, GearCatalog.weapon_view(it, shield))
		if it != null and it == hand:
			on = c
	lo.off_hand = {"shield_id": shield.base_id, "shield_kind": WeaponMeshFactory.map_shield_id_to_kind(shield.base_id), "material_tier": GearCatalog.tier_of(shield)} if shield != null else {}
	lo.set_slot_gear(0, GearCatalog.weapon_view(hand, shield) if on == 0 else {})
	if lo.active_slot != on:
		lo.select_slot(on)


## Share of a blow of `type` ("cut" | "pierce" | "crush") that what is worn turns at `zone` (head, torso, arms, legs):
## layers one over another, each by how much of the zone it covers.
func turned(zone: String, type: String, pierce := 0.0) -> float:
	if not active():
		return 0.0
	var through := 1.0
	var eq: Dictionary = ledger.slot_state(slot)["equipment"]
	for k: String in eq:
		var it := item(int(eq[k]))
		if it == null or GearCatalog.kind(it) != &"armour":
			continue
		var cover := float((GearCatalog.armour_row(GearCatalog.armour_base(it)).get("coverage", {}) as Dictionary).get(zone, 0.0))
		var red := float(GearCatalog.reduce_of(it).get(type, 0.0)) * (1.0 - clampf(pierce, 0.0, 0.9))
		through *= 1.0 - cover * red
	return clampf(1.0 - through + SiteLoot.ward(ledger, slot, type), 0.0, 0.85)   # cloud DB loot: a set worn together
