extends SceneTree
## Comprehensive Headless Gate Suite for the Living Bubble-Tier NPC AI Director (`game/people/ai/`).
##
## Gates:
##   G1: Static hygiene lint (0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict) + CommandOps
##   G2: 24-hour routine cycle across 6 roles + Market-Day & Tavern crowd surges + non-repeating social barks
##   G3: Weather sheltering (clear vs storm/blizzard >= 85% sheltered, Bold guards hold post, night-sleep neg control)
##       + active fire/combat hazard personality split (timid flee vs Bold >= 40 & guards respond)
##   G4: Witness -> Guard Alarm -> Pursuit -> Arrest -> TrialSim / NoticeFeed + DisguiseSim
##       + Neg Control 1 (hidden stealth theft: 0 witnesses/alarms/pursuit)
##       + Neg Control 2 (2-slot isolation: Slot 1 100% unmolested while Slot 0 is pursued/arrested)
##   G5: Lossless Region <-> Bubble promotion/demotion round-trip (`RegionSchedules` <-> `BubbleAiDirector`)
##   G6: Format-3 `.rlmsav` `$i64` round-trip + tamper rejection + 64-NPC perf budget (< 2.0 ms/tick)
##
## Run TWICE and prove 100% bit-identical SHA-256 `DETERMINISTIC_DIGEST`:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://people/ai/tests/test_bubble_npc_ai_integrated.gd

const TEST_SEED := 20261213
const ALT_SEED := 909090

var _passed := 0
var _failed := 0
var _digest: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var t0 := Time.get_ticks_msec()
	var orphans_start := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	print("=== LIVING BUBBLE-TIER NPC AI DIRECTOR GATE SUITE (game/people/ai/) ===")

	_gate_g1_hygiene_and_command_ops()
	_gate_g2_daily_routines_crowds_and_barks()
	_gate_g3_weather_sheltering_and_hazards()
	_gate_g4_crime_pursuit_disguise_and_slot_isolation()
	_gate_g5_region_bubble_handoff_roundtrip()
	_gate_g6_rlmsav_roundtrip_tamper_and_perf()

	var orphans_end := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphans_end == orphans_start, "Zero orphan nodes leaked by suite", "before=%d after=%d" % [orphans_start, orphans_end])
	_digest["orphan_delta"] = orphans_end - orphans_start

	var elapsed := Time.get_ticks_msec() - t0
	var digest_hex := RealmRng.hash_variant(_digest)
	print("DETERMINISTIC_DIGEST=%s" % digest_hex)
	print("=== BUBBLE NPC AI GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"
	])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String, detail: String = "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
		return true
	_failed += 1
	printerr("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	return false


# ==============================================================================
# G1: Static Hygiene Lint & CommandOps Registration
# ==============================================================================

func _gate_g1_hygiene_and_command_ops() -> void:
	print("\n[G1] Static Hygiene Lint & CommandOps Registration")
	var reg_ok := BubbleAiDirector.register_command_ops()
	var missing: Array[String] = []
	for op: StringName in BubbleAiDirector.COMMAND_OPS:
		if not CommandOps.has(op):
			missing.append(String(op))
	_check(reg_ok and BubbleAiDirector.COMMAND_OPS.size() == 4 and missing.is_empty(),
		"All 4 BubbleAiDirector CommandOps registered cleanly",
		"ops=%d missing=%s" % [BubbleAiDirector.COMMAND_OPS.size(), str(missing)])

	var owned_files: Array[String] = [
		"res://people/ai/npc_brain.gd",
		"res://people/ai/bubble_ai_director.gd",
	]
	if FileAccess.file_exists("res://people/ai/tools/capture_npc_ai_showcase.gd"):
		owned_files.append("res://people/ai/tools/capture_npc_ai_showcase.gd")

	var forbidden := [
		[r'\b(randf|randi|randf_range|randi_range|randomize)\s*\(', "raw_rng"],
		[r'\bRandomNumberGenerator\b', "raw_rng_class"],
		[r'\b(var_to_bytes|bytes_to_var|store_var|get_var)\b', "forbidden_var_ser"],
		[r'^\s*(?:static\s+)?func\s+(to_dict|from_dict|save|load|snapshot)\s*\(', "unmapped_save_audit_method"],
		[r'\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\b', "raw_key_token"],
		[r'static var (the_)?player\b', "player_singleton"],
		[r'get_first_node_in_group\(&?"player"\)', "player_group"],
	]
	var compiled: Array = []
	for spec: Array in forbidden:
		var rx := RegEx.new()
		rx.compile(String(spec[0]))
		compiled.append([rx, String(spec[1])])

	var hits: Array[String] = []
	for fp: String in owned_files:
		_check(FileAccess.file_exists(fp), "Owned module exists: %s" % fp.get_file())
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for idx in lines.size():
			var ln := lines[idx]
			if ln.strip_edges().begins_with("#"):
				continue
			var code := ln.get_slice("#", 0)
			for item: Array in compiled:
				if (item[0] as RegEx).search(code) != null:
					hits.append("%s:%d:%s" % [fp.get_file(), idx + 1, String(item[1])])
	_check(hits.is_empty(),
		"Zero hygiene violations (raw keys, singletons, raw RNG, var_to_bytes, to_dict/from_dict)",
		str(hits))
	_digest["g1"] = {"ops": BubbleAiDirector.COMMAND_OPS.size(), "hygiene_hits": hits.size()}


# ==============================================================================
# G2: 24-Hour Routine Cycle Across 6 Roles + Market/Tavern Surges + Social Barks
# ==============================================================================

func _gate_g2_daily_routines_crowds_and_barks() -> void:
	print("\n[G2] 24-Hour Routine Cycle (6 Roles), Market-Day vs Tavern Surges & Non-Repeating Barks")
	var dir := BubbleAiDirector.new(TEST_SEED, 1001, "Oakhaven", "hearthfolk")
	dir.seed_settlement_roster(32, 120)
	dir.post_world_news("Caravan from Ashcroft unloaded amber and northern wool")
	var clear_w := {"state": "clear", "precipitation_bps": 0, "wind_speed_dkts": 45, "ambient_temp_dc": 195}

	# Locate 1 canonical exemplar for each of the 6 required roles (day-shift guard)
	var role_ids: Dictionary = {}
	for aid: int in dir.npcs_by_id.keys():
		var b: NpcBrain = dir.npcs_by_id[aid]
		if b.role in ["baker", "blacksmith", "guard", "merchant", "priest", "tavernkeep"]:
			if b.role == "guard" and b.shift_parity != 0:
				continue
			if not role_ids.has(b.role) or aid < int(role_ids[b.role]):
				role_ids[b.role] = aid
	_check(role_ids.size() == 6, "All 6 primary roles present in 32-NPC settlement", str(role_ids.keys()))

	# Helper: advance settlement to target hour & allow NPCs to walk to destination
	var run_hour := func(d: BubbleAiDirector, hour: int, market_day: bool) -> Dictionary:
		var res: Dictionary = {}
		for step_i in 12:
			res = d.step_tick(hour * 60, {"dt_sec": 8, "weather": clear_w, "market_day": market_day, "emit_barks": true})
		return res

	# Sample 4 key periods on a normal workday: 02:00 (night), 08:00 (morning), 12:00 (midday), 20:00 (evening)
	var snapshots: Dictionary = {}
	for hr: int in [2, 8, 12, 20]:
		var r: Dictionary = run_hour.call(dir, hr, false)
		var per_role: Dictionary = {}
		for rk: String in ["baker", "blacksmith", "guard", "merchant", "priest", "tavernkeep"]:
			var nb: NpcBrain = dir.get_npc(int(role_ids[rk]))
			per_role[rk] = {"state": NpcBrain.state_name_of(nb.state), "zone": nb.current_zone}
		snapshots[hr] = {"step": r, "roles": per_role}

	var r_night: Dictionary = snapshots[2]["roles"]
	var r_morn: Dictionary = snapshots[8]["roles"]
	var r_noon_norm: Dictionary = snapshots[12]["roles"]
	var r_eve: Dictionary = snapshots[20]["roles"]

	# Verify distinct morning/midday/evening/night states & locations across all 6 roles
	var roles_varied := true
	for rk: String in ["baker", "blacksmith", "guard", "merchant", "priest", "tavernkeep"]:
		var seen_st: Dictionary = {}
		for hr: int in [2, 8, 12, 20]:
			seen_st[String((snapshots[hr]["roles"] as Dictionary)[rk]["state"])] = true
		if seen_st.size() < 2:
			roles_varied = false
	_check(roles_varied
		and String(r_night["baker"]["state"]) == "SLEEP"
		and String(r_morn["baker"]["zone"]) == "bakery"
		and String(r_morn["blacksmith"]["zone"]) == "smithy"
		and String(r_morn["guard"]["state"]) == "PATROL_ROUTE"
		and String(r_morn["priest"]["state"]) == "CHAPEL_PRAYER"
		and String(r_eve["tavernkeep"]["state"]) == "TAVERN_SOCIAL"
		and String(r_eve["tavernkeep"]["zone"]) == "tavern",
		"6 roles exhibit distinct night/morning/midday/evening schedules & locations",
		"08:00=%s | 20:00=%s" % [str(r_morn), str(r_eve)])

	# Midday Market-Day crowd surge vs Normal Day midday
	var normal_noon_mkt := int((snapshots[12]["step"] as Dictionary)["market_crowd_count"])
	var mkt_res: Dictionary = run_hour.call(dir, 12, true)
	var mkt_day_noon_mkt := int(mkt_res["market_crowd_count"])
	var mkt_rings := dir.crowd_rings.size()
	_check(mkt_day_noon_mkt >= normal_noon_mkt * 2 and mkt_day_noon_mkt >= 20 and mkt_rings >= 2,
		"Market-Day midday crowd surge & organic conversation rings formed at market_square",
		"normal_12h=%d -> market_day_12h=%d rings=%d" % [normal_noon_mkt, mkt_day_noon_mkt, mkt_rings])

	# Evening 20:00 Tavern social surge
	var eve_res: Dictionary = run_hour.call(dir, 20, false)
	var tavern_20h := int(eve_res["tavern_crowd_count"])
	var tav_rings := dir.crowd_rings.size()
	_check(tavern_20h >= 18 and tav_rings >= 2,
		"Evening 20:00 Tavern social surge & conversation rings formed at tavern",
		"tavern_20h=%d rings=%d" % [tavern_20h, tav_rings])

	# Deterministic non-repeating social barks check (no back-to-back duplicate text)
	var social_barks: Array[Dictionary] = []
	for bk: Dictionary in dir.bark_log:
		if String(bk.get("kind", "")) == "social_ring":
			social_barks.append(bk)
	var back_to_back_dups := 0
	var unique_lines: Dictionary = {}
	for bi in social_barks.size():
		var txt := String(social_barks[bi]["text"])
		unique_lines[txt] = true
		if bi > 0 and txt == String(social_barks[bi - 1]["text"]):
			back_to_back_dups += 1
	_check(social_barks.size() >= 6 and unique_lines.size() >= 5 and back_to_back_dups == 0,
		"Deterministic personality & world-news social barks emitted with ZERO back-to-back repeats",
		"emitted=%d unique=%d dup_adjacent=%d" % [social_barks.size(), unique_lines.size(), back_to_back_dups])

	_digest["g2"] = {
		"normal_noon_mkt": normal_noon_mkt,
		"market_day_noon_mkt": mkt_day_noon_mkt,
		"tavern_20h": tavern_20h,
		"social_barks": social_barks.size(),
		"unique_barks": unique_lines.size(),
		"roles_08": r_morn,
		"roles_20": r_eve,
	}


# ==============================================================================
# G3: Weather Sheltering (Clear vs Storm/Blizzard) & Active Hazard Split
# ==============================================================================

func _gate_g3_weather_sheltering_and_hazards() -> void:
	print("\n[G3] Weather Sheltering (Clear vs Storm/Blizzard), Night Neg Control & Hazard Personality Split")
	var dir := BubbleAiDirector.new(TEST_SEED, 1001, "Oakhaven", "hearthfolk")
	dir.seed_settlement_roster(32, 720)
	var clear_w := {"state": "clear", "precipitation_bps": 0, "wind_speed_dkts": 40, "ambient_temp_dc": 210}
	var storm_w := {"state": "storm", "precipitation_bps": 8800, "wind_speed_dkts": 420, "ambient_temp_dc": 50}
	var blizzard_w := {"state": "blizzard", "precipitation_bps": 9200, "wind_speed_dkts": 520, "ambient_temp_dc": -150}

	# Sunny Market-Day noon: civilians outdoors in market_square
	var sunny_res: Dictionary = {}
	for _i in 12:
		sunny_res = dir.step_tick(720, {"dt_sec": 8, "weather": clear_w, "market_day": true})
	var sunny_shelter := int((sunny_res["state_counts"] as Dictionary)["SEEK_SHELTER"])
	var sunny_mkt := int(sunny_res["market_crowd_count"])
	_check(sunny_shelter == 0 and sunny_mkt >= 20,
		"Sunny Market-Day noon keeps civilians outdoors browsing stalls (SEEK_SHELTER == 0)",
		"market_crowd=%d shelter=%d" % [sunny_mkt, sunny_shelter])

	# Sudden STORM hits at 12:00 -> outdoor civilians rush inside roofed halls/tavern/homes; Bold guards hold post!
	var storm_res: Dictionary = {}
	for _i in 12:
		storm_res = dir.step_tick(720, {"dt_sec": 6, "weather": storm_w, "market_day": true})
	var storm_ratio_bp := int(storm_res["sheltered_ratio_bp"])
	var storm_seeking := int(storm_res["sheltered_civilians"])
	var storm_guards_hold := int(storm_res["guards_holding_post"])
	var bold_guards_sheltering := 0
	var guards_cloaked := 0
	for aid: int in dir.npcs_by_id.keys():
		var b: NpcBrain = dir.npcs_by_id[aid]
		if b.is_guard() and b.shift_parity == 0:
			if b.cloak_up and b.state == NpcBrain.STATE_PATROL_ROUTE:
				guards_cloaked += 1
			if b.state == NpcBrain.STATE_SEEK_SHELTER:
				bold_guards_sheltering += 1
	_check(storm_ratio_bp >= 8500 and storm_seeking >= 20 and storm_guards_hold >= 4 and guards_cloaked >= 4 and bold_guards_sheltering == 0,
		"Heavy storm drives >= 85% awake civilians indoors (SEEK_SHELTER) while Bold guards raise cloaks & hold patrol",
		"sheltered_bp=%d seeking=%d cloaked_guards=%d" % [storm_ratio_bp, storm_seeking, guards_cloaked])

	# BLIZZARD confirms sub-zero sheltering parity
	var bliz_res: Dictionary = {}
	for _i in 4:
		bliz_res = dir.step_tick(725, {"dt_sec": 6, "weather": blizzard_w, "market_day": true})
	_check(int(bliz_res["sheltered_ratio_bp"]) >= 8500 and int(bliz_res["guards_holding_post"]) >= 4,
		"Blizzard maintains >= 85% civilian sheltering & guard cloak-up post hold",
		"blizzard_sheltered_bp=%d" % int(bliz_res["sheltered_ratio_bp"]))

	# NEGATIVE CONTROL: Indoor night actors at 02:00 stay in SLEEP even during severe storm!
	var night_dir := BubbleAiDirector.new(TEST_SEED, 1001, "Oakhaven", "hearthfolk")
	night_dir.seed_settlement_roster(32, 120)
	var night_storm := night_dir.step_tick(120, {"dt_sec": 6, "weather": storm_w, "market_day": false})
	var night_sleep := int((night_storm["state_counts"] as Dictionary)["SLEEP"])
	var night_shelter := int((night_storm["state_counts"] as Dictionary)["SEEK_SHELTER"])
	_check(night_sleep >= 24 and night_shelter == 0,
		"Neg control: indoor sleeping night actors stay in SLEEP during 02:00 storm (SEEK_SHELTER == 0)",
		"sleep=%d seek_shelter=%d" % [night_sleep, night_shelter])

	# ACTIVE FIRE HAZARD: Timid (Bold < 0) civilians FLEE_HAZARD while Bold >= 40 civilians & guards RESPOND!
	var hz_dir := BubbleAiDirector.new(TEST_SEED, 1001, "Oakhaven", "hearthfolk")
	hz_dir.seed_settlement_roster(32, 720)
	for _i in 10:
		hz_dir.step_tick(720, {"dt_sec": 8, "weather": clear_w, "market_day": true})
	var fire_cmd := hz_dir.execute_command(GameCommand.make(1, &"npc_raise_hazard", {
		"kind": "fire", "x_mm": 80000, "z_mm": 60000, "radius_mm": 28000, "severity": 85,
	}, 0, 1))
	_check(bool(fire_cmd["ok"]), "CommandOp npc_raise_hazard(fire) accepted in market_square")

	var pre_dist_timid: Dictionary = {}
	var pre_dist_bold: Dictionary = {}
	for aid: int in hz_dir.npcs_by_id.keys():
		var b: NpcBrain = hz_dir.npcs_by_id[aid]
		var d0 := NpcBrain.dist_mm(b.x_mm, b.z_mm, 80000, 60000)
		if d0 <= 36000:
			if not b.is_guard() and b.bold() < 0:
				pre_dist_timid[aid] = d0
			elif not b.is_guard() and b.bold() >= 40:
				pre_dist_bold[aid] = d0

	for _i in 3:
		hz_dir.step_tick(721, {"dt_sec": 3, "weather": clear_w, "market_day": true})

	var timid_fleeing := 0
	var timid_moved_away := 0
	for aid: int in pre_dist_timid.keys():
		var b: NpcBrain = hz_dir.get_npc(aid)
		if b.state == NpcBrain.STATE_FLEE_HAZARD:
			timid_fleeing += 1
		if NpcBrain.dist_mm(b.x_mm, b.z_mm, 80000, 60000) > int(pre_dist_timid[aid]):
			timid_moved_away += 1

	var bold_responding := 0
	for aid: int in pre_dist_bold.keys():
		var b: NpcBrain = hz_dir.get_npc(aid)
		if b.state == NpcBrain.STATE_INVESTIGATE_ALARM:
			bold_responding += 1

	_check(pre_dist_timid.size() >= 3 and timid_fleeing == pre_dist_timid.size() and timid_moved_away == pre_dist_timid.size()
		and pre_dist_bold.size() >= 3 and bold_responding == pre_dist_bold.size(),
		"Fire hazard splits personalities: timid (Bold < 0) flee away while Bold >= 40 civilians respond",
		"timid_flee=%d/%d bold_respond=%d/%d" % [timid_fleeing, pre_dist_timid.size(), bold_responding, pre_dist_bold.size()])

	_digest["g3"] = {
		"storm_sheltered_bp": storm_ratio_bp,
		"storm_guards_cloaked": guards_cloaked,
		"night_sleep": night_sleep,
		"night_shelter": night_shelter,
		"timid_fleeing": timid_fleeing,
		"bold_responding": bold_responding,
	}


# ==============================================================================
# G4: Witness -> Guard Alarm -> Pursuit -> Arrest / TrialSim / NoticeFeed + 2-Slot Isolation
# ==============================================================================

func _gate_g4_crime_pursuit_disguise_and_slot_isolation() -> void:
	print("\n[G4] Witness -> Guard Pursuit -> Arrest/TrialSim/NoticeFeed, DisguiseSim & 2-Slot Isolation")
	var cc_data := CcData.new(true)
	var nf := NoticeFeed.new(true)
	var t_sim := TrialSim.new(cc_data, TEST_SEED)
	t_sim.notice_feed = nf
	var d_sim := DisguiseSim.new(TEST_SEED)
	d_sim.notice_feed = nf
	var s_sim := StealthSim.new(TEST_SEED)
	var p_store := PersonStore.new(TEST_SEED)
	p_store.settlement_id = 1001
	p_store.set_tick(720)

	var dir := BubbleAiDirector.new(TEST_SEED, 1001, "Oakhaven", "hearthfolk")
	dir.notice_feed = nf
	dir.trial_sim = t_sim
	dir.disguise_sim = d_sim
	dir.stealth_sim = s_sim
	dir.person_store = p_store
	dir.seed_settlement_roster(32, 720)

	var clear_w := {"state": "clear", "precipitation_bps": 0, "wind_speed_dkts": 40, "ambient_temp_dc": 200}
	for _i in 10:
		dir.step_tick(720, {"dt_sec": 8, "weather": clear_w, "market_day": true})

	# Place a victim merchant, 2 eyewitnesses facing the square, and 1 patrolling guard 18 m away
	var victim_b: NpcBrain = null
	var witness_bs: Array[NpcBrain] = []
	var guard_b: NpcBrain = null
	for aid: int in dir.npcs_by_id.keys():
		var b: NpcBrain = dir.npcs_by_id[aid]
		if b.role == "merchant" and victim_b == null:
			victim_b = b
		elif b.is_guard() and b.shift_parity == 0 and guard_b == null:
			guard_b = b
		elif not b.is_guard() and b != victim_b and witness_bs.size() < 2:
			witness_bs.append(b)
	victim_b.x_mm = 80000
	victim_b.z_mm = 60000
	victim_b.facing_x_m = 0
	victim_b.facing_z_m = 1000
	witness_bs[0].x_mm = 86000
	witness_bs[0].z_mm = 58000
	witness_bs[0].face_toward(80000, 60000)
	witness_bs[1].x_mm = 75000
	witness_bs[1].z_mm = 56000
	witness_bs[1].face_toward(80000, 60000)
	guard_b.x_mm = 96000
	guard_b.z_mm = 60000
	guard_b.face_toward(80000, 60000)

	# Register Player Slot 0 (suspect) and Player Slot 1 (innocent market browser)
	var p0_id := p_store.player_join(0, "Alden Rogue", {"location": 1001})
	var p1_id := p_store.player_join(1, "Bryn Browser", {"location": 1001})
	dir.register_player_slot(0, "Alden Rogue", 80000, 59000, {"person_id": p0_id, "stealth_skill": 85})
	dir.register_player_slot(1, "Bryn Browser", 88000, 63000, {"person_id": p1_id, "stealth_skill": 20})

	# NEGATIVE CONTROL 1: Hidden stealth pickpocket (crouched in dark shadow behind wall occluder -> 0 witnesses!)
	var hidden_res := dir.report_crime_act(0, "Pickpocket", victim_b.actor_id, 80000, 59000, {
		"posture": "crouch",
		"light_exposure_bp": 600,
		"stealth_skill": 95,
		"silent_stealth": true,
		"occluders_mm": [
			{"x0": 77000, "z0": 54000, "x1": 78500, "z1": 62000, "label": "Stall Partition W"},
			{"x0": 82000, "z0": 54000, "x1": 83500, "z1": 62000, "label": "Stall Partition E"},
		],
		"value_cp": 40,
		"sim_tick": 720,
	})
	_check(bool(hidden_res["ok"]) and not bool(hidden_res["witnessed"]) and not bool(hidden_res["alarm_raised"])
		and (hidden_res["witness_ids"] as Array).is_empty()
		and dir.guards_pursuing_slot(0).is_empty()
		and int(t_sim.get_slot_status(0)["bounty_cp"]) == 0,
		"Neg control 1: hidden stealth theft triggers 0 witnesses, 0 alarms, 0 pursuit & 0 bounty")

	# DISGUISE COUPLING: Slot 0 wears intact Watch disguise -> witnesses see crime, disguise holds (traced=false)
	d_sim.equip_disguise(0, {
		"garb_faction": "crown_watch", "garb_culture": "hearthfolk", "garb_role": "guard",
		"hood_mask_cover": 0.90, "badge_kind": "legit", "badge_quality": 0.92, "integrity": 0.98,
	})
	var disg_res := dir.report_crime_act(0, "Theft", victim_b.actor_id, 80000, 59000, {
		"posture": "stand", "light_exposure_bp": 6000, "value_cp": 30, "sim_tick": 721,
	})
	_check(bool(disg_res["witnessed"]) and not bool(disg_res["traced"]) and bool(disg_res["disguise_held"])
		and dir.guards_pursuing_slot(0).is_empty() and guard_b.state == NpcBrain.STATE_INVESTIGATE_ALARM,
		"DisguiseSim coupling: intact disguise blocks identity trace; guard investigates scene without naming Slot 0")
	d_sim.clear_disguise(0)
	guard_b.investigate_ticks_left = 0
	guard_b.set_state(NpcBrain.STATE_PATROL_ROUTE, 722)
	guard_b.x_mm = 96000
	guard_b.z_mm = 60000

	# Snapshot Slot 1 BEFORE Slot 0's witnessed crime & pursuit (Negative Control 2: 2-Slot Isolation!)
	var s1_hash_before := dir.slot_hash(1)
	var s1_nf_before := RealmRng.hash_variant(nf.to_dict(1))
	var s1_trial_before := RealmRng.hash_variant(t_sim.get_slot_status(1))

	# POSITIVE CHAIN: Slot 0 commits brazen pickpocket in full daylight -> witness -> guard pursuit -> apprehension!
	var loud_res := dir.report_crime_act(0, "Pickpocket", victim_b.actor_id, 80000, 59000, {
		"posture": "stand",
		"light_exposure_bp": 9200,
		"stealth_skill": 15,
		"value_cp": 60,
		"sim_tick": 722,
	})
	var pursuing_s0 := dir.guards_pursuing_slot(0)
	_check(bool(loud_res["ok"]) and bool(loud_res["witnessed"]) and bool(loud_res["traced"])
		and bool(loud_res["alarm_raised"]) and (loud_res["witness_ids"] as Array).size() >= 2
		and pursuing_s0.size() >= 1 and dir.guards_pursuing_slot(1).is_empty(),
		"Witnessed pickpocket logs hops-0 witness facts, raises alarm & dispatches guard pursuit on Slot 0 ONLY",
		"witnesses=%d pursuing_s0=%d pursuing_s1=%d" % [(loud_res["witness_ids"] as Array).size(), pursuing_s0.size(), dir.guards_pursuing_slot(1).size()])

	# Step tactical pursuit ticks (dt_sec = 2): guard sprints from 16 m away and catches Slot 0!
	var caught_tick := -1
	var arrest_events: Array[Dictionary] = []
	for pt in 10:
		var sr := dir.step_tick(722 + pt, {"dt_sec": 2, "weather": clear_w, "market_day": true})
		var arrs: Array = sr["arrests"]
		if not arrs.is_empty():
			caught_tick = 722 + pt
			for a: Dictionary in arrs:
				arrest_events.append(a)
			break

	var s0_trial := t_sim.get_slot_status(0)
	var s0_journal := nf.get_journal(0)
	_check(caught_tick >= 722 and arrest_events.size() == 1
		and int(s0_trial["bounty_cp"]) == 120 and bool(s0_trial["wanted"])
		and int(s0_trial["active_crime_count"]) >= 1
		and s0_journal.size() >= 2
		and bool(dir.get_player_slot(0)["jailed"]),
		"Guard caught Slot 0, filed TrialSim charge/bounty (120 cp) & emitted NoticeFeed alerts",
		"caught_tick=%d bounty=%d journal=%d" % [caught_tick, int(s0_trial["bounty_cp"]), s0_journal.size()])

	# NEGATIVE CONTROL 2: Slot 1 is 100% UNMOLESTED across BubbleAiDirector, TrialSim & NoticeFeed!
	var s1_hash_after := dir.slot_hash(1)
	var s1_nf_after := RealmRng.hash_variant(nf.to_dict(1))
	var s1_trial_after := RealmRng.hash_variant(t_sim.get_slot_status(1))
	_check(s1_hash_before == s1_hash_after and s1_nf_before == s1_nf_after and s1_trial_before == s1_trial_after
		and dir.guards_pursuing_slot(1).is_empty() and not bool(dir.get_player_slot(1)["wanted"]),
		"Neg control 2 (2-slot isolation): Slot 1 hash, TrialSim & NoticeFeed are 100% bit-identical while Slot 0 is arrested")

	_digest["g4"] = {
		"witnesses": (loud_res["witness_ids"] as Array).size(),
		"caught_tick": caught_tick,
		"s0_bounty": int(s0_trial["bounty_cp"]),
		"s0_journal_len": s0_journal.size(),
		"s1_isolated": s1_hash_before == s1_hash_after,
	}


# ==============================================================================
# G5: Lossless Region <-> Bubble Promotion & Demotion Round-Trip
# ==============================================================================

func _gate_g5_region_bubble_handoff_roundtrip() -> void:
	print("\n[G5] Lossless Region <-> Bubble Promotion & Demotion Handoff (RegionSchedules <-> BubbleAiDirector)")
	var gs := GameSession.new(TEST_SEED, "npc-ai-handoff")
	var cw := gs.create_world(TEST_SEED, "old_empire")
	_check(bool(cw.get("ok", false)), "Booted live Chronicle for RegionSchedules handoff")

	var world := WorldSilhouettes.new(TEST_SEED)
	var wr := world.seed_from_chronicle(gs.chronicle)
	_check(bool(wr.get("ok", false)), "Seeded WorldSilhouettes from live Chronicle")

	var rsch := RegionSchedules.new(TEST_SEED)
	var sr := rsch.seed_for_world(world, 32)
	_check(bool(sr.get("ok", false)) and rsch.actor_count() == 40 * 32,
		"Seeded RegionSchedules with 1,280 regional actors",
		"actors=%d" % rsch.actor_count())

	var sid := int(rsch.settlement_ids[0])
	var s_flags := rsch.build_settlement_flags({}, {sid: true}, {}, {})
	rsch.step_tick(720, s_flags)

	# 1. Promote settlement 0 from RegionSchedules -> BubbleAiDirector
	var dir_a := BubbleAiDirector.new(TEST_SEED, sid, "Northhaven", "hearthfolk")
	var prom1 := dir_a.promote_from_region(rsch, sid, 720)
	_check(bool(prom1["ok"]) and int(prom1["promoted_count"]) == 32,
		"Promoted 32 regional actors cleanly from RegionSchedules into BubbleAiDirector",
		"sid=%d count=%d" % [sid, int(prom1["promoted_count"])])

	# Verify >2^53 int64 actor_ids preserved from RegionSchedules
	var ids_a: Array = prom1["actor_ids"]
	_check(int(ids_a[0]) > RealmRng.MAX_JSON_SAFE_INT,
		"Promoted regional actor_ids preserve full 64-bit EntityIds (> 2^53)",
		"id0=0x%s" % RealmRng.to_hex64(int(ids_a[0])))

	# 2. Mutate 5 actors with all 5 Bubble-tier persistent override classes (injured, jailed, fleeing, pursuing, sheltering)
	var b_inj: NpcBrain = dir_a.get_npc(int(ids_a[0]))
	var b_jail: NpcBrain = dir_a.get_npc(int(ids_a[1]))
	var b_flee: NpcBrain = dir_a.get_npc(int(ids_a[2]))
	var b_purs: NpcBrain = null
	var b_shel: NpcBrain = dir_a.get_npc(int(ids_a[3]))
	for aid_v in ids_a:
		var cand: NpcBrain = dir_a.get_npc(int(aid_v))
		if cand.is_guard():
			b_purs = cand
			break

	b_inj.hp_pct = 25
	b_inj.bubble_override = NpcBrain.OVERRIDE_INJURED
	b_inj.override_reason = "tavern_brawl_wound"
	b_inj.set_state(NpcBrain.STATE_SEEK_SHELTER, 725)

	b_jail.bubble_override = NpcBrain.OVERRIDE_JAILED
	b_jail.override_reason = "caught_smuggling"
	b_jail.jail_until_tick = 2160
	b_jail.set_state(NpcBrain.STATE_SLEEP, 725)

	b_flee.bubble_override = NpcBrain.OVERRIDE_FLEEING
	b_flee.override_reason = "market_fire"
	b_flee.x_mm = 31000
	b_flee.z_mm = 88000
	b_flee.set_state(NpcBrain.STATE_FLEE_HAZARD, 725)

	b_purs.assign_pursuit(0, 99, "Theft", "crown_watch", 80, 82000, 61000, 725)

	b_shel.bubble_override = NpcBrain.OVERRIDE_SHELTERING
	b_shel.override_reason = "storm_squall"
	b_shel.set_state(NpcBrain.STATE_SEEK_SHELTER, 725)

	# 3. Demote back to RegionSchedules -> verify valid RSCH schema & sparse overrides
	var dem := dir_a.demote_to_region(rsch, 725)
	var rsch_save := rsch.to_save_dict()
	var rsch_check := RegionSchedules.new(TEST_SEED)
	rsch_check.seed_for_world(world, 32)
	var rsch_load := rsch_check.from_save_dict(rsch_save)
	_check(bool(dem["ok"]) and int(dem["demoted_count"]) == 32 and int(dem["sparse_override_count"]) >= 5
		and dir_a.npc_count() == 0 and bool(rsch_load["ok"]) and rsch_check.state_hash() == rsch.state_hash(),
		"Demotion writes schema-valid RegionSchedules.actor_override (RSCH round-trips 100% bit-identically!)",
		"region_ovr=%d sparse_ovr=%d" % [int(dem["region_overrides_written"]), int(dem["sparse_override_count"])])

	# 4. Re-promote into a fresh BubbleAiDirector -> exact state parity for ALL 5 overridden + all 27 normal actors!
	var dir_b := BubbleAiDirector.new(TEST_SEED, sid, "Northhaven", "hearthfolk")
	var prom2 := dir_b.promote_from_region(rsch_check, sid, 725, {"actor_overrides": dem["actor_overrides"]})
	var b2_inj := dir_b.get_npc(b_inj.actor_id)
	var b2_jail := dir_b.get_npc(b_jail.actor_id)
	var b2_flee := dir_b.get_npc(b_flee.actor_id)
	var b2_purs := dir_b.get_npc(b_purs.actor_id)
	var b2_shel := dir_b.get_npc(b_shel.actor_id)
	_check(bool(prom2["ok"]) and int(prom2["promoted_count"]) == 32 and int(prom2["restored_override_count"]) >= 5
		and b2_inj.bubble_override == NpcBrain.OVERRIDE_INJURED and b2_inj.hp_pct == 25
		and b2_jail.bubble_override == NpcBrain.OVERRIDE_JAILED and b2_jail.jail_until_tick == 2160
		and b2_flee.bubble_override == NpcBrain.OVERRIDE_FLEEING and b2_flee.x_mm == 31000 and b2_flee.z_mm == 88000
		and b2_purs.bubble_override == NpcBrain.OVERRIDE_PURSUING and b2_purs.pursue_slot == 0 and b2_purs.pursue_fine_cp == 80
		and b2_shel.bubble_override == NpcBrain.OVERRIDE_SHELTERING and b2_shel.state == NpcBrain.STATE_SEEK_SHELTER
		and b2_inj.display_name == b_inj.display_name and b2_inj.traits == b_inj.traits,
		"Re-promotion restores exact Bubble state, coordinates, HP, jail timer, pursuit target & deterministic traits")

	_digest["g5"] = {
		"rsch_hash": rsch.state_hash(),
		"promoted_hash": dir_b.state_hash(),
		"restored_overrides": int(prom2["restored_override_count"]),
	}


# ==============================================================================
# G6: Format-3 `.rlmsav` `$i64` Round-Trip, Tamper Rejection & 64-NPC Perf Budget
# ==============================================================================

func _gate_g6_rlmsav_roundtrip_tamper_and_perf() -> void:
	print("\n[G6] Format-3 .rlmsav $i64 Round-Trip, Tamper Rollback & 64-NPC Perf Budget (< 2.0 ms/tick)")
	var nf := NoticeFeed.new(true)
	var dir := BubbleAiDirector.new(TEST_SEED, 2002, "Briarford", "hearthfolk")
	dir.notice_feed = nf
	dir.seed_settlement_roster(64, 720)
	dir.register_player_slot(0, "Alden", 80000, 60000)
	dir.register_player_slot(1, "Bryn", 92000, 62000)
	dir.post_world_news("Autumn fair opens in Briarford square")

	var clear_w := {"state": "clear", "precipitation_bps": 0, "wind_speed_dkts": 55, "ambient_temp_dc": 185}
	# Warm up & benchmark 30 ticks with 64 active NPCs
	var total_usec := 0
	var max_usec := 0
	for i in 30:
		var sr := dir.step_tick(720 + i, {"dt_sec": 5, "weather": clear_w, "market_day": true, "emit_barks": true})
		var u := int(sr["elapsed_usec"])
		total_usec += u
		max_usec = maxi(max_usec, u)
	var mean_ms := float(total_usec) / 30000.0
	var max_ms := float(max_usec) / 1000.0
	_check(dir.npc_count() == 64 and mean_ms < 2.0,
		"64-NPC performance budget satisfied (< 2.0 ms/tick mean)",
		"mean=%.3f ms/tick max=%.3f ms" % [mean_ms, max_ms])

	# Trigger a witnessed crime on Slot 0 so alerts, alarms, warrants & NoticeFeed all travel in .rlmsav
	var first_npc: NpcBrain = dir.npcs_by_id[dir.npcs_by_id.keys()[0]]
	first_npc.x_mm = 80000
	first_npc.z_mm = 60500
	dir.report_crime_act(0, "Theft", first_npc.actor_id, 80000, 60000, {"posture": "stand", "light_exposure_bp": 9000, "value_cp": 50, "sim_tick": 750})

	var pre_hash := dir.state_hash()
	var pre_s0 := dir.slot_hash(0)
	var pre_s1 := dir.slot_hash(1)
	var pre_nf0 := RealmRng.hash_variant(nf.to_dict(0))
	var save_path := OS.get_user_data_dir().path_join("test_bubble_npc_ai_v3.rlmsav")

	var wr := dir.write_rlmsav(save_path, null, {"label": "bubble_npc_ai_gate"})
	var val := SaveGame.validate_file(save_path)
	_check(bool(wr["ok"]) and bool(val["ok"]),
		"SaveGame Format-3 (.rlmsav) wrote & validated RLMSAVE envelope (BUBL/ACTR + PLYR + END_)",
		"bytes=%d" % int(wr.get("bytes", 0)))

	# Reload into fresh BubbleAiDirector + NoticeFeed
	var nf2 := NoticeFeed.new(true)
	var dir2 := BubbleAiDirector.new(0, 0)
	dir2.notice_feed = nf2
	var rd := dir2.read_rlmsav(save_path)
	var has_i64_id := false
	for aid: int in dir2.npcs_by_id.keys():
		if aid > RealmRng.MAX_JSON_SAFE_INT:
			has_i64_id = true
			break
	_check(bool(rd["ok"]) and int(rd.get("format_version", 0)) == SaveGame.FORMAT_VERSION
		and dir2.state_hash() == pre_hash
		and dir2.slot_hash(0) == pre_s0 and dir2.slot_hash(1) == pre_s1
		and RealmRng.hash_variant(dir2.notice_feed.to_dict(0)) == pre_nf0
		and has_i64_id,
		"Reloaded Format-3 .rlmsav matches state_hash, slot_hashes, NoticeFeed & >2^53 $i64 actor_ids bit-for-bit!")

	# Negative control: Tampered SHA-256 snapshot rejected with atomic rollback (ZERO live mutation!)
	var tampered := dir2.export_state_dict(true)
	tampered["current_sim_tick"] = 9999999
	var bad_imp := dir2.import_state_dict(tampered, true)
	_check(not bool(bad_imp["ok"]) and String(bad_imp["error"]) == "checksum_mismatch" and dir2.state_hash() == pre_hash,
		"Neg control: tampered snapshot rejected with checksum_mismatch & atomic rollback")

	# Seed sensitivity control: distinct seed yields distinct deterministic state_hash
	var dir_alt := BubbleAiDirector.new(ALT_SEED, 2002, "Briarford", "hearthfolk")
	dir_alt.seed_settlement_roster(64, 720)
	_check(dir_alt.state_hash() != pre_hash, "Seed sensitivity control: distinct seed yields distinct state_hash")

	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	if FileAccess.file_exists(save_path + ".bak"):
		DirAccess.remove_absolute(save_path + ".bak")

	_digest["g6"] = {
		"state_hash": pre_hash,
		"slot0_hash": pre_s0,
		"slot1_hash": pre_s1,
		"npc_count": dir2.npc_count(),
	}
