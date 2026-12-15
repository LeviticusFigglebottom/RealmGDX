extends SceneTree
## Schedule table parity: ResidentScheduleTable must give, for every Belorgard resident at every half hour of an
## ordinary and a market day, exactly the zone and activity in docs/ai-schedules/golden.json (written by
## tools/ai_schedules/schedules.py from the same data and NpcBrain). The four hours the brief names (06:00, 12:00,
## 18:00, 00:00) are also checked against the spec's own sample table and printed.
##   godot --headless --path game --script res://ai/tests/test_resident_schedules.gd

const _Log := preload("res://ai/tests/ai_test_log.gd")

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	print("=== AI: resident schedule table vs golden.json ===")
	var logger := _Log.new()
	OS.add_logger(logger)
	var golden_path := ProjectSettings.globalize_path("res://").path_join("../docs/ai-schedules/golden.json").simplify_path()
	var f := FileAccess.open(golden_path, FileAccess.READ)
	_ok(f != null, "golden.json opens", golden_path)
	if f == null:
		quit(1)
		return
	var golden: Dictionary = JSON.parse_string(f.get_as_text()) as Dictionary
	f.close()
	var table := ResidentScheduleTable.new(1, false)
	var g_res: Dictionary = golden["residents"] as Dictionary

	_ok(table.row_keys().size() == g_res.size() and g_res.size() == 18, "18 resident rows on both sides",
		"table=%d golden=%d" % [table.row_keys().size(), g_res.size()])

	var checked := 0
	var mismatches: Array[String] = []
	for key: String in g_res.keys():
		for day: String in ["ordinary", "market"]:
			for cell_v: Variant in ((g_res[key] as Dictionary)[day] as Array):
				var cell := cell_v as Array
				var got := table.at(key, AiData.parse_hm(String(cell[0])), day == "market", 0)
				checked += 1
				if String(got.get("zone", "")) != String(cell[1]) or String(got.get("activity", "")) != String(cell[2]):
					if mismatches.size() < 8:
						mismatches.append("%s %s %s: got %s/%s want %s/%s" % [key, day, cell[0], got.get("zone"), got.get("activity"), cell[1], cell[2]])
	_ok(mismatches.is_empty() and checked == 18 * 2 * 48, "every half hour of both days matches golden.json",
		"checked=%d mismatches=%s" % [checked, "; ".join(mismatches)])

	# The four hours of the brief, against golden and against the spec's own sample table in the data.
	for hhmm: String in ["06:00", "12:00", "18:00", "00:00"]:
		var bad: Array[String] = []
		var zones: Dictionary = {}
		for r_v: Variant in (table.cast["residents"] as Array):
			var r := r_v as Dictionary
			var key := String(r["key"])
			var got := table.at(key, AiData.parse_hm(hhmm), false, 0)
			zones[String(got["zone"])] = int(zones.get(String(got["zone"]), 0)) + int(r.get("count", 1))
			var want: Variant = (r.get("spec_samples", {}) as Dictionary).get(hhmm, null)
			if want is Dictionary:
				var wz: Variant = (want as Dictionary).get("zone", [])
				var allowed: Array = (wz as Array) if wz is Array else [wz]
				if not allowed.is_empty() and not (String(got["zone"]) in allowed):
					bad.append("%s: %s, spec %s" % [key, got["zone"], str(allowed)])
		_ok(bad.is_empty(), "%s matches the spec's sample table" % hhmm, "%s%s" % [str(zones), ("  BAD " + "; ".join(bad)) if not bad.is_empty() else ""])

	# The four hours must be four different scenes.
	var sigs: Dictionary = {}
	for hhmm: String in ["06:00", "12:00", "18:00", "00:00"]:
		var parts: PackedStringArray = []
		for key: String in table.row_keys():
			var got := table.at(key, AiData.parse_hm(hhmm))
			parts.append("%s/%s" % [got["zone"], got["activity"]])
		sigs["|".join(parts)] = true
	_ok(sigs.size() == 4, "the four hours are four different scenes")

	# People: real names, no placeholders, jitter inside 0..20 and deterministic.
	var t1 := ResidentScheduleTable.new(4242, true)
	var t2 := ResidentScheduleTable.new(4242, true)
	var names_ok := true
	var same := t1.people.size() == t2.people.size()
	var jit_ok := true
	var seen: Dictionary = {}
	for i in t1.people.size():
		var p: Dictionary = t1.people[i]
		var nm := String(p["speaker"])
		if nm.is_empty() or nm.contains("(") or nm.contains("generated") or nm.contains("_") or nm == String(p["role"]) or seen.has(nm):
			names_ok = false
		seen[nm] = true
		if int(p["shift_min"]) < 0 or int(p["shift_min"]) > 20:
			jit_ok = false
		if same and (String(t2.people[i]["speaker"]) != nm or int(t2.people[i]["shift_min"]) != int(p["shift_min"])):
			same = false
	_ok(t1.people.size() == 19, "19 people (18 rows, two children)", "people=%d" % t1.people.size())
	_ok(names_ok, "every person has a real, unique speaker name", str(seen.keys()))
	_ok(jit_ok and same, "jitter is 0 to 20 minutes and repeats for the same world seed")

	# Jitter shifts the day later: a person does at 06:00 + shift what the table says for 06:00.
	var p0: Dictionary = t1.people[0]
	var a := t1.at_person(p0, 360 + int(p0["shift_min"]))
	var b := t1.at(String(p0["row_key"]), 360)
	_ok(String(a["zone"]) == String(b["zone"]) and String(a["activity"]) == String(b["activity"]), "jitter moves a person's day later, not their place")

	_ok(logger.error_count() == 0, "no engine or script error", logger.first_errors())
	OS.remove_logger(logger)
	print("AI_RESIDENT_SCHEDULES_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
