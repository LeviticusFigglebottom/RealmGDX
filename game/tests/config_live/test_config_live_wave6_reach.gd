extends SceneTree
## Wave 6 Config-Reach Live Proof Suite (tools/config_reach/config_reach.py).
##
## Proves that all 26 promoted Wave 6 live GDScript knobs (Travel, Gathering, Dungeons,
## Crafting, Magic, Livelihoods & Combat Durability) genuinely flow from `config_overrides`
## into live runtime subsystems and produce distinct deterministic outcomes across values.
##
##   godot --headless --path game --script res://tests/config_live/test_config_live_wave6_reach.gd

const U := preload("res://people/tests/t_util.gd")
const JK := preload("res://core/journey_knobs.gd")

const WAVE6_KEYS: Array[String] = [
	# Existing 8 W1 knobs
	"travel.encounter_rate",
	"player.gather_yield",
	"dungeon.depth",
	"dungeon.loop_ratio",
	"dungeon.set_pieces",
	"dungeon.era_layers",
	"dungeon.trap_rate",
	"dungeon.loot_richness",
	# 2 travel knobs
	"travel.fast_travel",
	"travel.mounts",
	# 8 crafting knobs
	"crafting.promoted_cap",
	"crafting.discovery",
	"crafting.variance",
	"crafting.power_cap",
	"crafting.max_quirks",
	"crafting.cold_short",
	"crafting.buff_strength",
	"crafting.spoilage",
	# 4 magic knobs
	"magic.legality",
	"magic.profane",
	"magic.spellmaking",
	"magic.mind_spells",
	# 4 livelihoods & combat knobs
	"player.farm_variance",
	"player.gamble_luck",
	"people.disease_virulence",
	"combat.durability",
]


func _initialize() -> void:
	_run.call_deferred()


func _boot_session(ov: Dictionary) -> ValleySession:
	var s := ValleySession.new()
	var res := s.boot({
		"seed": 7,
		"preset": "old_empire",
		"jump_in_year": 2,
		"threads": 2,
		"player_slots": [0],
		"config_overrides": ov,
	})
	if not bool(res.get("ok", false)):
		printerr("ValleySession boot failed: %s" % String(res.get("error", "")))
		s.release()
		return null
	return s


func _pick_other_settlement(s: ValleySession) -> int:
	var cur := int(s.slot_locations.get(0, s.active_settlement_id))
	if s.chronicle != null and s.chronicle.has_method(&"get_settlements"):
		for row_v: Variant in s.chronicle.call(&"get_settlements"):
			if row_v is Dictionary:
				var sid := int((row_v as Dictionary).get("id", 0))
				if sid > 0 and sid != cur:
					return sid
	return 0


func _run() -> void:
	var u = U.new("config_live_wave6_reach")

	# 1. Verify schema marks all 26 Wave 6 knobs as live with this proof script.
	var schema: Dictionary = DataRoot.load_json("config/schema.json")
	var defs := {}
	for kd: Variant in schema.get("knobs", []):
		if kd is Dictionary:
			defs[String((kd as Dictionary).get("key", ""))] = kd
	var non_live: Array[String] = []
	for k: String in WAVE6_KEYS:
		if String((defs.get(k, {}) as Dictionary).get("reach", "")) != "live":
			non_live.append(k)
	u.check(non_live.is_empty(), "all %d Wave 6 reach knobs are marked live in schema.json" % WAVE6_KEYS.size(), non_live)

	# 2. Boot baseline default ValleySession vs low/off override session vs high/alt override session.
	var ov_low := {
		"travel.encounter_rate": 0.0,
		"travel.fast_travel": "off",
		"travel.mounts": false,
		"player.gather_yield": 0.5,
		"dungeon.depth": [1, 1],
		"dungeon.loop_ratio": 0.0,
		"dungeon.set_pieces": [0, 0],
		"dungeon.era_layers": 1,
		"dungeon.trap_rate": 0.0,
		"dungeon.loot_richness": 0.25,
		"crafting.promoted_cap": 16,
		"crafting.discovery": "hidden",
		"crafting.variance": 0.0,
		"crafting.power_cap": 0.7,
		"crafting.max_quirks": 0,
		"crafting.cold_short": false,
		"crafting.buff_strength": 0.0,
		"crafting.spoilage": 0.0,
		"magic.legality": "banned",
		"magic.profane": false,
		"magic.spellmaking": "off",
		"magic.mind_spells": false,
		"player.farm_variance": 0.0,
		"player.gamble_luck": 0.0,
		"people.disease_virulence": 0.0,
		"combat.durability": "off",
	}
	var ov_high := {
		"travel.encounter_rate": 3.0,
		"travel.fast_travel": "anywhere",
		"travel.mounts": true,
		"player.gather_yield": 3.0,
		"dungeon.depth": [5, 6],
		"dungeon.loop_ratio": 0.9,
		"dungeon.set_pieces": [3, 3],
		"dungeon.era_layers": 2,
		"dungeon.trap_rate": 2.0,
		"dungeon.loot_richness": 2.5,
		"crafting.promoted_cap": 64,
		"crafting.discovery": "open",
		"crafting.variance": 2.0,
		"crafting.power_cap": 1.3,
		"crafting.max_quirks": 2,
		"crafting.cold_short": true,
		"crafting.buff_strength": 2.0,
		"crafting.spoilage": 3.0,
		"magic.legality": "free",
		"magic.profane": true,
		"magic.spellmaking": "tutor_only",
		"magic.mind_spells": true,
		"player.farm_variance": 2.0,
		"player.gamble_luck": 2.0,
		"people.disease_virulence": 3.0,
		"combat.durability": "light",
	}

	var s_base := _boot_session({})
	var s_low := _boot_session(ov_low)
	var s_high := _boot_session(ov_high)
	u.check(s_base != null and s_low != null and s_high != null,
		"default, low-override, and high-override ValleySession instances boot cleanly")
	if s_base == null or s_low == null or s_high == null:
		if s_base != null: s_base.release()
		if s_low != null: s_low.release()
		if s_high != null: s_high.release()
		quit(u.finish())
		return

	# 3. Travel knobs: travel.fast_travel, travel.encounter_rate, travel.mounts.
	var dest_id := _pick_other_settlement(s_base)
	u.check(dest_id > 0, "found distinct destination settlement for travel tests", dest_id)
	if dest_id > 0:
		var p_base := s_base.plan_settlement_travel(0, dest_id, "trot")
		var p_low := s_low.plan_settlement_travel(0, dest_id, "trot")
		var p_high := s_high.plan_settlement_travel(0, dest_id, "trot")
		u.check(bool(p_base.get("ok", false)) and not bool(p_low.get("ok", true))
			and String(p_low.get("error", "")) == "fast_travel_disabled",
			"travel.fast_travel='off' disables settlement travel vs default 'roads'",
			[p_base.get("ok"), p_low.get("ok"), p_low.get("error")])
		u.check(bool(p_high.get("ok", false))
			and float(p_high.get("encounter_chance", 0.0)) > float(p_base.get("encounter_chance", 0.0)),
			"travel.encounter_rate=3.0 increases road encounter chance vs default 1.0",
			[p_base.get("encounter_chance"), p_high.get("encounter_chance")])

		var s_zero_enc := _boot_session({"travel.encounter_rate": 0.0})
		u.check(s_zero_enc != null, "zero-encounter ValleySession boots cleanly")
		if s_zero_enc != null:
			var p_zero := s_zero_enc.plan_settlement_travel(0, dest_id, "trot")
			u.check(bool(p_zero.get("ok", false)) and is_equal_approx(float(p_zero.get("encounter_chance", -1.0)), 0.0),
				"travel.encounter_rate=0.0 zeroes road encounter chance", p_zero.get("encounter_chance"))
			s_zero_enc.release()

		s_base.ensure_hub_models(0, "MountedBase")
		s_low.ensure_hub_models(0, "NoMountLow")
		if s_base.hub_m8 != null and s_base.hub_m8.travel != null and s_base.hub_m8.travel.slots.has(0):
			(s_base.hub_m8.travel.slots[0] as Dictionary)["mounted_id"] = 1
		if s_low.hub_m8 != null and s_low.hub_m8.travel != null and s_low.hub_m8.travel.slots.has(0):
			(s_low.hub_m8.travel.slots[0] as Dictionary)["mounted_id"] = 1
		u.check(s_base.slot_has_mount(0) == true and s_low.slot_has_mount(0) == false,
			"travel.mounts=false suppresses slot mount ownership vs true",
			[s_base.slot_has_mount(0), s_low.slot_has_mount(0)])

	# 4. Gathering knob: player.gather_yield.
	var gather_base_total := 0
	var gather_high_total := 0
	for _i in 6:
		var gb := s_base.perform_gather_action(0, "forage", {"biome": "temperate_meadow"})
		var gh := s_high.perform_gather_action(0, "forage", {"biome": "temperate_meadow"})
		gather_base_total += int(gb.get("qty", 0))
		gather_high_total += int(gh.get("qty", 0))
	u.check(gather_high_total > gather_base_total,
		"player.gather_yield=3.0 yields more gathered goods than default 1.0 (%d vs %d)" % [gather_high_total, gather_base_total])

	# 5. All 6 Dungeon knobs via DungeonRoster.resolve_knobs + DungeonRoster.plan + live ValleySession roster.
	var dk_low := DungeonRoster.resolve_knobs(JK.overrides_of(s_low))
	var dk_high := DungeonRoster.resolve_knobs(JK.overrides_of(s_high))
	var kinds := DungeonRoster.load_kinds()
	var sample_sites := [
		{"id": "site_1", "seed": 1001, "poi": "ruined_tower", "biome": "temperate_meadow", "pos": Vector2(100, 100), "ground_y": 10.0, "node": "n1"},
		{"id": "site_2", "seed": 2002, "poi": "abandoned_mine", "biome": "alpine", "pos": Vector2(400, 200), "ground_y": 25.0, "node": "n2"},
	]
	var r_low := DungeonRoster.plan(sample_sites, 7, dk_low, kinds)
	var r_high := DungeonRoster.plan(sample_sites, 7, dk_high, kinds)
	u.check(bool(r_low.get("ok", false)) and bool(r_high.get("ok", false))
		and not (r_low["specs"] as Array).is_empty() and not (r_high["specs"] as Array).is_empty(),
		"DungeonRoster plans deterministically under low and high dungeon overrides")
	if not (r_low["specs"] as Array).is_empty() and not (r_high["specs"] as Array).is_empty():
		var sp_lo: Dictionary = (r_low["specs"] as Array)[0]
		var sp_hi: Dictionary = (r_high["specs"] as Array)[0]
		u.check(int(sp_lo["depth"]) == 1 and int(sp_hi["depth"]) >= 5,
			"dungeon.depth shifts planned dungeon levels ([1,1] vs [5,6])", [sp_lo["depth"], sp_hi["depth"]])
		u.check(is_equal_approx(float(sp_lo["loop_ratio"]), 0.0) and is_equal_approx(float(sp_hi["loop_ratio"]), 0.9),
			"dungeon.loop_ratio reaches planned spec (0.0 vs 0.9)", [sp_lo["loop_ratio"], sp_hi["loop_ratio"]])
		u.check(int(sp_lo["set_pieces"]) == 0 and int(sp_hi["set_pieces"]) == 3,
			"dungeon.set_pieces shifts hero rooms ([0,0] vs [3,3])", [sp_lo["set_pieces"], sp_hi["set_pieces"]])
		u.check(int(sp_lo["era_layers"]) == 1 and int(sp_hi["era_layers"]) == 2,
			"dungeon.era_layers shifts max era layers (1 vs 2)", [sp_lo["era_layers"], sp_hi["era_layers"]])
		u.check(is_equal_approx(float(sp_lo["trap_rate"]), 0.0) and is_equal_approx(float(sp_hi["trap_rate"]), 2.0),
			"dungeon.trap_rate reaches planned spec (0.0 vs 2.0)", [sp_lo["trap_rate"], sp_hi["trap_rate"]])
		u.check(is_equal_approx(float(sp_lo["loot_richness"]), 0.25) and is_equal_approx(float(sp_hi["loot_richness"]), 2.5),
			"dungeon.loot_richness reaches planned spec (0.25 vs 2.5)", [sp_lo["loot_richness"], sp_hi["loot_richness"]])
		u.check(String(r_low["digest"]) != String(r_high["digest"]),
			"dungeon overrides produce distinct DungeonRoster SHA-256 digests")
	var live_r_lo := s_low.ensure_site_dungeon_roster({}, true)
	var live_r_hi := s_high.ensure_site_dungeon_roster({}, true)
	u.check(not live_r_lo.is_empty() and not live_r_hi.is_empty(),
		"ValleySession.ensure_site_dungeon_roster runs cleanly under both dungeon override sets")

	# 6. All 8 Crafting knobs via ValleySession.m9_world.item_ledger & campcraft_sim.
	var led_base: ItemLedger = s_base.m9_world.item_ledger
	var led_low: ItemLedger = s_low.m9_world.item_ledger
	var led_high: ItemLedger = s_high.m9_world.item_ledger

	# 6a. crafting.promoted_cap (16 vs 64)
	u.check(led_low.promoted_cap == 16 and led_base.promoted_cap == 64,
		"crafting.promoted_cap propagates into ItemLedger (16 vs 64)", [led_low.promoted_cap, led_base.promoted_cap])
	var low_pids: Array[int] = []
	for k in 18:
		var fr_lo := led_low.submit_command(0, "forge_item", {
			"base": "wpn.blade.arming",
			"inputs": [{"material": "ferrous.bloom", "share": 1.0}],
			"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 1, "skill": 45, "tool_q": 0.5, "station": "st.forge"},
		})
		var fid_lo := int(fr_lo["item_id"])
		low_pids.append(fid_lo)
		led_low.submit_command(0, "record_slay", {"item_id": fid_lo, "victim_name": "Raider_%d" % k})
		var fr_ba := led_base.submit_command(0, "forge_item", {
			"base": "wpn.blade.arming",
			"inputs": [{"material": "ferrous.bloom", "share": 1.0}],
			"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 1, "skill": 45, "tool_q": 0.5, "station": "st.forge"},
		})
		led_base.submit_command(0, "record_slay", {"item_id": int(fr_ba["item_id"]), "victim_name": "Raider_%d" % k})
	var low_prom_cnt := (led_low.slot_state(0)["promoted_item_ids"] as Array).size()
	var base_prom_cnt := (led_base.slot_state(0)["promoted_item_ids"] as Array).size()
	u.check(low_prom_cnt == 16 and base_prom_cnt == 18 and not led_low.get_item(0, low_pids[0]).promoted,
		"crafting.promoted_cap=16 demotes LRU items beyond 16 while cap=64 keeps all 18",
		[low_prom_cnt, base_prom_cnt, led_low.get_item(0, low_pids[0]).promoted])

	# 6b. crafting.discovery ("hidden" vs "journal" vs "open")
	var disc_low := String((led_low.slot_state(0)["knowledge"] as Dictionary)["discovery_mode"])
	var disc_base := String((led_base.slot_state(0)["knowledge"] as Dictionary)["discovery_mode"])
	var disc_high := String((led_high.slot_state(0)["knowledge"] as Dictionary)["discovery_mode"])
	u.check(disc_low == "hidden" and disc_base == "journal" and disc_high == "open",
		"crafting.discovery sets ItemLedger slot knowledge discovery_mode (hidden/journal/open)",
		[disc_low, disc_base, disc_high])

	# 6c. crafting.variance (0.0 vs 2.0)
	var min_q_lo := 999
	var max_q_lo := -1
	var min_q_hi := 999
	var max_q_hi := -1
	for _i in 12:
		var vf_lo := led_low.submit_command(0, "forge_item", {
			"base": "wpn.blade.arming",
			"inputs": [{"material": "ferrous.bloom", "share": 1.0}],
			"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 2, "skill": 50, "tool_q": 0.5, "station": "st.forge"},
		})
		var vf_hi := led_high.submit_command(0, "forge_item", {
			"base": "wpn.blade.arming",
			"inputs": [{"material": "ferrous.bloom", "share": 1.0}],
			"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 2, "skill": 50, "tool_q": 0.5, "station": "st.forge"},
		})
		var q_lo := int((vf_lo["profile"] as Dictionary)["stats"]["quality"])
		var q_hi := int((vf_hi["profile"] as Dictionary)["stats"]["quality"])
		min_q_lo = mini(min_q_lo, q_lo)
		max_q_lo = maxi(max_q_lo, q_lo)
		min_q_hi = mini(min_q_hi, q_hi)
		max_q_hi = maxi(max_q_hi, q_hi)
	u.check(min_q_lo == max_q_lo and max_q_hi > min_q_hi,
		"crafting.variance=0.0 gives repeatable quality while 2.0 creates measurable spread",
		[[min_q_lo, max_q_lo], [min_q_hi, max_q_hi]])

	# 6d. crafting.power_cap (0.7 vs 1.3)
	var hi_forge_spec := {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.steel", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 6, "skill": 98, "tool_q": 1.0, "station": "st.guild_forge"},
	}
	var pc_lo := led_low.submit_command(0, "forge_item", hi_forge_spec)
	var pc_hi := led_high.submit_command(0, "forge_item", hi_forge_spec)
	var dmg_lo := float((pc_lo["profile"] as Dictionary)["stats"]["light_damage"])
	var dmg_hi := float((pc_hi["profile"] as Dictionary)["stats"]["light_damage"])
	u.check(bool(pc_lo.get("ok", false)) and bool(pc_hi.get("ok", false)) and dmg_hi > dmg_lo,
		"crafting.power_cap caps forged weapon damage (0.7 -> %.1f < 1.3 -> %.1f)" % [dmg_lo, dmg_hi])

	# 6e. crafting.max_quirks (0 vs 2)
	var quirk_spec := {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bog", "share": 0.875}, {"material": "add.silver_dust", "share": 0.125}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.holy_water", "temper": "t.none", "folds": 2, "skill": 55, "tool_q": 0.6, "station": "st.forge"},
	}
	var mq_lo := led_low.submit_command(0, "forge_item", quirk_spec)
	var mq_hi := led_high.submit_command(0, "forge_item", quirk_spec)
	var qs_lo: Array = (mq_lo["profile"] as Dictionary).get("quirks", [])
	var qs_hi: Array = (mq_hi["profile"] as Dictionary).get("quirks", [])
	u.check(qs_lo.is_empty() and qs_hi.size() >= 1,
		"crafting.max_quirks=0 strips all quirks vs max_quirks=2", [qs_lo, qs_hi])

	# 6f. crafting.cold_short (false vs true with max_quirks=2)
	var cs_ledger := ItemLedger.new(led_base.data, 777, 200, 100)
	cs_ledger.join_player(0, 1001, "BogSmith")
	var bog_spec := {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bog", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.water", "temper": "t.none", "folds": 1, "skill": 45, "tool_q": 0.5, "station": "st.forge"},
	}
	cs_ledger.apply_knobs({"crafting.cold_short": true, "crafting.max_quirks": 2})
	var cs_on := cs_ledger.submit_command(0, "forge_item", bog_spec)
	cs_ledger.apply_knobs({"crafting.cold_short": false, "crafting.max_quirks": 2})
	var cs_off := cs_ledger.submit_command(0, "forge_item", bog_spec)
	var q_cs_on: Array = (cs_on["profile"] as Dictionary).get("quirks", [])
	var q_cs_off: Array = (cs_off["profile"] as Dictionary).get("quirks", [])
	u.check(("cold_short" in q_cs_on) and not ("cold_short" in q_cs_off),
		"crafting.cold_short=false suppresses bog-iron cold_short flaw vs true", [q_cs_on, q_cs_off])

	# 6g. crafting.buff_strength (0.0 vs 2.0) across ItemLedger cook_dish & CampcraftHearthSim cook_recipe
	var stew_spec := {
		"template": "dish.stew",
		"method": "cook.boil",
		"inputs": [{"ingredient": "meat.domestic", "share": 0.5}, {"ingredient": "grain.hardy", "share": 0.5}],
		"station": "st.kitchen",
	}
	var ck_lo := led_low.submit_command(0, "cook_dish", stew_spec)
	var ck_hi := led_high.submit_command(0, "cook_dish", stew_spec)
	var fed_lo := 1.0
	var fed_hi := 1.0
	for b_v: Variant in ((ck_lo["profile"] as Dictionary).get("buffs", []) as Array):
		if b_v is Dictionary and String((b_v as Dictionary).get("id", "")) == "buff.fed":
			fed_lo = float((b_v as Dictionary).get("stamina_regen_mult", 1.0))
	for b_v: Variant in ((ck_hi["profile"] as Dictionary).get("buffs", []) as Array):
		if b_v is Dictionary and String((b_v as Dictionary).get("id", "")) == "buff.fed":
			fed_hi = float((b_v as Dictionary).get("stamina_regen_mult", 1.0))
	u.check(is_equal_approx(fed_lo, 1.0) and fed_hi > fed_lo,
		"crafting.buff_strength scales ItemLedger cooked meal buffs (0.0 -> %.3f vs 2.0 -> %.3f)" % [fed_lo, fed_hi])

	var camp_lo := s_low.ensure_campcraft_sim(0)
	var camp_hi := s_high.ensure_campcraft_sim(0)
	camp_lo.ignite_fire(0, "seasoned_oak", "flint_and_steel", 2)
	camp_hi.ignite_fire(0, "seasoned_oak", "flint_and_steel", 2)
	var meal_lo := camp_lo.cook_recipe(0, "venison_pottage")
	var meal_hi := camp_hi.cook_recipe(0, "venison_pottage")
	var stam_lo := int((meal_lo["meal"] as Dictionary)["stamina_buff_milli"])
	var stam_hi := int((meal_hi["meal"] as Dictionary)["stamina_buff_milli"])
	u.check(stam_lo == 0 and stam_hi > 0,
		"crafting.buff_strength scales CampcraftHearthSim meal buffs (0.0 -> %d vs 2.0 -> %d)" % [stam_lo, stam_hi])

	# 6h. crafting.spoilage (0.0 vs 3.0) across ItemLedger & CampcraftHearthSim.simulate_night
	var sp_days_lo := float((ck_lo["profile"] as Dictionary).get("spoil_days", 0.0))
	var sp_days_hi := float((ck_hi["profile"] as Dictionary).get("spoil_days", 0.0))
	var fr_check_lo := led_low.compute_item_freshness(ck_lo["item"] as ItemModel, 2.0)
	var fr_check_hi := led_high.compute_item_freshness(ck_hi["item"] as ItemModel, 2.0)
	var brew_spec := {
		"base": "base.water",
		"process": "alch.steep",
		"delivery": "drink",
		"station": "st.alembic",
		"inputs": [{"ingredient": "herb.bitter", "share": 1.0}],
	}
	var br_lo := led_low.submit_command(0, "brew_potion", brew_spec)
	var br_hi := led_high.submit_command(0, "brew_potion", brew_spec)
	u.check(sp_days_lo > sp_days_hi and int(fr_check_lo["freshness_u8"]) == 255
		and int(fr_check_hi["freshness_u8"]) < 255
		and int((br_lo["profile"] as Dictionary)["shelf_life_days"]) > int((br_hi["profile"] as Dictionary)["shelf_life_days"]),
		"crafting.spoilage=0.0 prevents food/potion decay while 3.0 accelerates decay",
		[sp_days_lo, sp_days_hi, fr_check_lo["freshness_u8"], fr_check_hi["freshness_u8"]])

	var left_before_lo := int((meal_lo["meal"] as Dictionary)["spoilage_hours_left_milli"])
	var left_before_hi := int((meal_hi["meal"] as Dictionary)["spoilage_hours_left_milli"])
	camp_lo.simulate_night(0)
	camp_hi.simulate_night(0)
	var left_after_lo := int(((camp_lo.get_slot_state(0)["pack_meals"] as Array)[0] as Dictionary)["spoilage_hours_left_milli"])
	var left_after_hi := int(((camp_hi.get_slot_state(0)["pack_meals"] as Array)[0] as Dictionary)["spoilage_hours_left_milli"])
	u.check(left_after_lo == left_before_lo and left_after_hi < left_before_hi,
		"crafting.spoilage=0.0 stops CampcraftHearthSim night spoilage while 3.0 decays meals",
		[[left_before_lo, left_after_lo], [left_before_hi, left_after_hi]])

	# 7. All 4 Magic knobs: magic.legality, magic.profane, magic.spellmaking, magic.mind_spells.
	var brg_base := s_base.m9_spell_bridge
	var brg_low := s_low.m9_spell_bridge
	var brg_high := s_high.m9_spell_bridge
	u.check(brg_base.law_regime == "free" and brg_low.law_regime == "banned" and brg_high.law_regime == "free",
		"magic.legality propagates into ValleyM9SpellBridge.law_regime (free vs banned)",
		[brg_base.law_regime, brg_low.law_regime, brg_high.law_regime])
	var sample_rec := brg_base.compose_for_slot(0, "heat", "bolt")
	u.check(bool(sample_rec.get("ok", false))
		and not brg_base._is_cast_illegal(0, sample_rec)
		and brg_low._is_cast_illegal(0, sample_rec),
		"magic.legality='banned' flags composed casts illegal vs 'free'")

	var prof_ok := brg_base.compose_for_slot(0, "heat", "bolt", ["profane"])
	var prof_comp_off := M9SpellComposer.new(7)
	prof_comp_off.apply_knobs({"magic.profane": false, "magic.spellmaking": "free"})
	var prof_blocked := prof_comp_off.compose_spell("heat", "bolt", ["profane"])
	u.check(bool(prof_ok.get("ok", false)) and bool(prof_ok.get("profane", false))
		and not bool(prof_blocked.get("ok", true)) and String(prof_blocked.get("error", "")) == "profane_disabled"
		and s_low.m9_world.spell_composer.profane_allowed == false
		and s_base.m9_world.spell_composer.profane_allowed == true,
		"magic.profane=false blocks profane modifier composition vs true",
		[prof_ok.get("ok"), prof_blocked.get("error"), s_low.m9_world.spell_composer.profane_allowed])

	var sm_off := brg_low.compose_for_slot(0, "heat", "bolt", [], {"with_tutor": true})
	var sm_tutor_no := brg_high.compose_for_slot(0, "heat", "bolt", [], {})
	var sm_tutor_yes := brg_high.compose_for_slot(0, "heat", "bolt", [], {"with_tutor": true})
	u.check(not bool(sm_off.get("ok", true)) and String(sm_off.get("error", "")) == "spellmaking_disabled"
		and not bool(sm_tutor_no.get("ok", true)) and String(sm_tutor_no.get("error", "")) == "spellmaking_requires_tutor"
		and bool(sm_tutor_yes.get("ok", false)),
		"magic.spellmaking enforces 'off', 'tutor_only', and 'free' cleanly",
		[sm_off.get("error"), sm_tutor_no.get("error"), sm_tutor_yes.get("ok")])

	var pm_base := s_base.ensure_post_m14_seeded(0)
	var pm_low := s_low.ensure_post_m14_seeded(0)
	var mind_target := {"id": 9001, "name": "Bailiff", "traits": {"bold": 0, "pious": 0, "honest": 0, "hot": 20}, "rank": 1}
	var m_ok := pm_base.mind_magic.cast_mind_spell(0, "calm", mind_target, 10)
	var m_blocked := pm_low.mind_magic.cast_mind_spell(0, "calm", mind_target, 10)
	u.check(bool(m_ok.get("ok", false)) and not bool(m_blocked.get("ok", true))
		and String(m_blocked.get("error", "")) == "mind_spells_disabled",
		"magic.mind_spells=false blocks cast_mind_spell vs true",
		[m_ok.get("ok"), m_blocked.get("error")])

	# 8. Livelihoods knobs: player.farm_variance, player.gamble_luck, people.disease_virulence.
	var ff_lo := s_low.livelihoods.farming_fishing
	var ff_hi := s_high.livelihoods.farming_fishing
	var min_y_lo := 999
	var max_y_lo := -1
	var min_y_hi := 999
	var max_y_hi := -1
	for d in range(20, 30):
		var pid := "p_%d" % d
		ff_lo.create_plot(0, pid, "temperate_meadow", 0.85)
		ff_lo.till_plot(0, pid, d)
		ff_lo.plant_crop(0, pid, "barley", d, "spring")
		var pl_lo: Dictionary = (ff_lo._slots[0]["plots"] as Dictionary)[pid]
		pl_lo["growth_progress"] = 1.0
		pl_lo["stage"] = 3
		var hr_lo := ff_lo.harvest_plot(0, pid, d)
		var yl := int(hr_lo.get("yield", 0))
		min_y_lo = mini(min_y_lo, yl)
		max_y_lo = maxi(max_y_lo, yl)

		ff_hi.create_plot(0, pid, "temperate_meadow", 0.85)
		ff_hi.till_plot(0, pid, d)
		ff_hi.plant_crop(0, pid, "barley", d, "spring")
		var pl_hi: Dictionary = (ff_hi._slots[0]["plots"] as Dictionary)[pid]
		pl_hi["growth_progress"] = 1.0
		pl_hi["stage"] = 3
		var hr_hi := ff_hi.harvest_plot(0, pid, d)
		var yh := int(hr_hi.get("yield", 0))
		min_y_hi = mini(min_y_hi, yh)
		max_y_hi = maxi(max_y_hi, yh)
	# Note: farming_skill climbs monotonically during harvests; verify exact variance knob on equal-skill isolated plots too!
	var ff_eq_lo := FarmingFishingSim.new(77)
	var ff_eq_hi := FarmingFishingSim.new(77)
	ff_eq_lo.apply_knobs({"player.farm_variance": 0.0})
	ff_eq_hi.apply_knobs({"player.farm_variance": 2.0})
	var eq_lo_vals: Array[int] = []
	var eq_hi_vals: Array[int] = []
	for d in range(10, 22):
		var pid := "eq_%d" % d
		ff_eq_lo.create_plot(0, pid, "temperate_meadow", 0.85)
		ff_eq_lo.till_plot(0, pid, d)
		ff_eq_lo.plant_crop(0, pid, "barley", d, "spring")
		((ff_eq_lo._slots[0]["plots"] as Dictionary)[pid] as Dictionary)["growth_progress"] = 1.0
		((ff_eq_lo._slots[0]["plots"] as Dictionary)[pid] as Dictionary)["stage"] = 3
		(ff_eq_lo._slots[0] as Dictionary)["farming_xp"] = 0
		(ff_eq_lo._slots[0] as Dictionary)["farming_skill"] = 1
		eq_lo_vals.append(int(ff_eq_lo.harvest_plot(0, pid, d)["yield"]))

		ff_eq_hi.create_plot(0, pid, "temperate_meadow", 0.85)
		ff_eq_hi.till_plot(0, pid, d)
		ff_eq_hi.plant_crop(0, pid, "barley", d, "spring")
		((ff_eq_hi._slots[0]["plots"] as Dictionary)[pid] as Dictionary)["growth_progress"] = 1.0
		((ff_eq_hi._slots[0]["plots"] as Dictionary)[pid] as Dictionary)["stage"] = 3
		(ff_eq_hi._slots[0] as Dictionary)["farming_xp"] = 0
		(ff_eq_hi._slots[0] as Dictionary)["farming_skill"] = 1
		eq_hi_vals.append(int(ff_eq_hi.harvest_plot(0, pid, d)["yield"]))
	var lo_flat: bool = int(eq_lo_vals.min()) == int(eq_lo_vals.max())
	var hi_spread: bool = int(eq_hi_vals.max()) > int(eq_hi_vals.min())
	u.check(is_equal_approx(ff_lo.farm_variance, 0.0) and is_equal_approx(ff_hi.farm_variance, 2.0)
		and lo_flat and hi_spread,
		"player.farm_variance=0.0 eliminates harvest yield randomness while 2.0 creates spread",
		[eq_lo_vals, eq_hi_vals])

	# 8b. player.gamble_luck (0.0 vs 2.0)
	var fam_lo := s_low.livelihoods.family
	var fam_hi := s_high.livelihoods.family
	(fam_lo.ensure_slot(0) as Dictionary)["coin_cp"] = 1000
	(fam_hi.ensure_slot(0) as Dictionary)["coin_cp"] = 1000
	var wins_lo := 0
	var wins_hi := 0
	for r_id in range(1, 31):
		var gr_lo := fam_lo.play_bone_dice(0, 5, "high", r_id, 101)
		var gr_hi := fam_hi.play_bone_dice(0, 5, "high", r_id, 101)
		if String((gr_lo["round"] as Dictionary)["outcome"]) == "win":
			wins_lo += 1
		if String((gr_hi["round"] as Dictionary)["outcome"]) == "win":
			wins_hi += 1
	u.check(is_equal_approx(fam_lo.gamble_luck, 0.0) and is_equal_approx(fam_hi.gamble_luck, 2.0)
		and wins_hi > wins_lo,
		"player.gamble_luck shifts deterministic bone-dice win rate (0.0 -> %d/30 vs 2.0 -> %d/30)" % [wins_lo, wins_hi])

	# 8c. people.disease_virulence (0.0 vs 3.0)
	var nd_lo := s_low.livelihoods.needs_disease
	var nd_hi := s_high.livelihoods.needs_disease
	var caught_lo := false
	for t in range(1, 13):
		var ex_lo := nd_lo.expose_slot(0, "swamp_ague", 0.35, t, 1)
		if bool(ex_lo.get("contracted", false)):
			caught_lo = true
	var ex_hi := nd_hi.expose_slot(0, "swamp_ague", 0.35, 1, 1)
	u.check(is_equal_approx(nd_lo.disease_virulence, 0.0) and is_equal_approx(nd_hi.disease_virulence, 3.0)
		and not caught_lo and bool(ex_hi.get("contracted", false)),
		"people.disease_virulence=0.0 blocks infection while 3.0 triples exposure probability",
		[caught_lo, ex_hi.get("contracted")])

	# 9. Combat durability knob: combat.durability ("off" vs "light" vs "full") on ItemLedger & M9ArmourMaterials.
	var wear_spec := {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bloom", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 1, "skill": 45, "tool_q": 0.5, "station": "st.forge"},
		"variance_knob": 0.0,
	}
	var w_off_res := led_low.submit_command(0, "forge_item", wear_spec)
	var w_lgt_res := led_high.submit_command(0, "forge_item", wear_spec)
	var w_ful_res := led_base.submit_command(0, "forge_item", wear_spec)
	var id_off := int(w_off_res["item_id"])
	var id_lgt := int(w_lgt_res["item_id"])
	var id_ful := int(w_ful_res["item_id"])
	var max_d := int((w_ful_res["item"] as ItemModel).condition["max_durability_hits"])
	led_low.submit_command(0, "wear_item", {"item_id": id_off, "hits_lost": 100})
	led_high.submit_command(0, "wear_item", {"item_id": id_lgt, "hits_lost": 100})
	led_base.submit_command(0, "wear_item", {"item_id": id_ful, "hits_lost": 100})
	var d_off := int(led_low.get_item(0, id_off).condition["durability_hits"])
	var d_lgt := int(led_high.get_item(0, id_lgt).condition["durability_hits"])
	var d_ful := int(led_base.get_item(0, id_ful).condition["durability_hits"])
	u.check(d_off == max_d and d_off > d_lgt and d_lgt > d_ful,
		"combat.durability scales ItemLedger weapon wear (off=%d > light=%d > full=%d of %d)" % [d_off, d_lgt, d_ful, max_d])

	var arm_off := s_low.m9_world.armour
	var arm_lgt := s_high.m9_world.armour
	var arm_ful := s_base.m9_world.armour
	arm_off.equip_piece(0, "torso", "con.mail", "steel")
	arm_lgt.equip_piece(0, "torso", "con.mail", "steel")
	arm_ful.equip_piece(0, "torso", "con.mail", "steel")
	arm_off.mitigate_physical(0, "torso", {"cut": 40.0})
	arm_lgt.mitigate_physical(0, "torso", {"cut": 40.0})
	arm_ful.mitigate_physical(0, "torso", {"cut": 40.0})
	var c_off := float((arm_off.get_slot_armour(0)["pieces"] as Dictionary)["torso"]["condition"])
	var c_lgt := float((arm_lgt.get_slot_armour(0)["pieces"] as Dictionary)["torso"]["condition"])
	var c_ful := float((arm_ful.get_slot_armour(0)["pieces"] as Dictionary)["torso"]["condition"])
	u.check(is_equal_approx(c_off, 1.0) and c_off > c_lgt and c_lgt > c_ful,
		"combat.durability scales M9ArmourMaterials physical wear (off=%.4f > light=%.4f > full=%.4f)" % [c_off, c_lgt, c_ful])

	s_base.release()
	s_low.release()
	s_high.release()

	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	u.check(orphans == 0, "zero orphan nodes at exit", orphans)
	quit(u.finish())
