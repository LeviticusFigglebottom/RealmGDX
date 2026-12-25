extends SceneTree
## M4 Quests, Chronicle Book, Dev Worldline Viewer & Save/Load Automated Gate Suite (Q1-Q6 + Negative Controls).
## Prerequisite on a fresh checkout without `.godot/`:
##   godot --headless --path spikes/m4_quests --import
## Run:
##   godot --headless --path spikes/m4_quests --script res://tests/test_m4_quests.gd
## Exit code = number of failed checks (0 = PASS).

const _DataRoot = preload("res://core/data_root.gd")
const _QuestData = preload("res://quests/quest_data.gd")
const _PlayerQuestLog = preload("res://quests/player_quest_log.gd")
const _QuestDirector = preload("res://quests/quest_director.gd")
const _ChronicleBook = preload("res://ui/chronicle_book.gd")
const _WorldlineView = preload("res://ui/worldline_view.gd")
const _ValleySave = preload("res://core/valley_save.gd")
const _ChronicleFormat = preload("res://core/chronicle_format.gd")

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
]

const UNSEEDED_RNG_PATTERNS := [
	[r'(?<!\.)\brandi\s*\(', "unseeded randi()"], # lint-ignore
	[r'(?<!\.)\brandf\s*\(', "unseeded randf()"], # lint-ignore
	[r'(?<!\.)\brandi_range\s*\(', "unseeded randi_range()"], # lint-ignore
	[r'(?<!\.)\brandf_range\s*\(', "unseeded randf_range()"], # lint-ignore
	[r'(?<!\.)\brandomize\s*\(', "unseeded randomize()"], # lint-ignore
]

var checks: Array[Dictionary] = []
var summary_data: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func check(gate: String, ok: bool, msg: String) -> void:
	checks.append({"gate": gate, "ok": ok, "msg": msg})
	print(("  [PASS] [%s] " % gate if ok else "  [FAIL] [%s] " % gate) + msg)


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== M4 QUESTS & WORLDLINE GATE SUITE (Q1-Q6) ===")

	var qdata := _QuestData.new()
	_gate_q1_data_and_surfaces(qdata)
	_gate_q2_live_chronicle_and_moot(qdata)
	_gate_q3_worldline_divergence()
	_gate_q4_two_player_isolation_and_lint(qdata)
	_gate_q5_save_load_roundtrip(qdata)
	_gate_q6_determinism(qdata)

	var fails := 0
	for c: Dictionary in checks:
		if not bool(c["ok"]):
			fails += 1
	var elapsed := Time.get_ticks_msec() - t0
	var out := {
		"total": checks.size(),
		"passed": checks.size() - fails,
		"failed": fails,
		"elapsed_ms": elapsed,
		"summary": summary_data,
		"checks": checks,
	}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://results"))
	var fa := FileAccess.open("res://results/quests_gates.json", FileAccess.WRITE)
	if fa != null:
		fa.store_string(JSON.stringify(out, "  ") + "\n")
		fa.close()
	print("M4 QUESTS GATES: %s (%d/%d passed, %d ms)" % [
		"PASS" if fails == 0 else "FAIL",
		checks.size() - fails,
		checks.size(),
		elapsed,
	])
	quit(fails)


# ------------------------------------------------------------------ GATE Q1
func _gate_q1_data_and_surfaces(qdata: _QuestData) -> void:
	print("-- Gate Q1: 6 M4 Quest Kinds, Templates & Surface Forms (+ Negative Control) --")
	var missing_err := _DataRoot.missing_error()
	check("Q1", missing_err == "", "DataRoot locates repo data cleanly (%s)" % _DataRoot.dir())

	var loaded := qdata.load_all()
	var val := qdata.validate_all()
	check("Q1", loaded and bool(val["ok"]),
		"QuestData loads & validates all 6 M4 kinds (story=%d, dark=%d, ladders=%d, errors=%d)" % [
			qdata.story_templates.size(), qdata.dark_templates.size(), qdata.clock_ladders.size(), (val["errors"] as Array).size()
		])

	# Materialize all 6 M4 quest kinds with realistic Chronicle-shaped Situation inputs & verify 0 token leaks!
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
	for sf: Dictionary in sit_fixtures:
		var q := dir.materialize_situation(sf, sample_ctx, 1005760)
		var sv := _QuestData.validate_quest_surface(q)
		if bool(sv["ok"]):
			kinds_materialized += 1
		else:
			total_leaks += (sv["leaks"] as Array).size() + (sv["missing"] as Array).size()
		if not (q.get("active_complication", {}) as Dictionary).is_empty():
			active_comps += 1
	check("Q1", kinds_materialized == 6 and total_leaks == 0 and active_comps == 6,
		"All 6/6 M4 quest kinds materialize cleanly with 0 unresolved token leaks and active complications (%d/6)" % kinds_materialized)

	# Negative control: corrupt template with unresolved {token}, #token#, and $slot MUST fail!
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
	check("Q1", (not bool(bad_render["ok"])) and (bad_render["unresolved"] as Array).size() == 3 and (not bool(bad_sv["ok"])) and (not bool(bad_doc_sv["ok"])) and (not bool(bad_val["ok"])),
		"Negative control: corrupt tokens (%d leaked), dev-doc leaks (%d caught), and missing kind rejected cleanly" % [
			(bad_render["unresolved"] as Array).size(), (bad_doc_sv["leaks"] as Array).size()
		])

	# Regression (L1 #4, #9; L2 C1, C4, C9, P3): sweep ALL 28 M4 templates, wolf-pack subkind=1, pronouns, grammar, and empty-ctx/negative-clock edge cases!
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
	# Also sweep live Chronicle seeds 1..5 when DLL is available!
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
	check("Q1", sweep_leaks.is_empty() and seen_templates.size() >= 28 and wolf_ok and grammar_ok and pronoun_ok,
		"Zero dev-doc/token/grammar/pronoun leaks across %d/28 M4 templates + %d live quests (seeds 1..5); wolf subkind=1 consistent (leaks=%d)" % [
			seen_templates.size(), live_sweep_count, sweep_leaks.size()
		])

	# Regression (L1 #9): unknown settlement never fabricates Belorgard/Ashilwyn & negative clocks clamp to 0
	var edge_sit := {"id": 99901, "kind_token": "shortage", "state_token": "open", "place": 999999, "created": 1000, "clock_start": 1000, "due": 5000, "ticks_remaining": -50, "days_remaining": -3, "ladder_token": "standard", "clock_stage_token": "due", "urgency": 0.9, "subkind": 0, "wanting": [], "subjects": []}
	var edge_q := dir.materialize_situation(edge_sit, {}, 5000)
	var edge_cl: Dictionary = edge_q.get("clock", {})
	var no_hardcoded := String(edge_q.get("settlement_name", "")) != "Belorgard" and String(edge_q.get("origin_name", "")) != "Ashilwyn"
	var clamped_ok := int(edge_cl.get("ticks_remaining", -1)) == 0 and int(edge_cl.get("days_remaining", -1)) == 0
	check("Q1", no_hardcoded and clamped_ok,
		"Edge-case safety: missing settlement ('%s'/'%s') avoids hardcoded names & negative clocks clamp to 0" % [
			String(edge_q.get("settlement_name", "")), String(edge_q.get("origin_name", ""))
		])


# ------------------------------------------------------------------ GATE Q2
func _gate_q2_live_chronicle_and_moot(qdata: _QuestData) -> void:
	print("-- Gate Q2: Live M4 Chronicle DLL, Visible Clocks & Organic MOOT (+ Negative Control) --")
	var has_classes := ClassDB.class_exists("Chronicle") and ClassDB.class_exists("ChronicleView")
	check("Q2", has_classes, "Live M4 GDExtension classes registered (Chronicle + ChronicleView)")
	if not has_classes:
		return

	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	var created: bool = bool(ch.create(_DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path()))
	var h0 := String(ch.state_hash())
	var v: Object = ch.view()
	var view_safe: bool = (v != null) and (not v.has_method("get_seed")) and (not v.has_method("world_seed"))
	check("Q2", created and h0 == "0x5b9e0046949f886f" and view_safe,
		"old_empire seed 1 y0 hash matches M4 golden (%s) & ChronicleView is read-only/seed-free" % h0)

	# Advance to jump-in year 8 (has open organic shortages + open organic threat at Belorgard!)
	ch.run_years(8)
	var log := _PlayerQuestLog.new()
	log.ensure_slot(0)
	log.ensure_slot(1)
	var slot1_hash_before := log.slot_hash(1)

	var dir := _QuestDirector.new(qdata, 1)
	var dir_stale := _QuestDirector.new(qdata, 1)
	dir_stale.moot_sync_enabled = false  # Negative control director!

	var sync0 := dir.sync(ch, log, 0)
	dir_stale.sync(ch, null, 0)

	var active0 := dir.get_quests_by_state("active")
	var clock_ok := not active0.is_empty()
	var kinds_seen := {}
	var ladders_seen := {}
	var initial_days := {}
	for q: Dictionary in active0:
		var cl: Dictionary = q["clock"]
		var sv := _QuestData.validate_quest_surface(q)
		clock_ok = clock_ok and int(cl["ticks_remaining"]) > 0 and int(cl["days_remaining"]) > 0 \
			and String(cl["urgency_tier"]) in ["calm", "pressing", "critical", "expired"] \
			and String(cl["clock_kind"]) in ["standard", "recurring"] and bool(sv["ok"])
		kinds_seen[String(q["quest_kind"])] = true
		ladders_seen[String(cl["clock_kind"])] = true
		initial_days[String(q["quest_id"])] = int(cl["days_remaining"])
		# Slot 0 subscribes to active quests; Slot 1 does NOT!
		log.accept_quest(0, q, int(ch.get_tick()))

	check("Q2", clock_ok and active0.size() >= 3 and ladders_seen.has("standard") and ladders_seen.has("recurring"),
		"y8 active Chronicle Situations materialized (%d quests, kinds=%s, clocks=%s, 0 token leaks)" % [
			active0.size(), str(kinds_seen.keys()), str(ladders_seen.keys())
		])

	# Step day-by-day up to 45 days (ZERO player deeds!) until we observe:
	#   (a) visible clock countdown, (b) active complication, (c) organic MOOT transition with why() cause!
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
			# Subscribe Slot 0 to any newly spawned situations too so organic moot hits Slot 0's log!
			log.accept_quest(0, q, int(ch.get_tick()))

		for mq_id: String in sr["newly_moot"]:
			var mq := dir.get_quest(mq_id)
			moot_quests.append(mq)
			if moot_day < 0:
				moot_day = d_i
		if countdown_seen and complication_seen and not moot_quests.is_empty():
			break

	check("Q2", countdown_seen and complication_seen,
		"Visible clock ticks down across game days & deterministic complication activates cleanly")

	var moot_ok := false
	var moot_sample_desc := "none"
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
		moot_sample_desc = "%s (%s @ %s, y8+%dd): cause='%s'" % [qid, String(mq["quest_kind"]), String(mq["settlement_name"]), moot_day, cause_txt]
	check("Q2", moot_ok,
		"Organic MOOT transition recorded cleanly with non-self-referential why() cause & Slot 1 untouched (%s)" % moot_sample_desc)

	# Regression (L1 #6): closed_tick and active_complication.surfaced_tick must NOT drift across subsequent sync() calls!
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
	check("Q2", closed_tick_stable and comp_tick_stable,
		"Tick stability: closed_tick (%d) & active_complication.surfaced_tick (%d) do not drift across subsequent sync() calls" % [
			first_moot_closed_tick, tracked_comp_tick
		])

	# Regression (L1 #3): PlayerQuestLog rejects accepting closed/moot quests, rejects terminal overwrites, rejects pinning closed quests, and rejects negative slots!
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
	check("Q2", accept_moot_rejected and neg_slot_rejected and ok_acc and ok_moot and overwrite_complete_rejected and overwrite_fail_rejected and pin_closed_rejected and status_preserved,
		"PlayerQuestLog guards: reject accept(moot), reject terminal overwrites, reject pin(closed), reject negative slot IDs")

	# Negative control: dir_stale (moot_sync_enabled=false) MUST leave stale active quests caught by find_stale_active_quests!
	var stale_clean := dir.find_stale_active_quests(ch)
	var stale_broken := dir_stale.find_stale_active_quests(ch)
	check("Q2", stale_clean.is_empty() and not stale_broken.is_empty(),
		"Negative control: moot_sync=false leaves %d stale active quest(s) caught by freshness check (moot_sync=true has %d)" % [
			stale_broken.size(), stale_clean.size()
		])
	summary_data["q2_moot_sample"] = moot_sample_desc


# ------------------------------------------------------------------ GATE Q3
func _gate_q3_worldline_divergence() -> void:
	print("-- Gate Q3: M4 Premise Proof — Worldline Divergence (All Signature Deeds + Negative Control) --")
	if not ClassDB.class_exists("Chronicle"):
		check("Q3", false, "Chronicle GDExtension not registered (run --headless --path spikes/m4_quests --import first)")
		return
	var s1: int = (3 << 56) | 1

	# 1. Burn Granary (old_empire seed 1, y2, s1 Draidor, +5d)
	var r_burn := _WorldlineView.run_scenario({
		"preset": "old_empire", "seed": 1, "jump_in_year": 2, "settlement_id": s1,
		"deed": "burn_granary", "forward_days": 5, "player_slot": 0, "amount": 90,
	})
	var g_burn: Dictionary = (r_burn.get("price_deltas", [{}]) as Array)[0]
	var burn_sits: Array = r_burn.get("situation_diffs", [])
	var burn_short_opened := false
	for sd: Dictionary in burn_sits:
		if String(sd["kind"]) == "shortage" and String(sd["player_state"]) == "open" and bool(sd["player_linked"]):
			burn_short_opened = true
	var burn_ok := bool(r_burn["ok"]) and bool(r_burn["diverged"]) \
		and float(g_burn["player_price"]) > float(g_burn["control_price"]) * 5.0 \
		and burn_short_opened and int(r_burn["summary_metrics"]["worldline_event_count"]) >= 2 \
		and int(r_burn["summary_metrics"]["max_why_depth"]) >= 2 \
		and bool(r_burn["chronicle_book_diff"]["distinct"])
	check("Q3", burn_ok,
		"burn_granary (%s y2+5d): grain %.2f->%.2f (%+.0f%%), shortage opened, wl_events=%d (why=%d), book distinct, H=%s!=%s" % [
			String(r_burn["scenario"]["settlement_name"]), float(g_burn["control_price"]), float(g_burn["player_price"]),
			float(g_burn["pct_change"]), int(r_burn["summary_metrics"]["worldline_event_count"]),
			int(r_burn["summary_metrics"]["max_why_depth"]), String(r_burn["control"]["state_hash"]), String(r_burn["player"]["state_hash"])
		])

	# 2. Deliver Grain during organic shortage (old_empire seed 1, y8, auto-selected starving town, +3d)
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
	check("Q3", deliv_ok,
		"deliver_grain (%s y8+3d): grain %.2f->%.2f (%+.1f%%), organic shortage resolved, wl_events=%d (why=%d), book distinct" % [
			String(r_deliv["scenario"]["settlement_name"]), float(g_deliv["control_price"]), float(g_deliv["player_price"]),
			float(g_deliv["pct_change"]), int(r_deliv["summary_metrics"]["worldline_event_count"]),
			int(r_deliv["summary_metrics"]["max_why_depth"])
		])

	# 3. Raid Caravan (old_empire seed 1, y2, first in-transit caravan, +5d)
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
	check("Q3", raid_ok,
		"raid_caravan (%s y2+5d): max_price_delta=%.2f (%+.1f%%), caravan_missing opened, car_diffs=%d, wl_events=%d (why=%d)" % [
			String(r_raid["scenario"]["settlement_name"]),
			float(r_raid["summary_metrics"]["max_abs_price_delta"]),
			float(r_raid["summary_metrics"]["max_pct_price_change"]),
			int(r_raid["summary_metrics"]["caravan_diff_count"]),
			int(r_raid["summary_metrics"]["worldline_event_count"]),
			int(r_raid["summary_metrics"]["max_why_depth"])
		])

	# 4. Kill Bandit Captain (old_empire seed 1, y8, organic threat at Belorgard s4, +3d)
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
	check("Q3", kill_ok,
		"kill_bandit_captain (%s y8+3d): threat resolved, wl_events=%d (why=%d), book distinct, H=%s!=%s" % [
			String(r_kill["scenario"]["settlement_name"]),
			int(r_kill["summary_metrics"]["worldline_event_count"]),
			int(r_kill["summary_metrics"]["max_why_depth"]),
			String(r_kill["control"]["state_hash"]), String(r_kill["player"]["state_hash"])
		])

	# Negative control: No-op Control vs Control MUST report 0 divergence!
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
	check("Q3", noop_ok,
		"Negative control (Control vs Control): 0 divergence, identical hash=%s, 0 price/situation/worldline diffs" % String(r_noop["control"]["state_hash"]))

	# Regression (L2 C2, C3, C5, C6, P2, P3): WorldlineView UI semantics, closed-situation clocks, raid_caravan diff priority, & temp-file cleanliness!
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
	var burn_texts := _collect_label_texts(burn_view)
	burn_view.free()
	var burn_joined := "\n".join(burn_texts)
	var burn_ui_ok := (burn_joined.find("Ruined +0") == -1) \
		and (burn_joined.find("Famine: NO → YES") != -1) \
		and (burn_joined.find("1 Settlement Diff") != -1) and (burn_joined.find("1 Settlement Diffs") == -1) \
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

	var res_dir := DirAccess.open("res://results")
	var no_tmp_in_results := true
	if res_dir != null:
		res_dir.list_dir_begin()
		var fn := res_dir.get_next()
		while fn != "":
			if fn.begins_with("tmp_wl_") and fn.ends_with(".rlmsav"):
				no_tmp_in_results = false
			fn = res_dir.get_next()
		res_dir.list_dir_end()

	check("Q3", closed_clocks_clean and burn_ui_ok and noop_ui_ok and raid_car_ok and no_tmp_in_results,
		"WorldlineView UI regressions: closed clocks hidden, Famine NO->YES shown, Ruined +0 hidden, '=' on IDENTICAL, raid_caravan diff prioritized, no tmp_wl in res://results")

	summary_data["worldline_proofs"] = {
		"burn_granary": {
			"settlement": r_burn["scenario"]["settlement_name"],
			"control_grain": g_burn["control_price"],
			"player_grain": g_burn["player_price"],
			"pct_change": g_burn["pct_change"],
			"worldline_events": r_burn["summary_metrics"]["worldline_event_count"],
			"max_why_depth": r_burn["summary_metrics"]["max_why_depth"],
			"control_hash": r_burn["control"]["state_hash"],
			"player_hash": r_burn["player"]["state_hash"],
		},
		"deliver_grain": {
			"settlement": r_deliv["scenario"]["settlement_name"],
			"control_grain": g_deliv["control_price"],
			"player_grain": g_deliv["player_price"],
			"pct_change": g_deliv["pct_change"],
			"worldline_events": r_deliv["summary_metrics"]["worldline_event_count"],
			"max_why_depth": r_deliv["summary_metrics"]["max_why_depth"],
			"control_hash": r_deliv["control"]["state_hash"],
			"player_hash": r_deliv["player"]["state_hash"],
		},
		"raid_caravan": {
			"settlement": r_raid["scenario"]["settlement_name"],
			"max_abs_price_delta": r_raid["summary_metrics"]["max_abs_price_delta"],
			"max_pct_price_change": r_raid["summary_metrics"]["max_pct_price_change"],
			"caravan_diffs": r_raid["summary_metrics"]["caravan_diff_count"],
			"worldline_events": r_raid["summary_metrics"]["worldline_event_count"],
			"max_why_depth": r_raid["summary_metrics"]["max_why_depth"],
			"control_hash": r_raid["control"]["state_hash"],
			"player_hash": r_raid["player"]["state_hash"],
		},
		"kill_bandit_captain": {
			"settlement": r_kill["scenario"]["settlement_name"],
			"worldline_events": r_kill["summary_metrics"]["worldline_event_count"],
			"max_why_depth": r_kill["summary_metrics"]["max_why_depth"],
			"control_hash": r_kill["control"]["state_hash"],
			"player_hash": r_kill["player"]["state_hash"],
		},
	}


# ------------------------------------------------------------------ GATE Q4
func _gate_q4_two_player_isolation_and_lint(qdata: _QuestData) -> void:
	print("-- Gate Q4: 2-Player Slot Isolation (MULTIPLAYER_READY.md) & Static Lint --")
	if not ClassDB.class_exists("Chronicle"):
		check("Q4", false, "Chronicle GDExtension not registered (run --headless --path spikes/m4_quests --import first)")
		return
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	ch.create(_DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path())
	ch.run_years(8)

	var s1: int = (3 << 56) | 1
	var s4: int = (3 << 56) | 4
	var dir := _QuestDirector.new(qdata, 1)
	var log := _PlayerQuestLog.new()
	log.ensure_slot(0)
	log.ensure_slot(1)
	var p0_row := dir.ensure_player_joined(ch, 0, s4)
	var p1_row := dir.ensure_player_joined(ch, 1, s1)
	check("Q4", int(p0_row.get("person", 0)) != 0 and int(p1_row.get("person", 0)) != 0 and int(p0_row["person"]) != int(p1_row["person"]),
		"Chronicle joined 2 distinct PlayerSlots (slot0=%d, slot1=%d)" % [int(p0_row.get("person", 0)), int(p1_row.get("person", 0))])

	dir.sync(ch, log, 0)
	var active := dir.get_quests_by_state("active")
	var slot1_hash_before := log.slot_hash(1)
	var slot1_bm_before := log.get_chronicle_bookmark(1, s4)

	# Slot 0 accepts quests, pins, records rumor, turns Chronicle Book pages, and resolves Belorgard threat!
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
	book.open_for_settlement(ch, s4, 0, log)
	book.set_chapter(2, 0)
	book.next_page(0)
	book.free()

	dir.deed_kill_bandit_captain(ch, 0, s4, int(threat_q.get("situation_id", 0)), log)
	ch.advance_days(2)
	dir.sync(ch, log, 0)

	var slot0_resolved := String(log.get_entry(0, String(threat_q.get("quest_id", ""))).get("status", "")) == "completed"
	var slot1_hash_after := log.slot_hash(1)
	var slot1_bm_after := log.get_chronicle_bookmark(1, s4)
	check("Q4", slot0_resolved and slot1_hash_before == slot1_hash_after and slot1_bm_before == slot1_bm_after,
		"Slot 0 accepted/completed quest & bookmarked Book while Slot 1 remained 100%% isolated (slot1_hash unchanged=%s)" % str(slot1_hash_before == slot1_hash_after))

	# Reverse isolation: Slot 1 accepts its own quest & bookmarks Book -> Slot 0 hash stays unchanged!
	var slot0_hash_mid := log.slot_hash(0)
	if not other_q.is_empty():
		log.accept_quest(1, other_q, int(ch.get_tick()))
	log.set_chronicle_bookmark(1, s1, 1, 0)
	check("Q4", log.slot_hash(0) == slot0_hash_mid and log.slot_hash(1) != slot1_hash_before,
		"Reverse isolation: Slot 1 quest acceptance & bookmarking never mutate Slot 0")

	# Regression (L1 #1): departed/inactive (`active == false`) player slots MUST be rejected by submit_deed_for_slot & submit_command_for_slot!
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
	check("Q4", (not bool(burn_rej["ok"])) and (not bool(cmd_rej["ok"])) and leave_sits_open == 0 and grain_after_leave < grain_before_leave * 2.0,
		"Inactive/departed slot rejection: player_leave(1) blocks deeds & commands cleanly (grain %.2f -> %.2f, shortages=%d)" % [
			grain_before_leave, grain_after_leave, leave_sits_open
		])

	# Regression (L1 P1): shared-quest actor attribution — when both Slot 0 & Slot 1 accept Belorgard's threat and only Slot 0 clears it,
	# Slot 0 gets completed (player_linked=true, resolved_by_slot=0) while Slot 1 becomes moot (player_linked=false, resolved_by_slot=0)!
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
	check("Q4", attr_ok,
		"Shared-quest multiplayer attribution: acting Slot 0 -> completed (player_linked=true), non-acting Slot 1 -> moot ('%s')" % String(sh_e1.get("moot_cause", "")))

	# Regression (L2 C3, C5, C7): ChronicleBook valley-wide Worldline deed filter, Folio 1 rumors, closed-situation plain text, & clean formatting!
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
	check("Q4", has_valley_deed and rumor_on_folio1 and no_closed_clocks and realm_cap_ok and no_cli_gaps,
		"ChronicleBook regressions: valley Worldline deed surfaced=%s, rumor idx=%d (Folio 1), no closed clocks=%s, realm='%s', CLI spacing normalized" % [
			str(has_valley_deed), rumor_idx, str(no_closed_clocks), String(bk_s4.get("realm_name", ""))
		])

	# Static player-singleton & unseeded-RNG lint across ALL .gd files in spikes/m4_quests/
	var singleton_hits := _lint_tree("res://", SINGLETON_PATTERNS)
	var rng_hits := _lint_tree("res://", UNSEEDED_RNG_PATTERNS)
	check("Q4", singleton_hits.is_empty(),
		"MULTIPLAYER_READY player-singleton static lint: %d violations (%s)" % [
			singleton_hits.size(), "CLEAN" if singleton_hits.is_empty() else "; ".join(singleton_hits)
		])
	check("Q4", rng_hits.is_empty(),
		"Determinism static lint (0 unseeded randi/randf/randomize): %d violations (%s)" % [
			rng_hits.size(), "CLEAN" if rng_hits.is_empty() else "; ".join(rng_hits)
		])


# ------------------------------------------------------------------ GATE Q5
func _gate_q5_save_load_roundtrip(qdata: _QuestData) -> void:
	print("-- Gate Q5: Save/Load Round-Trip with Deltas (+ Corruption Negative Controls) --")
	if not ClassDB.class_exists("Chronicle"):
		check("Q5", false, "Chronicle GDExtension not registered (run --headless --path spikes/m4_quests --import first)")
		return
	var s1: int = (3 << 56) | 1
	var s4: int = (3 << 56) | 4
	var ch_orig: Object = ClassDB.instantiate("Chronicle")
	ch_orig.set_threads(4)
	ch_orig.create(_DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path())
	ch_orig.run_years(2)

	var dir_orig := _QuestDirector.new(qdata, 1)
	var log_orig := _PlayerQuestLog.new()
	dir_orig.ensure_player_joined(ch_orig, 0, s1)
	dir_orig.ensure_player_joined(ch_orig, 1, s4)
	ch_orig.advance_days(1)

	# Submit real deed on Slot 0 -> price spike + player-linked shortage!
	dir_orig.deed_burn_building(ch_orig, 0, s1, "grain", 90, 0, log_orig)
	ch_orig.advance_days(2)
	dir_orig.sync(ch_orig, log_orig, 0)

	var active_s1 := dir_orig.get_quests_by_state("active")
	if not active_s1.is_empty():
		log_orig.accept_quest(0, active_s1[0], int(ch_orig.get_tick()))
	log_orig.set_chronicle_bookmark(0, s1, 1, 0)
	log_orig.set_chronicle_bookmark(1, s4, 3, 0)
	log_orig.record_rumor(1, {"rumor_id": "r_s4", "situation_id": 0, "settlement_id": s4, "tick": int(ch_orig.get_tick()), "text": "Smoke rose over Draidor."})

	var orig_hash := String(ch_orig.state_hash())
	var orig_prices: Dictionary = ch_orig.view().prices(s1)
	var orig_sits: Array = ch_orig.view().get_all_situations(s1)
	var orig_s0_hash := log_orig.slot_hash(0)
	var orig_s1_hash := log_orig.slot_hash(1)
	var orig_book_txt := _ChronicleBook.export_plain_text_from_data(_ChronicleBook.build_book_data(ch_orig, s1, 0, log_orig))

	var wl_flags_orig := {}
	for s: Dictionary in orig_sits:
		var ev_id := int(s["close_event"]) if int(s["close_event"]) != 0 else int(s["event"])
		wl_flags_orig[int(s["id"])] = bool(ch_orig.view().worldline(ev_id))

	var tmp_dir := OS.get_temp_dir()
	if tmp_dir.is_empty():
		tmp_dir = ProjectSettings.globalize_path("user://")
	var save_base := tmp_dir.path_join("realm_m4_tmp_q5_valley_save_%d" % OS.get_process_id())
	var sv_res := _ValleySave.save_bundle(save_base, ch_orig, dir_orig, log_orig, {
		"focus_settlement": str(s1),
		"settlement_id_raw": s1,  # Regression (L1 #5): raw 64-bit int > 9e15 MUST round-trip without checksum self-rejection!
		"grain_price": float(orig_prices["goods"][0]["price"]),
		"slot0_hash": orig_s0_hash,
		"slot1_hash": orig_s1_hash,
	})
	var hdr: Dictionary = sv_res.get("header", {})
	var chunks: Array = hdr.get("chunks", [])
	var cvers: Dictionary = hdr.get("chunk_versions", {})
	var wire_ok := bool(sv_res["ok"]) and int(hdr.get("contract_major", -1)) == 0 and int(hdr.get("contract_minor", -1)) == 4 \
		and ("ANML" in chunks) and int(cvers.get("ANML", 0)) == 1 and int(hdr.get("anml_bytes_per_row", 0)) == 76 \
		and int(cvers.get("PRTY", 0)) == 2 and int(cvers.get("SITU", 0)) == 3 and ("PSLT" in chunks)
	check("Q5", wire_ok,
		"ValleySave wrote RLMSAVE contract 0.4 (%d chunks, ANML v1=%d rows x %dB, PRTY v2, SITU v3, PSLT)" % [
			chunks.size(), int(hdr.get("anml_rows", 0)), int(hdr.get("anml_bytes_per_row", 0))
		])

	# Reload into brand-new instances!
	var ch_load: Object = ClassDB.instantiate("Chronicle")
	ch_load.set_threads(4)
	var dir_load := _QuestDirector.new(qdata, 999)
	var log_load := _PlayerQuestLog.new()
	var ld_res := _ValleySave.load_bundle(save_base, _DataRoot.schema_path(), ch_load, dir_load, log_load)

	var load_hash := String(ch_load.state_hash())
	var load_prices: Dictionary = ch_load.view().prices(s1)
	var load_sits: Array = ch_load.view().get_all_situations(s1)
	var wl_flags_load := {}
	for s: Dictionary in load_sits:
		var ev_id := int(s["close_event"]) if int(s["close_event"]) != 0 else int(s["event"])
		wl_flags_load[int(s["id"])] = bool(ch_load.view().worldline(ev_id))
	var load_book_txt := _ChronicleBook.export_plain_text_from_data(_ChronicleBook.build_book_data(ch_load, s1, 0, log_load))

	var loaded_delta: Dictionary = ld_res.get("delta_table", {})
	var raw_i64_ok := (loaded_delta.get("settlement_id_raw") is int) and (int(loaded_delta.get("settlement_id_raw", 0)) == s1)
	var dir_dict_exact := (JSON.stringify(dir_orig.to_dict()) == JSON.stringify(dir_load.to_dict()))
	var quests_exact := _verify_quest_arrays_exact(dir_orig.get_all_quests(), dir_load.get_all_quests())
	var rt_ok := bool(ld_res["ok"]) and (load_hash == orig_hash) \
		and (JSON.stringify(load_prices) == JSON.stringify(orig_prices)) \
		and (JSON.stringify(load_sits) == JSON.stringify(orig_sits)) \
		and (wl_flags_load == wl_flags_orig) \
		and (log_load.slot_hash(0) == orig_s0_hash) \
		and (log_load.slot_hash(1) == orig_s1_hash) \
		and (load_book_txt == orig_book_txt) \
		and raw_i64_ok and dir_dict_exact and quests_exact
	check("Q5", rt_ok,
		"Reload reproduces bit-identical state_hash (%s), 8-good prices, situations, worldline() flags, 2-slot logs, Chronicle Book, raw int64 (>9e15), & exact QuestDirector round-trip" % load_hash)

	# Post-reload forward parity (+3d)
	ch_orig.advance_days(3)
	ch_load.advance_days(3)
	check("Q5", String(ch_orig.state_hash()) == String(ch_load.state_hash()),
		"Post-reload +3d forward parity remains bit-identical (%s)" % String(ch_load.state_hash()))

	# Negative controls: corrupt meta checksum, corrupt binary byte, missing path, crafted int64 overflow clen, trailing garbage, 0-byte hash, malformed from_dict!
	var abs_meta := save_base + ".meta.json"
	var abs_sav := save_base + ".rlmsav"
	var orig_meta_txt := FileAccess.get_file_as_string(abs_meta)
	var orig_sav_bytes := FileAccess.get_file_as_bytes(abs_sav)

	# 1. Tamper meta JSON
	var fm := FileAccess.open(abs_meta, FileAccess.WRITE)
	fm.store_string(orig_meta_txt.replace("Draidor", "TamperedTown"))
	fm.close()
	var ch_bad1: Object = ClassDB.instantiate("Chronicle")
	var bad_meta_res := _ValleySave.load_bundle(save_base, _DataRoot.schema_path(), ch_bad1, _QuestDirector.new(qdata, 1), _PlayerQuestLog.new())

	# Restore meta, tamper 1 byte inside .rlmsav
	fm = FileAccess.open(abs_meta, FileAccess.WRITE)
	fm.store_string(orig_meta_txt)
	fm.close()
	var sav_b := orig_sav_bytes.duplicate()
	sav_b[sav_b.size() - 10] = sav_b[sav_b.size() - 10] ^ 0xFF
	var fs := FileAccess.open(abs_sav, FileAccess.WRITE)
	fs.store_buffer(sav_b)
	fs.close()
	var ch_bad2: Object = ClassDB.instantiate("Chronicle")
	var bad_bin_res := _ValleySave.load_bundle(save_base, _DataRoot.schema_path(), ch_bad2, _QuestDirector.new(qdata, 1), _PlayerQuestLog.new())

	# Missing path
	var ch_bad3: Object = ClassDB.instantiate("Chronicle")
	var bad_miss_res := _ValleySave.load_bundle(tmp_dir.path_join("realm_m4_does_not_exist"), _DataRoot.schema_path(), ch_bad3, _QuestDirector.new(qdata, 1), _PlayerQuestLog.new())

	# Regression (L1 #2): crafted 80-byte RLMSAVE with clen = 0x7FFFFFFFFFFFFFFF MUST fail cleanly in <200ms with 0 overflow/hang!
	var ovf_path := tmp_dir.path_join("realm_m4_tmp_ovf_%d.rlmsav" % OS.get_process_id())
	var ovf_b := PackedByteArray()
	ovf_b.resize(80)
	var magic_b := PackedByteArray([82, 76, 77, 83, 65, 86, 69, 0])
	for i in 8:
		ovf_b[i] = magic_b[i]
	# Header fixed fields (8..32 = 24B), 3 empty length-prefixed strings (32..44 = 12B), cursor+hash (44..60 = 16B) -> chunk 0 starts at offset 60!
	ovf_b[60] = 65; ovf_b[61] = 78; ovf_b[62] = 77; ovf_b[63] = 76  # "ANML"
	# clen = 0x7FFFFFFFFFFFFFFF at offset 68..75 (little endian)
	for i in 7:
		ovf_b[68 + i] = 0xFF
	ovf_b[75] = 0x7F
	var fovf := FileAccess.open(ovf_path, FileAccess.WRITE)
	fovf.store_buffer(ovf_b)
	fovf.close()
	var t_ovf0 := Time.get_ticks_msec()
	var ovf_hdr := _ValleySave.inspect_rlmsave_header(ovf_path)
	var ovf_ms := Time.get_ticks_msec() - t_ovf0
	DirAccess.remove_absolute(ovf_path)
	var ovf_ok := (not bool(ovf_hdr.get("ok", true))) and (not String(ovf_hdr.get("error", "")).is_empty()) and (ovf_ms < 200)

	# Regression (L1 #2): trailing garbage (+10B) on valid RLMSAVE returns ok=false with non-empty error string!
	var trl_path := tmp_dir.path_join("realm_m4_tmp_trail_%d.rlmsav" % OS.get_process_id())
	var trl_b := orig_sav_bytes.duplicate()
	for _ti in 10:
		trl_b.append(0x55)
	var ftrl := FileAccess.open(trl_path, FileAccess.WRITE)
	ftrl.store_buffer(trl_b)
	ftrl.close()
	var trl_hdr := _ValleySave.inspect_rlmsave_header(trl_path)
	DirAccess.remove_absolute(trl_path)
	var trail_ok := (not bool(trl_hdr.get("ok", true))) and (not String(trl_hdr.get("error", "")).is_empty())

	# Regression (L1 #5): 0-byte SHA-256 produces empty-string SHA-256 cleanly with 0 engine errors!
	var zero_sha := _ValleySave._sha256_bytes(PackedByteArray())
	var zero_sha_ok := (zero_sha == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")

	# Regression (L1 #8): malformed from_dict() rejects non-Dictionary entries cleanly with 0 script errors!
	var mal_log := _PlayerQuestLog.new()
	var mal_log_ok := (not mal_log.from_dict({"format": "realm-m4-player-quest-log", "version": 1, "slots": {"0": "NOT_A_DICT"}})) \
		and (not mal_log.from_dict({"format": "realm-m4-player-quest-log", "version": 1, "slots": {"-1": {}}})) \
		and (not mal_log.from_dict({"format": "realm-m4-player-quest-log", "version": 1, "slots": {"0": {"accepted": {"q_1": "BAD"}}}}))
	var mal_dir := _QuestDirector.new(qdata, 1)
	var mal_dir_ok := (not mal_dir.from_dict({"format": "realm-m4-quest-director", "version": 1, "quests": {"q_1": "NOT_A_DICT"}}))

	DirAccess.remove_absolute(abs_meta)
	DirAccess.remove_absolute(abs_sav)

	var meta_err := String(bad_meta_res.get("error", ""))
	var bin_err := String(bad_bin_res.get("error", ""))
	check("Q5", (not bool(bad_meta_res["ok"])) and meta_err.find("checksum") != -1 \
		and (not bool(bad_bin_res["ok"])) and bin_err.find("SHA-256") != -1 \
		and (not bool(bad_miss_res["ok"])),
		"Negative controls: corrupt meta ('%s'), corrupt binary ('%s') & missing path rejected cleanly" % [
			meta_err, bin_err
		])
	check("Q5", ovf_ok and trail_ok and zero_sha_ok and mal_log_ok and mal_dir_ok,
		"Adversarial save/load hardening: clen=0x7FFFFFFFFFFFFFFF failed in <200ms, trailing +10B error='%s', 0-byte SHA clean, malformed from_dict rejected" % [
			String(trl_hdr.get("error", ""))
		])


# ------------------------------------------------------------------ GATE Q6
func _gate_q6_determinism(qdata: _QuestData) -> void:
	print("-- Gate Q6: End-to-End Determinism (Quests, Templates, Book Text & Worldline Diff JSON) --")
	if not ClassDB.class_exists("Chronicle"):
		check("Q6", false, "Chronicle GDExtension not registered (run --headless --path spikes/m4_quests --import first)")
		return
	var run_a := _run_determinism_snapshot(qdata)
	var run_b := _run_determinism_snapshot(qdata)
	var same_quests := (String(run_a["quests_json"]) == String(run_b["quests_json"]))
	var same_book := (String(run_a["book_text"]) == String(run_b["book_text"]))
	var same_wl := (String(run_a["worldline_json"]) == String(run_b["worldline_json"]))
	var same_hash := (String(run_a["state_hash"]) == String(run_b["state_hash"]))
	check("Q6", same_quests and same_book and same_wl and same_hash,
		"Two independent runs produce 100%% identical quest IDs/templates/text, Chronicle Book (%d chars), Worldline JSON & state_hash (%s)" % [
			String(run_a["book_text"]).length(), String(run_a["state_hash"])
		])


func _run_determinism_snapshot(qdata: _QuestData) -> Dictionary:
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
		"quests_json": JSON.stringify(dir.get_all_quests()),
		"book_text": book_txt,
		"worldline_json": JSON.stringify(wl),
	}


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
		# PackedInt64Array / Array[int] vs generic Array match only when both are same exact Variant type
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


# ------------------------------------------------------------------ Static Lint Helper
func _lint_tree(root_dir: String, patterns: Array) -> Array[String]:
	var regs: Array = []
	for p: Array in patterns:
		var r := RegEx.new()
		r.compile(String(p[0]))
		regs.append([r, String(p[1])])
	var hits: Array[String] = []
	_lint_dir_recursive(root_dir, regs, hits)
	return hits


func _lint_dir_recursive(dir_path: String, regs: Array, hits: Array[String]) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		if not name.begins_with("."):
			var full := dir_path.path_join(name)
			if d.current_is_dir():
				_lint_dir_recursive(full, regs, hits)
			elif name.ends_with(".gd"):
				var lines := FileAccess.get_file_as_string(full).split("\n")
				for i in lines.size():
					var ln := lines[i]
					if ln.strip_edges().begins_with("#") or ln.find("# lint-ignore") != -1:
						continue
					for rp: Array in regs:
						if (rp[0] as RegEx).search(ln):
							hits.append("%s:%d (%s)" % [full, i + 1, String(rp[1])])
		name = d.get_next()
	d.list_dir_end()
