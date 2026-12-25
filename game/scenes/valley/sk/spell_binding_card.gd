class_name SpellBindingCard
extends RefCounted
## Cloud SK magic: the writing table's rows for a spell bound to a blade (SpellBinding has the rules): bind one, fill one
## again, let go of one. Shown by ValleyMagicLife on its own card, once the hand is practised enough. No state.

const IDS: Array[String] = ["bind", "renew", "loose"]


static func rows(c: SpellCraft, slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd rows:11")
	if SpellBinding.practised(c, slot):
		var it := SpellBinding.in_hand(c, slot)
		var r := SpellBinding.check(c, slot)
		out.append({"id": "bind", "text": SpellBinding.word("bind", {"weapon": _weapon(it, String(r["reason"]))}), "enabled": bool(r["ok"]), "hint": _why(c, r, false)})
		if not SpellBinding.of_item(it).is_empty():
			var a := SpellBinding.check(c, slot, "", true)
			if String(a["reason"]) != "nothing":
				out.append({"id": "renew", "enabled": bool(a["ok"]), "hint": _why(c, a, true), "text": SpellBinding.word("renew",
					{"weapon": it.display_name.to_lower(), "school": ValleyMagicLife.school_name(String(SpellBinding.of_item(it)["school"]))})})
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd rows:20")
	for row: Dictionary in c.bound(slot):
		var on := SpellBinding.item_of(c, slot, String(row["seal"]))
		out.append({"id": "loose|" + String(row["seal"]), "text": SpellBinding.word("loose" if on != null else "loose_gone",
			{"school": ValleyMagicLife.school_name(String(row["school"])), "weapon": on.display_name.to_lower() if on != null else ""}), "enabled": true,
			"hint": SpellBinding.word("loose_hint", {"will": _will()})})
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd rows:25")
	return out


static func _weapon(it: ItemModel, reason: String) -> String:
	var zzt := Time.get_ticks_usec()
	return SpellBinding.word("a_weapon") if it == null or reason == "no_weapon" else SpellBinding.word("your", {"weapon": it.display_name.to_lower()})


static func _will() -> int:
	var zzt := Time.get_ticks_usec()
	return int(SpellBinding.rules().get("hold_will", 0))


## "1 bar of iron, 4 bunches of herbs"
static func _goods(need: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var out := PackedStringArray()
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd _goods:39")
	for g: String in need:
		out.append(SpellBinding.word("good_" + g, {"n": int(need[g])}))
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd _goods:41")
	return ", ".join(out)


static func _why(c: SpellCraft, r: Dictionary, renew: bool) -> String:
	var zzt := Time.get_ticks_usec()
	var why := String(r["reason"])
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd _why:46")
	if why == "rot_today":
		return c.word("refuse", why)
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd _why:48")
	if why == "goods":
		return SpellBinding.word("refuse_goods", {"goods": _goods(r["lacks"])})
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd _why:50")
	if why != "":
		return SpellBinding.word("refuse_" + why, {"level": int(SpellBinding.rules().get("level", 0)), "max": int(SpellBinding.rules().get("max_held", 0))})
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd _why:52")
	var cost: Dictionary = SpellBinding.price(renew).get("cost", {})
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd _why:53")
	var all := {}
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd _why:54")
	all.merge(cost.get("goods", {}))
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd _why:55")
	all.merge(cost.get("flora", {}))
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd _why:56")
	return SpellBinding.word("cost", {"goods": _goods(all), "time": ValleyMagicLife._time_words(int(r["minutes"])), "will": _will(),
		"blows": int(SpellBinding.rules().get("charges", 0))})


## The table's page of touches: one button a written spell a blow can carry.
static func _open_pages(ml: ValleyMagicLife, lv: Node, c: SpellCraft, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd _open_pages:63")
	for p: Dictionary in SpellBinding.pages(c, slot):
		var school := String((p["recipe"] as Dictionary)["substance"])
		var r := SpellBinding.check(c, slot, school)
		var reg := MagicLaw.regime(lv, school)
		var held := String(((c.words().get("law", {}) as Dictionary).get("held", {}) as Dictionary).get(reg, "")) if reg in ["feared", "banned"] else ""
		choices.append({"id": "bind|%d" % int(p["index"]), "text": ValleyMagicLife.spell_name(p["recipe"]), "enabled": bool(r["ok"]),
			"hint": (SpellBinding.word("on_blade_" + school) + ("" if held == "" else " " + SpellBinding.word("seen", {"held": held}))) if bool(r["ok"]) else _why(c, r, false)})
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd _open_pages:70")
	choices.append({"id": "back", "text": c.word("back", ""), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd _open_pages:71")
	ml._present(lv, "bind", {"title": SpellBinding.word("bind_title"), "subtitle": SpellBinding.in_hand(c, slot).display_name, "body": SpellBinding.word("body"),
		"choices": choices, "facts": []})


## A press on one of these rows (`id` as given; the table's card is closed by now).
static func choose(ml: ValleyMagicLife, lv: Node, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var c := ValleyMagicLife.craft(lv)
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd choose:78")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd choose:79")
	var arg := id.get_slice("|", 1) if id.contains("|") else ""
	zzt = LoadTrace.zz(zzt, "spell_binding_card.gd choose:80")
	match id.get_slice("|", 0):
		"loose":
			if SpellBinding.loose(c, slot, arg):
				ml._say(lv, SpellBinding.word("loosed", {"will": _will()}))
			ml.open_place(lv)
		"bind", "renew":
			if id == "bind":
				_open_pages(ml, lv, c, slot)
				return
			var again := id == "renew"
			var r := SpellBinding.renew(c, slot) if again else SpellBinding.bind(c, slot, int(arg))
			if not bool(r["ok"]):
				ml._say(lv, _why(c, r, again))
				return
			ValleyLawLife.pass_minutes(lv, int(r["minutes"]))
			ml._say(lv, SpellBinding.word("bound", {"weapon": (r["item"] as ItemModel).display_name.to_lower(), "school": ValleyMagicLife.school_name(String(r["school"])),
				"blows": int(SpellBinding.rules().get("charges", 0)), "will": _will()}))
