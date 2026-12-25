class_name LootRoller
extends RefCounted
## Deterministic lair, chest, and NPC loot table generator reading
## data/monsters/loot.json + data/crafting/npc_profiles.json.
## Uses counter-based CraftRng (stream CNT_Loot) — ZERO raw randf()/randi().
## Produces commodity stacks + derived ItemModel instances carrying real CraftProfiles
## and provenance history (forged/quenched/looted + owner_of_record).

const WEALTH_QUALITY_OFFSET := {
	"poor": -40,
	"middling": 0,
	"rich": 30,
	"noble": 50,
}

const HEIRLOOM_WEAPONS := [
	"wpn.blade.arming",
	"wpn.blade.long",
	"wpn.short.dagger",
	"wpn.heavy.axe",
	"wpn.polearm.spear",
]

const HEIRLOOM_MAKERS := [
	"Jelle ter Aaldijk",
	"Bram Ironhand",
	"Sigrid Coal-Browed",
	"Odo of Harrow Ford",
	"Maren Salt-Smither",
	"Torsten Hammer-Born",
]


## Deterministically roll a hoard table from data/monsters/loot.json.
## Returns {ok, hoard_id, items: Array[ItemModel], commodities: Array[Dictionary], roll_count, coin_cp}.
static func roll_hoard(
	data: CraftingData,
	hoard_id: String,
	world_seed: int,
	lair_id: int,
	biome: String,
	origin_settlement: String,
	year: int,
	tick: int,
	options: Dictionary = {}
) -> Dictionary:
	if not data.loot_hoards.has(hoard_id):
		return {"ok": false, "error": "unknown loot hoard '%s'" % hoard_id}

	var rich_v: Variant = options.get("loot_richness", 1.0)
	if not CraftingData.is_finite_number(rich_v) or float(rich_v) <= 0.0:
		return {"ok": false, "error": "invalid loot_richness %s (must be finite and > 0)" % str(rich_v)}

	var hoard: Dictionary = data.loot_hoards[hoard_id]
	var rolls_v: Variant = hoard.get("rolls", [1, 1])
	if not (rolls_v is Array) or (rolls_v as Array).size() < 2:
		return {"ok": false, "error": "malformed rolls range for hoard '%s'" % hoard_id}
	var rolls_range: Array = rolls_v
	var r_lo := int(rolls_range[0])
	var r_hi := int(rolls_range[1])
	if r_lo < 0 or r_hi < r_lo:
		return {"ok": false, "error": "invalid rolls range [%d, %d] for hoard '%s'" % [r_lo, r_hi, hoard_id]}
	var table_v: Variant = hoard.get("table", [])
	if not (table_v is Array):
		return {"ok": false, "error": "malformed loot table for hoard '%s'" % hoard_id}
	var table: Array = table_v
	if r_hi == 0:
		# Valid empty hoard (e.g. loot.json "none": rolls [0, 0], table [])
		return {
			"ok": true,
			"hoard_id": hoard_id,
			"biome": biome,
			"roll_count": 0,
			"coin_cp": 0,
			"items": [] as Array[ItemModel],
			"commodities": [] as Array[Dictionary],
		}
	if table.is_empty():
		return {"ok": false, "error": "empty loot table for hoard '%s'" % hoard_id}

	var richness := clampf(float(rich_v), 0.25, 3.0)
	var looter_id := int(options.get("looter_id", 0))
	var looter_name := String(options.get("looter_name", "adventurer"))
	var found_place := String(options.get("found_place", "%s lair" % hoard_id.replace("_", " ")))
	var id_base := int(options.get("item_id_base", (lair_id << 16) ^ 0x5000))
	var victim_ids: Array = options.get("victim_ids", [0x8001, 0x8002, 0x8003])

	var roll_count := CraftRng.draw_int_range(world_seed, lair_id, CraftRng.STREAM_CNT_LOOT, 0, 0, r_lo, r_hi)
	var total_weight := 0
	for entry: Dictionary in table:
		total_weight += maxi(1, int(entry.get("weight", 1)))

	var out_items: Array[ItemModel] = []
	var out_commodities: Array[Dictionary] = []
	var coin_cp := 0
	var next_id_idx := 0

	for r in roll_count:
		var pick_w := CraftRng.draw_int_range(world_seed, lair_id, CraftRng.STREAM_CNT_LOOT, 10 + r, 0, 0, total_weight - 1)
		var acc := 0
		var chosen: Dictionary = table[0]
		for entry: Dictionary in table:
			acc += maxi(1, int(entry.get("weight", 1)))
			if pick_w < acc:
				chosen = entry
				break
		var item_key := String(chosen.get("item", ""))
		var item_def: Dictionary = data.loot_items.get(item_key, {})
		var c_range: Array = chosen.get("count", [1, 1])
		var raw_cnt := CraftRng.draw_int_range(world_seed, lair_id, CraftRng.STREAM_CNT_LOOT, 10 + r, 1, int(c_range[0]), int(c_range[1]))
		var is_unique := bool(item_def.get("unique", false))
		var count := raw_cnt if is_unique else maxi(1, int(round(float(raw_cnt) * richness)))

		if is_unique or item_key == "ritual_dagger":
			if item_key == "dragon_hoard":
				# dragon_hoard: coins + 2..3 unique forged heirloom items from regional CraftProfiles!
				coin_cp += CraftRng.draw_int_range(world_seed, lair_id, CraftRng.STREAM_CNT_LOOT, 200 + r, 0, 240, 600)
				var n_heir := CraftRng.draw_int_range(world_seed, lair_id, CraftRng.STREAM_CNT_LOOT, 200 + r, 1, 2, 3)
				for h in n_heir:
					next_id_idx += 1
					var h_item := _spawn_regional_heirloom(data, id_base + next_id_idx, world_seed, lair_id, h,
							biome, origin_settlement, year, tick, looter_id, looter_name, found_place, victim_ids)
					if h_item != null:
						out_items.append(h_item)
			elif item_key == "ritual_dagger":
				next_id_idx += 1
				var rd := _spawn_ritual_dagger(data, id_base + next_id_idx, world_seed, lair_id, r,
						origin_settlement, biome, year, tick, looter_id, looter_name, found_place)
				if rd != null:
					out_items.append(rd)
			else:
				for _u in count:
					next_id_idx += 1
					var owner_id := int(victim_ids[next_id_idx % victim_ids.size()]) if not victim_ids.is_empty() else 0
					var ui := ItemModel.create_loot_unique(id_base + next_id_idx, item_key, item_def, {
						"world_seed": world_seed,
						"origin_settlement": origin_settlement,
						"origin_biome": biome,
						"year": maxi(1, year - CraftRng.draw_int_range(world_seed, lair_id, CraftRng.STREAM_CNT_LOOT, 300 + next_id_idx, 0, 1, 25)),
						"tick": tick,
						"owner_of_record": owner_id,
						"holder_id": looter_id,
						"looter_name": looter_name,
						"found_place": found_place,
					})
					out_items.append(ui)
		else:
			var mat_name := String(item_def.get("material", ""))
			out_commodities.append({
				"id": item_key,
				"count": count,
				"value_each": float(item_def.get("value", 0.5)),
				"tags": item_def.get("tags", []),
				"uses": item_def.get("uses", []),
				"material": mat_name,
				"material_resolved": not data.resolve_matter_by_name(mat_name).is_empty() if mat_name != "" else true,
			})

	return {
		"ok": true,
		"hoard_id": hoard_id,
		"biome": biome,
		"roll_count": roll_count,
		"coin_cp": coin_cp,
		"items": out_items,
		"commodities": out_commodities,
	}


## Deterministically roll an NPC's regional weapon from npc_profiles.json with provenance.
static func roll_npc_weapon(
	data: CraftingData,
	biome: String,
	settlement_name: String,
	npc_id: int,
	npc_name: String,
	wealth_tier: String,
	world_seed: int,
	year: int,
	tick: int,
	base_weapon_id: String = "wpn.blade.arming"
) -> Dictionary:
	if not data.biome_profiles.has(biome):
		return {"ok": false, "error": "unknown biome '%s' in npc_profiles.json" % biome}
	if not WEALTH_QUALITY_OFFSET.has(wealth_tier):
		return {"ok": false, "error": "unknown wealth_tier '%s' (expected poor/middling/rich/noble)" % wealth_tier}
	var brow: Dictionary = data.biome_profiles[biome]
	var cult := String(brow.get("culture", "hearthfolk"))
	var inputs: Array = []
	for pair: Variant in brow.get("inputs", [["ferrous.bloom", 1.0]]):
		inputs.append({"material": String((pair as Array)[0]), "share": float((pair as Array)[1])})
	var base_skill := float(brow.get("typical_smith_skill", 40.0))
	var w_off := float(WEALTH_QUALITY_OFFSET.get(wealth_tier, 0))
	var adj_skill := clampf(base_skill + w_off * 0.4, 15.0, 95.0)
	var spec := {
		"base": base_weapon_id,
		"inputs": inputs,
		"process": {
			"hs": String(brow.get("heat_source", "hs.charcoal")),
			"bellows": true,
			"quench": String(brow.get("quench", "q.water")),
			"temper": String(brow.get("temper", "t.straw")),
			"folds": int(brow.get("folds", 2)),
			"skill": adj_skill,
			"tool_q": 0.5,
			"station": String(brow.get("station", "st.forge")),
		},
		"culture": cult,
		"world_seed": world_seed,
		"crafter_id": npc_id,
		"craft_serial": 1,
	}
	var prof := CraftProfile.derive_forge(data, spec)
	if not prof.ok:
		return {"ok": false, "error": "; ".join(prof.get("errors", []))}
	var item_id := CraftRng.draw_u64(world_seed, npc_id, CraftRng.STREAM_CNT_LOOT, 9001, 0) & 0x7fffffffffffffff
	var maker_idx := CraftRng.draw_int_range(world_seed, npc_id, CraftRng.STREAM_CNT_LOOT, 9002, 0, 0, HEIRLOOM_MAKERS.size() - 1)
	var item := ItemModel.create_forged(data, item_id, spec, prof, {
		"maker_id": 0,
		"maker_name": "%s of %s" % [HEIRLOOM_MAKERS[maker_idx], settlement_name],
		"origin_settlement": settlement_name,
		"origin_biome": biome,
		"year": maxi(1, year - 3),
		"tick": tick,
		"owner_of_record": npc_id,
		"holder_id": npc_id,
	})
	return {"ok": true, "item": item, "profile": prof, "wealth_tier": wealth_tier}


static func _spawn_regional_heirloom(
	data: CraftingData,
	item_id: int,
	world_seed: int,
	lair_id: int,
	idx: int,
	biome: String,
	origin_settlement: String,
	year: int,
	tick: int,
	looter_id: int,
	looter_name: String,
	found_place: String,
	victim_ids: Array
) -> ItemModel:
	var brow: Dictionary = data.biome_profiles.get(biome, data.biome_profiles.get("alpine", {}))
	var w_idx := CraftRng.draw_int_range(world_seed, lair_id, CraftRng.STREAM_CNT_LOOT, 500 + idx, 0, 0, HEIRLOOM_WEAPONS.size() - 1)
	var m_idx := CraftRng.draw_int_range(world_seed, lair_id, CraftRng.STREAM_CNT_LOOT, 500 + idx, 1, 0, HEIRLOOM_MAKERS.size() - 1)
	var age_yrs := CraftRng.draw_int_range(world_seed, lair_id, CraftRng.STREAM_CNT_LOOT, 500 + idx, 2, 12, 55)
	var inputs: Array = []
	for pair: Variant in brow.get("inputs", [["ferrous.bloom", 0.875], ["add.silver_dust", 0.125]]):
		inputs.append({"material": String((pair as Array)[0]), "share": float((pair as Array)[1])})
	var spec := {
		"base": HEIRLOOM_WEAPONS[w_idx],
		"inputs": inputs,
		"process": {
			"hs": String(brow.get("heat_source", "hs.charcoal")),
			"bellows": true,
			"quench": String(brow.get("quench", "q.water")),
			"temper": String(brow.get("temper", "t.straw")),
			"folds": int(brow.get("folds", 3)),
			"skill": minf(90.0, float(brow.get("typical_smith_skill", 45.0)) + 20.0),
			"tool_q": 0.7,
			"station": String(brow.get("station", "st.forge")),
		},
		"culture": String(brow.get("culture", "hearthfolk")),
		"world_seed": world_seed,
	}
	var prof := CraftProfile.derive_forge(data, spec)
	if not prof.ok:
		return null
	var orig_owner := int(victim_ids[idx % victim_ids.size()]) if not victim_ids.is_empty() else 0
	var it := ItemModel.create_forged(data, item_id, spec, prof, {
		"maker_id": 0x7000 + m_idx,
		"maker_name": HEIRLOOM_MAKERS[m_idx],
		"origin_settlement": origin_settlement,
		"origin_biome": biome,
		"year": maxi(1, year - age_yrs),
		"tick": maxi(0, tick - age_yrs * 100),
		"owner_of_record": orig_owner,
		"holder_id": looter_id,
	})
	it.record_event("looted", tick, year, looter_id, looter_name, found_place,
			"Recovered from %s (%d yrs old; original owner=%d)" % [found_place, age_yrs, orig_owner])
	if age_yrs > 30:
		it.promote("heirloom_over_30_years", tick, year, looter_id, looter_name, found_place)
	return it


static func _spawn_ritual_dagger(
	data: CraftingData,
	item_id: int,
	world_seed: int,
	lair_id: int,
	idx: int,
	origin_settlement: String,
	biome: String,
	year: int,
	tick: int,
	looter_id: int,
	looter_name: String,
	found_place: String
) -> ItemModel:
	var spec := {
		"base": "wpn.short.dagger",
		"inputs": [
			{"material": "ferrous.deep", "share": 0.9375},
			{"material": "add.grave_dust", "share": 0.0625},
		],
		"process": {
			"hs": "hs.charcoal",
			"bellows": true,
			"quench": "q.profane_water",
			"temper": "t.none",
			"folds": 2,
			"skill": 55.0,
			"tool_q": 0.5,
			"station": "st.forge",
		},
		"culture": "goblin_warren",
		"world_seed": world_seed,
	}
	var prof := CraftProfile.derive_forge(data, spec)
	if not prof.ok:
		return null
	var it := ItemModel.create_forged(data, item_id, spec, prof, {
		"maker_id": 0x7900 + idx,
		"maker_name": "Cult Smiths of %s" % found_place,
		"origin_settlement": origin_settlement,
		"origin_biome": biome,
		"year": maxi(1, year - 5),
		"tick": maxi(0, tick - 50),
		"owner_of_record": 0,
		"holder_id": looter_id,
	})
	it.record_event("looted", tick, year, looter_id, looter_name, found_place, "Seized from %s altar" % found_place)
	return it
