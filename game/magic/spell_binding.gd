class_name SpellBinding
extends RefCounted
## Cloud SK magic (docs/cloud/sk/MAGIC.md, "A spell bound to a blade"; spec P27, A113): a written touch bound to the
## weapon in the hand. Rules: data/magic/walked.json "binding" and bodies.blow; words: the theme's "binding".
##
##   on the item    craft_profile.binding = {school, left, max, seal, lasts_m, k_m}: how many blows are left in it. Written
##                  by the ledger command `set_binding` alone (set_on), saved and carried with the item wherever it goes;
##   on the binder  SpellCraft's list of the seals he holds (per slot, saved): each keeps `hold_will` of his pool back.
##                  A blade answers only the hand that holds its seal: a buyer's, a thief's or a friend's has a plain blade,
##                  and the binder pays for it still until its blows are spent or he lets go of it at a table.
##
## A blow (DungeonFight.land_swing -> on_blow) lays the school's touch through SpellField, which owns every status. The
## town's view of a feared or banned school on a drawn blade is MagicLaw's (mind). Static functions, no state, no RNG.

const KEY := "binding"
const OP := &"set_binding"


static func rules() -> Dictionary:
	return SpellCraft.rules().get("binding", {})


# ------------------------------------------------------------------ on the item

## The binding on a thing: {} for none. `left` 0: spent, and only the table wakes it.
static func of_item(it: ItemModel) -> Dictionary:
	var v: Variant = it.craft_profile.get(KEY, {}) if is_instance_valid(it) else {}
	return v if v is Dictionary else {}


## What may stand on an item: numbers inside their bounds, a school the data binds; {} for anything else.
static func clean(b: Variant) -> Dictionary:
	if not (b is Dictionary) or not (String((b as Dictionary).get("school", "")) in (rules().get("schools", []) as Array)):
		return {}
	var top := maxi(1, int(rules().get("charges", 1)))
	return {"school": String(b["school"]), "left": clampi(int(b.get("left", 0)), 0, top), "max": top, "seal": String(b.get("seal", "")),
		"lasts_m": clampi(int(b.get("lasts_m", 1000)), 250, 2000), "k_m": clampi(int(b.get("k_m", 1000)), 250, 1500)}


## ItemLedger.submit_command's handler for `set_binding` {item_id, binding}: {} takes the binding off.
static func set_on(st: Dictionary, args: Dictionary) -> Dictionary:
	var it: ItemModel = (st["items"] as Dictionary).get(int(args.get("item_id", 0)), null)
	if it == null:
		return {"ok": false, "error": "no such item"}
	var b := clean(args.get("binding", {}))
	if b.is_empty():
		it.craft_profile.erase(KEY)
	else:
		it.craft_profile[KEY] = b
	return {"ok": true, "item_id": it.item_id}


## GearCatalog.title's hook: the thing's name with what is bound in it, wherever that name is read (HUD, quick bar, card).
static func titled(it: ItemModel, plain: String) -> String:
	var b := of_item(it)
	return plain if b.is_empty() else word("title" if int(b.get("left", 0)) > 0 else "title_spent",
		{"name": plain, "school": ValleyMagicLife.school_name(String(b["school"])), "left": int(b.get("left", 0))})


static func word(id: String, fill: Dictionary = {}) -> String:
	var d: Variant = DataPacks.theme_json("magic/walked.json")
	var w: Variant = ((d as Dictionary).get(KEY, {}) as Dictionary).get(id, "") if d is Dictionary else ""
	return String(w).format(fill)


## Whether a struck blow of this weapon can carry a spell at all: "" or the reason (binding.refuse.<reason>).
static func refuses(it: ItemModel) -> String:
	if not is_instance_valid(it) or GearCatalog.kind(it) != &"weapon" or it.base_id.begins_with("wpn.unarmed."):
		return "no_weapon"
	if GearCatalog.is_focus(it):
		return "staff"
	if it.base_id.begins_with("wpn.thrown.") or String(GearCatalog.moveset(it).get("family", "")) == "ranged":
		return "shot"
	return "loan" if it.craft_spec.has(ValleyGear.LOAN_KEY) else ""


# ------------------------------------------------------------------ on the binder

## The Will a slot's bindings keep back from its pool (ValleySpellCaster.will_of). 0 with no session or no binding.
static func held_will(session: Object, slot: int) -> float:
	if slot < 0 or not is_instance_valid(session):
		return 0.0
	var gs := session.get(&"game_session") as GameSession
	var c := gs.get_subsystem(SpellCraft.SUB_NAME) as SpellCraft if is_instance_valid(gs) else null
	return float(rules().get("hold_will", 0.0)) * float(c.bound(slot).size()) if is_instance_valid(c) else 0.0


static func _ledger(c: SpellCraft) -> ItemLedger:
	var m9: Object = c.session.get(&"m9_world") as Object if c != null and c.session != null else null
	return m9.get(&"item_ledger") as ItemLedger if m9 != null else null


static func in_hand(c: SpellCraft, slot: int) -> ItemModel:
	var led := _ledger(c)
	if led == null or not led.is_slot_active(slot):
		return null
	return led.get_item(slot, int((led.slot_state(slot)["equipment"] as Dictionary).get("main_hand", 0)))


## The thing a seal is on, if this slot still owns it anywhere (on him, in his chest, on the ground).
static func item_of(c: SpellCraft, slot: int, seal: String) -> ItemModel:
	var led := _ledger(c)
	if led != null and led.is_slot_active(slot):
		for it: ItemModel in (led.slot_state(slot)["items"] as Dictionary).values():
			if String(of_item(it).get("seal", "")) == seal:
				return it
	return null


## The practice a binding asks: the better of the two magic skills before a school is chosen, then the school's own.
static func practised(c: SpellCraft, slot: int, school := "") -> bool:
	return int(c.practice(slot, "schools" if school != "" else "forms", school)["level"]) >= int(rules().get("level", 0))


## The written spells of his book that a blow can carry: [{index, recipe}].
static func pages(c: SpellCraft, slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var book := c.bridge().spellbook_of(slot)
	for i in book.size():
		if String(book[i].get("form", "")) in (rules().get("forms", []) as Array) and String(book[i].get("substance", "")) in (rules().get("schools", []) as Array):
			out.append({"index": i, "recipe": book[i]})
	return out


static func price(renew: bool) -> Dictionary:
	return (rules().get("renew", {}) if renew else rules()) as Dictionary


## What of the price he does not carry: {good: how many he is short}.
static func lacks(c: SpellCraft, slot: int, renew: bool) -> Dictionary:
	var out := {}
	var cost: Dictionary = price(renew).get("cost", {})
	for g: String in cost.get("goods", {}):
		var short := int(cost["goods"][g]) - int((c.session.get(&"surfaces") as Object).call(&"goods_of", slot, StringName(g)))
		if short > 0:
			out[g] = short
	for f: String in cost.get("flora", {}):
		var short := int(cost["flora"][f]) - StationCraft.flora_count(c.session, slot, f)
		if short > 0:
			out[f] = short
	return out


## Whether the weapon in hand can be bound (or its own binding renewed) now: {ok, reason, lacks, minutes}. `school` "" asks
## before one is chosen. reason: refuses()' or "level" | "no_page" | "full" | "rot_today" | "nothing" | "unknown" | "goods".
static func check(c: SpellCraft, slot: int, school := "", renew := false) -> Dictionary:
	var it := in_hand(c, slot)
	var b := of_item(it)
	var out := {"ok": false, "reason": refuses(it), "lacks": {}, "minutes": int(price(renew).get("minutes", 0))}
	if String(out["reason"]) != "":
		return out
	if renew:
		school = String(b.get("school", ""))
	var mine := c.holds(slot, String(b.get("seal", "")))
	if renew and (b.is_empty() or (mine and int(b["left"]) >= int(b["max"]))):
		out["reason"] = "nothing"
	elif renew and not c.knows(slot, "schools", school):
		out["reason"] = "unknown"
	elif not practised(c, slot, school):
		out["reason"] = "level"
	elif not renew and pages(c, slot).is_empty():
		out["reason"] = "no_page"
	elif not mine and c.bound(slot).size() >= int(rules().get("max_held", 0)):
		out["reason"] = "full"
	elif school == "sanctity" and c.rot_today(slot):
		out["reason"] = "rot_today"
	else:
		out["lacks"] = lacks(c, slot, renew)
		out["reason"] = "goods" if not (out["lacks"] as Dictionary).is_empty() else ""
		out["ok"] = String(out["reason"]) == ""
	return out


## Binds page `index` of his book to the weapon in his hand: {ok, reason, minutes, school, item}. The caller lets the hours
## pass. A binding that was on it goes; nothing changes on a refusal.
static func bind(c: SpellCraft, slot: int, index: int) -> Dictionary:
	var page := pages(c, slot).filter(func(p: Dictionary) -> bool: return int(p["index"]) == index)
	if page.is_empty():
		return {"ok": false, "reason": "no_page", "lacks": {}, "minutes": 0}
	var r: Dictionary = (page[0] as Dictionary)["recipe"]
	return _lay(c, slot, {"school": String(r["substance"]), "lasts_m": roundi(float(r.get("lifetime_mult", 1.0)) * 1000.0),
		"k_m": roundi(float(r.get("intensity_mult", 1.0)) * 1000.0)}, false)


## Fills the binding on the weapon in his hand again, whoever laid it: his Will holds it from now on.
static func renew(c: SpellCraft, slot: int) -> Dictionary:
	return _lay(c, slot, of_item(in_hand(c, slot)), true)


static func _lay(c: SpellCraft, slot: int, b: Dictionary, again: bool) -> Dictionary:
	var out := check(c, slot, String(b.get("school", "")), again)
	if not bool(out["ok"]):
		return out
	var it := in_hand(c, slot)
	c.let_go(slot, String(of_item(it).get("seal", "")))
	var n := b.duplicate()
	n["left"] = int(rules().get("charges", 1))
	n["seal"] = c.new_seal(slot, String(b["school"]))
	_write(c, slot, it, n)
	var cost: Dictionary = price(again).get("cost", {})
	for g: String in cost.get("goods", {}):
		(c.session.get(&"surfaces") as Object).call(&"credit_goods", slot, StringName(g), -int(cost["goods"][g]))
	for f: String in cost.get("flora", {}):
		StationCraft.take_flora(c.session, slot, f, int(cost["flora"][f]))
	var purse: Object = c.session.get(&"purse") as Object
	if purse != null and purse.has_method(&"reconcile"):
		purse.call(&"reconcile", slot)
	out.merge({"school": String(b["school"]), "item": it})
	return out


static func _write(c: SpellCraft, slot: int, it: ItemModel, b: Dictionary) -> void:
	_ledger(c).submit_command(slot, String(OP), {"item_id": it.item_id, KEY: b})


## Lets go of a seal wherever its blade is: his Will comes free, and a blade he still owns is plain again.
static func loose(c: SpellCraft, slot: int, seal: String) -> bool:
	if not c.let_go(slot, seal):
		return false
	var it := item_of(c, slot, seal)
	if it != null:
		_write(c, slot, it, {})
	return true


# ------------------------------------------------------------------ a blow

## DungeonFight.land_swing's hook, after the blow has dealt its own: lays the bound touch on the body it struck. `res` is the
## host's word on the blow. A straw man, a blow on a shield, a body the touch is nothing to: nothing is spent.
## {} or {school, left}.
static func on_blow(host: Object, slot: int, res: Dictionary, dir: Vector3) -> Dictionary:
	if not (host is Node) or not bool(res.get("hit", false)) or bool(res.get("blocked", false)) or String(res.get("target_kind", "")) == "dummy":
		return {}
	var lv := host as Node
	var c := ValleyMagicLife.craft(lv)
	if c == null or c.bound(slot).is_empty():
		return {}
	var it := in_hand(c, slot)
	var b := of_item(it)
	if b.is_empty() or int(b["left"]) <= 0 or not c.holds(slot, String(b["seal"])):
		return {}
	var school := String(b["school"])
	var ml := ValleyMagicLife.of(lv)
	if school == "sanctity" and c.rot_today(slot):
		if ml != null and ml.silent_day != c.today():
			ml.silent_day = c.today()
			ml._say(lv, c.word("refuse", "cast_rot_today"))
		return {}
	var spell := {"substance": school, "form": "blow", "modifiers": [], "intensity_mult": float(b["k_m"]) / 1000.0, "lifetime_mult": float(b["lasts_m"]) / 1000.0}
	if not SpellField.of(lv).blow(slot, spell, String(res.get("target_id", "")), dir):
		return {}
	if school == "rot":
		c.note_rot(slot)
	var n := b.duplicate()
	n["left"] = int(b["left"]) - 1
	_write(c, slot, it, n)
	if int(n["left"]) == 0:
		c.let_go(slot, String(b["seal"]))
		if ml != null:
			ml._say(lv, word("spent", {"weapon": GearCatalog.plain(it).to_lower(), "school": ValleyMagicLife.school_name(school)}))
	return {"school": school, "left": int(n["left"])}


# ------------------------------------------------------------------ the town

## A look every few seconds (ValleyMagicLife.on_valley_tick): a school the town fears or bans, awake on the blade in his hand,
## is a spell shown in the street. MagicLaw judges it as any cast; once it has been answered it rests until the next day.
## Returns the seconds until the next look.
static func mind(lv: Node) -> float:
	var again := maxf(0.5, float(rules().get("look_s", 2.0)))
	var c := ValleyMagicLife.craft(lv)
	var slot := int(lv.get(&"local_slot"))
	if c == null or c.bound(slot).is_empty() or c.blade_day(slot) == c.today():
		return again
	var actor: Variant = lv.get(&"player_actor")
	var stowed: Variant = lv.get(&"hands_stowed_by")
	if not is_instance_valid(actor) or not (actor is Node3D) or (stowed is Dictionary and not (stowed as Dictionary).is_empty()):
		return again
	var b := of_item(in_hand(c, slot))
	if b.is_empty() or int(b["left"]) <= 0 or not c.holds(slot, String(b["seal"])) or not MagicLaw.regime(lv, String(b["school"])) in ["feared", "banned"]:
		return again
	var judged := MagicLaw.on_cast(lv, slot, {"substance": String(b["school"]), "form": "blow", "modifiers": [],
		"witness_radius_m": float(rules().get("witness_radius_m", 12.0))}, (actor as Node3D).global_position, {})
	if String(judged["what"]) in ["warned", "charged"]:
		c.note_blade(slot)
	var ml := ValleyMagicLife.of(lv)
	if ml != null:
		ml.last_law = judged
	return again
