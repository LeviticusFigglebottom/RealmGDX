extends SceneTree
## Step 6c Grand All-16-Chunks End-to-End Integration & AutosaveManager Verification Suite.
##
## Mounts EVERY integrated Step 0-6 subsystem inside ONE live `GameSession` backed by live
## native `Chronicle` DLL and `realm_voxel` DLL with TWO concurrent player slots (`slot 0` & `slot 1`):
##   1.  Chronicle (`KNOB`..`SCHD`, `JRNL`) + GameSession + NoticeFeed (`PLYR`) + ClientPrefsStore (`PLYR` mirror)
##   2.  Step 1: SwimController (`PLYR`), NeedsSim (`PLYR`)
##   3.  Step 2a/2b: ValleySurfaces (`PLYR`/`ECON`), QuestDirector (`QDIR`), PlayerQuestLog (`PLYR`),
##                   M5BeatEngine (`QDIR`), SituationDensityDirector (`QDIR`)
##   4.  Step 3a/3b: ItemLedger (`LDGR`), LairSim (`LAIR`), MonsterAI.BubbleStore (`BUBL/MNST`),
##                   SgSession (`VOXD`/`BUBL/STLH`/`GATH`), DungeonMechanics (`DUNG`)
##   5.  Step 4a: NotablesV2Sim + PoliticalActions (`NOTB`)
##   6.  Step 5: ProgressionWorld (`PROG`), CcSession (`CRIM`/`LDGR`)
##   7.  Step 6: M8Session (`TRVL`/`ECON`/`WARB`/`RSCH`) + derived-only WorldSilhouettes regenerated on load!
##
## Proves:
##   - AutosaveManager host policy via ClientPrefsStore, strict path-safety, coalescing trigger gate,
##     min_gap_s debounce, per-slot blockers, fallback timer, 3-slot rotating ring (`autosave_0..2.rlmsav`).
##   - Real Format-3 `.rlmsav` write via AutosaveManager validated by BOTH GDScript `SaveGame.validate_file`
##     AND external Python oracle `tools/save_audit/envelope.py validate`.
##   - Exact state equality across ALL 16 chunk groups & BOTH player slots after loading into a brand-new GameSession.
##   - Bit-identical forward continuation (+N ticks/days) between original and reloaded sessions.
##   - `.bak` corruption recovery when primary `.rlmsav` is bit-flipped.
##   - Ironman (`combat.permadeath == true`) single-slot `ironman_<world_id>.rlmsav`, manual/quick rejection,
##     and fatal `on_player_death_ironman(world_id)` archive/purge close-out.
##   - Bit-identical master SHA-256 digest across repeated runs with 0 warnings, 0 errors, 0 leaks.
##
## Run (TWICE for bit-identical determinism check):
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://tests/test_full_world_integration.gd

const WORLD_SEED := 0x4D382026
const WORLD_ID := "grand_e2e_realm"
const IRONMAN_WORLD_ID := "grand_e2e_ironman"
const IRONMAN_DEL_WORLD_ID := "grand_e2e_ironman_purge"
const DET_WALLCLOCK := 1765600000
const DUNGEON_SEED := 5002
const S := 1.0 / 16.0

const EXPECTED_GAME_CHUNKS := [
	"VOXD", "BUBL", "LDGR", "PLYR", "QDIR", "DUNG", "GATH",
	"LAIR", "NOTB", "CRIM", "PROG", "TRVL", "ECON", "WARB", "RSCH",
]
const EXPECTED_CHRONICLE_CHUNKS := [
	"KNOB", "PERS", "HOUS", "SETL", "BLDG", "PROV", "FCTN", "PRTY",
	"SITE", "EVNT", "INFO", "RELN", "SITU", "ANML", "PSLT", "SCHD", "JRNL",
]

var _passed := 0
var _failed := 0
var _failures: Array[String] = []
var _digest_records: Dictionary = {}


# ==============================================================================
# Lightweight GameSession Subsystem Adapters (for zero-arg / split-chunk APIs)
# ==============================================================================

## Persists M5BeatEngine into QDIR section 255 without conflicting with mixed-scope slot iteration.
class _BeatEngineAdapter extends RefCounted:
	var engine: M5BeatEngine
	func _init(p_engine: M5BeatEngine) -> void:
		engine = p_engine
	func save_chunk_tag() -> String:
		return "QDIR"
	func save_shared_dict() -> Dictionary:
		return engine.save_shared_dict()
	func load_shared_dict(d: Variant) -> Dictionary:
		return engine.load_shared_dict(d)


## Persists DungeonMechanics shared dungeon state (section 255) + per-slot keyrings/discoveries (slots 0..N-1) into DUNG.
class _DungeonAdapter extends RefCounted:
	var mech: DungeonMechanics
	func _init(p_mech: DungeonMechanics) -> void:
		mech = p_mech
	func save_chunk_tag() -> String:
		return "DUNG"
	func save_shared_dict() -> Dictionary:
		return mech.save_shared_dict()
	func load_shared_dict(d: Dictionary) -> Dictionary:
		return mech.load_shared_dict(d)
	func to_dict(slot: int) -> Dictionary:
		return mech.to_slot_save_dict(slot)
	func from_dict(slot: int, d: Dictionary) -> Dictionary:
		return mech.from_slot_save_dict(slot, d)


## Persists ValleySurfaces per-slot state (coin, rent, journal, pins, fines) into PLYR slot sections.
class _ValleyPlyrAdapter extends RefCounted:
	var sim: ValleySurfaces
	func _init(p_sim: ValleySurfaces) -> void:
		sim = p_sim
	func save_chunk_tag() -> String:
		return "PLYR"
	func to_dict(slot: int) -> Dictionary:
		return sim.slot_to_dict(slot)
	func from_dict(slot: int, d: Dictionary) -> Dictionary:
		if d.is_empty():
			return {"ok": true, "error": ""}
		sim.restore_slot_from_dict(slot, d)
		return {"ok": true, "error": ""}


## Persists ValleySurfaces shared world/market state into ECON section 255 alongside M8EconomySiege.
class _ValleyEconAdapter extends RefCounted:
	var sim: ValleySurfaces
	func _init(p_sim: ValleySurfaces) -> void:
		sim = p_sim
	func save_chunk_tag() -> String:
		return "ECON"
	func save_shared_dict() -> Dictionary:
		var full := sim.to_dict()
		full.erase("players")
		return full
	func load_shared_dict(d: Dictionary) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_econ shared payload must be Dictionary"}
		sim.seed = int(d.get("seed", sim.seed))
		sim.world_hour = int(d.get("world_hour", sim.world_hour))
		sim.tick = int(d.get("tick", sim.tick))
		sim._next_fine_id = int(d.get("next_fine_id", sim._next_fine_id))
		sim._next_comp_id = int(d.get("next_comp_id", sim._next_comp_id))
		if d.has("needs_mode"):
			sim.needs.call(&"set_mode", StringName(str(d["needs_mode"])))
		if d.has("market") and d["market"] is Dictionary:
			var md: Dictionary = d["market"]
			sim.market.settlement_id = StringName(str(md.get("settlement_id", "harrow_ford")))
			sim.market.merchant_coin = int(md.get("merchant_coin", 2000))
			var raw_stock: Dictionary = md.get("stock", {})
			for gk in raw_stock:
				sim.market.stock[StringName(str(gk))] = int(raw_stock[gk])
			var raw_mult: Dictionary = md.get("price_mult_bp", {})
			for mk in raw_mult:
				sim.market.price_mult_bp[StringName(str(mk))] = int(raw_mult[mk])
		if d.has("pending_compression") and d["pending_compression"] is Dictionary:
			var pc: Dictionary = d["pending_compression"]
			var sleepers := {}
			for sk in pc.get("sleepers", {}):
				sleepers[int(str(sk))] = StringName(str(pc["sleepers"][sk]))
			var votes := {}
			for vk in pc.get("votes", {}):
				votes[int(str(vk))] = bool(pc["votes"][vk])
			sim.pending_compression = {
				active = bool(pc.get("active", false)),
				id = int(pc.get("id", 0)),
				kind = StringName(str(pc.get("kind", ""))),
				hours = int(pc.get("hours", 0)),
				sleepers = sleepers,
				votes = votes,
			}
		sim.deeds_log.clear()
		for dd_v in d.get("deeds_log", []):
			if dd_v is Dictionary:
				var dd: Dictionary = dd_v
				sim.deeds_log.append({
					tick = int(dd.get("tick", 0)),
					hour = int(dd.get("hour", 0)),
					kind = StringName(str(dd.get("kind", ""))),
					player_slot = int(dd.get("player_slot", 0)),
					person_id = int(dd.get("person_id", 0)),
					payload = (dd.get("payload", {}) as Dictionary).duplicate(true),
				})
		return {"ok": true, "error": ""}


# ==============================================================================
# Unified All-16-Chunks World Rig (mounts every Step 0-6 subsystem onto 1 GameSession)
# ==============================================================================

class _FullWorldRig extends RefCounted:
	var gs: GameSession
	var prefs: ClientPrefsStore
	var water_field: SwimController.WaterField
	var swim: SwimController
	var needs: NeedsSim
	var valley: ValleySurfaces
	var quest_log: PlayerQuestLog
	var quest_director: QuestDirector
	var beat_engine: M5BeatEngine
	var density_director: SituationDensityDirector
	var item_ledger: ItemLedger
	var lair_sim: LairSim
	var monster_store: MonsterAI.BubbleStore
	var sim_reactor: SimReactor
	var sg: SgSession
	var dungeon_plan: MissionGraph.Plan
	var dungeon_built: Dictionary
	var dungeon_mech: DungeonMechanics
	var notables_sim: NotablesV2Sim
	var political_actions: PoliticalActions
	var progression: ProgressionWorld
	var cc: CcSession
	var m8: M8Session

	func _init(
		p_seed: int,
		p_world_id: String,
		shared_data: Dictionary,
		prefs_dir: String
	) -> void:
		gs = GameSession.new(p_seed, p_world_id, true)
		gs.set_threads(2)

		prefs = ClientPrefsStore.new(true, "", prefs_dir)

		# Step 1: SwimController (backed by real VoxelLiquid WaterField) + NeedsSim (wet_cold)
		water_field = SwimController.WaterField.new(Vector2i(48, 48), S, Vector3.ZERO)
		water_field.fill_rect(4, 4, 44, 44, 34.0)
		swim = SwimController.new(water_field.query_world_y)
		needs = NeedsSim.new(NeedsSim.MODE_WET_COLD)

		# Step 2a: ValleySurfaces sharing the exact NeedsSim instance
		valley = ValleySurfaces.new(p_seed if p_seed != 0 else 1, needs)

		# Step 2b: Quests (QuestDirector, PlayerQuestLog, M5BeatEngine, SituationDensityDirector)
		quest_log = PlayerQuestLog.new()
		quest_director = QuestDirector.new(shared_data["quest_data"], p_seed if p_seed != 0 else 1)
		beat_engine = M5BeatEngine.new(shared_data["m5_catalog"], p_seed if p_seed != 0 else 1)
		density_director = SituationDensityDirector.new(shared_data["m5_catalog"], p_seed if p_seed != 0 else 1)

		# Step 3a: ItemLedger, LairSim, MonsterAI.BubbleStore + SimReactor, SgSession (realm_voxel VoxelVolume)
		item_ledger = ItemLedger.new(shared_data["craft_data"], p_seed if p_seed != 0 else 1, 200, 0)
		lair_sim = LairSim.new(shared_data["monster_data"], p_seed if p_seed != 0 else 1)
		monster_store = MonsterAI.BubbleStore.new(shared_data["monster_data"])
		sim_reactor = SimReactor.new(shared_data["monster_pal"])
		sim_reactor.create_arena(Vector3i(48, 24, 48))

		sg = SgSession.new(shared_data["sg_data"], p_seed if p_seed != 0 else 1, Vector3i(48, 16, 48), 0.25)
		_build_sg_base_volume(sg.volume)
		sg.freeze_base_volume()

		# Step 3b: MissionGraph + MissionDungeonBuilder + DungeonMechanics (realm_voxel VoxelVolume)
		dungeon_plan = MissionGraph.generate(DUNGEON_SEED, &"imperial_vault", &"cult_sanctum", &"vault_rotunda", &"low")
		dungeon_built = MissionDungeonBuilder.build(dungeon_plan)
		dungeon_mech = DungeonMechanics.new(dungeon_plan, dungeon_built["volume"], Vector3i.ZERO, 1)

		# Step 4a: NotablesV2Sim + PoliticalActions
		notables_sim = NotablesV2Sim.new(p_seed if p_seed != 0 else 1, gs.notice_feed)
		political_actions = PoliticalActions.new(notables_sim, gs.notice_feed)

		# Step 5: ProgressionWorld + CcSession
		progression = ProgressionWorld.new(p_seed if p_seed != 0 else 1)
		cc = CcSession.new(shared_data["cc_data"], p_seed if p_seed != 0 else 1)

		# Step 6: M8Session (TRVL/ECON/WARB/RSCH + derived-only WorldSilhouettes)
		m8 = M8Session.new(p_seed if p_seed != 0 else 1)

	static func _build_sg_base_volume(vol: VoxelVolume) -> void:
		vol.fill_box(Vector3i(0, 0, 0), Vector3i(48, 1, 48), DigMine.VOX_BEDROCK)
		vol.fill_box(Vector3i(0, 1, 0), Vector3i(48, 3, 48), DigMine.VOX_STONE)
		vol.fill_box(Vector3i(10, 3, 36), Vector3i(32, 9, 40), DigMine.VOX_STONE)
		vol.fill_box(Vector3i(14, 4, 36), Vector3i(18, 7, 38), DigMine.VOX_VEIN_IRON)
		vol.fill_box(Vector3i(22, 4, 36), Vector3i(26, 7, 38), DigMine.VOX_VEIN_COPPER)

	func register_all_subsystems() -> void:
		quest_log.attach_notice_feed(gs.notice_feed)
		quest_director.attach_notice_feed(gs.notice_feed)
		density_director.attach_notice_feed(gs.notice_feed)
		progression.attach_notice_feed(gs.notice_feed)

		gs.register_subsystem("client_prefs", prefs)
		gs.register_subsystem("swim", swim)
		gs.register_subsystem("needs", needs)
		gs.register_subsystem("valley_plyr", _ValleyPlyrAdapter.new(valley))
		gs.register_subsystem("quest_log", quest_log)
		gs.register_subsystem("quest_director", quest_director)
		gs.register_subsystem("beat_engine", _BeatEngineAdapter.new(beat_engine))
		gs.register_subsystem("density_director", density_director)
		gs.register_subsystem("item_ledger", item_ledger)
		gs.register_subsystem("lair_sim", lair_sim)
		gs.register_subsystem("bubble_monsters", monster_store)
		sg.register_on_game_session(gs)
		gs.register_subsystem("dungeon_mechanics", _DungeonAdapter.new(dungeon_mech))
		gs.register_subsystem("notables", political_actions)
		gs.register_subsystem("progression", progression)
		cc.register_with_session(gs)
		m8.register_on_game_session(gs)
		gs.register_subsystem("valley_econ", _ValleyEconAdapter.new(valley))

	func post_load_sync(city_id: int) -> Dictionary:
		# Reattach all subsystems to the newly committed gs.notice_feed & gs.chronicle
		quest_log.attach_notice_feed(gs.notice_feed)
		quest_director.attach_notice_feed(gs.notice_feed)
		density_director.attach_notice_feed(gs.notice_feed)
		notables_sim.notice_feed = gs.notice_feed
		political_actions.notice_feed = gs.notice_feed
		progression.attach_notice_feed(gs.notice_feed)
		cc.attach_notice_feed(gs.notice_feed)

		item_ledger.world_seed = gs.world_seed
		if gs.is_chronicle_ready():
			var ctick := int(gs.chronicle.call(&"get_tick"))
			item_ledger.current_tick = ctick
			item_ledger.current_year = 200 + int(ctick / 518400)
			lair_sim.bind_chronicle(gs.chronicle, city_id)
			var pids: Dictionary = {}
			for row_v in (gs.chronicle.call(&"players") as Array):
				if row_v is Dictionary:
					pids[int((row_v as Dictionary).get("slot", 0))] = int((row_v as Dictionary).get("person", 0))
			sg.bind_chronicle(gs.chronicle, city_id, pids)

		# Regenerate derived-only WorldSilhouettes + RSCH closed-form phases from loaded Chronicle + ECON breaches
		return m8.sync_after_load(gs, 32)

	func collect_state_hashes() -> Dictionary:
		var chron_hash := String(gs.chronicle.call(&"state_hash")) if gs.is_chronicle_ready() else ""
		var chron_tick := int(gs.chronicle.call(&"get_tick")) if gs.is_chronicle_ready() else -1
		return {
			"chronicle_hash": chron_hash,
			"chronicle_tick": chron_tick,
			"chronicle_seed": gs.world_seed,
			"notice_feed_s0": RealmRng.hash_variant(gs.notice_feed.to_dict(0)),
			"notice_feed_s1": RealmRng.hash_variant(gs.notice_feed.to_dict(1)),
			"client_prefs_s0": RealmRng.hash_variant(prefs.player_scope_knobs(0)),
			"client_prefs_s1": RealmRng.hash_variant(prefs.player_scope_knobs(1)),
			"swim_all": swim.state_digest(),
			"swim_s0": swim.slot_digest(0),
			"swim_s1": swim.slot_digest(1),
			"needs_all": needs.state_digest(),
			"needs_s0": needs.slot_digest(0),
			"needs_s1": needs.slot_digest(1),
			"valley_all": valley.state_digest(),
			"valley_s0": RealmRng.to_hex64(valley.slot_hash(0)),
			"valley_s1": RealmRng.to_hex64(valley.slot_hash(1)),
			"quest_log_s0": quest_log.slot_hash(0),
			"quest_log_s1": quest_log.slot_hash(1),
			"quest_director": RealmRng.hash_variant(quest_director.save_shared_dict()),
			"beat_engine": beat_engine.engine_hash(),
			"density_state": density_director.state_hash(),
			"density_pacing": density_director.sim_pacing_hash(),
			"item_ledger_s0": RealmRng.to_hex64(item_ledger.slot_hash(0)),
			"item_ledger_s1": RealmRng.to_hex64(item_ledger.slot_hash(1)),
			"lair_sim": RealmRng.to_hex64(lair_sim.state_hash()),
			"monster_bubble": RealmRng.to_hex64(monster_store.state_hash()),
			"sg_session": RealmRng.to_hex64(sg.state_hash()),
			"dungeon_all": dungeon_mech.state_hash(),
			"dungeon_s0": dungeon_mech.slot_hash(0),
			"dungeon_s1": dungeon_mech.slot_hash(1),
			"notables_pa": political_actions.state_hash(),
			"notables_s0": political_actions.slot_hash(0),
			"notables_s1": political_actions.slot_hash(1),
			"progression_all": progression.state_hash(),
			"progression_s0": progression.slot_hash(0),
			"progression_s1": progression.slot_hash(1),
			"crime_all": cc.state_hash(),
			"crime_craft": cc.craft.state_hash(),
			"crime_s0": cc.slot_hash(0),
			"crime_s1": cc.slot_hash(1),
			"m8_all": m8.state_hash(),
			"m8_world_silhouettes": m8.world.state_hash(),
			"m8_rsch": m8.schedules.state_hash(),
			"m8_trvl": m8.travel.state_hash(),
			"m8_econ": m8.civic.state_hash(),
			"m8_warb": m8.battle.state_hash(),
			"m8_s0": m8.slot_hash(0),
			"m8_s1": m8.slot_hash(1),
		}


# ==============================================================================
# Test Entry Point & Helpers
# ==============================================================================

func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		var msg := "%s%s" % [label, (" — " + detail) if detail != "" else ""]
		_failures.append(msg)
		printerr("  [FAIL] %s" % msg)


func _record(key: String, val: Variant) -> void:
	_digest_records[key] = val


static func _clear_dir(abs_dir: String) -> void:
	if not DirAccess.dir_exists_absolute(abs_dir):
		return
	for fn: String in DirAccess.get_files_at(abs_dir):
		DirAccess.remove_absolute(abs_dir.path_join(fn))
	for sub: String in DirAccess.get_directories_at(abs_dir):
		_clear_dir(abs_dir.path_join(sub))
		DirAccess.remove_absolute(abs_dir.path_join(sub))


static func _cmd(slot: int, op: StringName, args: Dictionary, seq: int) -> GameCommand:
	return GameCommand.make(10001 + slot, op, args, slot, seq)


static func _get_keep_save_path() -> String:
	for arg: String in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if arg.begins_with("--keep-save="):
			return arg.substr("--keep-save=".length()).strip_edges()
	return ""


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var t0 := Time.get_ticks_msec()
	print("==========================================================================")
	print("STEP 6c: AUTOSAVE MANAGER & GRAND ALL-16-CHUNKS END-TO-END SUITE")
	print("==========================================================================")

	var scratch_dir := ProjectSettings.globalize_path("user://step6c_full_world_e2e_tmp")
	_clear_dir(scratch_dir)
	DirAccess.make_dir_recursive_absolute(scratch_dir)
	var saves_root := scratch_dir.path_join("saves")
	var prefs_dir := scratch_dir.path_join("prefs")
	DirAccess.make_dir_recursive_absolute(saves_root)
	DirAccess.make_dir_recursive_absolute(prefs_dir)

	var keep_save_path := _get_keep_save_path()

	# Load shared immutable data catalogs once
	var qdata := QuestData.new()
	qdata.load_all()
	var m5_cat := M5QuestCatalog.new()
	m5_cat.load_all()
	var craft_data := CraftingData.new()
	var monster_data := MonsterData.new()
	monster_data.load_all()
	var sg_data := SgData.new()
	sg_data.load_all()
	var cc_data := CcData.new()
	var monster_pal := MonsterPalette.new()
	var shared_data := {
		"quest_data": qdata,
		"m5_catalog": m5_cat,
		"craft_data": craft_data,
		"monster_data": monster_data,
		"sg_data": sg_data,
		"cc_data": cc_data,
		"monster_pal": monster_pal,
	}

	# 1. Verify native GDExtension DLLs (Chronicle + realm_voxel)
	_test_native_backends()

	# 2. AutosaveManager policy, path-safety, coalescing gate & ironman checks
	_test_autosave_policy_and_path_safety(saves_root, prefs_dir)

	# 3. Grand All-16-Chunks Live World + Save + Oracle + Reload + Forward Continuation + .bak Recovery
	_test_grand_all_16_chunks_e2e(shared_data, saves_root, prefs_dir, keep_save_path)

	# 4. Ironman Mode (combat.permadeath == true) + Fatal Permadeath Archive/Purge Proof
	_test_ironman_permadeath_lifecycle(saves_root, prefs_dir)

	# 5. Static Hygiene Scan on AutosaveManager & E2E Test (0 singletons, 0 raw RNG, 0 var_to_bytes)
	_test_static_hygiene()

	_clear_dir(scratch_dir)
	DirAccess.remove_absolute(scratch_dir)

	var master_digest := RealmRng.hash_variant(_digest_records)
	var elapsed := Time.get_ticks_msec() - t0
	print("--------------------------------------------------------------------------")
	print("FULL_WORLD_INTEGRATION_DIGEST=%s" % master_digest)
	print("FULL_WORLD_INTEGRATION: passed=%d failed=%d elapsed_ms=%d" % [_passed, _failed, elapsed])
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)


# ==============================================================================
# 1. Native Backends Check
# ==============================================================================

func _test_native_backends() -> void:
	print("-- 1. Native Backends (Chronicle DLL + realm_voxel DLL) --")
	var req_classes := [&"Chronicle", &"ChronicleView", &"VoxelWorld", &"VoxelVolume", &"VoxelLiquid", &"MatterSim"]
	var all_exist := true
	for cn: StringName in req_classes:
		if not ClassDB.class_exists(cn):
			all_exist = false
	_check(all_exist, "native.dlls_registered", "Chronicle + realm_voxel classes live")


# ==============================================================================
# 2. AutosaveManager Policy, Path-Safety & Coalescing Trigger Gate
# ==============================================================================

func _test_autosave_policy_and_path_safety(saves_root: String, prefs_dir: String) -> void:
	print("-- 2. AutosaveManager Host Policy, Path-Safety & Coalescing Gate --")
	var host_prefs := ClientPrefsStore.new(true, "", prefs_dir)
	var mgr := AutosaveManager.new(host_prefs, saves_root, true)

	# Default host knobs read cleanly from ClientPrefsStore
	var pol := mgr.get_policy()
	_check(
		int(pol["autosave_slots"]) == 3
		and int(pol["autosave_interval_min"]) == 15
		and int(pol["autosave_min_gap_s"]) == 60
		and bool(pol["on_travel"]) and bool(pol["on_sleep"]) and bool(pol["on_dungeon_entry"]),
		"autosave.host_prefs_defaults",
		"slots=%d interval=%dm gap=%ds" % [pol["autosave_slots"], pol["autosave_interval_min"], pol["autosave_min_gap_s"]]
	)

	# Live knob update via ClientPrefsStore reflects immediately
	host_prefs.set_host_pref("save.autosave_slots", 4)
	host_prefs.set_host_pref("save.autosave_min_gap_s", 90)
	host_prefs.set_host_pref("save.autosave_on_sleep", false)
	var ignored_sleep := mgr.request_autosave(AutosaveManager.TRIGGER_SLEEP)
	_check(
		mgr.get_autosave_slots() == 4 and mgr.get_min_gap_s() == 90
		and bool(ignored_sleep.get("ignored", false)) and not mgr.has_pending(),
		"autosave.host_prefs_live_override",
		"sleep disabled -> ignored cleanly"
	)
	# Restore canonical defaults (3 slots, 15 min, 60 s, sleep on)
	host_prefs.reset_host()
	_check(mgr.get_autosave_slots() == 3 and mgr.get_min_gap_s() == 60 and mgr.is_trigger_enabled("sleep"),
		"autosave.host_prefs_reset")

	# Strict path-safety: reject traversal, separators, colons, dots, reserved device names
	var bad_ids := ["", " ", " bad ", "../escape", "a/b", "a\\b", "C:evil", "world.dot", "CON", "NUL", "COM1", "a..b"]
	var all_bad_rejected := true
	for bid: String in bad_ids:
		if AutosaveManager.validate_world_id(bid) == "":
			all_bad_rejected = false
		if bool(mgr.resolve_world_dir(bid)["ok"]):
			all_bad_rejected = false
		if bool(mgr.on_player_death_ironman(bid)["ok"]):
			all_bad_rejected = false
	var san := AutosaveManager.sanitize_world_id("  ../My Realm: CON?  ")
	var san_res := AutosaveManager.sanitize_world_id("CON")
	_check(
		all_bad_rejected and AutosaveManager.validate_world_id(san) == ""
		and AutosaveManager.validate_world_id(san_res) == "" and san_res == "w_CON"
		and AutosaveManager.validate_world_id(WORLD_ID) == "",
		"autosave.strict_path_safety",
		"blocked %d unsafe world_ids; sanitized='%s' reserved->'%s'" % [bad_ids.size(), san, san_res]
	)

	# Remote non-host guard
	var client_mgr := AutosaveManager.new(host_prefs, saves_root, false)
	var client_req := client_mgr.request_autosave(AutosaveManager.TRIGGER_TRAVEL)
	_check(not bool(client_req["ok"]) and String(client_req["code"]) == "not_host",
		"autosave.rejects_non_host_client")

	# Fallback timer behavior (15 min default vs 0 disabled)
	var t_before := mgr.tick_timer(600.0)
	var t_at_15m := mgr.tick_timer(300.0)
	_check(not bool(t_before["triggered"]) and bool(t_at_15m["triggered"]) and mgr.has_pending()
		and String(mgr.pending_info()["trigger"]) == AutosaveManager.TRIGGER_TIMER,
		"autosave.fallback_timer_15min")

	# Coalescing multiple triggers into a single pending request (ZERO duplicates queued!)
	var c1 := mgr.request_autosave(AutosaveManager.TRIGGER_SLEEP)
	var c2 := mgr.request_autosave(AutosaveManager.TRIGGER_SCENE_CHANGE)
	var c3 := mgr.request_autosave(AutosaveManager.TRIGGER_QUEST_COMPLETE)
	var c4 := mgr.request_autosave(AutosaveManager.TRIGGER_DEED_MAJOR)
	var pinfo := mgr.pending_info()
	_check(
		bool(c1["coalesced"]) and bool(c2["coalesced"]) and bool(c3["coalesced"]) and bool(c4["coalesced"])
		and int(pinfo["coalesced_count"]) == 5
		and String(pinfo["trigger"]) == AutosaveManager.TRIGGER_DEED_MAJOR
		and (pinfo["triggers"] as Array).size() == 5,
		"autosave.coalescing_5_triggers_to_1",
		"top_trigger=%s count=%d" % [pinfo["trigger"], pinfo["coalesced_count"]]
	)

	# Per-slot blocker isolation (slot 0 vs slot 1; invalid slot 255 rejected)
	_check(not mgr.set_slot_blocked(-1, "combat", true) and not mgr.set_slot_blocked(255, "combat", true),
		"autosave.blocker_rejects_invalid_slots")
	mgr.set_slot_blocked(1, AutosaveManager.BLOCK_COMBAT, true)
	_check(not mgr.is_slot_blocked(0) and mgr.is_slot_blocked(1) and mgr.is_any_slot_blocked(),
		"autosave.blocker_per_slot_isolated")
	mgr.clear_slot_blockers(1)
	_check(not mgr.is_any_slot_blocked(), "autosave.blocker_cleared")

	# Disable timer with interval_min == 0
	var mgr_notimer := AutosaveManager.new(host_prefs, saves_root, true)
	host_prefs.set_host_pref("save.autosave_interval_min", 0)
	var no_t := mgr_notimer.tick_timer(3600.0)
	_check(not bool(no_t["triggered"]) and String(no_t["reason"]) == "timer_disabled",
		"autosave.timer_disabled_when_zero")
	host_prefs.reset_host()
	_record("autosave_sanitized_id", san)


# ==============================================================================
# 3. Grand All-16-Chunks End-to-End Integration, Oracle Validation, Reload,
#    Bit-Identical Forward Continuation & .bak Corruption Recovery
# ==============================================================================

func _test_grand_all_16_chunks_e2e(
	shared_data: Dictionary,
	saves_root: String,
	prefs_dir: String,
	keep_save_path: String
) -> void:
	print("-- 3. Grand All-16-Chunks Live World (2 Concurrent Players) --")
	var rig_orig := _FullWorldRig.new(WORLD_SEED, WORLD_ID, shared_data, prefs_dir)
	var cw := rig_orig.gs.create_world(WORLD_SEED, "old_empire")
	_check(bool(cw.get("ok", false)), "world.chronicle_create_old_empire", String(cw.get("error", "")))
	if not bool(cw.get("ok", false)):
		return

	# Advance Chronicle 2 years so live world has rich history, situations, realms, notables & buildings
	rig_orig.gs.chronicle.call(&"run_years", 2)

	# Seed M8 (40 settlements, 1280 regional actors, derived-only WorldSilhouettes)
	var m8_seed := rig_orig.m8.seed_from_chronicle(rig_orig.gs.chronicle, 32)
	var pair := rig_orig.m8.world.find_city_to_castle_pair()
	var city_id := int(pair.get("city_id", 0))
	var castle_id := int(pair.get("castle_id", 0))
	_check(
		bool(m8_seed.get("ok", false)) and bool(pair.get("ok", false))
		and city_id > RealmRng.MAX_JSON_SAFE_INT and castle_id > RealmRng.MAX_JSON_SAFE_INT,
		"world.m8_seeded_live_chronicle",
		"setls=%d city=%d castle=%d" % [int(m8_seed.get("settlement_count", 0)), city_id, castle_id]
	)

	# Seed Chronicle-bound subsystems BEFORE joining slots
	var notb_seed := rig_orig.notables_sim.seed_from_chronicle(rig_orig.gs.chronicle, 24)
	var prog_bind := rig_orig.progression.bind_chronicle(rig_orig.gs.chronicle, false)
	var cc_bind := rig_orig.cc.bind_chronicle(rig_orig.gs.chronicle)
	rig_orig.density_director.sync_valley_from_chronicle(rig_orig.gs.chronicle, 5)
	rig_orig.lair_sim.bind_chronicle(rig_orig.gs.chronicle, city_id)
	rig_orig.sim_reactor.bind_chronicle(rig_orig.gs.chronicle, city_id)
	rig_orig.dungeon_mech.site_id = city_id

	_check(
		bool(notb_seed.get("ok", false)) and bool(prog_bind.get("ok", false)) and bool(cc_bind.get("ok", false)),
		"world.chronicle_bindings_ok"
	)

	# Register EVERY SINGLE Step 0-6 subsystem on ONE live GameSession!
	rig_orig.register_all_subsystems()

	# Join 2 concurrent player slots (slot 0 at city_id, slot 1 at castle_id)
	var s0 := rig_orig.gs.join_slot(10001, city_id, 0)
	var s1 := rig_orig.gs.join_slot(10002, castle_id, 1)
	_check(s0 == 0 and s1 == 1 and rig_orig.gs.active_slot_ids() == [0, 1],
		"world.two_concurrent_slots_joined")

	var chron_players: Array = rig_orig.gs.chronicle.call(&"players")
	var chron_p0 := int((chron_players[0] as Dictionary).get("person", 0)) if chron_players.size() >= 1 else 0
	var chron_p1 := int((chron_players[1] as Dictionary).get("person", 0)) if chron_players.size() >= 2 else 0
	rig_orig.sg.bind_chronicle(rig_orig.gs.chronicle, city_id, {0: chron_p0, 1: chron_p1})

	# ---- Cross-system mutations across BOTH slot 0 and slot 1 ----

	# [PLYR] ClientPrefsStore distinct per-slot mirrored player-scope knobs
	rig_orig.prefs.set_pref(0, "gameplay.combat_style", "directional")
	rig_orig.prefs.set_pref(0, "gameplay.gore", "full")
	rig_orig.prefs.set_pref(0, "accessibility.text_size", 1.25)
	rig_orig.prefs.set_pref(1, "gameplay.combat_style", "simple")
	rig_orig.prefs.set_pref(1, "gameplay.gore", "off")
	rig_orig.prefs.set_pref(1, "accessibility.motion_reduction", true)
	rig_orig.prefs.set_pref(1, "input.toggle_sprint", true)

	# [PLYR] SwimController (live VoxelLiquid WaterField + CharacterBody3D step, cleaned cleanly!) & NeedsSim (wet_cold)
	var liq_mesh := rig_orig.water_field.build_liquid_mesh(8)
	_check(liq_mesh != null and liq_mesh.get_surface_count() > 0, "step1.voxel_liquid_mesh_built")
	var sw_body0 := CharacterBody3D.new()
	var sw_body1 := CharacterBody3D.new()
	root.add_child(sw_body0)
	root.add_child(sw_body1)
	sw_body0.global_position = Vector3(20.0 * S, 12.0 * S, 20.0 * S) # deeply submerged underwater
	sw_body1.global_position = Vector3(24.0 * S, 17.0 * S, 24.0 * S) # chest-deep floating near surface (head above water)
	rig_orig.swim.set_armour_mass(0, 18.5)
	rig_orig.swim.set_armour_mass(1, 4.0)
	for _sf in 30:
		rig_orig.swim.step_actor(0, sw_body0, Vector3(0.5, 0.0, 0.0), -1.0, false, 1.0 / 60.0)
		rig_orig.swim.step_actor(1, sw_body1, Vector3(0.0, 0.0, 0.5), 0.2, false, 1.0 / 60.0)
	sw_body0.free()
	sw_body1.free()
	_check(
		float(rig_orig.swim.state_of(0)["breath"]) < 95.0 and bool(rig_orig.swim.state_of(0)["head_under"])
		and bool(rig_orig.swim.state_of(1)["swimming"]) and not bool(rig_orig.swim.state_of(1)["head_under"]),
		"step1.swim_2p_distinct_states",
		"s0_breath=%.1f s1_breath=%.1f" % [float(rig_orig.swim.state_of(0)["breath"]), float(rig_orig.swim.state_of(1)["breath"])]
	)
	# NeedsSim wet_cold chilling for slot 0 vs dry hearth warmth for slot 1
	for _nf in 20:
		rig_orig.needs.tick_slot(0, 0.5, {"in_water": true, "submersion": 1.0, "ambient_temp_c": 4.0, "wind_chill": 1.2})
		rig_orig.needs.tick_slot(1, 0.5, {"in_water": false, "ambient_temp_c": 21.0, "near_hearth": true, "hearth_strength": 1.0})
	_check(
		float(rig_orig.needs.state_of(0)["cold"]) > 40.0 and bool(rig_orig.needs.state_of(0)["shivering"])
		and float(rig_orig.needs.state_of(1)["cold"]) == 0.0,
		"step1.needs_wet_cold_2p_isolated",
		"s0_cold=%.1f s0_shivers=%d s1_cold=%.1f" % [
			float(rig_orig.needs.state_of(0)["cold"]),
			int(rig_orig.needs.state_of(0)["shiver_count"]),
			float(rig_orig.needs.state_of(1)["cold"]),
		]
	)

	# [PLYR + ECON] ValleySurfaces: coin, rent, trade, map pins, journal, fines across slot 0 & slot 1
	rig_orig.valley.join_player(0, chron_p0, 300)
	rig_orig.valley.join_player(1, chron_p1, 250)
	rig_orig.valley.submit(0, &"buy", {"source": &"market", "good": &"grain", "qty": 3})
	rig_orig.valley.submit(0, &"rent_room", {"inn_id": &"sunken_flagon", "nights": 2})
	rig_orig.valley.submit(0, &"add_map_pin", {"pos": Vector2i(14, 22), "label": "Sunken Reliquary"})
	rig_orig.valley.submit(0, &"issue_fine", {"jurisdiction": &"harrow_ford", "amount": 25, "reason": &"trespass"})
	rig_orig.valley.submit(1, &"day_labour", {"workplace": &"smithy"})
	rig_orig.valley.submit(1, &"add_journal", {"kind": &"note", "title": "Forge Shift", "body": "Hammered iron strips for coin."})
	rig_orig.valley.flush()
	_check(rig_orig.valley.slot_hash(0) != rig_orig.valley.slot_hash(1), "step2a.valley_surfaces_2p_mutated")

	# [PLYR + QDIR] Quests: QuestDirector + PlayerQuestLog + M5BeatEngine + SituationDensityDirector
	rig_orig.quest_director.sync(rig_orig.gs.chronicle, rig_orig.quest_log, 0)
	var active_qs := rig_orig.quest_director.get_quests_by_state("active")
	var cur_ctick := int(rig_orig.gs.chronicle.call(&"get_tick"))
	if active_qs.size() >= 1:
		rig_orig.quest_log.accept_quest(0, active_qs[0], cur_ctick)
	if active_qs.size() >= 2:
		rig_orig.quest_log.accept_quest(1, active_qs[1], cur_ctick)
	rig_orig.quest_log.set_chronicle_bookmark(0, city_id, 2, 0)
	rig_orig.quest_log.set_chronicle_bookmark(1, castle_id, 1, 0)

	var beat_ctx := {
		"settlement_names": {city_id: "CityWard", castle_id: "CastleKeep"},
		"notables_by_id": {
			201: {"id": 201, "name": "Reeve Aldwin", "role": "official", "residence": city_id},
			202: {"id": 202, "name": "Maren Miller", "role": "merchant", "residence": city_id},
		},
		"notables_by_settlement": {
			city_id: [
				{"id": 201, "name": "Reeve Aldwin", "role": "official", "residence": city_id},
				{"id": 202, "name": "Maren Miller", "role": "merchant", "residence": city_id},
			],
		},
	}
	var beat_sit0 := {
		"id": (1 << 56) | 7701, "kind_token": "shortage", "state_token": "open", "place": city_id,
		"created": cur_ctick, "due": cur_ctick + 14400, "urgency": 0.65, "wanting": [201], "subjects": [city_id],
	}
	var beat_sit1 := {
		"id": (1 << 56) | 7702, "kind_token": "threat", "state_token": "open", "place": castle_id,
		"created": cur_ctick, "due": cur_ctick + 14400, "urgency": 0.72, "wanting": [202], "subjects": [castle_id],
	}
	var mq0 := rig_orig.beat_engine.materialize_quest(beat_sit0, beat_ctx, cur_ctick)
	var mq1 := rig_orig.beat_engine.materialize_quest(beat_sit1, beat_ctx, cur_ctick)
	var adv_b0 := rig_orig.beat_engine.advance_beat(String(mq0["quest_id"]), 0, cur_ctick + 60)
	var res_b1 := rig_orig.beat_engine.resolve_quest(String(mq1["quest_id"]), 1, "parley_relocate", cur_ctick + 120)
	rig_orig.density_director.simulate_valley_days(6, 5)
	_check(
		not mq0.is_empty() and bool(adv_b0["ok"]) and bool(res_b1["ok"])
		and rig_orig.quest_log.slot_hash(0) != rig_orig.quest_log.slot_hash(1),
		"step2b.quests_director_beats_density_2p"
	)

	# [LDGR] ItemLedger: Slot 0 forges & names steel arming blade; Slot 1 brews potion
	var forge_proc := {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 2, "skill": 58, "tool_q": 0.65, "station": "st.forge"}
	var forged_s0 := rig_orig.item_ledger.submit_command(0, "forge_item", {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.steel", "share": 1.0}],
		"process": forge_proc,
	})
	var forged_id := int(forged_s0.get("item_id", 0))
	rig_orig.item_ledger.submit_command(0, "name_item", {"item_id": forged_id, "name": "Dawnbreaker"})
	rig_orig.item_ledger.submit_command(0, "equip_item", {"item_id": forged_id, "equip_slot": "main_hand"})
	var brewed_s1 := rig_orig.item_ledger.submit_command(1, "brew_potion", {
		"base": "base.milk", "process": "alch.steep",
		"inputs": [{"ingredient": "herb.bitter", "share": 0.625}, {"ingredient": "honey", "share": 0.375}],
		"delivery": "drink", "station": "st.hearth",
	})
	_check(
		bool(forged_s0.get("ok", false)) and forged_id > RealmRng.MAX_JSON_SAFE_INT and bool(brewed_s1.get("ok", false)),
		"step3a.item_ledger_2p_crafted",
		"forged_id=%d" % forged_id
	)

	# [LAIR + BUBL/MNST] LairSim + MonsterAI Hearth Drake in SimReactor (emits live Chronicle deeds!)
	rig_orig.lair_sim.add_settlement(1, "Millbrook", Vector2(0.0, 0.0), 3.0, 0.5, 45, 130, 0.75)
	rig_orig.lair_sim.add_lair(10, "wolf", "wolf_den", Vector2(-3.0, 2.0), 5, 1.25)
	rig_orig.lair_sim.add_lair(11, "goblin_tribe", "warren", Vector2(4.0, -2.0), 12, 1.20)
	rig_orig.lair_sim.mark_lair_discovered(0, 10)
	rig_orig.lair_sim.mark_lair_discovered(1, 11)
	rig_orig.lair_sim.step_days(8)
	rig_orig.lair_sim.clear_lair(10, 0, chron_p0)

	rig_orig.sim_reactor.place_thatch_and_oil(Vector3i(24, 2, 24))
	var drake := MonsterAI.new(WORLD_SEED, 701, shared_data["monster_data"].resolve_species("hearth_drake"), shared_data["monster_data"])
	drake.cell_pos = Vector3(24.0, 4.0, 14.0)
	drake.set_actor_slot(0, Vector3(24.0, 3.0, 24.0), 100.0)
	drake.apply_damage_from_slot(0, 10.0, "cut")
	for ti in 8:
		drake.step_tick(rig_orig.sim_reactor)
		rig_orig.sim_reactor.step_ticks(22)
		if ti == 0:
			drake.exploit_cooldown = 99
	rig_orig.monster_store.add_monster(drake)
	_check(
		not rig_orig.lair_sim.submitted_deeds.is_empty() and not rig_orig.sim_reactor.submitted_deeds.is_empty(),
		"step3a.lair_and_monster_live_deeds",
		"lair_deeds=%d fire_deeds=%d" % [rig_orig.lair_sim.submitted_deeds.size(), rig_orig.sim_reactor.submitted_deeds.size()]
	)

	# [VOXD + BUBL/STLH + GATH] SgSession: stealth/pickpocket, mining voxel delta, foraging & hunting across slots 0 & 1
	rig_orig.sg.stealth.set_ambient_light(0.85)
	rig_orig.sg.stealth.add_observer(200, "MarketMerchant", "merchant", Vector3(5.0, 0.75, 8.0), Vector3(0.0, 0.0, 1.0))
	rig_orig.sg.stealth.add_observer(201, "MarketGuard", "guard", Vector3(8.0, 0.75, 8.0), Vector3(-1.0, 0.0, 0.0))
	rig_orig.sg.pickpocket.set_npc_pocket(200, [{item_id = "guild_purse", name = "Guild Purse", weight_kg = 0.6, value_cp = 80}])
	rig_orig.sg.forage_hunt.add_forage_node(10, "deepwood", Vector3(2.5, 0.75, 3.0), "mushroom.common", 1, 20)
	rig_orig.sg.forage_hunt.add_wildlife(70, "fox", "mixed_forest", Vector3(2.5, 0.75, 4.5), Vector3(0.0, 0.0, 1.0))
	rig_orig.sg.join_slot(0, Vector3(5.0, 0.75, 6.8), "stand", 25)
	rig_orig.sg.join_slot(1, Vector3(2.5, 0.75, 3.0), "crouch", 80)
	rig_orig.sg.cmd_pickpocket(0, 200, "guild_purse", 25)
	var mine_res := rig_orig.sg.cmd_excavate(0, Vector3i(15, 5, 36), "steel_pickaxe", 60, true)
	rig_orig.sg.cmd_hunt_shot(1, 70, "bow", 80)
	rig_orig.sg.cmd_field_dress(1, 70, true, 80, true)
	rig_orig.sg.cmd_forage(1, 10, 70)
	rig_orig.sg.step_ticks(4)
	_check(
		bool(mine_res.get("ok", false)) and rig_orig.sg.volume.get_voxel(15, 5, 36) == DigMine.VOX_AIR
		and rig_orig.sg.get_slot_item_qty(1, "mushroom.common") >= 1,
		"step3a.sg_session_voxd_stlh_gath_2p"
	)

	# [DUNG] DungeonMechanics: Slot 0 key + gate unlock + trap detect + vault discovery; Slot 1 puzzle switch
	var ent_pos: Vector3i = rig_orig.dungeon_built["entrance_pos"]
	rig_orig.dungeon_mech.join_player(0, {hp = 92, lockpicking = 9, perception = 10, disarm = 10, lockpicks = 4, ropes = 2, pos = ent_pos})
	rig_orig.dungeon_mech.join_player(1, {hp = 100, lockpicking = 4, perception = 6, disarm = 5, lockpicks = 2, ropes = 1, pos = ent_pos})
	var kp_r := rig_orig.dungeon_mech.pickup_key(0, &"key_vault")
	var ug_r := rig_orig.dungeon_mech.unlock_with_key(0, &"locked_gate_1")
	rig_orig.dungeon_mech.detect_trap(0, rig_orig.dungeon_plan.traps[0].id, 18)
	rig_orig.dungeon_mech.mark_room_discovered(0, &"hero_vault")
	var sw_r := rig_orig.dungeon_mech.toggle_switch(1, &"puzzle_1", &"sw_1b")
	_check(
		bool(kp_r.get("ok", false)) and bool(ug_r.get("ok", false)) and bool(sw_r.get("ok", false))
		and (rig_orig.dungeon_mech.slot_state(0).keys as Array).has(&"key_vault")
		and (rig_orig.dungeon_mech.slot_state(1).keys as Array).is_empty(),
		"step3b.dungeon_mechanics_2p"
	)

	# [NOTB] NotablesV2Sim + PoliticalActions: Slot 0 & Slot 1 political ledgers + lobbying
	var first_rid: int = NotablesV2Sim._sorted_int_keys(rig_orig.notables_sim.realms)[0]
	var first_cap: int = int(rig_orig.notables_sim.realms[first_rid]["capital"])
	var np0 := rig_orig.political_actions.join_slot(0, "Alden", first_rid, first_cap, 220, 28.0)
	var np1 := rig_orig.political_actions.join_slot(1, "Bryn", first_rid, first_cap, 190, 22.0)
	var lob0 := rig_orig.political_actions.lobby_policy(0, first_rid, "hearth_fire_code", true, 30)
	var lob1 := rig_orig.political_actions.lobby_policy(1, first_rid, "grain_tariff", false, 20)
	rig_orig.notables_sim.step_days(3)
	_check(bool(np0["ok"]) and bool(np1["ok"]) and bool(lob0["ok"]) and bool(lob1["ok"]),
		"step4a.notables_politics_2p")

	# [PROG] ProgressionWorld: weapon skills, faction ranks, council vote, companion, real Chronicle property deed
	var fac_keys: Array = (prog_bind.get("factions", {}) as Dictionary).get("faction_keys", [])
	var comp_ids: Array = (prog_bind.get("companions", {}) as Dictionary).get("bound_ids", [])
	var bldg_ids: Array = (prog_bind.get("properties", {}) as Dictionary).get("building_ids", [])
	var real_fac := String(fac_keys[0])
	var real_comp := String(comp_ids[0])
	var real_bldg := int(bldg_ids[0])
	rig_orig.progression.property_deeds.adjust_coin(0, 5000)
	rig_orig.progression.property_deeds.adjust_coin(1, 2000)
	for _wk in 25:
		rig_orig.progression.execute_command(_cmd(0, &"record_weapon_use", {
			"weapon": "wpn.blade.arming", "action": "kill", "opts": {"target_kind": "live_foe", "threat_mult": 1.5},
		}, 100 + _wk))
	for _wk1 in 12:
		rig_orig.progression.execute_command(_cmd(1, &"record_weapon_use", {
			"weapon": "wpn.short.dagger", "action": "hit", "opts": {"target_kind": "live_foe", "threat_mult": 1.2},
		}, 200 + _wk1))
	for _di in 14:
		rig_orig.progression.dispatch_deed(0, real_fac, "defend_town", city_id, 1.0)
	rig_orig.progression.execute_command(_cmd(0, &"join_faction", {"faction": real_fac}, 301))
	rig_orig.progression.execute_command(_cmd(0, &"promote_rank", {"faction": real_fac, "step_all": true}, 302))
	rig_orig.progression.execute_command(_cmd(0, &"propose_motion", {"faction": real_fac, "motion_kind": "lower_tariff"}, 303))
	rig_orig.progression.execute_command(_cmd(0, &"recruit_companion", {"companion_id": real_comp}, 304))
	rig_orig.progression.execute_command(_cmd(0, &"set_directive", {"directive": "hold", "companion_id": real_comp}, 305))
	var bldg_mut: Dictionary = rig_orig.progression.property_deeds.properties[real_bldg]
	bldg_mut["owner_slot"] = -1
	bldg_mut["npc_owner_id"] = 0
	bldg_mut["available_for_sale"] = true
	bldg_mut["condition"] = "new"
	bldg_mut["min_standing"] = 0
	var pbuy := rig_orig.progression.execute_command(_cmd(0, &"purchase_property", {"building_id": real_bldg}, 306))
	var fdef: Dictionary = rig_orig.progression.faction_ledger.factions[real_fac]
	var m_open := ""
	for mk in (fdef.get("motions", {}) as Dictionary).keys():
		if String(((fdef["motions"] as Dictionary)[mk] as Dictionary).get("status", "")) == "open":
			m_open = String(mk)
			break
	if m_open != "":
		rig_orig.progression.execute_command(_cmd(0, &"cast_council_vote", {"faction": real_fac, "motion_id": m_open, "vote": "aye"}, 307))
		rig_orig.progression.faction_ledger.resolve_council_vote(real_fac, m_open, rig_orig.progression.current_tick)
	_check(
		bool(pbuy.get("ok", false)) and int(rig_orig.progression.property_deeds.get_property(real_bldg)["owner_slot"]) == 0
		and rig_orig.progression.slot_hash(0) != rig_orig.progression.slot_hash(1),
		"step5.progression_2p_skills_property_council"
	)

	# [CRIM + LDGR] CcSession: SimpleCraftSim forging/cooking + Trial + Bounty + Disguise + Underworld Fence
	var cc_notables: Array = cc_bind.get("notables", [])
	var judge_notable: Dictionary = cc_notables[0] if cc_notables.size() >= 1 else {}
	var witness_notable: Dictionary = cc_notables[1] if cc_notables.size() >= 2 else judge_notable
	var judge_spec := CcSession.make_judge_from_chronicle(judge_notable, "hearthfolk")
	var witness_spec := CcSession.make_witness_from_chronicle(witness_notable, 0, 235, 0, 1.0)
	var obs_spec := CcSession.make_observer_from_chronicle(witness_notable, {
		"role": "merchant", "faction": "crown_watch", "rank": 2,
		"distance_m": 2.0, "familiarity": 0.90, "is_eyewitness": true,
		"settlement_id": city_id,
	})
	# Slot 0 SimpleCraft forge + crime trial + bounty payment + disguise blown + fence
	rig_orig.cc.execute_command(_cmd(0, &"craft", {
		"recipe": "wpn.blade.arming", "material_id": "ferrous.steel",
		"station_id": "st.forge", "heat_source_id": "hs.charcoal",
		"quench_id": "oil", "temper_id": "straw", "target_strikes": 3,
	}, 401))
	rig_orig.cc.execute_command(_cmd(0, &"forge_step", {"dt_s": 7.5, "action": "heat"}, 402))
	rig_orig.cc.execute_command(_cmd(0, &"forge_strike", {"gauge_pos_override": 0.50}, 403))
	rig_orig.cc.execute_command(_cmd(0, &"forge_strike", {"gauge_pos_override": 0.51}, 404))
	rig_orig.cc.execute_command(_cmd(0, &"forge_strike", {"gauge_pos_override": 0.49}, 405))
	rig_orig.cc.execute_command(_cmd(0, &"forge_quench", {}, 406))
	rig_orig.cc.trials.record_crime(0, {
		"deed_kind": "Theft", "faction_id": "crown_watch", "hops": 0,
		"confidence": 235, "bounty_delta": 120,
		"witness_ids": [int(witness_spec["witness_id"])], "tick": rig_orig.cc.current_tick,
	})
	rig_orig.cc.execute_command(_cmd(0, &"trial_begin", {
		"jurisdiction": "crown_watch", "judge": judge_spec, "witnesses": [witness_spec],
		"evidence": [{"item_id": "stolen_seal", "label": "Stolen Seal", "weight": 10.0}],
		"arrest_mode": "surrender",
	}, 407))
	rig_orig.cc.execute_command(_cmd(0, &"trial_plea", {"verb": "plead_guilty", "args": {}}, 408))
	rig_orig.cc.execute_command(_cmd(0, &"trial_resolve", {}, 409))
	rig_orig.cc.trials.record_crime(0, {"deed_kind": "Theft", "faction_id": "crown_watch", "hops": 0, "confidence": 200, "bounty_delta": 40, "tick": rig_orig.cc.current_tick})
	rig_orig.cc.execute_command(_cmd(0, &"pay", {"to": "bounty", "amount": 40, "jurisdiction": "crown_watch"}, 410))
	rig_orig.cc.disguise.set_wanted_profile(0, true, 160, 0.65, 0, [int(witness_spec["witness_id"])], city_id, rig_orig.cc.current_tick)
	rig_orig.cc.execute_command(_cmd(0, &"disguise_equip", {"garb_faction": "crown_watch", "garb_role": "guard", "hood_mask_cover": 0.45, "integrity": 0.85}, 411))
	rig_orig.cc.execute_command(_cmd(0, &"disguise_check", {"observer": obs_spec}, 412))
	rig_orig.cc.underworld.register_item(0, {"item_id": "fence_gem", "name": "Stolen Garnet", "base_value_cp": 160, "stolen": true})
	rig_orig.cc.execute_command(_cmd(0, &"fence_sell", {"syndicate_id": "thieves_guild", "item_id": "fence_gem"}, 413))
	# Slot 1 SimpleCraft stew + underworld contract
	rig_orig.cc.execute_command(_cmd(1, &"craft", {
		"recipe": "cook:dish.stew", "method_id": "cook.boil",
		"station_id": "st.kitchen", "heat_source_id": "hs.wood_fire",
		"eater_culture": "hearthfolk",
		"ingredients": [{"id": "meat.game", "share": 0.6}, {"id": "root_veg", "share": 0.4}],
	}, 420))
	rig_orig.cc.execute_command(_cmd(1, &"cook_step", {"dt_s": 13.0, "heat_level": 0.65}, 421))
	rig_orig.cc.execute_command(_cmd(1, &"cook_stir", {}, 422))
	rig_orig.cc.execute_command(_cmd(1, &"cook_pull", {}, 423))
	rig_orig.cc.execute_command(_cmd(1, &"underworld_contract_accept", {"syndicate_id": "thieves_guild", "title": "Lift Harbour Manifest", "reward_cp": 95, "standing_gain": 12}, 424))
	_check(
		(rig_orig.cc.craft.completed_forges_by_slot[0] as Array).size() == 1
		and (rig_orig.cc.craft.completed_cooks_by_slot[1] as Array).size() == 1
		and rig_orig.cc.slot_hash(0) != rig_orig.cc.slot_hash(1),
		"step5.crime_and_simple_craft_2p"
	)

	# [TRVL + ECON + WARB + RSCH + WorldSilhouettes] M8Session across both slots
	rig_orig.m8.travel.slots[0]["settlement_id"] = city_id
	rig_orig.m8.travel.slots[0]["coin"] = 1400
	rig_orig.m8.travel.slots[0]["display_name"] = "Alden"
	rig_orig.m8.travel.slots[1]["settlement_id"] = castle_id
	rig_orig.m8.travel.slots[1]["coin"] = 1200
	rig_orig.m8.travel.slots[1]["display_name"] = "Bryn"
	var m8_acq := rig_orig.m8.execute_command(_cmd(0, &"mount_acquire", {"breed": "road_courser", "name": "Ashwind"}, 501))
	var m8_mid := int(m8_acq.get("mount_id", 0))
	rig_orig.m8.execute_command(_cmd(0, &"mount_up", {"mount_id": m8_mid}, 502))
	rig_orig.m8.travel.load_saddlebag(0, m8_mid, "iron_ingot", 20.0)
	rig_orig.gs.notice_feed.push_event(0, "Famine", {"settlement_id": castle_id, "tick": rig_orig.m8.travel.sim_tick, "text": "Grain stores ran thin in the castle ward."})
	var ft := rig_orig.m8.execute_command(_cmd(0, &"travel_to", {"place": castle_id, "escort_strength": 12, "force_encounter_kind": "bandit_ambush"}, 503))
	# Warband battle (WARB)
	var wb := rig_orig.m8.battle.create_battle(0, castle_id, 18, 18, "braced_spears")
	var wb_res := rig_orig.m8.execute_command(_cmd(0, &"warband_resolve", {"battle_id": int(wb["battle_id"]), "order": "FLANK", "max_rounds": 8}, 504))
	# Banking (ECON) across both slots + Siege wall breach + RSCH sparse overrides
	var branches: Array[int] = []
	for bsid: int in WorldSilhouettes.sorted_int_keys(rig_orig.m8.world.settlements):
		if bool((rig_orig.m8.world.settlements[bsid] as Dictionary).get("has_counting_house", false)):
			branches.append(bsid)
	var br0 := branches[0]
	var br1 := branches[1]
	rig_orig.m8.execute_command(_cmd(0, &"bank_deposit", {"branch_id": br0, "amount": 400}, 505))
	var loc_r := rig_orig.m8.execute_command(_cmd(0, &"bank_issue_loc", {"branch_id": br0, "face_value": 150, "from_deposit": true}, 506))
	rig_orig.m8.execute_command(_cmd(0, &"bank_redeem_loc", {"branch_id": br1, "loc_id": int(loc_r["loc_id"])}, 507))
	rig_orig.m8.execute_command(_cmd(0, &"bank_loan", {"branch_id": br0, "principal": 200, "term_days": 5}, 508))
	rig_orig.m8.execute_command(_cmd(1, &"bank_deposit", {"branch_id": br1, "amount": 250}, 509))
	rig_orig.m8.execute_command(_cmd(1, &"mount_acquire", {"breed": "pack_mule", "name": "Bramble"}, 510))
	rig_orig.m8.execute_command(_cmd(0, &"siege_start", {"settlement_id": castle_id, "engine": "trebuchet"}, 511))
	for _vi in 12:
		var bb := rig_orig.m8.execute_command(_cmd(0, &"siege_bombard", {"settlement_id": castle_id, "section_id": "north_wall", "engine": "trebuchet", "volleys": 2}, 512))
		if bool(bb.get("wall_breached", false)):
			break
	rig_orig.m8.step_regional_schedules(rig_orig.m8.travel.sim_tick + 30)
	# Sync derived WorldSilhouettes with current live Chronicle + fortifications before save
	rig_orig.m8.world.refresh_from_chronicle(rig_orig.gs.chronicle)
	rig_orig.m8.civic.apply_fortifications_to_world()
	_check(
		bool(ft.get("ok", false)) and bool(wb_res.get("ok", false))
		and bool((rig_orig.m8.world.silhouettes[castle_id] as Dictionary).get("wall_breached", false))
		and (rig_orig.m8.schedules.to_save_dict()["actor_override"] as Dictionary).size() > 0,
		"step6.m8_travel_econ_warb_rsch_2p"
	)

	# Sync ItemLedger's world clock to Chronicle tick so both original & reloaded sessions agree on forward continuation
	var save_ctick := int(rig_orig.gs.chronicle.call(&"get_tick"))
	rig_orig.item_ledger.current_tick = save_ctick
	rig_orig.item_ledger.current_year = 200 + int(save_ctick / 518400)

	# ---- Save via AutosaveManager -> Real Format-3 `.rlmsav` on disk ----
	var mgr := AutosaveManager.new(rig_orig.prefs, saves_root, true)
	mgr.request_autosave(AutosaveManager.TRIGGER_SLEEP, {"session": rig_orig.gs, "wallclock_unix": DET_WALLCLOCK})
	mgr.request_autosave(AutosaveManager.TRIGGER_QUEST_COMPLETE, {"session": rig_orig.gs, "wallclock_unix": DET_WALLCLOCK})
	mgr.request_autosave(AutosaveManager.TRIGGER_DEED_MAJOR, {"session": rig_orig.gs, "label": "all_16_chunks_e2e", "wallclock_unix": DET_WALLCLOCK})

	var pre_hashes := rig_orig.collect_state_hashes()
	var sv0 := mgr.flush_pending(rig_orig.gs)
	var save_path := String(sv0.get("path", ""))
	_check(
		bool(sv0.get("ok", false)) and bool(sv0.get("saved", false))
		and save_path.ends_with("autosave_0.rlmsav")
		and int(sv0.get("coalesced_count", 0)) == 3
		and int(sv0.get("serial", 0)) == 1,
		"save.autosave0_written_coalesced",
		"path=%s serial=%d" % [save_path.get_file(), int(sv0.get("serial", 0))]
	)

	# Debounce proof right after save #1: trigger within 60s min_gap_s -> deferred!
	mgr.advance_clock(20.0)
	mgr.request_autosave(AutosaveManager.TRIGGER_MANUAL_QUICK, {"session": rig_orig.gs})
	var def_gap := mgr.flush_pending(rig_orig.gs)
	_check(
		bool(def_gap.get("ok", false)) and not bool(def_gap.get("saved", true))
		and bool(def_gap.get("deferred", false)) and String(def_gap.get("reason", "")) == "min_gap",
		"save.min_gap_defers_manual_quick"
	)

	# Also verify per-slot combat blocker defers even after min_gap_s elapses!
	mgr.advance_clock(45.0) # total 65s >= 60s
	mgr.set_slot_blocked(0, AutosaveManager.BLOCK_COMBAT, true)
	var def_blk := mgr.flush_pending(rig_orig.gs)
	_check(
		bool(def_blk.get("ok", false)) and not bool(def_blk.get("saved", true))
		and bool(def_blk.get("deferred", false)) and String(def_blk.get("reason", "")) == "slot_blocked",
		"save.slot_blocker_defers_flush"
	)
	mgr.clear_slot_blockers(0)
	var sv_quick := mgr.flush_pending(rig_orig.gs, {"wallclock_unix": DET_WALLCLOCK})
	_check(
		bool(sv_quick.get("ok", false)) and bool(sv_quick.get("saved", false))
		and String(sv_quick.get("path", "")).ends_with("quick.rlmsav")
		and int(sv_quick.get("save_kind", -1)) == SaveGame.SAVE_KIND_QUICK,
		"save.deferred_quick_flushed_after_clear"
	)

	# Optional export copy if --keep-save=<path> was requested
	if keep_save_path != "":
		var raw_bytes := FileAccess.get_file_as_bytes(save_path)
		SaveGame.atomic_write(keep_save_path, raw_bytes, false)

	# ---- Validate Format-3 `.rlmsav` with BOTH GDScript SaveGame AND Python envelope.py ----
	var val_gd := SaveGame.validate_file(save_path)
	var env: Dictionary = val_gd.get("envelope", {})
	var ctags: Dictionary = env.get("chunks_by_tag", {})
	var missing_game: Array[String] = []
	for gt: String in EXPECTED_GAME_CHUNKS:
		if not ctags.has(gt):
			missing_game.append(gt)
	var missing_chron: Array[String] = []
	for ct: String in EXPECTED_CHRONICLE_CHUNKS:
		if not ctags.has(ct):
			missing_chron.append(ct)

	# Inspect internal structure of key composite chunks
	var bubl_secs: Dictionary = (ctags.get("BUBL", {}) as Dictionary).get("decoded_sections", {})
	var ldgr_s0: Dictionary = ((ctags.get("LDGR", {}) as Dictionary).get("decoded_sections", {}) as Dictionary).get("0", {})
	var plyr_s0: Dictionary = ((ctags.get("PLYR", {}) as Dictionary).get("decoded_sections", {}) as Dictionary).get("0", {})
	var qdir_sh: Dictionary = ((ctags.get("QDIR", {}) as Dictionary).get("decoded_sections", {}) as Dictionary).get("255", {})
	var econ_sh: Dictionary = ((ctags.get("ECON", {}) as Dictionary).get("decoded_sections", {}) as Dictionary).get("255", {})
	var voxd_json: Dictionary = (ctags.get("VOXD", {}) as Dictionary).get("json", {})
	var rsch_inner: Dictionary = ((ctags.get("RSCH", {}) as Dictionary).get("json", {}) as Dictionary).get("m8_rsch", {})
	var rsch_keys := rsch_inner.keys()
	rsch_keys.sort()

	_check(
		bool(val_gd.get("ok", false)) and not bool(env.get("legacy", true))
		and missing_game.is_empty() and missing_chron.is_empty()
		and not ctags.has("WSIL") and not ctags.has("SILH"),
		"validate.gdscript_all_16_chunk_groups",
		"chron=%d game=%d total=%d missing_game=%s missing_chron=%s" % [
			EXPECTED_CHRONICLE_CHUNKS.size(), EXPECTED_GAME_CHUNKS.size(),
			(env.get("chunks", []) as Array).size(), str(missing_game), str(missing_chron),
		]
	)
	_check(
		bubl_secs.has("MNST") and bubl_secs.has("STLH")
		and ldgr_s0.has("item_ledger") and ldgr_s0.has("craft_sessions")
		and plyr_s0.has("notice_feed") and plyr_s0.has("client_prefs") and plyr_s0.has("swim")
		and plyr_s0.has("needs") and plyr_s0.has("quest_log") and plyr_s0.has("valley_plyr")
		and qdir_sh.has("quest_director") and qdir_sh.has("beat_engine") and qdir_sh.has("density_director")
		and econ_sh.has("m8_econ") and econ_sh.has("valley_econ")
		and not RealmRng.canonical_json(voxd_json).contains("base_voxel_b64")
		and rsch_keys == ["actor_override", "last_tick", "schema_version"],
		"validate.chunk_internal_contracts",
		"BUBL=[MNST,STLH] LDGR=[item_ledger,craft_sessions] PLYR=6subs QDIR=3subs ECON=2subs VOXD=deltas_only RSCH=minimal"
	)

	# External Python oracle validation: tools/save_audit/envelope.py validate
	var repo_root := ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	var env_py := repo_root.path_join("tools/save_audit/envelope.py")
	var py_out: Array = []
	var py_rc := OS.execute("python", [env_py, "validate", save_path], py_out, true)
	var py_txt := "\n".join(py_out)
	var py_all_tags := py_txt.contains("OK")
	for gt: String in EXPECTED_GAME_CHUNKS:
		if not py_txt.contains(gt + "v1"):
			py_all_tags = false
	_check(py_rc == 0 and py_all_tags, "validate.python_envelope_oracle_ok", py_txt.strip_edges().replace("\n", " | "))

	# ---- Load into a BRAND-NEW GameSession & Verify EXACT Equality Across ALL Subsystems & BOTH Slots ----
	var rig_loaded := _FullWorldRig.new(0, "fresh_unloaded", shared_data, prefs_dir)
	rig_loaded.register_all_subsystems()
	var ld_res := mgr.load_save_file(rig_loaded.gs, save_path)
	var sync_res := rig_loaded.post_load_sync(city_id)
	_check(bool(ld_res.get("ok", false)) and bool(sync_res.get("ok", false)),
		"reload.fresh_gamesession_loaded_and_synced", String(ld_res.get("error", "")))

	var post_hashes := rig_loaded.collect_state_hashes()
	var mismatched: Array[String] = []
	var hkeys := pre_hashes.keys()
	hkeys.sort()
	for hk: String in hkeys:
		if pre_hashes[hk] != post_hashes.get(hk, null):
			mismatched.append("%s(%s!=%s)" % [hk, str(pre_hashes[hk]).substr(0, 12), str(post_hashes.get(hk, null)).substr(0, 12)])
	_check(
		mismatched.is_empty()
		and rig_loaded.sg.volume.get_voxel(15, 5, 36) == DigMine.VOX_AIR
		and rig_loaded.item_ledger.get_item(0, forged_id) != null
		and rig_loaded.item_ledger.get_item(0, forged_id).display_name == "Dawnbreaker"
		and bool((rig_loaded.m8.world.silhouettes[castle_id] as Dictionary).get("wall_breached", false)),
		"reload.exact_state_equality_all_subsystems_2p",
		"verified %d subsystem/slot hashes; mismatches=%s" % [hkeys.size(), "NONE" if mismatched.is_empty() else ", ".join(mismatched)]
	)

	# ---- Bit-Identical Forward Continuation (+N ticks/days in BOTH Original and Reloaded Sessions!) ----
	_step_rig_forward(rig_orig, 600)
	_step_rig_forward(rig_loaded, 600)
	var fwd_orig := rig_orig.collect_state_hashes()
	var fwd_loaded := rig_loaded.collect_state_hashes()
	var fwd_diff: Array[String] = []
	var any_changed := false
	for hk: String in hkeys:
		if fwd_orig[hk] != pre_hashes[hk]:
			any_changed = true
		if fwd_orig[hk] != fwd_loaded.get(hk, null):
			fwd_diff.append("%s(%s!=%s)" % [hk, str(fwd_orig[hk]).substr(0, 12), str(fwd_loaded.get(hk, null)).substr(0, 12)])
	_check(
		any_changed and fwd_diff.is_empty(),
		"forward.bit_identical_continuation_all_subsystems",
		"checked %d hashes; tick=%d; diffs=%s" % [
			hkeys.size(), int(fwd_loaded["chronicle_tick"]),
			"NONE" if fwd_diff.is_empty() else ", ".join(fwd_diff),
		]
	)

	# ---- Rotating Ring (autosave_0 -> autosave_1 -> autosave_2 -> rotates onto autosave_0 with .bak!) ----
	# Advance time past min_gap_s for each ring rotation; save #2 -> autosave_1, save #3 -> autosave_2, save #4 -> autosave_0 (creates autosave_0.rlmsav.bak!)
	mgr.advance_clock(65.0)
	mgr.request_autosave(AutosaveManager.TRIGGER_TRAVEL, {"session": rig_orig.gs, "label": "ring_1", "wallclock_unix": DET_WALLCLOCK})
	var r1 := mgr.flush_pending(rig_orig.gs)
	mgr.advance_clock(65.0)
	mgr.request_autosave(AutosaveManager.TRIGGER_DUNGEON_ENTRY, {"session": rig_orig.gs, "label": "ring_2", "wallclock_unix": DET_WALLCLOCK})
	var r2 := mgr.flush_pending(rig_orig.gs)

	# Step rig_orig forward 1 more day BEFORE overwriting autosave_0 so autosave_0 != autosave_0.bak!
	var hash_of_orig_a0 := String(pre_hashes["chronicle_hash"])
	_step_rig_forward(rig_orig, 700)
	var hash_after_extra_step := String(rig_orig.gs.chronicle.call(&"state_hash"))
	mgr.advance_clock(65.0)
	mgr.request_autosave(AutosaveManager.TRIGGER_SCENE_CHANGE, {"session": rig_orig.gs, "label": "ring_wrap_0", "wallclock_unix": DET_WALLCLOCK})
	var r3 := mgr.flush_pending(rig_orig.gs)

	var a0_path := String(r3.get("path", ""))
	var a0_bak := a0_path + SaveGame.BAK_SUFFIX
	_check(
		String(r1.get("path", "")).ends_with("autosave_1.rlmsav")
		and String(r2.get("path", "")).ends_with("autosave_2.rlmsav")
		and a0_path.ends_with("autosave_0.rlmsav")
		and FileAccess.file_exists(a0_bak)
		and hash_after_extra_step != hash_of_orig_a0,
		"ring.rotates_0_1_2_wrap0_with_bak",
		"serials=[%d,%d,%d] bak_exists=%s" % [int(r1["serial"]), int(r2["serial"]), int(r3["serial"]), str(FileAccess.file_exists(a0_bak))]
	)

	# ---- `.bak` Corruption Recovery Proof (bit-flip primary autosave_0.rlmsav!) ----
	var orig_a0_bytes := FileAccess.get_file_as_bytes(a0_path)
	var corrupt_bytes := orig_a0_bytes.duplicate()
	corrupt_bytes[corrupt_bytes.size() - 48] = corrupt_bytes[corrupt_bytes.size() - 48] ^ 0xFF
	var cf := FileAccess.open(a0_path, FileAccess.WRITE)
	cf.store_buffer(corrupt_bytes)
	cf.flush()
	cf.close()

	var bad_gd := SaveGame.validate_file(a0_path)
	var py_bad_out: Array = []
	var py_bad_rc := OS.execute("python", [env_py, "validate", a0_path], py_bad_out, true)
	_check(not bool(bad_gd["ok"]) and py_bad_rc != 0,
		"bak.corrupt_primary_rejected_by_gd_and_python",
		"gd_code=%s py_rc=%d" % [String(bad_gd["code"]), py_bad_rc])

	var rig_bak := _FullWorldRig.new(0, "fresh_bak", shared_data, prefs_dir)
	rig_bak.register_all_subsystems()
	var rec_load := mgr.load_save_file(rig_bak.gs, a0_path)
	var rec_sync := rig_bak.post_load_sync(city_id)
	var bak_hashes := rig_bak.collect_state_hashes()
	_check(
		bool(rec_load.get("ok", false)) and bool(rec_load.get("recovered_from_backup", false))
		and bool(rec_sync.get("ok", false))
		and bak_hashes == pre_hashes,
		"bak.recovered_exact_pre_overwrite_state_all_16_chunks",
		"primary_code=%s chron=%s" % [String(rec_load.get("primary_code", "")), String(bak_hashes["chronicle_hash"])]
	)

	# Also verify damaged slot in rotating ring is preferentially overwritten next!
	var next_pick := mgr.pick_autosave_target(WORLD_ID)
	_check(
		bool(next_pick["ok"]) and int(next_pick["ring_index"]) == 0 and String(next_pick["reason"]) == "damaged_slot",
		"ring.prefers_damaged_slot_over_healthy"
	)

	_record("pre_save_hashes", pre_hashes)
	_record("post_load_hashes", post_hashes)
	_record("forward_cont_hashes", fwd_loaded)
	_record("bak_recovery_chron_hash", String(bak_hashes["chronicle_hash"]))
	_record("chunk_tags", env.get("chunks", []).map(func(c: Dictionary) -> String: return String(c["tag"])))


func _step_rig_forward(rig: _FullWorldRig, base_seq: int) -> void:
	# 1. Chronicle + M8 compression (+2 days = 2880 ticks) + RegionSchedules + Bank days
	rig.m8.execute_command(_cmd(0, &"request_compression", {"factor": 60.0, "days": 2}, base_seq + 1))
	rig.m8.civic.advance_bank_days(3)
	rig.m8.step_regional_schedules(rig.m8.travel.sim_tick + 60)
	rig.m8.world.refresh_from_chronicle(rig.gs.chronicle)
	rig.m8.civic.apply_fortifications_to_world()

	# 2. NeedsSim wet_cold steps on both slots
	for _i in 5:
		rig.needs.tick_slot(0, 0.5, {"in_water": false, "rain": 0.4, "ambient_temp_c": 8.0})
		rig.needs.tick_slot(1, 0.5, {"in_water": true, "submersion": 0.8, "ambient_temp_c": 6.0})

	# 3. SituationDensityDirector + LairSim + SgSession + NotablesV2Sim + ProgressionWorld + CcSession
	for _d in 5:
		rig.density_director.step_day()
	rig.lair_sim.step_days(5)
	rig.sg.step_ticks(6)
	rig.notables_sim.step_days(5)
	rig.progression.advance_ticks(1440)
	rig.cc.advance_ticks(1440)


# ==============================================================================
# 4. Ironman Mode (`combat.permadeath == true`) + Fatal Permadeath Close-Out
# ==============================================================================

func _test_ironman_permadeath_lifecycle(saves_root: String, prefs_dir: String) -> void:
	print("-- 4. Ironman Mode (combat.permadeath == true) & Fatal Permadeath Purge --")
	var host_prefs := ClientPrefsStore.new(true, "", prefs_dir)
	var mgr := AutosaveManager.new(host_prefs, saves_root, true)

	var im_gs := GameSession.new(WORLD_SEED ^ 0x1337, IRONMAN_WORLD_ID, true)
	im_gs.set_threads(2)
	var cw := im_gs.create_world(WORLD_SEED ^ 0x1337, "old_empire", {"combat.permadeath": true, "world.size": "small"})
	_check(bool(cw.get("ok", false)) and im_gs.ironman and AutosaveManager.is_ironman_session(im_gs),
		"ironman.session_created_with_permadeath")
	im_gs.join_slot(20001, 0, 0)
	im_gs.join_slot(20002, 0, 1)

	# Manual & quicksave MUST be rejected while ironman is active
	var rej_man := mgr.save_manual(im_gs, 0, "cheat_slot")
	var rej_qk := mgr.save_quicksave(im_gs, "cheat_quick")
	var rej_req := mgr.request_autosave(AutosaveManager.TRIGGER_MANUAL_QUICK, {"session": im_gs})
	_check(
		not bool(rej_man["ok"]) and String(rej_man["code"]) == "ironman"
		and not bool(rej_qk["ok"]) and String(rej_qk["code"]) == "ironman"
		and not bool(rej_req["ok"]) and String(rej_req["code"]) == "ironman",
		"ironman.rejects_manual_and_quicksave"
	)

	# Even if host disables sleep autosave in prefs, ironman STILL saves on every trigger!
	host_prefs.set_host_pref("save.autosave_on_sleep", false)
	mgr.request_autosave(AutosaveManager.TRIGGER_SLEEP, {"session": im_gs, "wallclock_unix": DET_WALLCLOCK})
	var im_sv1 := mgr.flush_pending(im_gs)
	var im_path := String(im_sv1.get("path", ""))
	var im_val := SaveGame.validate_file(im_path)
	var im_hdr: Dictionary = (im_val.get("envelope", {}) as Dictionary).get("header", {})

	var repo_root := ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	var env_py := repo_root.path_join("tools/save_audit/envelope.py")
	var py_out: Array = []
	var py_rc := OS.execute("python", [env_py, "validate", im_path], py_out, true)
	_check(
		bool(im_sv1.get("ok", false)) and bool(im_sv1.get("saved", false))
		and im_path.ends_with("ironman_%s.rlmsav" % IRONMAN_WORLD_ID)
		and int(im_hdr.get("ironman", 0)) == 1
		and int(im_hdr.get("save_kind", -1)) == SaveGame.SAVE_KIND_IRONMAN
		and py_rc == 0,
		"ironman.single_authoritative_slot_valid",
		"file=%s py_rc=%d" % [im_path.get_file(), py_rc]
	)
	host_prefs.reset_host()

	# Second ironman write creates .bak and NEVER creates autosave_0.rlmsav
	im_gs.chronicle.call(&"advance_days", 2)
	mgr.advance_clock(65.0)
	mgr.request_autosave(AutosaveManager.TRIGGER_TRAVEL, {"session": im_gs, "wallclock_unix": DET_WALLCLOCK})
	var im_sv2 := mgr.flush_pending(im_gs)
	var im_wdir := String(mgr.resolve_world_dir(IRONMAN_WORLD_ID)["path"])
	var im_saves := SaveGame.list_saves(im_wdir, true)
	_check(
		bool(im_sv2.get("ok", false)) and im_saves.size() == 1
		and String(im_saves[0]).ends_with("ironman_%s.rlmsav" % IRONMAN_WORLD_ID)
		and FileAccess.file_exists(im_path + SaveGame.BAK_SUFFIX),
		"ironman.single_slot_with_bak_no_ring"
	)

	# Fatal permadeath close-out (archive_chronicle = true): archives to .closed.rlmarch & purges playable .rlmsav + .bak
	var death_res := mgr.on_player_death_ironman(IRONMAN_WORLD_ID, true, "slain_in_vault")
	var ar_path := String(death_res.get("archive_path", ""))
	var ar_check := SaveGame.validate_file(ar_path)
	var im_reload_gs := GameSession.new(0, "", true)
	var blocked_load := mgr.load_latest_good(im_reload_gs, IRONMAN_WORLD_ID)
	mgr.advance_clock(65.0)
	mgr.request_autosave(AutosaveManager.TRIGGER_EXIT, {"session": im_gs})
	var blocked_save := mgr.flush_pending(im_gs)
	_check(
		bool(death_res.get("ok", false)) and bool(death_res.get("archived", false))
		and not FileAccess.file_exists(im_path)
		and not FileAccess.file_exists(im_path + SaveGame.BAK_SUFFIX)
		and SaveGame.list_saves(im_wdir, true).is_empty()
		and bool(ar_check.get("ok", false))
		and mgr.is_ironman_closed(IRONMAN_WORLD_ID)
		and not bool(blocked_load.get("ok", true)) and String(blocked_load.get("code", "")) == "ironman_closed"
		and not bool(blocked_save.get("ok", true)) and String(blocked_save.get("code", "")) == "ironman_closed",
		"ironman.permadeath_archives_and_purges_playable_saves",
		"deleted=%s archive=%s" % [str(death_res["deleted_files"]), ar_path.get_file()]
	)

	# Permadeath pure-delete mode (archive_chronicle = false): zero files remain
	var im_del_gs := GameSession.new(WORLD_SEED ^ 0x2448, IRONMAN_DEL_WORLD_ID, false)
	im_del_gs.ironman = true
	im_del_gs.join_slot(20010, 0, 0)
	var mgr2 := AutosaveManager.new(host_prefs, saves_root, true)
	var ex_sv := mgr2.save_on_exit(im_del_gs, "ironman_exit", {"wallclock_unix": DET_WALLCLOCK})
	var del_res := mgr2.on_player_death_ironman(IRONMAN_DEL_WORLD_ID, false, "permadeath_delete")
	var del_dir := String(mgr2.resolve_world_dir(IRONMAN_DEL_WORLD_ID)["path"])
	_check(
		bool(ex_sv.get("ok", false)) and bool(del_res.get("ok", false)) and not bool(del_res.get("archived", true))
		and DirAccess.get_files_at(del_dir).is_empty(),
		"ironman.permadeath_full_purge_mode"
	)

	_record("ironman_archived_chron_hash", String(im_gs.chronicle.call(&"state_hash")))


# ==============================================================================
# 5. Static Hygiene Scan on Owned Files (0 Singletons, 0 Raw RNG, 0 var_to_bytes)
# ==============================================================================

func _test_static_hygiene() -> void:
	print("-- 5. Static Hygiene (0 player singletons, 0 raw RNG, 0 var_to_bytes) --")
	var sing_patterns := [
		r'static var (the_)?player\b',
		r'static var (local_)?(player|controller)s?\s*[:=]',
		r'static var player_\w+',
		r'/root/(Player|player)',
		r'get_node(_or_null)?\("(%|\.\./)*Player"\)',
		r'get_first_node_in_group\(&?"player"\)',
		r'add_to_group\(&?"player"\)',
		r'Engine\.(register|get)_singleton\(&?"Player',
		r'\b(is_local_player|local_player)\b',
	]
	var sing_rxs: Array[RegEx] = []
	for p: String in sing_patterns:
		var r := RegEx.new()
		r.compile(p)
		sing_rxs.append(r)
	var rng_rx := RegEx.new()
	rng_rx.compile(r'\b(randf|randi|randf_range|randi_range|randomize|RandomNumberGenerator)\b')
	var vtb_rx := RegEx.new()
	vtb_rx.compile(r'\b(var_to_bytes|bytes_to_var|store_var|get_var)\s*\(')

	var hits: Array[String] = []
	for fp: String in ["res://core/autosave_manager.gd"]:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for i in lines.size():
			var ln := lines[i]
			if ln.strip_edges().begins_with("#"):
				continue
			for r: RegEx in sing_rxs:
				if r.search(ln):
					hits.append("%s:%d(singleton)" % [fp, i + 1])
			if rng_rx.search(ln):
				hits.append("%s:%d(raw_rng)" % [fp, i + 1])
			if vtb_rx.search(ln):
				hits.append("%s:%d(var_to_bytes)" % [fp, i + 1])
	_check(hits.is_empty(), "hygiene.autosave_manager_clean", "hits=%d" % hits.size())
