extends SceneTree
## Lane c-theme (B5 / M10): the fantasy theme's generated quest and rumour text is byte-identical to what the
## producers made before their tables moved to data/themes/fantasy/ (docs/prod/theme/README.md, "Digest").
##
## Generates, under the default (fantasy) theme:
##   m4  QuestDirector.materialize_situation: 6 situation kinds x world seeds 1..40 (240 quests), and 7 kinds
##       settled by the world (moot) x seeds 1..5 (35)
##   m5  M5BeatEngine.materialize_quest: 14 kinds x seeds 1..10, then every clock run out (moot or failed),
##       + every template x seeds 1..3
##   em  RumourContractEngine.synthesize_from_chronicle (live Chronicle old_empire seed 1, year 8),
##       all 6 archetypes x engine seeds 1..40, with every case's suspects and clues           (240 contracts)
##   tg  ChronicleFormat.parse_event_line() for every chronicle tag (the tag labels)
## and hashes each section with RealmRng.hash_variant (types included: an int that became a float moves it).
##
## The EXPECTED digests were generated on a clean checkout of claude/overhaul-integration (11bc98df), before
## this lane's moves, with the same script. If you change quest/rumour content on purpose, rerun with
## `-- --print` and update EXPECTED, saying so in your lane README.
##
##   godot --headless --path game --script res://themes/tests/test_theme_fantasy_digest.gd [-- --print] [-- --dump DIR]

const _DataRoot = preload("res://core/data_root.gd")
const _Rng = preload("res://core/rng.gd")
const _QuestData = preload("res://quests/quest_data.gd")
const _QuestDirector = preload("res://quests/quest_director.gd")
const _Catalog = preload("res://quests/m5_quest_catalog.gd")
const _BeatEngine = preload("res://quests/m5_beat_engine.gd")
const _Engine = preload("res://quests/emergent/rumour_contract_engine.gd")
const _ChronicleFormat = preload("res://core/chronicle_format.gd")

## Section -> hash at claude/overhaul-integration 11bc98df (pre-move producers),
## with `tg` updated after cloud-m-all added DECREE and REPEAL tags to data/themes/fantasy/chronicle/tags.json, and
## `m4`/`m5` after cloud X voice names gave the quest rivals names no Belorgard person has (docs/cloud/x/VOICE.md 6).
## They were pinned before the voice pass over the same texts; again 2026-12-22 (Z) on the merge: compared line by line with
## the tree before it, only words moved (coppers for silver and pence, headings in sentence case, the rivals' names).
## Again 2026-12-29 (Z), on the repair join: all four are those of the owner's build of 25 December, 86ae59887d, whose 968 texts the join
## has byte for byte (both dumped and compared). What moved between 22 and 25 December was not read line by line here.
const EXPECTED := {
	"m4": "5042b659948587d1506a3af41d20631b066e7bf5450ec243c04ee60590ebcf8f",
	"m5": "255a2073fd41a44d6d4efa668e9499e9cb7f5388e46c70d375ecb0ca49ce361f",
	"em": "086581a695bd9d28afc20ae422d45ee23517bb094a1d8ba29ace6845d0e9d799",
	"tg": "ede0f830560feb0577ea7cab2248e04f66ecaad4fa557267c0317b700eabad19",
}

var _dump_dir := ""
var _print_only := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--print":
			_print_only = true
		elif args[i] == "--dump" and i + 1 < args.size():
			_dump_dir = args[i + 1]
	if _DataRoot.missing_error() != "":
		print("THEME DIGEST: FAIL (no data root)")
		quit(1)
		return
	var got := {
		"m4": _section_m4(),
		"m5": _section_m5(),
		"em": _section_em(),
		"tg": _section_tg(),
	}
	var bad := 0
	for k: String in ["m4", "m5", "em", "tg"]:
		var h := _Rng.hash_variant(got[k])
		var want := String(EXPECTED.get(k, ""))
		var ok := h == want
		if not ok:
			bad += 1
		print("  [%s] %s %s (%d items)%s" % ["PASS" if ok else ("INFO" if _print_only else "FAIL"), k, h,
			(got[k] as Array).size(), "" if ok else " expected %s" % want])
		if _dump_dir != "":
			var f := FileAccess.open(_dump_dir.path_join("%s.txt" % k), FileAccess.WRITE)
			if f != null:
				for item: Variant in got[k]:
					f.store_line(JSON.stringify(item, "", true))
				f.close()
	if _print_only:
		print("THEME DIGEST: PRINTED")
		quit(0)
		return
	print("THEME DIGEST: %s (%d/4 sections identical)" % ["PASS" if bad == 0 else "FAIL", 4 - bad])
	quit(0 if bad == 0 else 1)


func _section_m4() -> Array:
	var qdata := _QuestData.new()
	qdata.load_all()
	var ctx := {
		"settlement_names": {101: "Belorgard", 102: "Draidor", 103: "Ashilwyn"},
		"settlements_by_id": {101: {"id": 101, "name": "Belorgard", "famine": true, "unrest": 0.35, "ruined": 1}},
		"notables_by_id": {
			201: {"id": 201, "name": "Reeve Aldwin", "role": "official", "residence": 101},
			202: {"id": 202, "name": "Maren Miller", "role": "merchant", "residence": 101},
			203: {"id": 203, "name": "Osric Cooper", "role": "farmer", "residence": 101},
		},
		"notables_by_settlement": {101: [
			{"id": 201, "name": "Reeve Aldwin", "role": "official", "residence": 101},
			{"id": 202, "name": "Maren Miller", "role": "merchant", "residence": 101},
			{"id": 203, "name": "Osric Cooper", "role": "farmer", "residence": 101},
		]},
		"caravans_by_id": {301: {"id": 301, "origin": 102, "destination": 101, "status": "trade", "progress": 420}},
	}
	var kinds := [
		["shortage", "boil", [201], [101]], ["threat", "simmer", [201], [101, 203]],
		["caravan_missing", "crisis", [202], [301]], ["feud", "simmer", [202, 203], [202, 203]],
		["debt", "boil", [202, 203], [203, 202]], ["missing_person", "boil", [201], [203]],
	]
	var out: Array = []
	for seed_i in range(1, 41):
		var dir := _QuestDirector.new(qdata, seed_i)
		for ki in kinds.size():
			var k: Array = kinds[ki]
			var sit := {"id": 9000 + seed_i * 10 + ki, "kind_token": k[0], "state_token": "open", "place": 101,
				"created": 1000000, "clock_start": 1000000, "due": 1008640, "days_remaining": 3,
				"ticks_remaining": 4320, "ladder_token": "standard", "clock_stage_token": k[1], "strikes": 1,
				"urgency": 0.6, "subkind": 0, "wanting": k[2], "subjects": k[3]}
			out.append(dir.materialize_situation(sit, ctx, 1005760))
	# Quests the world settled alone (state moot, no why chain): the organic cause lines, every kind.
	for seed_i in range(1, 6):
		var dir := _QuestDirector.new(qdata, seed_i)
		for ki in kinds.size() + 1:
			var kind := "heresy" if ki == kinds.size() else String((kinds[ki] as Array)[0])
			var subj: Array = [101] if ki == kinds.size() else (kinds[ki] as Array)[3]
			out.append(dir.materialize_situation({"id": 9500 + seed_i * 10 + ki, "kind_token": kind,
				"state_token": "moot", "place": 101, "created": 1000000, "clock_start": 1000000, "due": 1008640,
				"days_remaining": 0, "ticks_remaining": 0, "ladder_token": "standard", "clock_stage_token": "strike",
				"urgency": 0.6, "subkind": 0, "wanting": [201], "subjects": subj}, ctx, 1010000))
	return out


func _section_m5() -> Array:
	var catalog := _Catalog.new()
	var ctx := {
		"settlement_names": {1001: "Draidor", 1002: "Belorgard", 1003: "Wilarwyn", 1004: "Uliias", 1005: "Beloias"},
		"notables_by_id": {}, "notables_by_settlement": {},
	}
	var kinds: Array[String] = []
	kinds.append_array(_Catalog.CORE_12_SITUATION_KINDS)
	kinds.append_array(_Catalog.EXTENDED_SITUATION_KINDS)
	var out: Array = []
	for seed_i in range(1, 11):
		var eng := _BeatEngine.new(catalog, seed_i)
		eng.configure_knobs({"twist_rate": 0.6, "dark_events": 1.0, "gore_tier": "low"})
		for ki in kinds.size():
			out.append(eng.materialize_quest({"id": 100000 + seed_i * 100 + ki, "kind_token": kinds[ki],
				"place": 1001 + (ki % 5), "state_token": "open", "created": 1440 * 30, "stakes": 0.65}, ctx, 1440 * 32))
		# Run every clock out: quests the world settles alone (moot solvers, callback lines) or that fail.
		for q: Dictionary in eng.get_all_quests():
			eng.tick_quest(String(q["quest_id"]), 1440 * 400)
		out.append_array(eng.get_all_quests())
	var n := 0
	for tid: String in catalog.all_template_ids():
		var tpl: Dictionary = catalog.get_template(tid)
		var applies: Array = tpl.get("applies_to", ["shortage"])
		for seed_i in range(1, 4):
			var eng := _BeatEngine.new(catalog, seed_i)
			eng.configure_knobs({"twist_rate": 0.0, "dark_events": 1.5, "gore_tier": "full"})
			out.append(eng.materialize_quest({"id": 200000 + n * 10 + seed_i, "kind_token": String(applies[0]),
				"place": 1002, "state_token": "open", "created": 1440 * 40}, ctx, 1440 * 41, {"forced_template_id": tid}))
		n += 1
	return out


func _section_em() -> Array:
	var out: Array = []
	if not ClassDB.class_exists("Chronicle"):
		out.append("no Chronicle extension")
		return out
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	ch.create(_DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path())
	ch.run_years(8)
	for seed_i in range(1, 41):
		var eng := _Engine.new(seed_i, int(ch.get_tick()))
		eng.synthesize_from_chronicle(ch, {"ensure_all_archetypes": true})
		for c: Dictionary in eng.list_contracts():
			var ic: Variant = eng.get_case(int(c["contract_id"]))
			var row := {"contract": c}
			if ic != null:
				row["suspects"] = ic.suspects
				row["clues"] = ic.clues
				row["culprit"] = ic.true_culprit_id
			out.append(row)
	return out


func _section_tg() -> Array:
	var out: Array = []
	for tag: String in _ChronicleFormat.CLI_TAGS:
		out.append(_ChronicleFormat.parse_event_line("Y3 M4 D11 %s Belorgard keeps faith with the old ways" % tag))
	return out
