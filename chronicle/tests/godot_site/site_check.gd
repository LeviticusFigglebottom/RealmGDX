extends SceneTree
## M3 SiteDescriptor through the MinGW GDExtension DLL (tests/run_tests.ps1, compared by tests/compare_sites.sh
## with chronicle_cli --site s4 --json). Old Empire seed 1, settlement #4 (a hamlet):
##   CTL  no nudge, year 40
##   IGN  debug_ignite(s4, 200, 6) after run_years(20) (= chronicle_cli --ignite s4@10368001:200:6), year 40
##   DICT get_site_descriptor() equals the JSON field for field (written out canonically; "year" keys aside)
##   godot --headless --path chronicle/tests/godot_site -s res://site_check.gd -- --out=<file>
func _init() -> void:
	var data := ProjectSettings.globalize_path("res://").path_join("../../../data/config").simplify_path()
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
	if not ClassDB.class_exists("Chronicle"):
		_finish(out_path, "ERROR: class Chronicle not registered (run godot --headless --import first)", 2)
		return
	var lines: Array[String] = []
	var ok := true
	var s4: int = (3 << 56) | 4
	for mode in ["CTL", "IGN"]:
		var ch: Object = ClassDB.instantiate("Chronicle")
		ch.set_threads(6)
		if not ch.create(data.path_join("presets/old_empire.json"), 1, data.path_join("schema.json")):
			_finish(out_path, "ERROR create: " + ch.get_error(), 2)
			return
		ch.run_years(20)
		if mode == "IGN":
			ok = ok and ch.debug_ignite(s4, 200, 6)
		ch.run_years(20)
		var js: String = ch.get_site_descriptor_json(s4)
		lines.append(mode + " " + js)
		var d: Dictionary = ch.get_site_descriptor(s4)
		# Full contents (verifier 2026-12-11 finding 8): the Dictionary, written out canonically, must equal the JSON
		# text minus its "year" keys (derived from tick; the Dictionary has them only at the top level).
		var year_re := RegEx.create_from_string(',"year":-?[0-9]+')
		var same: bool = d.size() > 0 and int(d["settlement"]) == s4 and _canon(d) == year_re.sub(js, "", true)
		lines.append("DICT %s %s buildings %d" % [mode, "MATCH" if same else "MISMATCH", d.get("buildings", []).size()])
		ok = ok and same
	# debug_ignite with an id that is no settlement of this world is refused (finding 5), and the world runs on.
	var chb: Object = ClassDB.instantiate("Chronicle")
	if chb.create(data.path_join("presets/old_empire.json"), 1, data.path_join("schema.json")):
		var refused := 0
		for bad in [(3 << 56) | 9999, (3 << 56) | 41, 3 << 56, (1 << 56) | 1]:
			refused += 0 if chb.debug_ignite(bad, 200, 6) else 1
		var accepted: bool = chb.debug_ignite(s4, 200, 6)
		chb.run_years(1)
		lines.append("BADIGN refused %d of 4, valid accepted %s, ran to year %d" % [refused, accepted, chb.get_year()])
		ok = ok and refused == 4 and accepted
	else:
		lines.append("BADIGN create failed")
		ok = false
	_finish(out_path, "\n".join(lines), 0 if ok else 1)

# The Dictionary as the canonical one-line JSON of sites.cpp (insertion order = the JSON key order; integers as
# integers; prosperity, a 16.16 value as a double, with the same 4-decimal integer rounding); "year" keys skipped.
func _canon(v) -> String:
	match typeof(v):
		TYPE_DICTIONARY:
			var parts := PackedStringArray()
			for k in v:
				if String(k) == "year":
					continue
				parts.append('"%s":%s' % [String(k), _canon(v[k])])
			return "{" + ",".join(parts) + "}"
		TYPE_ARRAY, TYPE_PACKED_INT32_ARRAY:
			var parts := PackedStringArray()
			for x in v:
				parts.append(_canon(x))
			return "[" + ",".join(parts) + "]"
		TYPE_VECTOR2I:
			return "[%d,%d]" % [v.x, v.y]
		TYPE_INT:
			return str(v)
		TYPE_FLOAT:
			var raw: int = roundi(v * 65536.0)
			var q: int = (absi(raw) * 10000 + 32768) >> 16
			return "%s%d.%04d" % ["-" if raw < 0 else "", q / 10000, q % 10000]
		TYPE_STRING, TYPE_STRING_NAME:
			return '"%s"' % String(v).replace("\\", "\\\\").replace('"', '\\"')
	return "<?%d>" % typeof(v)

func _finish(out_path: String, text: String, code: int) -> void:
	print(text.substr(0, 400))
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		if fa:
			fa.store_string(text + "\n")
			fa.close()
	quit(code)
