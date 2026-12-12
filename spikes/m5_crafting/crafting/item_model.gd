class_name ItemModel
extends RefCounted
## Deterministic item instance with full CraftProfile provenance & chronological history
## (docs/CRAFTING.md §13, data/crafting/inventory.json, SIM_CONTRACT §6.10).
## Supports: forged weapons/tools/armour, cooked dishes/drinks, alchemical potions/oils,
## and unique loot heirlooms with owner_of_record and bounded promotion.

const VALID_HISTORY_KINDS := [
	"forged",
	"quenched",
	"cooked",
	"brewed",
	"named",
	"slayed",
	"repaired",
	"looted",
	"traded",
	"corroded",
	"damaged",
	"promoted",
	"stolen",
]

var item_id: int = 0
var craft_key: int = 0
var look_seed: int = 0
var template_kind: String = "weapon"       # weapon | armour | tool | dish | drink | potion | loot_unique
var base_id: String = ""
var display_name: String = ""
var custom_name: String = ""
var parts: Dictionary = {}
var craft_profile: Dictionary = {}
var craft_spec: Dictionary = {}
var maker_id: int = 0
var maker_name: String = ""
var origin_settlement: String = ""
var origin_biome: String = ""
var crafted_year: int = 100
var crafted_tick: int = 0
var owner_of_record: int = 0
var holder_id: int = 0
var promoted: bool = false
var promotion_reason: String = ""
var last_referenced_tick: int = 0
var process_summary: String = ""
var quirks: Array[String] = []
var condition: Dictionary = {
	"durability_hits": 400,
	"max_durability_hits": 400,
	"state": "sound",
	"corrosion_steps": 0,
	"corrosion_material": "",
	"dents": 0,
	"soak": 0,
	"burned": false,
	"freshness": 255,
}
var weight_kg: float = 1.0
var volume_l: float = 1.5
var bulky: bool = false
var history: Array[Dictionary] = []


static func create_forged(
	data: CraftingData,
	p_item_id: int,
	spec: Dictionary,
	profile: Dictionary,
	meta: Dictionary
) -> ItemModel:
	var it := ItemModel.new()
	it.item_id = p_item_id
	it.craft_key = int(profile.get("craft_key", 0))
	it.look_seed = int(profile.get("look_seed", 0))
	it.base_id = String(profile.get("base", spec.get("base", "")))
	var is_arm := data.armour_pieces.has(it.base_id)
	it.template_kind = "armour" if is_arm else "weapon"
	it.craft_spec = spec.duplicate(true)
	it.craft_profile = profile.duplicate(true)
	it.parts = (spec.get("parts", {}) as Dictionary).duplicate(true)
	if it.parts.is_empty():
		var dom_mat := String(profile.get("dominant_material", ""))
		it.parts = {"primary": dom_mat}
	it.maker_id = int(meta.get("maker_id", 0))
	it.maker_name = String(meta.get("maker_name", "a smith"))
	it.origin_settlement = String(meta.get("origin_settlement", "Harrow Ford"))
	it.origin_biome = String(meta.get("origin_biome", "temperate_meadow"))
	it.crafted_year = int(meta.get("year", 100))
	it.crafted_tick = int(meta.get("tick", 0))
	it.owner_of_record = int(meta.get("owner_of_record", it.maker_id))
	it.holder_id = int(meta.get("holder_id", it.owner_of_record))
	it.last_referenced_tick = it.crafted_tick
	it.process_summary = String(profile.get("process_summary", ""))
	it.quirks.clear()
	for q: Variant in profile.get("quirks", []):
		it.quirks.append(String(q))

	var stats: Dictionary = profile.get("stats", {})
	var max_dur := maxi(1, int(stats.get("durability_hits", 300)))
	var mp: Dictionary = profile.get("matter_props", {})
	it.condition = {
		"durability_hits": max_dur,
		"max_durability_hits": max_dur,
		"state": "sound",
		"corrosion_steps": 0,
		"corrosion_material": String(mp.get("corrode_into", "")),
		"dents": 0,
		"soak": 0,
		"burned": false,
		"freshness": 255,
	}
	it.weight_kg = maxf(0.05, float(stats.get("mass_kg", 1.0)))
	if is_arm:
		it.volume_l = maxf(0.5, round(it.weight_kg * 0.9 * 100.0) / 100.0)
		it.bulky = false
	else:
		var wrow: Dictionary = data.weapons.get(it.base_id, {})
		var reach_m := float(wrow.get("reach_m", 0.9))
		it.bulky = reach_m > 1.2
		it.volume_l = maxf(0.3, round(reach_m * 1.4 * 100.0) / 100.0)

	it.record_event("forged", it.crafted_tick, it.crafted_year, it.maker_id, it.maker_name, it.origin_settlement,
			"Crafted %s (%s, q=%d %s)" % [
				data.material_noun(String(profile.get("dominant_material", ""))),
				data.weapon_noun(it.base_id),
				int(stats.get("quality", 128)),
				String(stats.get("band", "common")),
			])
	var proc: Dictionary = spec.get("process", {})
	var q_id := String(proc.get("quench", "q.air"))
	var st_id := String(proc.get("station", "st.forge"))
	if st_id != "st.knapping_stone" and q_id != "q.air":
		var q_noun := data.process_noun("quench_media", q_id)
		var extra_q := ""
		if q_id == "q.blood" and String(spec.get("notable_creature", "")) != "":
			extra_q = " (%s blood)" % String(spec.get("notable_creature"))
		it.record_event("quenched", it.crafted_tick, it.crafted_year, it.maker_id, it.maker_name, it.origin_settlement,
				"%s%s, %s" % [q_noun, extra_q, data.process_noun("tempers", String(proc.get("temper", "t.none")))])
	it.refresh_display_name(data)
	return it


static func create_cooked(
	data: CraftingData,
	p_item_id: int,
	spec: Dictionary,
	profile: Dictionary,
	meta: Dictionary
) -> ItemModel:
	var it := ItemModel.new()
	it.item_id = p_item_id
	it.craft_key = int(profile.get("craft_key", 0))
	it.look_seed = CraftRng.draw_u32(int(meta.get("world_seed", 1)), it.craft_key, CraftRng.STREAM_CNT_ITEM_LOOK, 1)
	it.base_id = String(profile.get("template", "dish.stew"))
	it.template_kind = "drink" if bool(profile.get("is_drink", false)) else "dish"
	it.craft_spec = spec.duplicate(true)
	it.craft_profile = profile.duplicate(true)
	it.parts = {"method": String(profile.get("method", "cook.boil"))}
	it.maker_id = int(meta.get("maker_id", 0))
	it.maker_name = String(meta.get("maker_name", "a cook"))
	it.origin_settlement = String(meta.get("origin_settlement", "Harrow Ford"))
	it.origin_biome = String(meta.get("origin_biome", "temperate_meadow"))
	it.crafted_year = int(meta.get("year", 100))
	it.crafted_tick = int(meta.get("tick", 0))
	it.owner_of_record = int(meta.get("owner_of_record", it.maker_id))
	it.holder_id = int(meta.get("holder_id", it.owner_of_record))
	it.last_referenced_tick = it.crafted_tick
	it.process_summary = String(profile.get("process_summary", ""))
	it.quirks.clear()
	for q: Variant in profile.get("quirks", []):
		it.quirks.append(String(q))
	it.condition = {
		"durability_hits": 1,
		"max_durability_hits": 1,
		"state": "sound",
		"corrosion_steps": 0,
		"corrosion_material": "",
		"dents": 0,
		"soak": 0,
		"burned": String(profile.get("doneness", "")) == "burnt",
		"freshness": 255,
	}
	it.weight_kg = maxf(0.1, float(profile.get("portion_kg", 0.35)))
	it.volume_l = maxf(0.25, round(it.weight_kg * 1.2 * 100.0) / 100.0)
	it.bulky = false
	it.display_name = String(profile.get("display_name", it.base_id))
	it.record_event("cooked", it.crafted_tick, it.crafted_year, it.maker_id, it.maker_name, it.origin_settlement,
			"%s (%s, q=%d, harmony=%.2f)" % [it.display_name, it.process_summary, int(profile.get("quality", 128)), float(profile.get("harmony", 0.5))])
	return it


static func create_alchemical(
	data: CraftingData,
	p_item_id: int,
	spec: Dictionary,
	profile: Dictionary,
	meta: Dictionary
) -> ItemModel:
	var it := ItemModel.new()
	it.item_id = p_item_id
	it.craft_key = int(profile.get("craft_key", 0))
	it.look_seed = CraftRng.draw_u32(int(meta.get("world_seed", 1)), it.craft_key, CraftRng.STREAM_CNT_ITEM_LOOK, 2)
	it.base_id = String(profile.get("base", "base.water")) + ":" + String(profile.get("dominant_substance", "healing"))
	it.template_kind = "potion"
	it.craft_spec = spec.duplicate(true)
	it.craft_profile = profile.duplicate(true)
	it.parts = {"base": String(profile.get("base", "base.water")), "process": String(profile.get("process", "alch.steep"))}
	it.maker_id = int(meta.get("maker_id", 0))
	it.maker_name = String(meta.get("maker_name", "an apothecary"))
	it.origin_settlement = String(meta.get("origin_settlement", "Harrow Ford"))
	it.origin_biome = String(meta.get("origin_biome", "temperate_meadow"))
	it.crafted_year = int(meta.get("year", 100))
	it.crafted_tick = int(meta.get("tick", 0))
	it.owner_of_record = int(meta.get("owner_of_record", it.maker_id))
	it.holder_id = int(meta.get("holder_id", it.owner_of_record))
	it.last_referenced_tick = it.crafted_tick
	it.process_summary = String(profile.get("process_summary", ""))
	it.quirks.clear()
	for s_eff: Variant in profile.get("side_effects", []):
		it.quirks.append(String(s_eff))
	it.condition = {
		"durability_hits": 1,
		"max_durability_hits": 1,
		"state": "sound",
		"corrosion_steps": 0,
		"corrosion_material": "",
		"dents": 0,
		"soak": 0,
		"burned": false,
		"freshness": 255,
	}
	it.weight_kg = maxf(0.15, float(profile.get("portion_kg", 0.25)))
	it.volume_l = 0.35
	it.bulky = false
	it.display_name = String(profile.get("display_name", "Elixir"))
	it.record_event("brewed", it.crafted_tick, it.crafted_year, it.maker_id, it.maker_name, it.origin_settlement,
			"%s (pot=%.2f, tox=%.2f, shelf=%dd)" % [
				it.display_name, float(profile.get("potency", 0.0)), float(profile.get("toxicity", 0.0)), int(profile.get("shelf_life_days", 90))])
	return it


static func create_loot_unique(
	p_item_id: int,
	loot_id: String,
	loot_row: Dictionary,
	meta: Dictionary
) -> ItemModel:
	var it := ItemModel.new()
	it.item_id = p_item_id
	it.base_id = loot_id
	it.template_kind = "loot_unique"
	it.craft_key = CraftRng.hash_variant({"loot_id": loot_id, "origin": String(meta.get("origin_settlement", "")), "item_id": p_item_id})
	it.look_seed = CraftRng.draw_u32(int(meta.get("world_seed", 1)), it.craft_key, CraftRng.STREAM_CNT_ITEM_LOOK, 3)
	it.maker_id = int(meta.get("maker_id", 0))
	it.maker_name = String(meta.get("maker_name", "unknown maker"))
	it.origin_settlement = String(meta.get("origin_settlement", "Old Keep"))
	it.origin_biome = String(meta.get("origin_biome", "temperate_meadow"))
	it.crafted_year = int(meta.get("year", 85))
	it.crafted_tick = int(meta.get("tick", 0))
	it.owner_of_record = int(meta.get("owner_of_record", 0))
	it.holder_id = int(meta.get("holder_id", 0))
	it.last_referenced_tick = it.crafted_tick
	it.process_summary = String(loot_row.get("doc", loot_id))
	it.display_name = String(meta.get("display_name", loot_id.replace("_", " ").capitalize()))
	it.weight_kg = maxf(0.1, float(meta.get("weight_kg", 0.5)))
	it.volume_l = maxf(0.2, float(meta.get("volume_l", 0.6)))
	it.bulky = false
	it.craft_profile = {
		"ok": true,
		"domain": "loot_unique",
		"loot_id": loot_id,
		"tags": loot_row.get("tags", []),
		"uses": loot_row.get("uses", []),
		"value": float(loot_row.get("value", 1.0)),
	}
	it.record_event("looted", it.crafted_tick, it.crafted_year, it.holder_id, String(meta.get("looter_name", "finder")),
			String(meta.get("found_place", it.origin_settlement)),
			"Recovered %s (owner_of_record=%d)" % [it.display_name, it.owner_of_record])
	return it


## Append a chronological provenance event to history.
func record_event(kind: String, tick: int, year: int, actor_id: int, actor_name: String, place: String, details: String) -> Dictionary:
	var seq := history.size() + 1
	var ev := {
		"seq": seq,
		"tick": tick,
		"year": year,
		"kind": kind,
		"actor_id": actor_id,
		"actor_name": actor_name,
		"place": place,
		"details": details,
	}
	history.append(ev)
	last_referenced_tick = maxi(last_referenced_tick, tick)
	if kind == "slayed" and not promoted:
		promote("instrument_of_deed:slayed", tick, year, actor_id, actor_name, place)
	return ev


func promote(reason: String, tick: int, year: int, actor_id: int, actor_name: String, place: String) -> void:
	if promoted:
		return
	promoted = true
	promotion_reason = reason
	var seq := history.size() + 1
	history.append({
		"seq": seq,
		"tick": tick,
		"year": year,
		"kind": "promoted",
		"actor_id": actor_id,
		"actor_name": actor_name,
		"place": place,
		"details": "Promoted to Chronicle Item (%s)" % reason,
	})
	last_referenced_tick = maxi(last_referenced_tick, tick)


func set_custom_name(data: CraftingData, new_name: String, tick: int, year: int, actor_id: int, actor_name: String, place: String) -> void:
	custom_name = new_name.strip_edges()
	record_event("named", tick, year, actor_id, actor_name, place, "Named '%s'" % custom_name)
	refresh_display_name(data)


func record_slay(data: CraftingData, victim_name: String, tick: int, year: int, killer_id: int, killer_name: String, place: String) -> void:
	record_event("slayed", tick, year, killer_id, killer_name, place, "Slayed %s at %s" % [victim_name, place])
	refresh_display_name(data)


## Apply combat/use wear and update sound/worn/damaged/broken durability state.
func apply_wear(hits_lost: int, tick: int, year: int, actor_id: int, actor_name: String, place: String, details: String = "") -> Dictionary:
	if hits_lost <= 0:
		return {"ok": false, "error": "hits_lost must be positive"}
	var prev_state := String(condition.get("state", "sound"))
	var cur := int(condition.get("durability_hits", 0))
	var mx := maxi(1, int(condition.get("max_durability_hits", 1)))
	var next_dur := maxi(0, cur - hits_lost)
	condition["durability_hits"] = next_dur
	var ratio := float(next_dur) / float(mx)
	var next_state := "broken" if next_dur <= 0 else ("damaged" if ratio <= 0.30 else ("worn" if ratio <= 0.60 else "sound"))
	condition["state"] = next_state
	if next_state != prev_state:
		var msg := details if details != "" else ("Degraded %s -> %s (%d/%d hits)" % [prev_state, next_state, next_dur, mx])
		record_event("damaged", tick, year, actor_id, actor_name, place, msg)
	return {"ok": true, "prev_state": prev_state, "state": next_state, "durability_hits": next_dur}


## Apply corrosion steps (respecting rusts_fast, rust_proof, and green_patina).
func apply_corrosion(steps: int, tick: int, year: int, place: String, cause: String = "ooze") -> Dictionary:
	if steps <= 0:
		return {"ok": false, "error": "corrosion steps must be positive"}
	var eff_steps := steps
	if "rust_proof" in quirks and int(condition.get("corrosion_steps", 0)) == 0:
		eff_steps = maxi(0, eff_steps - 1)
	if "rusts_fast" in quirks and eff_steps > 0:
		eff_steps = int(ceil(float(eff_steps) * 1.5))
	var cur := int(condition.get("corrosion_steps", 0))
	var next_c := mini(5, cur + eff_steps)
	condition["corrosion_steps"] = next_c
	var mat_tgt := String(condition.get("corrosion_material", ""))
	if mat_tgt == "":
		mat_tgt = "verdigris" if "green_patina" in quirks else "rust"
		condition["corrosion_material"] = mat_tgt
	if next_c > cur:
		record_event("corroded", tick, year, 0, cause, place, "Corroded step %d->%d (%s via %s)" % [cur, next_c, mat_tgt, cause])
	return {"ok": true, "corrosion_steps": next_c, "corrosion_material": mat_tgt}


## Smith repair restores durability & clears corrosion; broken items require reforging!
func repair(smith_id: int, smith_name: String, settlement: String, tick: int, year: int) -> Dictionary:
	if String(condition.get("state", "sound")) == "broken" or int(condition.get("durability_hits", 0)) <= 0:
		return {"ok": false, "error": "broken item cannot be repaired (must be reforged)"}
	var mx := maxi(1, int(condition.get("max_durability_hits", 1)))
	var prev := int(condition.get("durability_hits", mx))
	condition["durability_hits"] = mx
	condition["state"] = "sound"
	condition["corrosion_steps"] = 0
	condition["dents"] = 0
	record_event("repaired", tick, year, smith_id, smith_name, settlement,
			"Repaired by %s (%d -> %d hits)" % [smith_name, prev, mx])
	return {"ok": true, "durability_hits": mx, "state": "sound"}


func effective_weight_kg() -> float:
	var mp: Dictionary = craft_profile.get("matter_props", {})
	var por := clampf(float(mp.get("porosity", 0.0)), 0.0, 1.0)
	var soak_frac := clampf(float(condition.get("soak", 0)), 0.0, 255.0) / 255.0
	var base_w := maxf(0.0, weight_kg)
	return round((base_w + por * base_w * 0.8 * soak_frac) * 100.0) / 100.0


func is_stolen() -> bool:
	return owner_of_record != 0 and holder_id != 0 and owner_of_record != holder_id


## Artifact naming: custom_name -> history slayed -> [quirk adj] [material] [base] (grammar.json).
func refresh_display_name(data: CraftingData) -> void:
	if custom_name != "":
		display_name = custom_name
		return
	if template_kind in ["dish", "drink", "potion", "loot_unique"]:
		return
	var mat_id := String(craft_profile.get("dominant_material", ""))
	var culture := String(craft_spec.get("culture", ""))
	var mat_n := data.material_noun(mat_id, culture)
	var base_n := data.weapon_noun(base_id)
	var q_adj := ""
	if not quirks.is_empty():
		q_adj = String(data.quirk_info(quirks[0]).get("name", quirks[0]))
		if q_adj.contains("{creature}"):
			var cr := String(craft_spec.get("notable_creature", "drake"))
			q_adj = q_adj.replace("{creature}", cr)
	var core := ("%s %s %s" % [q_adj, mat_n, base_n]).strip_edges()
	# History-first artifact naming (inventory.json provenance.deeds)
	for i in range(history.size() - 1, -1, -1):
		var ev: Dictionary = history[i]
		if String(ev.get("kind", "")) == "slayed":
			var det := String(ev.get("details", ""))
			var yr := int(ev.get("year", crafted_year))
			display_name = "%s (%s, yr %d)" % [core.capitalize(), det, yr]
			return
	display_name = core.capitalize()


## Canonical 64-bit deterministic hash over identity, craft_key, condition, and full chronological history.
func item_hash() -> int:
	return CraftRng.hash_variant(to_dict())


## Lossless JSON-safe dictionary serialization (all 64-bit IDs encoded as hex64 strings).
func to_dict() -> Dictionary:
	var hist_ser: Array = []
	for ev: Dictionary in history:
		hist_ser.append({
			"seq": int(ev.get("seq", 0)),
			"tick": int(ev.get("tick", 0)),
			"year": int(ev.get("year", 0)),
			"kind": String(ev.get("kind", "")),
			"actor_id_hex": CraftRng.to_hex64(int(ev.get("actor_id", 0))),
			"actor_name": String(ev.get("actor_name", "")),
			"place": String(ev.get("place", "")),
			"details": String(ev.get("details", "")),
		})
	return {
		"item_id_hex": CraftRng.to_hex64(item_id),
		"craft_key_hex": CraftRng.to_hex64(craft_key),
		"look_seed": look_seed,
		"template_kind": template_kind,
		"base_id": base_id,
		"display_name": display_name,
		"custom_name": custom_name,
		"parts": parts.duplicate(true),
		"craft_profile": _strip_raw_u64(craft_profile),
		"craft_spec": craft_spec.duplicate(true),
		"maker_id_hex": CraftRng.to_hex64(maker_id),
		"maker_name": maker_name,
		"origin_settlement": origin_settlement,
		"origin_biome": origin_biome,
		"crafted_year": crafted_year,
		"crafted_tick": crafted_tick,
		"owner_of_record_hex": CraftRng.to_hex64(owner_of_record),
		"holder_id_hex": CraftRng.to_hex64(holder_id),
		"promoted": promoted,
		"promotion_reason": promotion_reason,
		"last_referenced_tick": last_referenced_tick,
		"process_summary": process_summary,
		"quirks": quirks.duplicate(),
		"condition": condition.duplicate(true),
		"weight_kg": weight_kg,
		"volume_l": volume_l,
		"bulky": bulky,
		"history": hist_ser,
	}


static func _strip_raw_u64(d: Dictionary) -> Dictionary:
	# Remove raw 64-bit int `craft_key` from JSON payload (craft_key_hex preserves exact 64 bits!)
	var out: Dictionary = d.duplicate(true)
	if out.has("craft_key"):
		out["craft_key_hex"] = CraftRng.to_hex64(int(out["craft_key"]))
		out.erase("craft_key")
	return out


static func from_dict(d_v: Variant) -> Dictionary:
	if not (d_v is Dictionary):
		return {"ok": false, "item": null, "error": "item payload is not a Dictionary"}
	var d: Dictionary = d_v
	for req: String in ["item_id_hex", "craft_key_hex", "template_kind", "condition", "history"]:
		if not d.has(req):
			return {"ok": false, "item": null, "error": "missing required item field '%s'" % req}
	if not (d["condition"] is Dictionary):
		return {"ok": false, "item": null, "error": "item condition must be a Dictionary"}
	var parts_v: Variant = d.get("parts", {})
	var prof_v: Variant = d.get("craft_profile", {})
	var spec_v: Variant = d.get("craft_spec", {})
	var quirks_v: Variant = d.get("quirks", [])
	if not (parts_v is Dictionary) or not (prof_v is Dictionary) or not (spec_v is Dictionary) or not (quirks_v is Array):
		return {"ok": false, "item": null, "error": "corrupted typed sub-field in item record"}
	var p_id := CraftRng.from_hex64(String(d["item_id_hex"]))
	var p_ck := CraftRng.from_hex64(String(d["craft_key_hex"]))
	var p_mk := CraftRng.from_hex64(String(d.get("maker_id_hex", "0000000000000000")))
	var p_ow := CraftRng.from_hex64(String(d.get("owner_of_record_hex", "0000000000000000")))
	var p_hl := CraftRng.from_hex64(String(d.get("holder_id_hex", "0000000000000000")))
	if not (p_id.ok and p_ck.ok and p_mk.ok and p_ow.ok and p_hl.ok):
		return {"ok": false, "item": null, "error": "corrupted hex64 id in item record"}
	var w_v: Variant = d.get("weight_kg", 1.0)
	var v_v: Variant = d.get("volume_l", 1.0)
	if not CraftingData.is_finite_number(w_v) or float(w_v) < 0.0 or not CraftingData.is_finite_number(v_v) or float(v_v) < 0.0:
		return {"ok": false, "item": null, "error": "negative or non-finite weight/volume in item record"}
	var it := ItemModel.new()
	it.item_id = int(p_id.value)
	it.craft_key = int(p_ck.value)
	it.look_seed = int(d.get("look_seed", 0))
	it.template_kind = String(d["template_kind"])
	it.base_id = String(d.get("base_id", ""))
	it.display_name = String(d.get("display_name", ""))
	it.custom_name = String(d.get("custom_name", ""))
	it.parts = (parts_v as Dictionary).duplicate(true)
	it.craft_profile = (prof_v as Dictionary).duplicate(true)
	it.craft_profile["craft_key"] = it.craft_key
	it.craft_spec = (spec_v as Dictionary).duplicate(true)
	it.maker_id = int(p_mk.value)
	it.maker_name = String(d.get("maker_name", ""))
	it.origin_settlement = String(d.get("origin_settlement", ""))
	it.origin_biome = String(d.get("origin_biome", ""))
	it.crafted_year = int(d.get("crafted_year", 100))
	it.crafted_tick = int(d.get("crafted_tick", 0))
	it.owner_of_record = int(p_ow.value)
	it.holder_id = int(p_hl.value)
	it.promoted = bool(d.get("promoted", false))
	it.promotion_reason = String(d.get("promotion_reason", ""))
	it.last_referenced_tick = int(d.get("last_referenced_tick", 0))
	it.process_summary = String(d.get("process_summary", ""))
	it.quirks.clear()
	for q: Variant in (quirks_v as Array):
		it.quirks.append(String(q))
	it.condition = (d["condition"] as Dictionary).duplicate(true)
	# Ensure integer condition fields stay int after JSON float parse and are non-negative
	for ik: String in ["durability_hits", "max_durability_hits", "corrosion_steps", "dents", "soak", "freshness"]:
		if it.condition.has(ik):
			if not CraftingData.is_finite_number(it.condition[ik]) or int(it.condition[ik]) < 0:
				return {"ok": false, "item": null, "error": "negative or non-finite condition.%s" % ik}
			it.condition[ik] = int(it.condition[ik])
	it.weight_kg = float(w_v)
	it.volume_l = float(v_v)
	it.bulky = bool(d.get("bulky", false))
	it.history.clear()
	var h_arr: Variant = d["history"]
	if not (h_arr is Array):
		return {"ok": false, "item": null, "error": "item history must be an Array"}
	for ev_v: Variant in (h_arr as Array):
		if not (ev_v is Dictionary):
			return {"ok": false, "item": null, "error": "history entry must be a Dictionary"}
		var ev: Dictionary = ev_v
		var p_act := CraftRng.from_hex64(String(ev.get("actor_id_hex", "0000000000000000")))
		if not p_act.ok:
			return {"ok": false, "item": null, "error": "corrupted actor_id_hex in history"}
		it.history.append({
			"seq": int(ev.get("seq", 0)),
			"tick": int(ev.get("tick", 0)),
			"year": int(ev.get("year", 0)),
			"kind": String(ev.get("kind", "")),
			"actor_id": int(p_act.value),
			"actor_name": String(ev.get("actor_name", "")),
			"place": String(ev.get("place", "")),
			"details": String(ev.get("details", "")),
		})
	return {"ok": true, "item": it, "error": ""}
