extends SceneTree
## Step 2b Integrated Quests, Chronicle Book, Worldline Viewer & Quest Director Headless Test Suite.
## Covers:
##   - FMT: Unified ChronicleFormat (M4 + M5 APIs)
##   - M4 : All M4 QuestData / QuestDirector / PlayerQuestLog / ChronicleBook / WorldlineView gates (Q1-Q4, Q6)
##   - M5 : All M5 M5QuestCatalog / M5BeatEngine / SituationDensityDirector gates (Q1-Q5)
##   - INT: CommandOps/CommandBus &"accept_quest", per-slot NoticeFeed surfacing,
##          full SaveGame Format-3 .rlmsav + GameSession (Chronicle + PLYR + QDIR) round-trips,
##          static lint (0 singletons, 0 raw RNG, 0 var_to_bytes/store_var),
##          and bit-identical deterministic run DIGEST across repeated runs!
##
## Run:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://quests/tests/test_quests_integrated.gd

const _DataRoot = preload("res://core/data_root.gd")
const _Rng = preload("res://core/rng.gd")
const _SaveGame = preload("res://core/save_game.gd")
const _NoticeFeed = preload("res://core/notice_feed.gd")
const _GameSession = preload("res://core/game_session.gd")
const _ChronicleFormat = preload("res://core/chronicle_format.gd")
const _PlayerSlots = preload("res://core/commands/player_slots.gd")
const _CommandBus = preload("res://core/commands/command_bus.gd")
const _CommandSource = preload("res://core/commands/command_source.gd")
const _CommandOps = preload("res://core/commands/command_ops.gd")
const _GameCommand = preload("res://core/commands/game_command.gd")

const _QuestData = preload("res://quests/quest_data.gd")
const _PlayerQuestLog = preload("res://quests/player_quest_log.gd")
const _QuestDirector = preload("res://quests/quest_director.gd")
const _Catalog = preload("res://quests/m5_quest_catalog.gd")
const _BeatEngine = preload("res://quests/m5_beat_engine.gd")
const _DensityDirector = preload("res://quests/density_director.gd")
const _ChronicleBook = preload("res://ui/chronicle_book.gd")
const _WorldlineView = preload("res://ui/worldline_view.gd")

const SINGLETON_PATTERNS := [
	[r'static var (the_)?player\b', "static player variable"], # lint-ignore
	[r'static var (local_)?(player|controller)s?\s*[:=]', "static player/controller store"], # lint-ignore
	[r'static var player_\w+', "static per-player store"], # lint-ignore
	[r'/root/(Player|player)\b', "fixed /root/Player path"], # lint-ignore
	[r'get_node(_or_null)?\("(%|\.\./)*Player"\)', "node path to Player"], # lint-ignore
	[r'get_first_node_in_group\(&?"player"\)', "player group lookup"], # lint-ignore
	[r'add_to_group\(&?"player"\)', "player group membership"], # lint-ignore
	[r'PlayerController\.(instance|current|singleton)', "controller singleton"], # lint-ignore
	[r'Engine\.(register|get)_singleton\(&?"Player', "engine player singleton"], # lint-ignore
	[r'\b(is_local_player|local_player)\b', "local-player singleton flag"], # lint-ignore
	[r'\bglobal_player\b', "global_player"], # lint-ignore
	[r'\bthe_player\b', "the_player"], # lint-ignore
	[r'\bcurrent_player\b', "current_player"], # lint-ignore
	[r'\bactive_player\b', "active_player"], # lint-ignore
	[r'\bPlayerSingleton\b', "PlayerSingleton"], # lint-ignore
	[r'\bget_player\s*\(', "get_player()"], # lint-ignore
	[r'\bPLAYER_INSTANCE\b', "PLAYER_INSTANCE"], # lint-ignore
]

const RNG_PATTERNS := [
	[r'(?<!\.)\brandi\s*\(', "unseeded randi()"], # lint-ignore
	[r'(?<!\.)\brandf\s*\(', "unseeded randf()"], # lint-ignore
	[r'(?<!\.)\brandi_range\s*\(', "unseeded randi_range()"], # lint-ignore
	[r'(?<!\.)\brandf_range\s*\(', "unseeded randf_range()"], # lint-ignore
	[r'(?<!\.)\brandomize\s*\(', "unseeded randomize()"], # lint-ignore
	[r'\bRandomNumberGenerator\b', "RandomNumberGenerator"], # lint-ignore
]

const SERIALIZATION_PATTERNS := [
	[r'\bvar_to_bytes\b', "var_to_bytes"], # lint-ignore
	[r'\bbytes_to_var\b', "bytes_to_var"], # lint-ignore
	[r'\bstore_var\s*\(', "store_var()"], # lint-ignore
	[r'\bget_var\s*\(', "get_var()"], # lint-ignore
]

var _passed := 0
var _failed := 0
var _digest_payload: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _check(gate: String, ok: bool, msg: String) -> void:
	if ok:
		_passed += 1
		print("  [PASS] [%s] %s" % [gate, msg])
	else:
		_failed += 1
		print("  [FAIL] [%s] %s" % [gate, msg])


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=========================================================================")
	print("REALMGDX STEP 2b — INTEGRATED QUESTS, BOOK, WORLDLINE & DIRECTOR SUITE")
	print("=========================================================================")

	var miss := _DataRoot.missing_error()
	_check("BOOT", miss == "", "DataRoot locates repo data cleanly (%s)" % _DataRoot.dir())
	if miss != "":
		quit(1)
		return

	# Section A: Unified ChronicleFormat
	_test_unified_chronicle_format()

	# Section B: Complete M4 suite
	var qdata := _QuestData.new()
	_m4_q1_data_and_surfaces(qdata)
	_m4_q2_live_chronicle_and_moot(qdata)
	_m4_q3_worldline_divergence()
	_m4_q4_two_player_isolation(qdata)
	_m4_q6_determinism(qdata)

	# Section C: Complete M5 suite
	var catalog := _Catalog.new()
	catalog.load_all()
	_m5_q1_catalog_and_templates(catalog)
	_m5_q2_multi_resolution_playthroughs(catalog)
	_m5_q3_density_director_pacing(catalog)
	_m5_q4_multiplayer_isolation(catalog)
	_m5_q5_save_load_and_adversarial(catalog)

	# Section D: Step 2b Integration Proofs (CommandOps, NoticeFeed, SaveGame v3 + GameSession, Lint)
	_int_command_ops_wiring(qdata, catalog)
	_int_notice_feed_wiring(qdata, catalog)
	_int_save_game_v3_and_session(qdata, catalog)
	_int_static_lint()

	var digest := _Rng.hash_variant(_digest_payload)
	var elapsed := Time.get_ticks_msec() - t0
	print("-------------------------------------------------------------------------")
	print("INTEGRATED QUESTS SUITE: %s (%d/%d passed, failed=%d, %d ms)" % [
		"PASS" if _failed == 0 else "FAIL",
		_passed,
		_passed + _failed,
		_failed,
		elapsed,
	])
	print("DIGEST=%s" % digest)
	print("=========================================================================")
	quit(0 if _failed == 0 else 1)


# ==============================================================================
# SECTION A — Unified ChronicleFormat (M4 + M5 APIs)
# ==============================================================================
func _test_unified_chronicle_format() -> void:
	print("-- Section A: Unified ChronicleFormat (M4 + M5 APIs) --")
	var consts_ok := _ChronicleFormat.TICKS_PER_HOUR == 60 \
		and _ChronicleFormat.TICKS_PER_DAY == 1440 \
		and _ChronicleFormat.TICKS_PER_MONTH == 43200 \
		and _ChronicleFormat.TICKS_PER_YEAR == 518400
	var m4_date := _ChronicleFormat.format_date_short("y  8 m01", -1)
	var m4_date_day := _ChronicleFormat.format_date_short("y  2 m03 d05", 1440 * (2 * 360 + 2 * 30 + 4))
	var m5_date_int := _ChronicleFormat.format_date_short(1440 * 40)
	var due_day := _ChronicleFormat.format_due_day(1440 * 40)
	var cal_tick := _ChronicleFormat.format_calendar_tick(1440 * 40)
	var tick_short := _ChronicleFormat.format_tick_short(1440 * 40)
	var ord_ok := _ChronicleFormat.ordinal(1) == "1st" and _ChronicleFormat.ordinal(2) == "2nd" \
		and _ChronicleFormat.ordinal(3) == "3rd" and _ChronicleFormat.ordinal(11) == "11th" \
		and _ChronicleFormat.ordinal(22) == "22nd"
	var cap_sent := _ChronicleFormat.capitalize_sentences("grain runs low. the miller waits! who will act?")
	var commas := _ChronicleFormat.format_int_commas(-1234567)
	var pl_ok := _ChronicleFormat.plural(1, "Settlement Diff") == "1 Settlement Diff" \
		and _ChronicleFormat.plural(3, "Settlement Diff") == "3 Settlement Diffs"
	var parsed_ev := _ChronicleFormat.parse_event_line("SITUATION   shortage opens at Draidor", 1440 * 10)
	var parsed_deed := _ChronicleFormat.parse_event_line("DEED   burned granary at Draidor", 1440 * 10)
	var why_fmt := _ChronicleFormat.format_why_line("  y  8 m01  DEED   burned granary  ")

	var fmt_ok := consts_ok \
		and m4_date == "Y8 M01" \
		and m4_date_day == "Y2 M03 D05" \
		and m5_date_int == "Y0 M02 D11" \
		and due_day == "11th of Seedmoon, Year 0" \
		and cal_tick == "Day 11 of Seedmoon, Year 0" \
		and tick_short == "Y0 M02 D11" \
		and ord_ok \
		and cap_sent == "Grain runs low. The miller waits! Who will act?" \
		and commas == "-1,234,567" \
		and pl_ok \
		and String(parsed_ev["tag"]) == "SITUATION" \
		and String(parsed_deed["tag"]) == "DEED" \
		and String(parsed_deed["tag_label"]) == "Deed" \
		and why_fmt.find("y  8") == -1 and why_fmt.find("Y8 M01") != -1
	_check("FMT", fmt_ok,
		"Unified ChronicleFormat passes all M4 & M5 APIs (m4='%s', m5='%s', cal='%s', commas='%s')" % [
			m4_date, m5_date_int, cal_tick, commas
		])
	_digest_payload["fmt"] = {
		"m4_date": m4_date, "m4_date_day": m4_date_day, "m5_date_int": m5_date_int,
		"cal_tick": cal_tick, "cap_sent": cap_sent, "commas": commas, "why_fmt": why_fmt,
	}


# ==============================================================================
# SECTION B — Complete M4 Quests, Book & Worldline Suite
# ==============================================================================
func _m4_q1_data_and_surfaces(qdata: _QuestData) -> void:
	print("-- M4-Q1: 6 M4 Quest Kinds, Templates & Surface Forms (+ Negative Control) --")
	var loaded := qdata.load_all()
	var val := qdata.validate_all()
	_check("M4-Q1", loaded and bool(val["ok"]),
		"QuestData loads & validates all 6 M4 kinds (story=%d, dark=%d, ladders=%d, errors=%d)" % [
			qdata.story_templates.size(), qdata.dark_templates.size(), qdata.clock_ladders.size(), (val["errors"] as Array).size()
		])

	var dir := _QuestDirector.new(qdata, 1)
	var sample_ctx := {
		"settlement_names": {101: "Belorgard", 102: "Draidor", 103: "Ashilwyn"},
		"settlements_by_id": {101: {"id": 101, "name": "Belorgard", "famine": true, "unrest": 0.35, "ruined": 1}},
		"notables_by_id": {
			201: {"id": 201, "name": "Reeve Aldwin", "role": "official", "residence": 101},
			202: {"id": 202, "name": "Maren Miller", "role": "merchant", "residence": 101},
			203: {"id": 203, "name": "Osric Cooper", "role": "farmer", "residence": 101},
		},
		"notables_by_settlement": {
			101: [
				{"id": 201, "name": "Reeve Aldwin", "role": "official", "residence": 101},
				{"id": 202, "name": "Maren Miller", "role": "merchant", "residence": 101},
				{"id": 203, "name": "Osric Cooper", "role": "farmer", "residence": 101},
			],
		},
		"caravans_by_id": {
			301: {"id": 301, "origin": 102, "destination": 101, "status": "trade", "progress": 420},
		},
	}

	var sit_fixtures := [
		{"id": 9001, "kind_token": "shortage", "state_token": "open", "place": 101, "created": 1000000, "clock_start": 1000000, "due": 1011520, "days_remaining": 4, "ticks_remaining": 5760, "ladder_token": "standard", "clock_stage_token": "boil", "urgency": 0.62, "subkind": 0, "wanting": [201], "subjects": [101]},
		{"id": 9002, "kind_token": "threat", "state_token": "open", "place": 101, "created": 1000000, "clock_start": 1000000, "due": 1007200, "days_remaining": 2, "ticks_remaining": 2880, "ladder_token": "recurring", "clock_stage_token": "simmer", "strikes": 1, "urgency": 0.74, "subkind": 0, "wanting": [201], "subjects": [101, 203]},
		{"id": 9003, "kind_token": "caravan_missing", "state_token": "open", "place": 101, "created": 1000000, "clock_start": 1000000, "due": 1008640, "days_remaining": 3, "ticks_remaining": 4320, "ladder_token": "standard", "clock_stage_token": "crisis", "urgency": 0.81, "subkind": 0, "wanting": [202], "subjects": [301]},
		{"id": 9004, "kind_token": "feud", "state_token": "open", "place": 101, "created": 1000000, "clock_start": 1000000, "due": 1008640, "days_remaining": 3, "ticks_remaining": 4320, "ladder_token": "recurring", "clock_stage_token": "simmer", "strikes": 1, "urgency": 0.55, "subkind": 0, "wanting": [202, 203], "subjects": [202, 203]},
		{"id": 9005, "kind_token": "debt", "state_token": "open", "place": 101, "created": 1000000, "clock_start": 1000000, "due": 1014400, "days_remaining": 6, "ticks_remaining": 8640, "ladder_token": "standard", "clock_stage_token": "boil", "urgency": 0.52, "subkind": 0, "wanting": [202, 203], "subjects": [203, 202]},
		{"id": 9006, "kind_token": "missing_person", "state_token": "open", "place": 101, "created": 1000000, "clock_start": 1000000, "due": 1010080, "days_remaining": 3, "ticks_remaining": 4320, "ladder_token": "standard", "clock_stage_token": "boil", "urgency": 0.66, "subkind": 0, "wanting": [201], "subjects": [203]},
	]

	var kinds_materialized := 0
	var total_leaks := 0
	var active_comps := 0
	var mat_hashes: Array[String] = []
	for sf: Dictionary in sit_fixtures:
		var q := dir.materialize_situation(sf, sample_ctx, 1005760)
		var sv := _QuestData.validate_quest_surface(q)
		if bool(sv["ok"]):
			kinds_materialized += 1
		else:
			total_leaks += (sv["leaks"] as Array).size() + (sv["missing"] as Array).size()
		if not (q.get("active_complication", {}) as Dictionary).is_empty():
			active_comps += 1
		mat_hashes.append(_Rng.hash_variant(q))
	_check("M4-Q1", kinds_materialized == 6 and total_leaks == 0 and active_comps == 6,
		"All 6/6 M4 quest kinds materialize cleanly with 0 unresolved token leaks and active complications (%d/6)" % kinds_materialized)

	# Negative control: corrupt tokens, dev-doc leaks, and missing kind
	var bad_render := _QuestData.render_text("Bring {missing_good} to #unknown_place# for $ghost_giver", {"place": "Belorgard"})
	var bad_quest := {"surfaces": {"title": "Broken {token}", "objective": "Find #ghost#", "giver_stance": "hi", "giver_offer": "ok", "giver_thanks": "thx", "giver_moot": "moot", "ambient_rumour": "r", "ambient_bark": "b", "journal_full": "j", "journal_light": "jl", "journal_none": "jn", "approaches": [{"approach": "pay", "pitch": "Pay {bad}"}]}}
	var bad_sv := _QuestData.validate_quest_surface(bad_quest)
	var bad_doc_quest := {
		"surfaces": {"title": "Fine", "objective": "Fine", "giver_stance": "hi", "giver_offer": "ok", "giver_thanks": "thx", "giver_moot": "moot", "ambient_rumour": "r", "ambient_bark": "b", "journal_full": "j", "journal_light": "jl", "journal_none": "jn", "approaches": [{"approach": "pay", "pitch": "Pay"}], "beat_lines": [{"beat_idx": 0, "text": "MatterSim enters POL_Succession"}]},
		"active_complication": {"title": "Comp", "summary": "New bandit camp Site (template the_bigger_fish)"},
	}
	var bad_doc_sv := _QuestData.validate_quest_surface(bad_doc_quest)
	var bad_data := _QuestData.new()
	bad_data.load_all()
	bad_data.quest_kinds.erase("recover_caravan")
	var bad_val := bad_data.validate_all()
	_check("M4-Q1", (not bool(bad_render["ok"])) and (bad_render["unresolved"] as Array).size() == 3 and (not bool(bad_sv["ok"])) and (not bool(bad_doc_sv["ok"])) and (not bool(bad_val["ok"])),
		"Negative control: corrupt tokens (%d leaked), dev-doc leaks (%d caught), and missing kind rejected cleanly" % [
			(bad_render["unresolved"] as Array).size(), (bad_doc_sv["leaks"] as Array).size()
		])

	# Sweep all 28 M4 templates + live seeds 1..5
	var seen_templates := {}
	var sweep_leaks: Array[String] = []
	var wolf_ok := true
	var grammar_ok := true
	var pronoun_ok := true
	for sit_idx in sit_fixtures.size():
		var base_sf: Dictionary = sit_fixtures[sit_idx]
		for offset in 150:
			var sf := base_sf.duplicate(true)
			sf["id"] = 20000 + sit_idx * 200 + offset
			if String(sf["kind_token"]) == "threat" and offset % 2 == 1:
				sf["subkind"] = 1
			var q := dir.materialize_situation(sf, sample_ctx, 1005760)
			seen_templates[String(q.get("template_id", ""))] = true
			var sv := _QuestData.validate_quest_surface(q)
			if not bool(sv["ok"]):
				for lk: String in sv["leaks"]:
					sweep_leaks.append("%s/%s:%s" % [String(q["quest_kind"]), String(q["template_id"]), lk])
			if String(sf["kind_token"]) == "threat" and int(sf["subkind"]) == 1:
				var title_s := String((q.get("surfaces", {}) as Dictionary).get("title", ""))
				if title_s.findn("barrow-dead") != -1 or title_s.findn("goblin") != -1 or title_s.findn("troll") != -1:
					wolf_ok = false
			var notice_s := String((q.get("surfaces", {}) as Dictionary).get("notice", ""))
			if notice_s.find("the Day ") != -1 or notice_s.find(". bandits ") != -1 or notice_s.find(". wolves ") != -1 or notice_s.find(". outlaws ") != -1 or notice_s.find(". brigands ") != -1:
				grammar_ok = false
			if String(q.get("quest_kind", "")) == "end_feud":
				var obj_s := String((q.get("surfaces", {}) as Dictionary).get("objective", ""))
				if obj_s.find("Osric Cooper keeps what is hers") != -1 or obj_s.find("Maren Miller keeps what is his") != -1:
					pronoun_ok = false
	var live_sweep_count := 0
	if ClassDB.class_exists("Chronicle"):
		for s_seed in range(1, 6):
			var ch_sw: Object = ClassDB.instantiate("Chronicle")
			ch_sw.set_threads(4)
			if ch_sw.create(_DataRoot.preset_path("old_empire"), s_seed, _DataRoot.schema_path()):
				ch_sw.run_years(3)
				var d_sw := _QuestDirector.new(qdata, s_seed)
				d_sw.sync(ch_sw, null, 0)
				for q: Dictionary in d_sw.get_all_quests():
					live_sweep_count += 1
					var sv := _QuestData.validate_quest_surface(q)
					if not bool(sv["ok"]):
						for lk: String in sv["leaks"]:
							sweep_leaks.append("seed%d/%s:%s" % [s_seed, String(q["quest_id"]), lk])
	_check("M4-Q1", sweep_leaks.is_empty() and seen_templates.size() >= 28 and wolf_ok and grammar_ok and pronoun_ok,
		"Zero dev-doc/token/grammar/pronoun leaks across %d/28 M4 templates + %d live quests (seeds 1..5); wolf subkind=1 consistent" % [
			seen_templates.size(), live_sweep_count
		])

	# Edge-case safety: missing settlement & negative clock clamp
	var edge_sit := {"id": 99901, "kind_token": "shortage", "state_token": "open", "place": 999999, "created": 1000, "clock_start": 1000, "due": 5000, "ticks_remaining": -50, "days_remaining": -3, "ladder_token": "standard", "clock_stage_token": "due", "urgency": 0.9, "subkind": 0, "wanting": [], "subjects": []}
	var edge_q := dir.materialize_situation(edge_sit, {}, 5000)
	var edge_cl: Dictionary = edge_q.get("clock", {})
	var no_hardcoded := String(edge_q.get("settlement_name", "")) != "Belorgard" and String(edge_q.get("origin_name", "")) != "Ashilwyn"
	var clamped_ok := int(edge_cl.get("ticks_remaining", -1)) == 0 and int(edge_cl.get("days_remaining", -1)) == 0
	_check("M4-Q1", no_hardcoded and clamped_ok,
		"Edge-case safety: missing settlement avoids hardcoded names & negative clocks clamp to 0")
	_digest_payload["m4_q1"] = {"mat_hashes": mat_hashes, "seen_templates": seen_templates.size(), "live_sweep": live_sweep_count}


func _m4_q2_live_chronicle_and_moot(qdata: _QuestData) -> void:
	print("-- M4-Q2: Live Chronicle DLL, Visible Clocks & Organic MOOT (+ Negative Control) --")
	var has_classes := ClassDB.class_exists("Chronicle") and ClassDB.class_exists("ChronicleView")
	_check("M4-Q2", has_classes, "Live GDExtension classes registered (Chronicle + ChronicleView)")
	if not has_classes:
		return

	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	var created: bool = bool(ch.create(_DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path()))
	var h0 := String(ch.state_hash())
	var v: Object = ch.view()
	var view_safe: bool = (v != null) and (not v.has_method("get_seed")) and (not v.has_method("world_seed"))
	# The year-0 golden of chronicle/tests/goldens/old_empire.golden. It moved from 0x5b9e0046949f886f on 2026-12-21, by two
	# blessed commits (61344e4ce politics.model, 64f531cf1 economy.model): a new knob is part of the hashed KNOB chunk. The
	# history did not move: event logs of every preset byte-identical before each bless (goldens/CHANGELOG.md).
	_check("M4-Q2", created and h0 == "0x70b775e428ccd866" and view_safe,
		"old_empire seed 1 y0 hash matches golden (%s) & ChronicleView is read-only/seed-free" % h0)

	ch.run_years(8)
	var log := _PlayerQuestLog.new()
	log.ensure_slot(0)
	log.ensure_slot(1)
	var slot1_hash_before := log.slot_hash(1)

	var dir := _QuestDirector.new(qdata, 1)
	var dir_stale := _QuestDirector.new(qdata, 1)
	dir_stale.moot_sync_enabled = false

	dir.sync(ch, log, 0)
	dir_stale.sync(ch, null, 0)

	var active0 := dir.get_quests_by_state("active")
	var clock_ok := not active0.is_empty()
	var ladders_seen := {}
	var initial_days := {}
	for q: Dictionary in active0:
		var cl: Dictionary = q["clock"]
		var sv := _QuestData.validate_quest_surface(q)
		clock_ok = clock_ok and int(cl["ticks_remaining"]) > 0 and int(cl["days_remaining"]) > 0 \
			and String(cl["urgency_tier"]) in ["calm", "pressing", "critical", "expired"] \
			and String(cl["clock_kind"]) in ["standard", "recurring"] and bool(sv["ok"])
		ladders_seen[String(cl["clock_kind"])] = true
		initial_days[String(q["quest_id"])] = int(cl["days_remaining"])
		log.accept_quest(0, q, int(ch.get_tick()))

	_check("M4-Q2", clock_ok and active0.size() >= 3 and ladders_seen.has("standard") and ladders_seen.has("recurring"),
		"y8 active Chronicle Situations materialized (%d quests, clocks=%s, 0 token leaks)" % [
			active0.size(), str(ladders_seen.keys())
		])

	var countdown_seen := false
	var complication_seen := false
	var moot_quests: Array[Dictionary] = []
	var moot_day := -1

	for d_i in range(1, 46):
		ch.advance_days(1)
		var sr := dir.sync(ch, log, 0)
		dir_stale.sync(ch, null, 0)

		for q: Dictionary in dir.get_quests_by_state("active"):
			var qid := String(q["quest_id"])
			var cl: Dictionary = q["clock"]
			if initial_days.has(qid) and int(cl["days_remaining"]) < int(initial_days[qid]):
				countdown_seen = true
			if not (q.get("active_complication", {}) as Dictionary).is_empty():
				complication_seen = true
			log.accept_quest(0, q, int(ch.get_tick()))

		for mq_id: String in sr["newly_moot"]:
			moot_quests.append(dir.get_quest(mq_id))
			if moot_day < 0:
				moot_day = d_i
		if countdown_seen and complication_seen and not moot_quests.is_empty():
			break

	_check("M4-Q2", countdown_seen and complication_seen,
		"Visible clock ticks down across game days & deterministic complication activates cleanly")

	var moot_ok := false
	var first_moot_id := ""
	var first_moot_closed_tick := -1
	if not moot_quests.is_empty():
		var mq: Dictionary = moot_quests[0]
		var qid := String(mq["quest_id"])
		first_moot_id = qid
		first_moot_closed_tick = int(mq.get("closed_tick", -1))
		var s0_entry := log.get_entry(0, qid)
		var cause_txt := String(mq.get("moot_cause", ""))
		var why_arr: Array = mq.get("why", [])
		var not_self_ref := (cause_txt.find("SITUATION") == -1) and (cause_txt.find(" opens ") == -1)
		moot_ok = (String(mq["state"]) == "moot") and (not cause_txt.is_empty()) and not_self_ref and (why_arr.size() >= 2) \
			and (String(s0_entry.get("status", "")) == "moot") and (not String(s0_entry.get("moot_cause", "")).is_empty()) \
			and (log.slot_hash(1) == slot1_hash_before)
	_check("M4-Q2", moot_ok,
		"Organic MOOT recorded with non-self-referential why() cause & Slot 1 untouched (day=+%d, qid=%s)" % [moot_day, first_moot_id])

	# Tick stability across subsequent sync() calls
	var tracked_comp_qid := ""
	var tracked_comp_tick := -1
	for aq: Dictionary in dir.get_quests_by_state("active"):
		var ac: Dictionary = aq.get("active_complication", {})
		if not ac.is_empty() and int(ac.get("surfaced_tick", -1)) >= 0:
			tracked_comp_qid = String(aq["quest_id"])
			tracked_comp_tick = int(ac["surfaced_tick"])
			break
	ch.advance_days(1)
	dir.sync(ch, log, 0)
	ch.advance_days(1)
	dir.sync(ch, log, 0)
	var moot_after := dir.get_quest(first_moot_id) if not first_moot_id.is_empty() else {}
	var closed_tick_stable := first_moot_closed_tick >= 0 and int(moot_after.get("closed_tick", -2)) == first_moot_closed_tick
	var comp_tick_stable := true
	if not tracked_comp_qid.is_empty():
		var aq_after := dir.get_quest(tracked_comp_qid)
		var ac_after: Dictionary = aq_after.get("active_complication", {})
		if not ac_after.is_empty():
			comp_tick_stable = int(ac_after.get("surfaced_tick", -2)) == tracked_comp_tick
	_check("M4-Q2", closed_tick_stable and comp_tick_stable,
		"Tick stability: closed_tick (%d) & active_complication.surfaced_tick (%d) do not drift" % [
			first_moot_closed_tick, tracked_comp_tick
		])

	# PlayerQuestLog guards
	var adv_log := _PlayerQuestLog.new()
	var accept_moot_rejected := not adv_log.accept_quest(1, moot_after, int(ch.get_tick()))
	var neg_slot_rejected := adv_log.ensure_slot(-1).is_empty() and (not adv_log.has_slot(-1)) and (not (-1 in adv_log.slot_ids())) and (adv_log.allocate_seq(-1) == -1)
	var synth_active := {"quest_id": "q_adv_test", "situation_id": 77, "state": "active", "surfaces": {"title": "Test", "objective": "Obj", "journal_full": "J"}, "clock": {"days_remaining": 3}}
	var ok_acc := adv_log.accept_quest(0, synth_active, 100)
	var ok_moot := adv_log.mark_moot(0, "q_adv_test", 200, "Expired", "Handled elsewhere", [])
	var overwrite_complete_rejected := not adv_log.complete_quest(0, "q_adv_test", 300, "Should fail", [], true)
	var overwrite_fail_rejected := not adv_log.fail_quest(0, "q_adv_test", 300, "Should fail", [])
	var pin_closed_rejected := not adv_log.pin_quest(0, "q_adv_test")
	var status_preserved := String(adv_log.get_entry(0, "q_adv_test").get("status", "")) == "moot"
	_check("M4-Q2", accept_moot_rejected and neg_slot_rejected and ok_acc and ok_moot and overwrite_complete_rejected and overwrite_fail_rejected and pin_closed_rejected and status_preserved,
		"PlayerQuestLog guards: reject accept(moot), terminal overwrites, pin(closed), and negative slot IDs")

	# Negative control: moot_sync=false leaves stale active quests
	var stale_clean := dir.find_stale_active_quests(ch)
	var stale_broken := dir_stale.find_stale_active_quests(ch)
	_check("M4-Q2", stale_clean.is_empty() and not stale_broken.is_empty(),
		"Negative control: moot_sync=false leaves %d stale active quest(s) caught by freshness check" % stale_broken.size())
	_digest_payload["m4_q2"] = {"h0": h0, "moot_id": first_moot_id, "moot_closed_tick": first_moot_closed_tick, "slot0_hash": log.slot_hash(0)}


func _m4_q3_worldline_divergence() -> void:
	print("-- M4-Q3: Worldline Divergence (All Signature Deeds + UI Regressions + Negative Control) --")
	if not ClassDB.class_exists("Chronicle"):
		_check("M4-Q3", false, "Chronicle GDExtension not registered")
		return
	var s1: int = (3 << 56) | 1

	var r_burn := _WorldlineView.run_scenario({
		"preset": "old_empire", "seed": 1, "jump_in_year": 2, "settlement_id": s1,
		"deed": "burn_granary", "forward_days": 5, "player_slot": 0, "amount": 90,
	})
	var g_burn: Dictionary = (r_burn.get("price_deltas", [{}]) as Array)[0]
	var burn_short_opened := false
	for sd: Dictionary in r_burn.get("situation_diffs", []):
		if String(sd["kind"]) == "shortage" and String(sd["player_state"]) == "open" and bool(sd["player_linked"]):
			burn_short_opened = true
	var burn_ok := bool(r_burn["ok"]) and bool(r_burn["diverged"]) \
		and float(g_burn["player_price"]) > float(g_burn["control_price"]) * 5.0 \
		and burn_short_opened and int(r_burn["summary_metrics"]["worldline_event_count"]) >= 2 \
		and int(r_burn["summary_metrics"]["max_why_depth"]) >= 2 \
		and bool(r_burn["chronicle_book_diff"]["distinct"])
	_check("M4-Q3", burn_ok,
		"burn_granary (%s y2+5d): grain %.2f->%.2f (%+.0f%%), shortage opened, book distinct" % [
			String(r_burn["scenario"]["settlement_name"]), float(g_burn["control_price"]),
			float(g_burn["player_price"]), float(g_burn["pct_change"])
		])

	var r_deliv := _WorldlineView.run_scenario({
		"preset": "old_empire", "seed": 1, "jump_in_year": 8, "settlement_id": 0,
		"deed": "deliver_grain", "forward_days": 3, "player_slot": 0, "amount": 4000,
	})
	var g_deliv: Dictionary = (r_deliv.get("price_deltas", [{}]) as Array)[0]
	var deliv_resolved := false
	for sd: Dictionary in r_deliv.get("situation_diffs", []):
		if String(sd["kind"]) == "shortage" and String(sd["player_state"]) == "resolved" and bool(sd["player_linked"]):
			deliv_resolved = true
	var deliv_ok := bool(r_deliv["ok"]) and bool(r_deliv["diverged"]) \
		and float(g_deliv["delta"]) < -0.10 \
		and deliv_resolved and int(r_deliv["summary_metrics"]["worldline_event_count"]) >= 2 \
		and int(r_deliv["summary_metrics"]["max_why_depth"]) >= 2 \
		and bool(r_deliv["chronicle_book_diff"]["distinct"])
	_check("M4-Q3", deliv_ok,
		"deliver_grain (%s y8+3d): grain %.2f->%.2f (%+.1f%%), organic shortage resolved" % [
			String(r_deliv["scenario"]["settlement_name"]), float(g_deliv["control_price"]),
			float(g_deliv["player_price"]), float(g_deliv["pct_change"])
		])

	var r_raid := _WorldlineView.run_scenario({
		"preset": "old_empire", "seed": 1, "jump_in_year": 2, "settlement_id": 0,
		"deed": "raid_caravan", "forward_days": 5, "player_slot": 0,
	})
	var raid_cm_opened := false
	for sd: Dictionary in r_raid.get("situation_diffs", []):
		if String(sd["kind"]) == "caravan_missing" and bool(sd["player_linked"]):
			raid_cm_opened = true
	var raid_ok := bool(r_raid["ok"]) and bool(r_raid["diverged"]) \
		and float(r_raid["summary_metrics"]["max_abs_price_delta"]) > 0.01 \
		and raid_cm_opened and int(r_raid["summary_metrics"]["worldline_event_count"]) >= 2 \
		and int(r_raid["summary_metrics"]["max_why_depth"]) >= 2 \
		and bool(r_raid["chronicle_book_diff"]["distinct"])
	_check("M4-Q3", raid_ok,
		"raid_caravan (%s y2+5d): max_price_delta=%.2f, caravan_missing opened, car_diffs=%d" % [
			String(r_raid["scenario"]["settlement_name"]), float(r_raid["summary_metrics"]["max_abs_price_delta"]),
			int(r_raid["summary_metrics"]["caravan_diff_count"])
		])

	var r_kill := _WorldlineView.run_scenario({
		"preset": "old_empire", "seed": 1, "jump_in_year": 8, "settlement_id": 0,
		"deed": "kill_bandit_captain", "forward_days": 3, "player_slot": 0,
	})
	var kill_resolved := false
	for sd: Dictionary in r_kill.get("situation_diffs", []):
		if String(sd["kind"]) == "threat" and String(sd["player_state"]) == "resolved" and bool(sd["player_linked"]):
			kill_resolved = true
	var kill_ok := bool(r_kill["ok"]) and bool(r_kill["diverged"]) \
		and kill_resolved and int(r_kill["summary_metrics"]["worldline_event_count"]) >= 2 \
		and int(r_kill["summary_metrics"]["max_why_depth"]) >= 2 \
		and bool(r_kill["chronicle_book_diff"]["distinct"])
	_check("M4-Q3", kill_ok,
		"kill_bandit_captain (%s y8+3d): threat resolved, book distinct" % String(r_kill["scenario"]["settlement_name"]))

	var r_noop := _WorldlineView.run_scenario({
		"preset": "old_empire", "seed": 1, "jump_in_year": 2, "settlement_id": s1,
		"deed": "none", "forward_days": 5, "player_slot": 0,
	})
	var noop_ok := bool(r_noop["ok"]) and (not bool(r_noop["diverged"])) \
		and String(r_noop["control"]["state_hash"]) == String(r_noop["player"]["state_hash"]) \
		and float(r_noop["summary_metrics"]["max_abs_price_delta"]) == 0.0 \
		and int(r_noop["summary_metrics"]["situation_diff_count"]) == 0 \
		and int(r_noop["summary_metrics"]["worldline_event_count"]) == 0 \
		and (not bool(r_noop["chronicle_book_diff"]["distinct"]))
	_check("M4-Q3", noop_ok,
		"Negative control (Control vs Control): 0 divergence, identical hash=%s" % String(r_noop["control"]["state_hash"]))

	# WorldlineView UI regressions
	var closed_clocks_clean := true
	for rep: Dictionary in [r_burn, r_deliv, r_raid, r_kill]:
		for sd: Dictionary in rep.get("situation_diffs", []):
			if String(sd["control_state"]) != "open" and int(sd["control_days"]) >= 0:
				closed_clocks_clean = false
			if String(sd["player_state"]) != "open" and int(sd["player_days"]) >= 0:
				closed_clocks_clean = false
	var burn_view := _WorldlineView.new()
	burn_view._ensure_ui()
	burn_view.report = r_burn
	burn_view._render_ui()
	var burn_joined := "\n".join(_collect_label_texts(burn_view))
	burn_view.free()
	var burn_towns := (r_burn["settlement_diffs"] as Array).size()      # the town that burned, and whom it touches
	var burn_ui_ok := (burn_joined.find("Ruined +0") == -1) \
		and (burn_joined.find("Famine: NO → YES") != -1) \
		and burn_joined.contains("  |  %s  |  " % VoiceWords.count(burn_towns, "Settlement Diff")) \
		and (burn_joined.find("78,326") != -1) and (burn_joined.find("y  2") == -1)

	var noop_view := _WorldlineView.new()
	noop_view._ensure_ui()
	noop_view.report = r_noop
	noop_view._render_ui()
	var noop_joined := "\n".join(_collect_label_texts(noop_view))
	noop_view.free()
	var noop_ui_ok := (noop_joined.find(" = ") != -1) and (noop_joined.find("≠") == -1)

	var raid_cars: Array = r_raid.get("caravan_diffs", [])
	var raid_car_ok := not raid_cars.is_empty()
	if raid_car_ok:
		var top_car: Dictionary = raid_cars[0]
		var top_line := _WorldlineView._format_caravan_diff_line(top_car)
		var has_visible_shift := (String(top_car["control_status"]) != String(top_car["player_status"])) \
			or (int(top_car["control_dest"]) != int(top_car["player_dest"])) \
			or absf(float(top_car["cargo_delta"])) >= 0.5 \
			or int(top_car["cooldown_delta_days"]) != 0
		var cd_test_line := _WorldlineView._format_caravan_diff_line({"id": 18, "control_status": "idle", "player_status": "idle", "control_dest_name": "Home", "player_dest_name": "Home", "cargo_delta": 0.0, "cooldown_delta_days": 25})
		raid_car_ok = has_visible_shift and (not top_line.is_empty()) and (cd_test_line.find("Rebuild Cooldown +25d") != -1)

	_check("M4-Q3", closed_clocks_clean and burn_ui_ok and noop_ui_ok and raid_car_ok,
		"WorldlineView UI regressions: closed clocks hidden, Famine NO->YES, Ruined +0 hidden, '=' on IDENTICAL, raid_caravan diff prioritized")
	_digest_payload["m4_q3"] = {
		"burn_plr": String(r_burn["player"]["state_hash"]),
		"deliv_plr": String(r_deliv["player"]["state_hash"]),
		"raid_plr": String(r_raid["player"]["state_hash"]),
		"kill_plr": String(r_kill["player"]["state_hash"]),
		"noop_ctl": String(r_noop["control"]["state_hash"]),
	}


func _m4_q4_two_player_isolation(qdata: _QuestData) -> void:
	print("-- M4-Q4: 2-Player Slot Isolation, Attribution & ChronicleBook Regressions --")
	if not ClassDB.class_exists("Chronicle"):
		_check("M4-Q4", false, "Chronicle GDExtension not registered")
		return
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	ch.create(_DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path())
	ch.run_years(8)

	var s1: int = (3 << 56) | 1
	var s4: int = (3 << 56) | 4
	var dir := _QuestDirector.new(qdata, 1)
	var log := _PlayerQuestLog.new()
	var slots := _PlayerSlots.new()
	log.ensure_slot(0)
	log.ensure_slot(1)
	var p0_row := dir.ensure_player_joined_slots(ch, slots, 0, s4)
	var p1_row := dir.ensure_player_joined_slots(ch, slots, 1, s1)
	_check("M4-Q4", int(p0_row.get("person", 0)) != 0 and int(p1_row.get("person", 0)) != 0 \
		and int(p0_row["person"]) != int(p1_row["person"]) and slots.is_active(0) and slots.is_active(1),
		"Chronicle & PlayerSlots joined 2 distinct slots (slot0=%d, slot1=%d)" % [int(p0_row.get("person", 0)), int(p1_row.get("person", 0))])

	dir.sync(ch, log, 0)
	var active := dir.get_quests_by_state("active")
	var slot1_hash_before := log.slot_hash(1)
	var slot1_bm_before := log.get_chronicle_bookmark(1, s4)

	var threat_q := {}
	var other_q := {}
	for q: Dictionary in active:
		if String(q["quest_kind"]) == "clear_threat" and int(q["settlement_id"]) == s4:
			threat_q = q
		elif other_q.is_empty():
			other_q = q
	log.accept_quest(0, threat_q, int(ch.get_tick()))
	if not other_q.is_empty():
		log.accept_quest(0, other_q, int(ch.get_tick()))
		log.pin_quest(0, String(other_q["quest_id"]))
	log.record_rumor(0, {
		"rumor_id": "rumor_s4_1", "situation_id": int(threat_q.get("situation_id", 0)),
		"settlement_id": s4, "tick": int(ch.get_tick()), "text": String((threat_q.get("surfaces", {}) as Dictionary).get("ambient_rumour", "")),
	})

	var book := _ChronicleBook.new()
	book.open_for_player_slots(ch, s4, slots, 0, log)
	book.set_chapter(2, 0)
	book.next_page(0)
	book.free()

	dir.deed_kill_bandit_captain(ch, 0, s4, int(threat_q.get("situation_id", 0)), log)
	ch.advance_days(2)
	dir.sync(ch, log, 0)

	var slot0_resolved := String(log.get_entry(0, String(threat_q.get("quest_id", ""))).get("status", "")) == "completed"
	var slot1_hash_after := log.slot_hash(1)
	var slot1_bm_after := log.get_chronicle_bookmark(1, s4)
	_check("M4-Q4", slot0_resolved and slot1_hash_before == slot1_hash_after and slot1_bm_before == slot1_bm_after,
		"Slot 0 completed quest & bookmarked ChronicleBook while Slot 1 stayed 100%% isolated")

	var slot0_hash_mid := log.slot_hash(0)
	if not other_q.is_empty():
		log.accept_quest(1, other_q, int(ch.get_tick()))
	log.set_chronicle_bookmark(1, s1, 1, 0)
	_check("M4-Q4", log.slot_hash(0) == slot0_hash_mid and log.slot_hash(1) != slot1_hash_before,
		"Reverse isolation: Slot 1 quest acceptance & bookmarking never mutate Slot 0")

	# Departed slot rejection
	var ch_leave: Object = ClassDB.instantiate("Chronicle")
	ch_leave.set_threads(4)
	ch_leave.create(_DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path())
	ch_leave.run_years(2)
	var dir_leave := _QuestDirector.new(qdata, 1)
	var log_leave := _PlayerQuestLog.new()
	dir_leave.ensure_player_joined(ch_leave, 0, s1)
	dir_leave.ensure_player_joined(ch_leave, 1, s1)
	ch_leave.player_leave(1, 1)
	ch_leave.run_to_tick(int(ch_leave.get_tick()) + 2)
	var grain_before_leave: float = float((ch_leave.view().prices(s1)["goods"] as Array)[0]["price"])
	var burn_rej := dir_leave.deed_burn_building(ch_leave, 1, s1, "grain", 90, 0, log_leave)
	var cmd_rej := dir_leave.submit_command_for_slot(ch_leave, 1, 4, PackedInt64Array(), log_leave)
	ch_leave.advance_days(2)
	var grain_after_leave: float = float((ch_leave.view().prices(s1)["goods"] as Array)[0]["price"])
	var leave_sits_open := 0
	for s_row: Dictionary in ch_leave.view().get_active_situations(s1):
		if String(s_row.get("kind_token", "")) == "shortage":
			leave_sits_open += 1
	_check("M4-Q4", (not bool(burn_rej["ok"])) and (not bool(cmd_rej["ok"])) and leave_sits_open == 0 and grain_after_leave < grain_before_leave * 2.0,
		"Inactive/departed slot rejection: player_leave(1) blocks deeds & commands cleanly")

	# Shared-quest multiplayer attribution
	var ch_shared: Object = ClassDB.instantiate("Chronicle")
	ch_shared.set_threads(4)
	ch_shared.create(_DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path())
	ch_shared.run_years(8)
	var dir_shared := _QuestDirector.new(qdata, 1)
	var log_shared := _PlayerQuestLog.new()
	dir_shared.ensure_player_joined(ch_shared, 0, s4)
	dir_shared.ensure_player_joined(ch_shared, 1, s4)
	dir_shared.sync(ch_shared, log_shared, 0)
	var sh_threat := {}
	for q: Dictionary in dir_shared.get_quests_by_state("active"):
		if String(q["quest_kind"]) == "clear_threat" and int(q["settlement_id"]) == s4:
			sh_threat = q
			break
	var sh_qid := String(sh_threat.get("quest_id", ""))
	log_shared.accept_quest(0, sh_threat, int(ch_shared.get_tick()))
	log_shared.accept_quest(1, sh_threat, int(ch_shared.get_tick()))
	dir_shared.deed_kill_bandit_captain(ch_shared, 0, s4, int(sh_threat.get("situation_id", 0)), log_shared)
	ch_shared.advance_days(2)
	dir_shared.sync(ch_shared, log_shared, 0)
	var sh_e0 := log_shared.get_entry(0, sh_qid)
	var sh_e1 := log_shared.get_entry(1, sh_qid)
	var attr_ok := String(sh_e0.get("status", "")) == "completed" and bool(sh_e0.get("player_linked", false)) and int(sh_e0.get("resolved_by_slot", -1)) == 0 \
		and String(sh_e1.get("status", "")) == "moot" and (not bool(sh_e1.get("player_linked", true))) and int(sh_e1.get("resolved_by_slot", -1)) == 0 \
		and not String(sh_e1.get("moot_cause", "")).is_empty()
	_check("M4-Q4", attr_ok,
		"Shared-quest multiplayer attribution: acting Slot 0 -> completed, non-acting Slot 1 -> moot")

	# ChronicleBook regressions
	var ch_bk: Object = ClassDB.instantiate("Chronicle")
	ch_bk.set_threads(4)
	ch_bk.create(_DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path())
	ch_bk.run_years(8)
	var dir_bk := _QuestDirector.new(qdata, 1)
	var log_bk := _PlayerQuestLog.new()
	dir_bk.ensure_player_joined(ch_bk, 0, s1)
	dir_bk.deed_burn_building(ch_bk, 0, s1, "grain", 90, 0, log_bk)
	ch_bk.advance_days(2)
	log_bk.record_rumor(0, {"rumor_id": "fresh_r1", "situation_id": 0, "settlement_id": s4, "tick": int(ch_bk.get_tick()), "text": "Fresh smoke spotted on the Draidor road."})
	var bk_s4 := _ChronicleBook.build_book_data(ch_bk, s4, 0, log_bk)
	var bk_txt := _ChronicleBook.export_plain_text_from_data(bk_s4)
	var has_valley_deed := false
	for an: Dictionary in (bk_s4["chapters"]["annals"] as Array):
		if bool(an.get("worldline", false)) and int(an.get("place", 0)) == s1:
			has_valley_deed = true
			break
	var rumor_idx := -1
	var dr_list: Array = bk_s4["chapters"]["deeds_rumors"]
	for ri in dr_list.size():
		if String((dr_list[ri] as Dictionary).get("entry_kind", "")) == "rumor":
			rumor_idx = ri
			break
	var rumor_on_folio1 := rumor_idx >= 0 and rumor_idx < int(_ChronicleBook.ITEMS_PER_PAGE["deeds_rumors"])
	var re_closed_clk := RegEx.new()
	re_closed_clk.compile("\\[(RESOLVED|MOOT|FAILED|CLOSED)/[^\\]]+\\][^\\n]*\\(\\d+d left\\)")
	var no_closed_clocks := re_closed_clk.search(bk_txt) == null
	var realm_cap_ok := String(bk_s4.get("realm_name", "")).begins_with("The ")
	var no_cli_gaps := (bk_txt.find("y  8") == -1) and (bk_txt.find("CLEARED   ") == -1) and (bk_txt.find("DEED      ") == -1)
	_check("M4-Q4", has_valley_deed and rumor_on_folio1 and no_closed_clocks and realm_cap_ok and no_cli_gaps,
		"ChronicleBook regressions: valley deed surfaced, rumor on Folio 1, no closed clocks, realm cap & clean spacing")
	_digest_payload["m4_q4"] = {"s0": log.slot_hash(0), "s1": log.slot_hash(1), "book_sha": bk_txt.sha256_text()}


func _m4_q6_determinism(qdata: _QuestData) -> void:
	print("-- M4-Q6: End-to-End M4 Determinism --")
	if not ClassDB.class_exists("Chronicle"):
		_check("M4-Q6", false, "Chronicle GDExtension not registered")
		return
	var run_a := _run_m4_determinism_snapshot(qdata)
	var run_b := _run_m4_determinism_snapshot(qdata)
	var same := String(run_a["quests_json"]) == String(run_b["quests_json"]) \
		and String(run_a["book_text"]) == String(run_b["book_text"]) \
		and String(run_a["worldline_json"]) == String(run_b["worldline_json"]) \
		and String(run_a["state_hash"]) == String(run_b["state_hash"])
	_check("M4-Q6", same,
		"Two independent M4 runs produce 100%% identical quests, ChronicleBook (%d chars), Worldline diff & hash (%s)" % [
			String(run_a["book_text"]).length(), String(run_a["state_hash"])
		])
	_digest_payload["m4_q6"] = {
		"state_hash": String(run_a["state_hash"]),
		"quests_sha": String(run_a["quests_json"]).sha256_text(),
		"book_sha": String(run_a["book_text"]).sha256_text(),
		"wl_sha": String(run_a["worldline_json"]).sha256_text(),
	}


func _run_m4_determinism_snapshot(qdata: _QuestData) -> Dictionary:
	var s4: int = (3 << 56) | 4
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	ch.create(_DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path())
	ch.run_years(8)
	var dir := _QuestDirector.new(qdata, 1)
	var log := _PlayerQuestLog.new()
	dir.sync(ch, log, 0)
	var book_txt := _ChronicleBook.export_plain_text_from_data(_ChronicleBook.build_book_data(ch, s4, 0, log))
	var wl := _WorldlineView.run_scenario({
		"preset": "old_empire", "seed": 1, "jump_in_year": 2, "settlement_id": (3 << 56) | 1,
		"deed": "burn_granary", "forward_days": 5, "player_slot": 0,
	})
	return {
		"state_hash": String(ch.state_hash()),
		"quests_json": _Rng.canonical_json(dir.get_all_quests(), false),
		"book_text": book_txt,
		"worldline_json": JSON.stringify(wl),
	}


# ==============================================================================
# SECTION C — Complete M5 Catalog, Beat Engine & Density Director Suite
# ==============================================================================
func _m5_q1_catalog_and_templates(catalog: _Catalog) -> void:
	print("-- M5-Q1: All 12 Core (+2 Ext) Situation Kinds & All 40 Beat Templates (+ Negative Controls) --")
	var val := catalog.validate_catalog()
	var kinds_ok := bool(val["ok"]) \
		and int(val["core_12_count"]) == 12 \
		and int(val["total_situation_kinds"]) == 14 \
		and int(val["story_template_count"]) == 31 \
		and int(val["dark_template_count"]) == 9 \
		and int(val["total_template_count"]) == 40 \
		and int(val["clock_ladder_count"]) == 4 \
		and int(val["approach_count"]) == 22 \
		and int(val["director_nudge_count"]) >= 6
	_check("M5-Q1", kinds_ok,
		"M5 Catalog validated: %d core (%d total), %d story + %d dark = %d templates (%d beats), %d ladders, %d approaches, %d consequences, %d nudges" % [
			int(val["core_12_count"]), int(val["total_situation_kinds"]),
			int(val["story_template_count"]), int(val["dark_template_count"]), int(val["total_template_count"]),
			int(val["total_beats"]), int(val["clock_ladder_count"]), int(val["approach_count"]),
			int(val["consequence_count"]), int(val["director_nudge_count"])
		])

	var world_ctx := {
		"settlement_names": {1001: "Draidor", 1002: "Belorgard", 1003: "Wilarwyn", 1004: "Uliias", 1005: "Beloias"},
		"notables_by_id": {},
		"notables_by_settlement": {},
	}
	var all_14_kinds: Array[String] = []
	all_14_kinds.append_array(_Catalog.CORE_12_SITUATION_KINDS)
	all_14_kinds.append_array(_Catalog.EXTENDED_SITUATION_KINDS)

	var kind_quests_tested := 0
	var kind_token_leaks: Array[String] = []
	var kind_doc_leaks: Array[String] = []
	var kind_missing: Array[String] = []
	for seed_i in range(1, 6):
		var eng := _BeatEngine.new(catalog, seed_i)
		eng.configure_knobs({"twist_rate": 0.6, "dark_events": 1.0, "gore_tier": "low"})
		for ki in all_14_kinds.size():
			var sk := all_14_kinds[ki]
			var sid := 100000 + seed_i * 100 + ki
			var q := eng.materialize_quest({
				"id": sid, "kind_token": sk, "place": 1001 + (ki % 5),
				"state_token": "open", "created": 1440 * 30, "stakes": 0.65,
			}, world_ctx, 1440 * 32)
			if q.is_empty():
				kind_missing.append("%s@seed%d" % [sk, seed_i])
				continue
			kind_quests_tested += 1
			var surf := _Catalog.validate_quest_surface(q)
			if not bool(surf["ok"]):
				for tl in surf["token_leaks"]:
					kind_token_leaks.append("%s@s%d:%s" % [sk, seed_i, tl])
				for dl in surf["doc_leaks"]:
					kind_doc_leaks.append("%s@s%d:%s" % [sk, seed_i, dl])
				for ms in surf["missing"]:
					kind_missing.append("%s@s%d:%s" % [sk, seed_i, ms])
	_check("M5-Q1", kind_quests_tested == 70 and kind_token_leaks.is_empty() and kind_doc_leaks.is_empty() and kind_missing.is_empty(),
		"All 14 Situation kinds x seeds 1..5 materialized cleanly (%d/70): 0 leaks" % kind_quests_tested)

	var tpl_tested := 0
	var tpl_token_leaks: Array[String] = []
	var tpl_doc_leaks: Array[String] = []
	var gore_diff_count := 0
	for tid: String in catalog.all_template_ids():
		var tpl: Dictionary = catalog.get_template(tid)
		var applies: Array = tpl.get("applies_to", ["shortage"])
		var target_kind := String(applies[0])
		var off_text := ""
		var full_text := ""
		for g_tier: String in ["off", "low", "full"]:
			for seed_i in range(1, 6):
				var eng := _BeatEngine.new(catalog, seed_i)
				eng.configure_knobs({"twist_rate": 0.0, "dark_events": 1.5, "gore_tier": g_tier})
				var sid := 200000 + tpl_tested + seed_i
				var q := eng.materialize_quest({
					"id": sid, "kind_token": target_kind, "place": 1002,
					"state_token": "open", "created": 1440 * 40,
				}, world_ctx, 1440 * 41, {"forced_template_id": tid})
				if q.is_empty():
					tpl_doc_leaks.append("empty:%s" % tid)
					continue
				tpl_tested += 1
				var surf := _Catalog.validate_quest_surface(q)
				if not bool(surf["ok"]):
					for tl in surf["token_leaks"]:
						tpl_token_leaks.append("%s:%s" % [tid, tl])
					for dl in surf["doc_leaks"]:
						tpl_doc_leaks.append("%s:%s" % [tid, dl])
				if seed_i == 1 and bool(tpl.get("_is_dark", false)):
					var joined := ""
					for b in q["beats"]:
						joined += String((b as Dictionary).get("text", "")) + "|"
					if g_tier == "off":
						off_text = joined
					elif g_tier == "full":
						full_text = joined
		if bool(tpl.get("_is_dark", false)) and off_text != full_text:
			gore_diff_count += 1
	_check("M5-Q1", tpl_tested == 40 * 3 * 5 and tpl_token_leaks.is_empty() and tpl_doc_leaks.is_empty() and gore_diff_count >= 7,
		"Exhaustive 40/40 template sweep (%d materializations): 0 leaks, %d/9 dark templates vary gore copy" % [tpl_tested, gore_diff_count])

	# Live Chronicle DLL bridge
	var live_setl_ok := false
	var live_hash := ""
	if ClassDB.class_exists("Chronicle"):
		var ch: Object = ClassDB.instantiate("Chronicle")
		ch.set_threads(4)
		if bool(ch.create(_DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path())):
			ch.run_years(2)
			live_hash = String(ch.state_hash())
			var live_dir := _DensityDirector.new(catalog, 1)
			var sync_res := live_dir.sync_valley_from_chronicle(ch, 5)
			live_setl_ok = bool(sync_res["ok"]) and int(sync_res["settlements_loaded"]) == 5
	_check("M5-Q1", live_setl_ok,
		"Live Chronicle GDExtension bridge verified (5 old_empire Y2 settlements synced, H=%s)" % live_hash)

	# Negative controls
	var neg_tok := _Catalog.find_unresolved_tokens("Bring #missing_good# to {bad_town} for $giver.")
	var neg_doc := _Catalog.find_dev_doc_leaks("MatterSim burns the Site during plot_forming (template lying_giver) via POL_Justice.")
	var neg_gram := _Catalog.find_dev_doc_leaks("Master Factor Hal found the a tin ring near the the barn Before the Day 5  with a a map.")
	var neg_eng := _BeatEngine.new(catalog, 1)
	var neg_unknown := neg_eng.materialize_quest({"id": 999, "kind_token": "alien_invasion", "place": 1001}, world_ctx, 1440)
	var neg_surf := _Catalog.validate_quest_surface({
		"surfaces": {"title": "Broken #token#", "objective": "Inspect Site via MatterSim", "giver_stance": "x", "giver_offer": "x", "giver_thanks": "x", "giver_moot": "x", "ambient_rumour": "x", "ambient_bark": "x", "journal_full": "x", "journal_light": "x", "journal_none": "x"},
		"beats": [], "complications": [], "resolution_options": [],
	})
	_check("M5-Q1", neg_tok.size() == 3 and neg_doc.size() >= 4 and neg_gram.size() >= 6 and neg_unknown.is_empty() and not bool(neg_surf["ok"]),
		"Negative controls: token/dev-doc/grammar leaks & unknown kind rejected cleanly")
	_digest_payload["m5_q1"] = {"tpl_tested": tpl_tested, "gore_diff": gore_diff_count, "live_hash": live_hash}


func _m5_q2_multi_resolution_playthroughs(catalog: _Catalog) -> void:
	print("-- M5-Q2: Multi-Resolution Playthroughs, Branch Divergence & Terminal Immutability --")
	var dir := _DensityDirector.new(catalog, 42)
	dir.configure({"dark_events": 1.5, "twist_rate": 1.0, "complication_rate": 1.0})
	dir.join_player(0, 1001, "Aldric of Draidor")

	var sp1 := dir.try_spawn_situation("succession", 1001, "the_last_heir", "third_party_opposes")
	var q1_id := String((sp1["quest"] as Dictionary)["quest_id"])
	dir.accept_quest(0, q1_id)
	var b1a := dir.advance_quest_beat(0, q1_id)
	var b1b := dir.advance_quest_beat(0, q1_id)
	var r1 := dir.resolve_quest_branch(0, q1_id, "broker_accord")
	var q1_done := dir.beat_engine.get_quest(q1_id)

	var sp2 := dir.try_spawn_situation("siege", 1002, "siege_supply", "inside_man")
	var q2_id := String((sp2["quest"] as Dictionary)["quest_id"])
	dir.accept_quest(0, q2_id)
	dir.advance_quest_beat(0, q2_id)
	dir.advance_quest_beat(0, q2_id)
	var r2 := dir.resolve_quest_branch(0, q2_id, "lead_dawn_sally")
	var q2_done := dir.beat_engine.get_quest(q2_id)

	var sp3 := dir.try_spawn_situation("plot_forming", 1003, "the_quiet_cult", "the_informant")
	var q3_id := String((sp3["quest"] as Dictionary)["quest_id"])
	dir.accept_quest(0, q3_id)
	dir.advance_quest_beat(0, q3_id)
	dir.advance_quest_beat(0, q3_id)
	var r3 := dir.resolve_quest_branch(0, q3_id, "join_plot_dark")
	var q3_done := dir.beat_engine.get_quest(q3_id)

	var sp4 := dir.try_spawn_situation("lost_item", 1004, "relic_chain", "cursed_item")
	var q4_id := String((sp4["quest"] as Dictionary)["quest_id"])
	dir.accept_quest(0, q4_id)
	dir.advance_quest_beat(0, q4_id)
	var r4 := dir.resolve_quest_moot(q4_id, "the Uliias watch", "The watch seized the stolen heirloom behind the tavern before you arrived.")
	var q4_done := dir.beat_engine.get_quest(q4_id)

	var p4_ok := bool(r1["ok"]) and bool(r2["ok"]) and bool(r3["ok"]) and bool(r4["ok"]) \
		and String(q1_done["state"]) == "resolved" and String((q1_done["resolution"] as Dictionary)["category"]) == "diplomatic" \
		and String(q2_done["state"]) == "resolved" and String((q2_done["resolution"] as Dictionary)["category"]) == "violent" \
		and String(q3_done["state"]) == "resolved" and String((q3_done["resolution"] as Dictionary)["category"]) == "dark" and bool(q3_done["is_dark"]) \
		and String(q4_done["state"]) == "moot" and not bool(q4_done["player_linked"]) \
		and bool(b1a["ok"]) and bool(b1b["ok"]) \
		and not (q1_done["active_complication"] as Dictionary).is_empty() \
		and not (q2_done["active_complication"] as Dictionary).is_empty() \
		and not (q3_done["active_complication"] as Dictionary).is_empty()

	var distinct_hashes: Dictionary = {}
	for qd: Dictionary in [q1_done, q2_done, q3_done, q4_done]:
		distinct_hashes[String(qd["branch_hash"])] = true
	_check("M5-Q2", p4_ok and distinct_hashes.size() == 4,
		"4 distinct M5 quests played end-to-end (diplomatic/violent/dark/moot) with complications & 4 unique branch hashes")

	# Same-seed 3-branch divergence
	var branch_outcomes: Array[Dictionary] = []
	var branch_hashes: Dictionary = {}
	var branch_lines: Dictionary = {}
	for choice_id: String in ["broker_accord", "press_claim_steel", "forge_codicil_dark"]:
		var b_dir := _DensityDirector.new(catalog, 77)
		b_dir.configure({"dark_events": 1.0, "twist_rate": 0.5})
		b_dir.join_player(0, 1001, "Sera")
		var sp := b_dir.try_spawn_situation("succession", 1001, "the_last_heir", "third_party_opposes")
		var qid := String((sp["quest"] as Dictionary)["quest_id"])
		b_dir.accept_quest(0, qid)
		b_dir.advance_quest_beat(0, qid)
		var res := b_dir.resolve_quest_branch(0, qid, choice_id)
		var rpay: Dictionary = res["resolution"]
		branch_hashes[String(res["branch_hash"])] = true
		branch_lines[String(rpay["chronicle_line"])] = true
		branch_outcomes.append(rpay)
	var diff_rewards := int(branch_outcomes[0]["coin_reward"]) != int(branch_outcomes[2]["coin_reward"]) \
		and float(branch_outcomes[0]["fame_delta"]) > float(branch_outcomes[2]["fame_delta"]) \
		and float(branch_outcomes[2]["infamy_delta"]) > float(branch_outcomes[0]["infamy_delta"]) \
		and int(branch_outcomes[0]["reputation_delta"]) > 0 and int(branch_outcomes[2]["reputation_delta"]) < 0
	_check("M5-Q2", branch_hashes.size() == 3 and branch_lines.size() == 3 and diff_rewards,
		"Same-seed 3-branch divergence: diplomatic vs violent vs dark produce 3 distinct hashes, lines, rewards & deltas")

	var all_clean := true
	for qd: Dictionary in [q1_done, q2_done, q3_done, q4_done]:
		if not bool(_Catalog.validate_quest_surface(qd)["ok"]):
			all_clean = false
	_check("M5-Q2", all_clean, "All 4 resolved/moot playthroughs pass strict surface audit")

	var pre_hash1 := String(q1_done["branch_hash"])
	var pre_hash4 := String(q4_done["branch_hash"])
	var re_res := dir.resolve_quest_branch(0, q1_id, "press_claim_steel")
	var re_adv := dir.advance_quest_beat(0, q1_id)
	var re_moot := dir.resolve_quest_moot(q1_id, "late watch", "Should not overwrite")
	var re_res_moot := dir.resolve_quest_branch(0, q4_id, "buy_or_persuade")
	_check("M5-Q2", (not bool(re_res["ok"])) and (not bool(re_adv["ok"])) and (not bool(re_moot["ok"])) and (not bool(re_res_moot["ok"])) \
		and pre_hash1 == String(dir.beat_engine.get_quest(q1_id)["branch_hash"]) \
		and pre_hash4 == String(dir.beat_engine.get_quest(q4_id)["branch_hash"]),
		"Terminal-state immutability: re-resolving, advancing, or mooting terminal quests rejected cleanly")
	_digest_payload["m5_q2"] = {"hashes": [pre_hash1, String(q2_done["branch_hash"]), String(q3_done["branch_hash"]), pre_hash4]}


func _m5_q3_density_director_pacing(catalog: _Catalog) -> void:
	print("-- M5-Q3: 120-Day Situation Density Director Pacing (+ Gore Invariance & Bypass Neg Control) --")
	var dir_norm := _DensityDirector.new(catalog, 101)
	dir_norm.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "kind_cooldown_days": 3, "dark_events": 1.0, "gore_tier": "low"})
	dir_norm.join_player(0, 1001, "Aldric")
	dir_norm.join_player(1, 1004, "Maren")
	var rep_norm := dir_norm.simulate_valley_days(120, 61)

	var caps_hold := int(rep_norm["max_concurrent"]) <= int(rep_norm["valley_cap"]) \
		and int(rep_norm["max_per_settlement"]) <= int(rep_norm["settlement_cap"]) \
		and int(rep_norm["cap_violations"]) == 0 \
		and int(rep_norm["cooldown_violations"]) == 0
	_check("M5-Q3", caps_hold,
		"120-day valley caps & cooldowns held: max=%d/%d, setl=%d/%d, violations=0 (spawned=%d)" % [
			int(rep_norm["max_concurrent"]), int(rep_norm["valley_cap"]),
			int(rep_norm["max_per_settlement"]), int(rep_norm["settlement_cap"]),
			int(rep_norm["total_spawned"])
		])

	var crisis_responsive := float(rep_norm["crisis_avg_active"]) > float(rep_norm["calm_avg_active"])
	var diversity_ok := int(rep_norm["distinct_core_kinds"]) == 12 \
		and float(rep_norm["normalized_entropy"]) >= 0.85 \
		and float(rep_norm["max_kind_share"]) <= 0.22
	_check("M5-Q3", crisis_responsive and diversity_ok,
		"Crisis responsiveness & kind diversity: calm=%.2f < crisis=%.2f, distinct=%d/12, entropy=%.1f%%, max_share=%.1f%%" % [
			float(rep_norm["calm_avg_active"]), float(rep_norm["crisis_avg_active"]),
			int(rep_norm["distinct_core_kinds"]), float(rep_norm["normalized_entropy"]) * 100.0,
			float(rep_norm["max_kind_share"]) * 100.0
		])

	var dir_zero := _DensityDirector.new(catalog, 101)
	dir_zero.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "kind_cooldown_days": 3, "dark_events": 0.0})
	dir_zero.join_player(0, 1001, "Aldric")
	var rep_zero := dir_zero.simulate_valley_days(120, 61)

	var dir_high := _DensityDirector.new(catalog, 101)
	dir_high.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "kind_cooldown_days": 3, "dark_events": 2.0})
	dir_high.join_player(0, 1001, "Aldric")
	dir_high.join_player(1, 1004, "Maren")               # the same two as beside 1.0: only the knob differs
	var rep_high := dir_high.simulate_valley_days(120, 61)
	_check("M5-Q3", int(rep_zero["dark_spawned"]) == 0 and int(rep_high["dark_spawned"]) > 0 \
		and float(rep_high["dark_rate"]) >= float(rep_norm["dark_rate"]) and float(rep_high["dark_rate"]) <= 0.65,
		"Dark tone knob scaling: 0.0->%d, 1.0->%d (%.1f%%), 2.0->%d (%.1f%%)" % [
			int(rep_zero["dark_spawned"]), int(rep_norm["dark_spawned"]), float(rep_norm["dark_rate"]) * 100.0,
			int(rep_high["dark_spawned"]), float(rep_high["dark_rate"]) * 100.0
		])

	var dir_goff := _DensityDirector.new(catalog, 101)
	dir_goff.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "dark_events": 1.5, "gore_tier": "off"})
	dir_goff.join_player(0, 1001, "Aldric")
	dir_goff.simulate_valley_days(60, 31)

	var dir_gfull := _DensityDirector.new(catalog, 101)
	dir_gfull.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "dark_events": 1.5, "gore_tier": "full"})
	dir_gfull.join_player(0, 1001, "Aldric")
	dir_gfull.simulate_valley_days(60, 31)
	_check("M5-Q3", dir_goff.sim_pacing_hash() == dir_gfull.sim_pacing_hash(),
		"SIM_CONTRACT §14.4 gore invariance: off vs full yield bit-identical sim_pacing_hash")

	var dir_quiet := _DensityDirector.new(catalog, 303)
	dir_quiet.configure({"density": 0.15, "director_strength": "insistent", "valley_concurrent_cap": 6})
	dir_quiet.join_player(0, 1001, "Aldric")
	var rep_quiet := dir_quiet.simulate_valley_days(40, 41)
	_check("M5-Q3", int(rep_quiet["total_nudges"]) > 0,
		"Quiet-period Director nudges fired on QST_Director (%d nudges)" % int(rep_quiet["total_nudges"]))

	var dir_bypass := _DensityDirector.new(catalog, 101)
	dir_bypass.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "kind_cooldown_days": 3, "dark_events": 1.0, "director_bypass": true})
	dir_bypass.join_player(0, 1001, "Aldric")
	dir_bypass.join_player(1, 1004, "Maren")
	var rep_bypass := dir_bypass.simulate_valley_days(120, 61)
	_check("M5-Q3", int(rep_bypass["max_concurrent"]) > int(rep_bypass["valley_cap"]) and int(rep_bypass["cap_violations"]) > 0 and int(rep_bypass["cooldown_violations"]) > 0,
		"Negative control (director_bypass=true): caught max=%d > cap %d, cap_v=%d, cd_v=%d" % [
			int(rep_bypass["max_concurrent"]), int(rep_bypass["valley_cap"]),
			int(rep_bypass["cap_violations"]), int(rep_bypass["cooldown_violations"])
		])
	_digest_payload["m5_q3"] = {
		"norm_hash": String(rep_norm["state_hash"]),
		"gore_pace": dir_goff.sim_pacing_hash(),
		"quiet_nudges": int(rep_quiet["total_nudges"]),
	}


func _m5_q4_multiplayer_isolation(catalog: _Catalog) -> void:
	print("-- M5-Q4: M5 2-Player Isolation & Shared-World MOOT --")
	var dir := _DensityDirector.new(catalog, 202)
	dir.join_player(0, 1001, "Aldric")
	dir.join_player(1, 1004, "Maren")

	var qa_id := String((dir.try_spawn_situation("shortage", 1001, "hidden_culprit")["quest"] as Dictionary)["quest_id"])
	var qb_id := String((dir.try_spawn_situation("heresy", 1004, "false_accusation")["quest"] as Dictionary)["quest_id"])
	var qc_id := String((dir.try_spawn_situation("threat", 1002, "sympathetic_target")["quest"] as Dictionary)["quest_id"])

	var s1_before := dir.slot_hash(1)
	dir.accept_quest(0, qa_id)
	dir.advance_quest_beat(0, qa_id)
	dir.resolve_quest_branch(0, qa_id, "deliver_relief")
	var s1_after := dir.slot_hash(1)
	_check("M5-Q4", s1_before == s1_after, "Forward isolation: Slot 0 actions leave Slot 1 hash 100%% unchanged")

	var s0_before := dir.slot_hash(0)
	dir.accept_quest(1, qb_id)
	dir.advance_quest_beat(1, qb_id)
	dir.resolve_quest_branch(1, qb_id, "broker_tolerance")
	var s0_after := dir.slot_hash(0)
	_check("M5-Q4", s0_before == s0_after, "Reverse isolation: Slot 1 actions leave Slot 0 hash 100%% unchanged")

	dir.accept_quest(0, qc_id)
	dir.accept_quest(1, qc_id)
	var s1_coin_before := int(dir.get_slot_state(1)["coin"])
	var r_shared := dir.resolve_quest_branch(0, qc_id, "slay_captain")
	var s0_entry: Dictionary = (dir.get_slot_state(0)["accepted_quests"] as Dictionary)[qc_id]
	var s1_entry: Dictionary = (dir.get_slot_state(1)["accepted_quests"] as Dictionary)[qc_id]
	var shared_ok := bool(r_shared["ok"]) \
		and String(s0_entry["status"]) == "resolved" and bool(s0_entry["player_linked"]) and int(s0_entry["resolved_by_slot"]) == 0 \
		and String(s1_entry["status"]) == "moot" and not bool(s1_entry["player_linked"]) and int(s1_entry["resolved_by_slot"]) == 0 \
		and int(dir.get_slot_state(1)["coin"]) == s1_coin_before
	_check("M5-Q4", shared_ok, "Shared-world resolution: acting Slot 0 resolves with reward, Slot 1 becomes MOOT")

	var qd_id := String((dir.try_spawn_situation("debt", 1003, "old_debt_old_wound")["quest"] as Dictionary)["quest_id"])
	var left := dir.leave_player(1)
	var rej_acc := dir.accept_quest(1, qd_id)
	var rej_foc := dir.set_player_focus(1, 1005)
	_check("M5-Q4", bool(left["ok"]) and (not bool(rej_acc["ok"])) and (not bool(rej_foc["ok"])),
		"Departed Slot 1 cleanly rejected on accept_quest & set_player_focus")
	_digest_payload["m5_q4"] = {"dir_hash": dir.state_hash()}


func _m5_q5_save_load_and_adversarial(catalog: _Catalog) -> void:
	print("-- M5-Q5: Lossless $i64 JSON Round-Trip, Adversarial Hardening & Deep Schema Guards --")
	var dir_a := _DensityDirector.new(catalog, 555)
	dir_a.configure({"valley_concurrent_cap": 6, "per_settlement_cap": 2, "dark_events": 1.2, "twist_rate": 0.5})
	dir_a.join_player(0, 1001, "Aldric")
	dir_a.join_player(1, 1003, "Hilda")
	dir_a.simulate_valley_days(45, 30)

	var act := dir_a.beat_engine.get_quests_by_state("active")
	if act.size() >= 2:
		var q0_id := String(act[0]["quest_id"])
		var q1_id := String(act[1]["quest_id"])
		dir_a.accept_quest(0, q0_id)
		dir_a.advance_quest_beat(0, q0_id)
		var first_choice := String(((act[0]["resolution_options"] as Array)[0] as Dictionary)["choice_id"])
		dir_a.resolve_quest_branch(0, q0_id, first_choice)
		dir_a.accept_quest(1, q1_id)

	var pre_state_hash := dir_a.state_hash()
	var pre_pacing_hash := dir_a.sim_pacing_hash()
	var pre_s0_hash := dir_a.slot_hash(0)
	var pre_s1_hash := dir_a.slot_hash(1)
	var saved_json := dir_a.save_json()

	var dir_b := _DensityDirector.new(catalog, 9999)
	var load_res := dir_b.load_json(saved_json)
	var roundtrip_ok := bool(load_res["ok"]) \
		and dir_b.state_hash() == pre_state_hash \
		and dir_b.sim_pacing_hash() == pre_pacing_hash \
		and dir_b.slot_hash(0) == pre_s0_hash \
		and dir_b.slot_hash(1) == pre_s1_hash

	for _d in 15:
		dir_a.step_day()
		dir_b.step_day()
	var future_parity := dir_a.state_hash() == dir_b.state_hash() and dir_a.sim_pacing_hash() == dir_b.sim_pacing_hash()
	_check("M5-Q5", roundtrip_ok and future_parity,
		"Mid-run $i64 JSON round-trip bit-identical + 15-day forward parity exact")

	# Adversarial input hardening (13 vectors)
	var guard_hash_before := dir_b.state_hash()
	var r_mal_json := dir_b.load_json("{corrupt_json!!!")
	var r_empty := dir_b.load_json("")
	var tampered := saved_json.replace(pre_state_hash, "0".repeat(64))
	var r_tamper := dir_b.load_json(tampered)
	var r_bad_fmt := dir_b.from_dict({"format": "wrong", "version": 99})

	var bad_slot_snap: Dictionary = (_Rng.parse_json_safe(saved_json)["value"] as Dictionary)
	bad_slot_snap.erase("state_hash_hex")
	(bad_slot_snap["player_slots"] as Dictionary)["0"] = "NOT_A_DICT"
	bad_slot_snap["state_hash_hex"] = _Rng.hash_variant(bad_slot_snap)
	var r_bad_slot := dir_b.from_dict(bad_slot_snap)

	var neg_slot_snap: Dictionary = (_Rng.parse_json_safe(saved_json)["value"] as Dictionary)
	neg_slot_snap.erase("state_hash_hex")
	(neg_slot_snap["player_slots"] as Dictionary)["-5"] = {"player_slot": -5, "accepted_quests": {}}
	neg_slot_snap["state_hash_hex"] = _Rng.hash_variant(neg_slot_snap)
	var r_neg_slot_snap := dir_b.from_dict(neg_slot_snap)

	var bad_eng := _BeatEngine.new(catalog, 1)
	var r_bad_eng := bad_eng.from_dict({"format": "realm-m5-beat-engine", "version": 1, "quests": {"q_1": "BAD"}})

	var r_neg_join := dir_b.join_player(-1, 1001)
	var r_dup_join := dir_b.join_player(0, 1001)
	var r_bad_setl := dir_b.join_player(2, 999999)
	var r_bad_stress := dir_b.set_world_stress({"famine": -0.5})
	var r_nan_cfg := dir_b.configure({"density": NAN})
	var act_b := dir_b.beat_engine.get_quests_by_state("active")
	var r_bad_choice := {"ok": false}
	if not act_b.is_empty():
		var test_qid := String(act_b[0]["quest_id"])
		dir_b.join_player(3, 1001, "Probe")
		dir_b.accept_quest(3, test_qid)
		r_bad_choice = dir_b.resolve_quest_branch(3, test_qid, "nonexistent_choice_xyz")
		dir_b.leave_player(3)

	var adv_ok := (not bool(r_mal_json["ok"])) \
		and (not bool(r_empty["ok"])) \
		and (not bool(r_tamper["ok"])) and String(r_tamper.get("error", "")).find("checksum") != -1 \
		and (not bool(r_bad_fmt["ok"])) \
		and (not bool(r_bad_slot["ok"])) \
		and (not bool(r_neg_slot_snap["ok"])) \
		and (not r_bad_eng) \
		and (not bool(r_neg_join["ok"])) \
		and (not bool(r_dup_join["ok"])) \
		and (not bool(r_bad_setl["ok"])) \
		and (not bool(r_bad_stress["ok"])) \
		and (not bool(r_nan_cfg["ok"])) \
		and (not bool(r_bad_choice["ok"])) \
		and dir_b.slot_hash(0) == dir_a.slot_hash(0)
	_check("M5-Q5", adv_ok, "Adversarial hardening (13 attack vectors) rejected cleanly (pre=%s)" % guard_hash_before.substr(0, 12))

	# Lossless signed int64 (> 9e15 & negative) JSON round-trip
	var hex_ok := true
	for x: int in [0, 1, -1, 9007199254740993, 8152386140832988911, -7046029254386353131, _Rng.INT64_MAX, _Rng.INT64_MIN]:
		var bk := _Rng.from_hex64(_Rng.to_hex64(x))
		if not bool(bk["ok"]) or int(bk["value"]) != x:
			hex_ok = false
	var int64_rt_ok := hex_ok
	for s64: int in [8152386140832988911, -7046029254386353131]:
		var d64_a := _DensityDirector.new(catalog, s64)
		d64_a.next_situation_id = 9007199254740997
		var huge_slot := 9007199254741234
		d64_a.join_player(huge_slot, 1001, "Highborn")
		var sp64 := d64_a.try_spawn_situation("succession", 1001, "the_last_heir")
		var q64_id := String((sp64["quest"] as Dictionary)["quest_id"])
		d64_a.accept_quest(huge_slot, q64_id)
		d64_a.resolve_quest_branch(huge_slot, q64_id, "broker_accord")
		var h64_pre := d64_a.state_hash()
		var sh64_pre := d64_a.slot_hash(huge_slot)
		var d64_b := _DensityDirector.new(catalog, 1)
		var lr64 := d64_b.load_json(d64_a.save_json())
		if not bool(lr64["ok"]) or d64_b.world_seed != s64 or d64_b.beat_engine.world_seed != s64 \
				or d64_b.next_situation_id != d64_a.next_situation_id or d64_b.state_hash() != h64_pre \
				or d64_b.slot_hash(huge_slot) != sh64_pre:
			int64_rt_ok = false
	_check("M5-Q5", int64_rt_ok,
		"Lossless int64 (> 9e15 & negative) $i64 JSON round-trip: world_seed, next_situation_id & huge player_slot exact")

	# Edge-case hardening: config atomicity, strict typing, 0-settlements, RNG NaN/Inf safety
	var atom_eng := _BeatEngine.new(catalog, 7)
	var orig_cs := atom_eng.clock_speed
	var r_eng_part := atom_eng.configure_knobs({"clock_speed": 2.5, "twist_rate": NAN})
	var atom_dir := _DensityDirector.new(catalog, 7)
	var atom_pre := atom_dir.state_hash()
	var r_dir_part := atom_dir.configure({"valley_concurrent_cap": 12, "dark_events": 2.5, "clock_speed": NAN})
	var r_str_dens := atom_dir.configure({"density": "abc"})
	var r_cap0_cfg := atom_dir.configure({"valley_concurrent_cap": 0})
	var r_str_stress := atom_dir.set_world_stress({"famine": "bad"})
	var r_neg_setl_sp := atom_dir.try_spawn_situation("shortage", -5)
	var nsid_pre := atom_dir.next_situation_id
	var r_bad_tpl_sp := atom_dir.try_spawn_situation("feud", 1001, "nonexistent_tpl_xyz")
	var r_bad_tw_sp := atom_dir.try_spawn_situation("debt", 1001, "old_debt_old_wound", "nonexistent_twist_xyz")
	var nsid_unleaked := atom_dir.next_situation_id == nsid_pre
	var r_bad_st_mat := atom_eng.materialize_quest({"id": 77, "kind_token": "shortage", "place": 1001, "state_token": "bogus"}, {"settlement_names": {1001: "Draidor"}}, 1440)
	var r_nan_st_mat := atom_eng.materialize_quest({"id": 78, "kind_token": "shortage", "place": 1001, "stakes": NAN}, {"settlement_names": {1001: "Draidor"}}, 1440)
	var q_ok_tick := atom_eng.materialize_quest({"id": 79, "kind_token": "shortage", "place": 1001}, {"settlement_names": {1001: "Draidor"}}, 1440)
	var r_nan_tick := atom_eng.tick_quest(String(q_ok_tick["quest_id"]), 1440 * 2, NAN)
	var dir_zero_setl := _DensityDirector.new(catalog, 55)
	dir_zero_setl._settlements.clear()
	var sp_zero_setl := dir_zero_setl.try_spawn_situation()
	var rep_zero_setl := dir_zero_setl.simulate_valley_days(5, 3)
	var rng_safe := _Rng.draw_bell(1, 1, _Rng.STREAM_QST_BEAT, 1, NAN, 0) == 0.0 and _Rng.draw_bell(1, 1, _Rng.STREAM_QST_BEAT, 1, INF, 0) == 0.0
	for k in 25:
		if _Rng.pick_weighted([NAN, 10.0, INF], 1, k, _Rng.STREAM_QST_BEAT, k, 0) != 1:
			rng_safe = false
	var edge_ok := (not bool(r_eng_part["ok"])) and atom_eng.clock_speed == orig_cs \
		and (not bool(r_dir_part["ok"])) and atom_dir.state_hash() == atom_pre \
		and (not bool(r_str_dens["ok"])) and (not bool(r_cap0_cfg["ok"])) and (not bool(r_str_stress["ok"])) \
		and (not bool(r_neg_setl_sp["ok"])) and (not bool(r_bad_tpl_sp["ok"])) and (not bool(r_bad_tw_sp["ok"])) and nsid_unleaked \
		and r_bad_st_mat.is_empty() and r_nan_st_mat.is_empty() and (not bool(r_nan_tick["ok"])) \
		and (not bool(sp_zero_setl["ok"])) and String(sp_zero_setl.get("blocked_by", "")) == "no_settlements" and int(rep_zero_setl["total_spawned"]) == 0 \
		and rng_safe
	_check("M5-Q5", edge_ok, "Edge-case hardening: atomic configure/stress, strict typing, 0 ID leak, 0-settlements & NaN/Inf RNG")

	# Deep crafted valid-checksum from_dict() schema rejection (11 corruptions)
	var resign := func(d: Dictionary) -> Dictionary:
		d.erase("state_hash_hex")
		d["state_hash_hex"] = _Rng.hash_variant(d)
		return d
	var deep_guard_pre := dir_b.state_hash()
	var deep_ok := true
	for mut in [
		["valley_concurrent_cap", 0], ["gore_tier", "bogus"], ["dark_events_knob", -5.0],
		["last_kind_spawn_day", "NOT_A_DICT"], ["nudge_counts", "NOT_A_DICT"], ["recent_kind_history", ["BAD"]],
	]:
		var dd: Dictionary = (_Rng.parse_json_safe(saved_json)["value"] as Dictionary)
		dd[String(mut[0])] = mut[1]
		if bool(dir_b.from_dict(resign.call(dd))["ok"]):
			deep_ok = false
	var d_bad_exp: Dictionary = (_Rng.parse_json_safe(saved_json)["value"] as Dictionary)
	((d_bad_exp["player_slots"] as Dictionary)["0"] as Dictionary)["exposed_quests"] = "BAD"
	if bool(dir_b.from_dict(resign.call(d_bad_exp))["ok"]):
		deep_ok = false
	var valid_ed := dir_b.beat_engine.to_dict()
	var first_qid := String((valid_ed["quests"] as Dictionary).keys()[0])
	var test_be := _BeatEngine.new(catalog, 1)
	for bmut in [["current_beat_idx", -5], ["resolution_options", "BAD"], ["surfaces", "BAD"], ["situation_kind", "unknown_kind"]]:
		var ed_copy := valid_ed.duplicate(true)
		((ed_copy["quests"] as Dictionary)[first_qid] as Dictionary)[String(bmut[0])] = bmut[1]
		if test_be.from_dict(ed_copy):
			deep_ok = false
	deep_ok = deep_ok and dir_b.state_hash() == deep_guard_pre
	_check("M5-Q5", deep_ok, "Deep checksummed from_dict() hardening: 11 crafted schema corruptions rejected cleanly")
	_digest_payload["m5_q5"] = {"mid": pre_state_hash, "fwd15": dir_a.state_hash()}


# ==============================================================================
# SECTION D — Step 2b Core Integration Proofs
# ==============================================================================
func _int_command_ops_wiring(qdata: _QuestData, catalog: _Catalog) -> void:
	print("-- INT-CMD: CommandOps & CommandBus &'accept_quest' Routing (M4 + M5, 2 Players) --")
	# 1. Verify built-in CommandOps schema for &"accept_quest"
	var op_spec := _CommandOps.spec(&"accept_quest")
	var valid_ok := _CommandOps.check_args(&"accept_quest", {"quest": "q_101"}) == ""
	var missing_rej := _CommandOps.check_args(&"accept_quest", {}) != ""
	_check("INT-CMD", (not op_spec.is_empty()) and valid_ok and missing_rej,
		"CommandOps &'accept_quest' spec validates req=['quest'] and rejects missing quest arg")

	# 2. M4 QuestDirector + PlayerQuestLog wired to CommandBus across 2 slots
	var slots_m4 := _PlayerSlots.new()
	slots_m4.join(1001, 1000, 0)
	slots_m4.join(1002, 1000, 1)
	var bus_m4 := _CommandBus.new(slots_m4)
	bus_m4.arrival = 12800
	var src0 := _CommandSource.new(bus_m4, 1001, 0)
	var src1 := _CommandSource.new(bus_m4, 1002, 1)

	var qdir := _QuestDirector.new(qdata, 1)
	var qlog := _PlayerQuestLog.new()
	qlog.ensure_slot(0)
	qlog.ensure_slot(1)
	var sample_ctx := {
		"settlement_names": {101: "Belorgard"},
		"settlements_by_id": {101: {"id": 101, "name": "Belorgard"}},
		"notables_by_id": {201: {"id": 201, "name": "Reeve Aldwin", "role": "official", "residence": 101}},
		"notables_by_settlement": {101: [{"id": 201, "name": "Reeve Aldwin", "role": "official", "residence": 101}]},
	}
	var q_m4 := qdir.materialize_situation({
		"id": 8801, "kind_token": "shortage", "state_token": "open", "place": 101,
		"created": 10000, "clock_start": 10000, "due": 20000, "days_remaining": 5, "ticks_remaining": 7200,
		"ladder_token": "standard", "clock_stage_token": "boil", "wanting": [201], "subjects": [101],
	}, sample_ctx, 12800)
	var m4_qid := String(q_m4["quest_id"])
	qdir._quests[m4_qid] = q_m4
	qdir._situation_index[8801] = m4_qid
	qdir.bind_command_bus(bus_m4, qlog)

	var s1_pre := qlog.slot_hash(1)
	var err_sub0 := src0.send(&"accept_quest", {"quest": m4_qid})
	# Forged actor (slot 0 pretending to be slot 1's person) -> MUST be rejected by CommandBus!
	var c_forged := _GameCommand.make(1002, &"accept_quest", {"quest": m4_qid}, 0, 2)
	var err_forged := bus_m4.submit(c_forged)
	# Missing required "quest" arg -> MUST be rejected!
	var err_bad_args := src1.send(&"accept_quest", {})
	var flushed_m4 := bus_m4.flush()
	var res_m4_0 := qdir.get_last_command_result(0)
	var m4_cmd_ok := err_sub0 == "" and err_forged != "" and err_bad_args != "" \
		and flushed_m4 == 1 and bool(res_m4_0.get("ok", false)) \
		and String(qlog.get_entry(0, m4_qid).get("status", "")) == "active" \
		and qlog.slot_hash(1) == s1_pre and bus_m4.journal.size() == 1
	_check("INT-CMD", m4_cmd_ok,
		"M4 QuestDirector CommandBus &'accept_quest': Slot 0 accepted, Slot 1 untouched, forged actor & missing arg rejected")

	# 3. M5 SituationDensityDirector wired to CommandBus across 2 slots
	var slots_m5 := _PlayerSlots.new()
	slots_m5.join(2001, 1440, 0)
	slots_m5.join(2002, 1440, 1)
	var bus_m5 := _CommandBus.new(slots_m5)
	var m5_src0 := _CommandSource.new(bus_m5, 2001, 0)
	var m5_src1 := _CommandSource.new(bus_m5, 2002, 1)

	var ddir := _DensityDirector.new(catalog, 88)
	ddir.join_player(0, 1001, "Aldric")
	ddir.join_player(1, 1002, "Maren")
	var sp_a := ddir.try_spawn_situation("shortage", 1001, "hidden_culprit")
	var sp_b := ddir.try_spawn_situation("threat", 1002, "sympathetic_target")
	var qid_a := String((sp_a["quest"] as Dictionary)["quest_id"])
	var qid_b := String((sp_b["quest"] as Dictionary)["quest_id"])
	ddir.bind_command_bus(bus_m5)
	bus_m5.arrival = ddir.current_tick

	var d_s1_pre := ddir.slot_hash(1)
	var err_m5_0 := m5_src0.send(&"accept_quest", {"quest": qid_a})
	bus_m5.flush()
	var after_0_iso := ddir.slot_hash(1) == d_s1_pre
	var d_s0_mid := ddir.slot_hash(0)
	var err_m5_1 := m5_src1.send(&"accept_quest", {"quest": qid_b})
	bus_m5.flush()
	var after_1_iso := ddir.slot_hash(0) == d_s0_mid
	var s0_acc: Dictionary = ddir.get_slot_state(0).get("accepted_quests", {})
	var s1_acc: Dictionary = ddir.get_slot_state(1).get("accepted_quests", {})
	_check("INT-CMD", err_m5_0 == "" and err_m5_1 == "" and after_0_iso and after_1_iso \
		and s0_acc.has(qid_a) and (not s0_acc.has(qid_b)) and s1_acc.has(qid_b) and (not s1_acc.has(qid_a)),
		"M5 DensityDirector CommandBus &'accept_quest': Slot 0 & Slot 1 accept isolated quests cleanly via CommandBus")
	_digest_payload["int_cmd"] = {"m4_qlog": qlog.slot_hash(0), "m5_dir": ddir.state_hash()}


func _int_notice_feed_wiring(qdata: _QuestData, catalog: _Catalog) -> void:
	print("-- INT-NTF: Per-Slot NoticeFeed Surfacing (Offers, Escalations, Completions, Failures, Moots) --")
	# 1. M4 NoticeFeed wiring (live Chronicle + 2 slots)
	var feed_m4 := _NoticeFeed.new(true)
	feed_m4.register_slot(0)
	feed_m4.register_slot(1)
	var s1_m4_pre := _Rng.hash_variant(feed_m4.to_dict(1))

	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	ch.create(_DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path())
	ch.run_years(8)
	var s4: int = (3 << 56) | 4
	var qdir := _QuestDirector.new(qdata, 1)
	var qlog := _PlayerQuestLog.new()
	qdir.attach_notice_feed(feed_m4)
	qlog.attach_notice_feed(feed_m4)
	qdir.ensure_player_joined(ch, 0, s4)
	qdir.ensure_player_joined(ch, 1, s4)
	qdir.sync(ch, qlog, 0)

	var threat_q := {}
	for q: Dictionary in qdir.get_quests_by_state("active"):
		if String(q["quest_kind"]) == "clear_threat" and int(q["settlement_id"]) == s4:
			threat_q = q
			break
	var qid := String(threat_q["quest_id"])
	var off_res := qdir.offer_quest_to_slot(0, qid, int(ch.get_tick()))
	qlog.accept_quest(0, threat_q, int(ch.get_tick()))
	qdir.deed_kill_bandit_captain(ch, 0, s4, int(threat_q["situation_id"]), qlog)
	ch.advance_days(2)
	qdir.sync(ch, qlog, 0)

	# The thanks for a threat ended are told as a fight won, and never as a murder seen
	var heads := {}
	for t: Variant in feed_m4.get_toasts(0) + feed_m4.get_pending_toasts(0):
		if t is Dictionary and String((t as Dictionary).get("entry_key", "")).begins_with("deed."):
			heads[String((t as Dictionary)["entry_key"])] = (heads.get(String((t as Dictionary)["entry_key"]), []) as Array) + [String((t as Dictionary).get("text", ""))]
	var thanks := String(qlog.get_entry(0, qid).get("outcome_note", ""))
	_check("INT-NTF-THANKS", String(qlog.get_entry(0, qid).get("status", "")) == "completed" and heads.has("deed.Defeat") and not (heads.get("deed.Kill", []) as Array).any(func(x: String) -> bool: return x == (heads["deed.Defeat"] as Array)[0]),
		"the thanks stand under a fight won, not under blood on his hands: %s (%s)" % [heads, thanks])

	# Also verify fail + moot notice paths on Slot 0 without touching Slot 1
	var synth_f := {"quest_id": "q_ntf_fail", "situation_id": 9101, "situation_kind": "shortage", "settlement_id": s4, "state": "active", "surfaces": {"title": "Grain", "objective": "Deliver", "journal_full": "Deliver"}, "clock": {"days_remaining": 2}}
	var synth_m := {"quest_id": "q_ntf_moot", "situation_id": 9102, "situation_kind": "debt", "settlement_id": s4, "state": "active", "surfaces": {"title": "Debt", "objective": "Collect", "journal_full": "Collect"}, "clock": {"days_remaining": 2}}
	qlog.accept_quest(0, synth_f, int(ch.get_tick()))
	qlog.fail_quest(0, "q_ntf_fail", int(ch.get_tick()) + 10, "Clock expired", [])
	qlog.accept_quest(0, synth_m, int(ch.get_tick()))
	qlog.mark_moot(0, "q_ntf_moot", int(ch.get_tick()) + 20, "Solved by watch", "Watch handled it", [])

	var s0_arr_m4 := feed_m4.pop_arrival_digest(0, s4, 20)
	var s0_journal := feed_m4.get_journal(0)
	var s0_toasts := feed_m4.get_toasts(0)
	var s1_m4_post := _Rng.hash_variant(feed_m4.to_dict(1))
	_check("INT-NTF", bool(off_res.get("ok", false)) and (s0_journal.size() + s0_arr_m4.size()) >= 4 and s0_toasts.size() >= 1 and s1_m4_pre == s1_m4_post,
		"M4 NoticeFeed per-slot surfacing: Slot 0 received %d journal, %d digest & %d toast entries (offer/accept/complete/fail/moot); Slot 1 100%% untouched" % [
			s0_journal.size(), s0_arr_m4.size(), s0_toasts.size()
		])

	# 2. M5 NoticeFeed wiring + simulation hash invariance check!
	var feed_m5 := _NoticeFeed.new(true)
	feed_m5.register_slot(0)
	feed_m5.register_slot(1)
	var d_with := _DensityDirector.new(catalog, 123)
	var d_without := _DensityDirector.new(catalog, 123)
	d_with.attach_notice_feed(feed_m5)
	for d_cur: _DensityDirector in [d_with, d_without]:
		d_cur.configure({"dark_events": 1.0, "twist_rate": 1.0, "complication_rate": 1.0})
		d_cur.join_player(0, 1001, "Aldric")
		d_cur.join_player(1, 1004, "Maren")
	var s1_m5_pre := _Rng.hash_variant(feed_m5.to_dict(1))
	for d_cur: _DensityDirector in [d_with, d_without]:
		var sp_s := d_cur.try_spawn_situation("siege", 1001, "siege_supply", "inside_man")
		var sqid_s := String((sp_s["quest"] as Dictionary)["quest_id"])
		d_cur.accept_quest(0, sqid_s)
		d_cur.current_tick += 1440 * 2
		d_cur.advance_quest_beat(0, sqid_s)
		d_cur.advance_quest_beat(0, sqid_s)
		d_cur.resolve_quest_branch(0, sqid_s, "lead_dawn_sally")

		var sp_p := d_cur.try_spawn_situation("plot_forming", 1001, "the_quiet_cult", "the_informant")
		var sqid_p := String((sp_p["quest"] as Dictionary)["quest_id"])
		d_cur.accept_quest(0, sqid_p)
		d_cur.current_tick += 1440 * 2
		d_cur.advance_quest_beat(0, sqid_p)
		d_cur.resolve_quest_branch(0, sqid_p, "join_plot_dark")

		var sp_m := d_cur.try_spawn_situation("shortage", 1001, "hidden_culprit")
		var mqid := String((sp_m["quest"] as Dictionary)["quest_id"])
		d_cur.accept_quest(0, mqid)
		d_cur.current_tick += 1440 * 2
		d_cur.resolve_quest_moot(mqid, "the Draidor watch", "Relief grain arrived from the north.")
	var m5_s0_pending := feed_m5.pending_arrival_count(0, 1001)
	var m5_s0_arr := feed_m5.pop_arrival_digest(0, 1001, 20)
	var m5_s0_toasts := feed_m5.get_toasts(0)
	var m5_s0_j := feed_m5.get_journal(0)
	var m5_s1_post := _Rng.hash_variant(feed_m5.to_dict(1))
	var hash_invariant := d_with.state_hash() == d_without.state_hash() and d_with.sim_pacing_hash() == d_without.sim_pacing_hash()
	_check("INT-NTF", m5_s0_j.size() >= 3 and m5_s0_toasts.size() >= 1 and m5_s0_pending >= 1 and m5_s1_post == s1_m5_pre and hash_invariant,
		"M5 NoticeFeed per-slot surfacing: Slot 0 got %d journal + %d toast + %d arrival entries, Slot 1 isolated, & state/pacing hashes 100%% invariant" % [
			m5_s0_j.size(), m5_s0_toasts.size(), m5_s0_arr.size()
		])
	_digest_payload["int_ntf"] = {
		"m4_feed_s0": _Rng.hash_variant(feed_m4.to_dict(0)),
		"m5_feed_s0": _Rng.hash_variant(feed_m5.to_dict(0)),
		"m5_dir": d_with.state_hash(),
	}


func _int_save_game_v3_and_session(qdata: _QuestData, catalog: _Catalog) -> void:
	print("-- INT-SAV: SaveGame Format-3 .rlmsav (Live Chronicle + PLYR + QDIR) & GameSession Round-Trip --")
	if not ClassDB.class_exists("Chronicle"):
		_check("INT-SAV", false, "Chronicle GDExtension not registered")
		return

	var tmp_dir := OS.get_temp_dir()
	if tmp_dir.is_empty():
		tmp_dir = ProjectSettings.globalize_path("user://")
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var pid := OS.get_process_id()
	var direct_path := tmp_dir.path_join("realm_step2b_direct_v3_%d.rlmsav" % pid)
	var sess_path := tmp_dir.path_join("realm_step2b_session_v3_%d.rlmsav" % pid)
	var s1: int = (3 << 56) | 1
	var s4: int = (3 << 56) | 4

	# Part 1: Direct SaveGame.save_chronicle_v3 + load_chronicle_envelope with PLYR + QDIR
	var ch_orig: Object = ClassDB.instantiate("Chronicle")
	ch_orig.set_threads(4)
	ch_orig.create(_DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path())
	ch_orig.run_years(2)

	var qdir_orig := _QuestDirector.new(qdata, 1)
	var qlog_orig := _PlayerQuestLog.new()
	qdir_orig.ensure_player_joined(ch_orig, 0, s1)
	qdir_orig.ensure_player_joined(ch_orig, 1, s4)
	qdir_orig.deed_burn_building(ch_orig, 0, s1, "grain", 90, 0, qlog_orig)
	ch_orig.advance_days(2)
	qdir_orig.sync(ch_orig, qlog_orig, 0)
	for q: Dictionary in qdir_orig.get_quests_by_state("active"):
		qlog_orig.accept_quest(0, q, int(ch_orig.get_tick()))
	qlog_orig.set_chronicle_bookmark(0, s1, 2, 1)
	qlog_orig.set_chronicle_bookmark(1, s4, 1, 0)
	qlog_orig.record_rumor(0, {"rumor_id": "v3_rumor_0", "situation_id": 0, "settlement_id": s1, "tick": int(ch_orig.get_tick()), "text": "Grain smoke over Draidor."})

	var ddir_orig := _DensityDirector.new(catalog, 8152386140832988911)  # > 9e15 signed int64!
	ddir_orig.sync_valley_from_chronicle(ch_orig, 5)
	ddir_orig.join_player(0, s1, "Aldric")
	ddir_orig.join_player(1, s4, "Maren")
	ddir_orig.simulate_valley_days(12, 8)
	var act_m5 := ddir_orig.beat_engine.get_quests_by_state("active")
	if not act_m5.is_empty():
		ddir_orig.accept_quest(0, String(act_m5[0]["quest_id"]))

	var orig_ch_hash := String(ch_orig.state_hash())
	var orig_prices: Dictionary = ch_orig.view().prices(s1)
	var orig_sits: Array = ch_orig.view().get_all_situations(s1)
	var orig_wl_flags := {}
	for s: Dictionary in orig_sits:
		var ev_id := int(s["close_event"]) if int(s["close_event"]) != 0 else int(s["event"])
		orig_wl_flags[int(s["id"])] = bool(ch_orig.view().worldline(ev_id))
	var orig_book_txt := _ChronicleBook.export_plain_text_from_data(_ChronicleBook.build_book_data(ch_orig, s1, 0, qlog_orig))
	var orig_qlog_s0 := qlog_orig.slot_hash(0)
	var orig_qlog_s1 := qlog_orig.slot_hash(1)
	var orig_ddir_hash := ddir_orig.state_hash()
	var orig_ddir_pace := ddir_orig.sim_pacing_hash()

	var plyr_chunk := _SaveGame.make_sectioned_chunk("PLYR", [
		_SaveGame.slot_section(0, {"quest_log": qlog_orig.to_slot_save_dict(0), "raw_i64_probe": s1}),
		_SaveGame.slot_section(1, {"quest_log": qlog_orig.to_slot_save_dict(1), "raw_i64_probe": s4}),
	])
	var qdir_chunk := _SaveGame.make_sectioned_chunk("QDIR", [
		_SaveGame.slot_section(_SaveGame.SHARED_SECTION, {
			"quest_director": qdir_orig.save_shared_dict(),
			"density_director": ddir_orig.save_shared_dict(),
		}),
		_SaveGame.slot_section(0, {"density_director": ddir_orig.to_dict(0)}),
		_SaveGame.slot_section(1, {"density_director": ddir_orig.to_dict(1)}),
	])
	var wr_v3 := _SaveGame.save_chronicle_v3(direct_path, ch_orig, [plyr_chunk, qdir_chunk], {"player_slot_count": 2}, false)
	var val_v3 := _SaveGame.validate_file(direct_path)
	var ch_load: Object = ClassDB.instantiate("Chronicle")
	ch_load.set_threads(4)
	var rd_v3 := _SaveGame.load_chronicle_envelope(direct_path, ch_load, _DataRoot.schema_path())

	var qlog_load := _PlayerQuestLog.new()
	var qdir_load := _QuestDirector.new(qdata, 999)
	var ddir_load := _DensityDirector.new(catalog, 999)
	var raw_i64_ok := false
	var chunks_present := false
	if bool(rd_v3["ok"]):
		var ctags: Dictionary = (rd_v3["envelope"] as Dictionary).get("chunks_by_tag", {})
		chunks_present = ctags.has("PLYR") and ctags.has("QDIR") and ctags.has("SITU") and ctags.has("PSLT") and ctags.has("JRNL")
		var plyr_secs: Dictionary = (ctags["PLYR"] as Dictionary).get("decoded_sections", {})
		var s0_sec: Dictionary = plyr_secs["0"]
		var s1_sec: Dictionary = plyr_secs["1"]
		raw_i64_ok = (s0_sec["raw_i64_probe"] is int) and int(s0_sec["raw_i64_probe"]) == s1 \
			and (s1_sec["raw_i64_probe"] is int) and int(s1_sec["raw_i64_probe"]) == s4
		qlog_load.from_slot_save_dict(0, s0_sec["quest_log"])
		qlog_load.from_slot_save_dict(1, s1_sec["quest_log"])
		var qdir_secs: Dictionary = (ctags["QDIR"] as Dictionary).get("decoded_sections", {})
		var sh_sec: Dictionary = qdir_secs[str(_SaveGame.SHARED_SECTION)]
		qdir_load.load_shared_dict(sh_sec["quest_director"])
		ddir_load.load_shared_dict(sh_sec["density_director"])
		ddir_load.from_dict(0, (qdir_secs["0"] as Dictionary)["density_director"])
		ddir_load.from_dict(1, (qdir_secs["1"] as Dictionary)["density_director"])

	var load_sits: Array = ch_load.view().get_all_situations(s1)
	var load_wl_flags := {}
	for s: Dictionary in load_sits:
		var ev_id := int(s["close_event"]) if int(s["close_event"]) != 0 else int(s["event"])
		load_wl_flags[int(s["id"])] = bool(ch_load.view().worldline(ev_id))
	var load_book_txt := _ChronicleBook.export_plain_text_from_data(_ChronicleBook.build_book_data(ch_load, s1, 0, qlog_load))
	var quests_exact := _verify_quest_arrays_exact(qdir_orig.get_all_quests(), qdir_load.get_all_quests())
	var direct_rt_ok := bool(wr_v3["ok"]) and bool(val_v3["ok"]) and bool(rd_v3["ok"]) and chunks_present and raw_i64_ok \
		and String(ch_load.state_hash()) == orig_ch_hash \
		and JSON.stringify(ch_load.view().prices(s1)) == JSON.stringify(orig_prices) \
		and JSON.stringify(load_sits) == JSON.stringify(orig_sits) \
		and load_wl_flags == orig_wl_flags \
		and qlog_load.slot_hash(0) == orig_qlog_s0 and qlog_load.slot_hash(1) == orig_qlog_s1 \
		and load_book_txt == orig_book_txt \
		and quests_exact \
		and ddir_load.world_seed == 8152386140832988911 \
		and ddir_load.state_hash() == orig_ddir_hash and ddir_load.sim_pacing_hash() == orig_ddir_pace
	_check("INT-SAV", direct_rt_ok,
		"SaveGame Format-3 .rlmsav direct round-trip: Chronicle + PLYR + QDIR + >9e15 int64 + Book + exact Variant equality")

	# Post-reload forward parity (+3d Chronicle & +10d DensityDirector)
	ch_orig.advance_days(3)
	ch_load.advance_days(3)
	for _di in 10:
		ddir_orig.step_day()
		ddir_load.step_day()
	_check("INT-SAV", String(ch_orig.state_hash()) == String(ch_load.state_hash()) \
		and ddir_orig.state_hash() == ddir_load.state_hash() \
		and ddir_orig.sim_pacing_hash() == ddir_load.sim_pacing_hash(),
		"Post-reload forward parity (+3d Chronicle=%s, +10d DensityDirector) bit-identical" % String(ch_load.state_hash()))

	# Negative control: tamper 1 byte inside Format-3 .rlmsav -> SaveGame MUST reject!
	var orig_v3_bytes := FileAccess.get_file_as_bytes(direct_path)
	var bad_v3_bytes := orig_v3_bytes.duplicate()
	bad_v3_bytes[bad_v3_bytes.size() - 20] = bad_v3_bytes[bad_v3_bytes.size() - 20] ^ 0xFF
	var fbad := FileAccess.open(direct_path, FileAccess.WRITE)
	fbad.store_buffer(bad_v3_bytes)
	fbad.close()
	var ch_bad: Object = ClassDB.instantiate("Chronicle")
	var bad_v3_res := _SaveGame.load_chronicle_envelope(direct_path, ch_bad, _DataRoot.schema_path())
	var mal_log := _PlayerQuestLog.new()
	var mal_log_ok := (not bool(mal_log.from_save_dict_checked({"format": "realm-m4-player-quest-log", "version": 1, "slots": {"0": "NOT_A_DICT"}})["ok"])) \
		and (not bool(mal_log.from_save_dict_checked({"format": "realm-m4-player-quest-log", "version": 1, "slots": {"-1": {}}})["ok"])) \
		and (not bool(mal_log.from_save_dict_checked({"format": "realm-m4-player-quest-log", "version": 1, "slots": {"0": {"accepted": {"q_1": "BAD"}}}})["ok"]))
	var mal_dir := _QuestDirector.new(qdata, 1)
	var mal_dir_ok := not bool(mal_dir.from_save_dict_checked({"format": "realm-m4-quest-director", "version": 1, "quests": {"q_1": "NOT_A_DICT"}})["ok"])
	_check("INT-SAV", (not bool(bad_v3_res["ok"])) and mal_log_ok and mal_dir_ok,
		"Negative controls: tampered Format-3 .rlmsav ('%s') & malformed PLYR/QDIR dicts rejected cleanly" % String(bad_v3_res.get("code", "")))

	# Part 2: Full GameSession end-to-end save_to_file / load_from_file with all 3 subsystems registered!
	var sess_a := _GameSession.new(1, "world-step2b-test")
	sess_a.set_threads(4)
	var cw := sess_a.create_world(1, "old_empire")
	sess_a.chronicle.run_years(8)
	var sa_log := _PlayerQuestLog.new()
	var sa_qdir := _QuestDirector.new(qdata, 1)
	var sa_ddir := _DensityDirector.new(catalog, 1)
	sa_ddir.sync_valley_from_chronicle(sess_a.chronicle, 5)
	sa_log.attach_notice_feed(sess_a.notice_feed)
	sa_qdir.attach_notice_feed(sess_a.notice_feed)
	sa_ddir.attach_notice_feed(sess_a.notice_feed)
	sess_a.register_subsystem("quest_log", sa_log)
	sess_a.register_subsystem("quest_director", sa_qdir)
	sess_a.register_subsystem("density_director", sa_ddir)
	sess_a.join_slot(501, s4, 0)
	sess_a.join_slot(502, s1, 1)
	sess_a.chronicle.run_to_tick(int(sess_a.chronicle.get_tick()) + 2)
	sa_qdir.sync(sess_a.chronicle, sa_log, 0)
	var sa_active := sa_qdir.get_quests_by_state("active")
	if not sa_active.is_empty():
		sa_log.accept_quest(0, sa_active[0], int(sess_a.chronicle.get_tick()))
	sa_log.set_chronicle_bookmark(0, s4, 3, 0)
	sa_log.set_chronicle_bookmark(1, s1, 1, 0)
	sa_ddir.simulate_valley_days(8, 5)

	var sa_save := sess_a.save_to_file(sess_path, {"format": 3, "keep_backup": false})
	var sess_b := _GameSession.new(999, "world-fresh")
	sess_b.set_threads(4)
	var sb_log := _PlayerQuestLog.new()
	var sb_qdir := _QuestDirector.new(qdata, 999)
	var sb_ddir := _DensityDirector.new(catalog, 999)
	sess_b.register_subsystem("quest_log", sb_log)
	sess_b.register_subsystem("quest_director", sb_qdir)
	sess_b.register_subsystem("density_director", sb_ddir)
	var sb_load := sess_b.load_from_file(sess_path, {"load_chronicle": true})

	var sess_ok := bool(cw["ok"]) and bool(sa_save["ok"]) and bool(sb_load["ok"]) \
		and String(sess_b.chronicle.state_hash()) == String(sess_a.chronicle.state_hash()) \
		and sb_log.slot_hash(0) == sa_log.slot_hash(0) and sb_log.slot_hash(1) == sa_log.slot_hash(1) \
		and _verify_quest_arrays_exact(sa_qdir.get_all_quests(), sb_qdir.get_all_quests()) \
		and sb_ddir.state_hash() == sa_ddir.state_hash() \
		and sb_ddir.sim_pacing_hash() == sa_ddir.sim_pacing_hash() \
		and _Rng.hash_variant(sess_b.notice_feed.to_dict(0)) == _Rng.hash_variant(sess_a.notice_feed.to_dict(0)) \
		and _Rng.hash_variant(sess_b.notice_feed.to_dict(1)) == _Rng.hash_variant(sess_a.notice_feed.to_dict(1))
	_check("INT-SAV", sess_ok,
		"GameSession Format-3 save/load with Chronicle + NoticeFeed + PLYR(PlayerQuestLog) + QDIR(QuestDirector + DensityDirector) bit-identical across 2 slots")

	# Clean up all temporary .rlmsav / .bak files
	for p: String in [direct_path, direct_path + ".bak", sess_path, sess_path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

	_digest_payload["int_sav"] = {
		"direct_ch": orig_ch_hash,
		"direct_ddir": ddir_load.state_hash(),
		"sess_ch": String(sess_b.chronicle.state_hash()),
		"sess_ddir": sb_ddir.state_hash(),
	}


func _int_static_lint() -> void:
	print("-- INT-LNT: Static Lint Across Owned Step 2b Files (0 Singletons, 0 Raw RNG, 0 var_to_bytes) --") # lint-ignore
	var files: Array[String] = [
		"res://core/chronicle_format.gd",
		"res://ui/chronicle_book.gd",
		"res://ui/worldline_view.gd",
	]
	_collect_gd_files("res://quests", files)
	files.sort()

	var singleton_hits := _lint_files(files, SINGLETON_PATTERNS)
	var rng_hits := _lint_files(files, RNG_PATTERNS)
	var ser_hits := _lint_files(files, SERIALIZATION_PATTERNS)

	_check("INT-LNT", singleton_hits.is_empty(),
		"MULTIPLAYER_READY player-singleton lint (%d files): %d violations (%s)" % [
			files.size(), singleton_hits.size(), "CLEAN" if singleton_hits.is_empty() else "; ".join(singleton_hits)
		])
	_check("INT-LNT", rng_hits.is_empty(),
		"Determinism RNG lint (0 randi/randf/RandomNumberGenerator, %d files): %d violations (%s)" % [ # lint-ignore
			files.size(), rng_hits.size(), "CLEAN" if rng_hits.is_empty() else "; ".join(rng_hits)
		])
	_check("INT-LNT", ser_hits.is_empty(),
		"SaveGame serialization lint (0 var_to_bytes/store_var, %d files): %d violations (%s)" % [ # lint-ignore
			files.size(), ser_hits.size(), "CLEAN" if ser_hits.is_empty() else "; ".join(ser_hits)
		])
	_digest_payload["int_lnt"] = {"files": files.size(), "hits": singleton_hits.size() + rng_hits.size() + ser_hits.size()}


# ==============================================================================
# Helpers
# ==============================================================================
static func _collect_label_texts(node: Node) -> Array[String]:
	var out: Array[String] = []
	if node is Label:
		out.append((node as Label).text)
	for child in node.get_children():
		out.append_array(_collect_label_texts(child))
	return out


static func _verify_quest_arrays_exact(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if not _deep_exact_equal(a[i], b[i]):
			return false
	return true


static func _deep_exact_equal(a: Variant, b: Variant) -> bool:
	if typeof(a) != typeof(b):
		return false
	if a is Dictionary:
		var da: Dictionary = a
		var db: Dictionary = b
		if da.size() != db.size():
			return false
		for k in da.keys():
			if not db.has(k) or not _deep_exact_equal(da[k], db[k]):
				return false
		return true
	if a is Array:
		var aa: Array = a
		var ab: Array = b
		if aa.size() != ab.size():
			return false
		for i in aa.size():
			if not _deep_exact_equal(aa[i], ab[i]):
				return false
		return true
	if a is float:
		return absf(float(a) - float(b)) <= 1e-12
	return a == b


static func _collect_gd_files(dir_path: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var fn := d.get_next()
	while fn != "":
		if not fn.begins_with("."):
			var full := dir_path.path_join(fn)
			if d.current_is_dir():
				_collect_gd_files(full, out)
			elif fn.ends_with(".gd"):
				out.append(full)
		fn = d.get_next()
	d.list_dir_end()


static func _lint_files(files: Array[String], patterns: Array) -> Array[String]:
	var regs: Array = []
	for p: Array in patterns:
		var r := RegEx.new()
		r.compile(String(p[0]))
		regs.append([r, String(p[1])])
	var hits: Array[String] = []
	for full: String in files:
		var lines := FileAccess.get_file_as_string(full).split("\n")
		for i in lines.size():
			var ln := lines[i]
			if ln.strip_edges().begins_with("#") or ln.find("# lint-ignore") != -1:
				continue
			for rp: Array in regs:
				if (rp[0] as RegEx).search(ln):
					hits.append("%s:%d (%s)" % [full, i + 1, String(rp[1])])
	return hits
