class_name QuestData
extends RefCounted
## M4 Quest Data Loader, Schema Validator & Token-Safe Surface Renderer.
## Loads data/quests/{quest_kinds_m4,situation_kinds,story_templates,dark_templates,clocks,approaches,consequences}.json
## and data/themes/fantasy/quests/{text_kinds,nouns,text_templates,text_consequences}.json via canonical DataRoot.
## Deterministic: zero RNG. Strictly read-only over repo data/.

const _DataRoot = preload("res://core/data_root.gd")
const _ThemeData = preload("res://themes/theme_data.gd")

const M4_QUEST_KINDS: Array[String] = [
	"relieve_shortage",
	"clear_threat",
	"recover_caravan",
	"end_feud",
	"settle_debt",
	"find_missing",
]

const SITUATION_TO_QUEST_KIND := {
	"shortage": "relieve_shortage",
	"threat": "clear_threat",
	"caravan_missing": "recover_caravan",
	"feud": "end_feud",
	"debt": "settle_debt",
	"missing_person": "find_missing",
}

const BASIC8_GOODS: Array[String] = [
	"grain", "meat_fish", "timber", "stone", "iron", "tools_weapons", "cloth", "luxury"
]

const GOOD_TO_TAG := {
	"grain": "food",
	"meat_fish": "food",
	"timber": "fuel",
	"stone": "build",
	"iron": "metal",
	"tools_weapons": "tool",
	"cloth": "cloth",
	"luxury": "luxury",
}

var loaded := false
var load_errors: Array[String] = []

var quest_kinds_raw: Dictionary = {}
var quest_kinds: Dictionary = {}        # quest_kind_id -> Dictionary
var situation_kinds: Dictionary = {}    # situation_kind_id -> Dictionary
var story_templates: Dictionary = {}    # template_id -> Dictionary
var dark_templates: Dictionary = {}     # template_id -> Dictionary
var all_templates: Dictionary = {}      # template_id -> Dictionary (story + dark)
var clock_ladders: Dictionary = {}      # ladder_id -> Dictionary
var clocks_raw: Dictionary = {}
var approaches: Dictionary = {}         # approach_id -> Dictionary
var consequences: Dictionary = {}       # consequence_id -> Dictionary
var text_kinds: Dictionary = {}         # themes/fantasy/quests/text_kinds.json
var nouns: Dictionary = {}              # themes/fantasy/quests/nouns.json
var text_templates: Dictionary = {}     # themes/fantasy/quests/text_templates.json -> templates
var text_consequences: Dictionary = {}  # themes/fantasy/quests/text_consequences.json -> lines


## `theme_name` "" reads the active theme (ThemeData; falls back to the default theme's quests folder).
func load_all(base_data_dir := "", theme_name := "") -> bool:
	var zzt := Time.get_ticks_usec()
	load_errors.clear()
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:66")
	loaded = false
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:67")
	var root_dir := base_data_dir if base_data_dir != "" else _DataRoot.dir()
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:68")
	var qdir := root_dir.path_join("quests")

	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:70")
	quest_kinds_raw = _load_json(qdir.path_join("quest_kinds_m4.json"))
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:71")
	var sit_raw := _load_json(qdir.path_join("situation_kinds.json"))
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:72")
	var st_raw := _load_json(qdir.path_join("story_templates.json"))
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:73")
	var dt_raw := _load_json(qdir.path_join("dark_templates.json"))
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:74")
	clocks_raw = _load_json(qdir.path_join("clocks.json"))
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:75")
	var app_raw := _load_json(qdir.path_join("approaches.json"))
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:76")
	var cons_raw := _load_json(qdir.path_join("consequences.json"))

	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:78")
	text_kinds = _theme_quest_doc(root_dir, theme_name, "text_kinds.json")
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:79")
	nouns = _theme_quest_doc(root_dir, theme_name, "nouns.json")
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:80")
	var tt_raw := _theme_quest_doc(root_dir, theme_name, "text_templates.json")
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:81")
	var tc_raw := _theme_quest_doc(root_dir, theme_name, "text_consequences.json")

	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:83")
	quest_kinds.clear()
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:84")
	for k in quest_kinds_raw.get("kinds", []):
		if k is Dictionary and k.has("id"):
			quest_kinds[String(k["id"])] = k

	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:88")
	situation_kinds.clear()
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:89")
	for s in sit_raw.get("kinds", []):
		if s is Dictionary and s.has("id"):
			situation_kinds[String(s["id"])] = s

	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:93")
	story_templates.clear()
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:94")
	all_templates.clear()
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:95")
	for t in st_raw.get("templates", []):
		if t is Dictionary and t.has("id"):
			var tid := String(t["id"])
			var entry: Dictionary = t.duplicate(true)
			entry["_is_dark"] = false
			story_templates[tid] = entry
			all_templates[tid] = entry

	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:103")
	dark_templates.clear()
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:104")
	for t in dt_raw.get("templates", []):
		if t is Dictionary and t.has("id"):
			var tid := String(t["id"])
			var entry: Dictionary = t.duplicate(true)
			entry["_is_dark"] = true
			dark_templates[tid] = entry
			all_templates[tid] = entry

	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:112")
	clock_ladders.clear()
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:113")
	for l in clocks_raw.get("ladders", []):
		if l is Dictionary and l.has("id"):
			clock_ladders[String(l["id"])] = l

	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:117")
	approaches.clear()
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:118")
	for a in app_raw.get("approaches", []):
		if a is Dictionary and a.has("id"):
			approaches[String(a["id"])] = a

	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:122")
	consequences = cons_raw.get("rows", {}) if cons_raw.get("rows") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:123")
	text_templates = tt_raw.get("templates", {}) if tt_raw.get("templates") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:124")
	text_consequences = tc_raw.get("lines", {}) if tc_raw.get("lines") is Dictionary else {}

	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:126")
	loaded = load_errors.is_empty()
	zzt = LoadTrace.zz(zzt, "quest_data.gd load_all:127")
	return loaded


func _load_json(path: String) -> Dictionary:
	# Layered read (docs/prod/packs/DESIGN.md): a file under the data root that a theme override or a data pack
	# touches comes from DataPacks; everything else is read below exactly as before.
	var zzt := Time.get_ticks_usec()
	var rel := DataPacks.rel_of(path)
	zzt = LoadTrace.zz(zzt, "quest_data.gd _load_json:134")
	if rel != "" and DataPacks.has_overlay(rel):
		var merged: Variant = DataPacks.load_json(rel)
		if not (merged is Dictionary):
			load_errors.append("Missing JSON file: %s" % path)
			return {}
		return merged
	zzt = LoadTrace.zz(zzt, "quest_data.gd _load_json:140")
	if not FileAccess.file_exists(path):
		load_errors.append("Missing JSON file: %s" % path)
		return {}
	zzt = LoadTrace.zz(zzt, "quest_data.gd _load_json:143")
	var parsed: Variant = _DataRoot.load_json(path)
	zzt = LoadTrace.zz(zzt, "quest_data.gd _load_json:144")
	if not (parsed is Dictionary):
		load_errors.append("Invalid JSON object in %s" % path)
		return {}
	zzt = LoadTrace.zz(zzt, "quest_data.gd _load_json:147")
	return parsed


func quest_kind_for_situation(situation_kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(SITUATION_TO_QUEST_KIND.get(situation_kind, ""))


func get_quest_kind(quest_kind_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return quest_kinds.get(quest_kind_id, {})


func get_situation_kind(sit_kind_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return situation_kinds.get(sit_kind_id, {})


func get_template(template_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return all_templates.get(template_id, {})


func get_template_text(template_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d: Variant = text_templates.get(template_id, {})
	zzt = LoadTrace.zz(zzt, "quest_data.gd get_template_text:168")
	return d if d is Dictionary else {}


func get_clock_ladder(ladder_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return clock_ladders.get(ladder_id, {})


func get_quest_text(quest_kind_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var qk_map: Variant = text_kinds.get("quest_kinds", {})
	zzt = LoadTrace.zz(zzt, "quest_data.gd get_quest_text:177")
	if qk_map is Dictionary and qk_map.has(quest_kind_id):
		var v: Variant = qk_map[quest_kind_id]
		return v if v is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "quest_data.gd get_quest_text:180")
	return {}


func get_situation_text(sit_kind_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sk_map: Variant = text_kinds.get("kinds", {})
	zzt = LoadTrace.zz(zzt, "quest_data.gd get_situation_text:185")
	if sk_map is Dictionary and sk_map.has(sit_kind_id):
		var v: Variant = sk_map[sit_kind_id]
		return v if v is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "quest_data.gd get_situation_text:188")
	return {}


func validate_all() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var errors: Array[String] = []
	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_all:193")
	for e: String in load_errors:
		errors.append(e)

	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_all:196")
	var stats := {
		"quest_kind_count": quest_kinds.size(),
		"story_template_count": story_templates.size(),
		"dark_template_count": dark_templates.size(),
		"clock_ladder_count": clock_ladders.size(),
		"kinds": {},
	}

	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_all:204")
	var tq_all: Dictionary = text_kinds.get("quest_kinds", {})
	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_all:205")
	var ts_all: Dictionary = text_kinds.get("kinds", {})

	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_all:207")
	for kid: String in M4_QUEST_KINDS:
		if not quest_kinds.has(kid):
			errors.append("Missing required M4 quest kind: %s" % kid)
			continue
		var qk: Dictionary = quest_kinds[kid]
		var sk_id := String(qk.get("situation_kind", ""))
		if not situation_kinds.has(sk_id):
			errors.append("Quest kind %s references unknown situation_kind '%s'" % [kid, sk_id])
			continue
		var sk: Dictionary = situation_kinds[sk_id]

		# Validate templates & beats
		var tpls: Array = qk.get("templates", [])
		if tpls.is_empty():
			errors.append("Quest kind %s has no templates" % kid)
		var valid_tpls := 0
		for tid_v in tpls:
			var tid := String(tid_v)
			if not all_templates.has(tid):
				errors.append("Quest kind %s references missing template '%s'" % [kid, tid])
				continue
			var tpl: Dictionary = all_templates[tid]
			var beats: Array = tpl.get("beats", [])
			if beats.is_empty():
				errors.append("Template '%s' has no beats" % tid)
				continue
			var beats_ok := true
			for b in beats:
				if not (b is Dictionary) or String(b.get("id", "")) == "" or String(b.get("trigger", "")) == "":
					beats_ok = false
					errors.append("Template '%s' has beat missing id/trigger" % tid)
			if beats_ok:
				valid_tpls += 1

		# Validate complications
		var comps: Array = sk.get("complications", [])
		if comps.is_empty():
			errors.append("Situation kind %s has no complications" % sk_id)
		for comp in comps:
			if not (comp is Dictionary) or not situation_kinds.has(String(comp.get("kind", ""))):
				errors.append("Situation kind %s has invalid complication %s" % [sk_id, str(comp)])

		# Validate clock ladder
		var clk: Dictionary = qk.get("clock", {})
		var ladder_id := String(clk.get("ladder", ""))
		if not clock_ladders.has(ladder_id):
			errors.append("Quest kind %s references unknown clock ladder '%s'" % [kid, ladder_id])

		# Validate outcomes & consequences
		var outs: Array = qk.get("outcomes", [])
		var has_moot := false
		var has_failed := false
		for o in outs:
			if not (o is Dictionary):
				continue
			var oid := String(o.get("id", ""))
			if oid == "moot":
				has_moot = true
			if oid == "failed":
				has_failed = true
			var cid := String(o.get("consequence", ""))
			if not consequences.has(cid):
				errors.append("Quest kind %s outcome '%s' references missing consequence '%s'" % [kid, oid, cid])
		if not has_moot:
			errors.append("Quest kind %s missing required 'moot' outcome" % kid)
		if not has_failed:
			errors.append("Quest kind %s missing required 'failed' outcome" % kid)

		# Validate surface forms (giver + ambient)
		var tq: Dictionary = tq_all.get(kid, {})
		var ts: Dictionary = ts_all.get(sk_id, {})
		var giver_count := _count_lines(tq.get("offer", {})) \
			+ _count_lines(tq.get("thanks", [])) \
			+ _count_lines(tq.get("moot", [])) \
			+ _count_lines(tq.get("moot_clock_lines", {}))
		var ambient_count := _count_lines(ts)
		if tq.is_empty():
			errors.append("Quest kind %s missing theme text in text_kinds.json" % kid)
		if giver_count < 8:
			errors.append("Quest kind %s has only %d giver surface lines (need >= 8)" % [kid, giver_count])
		if ambient_count < 8:
			errors.append("Situation kind %s has only %d ambient surface lines (need >= 8)" % [sk_id, ambient_count])

		stats["kinds"][kid] = {
			"situation_kind": sk_id,
			"clock_ladder": ladder_id,
			"templates": valid_tpls,
			"complications": comps.size(),
			"outcomes": outs.size(),
			"giver_lines": giver_count,
			"ambient_lines": ambient_count,
			"surface_forms": giver_count + ambient_count,
		}

	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_all:301")
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"stats": stats,
	}


static func _count_lines(obj: Variant) -> int:
	var zzt := Time.get_ticks_usec()
	if obj is String:
		return 1 if not String(obj).strip_edges().is_empty() else 0
	zzt = LoadTrace.zz(zzt, "quest_data.gd _count_lines:311")
	if obj is Array:
		var total := 0
		for item in obj:
			total += _count_lines(item)
		return total
	zzt = LoadTrace.zz(zzt, "quest_data.gd _count_lines:316")
	if obj is Dictionary:
		var total := 0
		for k in obj.keys():
			total += _count_lines(obj[k])
		return total
	zzt = LoadTrace.zz(zzt, "quest_data.gd _count_lines:321")
	return 0


## Substitutes both `#token#` (theme grammar) and `{token}` (format templates) using `bindings`.
## Returns `{ok, text, unresolved}`. Fails if any `#token#`, `{token}`, or `$slot` remains unresolved
## or if the resulting text is empty.
static func render_text(template: String, bindings: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := template
	zzt = LoadTrace.zz(zzt, "quest_data.gd render_text:329")
	for _pass in 3:
		var changed := false
		for k in bindings.keys():
			var key_s := String(k)
			var val_s := String(bindings[k])
			var hash_tok := "#" + key_s + "#"
			if out.find(hash_tok) != -1:
				out = out.replace(hash_tok, val_s)
				changed = true
			var brace_tok := "{" + key_s + "}"
			if out.find(brace_tok) != -1:
				out = out.replace(brace_tok, val_s)
				changed = true
		if not changed:
			break

	zzt = LoadTrace.zz(zzt, "quest_data.gd render_text:345")
	var unresolved := find_unresolved_tokens(out)
	zzt = LoadTrace.zz(zzt, "quest_data.gd render_text:346")
	var clean := out.strip_edges()
	zzt = LoadTrace.zz(zzt, "quest_data.gd render_text:347")
	return {
		"ok": unresolved.is_empty() and not clean.is_empty(),
		"text": clean,
		"unresolved": unresolved,
	}


static func find_unresolved_tokens(text: String) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var found: Array[String] = []
	zzt = LoadTrace.zz(zzt, "quest_data.gd find_unresolved_tokens:356")
	var re_hash := RegEx.new()
	zzt = LoadTrace.zz(zzt, "quest_data.gd find_unresolved_tokens:357")
	re_hash.compile("#([A-Za-z0-9_\\.]+)#")
	zzt = LoadTrace.zz(zzt, "quest_data.gd find_unresolved_tokens:358")
	for m: RegExMatch in re_hash.search_all(text):
		var tok := m.get_string(0)
		if not (tok in found):
			found.append(tok)

	zzt = LoadTrace.zz(zzt, "quest_data.gd find_unresolved_tokens:363")
	var re_brace := RegEx.new()
	zzt = LoadTrace.zz(zzt, "quest_data.gd find_unresolved_tokens:364")
	re_brace.compile("\\{([A-Za-z0-9_\\.]+)\\}")
	zzt = LoadTrace.zz(zzt, "quest_data.gd find_unresolved_tokens:365")
	for m: RegExMatch in re_brace.search_all(text):
		var tok := m.get_string(0)
		if not (tok in found):
			found.append(tok)

	zzt = LoadTrace.zz(zzt, "quest_data.gd find_unresolved_tokens:370")
	var re_dollar := RegEx.new()
	zzt = LoadTrace.zz(zzt, "quest_data.gd find_unresolved_tokens:371")
	re_dollar.compile("\\$([A-Za-z][A-Za-z0-9_]*)")
	zzt = LoadTrace.zz(zzt, "quest_data.gd find_unresolved_tokens:372")
	for m: RegExMatch in re_dollar.search_all(text):
		var tok := m.get_string(0)
		if not (tok in found):
			found.append(tok)

	zzt = LoadTrace.zz(zzt, "quest_data.gd find_unresolved_tokens:377")
	return found


static func find_dev_doc_leaks(text: String) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var found: Array[String] = []
	zzt = LoadTrace.zz(zzt, "quest_data.gd find_dev_doc_leaks:382")
	var patterns := [
		[r'\(template\s+[A-Za-z0-9_]+\)', "raw_template_id"],
		[r'\bMatterSim\b', "MatterSim"],
		[r'\b(POL|PPL|ECO|MON|DEM|QST|INJ|MAG|CNT)_[A-Za-z0-9_]+\b', "internal_stream_id"],
		[r'\bP1 granary\b', "P1_granary_note"],
		[r'\b(moot_rival|missing_person|returned_unwilling|let_go|covered_for|plot_forming|caravan_missing)\b', "raw_schema_token"],
		[r'\bSite\b', "capitalized_Site"],
		[r'\bSituations?\b', "capitalized_Situation"],
		[r'\bSide [AB]\b', "dev_Side_AB"],
		[r'^Standard threat\.?$', "placeholder_doc"],
		[r'^The variant\.?$', "placeholder_doc"],
		[r'\bthe Day \d+', "grammar_the_Day"],
	]
	zzt = LoadTrace.zz(zzt, "quest_data.gd find_dev_doc_leaks:395")
	for p: Array in patterns:
		var re := RegEx.new()
		re.compile(String(p[0]))
		var m := re.search(text)
		if m != null:
			var tag := "%s(%s)" % [String(p[1]), m.get_string(0)]
			if not (tag in found):
				found.append(tag)
	zzt = LoadTrace.zz(zzt, "quest_data.gd find_dev_doc_leaks:403")
	return found


static func validate_quest_surface(quest: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var leaks: Array[String] = []
	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_quest_surface:408")
	var missing: Array[String] = []
	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_quest_surface:409")
	var surfaces: Dictionary = quest.get("surfaces", {}) if quest.get("surfaces") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_quest_surface:410")
	var required_fields: Array[String] = [
		"title", "objective", "giver_stance", "giver_offer",
		"giver_thanks", "giver_moot", "ambient_rumour", "ambient_bark",
		"journal_full", "journal_light", "journal_none",
	]
	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_quest_surface:415")
	for f: String in required_fields:
		var val := String(surfaces.get(f, "")).strip_edges()
		if val.is_empty():
			missing.append(f)
		else:
			for tok: String in find_unresolved_tokens(val):
				leaks.append("%s:%s" % [f, tok])
			for dl: String in find_dev_doc_leaks(val):
				leaks.append("%s:%s" % [f, dl])

	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_quest_surface:425")
	var notice_val := String(surfaces.get("notice", "")).strip_edges()
	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_quest_surface:426")
	if not notice_val.is_empty():
		for tok: String in find_unresolved_tokens(notice_val):
			leaks.append("notice:%s" % tok)
		for dl: String in find_dev_doc_leaks(notice_val):
			leaks.append("notice:%s" % dl)

	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_quest_surface:432")
	var approaches_list: Array = surfaces.get("approaches", []) if surfaces.get("approaches") is Array else []
	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_quest_surface:433")
	if approaches_list.is_empty():
		missing.append("approaches")
	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_quest_surface:435")
	for a in approaches_list:
		if a is Dictionary:
			var pitch := String(a.get("pitch", ""))
			for tok: String in find_unresolved_tokens(pitch):
				leaks.append("approach:%s" % tok)
			for dl: String in find_dev_doc_leaks(pitch):
				leaks.append("approach:%s" % dl)

	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_quest_surface:443")
	for bl in surfaces.get("beat_lines", []):
		if bl is Dictionary:
			var txt := String(bl.get("text", ""))
			for tok: String in find_unresolved_tokens(txt):
				leaks.append("beat:%s" % tok)
			for dl: String in find_dev_doc_leaks(txt):
				leaks.append("beat:%s" % dl)

	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_quest_surface:451")
	for comp in quest.get("complications", []):
		if comp is Dictionary:
			for cf: String in ["title", "summary"]:
				var ctxt := String(comp.get(cf, ""))
				for tok: String in find_unresolved_tokens(ctxt):
					leaks.append("complication.%s:%s" % [cf, tok])
				for dl: String in find_dev_doc_leaks(ctxt):
					leaks.append("complication.%s:%s" % [cf, dl])

	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_quest_surface:460")
	var active_comp: Variant = quest.get("active_complication", {})
	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_quest_surface:461")
	if active_comp is Dictionary and not (active_comp as Dictionary).is_empty():
		for cf: String in ["title", "summary"]:
			var ctxt := String((active_comp as Dictionary).get(cf, ""))
			for tok: String in find_unresolved_tokens(ctxt):
				leaks.append("active_complication.%s:%s" % [cf, tok])
			for dl: String in find_dev_doc_leaks(ctxt):
				leaks.append("active_complication.%s:%s" % [cf, dl])

	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_quest_surface:469")
	var mc := String(quest.get("moot_cause", "")).strip_edges()
	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_quest_surface:470")
	if not mc.is_empty():
		for tok: String in find_unresolved_tokens(mc):
			leaks.append("moot_cause:%s" % tok)
		for dl: String in find_dev_doc_leaks(mc):
			leaks.append("moot_cause:%s" % dl)

	zzt = LoadTrace.zz(zzt, "quest_data.gd validate_quest_surface:476")
	return {
		"ok": leaks.is_empty() and missing.is_empty(),
		"leaks": leaks,
		"missing": missing,
	}


## One theme quest document, resolved per file (ThemeData): the active theme's copy when it ships one (merged onto
## the default theme's when it is an `over_default` layer), else the default theme's. `theme_name` reads that theme.
func _theme_quest_doc(root_dir: String, theme_name: String, file: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sub := "quests/" + file
	zzt = LoadTrace.zz(zzt, "quest_data.gd _theme_quest_doc:487")
	if theme_name != "":
		return _load_json(root_dir.path_join(_ThemeData.rel(sub, theme_name)))
	zzt = LoadTrace.zz(zzt, "quest_data.gd _theme_quest_doc:489")
	var doc: Variant = _ThemeData.over_default(_load_json(root_dir.path_join(_ThemeData.resolve_rel(sub, root_dir))), sub, root_dir)
	zzt = LoadTrace.zz(zzt, "quest_data.gd _theme_quest_doc:490")
	return doc if doc is Dictionary else {}
