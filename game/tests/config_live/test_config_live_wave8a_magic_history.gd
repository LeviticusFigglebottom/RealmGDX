extends SceneTree
## Wave 8A Headless Config-Reach Proof Suite: Magic, Chronicle, History & Start Season.
##
## Proves all 13 Wave 8A live runtime config knobs visibly and deterministically change
## runtime outputs across non-default values, while preserving 100% backward compatibility
## at default values, lossless persistence, and zero orphan nodes leaked.
##
## Run headless (never --quit):
##   Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://tests/config_live/test_config_live_wave8a_magic_history.gd

const U := preload("res://people/tests/t_util.gd")
const M9Bridge := preload("res://magic/valley_m9_spell_bridge.gd")
const MagicRig := preload("res://scenes/valley/tests/valley_magic_rig.gd")
const JournalChronicleModelT := preload("res://ui/models/journal_chronicle_model.gd")
const UiStringsT := preload("res://ui/strings/ui_strings.gd")

const WAVE8A_KEYS: Array[String] = [
	"chronicle.importance_threshold",
	"history.chronicler_bias",
	"history.snapshot_interval_years",
	"history.era_min_years",
	"magic.prevalence",
	"magic.wild_surges",
	"magic.learning_speed",
	"magic.lore_density",
	"magic.guild_politics",
	"magic.witch_hunts",
	"magic.ley_density",
	"magic.npc_cast_budget",
	"time.start_season",
]


class _MockChronicleSession extends RefCounted:
	var config_overrides: Dictionary = {}
	var active_settlement_id: int = 101
	var chronicle: Object = null
	var notice_feed: NoticeFeed = null
	var _cultures: Dictionary = {101: "hearthfolk", 102: "hearthfolk", 205: "saltmarch"}
	var _annals: Array[Dictionary] = []

	func _init(p_overrides: Dictionary) -> void:
		config_overrides = p_overrides.duplicate(true)
		chronicle = RefCounted.new()
		notice_feed = NoticeFeed.new()
		notice_feed.register_slot(0)
		notice_feed.push_event(0, "event.Flood", {
			"event_id": 1001, "settlement_id": 101, "player_settlement_id": 101,
			"in_settlement": true, "tick": 100, "now_ms": 10000, "toast_when_override": true,
			"importance": 0.20, "player_caused": false, "text": "Minor millstream swell.",
		})
		notice_feed.push_event(0, "event.WitchTrial", {
			"event_id": 1002, "settlement_id": 101, "player_settlement_id": 101,
			"in_settlement": true, "tick": 200, "now_ms": 30000, "toast_when_override": true,
			"importance": 0.55, "player_caused": false, "text": "Local tribunal convened.",
		})
		notice_feed.push_event(0, "event.ThreatEscalated", {
			"event_id": 1003, "settlement_id": 101, "player_settlement_id": 101,
			"in_settlement": true, "tick": 300, "now_ms": 50000, "toast_when_override": true,
			"importance": 0.90, "player_caused": false, "text": "Major border raid.",
		})
		_annals = [
			{"id": 1, "tick": 100, "importance": 0.15, "place": 101, "place_name": "Millbrook", "worldline": false, "text": "Market stall repaired"},
			{"id": 2, "tick": 200, "importance": 0.40, "place": 101, "place_name": "Millbrook", "worldline": false, "text": "Local festival held"},
			{"id": 3, "tick": 300, "importance": 0.62, "place": 102, "place_name": "Oakford", "worldline": false, "text": "Sister town bridge opened"},
			{"id": 4, "tick": 400, "importance": 0.88, "place": 205, "place_name": "Saltmere", "worldline": false, "text": "Foreign harbour treaty signed"},
		]

	func settlement_culture(sid: int) -> String:
		return String(_cultures.get(sid, "hearthfolk"))

	func settlement_name(sid: int) -> String:
		match sid:
			101: return "Millbrook"
			102: return "Oakford"
			205: return "Saltmere"
			_: return "Valley"

	func build_chronicle_book(_slot: int = 0, settlement_id: int = 0) -> Dictionary:
		var sid := settlement_id if settlement_id != 0 else active_settlement_id
		return {
			"settlement_id": sid,
			"settlement_name": settlement_name(sid),
			"realm_name": "Valenmere",
			"culture": settlement_culture(sid),
			"date": "Y104 Spring",
			"year": 104,
			"population": 420,
			"famine": false,
			"fire": false,
			"unrest": 0.12,
			"state_hash": "mock_hash_wave8a",
			"chapters": {
				"annals": _annals.duplicate(true),
				"ledger": {"goods": [], "caravans": []},
				"deeds_rumors": [],
				"notables": [],
			},
		}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var u = U.new("config_live_wave8a_magic_history")

	# ------------------------------------------------------------------
	# 0. Sanity: all 13 Wave 8A keys exist in data/config/schema.json
	# ------------------------------------------------------------------
	var schema: Dictionary = DataRoot.load_json("config/schema.json")
	var defs := {}
	for kd: Variant in schema.get("knobs", []):
		if kd is Dictionary:
			defs[String((kd as Dictionary).get("key", ""))] = kd
	var missing_keys: Array[String] = []
	for k: String in WAVE8A_KEYS:
		if not defs.has(k):
			missing_keys.append(k)
	u.check(missing_keys.is_empty() and WAVE8A_KEYS.size() == 13,
		"all 13 Wave 8A keys are declared in data/config/schema.json", missing_keys)

	# ==================================================================
	# 1. JournalChronicleModel (2 keys):
	#    chronicle.importance_threshold, history.chronicler_bias
	# ==================================================================
	var ui_strings := UiStringsT.new(true, UiStringsT.DEFAULT_LOCALE, UiStringsT.DEFAULT_BASE_DIR, true)

	var ms_def := _MockChronicleSession.new({})
	var ms_thr0 := _MockChronicleSession.new({"chronicle.importance_threshold": 0.0})
	var ms_thr5 := _MockChronicleSession.new({"chronicle.importance_threshold": 0.50})
	var ms_thr8 := _MockChronicleSession.new({"chronicle.importance_threshold": 0.80})
	var ms_thr95 := _MockChronicleSession.new({"chronicle.importance_threshold": 0.95})

	var jm_def := JournalChronicleModelT.new(ms_def, 0, ui_strings)
	var jm_thr0 := JournalChronicleModelT.new(ms_thr0, 0, ui_strings)
	var jm_thr5 := JournalChronicleModelT.new(ms_thr5, 0, ui_strings)
	var jm_thr8 := JournalChronicleModelT.new(ms_thr8, 0, ui_strings)
	var jm_thr95 := JournalChronicleModelT.new(ms_thr95, 0, ui_strings)

	var cb_def := jm_def.chronicle_book(101)
	var cb_thr0 := jm_thr0.chronicle_book(101)
	var cb_thr5 := jm_thr5.chronicle_book(101)
	var cb_thr8 := jm_thr8.chronicle_book(101)
	var cb_thr95 := jm_thr95.chronicle_book(101)
	var snap_thr8 := jm_thr8.snapshot(101)

	var cnt_def := int((cb_def["counts"] as Dictionary)["annals"])
	var cnt_thr0 := int((cb_thr0["counts"] as Dictionary)["annals"])
	var cnt_thr5 := int((cb_thr5["counts"] as Dictionary)["annals"])
	var cnt_thr8 := int((cb_thr8["counts"] as Dictionary)["annals"])
	var cnt_thr95 := int((cb_thr95["counts"] as Dictionary)["annals"])
	var news_thr0 := jm_thr0.news_cards().size()
	var news_thr8 := jm_thr8.news_cards().size()
	u.check(is_equal_approx(float(cb_def["importance_threshold"]), 0.35)
		and is_equal_approx(float(snap_thr8["importance_threshold"]), 0.80)
		and cnt_def == 4 and cnt_thr0 == 4 and cnt_thr5 == 2 and cnt_thr8 == 1 and cnt_thr95 == 0
		and int(cb_thr8["filtered_out_annals"]) == 3
		and news_thr0 == 3 and news_thr8 == 1,
		"chronicle.importance_threshold filters annals & news deterministically (0.0=%d, 0.50=%d, 0.80=%d, 0.95=%d; news %d->%d)" % [
			cnt_thr0, cnt_thr5, cnt_thr8, cnt_thr95, news_thr0, news_thr8])

	var ms_b0 := _MockChronicleSession.new({"history.chronicler_bias": 0.0})
	var ms_b1 := _MockChronicleSession.new({})
	var ms_b2 := _MockChronicleSession.new({"history.chronicler_bias": 2.0})
	var jm_b0 := JournalChronicleModelT.new(ms_b0, 0, ui_strings)
	var jm_b1 := JournalChronicleModelT.new(ms_b1, 0, ui_strings)
	var jm_b2 := JournalChronicleModelT.new(ms_b2, 0, ui_strings)
	var cb_b0 := jm_b0.chronicle_book(101)
	var cb_b1 := jm_b1.chronicle_book(101)
	var cb_b2 := jm_b2.chronicle_book(101)
	var snap_b2 := jm_b2.snapshot(101)
	var top_b0 := int((((cb_b0["chapters"] as Dictionary)["annals"] as Array)[0] as Dictionary)["id"])
	var top_b2 := int((((cb_b2["chapters"] as Dictionary)["annals"] as Array)[0] as Dictionary)["id"])
	var slant_0 := float(cb_b0["bias_slant_score"])
	var slant_1 := float(cb_b1["bias_slant_score"])
	var slant_2 := float(cb_b2["bias_slant_score"])
	u.check(is_equal_approx(float(cb_b0["chronicler_bias"]), 0.0)
		and is_equal_approx(float(cb_b1["chronicler_bias"]), 1.0)
		and is_equal_approx(float(snap_b2["chronicler_bias"]), 2.0)
		and is_zero_approx(slant_0) and slant_2 > slant_1 and slant_1 > slant_0
		and top_b0 == 4 and top_b2 == 2,
		"history.chronicler_bias shifts slant score (0.0=%.3f < 1.0=%.3f < 2.0=%.3f) & ordering (neutral top=#%d foreign vs partisan top=#%d home)" % [
			slant_0, slant_1, slant_2, top_b0, top_b2])

	# Verify zero missing UiStrings keys and live ValleySession Chronicle book compatibility
	var vs_live := ValleySession.new()
	var vs_boot := vs_live.boot({
		"seed": 8101,
		"preset": "old_empire",
		"jump_in_year": 1,
		"player_slots": [0],
		"advance_join_day": false,
		"config_overrides": {
			"chronicle.importance_threshold": 0.99,
			"history.chronicler_bias": 2.0,
		},
	})
	var live_cb_ok := false
	if bool(vs_boot.get("ok", false)):
		var jm_live := JournalChronicleModelT.new(vs_live, 0, ui_strings)
		var lcb := jm_live.chronicle_book()
		live_cb_ok = bool(lcb.get("ok", false)) \
			and is_equal_approx(float(lcb.get("importance_threshold", -1.0)), 0.99) \
			and is_equal_approx(float(lcb.get("chronicler_bias", -1.0)), 2.0)
	vs_live.release()
	u.check(live_cb_ok and ui_strings.get_missing_keys().is_empty(),
		"JournalChronicleModel reads overrides on live ValleySession with 0 missing UiStrings keys",
		ui_strings.get_missing_keys())

	# ==================================================================
	# 2. M9WorldState (3 keys):
	#    magic.prevalence, magic.learning_speed, magic.lore_density
	# ==================================================================
	var m9_def_a := M9WorldState.new(8201)
	var m9_def_b := M9WorldState.new(8201)
	m9_def_a.join_player(0, "Apprentice_A")
	m9_def_b.join_player(0, "Apprentice_A")
	var r_m9_empty := m9_def_a.apply_knobs({})
	u.check(bool(r_m9_empty["ok"]) and m9_def_a.state_hash() == m9_def_b.state_hash(),
		"M9WorldState.apply_knobs({}) is 100% bit-identical to default behavior")

	# 2a. magic.prevalence
	var m9_p_none := M9WorldState.new(8202)
	var m9_p_rare := M9WorldState.new(8202)
	var m9_p_comm := M9WorldState.new(8202)
	var m9_p_evry := M9WorldState.new(8202)
	m9_p_none.apply_knobs({"magic.prevalence": "none"})
	m9_p_rare.apply_knobs({"magic.prevalence": "rare"})
	m9_p_comm.apply_knobs({"magic.prevalence": "common"})
	m9_p_evry.apply_knobs({"magic.prevalence": "everywhere"})
	u.check(m9_p_none.knob_prevalence == "none" and is_zero_approx(m9_p_none.knob_prevalence_mult)
		and m9_p_none.effective_prevalence_count(10) == 0
		and m9_p_rare.knob_prevalence == "rare" and is_equal_approx(m9_p_rare.knob_prevalence_mult, 0.35)
		and m9_p_rare.effective_prevalence_count(10) == 4
		and m9_p_comm.effective_prevalence_count(10) == 10
		and m9_p_evry.knob_prevalence == "everywhere" and is_equal_approx(m9_p_evry.knob_prevalence_mult, 2.0)
		and m9_p_evry.effective_prevalence_count(10) == 20,
		"magic.prevalence maps none/rare/common/everywhere to 0.0/0.35/1.0/2.0 cleanly")

	# 2b. magic.learning_speed (helper + practice_magic + live cast_and_record on MatterArena)
	var m9_ls_slow := M9WorldState.new(8203)
	var m9_ls_norm := M9WorldState.new(8203)
	var m9_ls_fast := M9WorldState.new(8203)
	m9_ls_slow.join_player(0, "Scholar", {"skill": 20})
	m9_ls_norm.join_player(0, "Scholar", {"skill": 20})
	m9_ls_fast.join_player(0, "Scholar", {"skill": 20})
	m9_ls_slow.apply_knobs({"magic.learning_speed": 0.25})
	m9_ls_norm.apply_knobs({"magic.learning_speed": 1.0})
	m9_ls_fast.apply_knobs({"magic.learning_speed": 4.0})
	var pr_slow := m9_ls_slow.practice_magic(0, "heat", 4.0)
	var pr_norm := m9_ls_norm.practice_magic(0, "heat", 4.0)
	var pr_fast := m9_ls_fast.practice_magic(0, "heat", 4.0)

	var arena := M9SpellComposer.MatterArena.new()
	arena.create(Vector3i(24, 12, 24), 1.0 / 16.0, 18.0)
	var rec_bolt := m9_ls_norm.spell_composer.compose_spell("cold", "bolt")
	m9_ls_slow.cast_and_record(0, arena, rec_bolt, Vector3(12, 4, 12))
	m9_ls_norm.cast_and_record(0, arena, rec_bolt, Vector3(12, 4, 12))
	m9_ls_fast.cast_and_record(0, arena, rec_bolt, Vector3(12, 4, 12))
	var cold_slow := int((m9_ls_slow.spell_composer.get_slot_state(0)["skills"] as Dictionary)["cold"])
	var cold_norm := int((m9_ls_norm.spell_composer.get_slot_state(0)["skills"] as Dictionary)["cold"])
	var cold_fast := int((m9_ls_fast.spell_composer.get_slot_state(0)["skills"] as Dictionary)["cold"])
	u.check(is_equal_approx(m9_ls_slow.scale_magic_learning(10.0), 2.5)
		and is_equal_approx(m9_ls_norm.scale_magic_learning(10.0), 10.0)
		and is_equal_approx(m9_ls_fast.scale_magic_learning(10.0), 40.0)
		and int(pr_slow["skill_delta"]) == 1 and int(pr_norm["skill_delta"]) == 4 and int(pr_fast["skill_delta"]) == 16
		and cold_fast > cold_norm and cold_norm > cold_slow,
		"magic.learning_speed scales practice_magic (+%d/+%d/+%d) & cast_and_record skill gain (cold=%d/%d/%d)" % [
			int(pr_slow["skill_delta"]), int(pr_norm["skill_delta"]), int(pr_fast["skill_delta"]),
			cold_slow, cold_norm, cold_fast])

	# 2c. magic.lore_density + lossless persistence round-trip
	var m9_lo_0 := M9WorldState.new(8204)
	var m9_lo_1 := M9WorldState.new(8204)
	var m9_lo_3 := M9WorldState.new(8204)
	m9_lo_0.apply_knobs({"magic.lore_density": 0.0})
	m9_lo_1.apply_knobs({"magic.lore_density": 1.0})
	m9_lo_3.apply_knobs({"magic.lore_density": 3.0, "magic.prevalence": "everywhere", "magic.learning_speed": 2.5})
	m9_lo_3.join_player(0, "Archivist")
	var m9_hash_before := m9_lo_3.state_hash()
	var m9_json := m9_lo_3.save_json()
	var m9_reloaded := M9WorldState.new(0)
	var m9_ld := m9_reloaded.load_json(m9_json)
	u.check(m9_lo_0.effective_lore_count(10) == 0
		and m9_lo_1.effective_lore_count(10) == 10
		and m9_lo_3.effective_lore_count(10) == 30
		and bool(m9_ld["ok"]) and m9_reloaded.state_hash() == m9_hash_before
		and m9_reloaded.knob_prevalence == "everywhere"
		and is_equal_approx(m9_reloaded.knob_learning_speed, 2.5)
		and is_equal_approx(m9_reloaded.knob_lore_density, 3.0),
		"magic.lore_density scales lore yield (0/10/30) & M9WorldState persists all 3 knobs bit-identically")

	# ==================================================================
	# 3. ValleyM9SpellBridge (1 key): magic.wild_surges
	# ==================================================================
	var br_0 := M9Bridge.new(8301)
	var br_1 := M9Bridge.new(8301)
	var br_2 := M9Bridge.new(8301)
	var br_2_rep := M9Bridge.new(8301)
	br_0.apply_knobs({"magic.wild_surges": 0.0})
	br_1.apply_knobs({"magic.wild_surges": 1.0})
	br_2.apply_knobs({"magic.wild_surges": 2.0})
	br_2_rep.apply_knobs({"magic.wild_surges": 2.0})
	var sample_rec := br_1.composer.compose_spell("heat", "bolt")
	var non_arcane_ev := br_2.evaluate_wild_surge(0, sample_rec, false, 10, 1)
	var surges_0 := 0
	var surges_1 := 0
	var surges_2 := 0
	var surges_2_rep := 0
	var ch_0 := 0.0
	var ch_1 := 0.0
	var ch_2 := 0.0
	for t_i in range(1, 121):
		var e0 := br_0.evaluate_wild_surge(0, sample_rec, true, t_i * 7, t_i)
		var e1 := br_1.evaluate_wild_surge(0, sample_rec, true, t_i * 7, t_i)
		var e2 := br_2.evaluate_wild_surge(0, sample_rec, true, t_i * 7, t_i)
		var e2r := br_2_rep.evaluate_wild_surge(0, sample_rec, true, t_i * 7, t_i)
		ch_0 = float(e0["chance"])
		ch_1 = float(e1["chance"])
		ch_2 = float(e2["chance"])
		if bool(e0["surged"]):
			surges_0 += 1
		if bool(e1["surged"]):
			surges_1 += 1
		if bool(e2["surged"]):
			surges_2 += 1
		if bool(e2r["surged"]):
			surges_2_rep += 1
	u.check(not bool(non_arcane_ev["surged"]) and is_zero_approx(float(non_arcane_ev["chance"]))
		and is_zero_approx(ch_0) and is_equal_approx(ch_1, 0.25) and is_equal_approx(ch_2, 0.50)
		and surges_0 == 0 and surges_1 > 0 and surges_2 > surges_1 and surges_2 == surges_2_rep,
		"magic.wild_surges deterministically scales arcane-biome surges (0.0=%d, 1.0=%d, 2.0=%d; chance %.2f/%.2f/%.2f)" % [
			surges_0, surges_1, surges_2, ch_0, ch_1, ch_2])

	# Live execute_on_site wiring & persistence round-trip
	var reg := MatterRegistry.new().load_all()
	var mdata := MagicData.new().load_all()
	var rig: RefCounted = MagicRig.new()
	rig.setup({"magic.schools": M9SpellComposer.M9_SCHOOLS.duplicate()}, reg, mdata)
	rig.player(0, 1001, rig.yard(0.0, 3.0))
	var site: ValleyMatterSite = rig.site
	var br_live0 := M9Bridge.new(8302)
	var br_live2 := M9Bridge.new(8302)
	br_live0.apply_knobs({"magic.wild_surges": 0.0})
	br_live2.apply_knobs({"magic.wild_surges": 2.0})
	for k_i in 12:
		br_live0.compose_and_cast(0, 1001, "heat", "touch", site, site.yard(0.0, 2.5, 0.5), site.yard(0.0, 3.0, 1.2), [], {"is_arcane_biome": true}, {"magic.wild_surges": 0.0}, {"cur": 100.0, "max": 100.0})
		br_live2.compose_and_cast(0, 1001, "heat", "touch", site, site.yard(0.0, 2.5, 0.5), site.yard(0.0, 3.0, 1.2), [], {"is_arcane_biome": true}, {"magic.wild_surges": 2.0}, {"cur": 100.0, "max": 100.0})
	var br_hash := br_live2.state_hash()
	var br_rt := M9Bridge.new(0)
	var br_imp := br_rt.import_state_dict(br_live2.export_state_dict())
	u.check(br_live0.surge_log.is_empty() and not br_live2.surge_log.is_empty()
		and bool(br_imp["ok"]) and br_rt.state_hash() == br_hash and is_equal_approx(br_rt.knob_wild_surges, 2.0),
		"ValleyM9SpellBridge live arcane-biome casts log surges at 2.0 (%d) vs 0 at 0.0 & round-trip cleanly" % br_live2.surge_log.size())
	rig.free_all()

	# ==================================================================
	# 4. M9CasterLawMorph (2 keys):
	#    magic.witch_hunts, magic.npc_cast_budget
	# ==================================================================
	var outlaw_caster := {
		"id": "npc_outlaw_1",
		"name": "Malrik",
		"law_abiding": false,
		"accept_outlaw_bounty": true,
		"caution": 10,
		"traits": {"bold": 80, "kind": -60, "pious": -50, "lawful": -70},
	}
	var free_caster := {
		"id": "npc_hedge_1",
		"name": "Bram",
		"law_abiding": true,
		"traits": {"bold": 40, "kind": 30, "pious": 20, "lawful": 50},
	}
	var heat_spell := {"substance": "heat", "legality_class": "harmful"}
	var water_spell := {"substance": "water", "legality_class": "utility"}

	var clm_wh0 := M9CasterLawMorph.new()
	var clm_wh1 := M9CasterLawMorph.new()
	var clm_wh3 := M9CasterLawMorph.new()
	clm_wh0.apply_knobs({"magic.witch_hunts": 0.0})
	clm_wh1.apply_knobs({"magic.witch_hunts": 1.0})
	clm_wh3.apply_knobs({"magic.witch_hunts": 3.0})
	var ctx_ban := {"magic_law": "banned", "witnesses": 2, "guards_in_sight": true}
	var d_wh0 := clm_wh0.evaluate_cast(outlaw_caster, heat_spell, ctx_ban)
	var d_wh1 := clm_wh1.evaluate_cast(outlaw_caster, heat_spell, ctx_ban)
	var d_wh3 := clm_wh3.evaluate_cast(outlaw_caster, heat_spell, ctx_ban)
	var r_wh0 := clm_wh0.evaluate_witch_hunt_risk("banned", 2, true, false)
	var r_wh1 := clm_wh1.evaluate_witch_hunt_risk("banned", 2, true, false)
	var r_wh3 := clm_wh3.evaluate_witch_hunt_risk("banned", 2, true, false)
	u.check(bool(d_wh0["allowed"]) and bool(d_wh1["allowed"]) and bool(d_wh3["allowed"])
		and bool(d_wh0["witch_trial_escalation"]) == false and int(d_wh0["bounty_incurred"]) == 0
		and bool(d_wh1["witch_trial_escalation"]) == true and int(d_wh1["bounty_incurred"]) > 0
		and bool(d_wh3["witch_trial_escalation"]) == true and int(d_wh3["bounty_incurred"]) == int(d_wh1["bounty_incurred"]) * 3
		and int(r_wh0["risk_bps"]) == 0 and int(r_wh3["risk_bps"]) > int(r_wh1["risk_bps"]),
		"magic.witch_hunts scales witnessed illegal-cast witch trials & bounty (0.0=%d, 1.0=%d, 3.0=%d; risk %d/%d/%d bps)" % [
			int(d_wh0["bounty_incurred"]), int(d_wh1["bounty_incurred"]), int(d_wh3["bounty_incurred"]),
			int(r_wh0["risk_bps"]), int(r_wh1["risk_bps"]), int(r_wh3["risk_bps"])])

	var clm_b0 := M9CasterLawMorph.new()
	var clm_b2 := M9CasterLawMorph.new()
	var clm_b6 := M9CasterLawMorph.new()
	clm_b0.apply_knobs({"magic.npc_cast_budget": 0})
	clm_b2.apply_knobs({"magic.npc_cast_budget": 2})
	clm_b6.apply_knobs({"magic.npc_cast_budget": 6})
	var b0_try := clm_b0.evaluate_cast(free_caster, water_spell, {"magic_law": "free", "second_bucket": 50})
	var b2_ok_count := 0
	var b2_blocked_reason := ""
	for _c in 4:
		var r := clm_b2.evaluate_cast(free_caster, water_spell, {"magic_law": "free", "second_bucket": 50})
		if bool(r["allowed"]):
			b2_ok_count += 1
		else:
			b2_blocked_reason = String(r["reason"])
	var b2_next_sec := clm_b2.evaluate_cast(free_caster, water_spell, {"magic_law": "free", "second_bucket": 51})
	var b6_ok_count := 0
	for _c in 8:
		var r := clm_b6.evaluate_cast(free_caster, water_spell, {"magic_law": "free", "second_bucket": 80})
		if bool(r["allowed"]):
			b6_ok_count += 1
	var clm_hash := clm_wh3.state_hash()
	var clm_rt := M9CasterLawMorph.new()
	var clm_imp := clm_rt.from_dict(clm_wh3.to_dict())
	u.check(not clm_b0.can_npc_cast_in_second(50)
		and not bool(b0_try["allowed"]) and String(b0_try["reason"]) == "gated_by_cast_budget"
		and b2_ok_count == 2 and b2_blocked_reason == "gated_by_cast_budget" and bool(b2_next_sec["allowed"])
		and b6_ok_count == 6
		and bool(clm_imp["ok"]) and clm_rt.state_hash() == clm_hash and is_equal_approx(clm_rt.knob_witch_hunts, 3.0),
		"magic.npc_cast_budget enforces exact per-second Bubble cast cap (cap0=0, cap2=%d+next_sec, cap6=%d) & persists" % [
			b2_ok_count, b6_ok_count])

	# ==================================================================
	# 5. ArcaneAcademySim (5 knobs: guild_politics, ley_density,
	#    prevalence, learning_speed, lore_density)
	# ==================================================================
	var aca_def_a := ArcaneAcademySim.new(8401)
	var aca_def_b := ArcaneAcademySim.new(8401)
	aca_def_a.apply_knobs({})
	u.check(aca_def_a.state_hash() == aca_def_b.state_hash(),
		"ArcaneAcademySim.apply_knobs({}) is 100% bit-identical to default behavior")

	# 5a. magic.ley_density & magic.prevalence
	var aca_ley0 := ArcaneAcademySim.new(8402)
	var aca_ley1 := ArcaneAcademySim.new(8402)
	var aca_ley2 := ArcaneAcademySim.new(8402)
	var aca_prev_none := ArcaneAcademySim.new(8402)
	aca_ley0.apply_knobs({"magic.ley_density": 0.0})
	aca_ley1.apply_knobs({"magic.ley_density": 1.0})
	aca_ley2.apply_knobs({"magic.ley_density": 2.0})
	aca_prev_none.apply_knobs({"magic.prevalence": "none"})
	aca_ley0.register_slot(0, "Mage_Zero")
	aca_ley0.defend_thesis(0, "order_brass_orrery", "Zero Ley Test")
	var nid0 := int((aca_ley0.list_ley_nodes()[0] as Dictionary)["ley_node_id"])
	var rite_blocked := aca_ley0.cast_thermal_rite(0, nid0, "solar_flare")
	var flux_0 := aca_ley0.total_active_ley_flux_bps()
	var flux_1 := aca_ley1.total_active_ley_flux_bps()
	var flux_2 := aca_ley2.total_active_ley_flux_bps()
	u.check(aca_ley0.effective_ley_node_count() == 0 and flux_0 == 0
		and not bool(rite_blocked["ok"]) and String(rite_blocked["error"]) == "ley_exhausted"
		and aca_ley1.effective_ley_node_count() == 6 and flux_1 > 0
		and aca_ley2.effective_ley_node_count() == 12 and flux_2 == flux_1 * 2
		and aca_prev_none.effective_ley_node_count() == 0 and aca_prev_none.total_active_ley_flux_bps() == 0,
		"magic.ley_density & magic.prevalence scale ley node count & active flux (0.0=%d, 1.0=%d, 2.0=%d bp)" % [
			flux_0, flux_1, flux_2])

	# 5b. magic.guild_politics
	var aca_gp0 := ArcaneAcademySim.new(8403)
	var aca_gp1 := ArcaneAcademySim.new(8403)
	var aca_gp3 := ArcaneAcademySim.new(8403)
	aca_gp0.apply_knobs({"magic.guild_politics": 0.0})
	aca_gp1.apply_knobs({"magic.guild_politics": 1.0})
	aca_gp3.apply_knobs({"magic.guild_politics": 3.0})
	aca_gp0.register_slot(0, "Politico")
	aca_gp1.register_slot(0, "Politico")
	aca_gp3.register_slot(0, "Politico")
	aca_gp0.defend_thesis(0, "order_brass_orrery", "Civic Thesis")
	aca_gp1.defend_thesis(0, "order_brass_orrery", "Civic Thesis")
	aca_gp3.defend_thesis(0, "order_brass_orrery", "Civic Thesis")
	var pat_0 := int(aca_gp0.get_slot_state(0)["royal_patronage_bps"])
	var pat_1 := int(aca_gp1.get_slot_state(0)["royal_patronage_bps"])
	var pat_3 := int(aca_gp3.get_slot_state(0)["royal_patronage_bps"])
	var gp_p0 := aca_gp0.evaluate_guild_politics_pressure("order_brass_orrery")
	var gp_p1 := aca_gp1.evaluate_guild_politics_pressure("order_brass_orrery")
	var gp_p3 := aca_gp3.evaluate_guild_politics_pressure("order_brass_orrery")
	var watch_nid0 := int((aca_gp0.list_ley_nodes()[0] as Dictionary)["ley_node_id"])
	var watch_nid1 := int((aca_gp1.list_ley_nodes()[0] as Dictionary)["ley_node_id"])
	var watch_nid3 := int((aca_gp3.list_ley_nodes()[0] as Dictionary)["ley_node_id"])
	var fg0 := aca_gp0.cast_forbidden_grimoire(0, watch_nid0, "Codex Umbra", false)
	var fg1 := aca_gp1.cast_forbidden_grimoire(0, watch_nid1, "Codex Umbra", false)
	var fg3 := aca_gp3.cast_forbidden_grimoire(0, watch_nid3, "Codex Umbra", false)
	var inf_0 := int(aca_gp0.get_slot_state(0)["heresy_infamy_bps"])
	var inf_1 := int(aca_gp1.get_slot_state(0)["heresy_infamy_bps"])
	var inf_3 := int(aca_gp3.get_slot_state(0)["heresy_infamy_bps"])
	u.check(pat_0 == 0 and pat_1 == 450 and pat_3 == 1350
		and int(gp_p0["schism_pressure_bps"]) == 0
		and int(gp_p3["schism_pressure_bps"]) == int(gp_p1["schism_pressure_bps"]) * 3
		and int(gp_p3["licensing_raid_rate_bps"]) == int(gp_p1["licensing_raid_rate_bps"]) * 3
		and not bool(fg0["heresy_warrant_issued"]) and inf_0 == 0
		and bool(fg1["heresy_warrant_issued"]) and inf_1 == 3800
		and bool(fg3["heresy_warrant_issued"]) and inf_3 > inf_1,
		"magic.guild_politics governs patronage (0/450/1350), schism/licensing rates (0x/1x/3x) & heresy escalation (%d/%d/%d)" % [
			inf_0, inf_1, inf_3])

	# 5c. magic.learning_speed & magic.lore_density in academy thesis progress + round-trip
	var aca_ls_lo := ArcaneAcademySim.new(8404)
	var aca_ls_hi := ArcaneAcademySim.new(8404)
	var aca_lo_0 := ArcaneAcademySim.new(8404)
	var aca_lo_3 := ArcaneAcademySim.new(8404)
	aca_ls_lo.apply_knobs({"magic.learning_speed": 0.25})
	aca_ls_hi.apply_knobs({"magic.learning_speed": 4.0})
	aca_lo_0.apply_knobs({"magic.lore_density": 0.0})
	aca_lo_3.apply_knobs({"magic.lore_density": 3.0})
	for s_i: ArcaneAcademySim in [aca_ls_lo, aca_ls_hi, aca_lo_0, aca_lo_3]:
		s_i.register_slot(0, "Student")
	var t_ls_lo := aca_ls_lo.defend_thesis(0, "order_brass_orrery", "Thesis I")
	var t_ls_hi := aca_ls_hi.defend_thesis(0, "order_brass_orrery", "Thesis I")
	var t_lo_0 := aca_lo_0.defend_thesis(0, "order_brass_orrery", "Thesis I")
	var t_lo_3 := aca_lo_3.defend_thesis(0, "order_brass_orrery", "Thesis I")
	var aca_hash := aca_lo_3.state_hash()
	var aca_rt := ArcaneAcademySim.new(1)
	var aca_imp := aca_rt.import_state_dict(aca_lo_3.export_state_dict(true), true)
	u.check(int(t_ls_lo["mastery_points"]) == 35 and not bool(t_ls_lo["promoted"])
		and int(t_ls_hi["mastery_points"]) == 560 and bool(t_ls_hi["promoted"])
		and int(t_lo_0["mastery_points"]) == 70 and aca_lo_0.effective_archive_lore_count(12) == 0
		and int(t_lo_3["mastery_points"]) == 280 and aca_lo_3.effective_archive_lore_count(12) == 36
		and bool(aca_imp["ok"]) and aca_rt.state_hash() == aca_hash,
		"ArcaneAcademySim scales thesis mastery by learning_speed (35 vs 560) & lore_density (70 vs 280) & persists cleanly")

	# ==================================================================
	# 6. EpochScrubber (3 keys):
	#    history.snapshot_interval_years, history.era_min_years, history.chronicler_bias
	# ==================================================================
	var sc_def := EpochScrubber.new(8501)
	var sc_20 := EpochScrubber.new(8501)
	var sc_30 := EpochScrubber.new(8501)
	sc_def.apply_knobs({})
	sc_20.apply_knobs({"history.snapshot_interval_years": 20})
	sc_30.apply_knobs({"history.snapshot_interval_years": 30})
	var cap_10 := sc_def.capture_epoch_timeline(8501, "old_empire", 60, 10, {"label": "iv10", "world_size": "tiny"})
	var cap_20 := sc_20.capture_epoch_timeline(8501, "old_empire", 60, 10, {"label": "iv20", "world_size": "tiny"})
	var cap_30 := sc_30.capture_epoch_timeline(8501, "old_empire", 60, 0, {"label": "iv30", "world_size": "tiny"})
	u.check(bool(cap_10["ok"]) and int(cap_10["keyframe_count"]) == 7 and int(cap_10["interval_years"]) == 10
		and bool(cap_20["ok"]) and int(cap_20["keyframe_count"]) == 4 and int(cap_20["interval_years"]) == 20
		and bool(cap_30["ok"]) and int(cap_30["keyframe_count"]) == 3 and int(cap_30["interval_years"]) == 30,
		"history.snapshot_interval_years governs captured keyframe cadence (10y=%d, 20y=%d, 30y=%d frames)" % [
			int(cap_10["keyframe_count"]), int(cap_20["keyframe_count"]), int(cap_30["keyframe_count"])])

	var synth_kfs: Array[Dictionary] = [
		{"year": 0, "era_label": "Founding Dawn", "wars": 0},
		{"year": 3, "era_label": "Age of Iron", "wars": 2},
		{"year": 18, "era_label": "Age of Trials", "wars": 1},
		{"year": 22, "era_label": "Golden Age", "wars": 0},
		{"year": 45, "era_label": "Golden Age", "wars": 0},
	]
	var sc_em1 := EpochScrubber.new(8502)
	var sc_em5 := EpochScrubber.new(8502)
	var sc_em20 := EpochScrubber.new(8502)
	sc_em1.apply_knobs({"history.era_min_years": 1, "history.chronicler_bias": 0.0})
	sc_em5.apply_knobs({"history.era_min_years": 5, "history.chronicler_bias": 1.0})
	sc_em20.apply_knobs({"history.era_min_years": 20, "history.chronicler_bias": 2.0})
	var eras_1 := sc_em1.segment_eras(synth_kfs, "hearthfolk")
	var eras_5 := sc_em5.segment_eras(synth_kfs, "hearthfolk")
	var eras_20 := sc_em20.segment_eras(synth_kfs, "hearthfolk")
	var fn_0 := String(eras_1[0]["framed_name"])
	var fn_1 := String(eras_5[0]["framed_name"])
	var fn_2 := String(eras_20[0]["framed_name"])
	var sc_hash := sc_em20.state_hash()
	var sc_rt := EpochScrubber.new(1)
	var sc_imp := sc_rt.import_state_dict(sc_em20.export_state_dict(true), true)
	u.check(eras_1.size() == 4 and eras_5.size() == 2 and eras_20.size() == 1
		and String(eras_1[0]["bias_tier"]) == "neutral" and int(eras_1[0]["culture_slant_bps"]) == 0
		and fn_0 == String(eras_1[0]["era_label"])
		and String(eras_5[0]["bias_tier"]) == "moderate" and int(eras_5[0]["culture_slant_bps"]) == 5000
		and String(eras_20[0]["bias_tier"]) == "partisan" and int(eras_20[0]["culture_slant_bps"]) == 10000
		and fn_0 != fn_1 and fn_1 != fn_2
		and bool(sc_imp["ok"]) and sc_rt.state_hash() == sc_hash
		and sc_rt.knob_era_min_years == 20 and is_equal_approx(sc_rt.knob_chronicler_bias, 2.0),
		"history.era_min_years (1y=%d, 5y=%d, 20y=%d eras) & history.chronicler_bias (%s | %s | %s) work & persist" % [
			eras_1.size(), eras_5.size(), eras_20.size(), fn_0, fn_1, fn_2])

	# ==================================================================
	# 7. WeatherClimateSim (1 key): time.start_season
	# ==================================================================
	var w_base := WeatherClimateSim.new(8601, "temperate_meadow", 720, true)
	var w_empty := WeatherClimateSim.new(8601, "temperate_meadow", 720, true)
	var w_rand := WeatherClimateSim.new(8601, "temperate_meadow", 720, true)
	w_empty.apply_knobs({})
	w_rand.apply_knobs({"time.start_season": "random"})
	u.check(w_base.state_hash() == w_empty.state_hash() and w_base.state_hash() == w_rand.state_hash(),
		"WeatherClimateSim time.start_season='random' is 100% bit-identical to default behavior")

	var w_spr := WeatherClimateSim.new(8602, "temperate_meadow", 720, true)
	var w_sum := WeatherClimateSim.new(8602, "temperate_meadow", 720, true)
	var w_aut := WeatherClimateSim.new(8602, "temperate_meadow", 720, true)
	var w_win := WeatherClimateSim.new(8602, "temperate_meadow", 720, true)
	w_spr.apply_knobs({"time.start_season": "spring"})
	w_sum.apply_knobs({"time.start_season": "summer"})
	w_aut.apply_knobs({"time.start_season": "autumn"})
	w_win.apply_knobs({"time.start_season": "winter"})
	var t_sum := w_sum.ambient_temp_dc
	var t_spr := w_spr.ambient_temp_dc
	var t_win := w_win.ambient_temp_dc

	# Verify seasonal progression from explicit winter start (+90d -> Spring) & lock with weather.seasons=false
	var w_win_rot := WeatherClimateSim.new(8603, "temperate_meadow", 720, true)
	w_win_rot.apply_knobs({"time.start_season": "winter"})
	w_win_rot.step_day(90)
	var w_win_lock := WeatherClimateSim.new(8603, "temperate_meadow", 720, true)
	w_win_lock.apply_knobs({"time.start_season": "winter", "weather.seasons": false})
	w_win_lock.step_day(180)
	var w_hash := w_win.state_hash()
	var w_rt := WeatherClimateSim.new(1, "temperate_meadow", 0, true)
	var w_imp := w_rt.import_state_dict(w_win.export_state_dict(true), true)
	u.check(w_spr.season == "Spring" and w_spr.season_index == 0
		and w_sum.season == "Summer" and w_sum.season_index == 1
		and w_aut.season == "Autumn" and w_aut.season_index == 2
		and w_win.season == "Winter" and w_win.season_index == 3
		and t_sum > t_spr and t_spr > t_win
		and w_win_rot.season == "Spring"
		and w_win_lock.season == "Winter"
		and bool(w_imp["ok"]) and w_rt.state_hash() == w_hash and w_rt.knob_start_season == "winter",
		"time.start_season sets initial season & microclimate (Sum=%d > Spr=%d > Win=%d dc), rotates (+90d->%s), locks & persists" % [
			t_sum, t_spr, t_win, w_win_rot.season])

	var final_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	u.check(final_orphans - baseline_orphans == 0,
		"zero orphan nodes leaked (delta=%d)" % (final_orphans - baseline_orphans))
	quit(u.finish())
