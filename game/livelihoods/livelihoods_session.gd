class_name LivelihoodsSession
extends RefCounted
## M11 Livelihoods & Home Unified Coordinator (`game/livelihoods/livelihoods_session.gd`).
## Coordinates all 5 M11 subsystems per valid `player_slot: int` (0..254):
##   1. FarmingFishingSim     (seasonal farming + biome fishing + freshness)
##   2. FullNeedsDiseaseSim   (`player.needs = full` alongside canonical `NeedsSim` + diseases)
##   3. RowboatSim            (voxel rowboat builder + buoyancy/rowing over WaterField/VoxelLiquid)
##   4. HomesteadBusinessSim  (plan-based homestead construction + furnishing + live Chronicle business)
##   5. FamilyHeirPetsSim     (courtship, marriage, atomic Heir succession, pets, gambling, performing)
##
## Features:
##   - Dynamically registers M11 CommandOps via `CommandOps.register(...)` (never mutates BUILTIN)
##   - Emits canonical `NoticeFeed` surfacing notices and optional `SoundBank` cues
##   - Integrates directly as a `GameSession` subsystem (`ECON` mixed chunk) AND provides
##     lossless `$i64` `export_state_dict()` / `import_state_dict()` + Format-3 `.rlmsav` I/O!
##   - Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO `var_to_bytes`.

const SCHEMA_VERSION := 1

const M11_OP_SPECS := {
	&"farm_till":          {"route": CommandOps.Route.SIM,    "req": ["plot_id"]},
	&"farm_plant":         {"route": CommandOps.Route.SIM,    "req": ["plot_id", "crop_id"]},
	&"farm_water":         {"route": CommandOps.Route.SIM,    "req": ["plot_id"]},
	&"farm_harvest":       {"route": CommandOps.Route.SIM,    "req": ["plot_id"]},
	&"fish_cast":          {"route": CommandOps.Route.SIM,    "req": ["biome_id", "water_body", "gear_id"]},
	&"cure_disease":       {"route": CommandOps.Route.SIM,    "req": ["remedy_id"]},
	&"rowboat_board":      {"route": CommandOps.Route.BUBBLE, "req": ["boat_id", "role"]},
	&"rowboat_row":        {"route": CommandOps.Route.BUBBLE, "req": ["boat_id", "left_oar", "right_oar"]},
	&"homestead_deliver":  {"route": CommandOps.Route.SIM,    "req": ["homestead_id", "materials"]},
	&"homestead_furnish":  {"route": CommandOps.Route.SIM,    "req": ["homestead_id", "slot_key", "item_id"]},
	&"business_price":     {"route": CommandOps.Route.SIM,    "req": ["business_id", "unit_price"]},
	&"court_npc":          {"route": CommandOps.Route.SIM,    "req": ["npc_id", "action_kind"]},
	&"heir_succeed":       {"route": CommandOps.Route.SIM,    "req": ["cause"]},
	&"pet_feed":           {"route": CommandOps.Route.SIM,    "req": ["pet_id"]},
	&"tavern_gamble":      {"route": CommandOps.Route.SIM,    "req": ["wager_cp", "target_call", "round_id"]},
	&"perform_act":        {"route": CommandOps.Route.SIM,    "req": ["act_kind", "venue_kind"]},
}

var world_seed: int = 1
var current_day: int = 1
var settlement_id: int = 1
var knob_feast_impact: float = 1.0  # schema: crafting.feast_impact ([0.0, 2.0], default 1.0)

var farming_fishing: FarmingFishingSim
var needs_disease: FullNeedsDiseaseSim
var rowboats: RowboatSim
var homesteads: HomesteadBusinessSim
var family: FamilyHeirPetsSim

var notice_feed: NoticeFeed = null
var sound_bank: SoundBank = null
var chronicle: Object = null
var water_field: SwimController.WaterField = null

var _registered_slots: Dictionary = {} # valid player_slot (int) -> true


static func register_ops() -> Dictionary:
	var registered: Array[String] = []
	var failed: Array[String] = []
	var keys := M11_OP_SPECS.keys()
	# by text: a bare sort() orders StringNames by where they lie in memory (docs/slice/determinism/README.md)
	keys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for op_name: StringName in keys:
		var sp: Dictionary = M11_OP_SPECS[op_name]
		var ok := CommandOps.register(op_name, int(sp["route"]), sp["req"])
		if ok:
			registered.append(String(op_name))
		else:
			failed.append(String(op_name))
	return {"ok": failed.is_empty(), "registered": registered, "failed": failed}


func _init(
	p_seed: int = 1,
	p_needs_mode: StringName = FullNeedsDiseaseSim.MODE_FULL,
	p_notice_feed: NoticeFeed = null,
	p_sound_bank: SoundBank = null,
	p_chronicle: Object = null
) -> void:
	world_seed = p_seed
	notice_feed = p_notice_feed
	sound_bank = p_sound_bank
	chronicle = p_chronicle
	farming_fishing = FarmingFishingSim.new(p_seed)
	needs_disease = FullNeedsDiseaseSim.new(p_needs_mode, p_seed, null, p_notice_feed)
	rowboats = RowboatSim.new()
	homesteads = HomesteadBusinessSim.new(p_seed)
	family = FamilyHeirPetsSim.new(p_seed)
	register_ops()


static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION


func bind_notice_feed(nf: NoticeFeed) -> void:
	notice_feed = nf
	needs_disease.notice_feed = nf
	if nf != null:
		for s: int in slot_ids():
			nf.register_slot(s)


func bind_sound_bank(sb: SoundBank) -> void:
	sound_bank = sb


func bind_chronicle(ch: Object) -> void:
	chronicle = ch


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if farming_fishing != null:
		farming_fishing.apply_knobs(overrides)
	if family != null:
		family.apply_knobs(overrides)
	if needs_disease != null:
		needs_disease.apply_knobs(overrides)
	if overrides.has("crafting.feast_impact"):
		var fi_v: Variant = overrides["crafting.feast_impact"]
		if (fi_v is float or fi_v is int) and not (fi_v is bool) and is_finite(float(fi_v)):
			knob_feast_impact = clampf(float(fi_v), 0.0, 2.0)


func scale_feast_impact(base_opinion_or_fame: float) -> float:
	if not is_finite(base_opinion_or_fame):
		return 0.0
	var mult := clampf(knob_feast_impact, 0.0, 2.0)
	if mult <= 0.0:
		return 0.0
	if is_equal_approx(mult, 1.0):
		return base_opinion_or_fame
	return base_opinion_or_fame * mult


func host_feast(
	player_slot: int,
	base_opinion: float = 12.0,
	base_fame: float = 8.0,
	guest_count: int = 10,
	faction_id: String = ""
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	if not has_slot(player_slot):
		register_slot(player_slot)
	var opinion_delta := int(round(scale_feast_impact(base_opinion)))
	var fame_delta := int(round(scale_feast_impact(base_fame)))
	var st := family.ensure_slot(player_slot)
	if fame_delta != 0:
		st["renown"] = maxi(0, int(st["renown"]) + fame_delta)
	var standing_after := 0
	if not faction_id.is_empty():
		var fs: Dictionary = st["faction_standing"]
		standing_after = clampi(int(fs.get(faction_id, 0)) + opinion_delta, -100, 100)
		fs[faction_id] = standing_after
	return {
		"ok": true,
		"slot": player_slot,
		"guest_count": maxi(1, guest_count),
		"feast_impact_scale": knob_feast_impact,
		"opinion_delta": opinion_delta,
		"fame_delta": fame_delta,
		"renown_after": int(st["renown"]),
		"faction_standing_after": standing_after,
	}


# ==============================================================================
# GameSession Subsystem Protocol (ECON mixed chunk: shared section 255 + per-slot)
# ==============================================================================

func save_chunk_tag() -> String:
	return "ECON"


func on_join_slot(player_slot: int, person_id: int = 0, tick: int = 0) -> void:
	register_slot(player_slot, person_id if person_id != 0 else (10000 + player_slot), "Rowan", "Hearthbrook", tick)


func on_leave_slot(_player_slot: int) -> void:
	pass


func register_slot(
	player_slot: int,
	person_id: int = 0,
	given_name: String = "Rowan",
	surname: String = "Hearthbrook",
	_tick: int = 0
) -> bool:
	if not is_valid_slot(player_slot):
		return false
	_registered_slots[player_slot] = true
	farming_fishing.register_slot(player_slot)
	needs_disease.register_slot(player_slot)
	homesteads.register_slot(player_slot)
	family.register_slot(player_slot)
	var pid := person_id if person_id != 0 else (10000 + player_slot)
	family.init_lineage(player_slot, given_name, surname, pid)
	if notice_feed != null:
		notice_feed.register_slot(player_slot)
	return true


func has_slot(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and _registered_slots.has(player_slot)


func slot_ids() -> Array[int]:
	var out: Array[int] = []
	for k in _registered_slots.keys():
		out.append(int(k))
	out.sort()
	return out


func season_now() -> String:
	return FarmingFishingSim.season_for_day(current_day)


# ==============================================================================
# CommandBus Execution & Coordinated M11 Operations
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null or not is_valid_slot(cmd.slot):
		return {"ok": false, "error": "invalid_command_slot"}
	var s := cmd.slot
	if not has_slot(s):
		register_slot(s, cmd.actor_id)
	var args: Dictionary = cmd.args
	var res: Dictionary = {"ok": false, "error": "unhandled_op"}

	match cmd.op:
		&"farm_till":
			res = farming_fishing.till_plot(s, String(args["plot_id"]), current_day)
		&"farm_plant":
			var sea := String(args.get("season", season_now()))
			res = farming_fishing.plant_crop(s, String(args["plot_id"]), String(args["crop_id"]), current_day, sea)
		&"farm_water":
			res = farming_fishing.water_plot(s, String(args["plot_id"]), float(args.get("amount", 0.45)))
		&"farm_harvest":
			res = farming_fishing.harvest_plot(s, String(args["plot_id"]), current_day)
			if bool(res.get("ok", false)):
				_surface_event(s, "event.Harvest", "Harvested %d %s (%d cp)." % [int(res["yield"]), String(res["crop_name"]), int(res["value_cp"])])
				_play_cue(s, &"ui_coin_clink", "Harvest gathered")
		&"fish_cast":
			var sea := String(args.get("season", season_now()))
			res = farming_fishing.cast_fishing(s, String(args["biome_id"]), String(args["water_body"]), String(args["gear_id"]), sea, current_day, args.get("weather", {}))
			if bool(res.get("ok", false)) and bool(res.get("caught", false)):
				_play_cue(s, &"ui_notice_chime", "Fish landed")
		&"cure_disease":
			res = needs_disease.apply_remedy(s, String(args["remedy_id"]), String(args.get("disease_id", "")), current_day, settlement_id)
			if bool(res.get("ok", false)):
				_play_cue(s, &"ui_level_unlock", "Remedy taken")
		&"rowboat_board":
			res = rowboats.board_boat(int(args["boat_id"]), s, StringName(String(args["role"])))
		&"rowboat_row":
			var dt := float(args.get("dt", 0.1))
			var cur := Vector2(float(args.get("cur_x", 0.0)), float(args.get("cur_z", 0.0)))
			res = rowboats.step_boat(int(args["boat_id"]), dt, float(args["left_oar"]), float(args["right_oar"]), water_field, cur)
		&"homestead_deliver":
			var hid := String(args["homestead_id"])
			res = homesteads.deliver_materials(s, hid, args["materials"] as Dictionary)
			if bool(res.get("ok", false)) and bool(res.get("completed", false)):
				family.add_deed(s, "homestead:" + hid)
				_surface_deed(s, "deed.Build", "Your homestead '%s' stands complete!" % hid)
				_play_cue(s, &"ui_level_unlock", "Homestead completed")
		&"homestead_furnish":
			res = homesteads.place_furnishing(s, String(args["homestead_id"]), String(args["slot_key"]), String(args["item_id"]))
			if bool(res.get("ok", false)):
				_play_cue(s, &"ui_click", "Furnishing placed")
		&"business_price":
			res = homesteads.set_business_price(s, String(args["business_id"]), int(args["unit_price"]))
		&"court_npc":
			res = family.court_interact(s, int(args["npc_id"]), String(args["action_kind"]), current_day, String(args.get("gift_id", "")), int(args.get("gift_value_cp", 0)))
			if bool(res.get("ok", false)) and String(args["action_kind"]) == "gift":
				_surface_deed(s, "deed.Gift", "Gift well received (approval %d)." % int(res["approval"]))
		&"heir_succeed":
			res = family.execute_heir_succession(s, String(args["cause"]), current_day, homesteads)
			if bool(res.get("ok", false)):
				_surface_event(s, "event.Inheritance", "%s succeeds to the estate (Gen %d)." % [String(res["heir_full_name"]), int(res["generation"])])
				_play_cue(s, &"ui_level_unlock", "Heir succession complete")
		&"pet_feed":
			res = family.feed_pet(s, String(args["pet_id"]), float(args.get("food_quality", 1.0)))
			if bool(res.get("ok", false)):
				_play_cue(s, &"ui_click", "Pet fed")
		&"tavern_gamble":
			if String(args["target_call"]) == "cards":     # lane N: one-and-twenty at the same table
				res = family.play_cards(s, int(args["wager_cp"]), int(args["round_id"]), int(args.get("draws", 2)), int(args.get("opponent_id", 101)), args.get("table_rules", {}))
			else:
				res = family.play_bone_dice(s, int(args["wager_cp"]), String(args["target_call"]), int(args["round_id"]), int(args.get("opponent_id", 101)), args.get("table_rules", {}))
			if bool(res.get("ok", false)):
				var rnd: Dictionary = res["round"]
				if String(rnd["outcome"]) == "win":
					_surface_event(s, "event.ContestWon", "Won %d cp at %s (%s)." % [int(rnd["net_cp"]), "one-and-twenty" if String(rnd["call"]) == "cards" else "bone-dice", str(rnd["dice"])])
					_play_cue(s, &"ui_coin_clink", "Dice wager won")
		&"perform_act":
			var venue_k := String(args["venue_kind"])
			res = family.perform_act(s, String(args["act_kind"]), venue_k, int(args.get("skill_level", 2)), current_day, int(args.get("crowd_size", 12)), int(args.get("tip_cap_cp", 0)))
			if bool(res.get("ok", false)):
				var perf: Dictionary = res["performance"]
				if not is_equal_approx(knob_feast_impact, 1.0) and (venue_k == "feast_hall" or venue_k == "tavern"):  # theme-lint: ok (canonical FamilyHeirPetsSim venue keys)
					var base_ren := int(perf["renown_gain"])
					var scaled_ren := maxi(0, int(round(scale_feast_impact(float(base_ren)))))
					var fst := family.ensure_slot(s)
					fst["renown"] = maxi(0, int(fst["renown"]) + (scaled_ren - base_ren))
					perf["renown_gain"] = scaled_ren
					perf["renown_after"] = int(fst["renown"])
					var perfs_arr: Array = fst["performances"]
					if not perfs_arr.is_empty():
						var last_p: Dictionary = perfs_arr[perfs_arr.size() - 1]
						last_p["renown_gain"] = scaled_ren
						last_p["renown_after"] = int(fst["renown"])
				_play_cue(s, StringName(String(perf["sound_cue"])), "%s earned %d cp" % [String(perf["act_name"]), int(perf["tips_cp"])])
		_:
			res = {"ok": false, "error": "unknown_m11_op:%s" % String(cmd.op)}
	return res


## Lane N: Callable(player_slot), called at the start of each day a slot lives, however many pass at once: the hired hands
## do their day's work before the crops grow and the stall trades (ValleyHands.day). Derived; not saved.
var before_day := Callable()


## Advances one full game day across farming, fish freshness, pets, and businesses for `player_slot`.
func advance_slot_day(player_slot: int, weather: Dictionary = {}, season_override: String = "") -> Dictionary:
	if not is_valid_slot(player_slot) or not has_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	if before_day.is_valid():
		before_day.call(player_slot)
	var sea := season_override if season_override != "" else season_now()
	var f_res := farming_fishing.tick_farm_day(player_slot, current_day, sea, weather)
	var pet_res := family.tick_pets_day(player_slot)
	var pbonus: Dictionary = pet_res.get("pet_bonuses", {})
	var fresh_res := farming_fishing.tick_freshness(player_slot, 24.0, float(weather.get("temp_c", 16.0)), float(pbonus.get("vermin_control", 0.0)))
	var biz_results: Array[Dictionary] = []
	var hst := homesteads.state_of(player_slot)
	var bkeys := (hst["businesses"] as Dictionary).keys()
	bkeys.sort()
	for bk in bkeys:
		biz_results.append(homesteads.tick_business_day(player_slot, String(bk), current_day, chronicle))
	return {
		"ok": true,
		"day": current_day,
		"season": sea,
		"farm": f_res,
		"freshness": fresh_res,
		"pets": pet_res,
		"businesses": biz_results,
	}


func _surface_deed(player_slot: int, deed_key: String, text: String) -> void:
	if notice_feed == null or not notice_feed.has_slot(player_slot):
		return
	notice_feed.push_deed(player_slot, deed_key, {
		"tick": current_day,
		"settlement_id": settlement_id,
		"text": text,
		"is_actor": true,
		"in_settlement": true,
		"now_ms": current_day * 5000,
	})


func _surface_event(player_slot: int, event_key: String, text: String) -> void:
	if notice_feed == null or not notice_feed.has_slot(player_slot):
		return
	notice_feed.push_event(player_slot, event_key, {
		"tick": current_day,
		"settlement_id": settlement_id,
		"text": text,
		"is_actor": true,
		"in_settlement": true,
		"player_caused": true,
		"now_ms": current_day * 5000,
	})


func _play_cue(player_slot: int, cue: StringName, caption: String) -> void:
	if sound_bank == null:
		return
	sound_bank.play_ui(cue, world_seed + current_day, player_slot, SoundBank.BUS_SFX, 0.0, 1.0, caption)


# ==============================================================================
# GameSession Mixed-Chunk Persistence + Lossless `$i64` Export/Import + `.rlmsav`
# ==============================================================================

func save_shared_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_day": current_day,
		"settlement_id": settlement_id,
		"rowboats": rowboats.export_state_dict(),
	}


func load_shared_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "livelihoods shared snapshot must be Dictionary"}
	var snap: Dictionary = d
	var ver_v: Variant = snap.get("schema_version", null)
	if (ver_v is bool) or not (ver_v is int) or int(ver_v) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported livelihoods shared schema_version %s" % str(ver_v)}
	for ik: String in ["world_seed", "current_day", "settlement_id"]:
		var iv: Variant = snap.get(ik, null)
		if (iv is bool) or not (iv is int):
			return {"ok": false, "error": "livelihoods shared.%s must be int" % ik}
	var rb_probe := RowboatSim.new()
	var rb_res := rb_probe.import_state_dict(snap.get("rowboats", null))
	if not bool(rb_res["ok"]):
		return rb_res
	world_seed = int(snap["world_seed"])
	current_day = int(snap["current_day"])
	settlement_id = int(snap["settlement_id"])
	farming_fishing.world_seed = world_seed
	needs_disease.world_seed = world_seed
	homesteads.world_seed = world_seed
	family.world_seed = world_seed
	rowboats.import_state_dict(snap["rowboats"])
	return {"ok": true, "error": ""}


func to_dict(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	return {
		"schema_version": SCHEMA_VERSION,
		"player_slot": player_slot,
		"farming_fishing": farming_fishing.to_dict(player_slot),
		"needs_disease": needs_disease.to_dict(player_slot),
		"homesteads": homesteads.to_dict(player_slot),
		"family": family.to_dict(player_slot),
	}


func from_dict(player_slot: int, d: Variant) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot %d" % player_slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "livelihoods slot snapshot must be Dictionary"}
	var snap: Dictionary = d
	var ver_v: Variant = snap.get("schema_version", null)
	if (ver_v is bool) or not (ver_v is int) or int(ver_v) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported livelihoods slot schema_version %s" % str(ver_v)}

	# Stage every subsystem off-line so ANY failure leaves live state untouched!
	var p_ff := FarmingFishingSim.new(world_seed)
	var r_ff := p_ff.from_dict(player_slot, snap.get("farming_fishing", null))
	if not bool(r_ff["ok"]):
		return r_ff
	var p_nd := FullNeedsDiseaseSim.new(needs_disease.mode, world_seed)
	var r_nd := p_nd.from_dict(player_slot, snap.get("needs_disease", null))
	if not bool(r_nd["ok"]):
		return r_nd
	var p_hb := HomesteadBusinessSim.new(world_seed)
	var r_hb := p_hb.from_dict(player_slot, snap.get("homesteads", null))
	if not bool(r_hb["ok"]):
		return r_hb
	var p_fm := FamilyHeirPetsSim.new(world_seed)
	var r_fm := p_fm.from_dict(player_slot, snap.get("family", null))
	if not bool(r_fm["ok"]):
		return r_fm

	# Atomic commit onto live subsystems
	farming_fishing.from_dict(player_slot, snap["farming_fishing"])
	needs_disease.from_dict(player_slot, snap["needs_disease"])
	homesteads.from_dict(player_slot, snap["homesteads"])
	family.from_dict(player_slot, snap["family"])
	_registered_slots[player_slot] = true
	if notice_feed != null:
		notice_feed.register_slot(player_slot)
	return {"ok": true, "error": ""}


## Exports complete session state encoded safely for lossless `$i64` JSON persistence.
func export_state_dict() -> Dictionary:
	var slots_out := {}
	for s: int in slot_ids():
		slots_out[str(s)] = to_dict(s)
	var raw := {
		"schema_version": SCHEMA_VERSION,
		"shared": save_shared_dict(),
		"slots": slots_out,
	}
	var enc := RealmRng.encode_json_safe_checked(raw, false)
	if not bool(enc["ok"]):
		return {}
	return enc["value"] as Dictionary


## Losslessly & transactionally imports a state dictionary (accepts both `$i64`-tagged JSON dicts
## and already-decoded live GDScript dicts from `RealmRng.parse_json_safe` / `SaveGame.read_envelope`).
## On ANY validation error, live state is completely untouched!
func import_state_dict(snap: Variant) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "livelihoods state must be a Dictionary"}
	var dec := _normalize_i64_variant(snap, 0)
	if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
		return {"ok": false, "error": String(dec.get("error", "invalid $i64 payload"))}
	var root: Dictionary = dec["value"]
	var ver_v: Variant = root.get("schema_version", null)
	if (ver_v is bool) or not (ver_v is int) or int(ver_v) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported livelihoods schema_version %s" % str(ver_v)}
	if not (root.get("shared") is Dictionary) or not (root.get("slots") is Dictionary):
		return {"ok": false, "error": "livelihoods state missing shared or slots"}

	# Stage complete import in a fresh LivelihoodsSession first
	var staged := LivelihoodsSession.new(world_seed, needs_disease.mode)
	var sh_res := staged.load_shared_dict(root["shared"])
	if not bool(sh_res["ok"]):
		return sh_res
	var slots_in: Dictionary = root["slots"]
	var parsed_slots: Array[int] = []
	for sk in slots_in.keys():
		var sks := String(sk)
		if not sks.is_valid_int():
			return {"ok": false, "error": "non-integer slot key '%s'" % sks}
		var sl := sks.to_int()
		var sr := staged.from_dict(sl, slots_in[sk])
		if not bool(sr["ok"]):
			return sr
		parsed_slots.append(sl)
	parsed_slots.sort()

	# Atomic swap onto self (preserve active config knob settings across load)
	var prev_farm_var := farming_fishing.farm_variance
	var prev_virulence := needs_disease.disease_virulence
	var prev_gamble := family.gamble_luck
	world_seed = staged.world_seed
	current_day = staged.current_day
	settlement_id = staged.settlement_id
	farming_fishing = staged.farming_fishing
	farming_fishing.farm_variance = prev_farm_var
	needs_disease = staged.needs_disease
	needs_disease.notice_feed = notice_feed
	needs_disease.disease_virulence = prev_virulence
	rowboats = staged.rowboats
	homesteads = staged.homesteads
	family = staged.family
	family.gamble_luck = prev_gamble
	_registered_slots.clear()
	for sl: int in parsed_slots:
		_registered_slots[sl] = true
		if notice_feed != null:
			notice_feed.register_slot(sl)
	return {"ok": true, "error": "", "slots": parsed_slots}


static func _normalize_i64_variant(v: Variant, depth: int) -> Dictionary:
	if depth > 128:
		return {"ok": false, "value": null, "error": "nesting depth exceeded"}
	if v == null or v is bool or v is int or v is String:
		return {"ok": true, "value": v, "error": ""}
	if v is StringName:
		return {"ok": true, "value": String(v), "error": ""}
	if v is float:
		var fv := float(v)
		if not is_finite(fv):
			return {"ok": false, "value": null, "error": "non-finite float in livelihoods payload"}
		return {"ok": true, "value": fv, "error": ""}
	if v is Array:
		var out_a: Array = []
		for item: Variant in (v as Array):
			var r := _normalize_i64_variant(item, depth + 1)
			if not bool(r["ok"]):
				return r
			out_a.append(r["value"])
		return {"ok": true, "value": out_a, "error": ""}
	if v is Dictionary:
		var d: Dictionary = v
		if d.has(RealmRng.I64_TAG):
			if d.size() != 1 or not (d[RealmRng.I64_TAG] is String):
				return {"ok": false, "value": null, "error": "malformed $i64 value"}
			var parsed := RealmRng.from_hex64(String(d[RealmRng.I64_TAG]), true)
			if not bool(parsed["ok"]):
				return {"ok": false, "value": null, "error": String(parsed["error"])}
			return {"ok": true, "value": int(parsed["value"]), "error": ""}
		var out_d: Dictionary = {}
		for k: Variant in d.keys():
			var rv := _normalize_i64_variant(d[k], depth + 1)
			if not bool(rv["ok"]):
				return rv
			out_d[String(k)] = rv["value"]
		return {"ok": true, "value": out_d, "error": ""}
	return {"ok": false, "value": null, "error": "unsupported type %s" % type_string(typeof(v))}


## Standalone Format-3 `.rlmsav` round-trip helper via canonical `SaveGame` (ZERO `var_to_bytes`).
func save_to_rlmsav(path: String, label: String = "m11_livelihoods") -> Dictionary:
	var sids := slot_ids()
	var slot_count := 1
	for s: int in sids:
		slot_count = maxi(slot_count, s + 1)
	var econ_secs: Array = [SaveGame.slot_section(SaveGame.SHARED_SECTION, {"livelihoods": save_shared_dict()})]
	for s: int in sids:
		econ_secs.append(SaveGame.slot_section(s, {"livelihoods": to_dict(s)}))
	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray([0, 0, 0, 0])),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(sids)),
		SaveGame.make_sectioned_chunk("ECON", econ_secs),
	]
	var header := {
		"world_seed": world_seed,
		"tick": current_day,
		"theme_id": "fantasy",
		"registry_hash": 0,
		"game_build": "realmgdx-m11",
		"schema_version": 2,
		"knob_table": "",
		"journal_cursor": 0,
		"player_slot_count": slot_count,
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"ironman": 0,
		"label": label,
		"world_id": "m11-%s" % RealmRng.to_hex64(world_seed),
	}
	var built := SaveGame.build_envelope(header, chunks)
	if not bool(built["ok"]):
		return built
	return SaveGame.atomic_write(path, built["bytes"], false)


func load_from_rlmsav(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "code": "missing", "error": "file not found: %s" % path}
	var raw := FileAccess.get_file_as_bytes(path)
	var env_res := SaveGame.read_envelope(raw)
	if not bool(env_res["ok"]):
		return env_res
	var env: Dictionary = env_res["envelope"]
	var ctags: Dictionary = env.get("chunks_by_tag", {})
	if not ctags.has("ECON"):
		return {"ok": false, "code": "missing_chunk", "error": "rlmsav missing ECON chunk"}
	var econ: Dictionary = ctags["ECON"]
	var dsecs: Dictionary = econ.get("decoded_sections", {})
	var shared_k := str(SaveGame.SHARED_SECTION)
	if not dsecs.has(shared_k) or not ((dsecs[shared_k] as Dictionary).has("livelihoods")):
		return {"ok": false, "code": "missing_shared", "error": "ECON missing livelihoods shared section 255"}
	var slots_in := {}
	for sk in dsecs.keys():
		if String(sk) == shared_k:
			continue
		var sobj: Dictionary = dsecs[sk]
		if sobj.has("livelihoods"):
			slots_in[String(sk)] = sobj["livelihoods"]
	var snap := {
		"schema_version": SCHEMA_VERSION,
		"shared": (dsecs[shared_k] as Dictionary)["livelihoods"],
		"slots": slots_in,
	}
	return import_state_dict(snap)


# ==============================================================================
# Deterministic Per-Slot & Full-Session Digests
# ==============================================================================

func slot_digest(player_slot: int) -> String:
	if not is_valid_slot(player_slot):
		return ""
	return RealmRng.hash_variant({
		"slot": player_slot,
		"farming_fishing": farming_fishing.slot_digest(player_slot),
		"needs_disease": needs_disease.slot_digest(player_slot),
		"homesteads": homesteads.slot_digest(player_slot),
		"family": family.slot_digest(player_slot),
	})


func state_digest() -> String:
	var slots_d := {}
	for s: int in slot_ids():
		slots_d[str(s)] = slot_digest(s)
	return RealmRng.hash_variant({
		"world_seed": world_seed,
		"current_day": current_day,
		"settlement_id": settlement_id,
		"rowboats": rowboats.state_digest(),
		"slots": slots_d,
	})
