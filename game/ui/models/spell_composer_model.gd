class_name SpellComposerModel
extends UiPanelModel
## M9 spell composer, headless (Track 3b). One per player slot over the valley's ValleyM9SpellBridge.
##
##   grid()            the 7x7 board: one cell per (school, form), each a dry-run compose: will cost, cells touched,
##                     legality class, whether this slot may cast it here and now, a colour-blind-safe status.
##   preview()         the card for the current choice: names, cost against this slot's will, size against the cap,
##                     the bound reagent, the law badge, and a player-facing error when the recipe cannot be made.
##   reagent_options() the reagents that fit the chosen school, by their theme names.
##   commit()          writes the recipe into this slot's book (ValleyM9SpellBridge.compose_for_slot).
##   book()            this slot's book with the selected entry; select_entry(i) moves the selection.
##   active_summary()  this slot's armed runes and standing wards, never another slot's.
##
## Every dry run passes add_to_book = false, so looking at the board never changes the book or the selection.
## Reads the law from the bridge (law_regime, the slot's licence) through the bridge's own legality test.

const BOARD_SIZE := 7
const LEGALITY_STATUS := {
	"benign": "ready",
	"utility": "ready",
	"harmful": "caution",
	"destructive": "warning",
	"feared": "warning",
	"forbidden": "critical",
}

var bridge: ValleyM9SpellBridge = null
var craft: SpellCraft = null              # cloud SK: what this player was taught; null: a page without a walked valley
var school := "heat"
var form := "bolt"
var modifiers: Array[String] = []
var reagent := ""
var _theme_magic: Dictionary = {}
var _theme_reagents: Dictionary = {}


func _init(p_bridge: ValleyM9SpellBridge, p_slot: int = 0, p_strings: UiStrings = null, slot_opts: Dictionary = {}) -> void:
	super(p_slot, p_strings)
	bridge = p_bridge
	if bridge != null:
		bridge.ensure_slot(player_slot, slot_opts)
	var th: Variant = DataPacks.theme_json("magic/schools.json")
	_theme_magic = th if th is Dictionary else {}
	var tr_v: Variant = DataPacks.theme_json("magic/reagents.json")
	_theme_reagents = (tr_v as Dictionary).get("reagents", {}) if tr_v is Dictionary else {}


# ------------------------------------------------------------------ choice

## What he may choose from: in the walked valley what he has been taught (`craft`, the session's SpellCraft), else every one there is.
func schools() -> Array[String]:
	return craft.known(player_slot, "schools") if craft != null else M9SpellComposer.M9_SCHOOLS.duplicate()


func forms() -> Array[String]:
	return craft.known(player_slot, "forms") if craft != null else M9SpellComposer.M9_FORMS.duplicate()


## "3 schools of 7 and 2 shapes of 7": what is not on the page, and that it is learned from somebody. "" when nothing is left to learn.
func unlearned() -> String:
	if craft == null or schools().size() + forms().size() >= M9SpellComposer.M9_SCHOOLS.size() + M9SpellComposer.M9_FORMS.size():
		return ""
	return t("spell.card.unlearned", {"schools": schools().size(), "all_schools": M9SpellComposer.M9_SCHOOLS.size(), "forms": forms().size(), "all_forms": M9SpellComposer.M9_FORMS.size()})


func set_school(id: String) -> bool:
	var sid := M9SpellComposer.normalize_school(id)
	if not (sid in M9SpellComposer.M9_SCHOOLS):
		return false
	school = sid
	if reagent != "" and not _reagent_fits(reagent, school):
		reagent = ""
	return true


func set_form(id: String) -> bool:
	var fid := id.strip_edges().to_lower()
	if not (fid in M9SpellComposer.M9_FORMS):
		return false
	form = fid
	return true


func toggle_modifier(id: String) -> bool:
	if modifiers.has(id):
		modifiers.erase(id)
		return false
	modifiers.append(id)
	return true


func set_reagent(tag: String) -> bool:
	if tag == "":
		reagent = ""
		return true
	if bridge == null or not bridge.composer.reagents.has(tag) or not _reagent_fits(tag, school):
		return false
	reagent = tag
	return true


# ------------------------------------------------------------------ names

func school_name(id: String) -> String:
	var row: Dictionary = (_theme_magic.get("schools", {}) as Dictionary).get(id, {})
	return String(row.get("school", id.capitalize()))


func form_name(id: String) -> String:
	var row: Dictionary = (_theme_magic.get("forms", {}) as Dictionary).get(id, {})
	return String(row.get("name", id.capitalize()))


func modifier_name(id: String) -> String:
	var row: Dictionary = (_theme_magic.get("modifiers", {}) as Dictionary).get(id, {})
	return String(row.get("name", id.capitalize()))


func reagent_name(tag: String) -> String:
	var names: Variant = _theme_reagents.get(tag, [])
	if names is Array and not (names as Array).is_empty():
		return String((names as Array)[0])
	return tag.trim_prefix("reagent.").capitalize()


# ------------------------------------------------------------------ board and card

func _dry(sub: String, frm: String, mods: Array, rg: String) -> Dictionary:
	if bridge == null:
		return {"ok": false, "error": "not_ready"}
	var opts := {}
	if rg != "":
		opts["reagent"] = rg
	return bridge.compose_for_slot(player_slot, sub, frm, mods, opts, false)


## The law badge for a recipe: {class, legal_here, needs_licence, status{id,tone,mark,word}, text}.
func law_badge(recipe: Dictionary) -> Dictionary:
	var lcls := String(recipe.get("legality_class", "utility"))
	var illegal := bridge != null and bool(recipe.get("ok", false)) and bridge._is_cast_illegal(player_slot, recipe)
	var needs_licence := illegal and bridge.law_regime == "licensed" and lcls in ["harmful", "destructive", "feared"] \
		and not bool(recipe.get("profane", false))
	if illegal and bridge.law_fn.is_valid():   # cloud SK magic: the town's law, school by school
		needs_licence = String((bridge.law_fn.call(player_slot, recipe) as Dictionary).get("crime", "")) == "unlicensed"
	var st_id := String(LEGALITY_STATUS.get(lcls, "info"))
	if illegal:
		st_id = "blocked"
	var text := t("spell.law.%s" % lcls)
	if needs_licence:
		text = t("spell.law.needs_licence", {"kind": text})
	elif illegal:
		text = t("spell.law.unlawful_here", {"kind": text})
	return {
		"class": lcls,
		"legal_here": not illegal,
		"needs_licence": needs_licence,
		"status": status(st_id, "spell.law.%s" % lcls),
		"text": text,
	}


## 7 rows (schools) x 7 cells (forms). Each cell: {school, form, row, col, ok, selected, will_cost, cells,
## law, status, error}. The status is `blocked` for a recipe that cannot be made or not be cast here.
func grid() -> Array:
	var rows: Array = []
	for r in M9SpellComposer.M9_SCHOOLS.size():
		var sub: String = M9SpellComposer.M9_SCHOOLS[r]
		var row: Array = []
		for c in M9SpellComposer.M9_FORMS.size():
			var frm: String = M9SpellComposer.M9_FORMS[c]
			var rec := _dry(sub, frm, [], "")
			var ok := bool(rec.get("ok", false))
			var law := law_badge(rec) if ok else {}
			var st := status("idle", "status.cannot_make")
			if ok:
				st = law["status"] if bool(law["legal_here"]) else status("blocked", "spell.law.unlawful_short")
			row.append({
				"school": sub,
				"form": frm,
				"row": r,
				"col": c,
				"ok": ok,
				"selected": sub == school and frm == form,
				"label": "%s %s" % [school_name(sub), form_name(frm)],
				"will_cost": int(rec.get("will_cost", 0)),
				"cells": int(rec.get("cells_touched", 0)),
				"law": law,
				"status": st,
				"error": error_message(String(rec.get("error", "")), "error.spell") if not ok else {},
			})
		rows.append(row)
	return rows


func will_state() -> Dictionary:
	if bridge == null:
		return {"will": 0.0, "max": 0.0}
	var st := bridge.composer.get_slot_state(player_slot)
	return {"will": float(st.get("will", 0.0)), "max": float(st.get("max_will", 0.0))}


## The card for the current choice.
func preview() -> Dictionary:
	var rec := _dry(school, form, modifiers, reagent)
	var ok := bool(rec.get("ok", false))
	var w := will_state()
	var cost := int(rec.get("will_cost", 0))
	var affordable := ok and float(cost) <= float(w["will"])
	var law := law_badge(rec) if ok else {}
	var mods: Array = []
	for m: String in modifiers:
		mods.append({"id": m, "name": modifier_name(m)})
	var lines: Array = []
	if ok:
		lines.append(t("spell.card.cost", {"cost": cost, "will": int(floor(float(w["will"]))), "max": int(floor(float(w["max"])))}))
		var cells := int(rec.get("cells_touched", 0))      # sixteenth-metre cubes; a player thinks in fists, carts and rooms
		lines.append(t("spell.card.size_small" if cells < 200 else ("spell.card.size_middling" if cells < 4000 else "spell.card.size_large")))
		lines.append(String(law["text"]))
		if reagent != "":
			lines.append(t("spell.card.reagent", {"reagent": reagent_name(reagent)}))
	if unlearned() != "":
		lines.append(unlearned())
	var err := error_message(String(rec.get("error", "")), "error.spell") if not ok else {}
	var st := status("blocked") if not ok else status("ready")
	var reason := ""
	if ok and not bool(law["legal_here"]):
		st = law["status"]
		reason = String(law["text"])
	elif ok and not affordable:
		st = status("caution", "spell.card.short_of_will")
		reason = t("spell.card.short_of_will")
	elif not ok:
		reason = String(err["text"])
	var c := card("spell.%s.%s" % [school, form],
		"%s %s" % [school_name(school), form_name(form)], lines, st, ok, reason)
	c["school"] = school
	c["form"] = form
	c["modifiers"] = mods
	c["reagent"] = {"tag": reagent, "name": reagent_name(reagent) if reagent != "" else ""}
	c["will_cost"] = cost
	c["will"] = w
	c["affordable"] = affordable
	c["cells"] = int(rec.get("cells_touched", rec.get("cells_touched", 0)))
	c["cell_cap"] = int(rec.get("cell_cap", 0))
	c["law"] = law
	c["error"] = err
	c["recipe_hash"] = String(rec.get("recipe_hash", ""))
	return c


func _reagent_fits(tag: String, sub: String) -> bool:
	if bridge == null or not bridge.composer.reagents.has(tag):
		return false
	var subs: Array = (bridge.composer.reagents[tag] as Dictionary).get("substances", [])
	return "*" in subs or sub in subs


## The reagents that fit the chosen school: [{tag, name, intensity_mult, selected}], sorted by tag.
func reagent_options() -> Array:
	var out: Array = []
	if bridge == null:
		return out
	var tags := bridge.composer.reagents.keys()
	tags.sort()
	for tag_v: Variant in tags:
		var tag := String(tag_v)
		if not _reagent_fits(tag, school):
			continue
		var row: Dictionary = bridge.composer.reagents[tag]
		out.append({
			"tag": tag,
			"name": reagent_name(tag),
			"intensity_mult": float(row.get("intensity_mult", 1.0)),
			"selected": tag == reagent,
		})
	return out


# ------------------------------------------------------------------ book

## Writes the current recipe into this slot's book. {ok, card, message}.
func commit() -> Dictionary:
	if bridge == null:
		return {"ok": false, "message": t("error.action.not_ready")}
	var opts := {}
	if reagent != "":
		opts["reagent"] = reagent
	var rec := bridge.compose_for_slot(player_slot, school, form, modifiers, opts, true)
	if not bool(rec.get("ok", false)):
		var err := error_message(String(rec.get("error", "")), "error.spell")
		return {"ok": false, "message": err["text"], "error": err}
	return {"ok": true, "message": t("spell.known.added", {"name": "%s %s" % [school_name(school), form_name(form)]}),
		"recipe_hash": String(rec.get("recipe_hash", ""))}


## [{index, title, will_cost, selected, law}] for this slot's book.
func book() -> Array:
	var out: Array = []
	if bridge == null:
		return out
	var sel := bridge.selected_composed_of(player_slot)
	var sel_hash := String(sel.get("recipe_hash", ""))
	var entries := bridge.spellbook_of(player_slot)
	for i in entries.size():
		var r: Dictionary = entries[i]
		var title := "%s %s" % [school_name(String(r.get("substance", ""))), form_name(String(r.get("form", "")))]
		var mods: Array = r.get("modifiers", [])
		if not mods.is_empty():
			var names := PackedStringArray()
			for m_v: Variant in mods:
				names.append(modifier_name(String(m_v)))
			title = t("spell.known.with_modifiers", {"name": title, "modifiers": ", ".join(names)})
		out.append({
			"index": i,
			"title": title,
			"will_cost": int(r.get("will_cost", 0)),
			"selected": String(r.get("recipe_hash", "")) == sel_hash,
			"law": law_badge(r),
		})
	return out


func select_entry(index: int) -> bool:
	if bridge == null or bridge.spellbook_of(player_slot).is_empty():
		return false
	bridge.select_composed(player_slot, index)
	return true


# ------------------------------------------------------------------ runes and wards

## This slot's armed runes and standing wards: {runes: [...], wards: [...], text}.
func active_summary() -> Dictionary:
	var runes: Array = []
	var wards: Array = []
	if bridge != null:
		var st := bridge.export_state_dict()
		var rd: Dictionary = st.get("runes", {})
		var rk := rd.keys()
		rk.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
		for k_v: Variant in rk:
			var r: Dictionary = rd[k_v]
			if int(r.get("caster_slot", -1)) != player_slot:
				continue
			var rec: Dictionary = r.get("recipe", {})
			var armed := bool(r.get("armed", false)) and not bool(r.get("triggered", false))
			runes.append({
				"id": int(r.get("rune_id", 0)),
				"title": "%s %s" % [school_name(String(rec.get("substance", ""))), form_name("rune")],
				"armed": armed,
				"ticks_left": int(r.get("armed_ticks_remaining", 0)),
				"status": status("active", "spell.rune.armed") if armed else status("idle", "spell.rune.spent"),
			})
		var wd: Dictionary = st.get("wards", {})
		var wk := wd.keys()
		wk.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
		for k_v: Variant in wk:
			var w: Dictionary = wd[k_v]
			if int(w.get("caster_slot", -1)) != player_slot:
				continue
			var hp := float(w.get("hp", 0.0))
			var max_hp := maxf(1.0, float(w.get("max_hp", 1.0)))
			var standing := hp > 0.0 and int(w.get("remaining_ticks", 0)) > 0
			var share := hp / max_hp
			var st_id := "idle" if not standing else ("active" if share > 0.5 else ("warning" if share > 0.2 else "critical"))
			wards.append({
				"id": int(w.get("ward_id", 0)),
				"title": "%s %s" % [school_name(String(w.get("substance", ""))), form_name("ward")],
				"strength_pct": int(round(100.0 * clampf(share, 0.0, 1.0))),
				"ticks_left": int(w.get("remaining_ticks", 0)),
				"status": status(st_id, "spell.ward.%s" % st_id),
			})
	var armed_n := 0
	for r_v: Variant in runes:
		if bool((r_v as Dictionary)["armed"]):
			armed_n += 1
	var standing_n := 0
	for w_v: Variant in wards:
		if String(((w_v as Dictionary)["status"] as Dictionary)["id"]) != "idle":
			standing_n += 1
	return {
		"runes": runes,
		"wards": wards,
		"text": t("spell.summary", {"runes": tp("spell.summary_runes", armed_n), "wards": tp("spell.summary_wards", standing_n)}),
	}


## Everything a panel needs at once; also what the tests hash for slot isolation.
func snapshot() -> Dictionary:
	return {
		"slot": player_slot,
		"preview": preview(),
		"known": book(),
		"active": active_summary(),
		"reagents": reagent_options(),
	}
