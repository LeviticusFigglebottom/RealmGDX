extends SceneTree
## Wave 12A Headless Config-Reach Proof Suite: Per-Domain RNG Salts (`rng.salt.{cnt,mag,crf,plr}`).
##
## Proves all 4 runtime domain RNG salt knobs obey SIM_CONTRACT §4.1 / §13.2.2 on live `ValleySession`s:
##   1. Default `0` salts are strictly bit-identical to omitted overrides (`RealmRng.salt_seed(s, 0) == s`).
##   2. `rng.salt.cnt` deterministically rerolls `CNT` streams (`LootRoller` / `ItemLedger.add_loot_hoard`)
##      while leaving `mag`, `crf`, and `plr` outcomes 100% bit-identical.
##   3. `rng.salt.mag` deterministically rerolls `MAG` streams (`ValleyM9SpellBridge.evaluate_wild_surge`
##      & `M9SpellComposer` backlash) while leaving `cnt`, `crf`, and `plr` outcomes 100% bit-identical.
##   4. `rng.salt.crf` deterministically rerolls `CRF` streams (`ItemLedger.forge_item` `STREAM_CRF_VARIANCE`)
##      while leaving `cnt`, `mag`, and `plr` outcomes 100% bit-identical.
##   5. `rng.salt.plr` deterministically rerolls `PLR` streams (`ValleySession.perform_gather_action`,
##      `FarmingFishingSim`, `FullNeedsDiseaseSim`, `FamilyHeirPetsSim`) while leaving `cnt`, `mag`,
##      and `crf` outcomes 100% bit-identical.
##   6. Determinism across repeat runs, u32 boundary / invalid input sanitization, and 0 orphan nodes.
##
## Run headless (never --quit):
##   Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://tests/config_live/test_config_live_wave12_rng_salts.gd

const U := preload("res://people/tests/t_util.gd")

const WAVE12_SALT_KEYS: Array[String] = [
	"rng.salt.cnt",
	"rng.salt.mag",
	"rng.salt.crf",
	"rng.salt.plr",
]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _make_session(overrides: Dictionary) -> ValleySession:
	var vs := ValleySession.new()
	var opts := {
		"seed": 4242,
		"jump_in_year": 1,
		"history_years": 1,
		"preset": "old_empire",
		"player_slots": [0],
		"config_overrides": overrides.duplicate(true),
	}
	var boot := vs.boot(opts)
	if not bool(boot.get("ok", false)):
		push_error("ValleySession boot failed: %s" % str(boot))
	return vs


func _sample_all_four_domains(vs: ValleySession) -> Dictionary:
	# 1. CNT domain: LootRoller hoards via ItemLedger (`STREAM_CNT_LOOT`)
	var cnt_rows: Array = []
	var ledger: ItemLedger = vs.m9_world.item_ledger
	var cnt_all_ok := true
	for i in 8:
		var hid := "dragon_hoard" if (i % 2 == 0) else "goblin_hoard"
		var r := ledger.submit_command(0, &"add_loot_hoard", {
			"hoard_id": hid,
			"lair_id": 500 + i,
			"biome": "fen",
		})
		if not bool(r.get("ok", false)):
			cnt_all_ok = false
		cnt_rows.append({
			"ok": bool(r.get("ok", false)),
			"coin": int(r.get("coin_cp", 0)),
			"items_n": (r.get("item_ids", []) as Array).size(),
			"comms_n": int(r.get("commodities_count", 0)),
		})
	var cnt_comms_snap: Dictionary = (ledger.slot_state(0).get("commodities", {}) as Dictionary).duplicate(true)

	# 2. MAG domain: Wild surges (`STREAM_MAG_SURGE`) & overcast backlash (`STREAM_MAG_BACKLASH`)
	var mag_rows: Array = []
	var bridge: ValleyM9SpellBridge = vs.m9_spell_bridge
	var recipe := {"ok": true, "substance": "heat", "form": "bolt", "profane": true}
	for i in 12:
		var sr := bridge.evaluate_wild_surge(0, recipe, true, 100 + i, i)
		mag_rows.append({
			"surged": bool(sr.get("surged", false)),
			"kind": String(sr.get("surge_kind", "")),
			"roll": float(sr.get("roll", 0.0)),
		})
	var comp: M9SpellComposer = vs.m9_world.spell_composer
	var mag_bl_seed := RealmRng.salt_seed(comp.world_seed, comp.rng_salt_mag)
	var mag_bl_rolls: Array = []
	for i in 6:
		mag_bl_rolls.append(snappedf(RealmRng.draw_f01(mag_bl_seed, 0, RealmRng.STREAM_MAG_BACKLASH, 50 + i, i + 1), 0.0001))

	# 3. CRF domain: Forge variance (`STREAM_CRF_VARIANCE`) via ItemLedger
	var crf_rows: Array = []
	var crf_all_ok := true
	for i in 12:
		var fr := ledger.submit_command(0, &"forge_item", {
			"base": "wpn.blade.arming",
			"inputs": [{"material": "ferrous.bloom", "share": 1.0}],
			"process": {
				"hs": "hs.charcoal",
				"bellows": true,
				"quench": "q.oil",
				"temper": "t.straw",
				"folds": 2,
				"skill": 50,
				"tool_q": 0.5,
				"station": "st.forge",
			},
			"variance_knob": 2.0,
		})
		if not bool(fr.get("ok", false)):
			crf_all_ok = false
		var prof: Dictionary = fr.get("profile", {}) as Dictionary
		var stats: Dictionary = prof.get("stats", {}) as Dictionary
		crf_rows.append({
			"ok": bool(fr.get("ok", false)),
			"q": int(stats.get("quality", -1)),
			"band": String(prof.get("quality_band", "")),
		})

	# 4. PLR domain: Wilderness gather (`STREAM_PLR_GATHER`), fishing (`STREAM_PLR_GATHER`),
	#    disease (`STREAM_PLR_DISEASE`), and bone dice (`STREAM_PLR_GAMBLE`)
	var plr_gather: Array = []
	for i in 8:
		var kinds := ["forage", "mine", "hunt"]
		var gr := vs.perform_gather_action(0, kinds[i % 3], {"biome": "temperate_meadow", "tool_tier": 2})
		plr_gather.append({"item": String(gr.get("item_id", "")), "qty": int(gr.get("qty", 0))})
	var plr_fish: Array = []
	for i in 6:
		var fish_r := vs.livelihoods.farming_fishing.cast_fishing(0, "temperate_meadow", "river", "rod", "summer", 10 + i, {})
		plr_fish.append({"caught": bool(fish_r.get("caught", false)), "n": (fish_r.get("items", []) as Array).size()})
	var plr_dice: Array = []
	for i in 8:
		var dr := vs.livelihoods.family.play_bone_dice(0, 5, "high", 1000 + i, 77)
		plr_dice.append({
			"p": int(dr.get("player_total", 0)),
			"o": int(dr.get("opponent_total", 0)),
			"out": String(dr.get("outcome", "")),
		})
	var plr_dis: Array = []
	for i in 8:
		# Reset immunity/infection between probes by using fresh ticks on a probe slot
		var dsim := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, vs.world_seed)
		dsim.apply_knobs({"rng.salt.plr": vs.livelihoods.needs_disease.rng_salt_plr})
		dsim.register_slot(0)
		var ex := dsim.expose_slot(0, "chill_fever", 0.50, 200 + i, 1)
		plr_dis.append(bool(ex.get("contracted", false)))

	return {
		"cnt_all_ok": cnt_all_ok,
		"crf_all_ok": crf_all_ok,
		"cnt_hash": RealmRng.hash_variant({"rows": cnt_rows, "comms": cnt_comms_snap}),
		"mag_hash": RealmRng.hash_variant({"surges": mag_rows, "bl": mag_bl_rolls}),
		"crf_hash": RealmRng.hash_variant(crf_rows),
		"plr_hash": RealmRng.hash_variant({"g": plr_gather, "f": plr_fish, "d": plr_dice, "dis": plr_dis}),
		"cnt_rows": cnt_rows,
		"crf_rows": crf_rows,
	}


func _run() -> void:
	var u = U.new("config_live_wave12_rng_salts")
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# 1. Pure RealmRng.salt_seed & sanitize_salt invariants
	u.check(RealmRng.salt_seed(4242, 0) == 4242, "salt_seed(seed, 0) is exact identity")
	u.check(RealmRng.salt_seed(4242, 1) != 4242, "salt_seed(seed, 1) diverges from base seed")
	u.check(RealmRng.salt_seed(4242, 99991) == RealmRng.salt_seed(4242, 99991), "salt_seed deterministic")
	u.check(RealmRng.salt_seed(4242, 99991) != RealmRng.salt_seed(4242, 99992), "distinct salts produce distinct seeds")
	u.check(RealmRng.sanitize_salt(0) == 0, "sanitize_salt(0) == 0")
	u.check(RealmRng.sanitize_salt(-5) == 0, "sanitize_salt(-5) == 0")
	u.check(RealmRng.sanitize_salt(NAN) == 0, "sanitize_salt(NAN) == 0")
	u.check(RealmRng.sanitize_salt(4294967295) == 4294967295, "sanitize_salt(u32_max) == u32_max")
	u.check(RealmRng.sanitize_salt(true) == 0, "sanitize_salt(bool) == 0")

	# 2. Schema verification: all 4 keys live & offered
	var cfg := M6SchemaConfig.new()
	var lr := cfg.load_all()
	u.check(bool(lr.get("ok", false)), "schema loads cleanly", lr.get("error", ""))
	for k: String in WAVE12_SALT_KEYS:
		# The magic salt is drawn only for spells of one's own making, which no key casts: off the page with its reason
		# (data/ui/out_of_play.json, docs/cloud/t/KNOBS.md); its reader and the checks below stay.
		u.check(cfg.is_offered(k) != OutOfPlay.knob_hidden(k) and (k == "rng.salt.mag") == OutOfPlay.knob_hidden(k), "New Journey offers %s, or says why not" % k)

	# 3. Baseline vs explicit zero salts (strict 100% bit-identical defaults)
	var vs_base := _make_session({})
	var snap_base := _sample_all_four_domains(vs_base)
	vs_base.release()
	vs_base = null
	u.check(bool(snap_base["cnt_all_ok"]) and bool(snap_base["crf_all_ok"]),
		"baseline CNT loot hoards and CRF forge commands all succeed")

	var vs_zero := _make_session({
		"rng.salt.cnt": 0,
		"rng.salt.mag": 0,
		"rng.salt.crf": 0,
		"rng.salt.plr": 0,
	})
	var snap_zero := _sample_all_four_domains(vs_zero)
	vs_zero.release()
	vs_zero = null

	u.check(snap_base["cnt_hash"] == snap_zero["cnt_hash"], "default 0 matches omitted for rng.salt.cnt")
	u.check(snap_base["mag_hash"] == snap_zero["mag_hash"], "default 0 matches omitted for rng.salt.mag")
	u.check(snap_base["crf_hash"] == snap_zero["crf_hash"], "default 0 matches omitted for rng.salt.crf")
	u.check(snap_base["plr_hash"] == snap_zero["plr_hash"], "default 0 matches omitted for rng.salt.plr")

	# 4. Isolated reroll proof for rng.salt.cnt
	var vs_cnt := _make_session({"rng.salt.cnt": 104729})
	var snap_cnt := _sample_all_four_domains(vs_cnt)
	vs_cnt.release()
	vs_cnt = null
	u.check(snap_cnt["cnt_hash"] != snap_base["cnt_hash"], "rng.salt.cnt changes CNT loot rolls")
	u.check(snap_cnt["mag_hash"] == snap_base["mag_hash"], "rng.salt.cnt leaves MAG untouched")
	u.check(snap_cnt["crf_hash"] == snap_base["crf_hash"], "rng.salt.cnt leaves CRF untouched")
	u.check(snap_cnt["plr_hash"] == snap_base["plr_hash"], "rng.salt.cnt leaves PLR untouched")

	# 5. Isolated reroll proof for rng.salt.mag
	var vs_mag := _make_session({"rng.salt.mag": 224737})
	var snap_mag := _sample_all_four_domains(vs_mag)
	vs_mag.release()
	vs_mag = null
	u.check(snap_mag["mag_hash"] != snap_base["mag_hash"], "rng.salt.mag changes MAG surge/backlash rolls")
	u.check(snap_mag["cnt_hash"] == snap_base["cnt_hash"], "rng.salt.mag leaves CNT untouched")
	u.check(snap_mag["crf_hash"] == snap_base["crf_hash"], "rng.salt.mag leaves CRF untouched")
	u.check(snap_mag["plr_hash"] == snap_base["plr_hash"], "rng.salt.mag leaves PLR untouched")

	# 6. Isolated reroll proof for rng.salt.crf
	var vs_crf := _make_session({"rng.salt.crf": 350377})
	var snap_crf := _sample_all_four_domains(vs_crf)
	vs_crf.release()
	vs_crf = null
	u.check(snap_crf["crf_hash"] != snap_base["crf_hash"], "rng.salt.crf changes CRF forging variance")
	u.check(snap_crf["cnt_hash"] == snap_base["cnt_hash"], "rng.salt.crf leaves CNT untouched")
	u.check(snap_crf["mag_hash"] == snap_base["mag_hash"], "rng.salt.crf leaves MAG untouched")
	u.check(snap_crf["plr_hash"] == snap_base["plr_hash"], "rng.salt.crf leaves PLR untouched")

	# 7. Isolated reroll proof for rng.salt.plr
	var vs_plr := _make_session({"rng.salt.plr": 479909})
	var snap_plr := _sample_all_four_domains(vs_plr)
	vs_plr.release()
	vs_plr = null
	u.check(snap_plr["plr_hash"] != snap_base["plr_hash"], "rng.salt.plr changes PLR gather/fish/dice/disease")
	u.check(snap_plr["cnt_hash"] == snap_base["cnt_hash"], "rng.salt.plr leaves CNT untouched")
	u.check(snap_plr["mag_hash"] == snap_base["mag_hash"], "rng.salt.plr leaves MAG untouched")
	u.check(snap_plr["crf_hash"] == snap_base["crf_hash"], "rng.salt.plr leaves CRF untouched")

	# 8. Repeat-run determinism with all 4 non-zero salts active simultaneously
	var all_salts := {
		"rng.salt.cnt": 104729,
		"rng.salt.mag": 224737,
		"rng.salt.crf": 350377,
		"rng.salt.plr": 479909,
	}
	var vs_all_a := _make_session(all_salts)
	var snap_all_a := _sample_all_four_domains(vs_all_a)
	vs_all_a.release()
	vs_all_a = null
	var vs_all_b := _make_session(all_salts)
	var snap_all_b := _sample_all_four_domains(vs_all_b)
	vs_all_b.release()
	vs_all_b = null
	u.check(snap_all_a["cnt_hash"] == snap_all_b["cnt_hash"] and snap_all_a["cnt_hash"] == snap_cnt["cnt_hash"],
		"all-4 salts deterministic & CNT matches isolated run")
	u.check(snap_all_a["mag_hash"] == snap_all_b["mag_hash"] and snap_all_a["mag_hash"] == snap_mag["mag_hash"],
		"all-4 salts deterministic & MAG matches isolated run")
	u.check(snap_all_a["crf_hash"] == snap_all_b["crf_hash"] and snap_all_a["crf_hash"] == snap_crf["crf_hash"],
		"all-4 salts deterministic & CRF matches isolated run")
	u.check(snap_all_a["plr_hash"] == snap_all_b["plr_hash"] and snap_all_a["plr_hash"] == snap_plr["plr_hash"],
		"all-4 salts deterministic & PLR matches isolated run")

	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	u.check(orphans_after == orphans_before, "zero orphan nodes leaked", [orphans_before, orphans_after])
	quit(u.finish())
