class_name SiteSource
extends RefCounted
## Where a hamlet's SiteDescriptor comes from (SIM_CONTRACT §6.9, §17.2 `site_descriptor`; chronicle/README "Sites").
##   from_chronicle(): runs Chronicle through its GDExtension DLL (class `Chronicle`) for a preset, seed and
##       settlement, optionally journaling a debug fire (`debug_ignite`) after `ignite_year` years, exactly as
##       chronicle/tests/godot_site/site_check.gd does (= chronicle_cli --ignite s4@10368001:200:6).
##   from_json(): reads either pretty-printed multi-line JSON or CLI stdout (where the JSON line may follow
##       diagnostic lines) and normalises to the exact same Dictionary shape as the DLL path.
## Both return the same normalised Dictionary (ints, Strings, Arrays), so the stamper never sees a Godot type
## that only one path produces.

const SETTLEMENT_TYPE := 3     # EntityId type tag of a Settlement (SIM_CONTRACT §5): (3 << 56) | serial
const AUTO_HAMLET_MAX_VOX := 1100000000
const AUTO_HAMLET_PREF_VOX := 950000000


static func _estimate_volume_voxels(d: Dictionary) -> int:
	var fp: Variant = d.get("footprint", null)
	if not (typeof(fp) in [TYPE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY]) or fp.size() < 4:
		return 1 << 60
	var nx := ceili(float(int(fp[2]) - int(fp[0]) + 128) / 64.0) * 64
	var nz := ceili(float(int(fp[3]) - int(fp[1]) + 128) / 64.0) * 64
	if nx <= 0 or nz <= 0:
		return 1 << 60
	return nx * 224 * nz


static func _pick_auto_hamlet_serial(ch: Object, preferred_serial: int) -> int:
	var d0: Dictionary = ch.get_site_descriptor((SETTLEMENT_TYPE << 56) | preferred_serial)
	if not d0.is_empty():
		var v0 := _estimate_volume_voxels(d0)
		var b0 := (d0.get("buildings", []) as Array).size()
		if v0 <= AUTO_HAMLET_MAX_VOX and b0 >= 3 and int(d0.get("population", 0)) > 0:
			return preferred_serial
	var best_s := -1
	var best_vox := 1 << 60
	var best_is_hamlet := false
	for s in range(1, 65):
		var d: Dictionary = ch.get_site_descriptor((SETTLEMENT_TYPE << 56) | s)
		if d.is_empty():
			continue
		var vox := _estimate_volume_voxels(d)
		var bcnt := (d.get("buildings", []) as Array).size()
		var pop := int(d.get("population", 0))
		if vox > AUTO_HAMLET_MAX_VOX or bcnt < 6 or pop <= 0:
			continue
		var is_h := String(d.get("settlement_kind", "")) == "hamlet"
		var pref_ok := vox <= AUTO_HAMLET_PREF_VOX
		var best_pref_ok := best_vox <= AUTO_HAMLET_PREF_VOX
		if best_s < 0 or (is_h and not best_is_hamlet) or (is_h == best_is_hamlet and pref_ok and not best_pref_ok) or (is_h == best_is_hamlet and pref_ok == best_pref_ok and vox < best_vox):
			best_s = s
			best_vox = vox
			best_is_hamlet = is_h
	return best_s if best_s > 0 else preferred_serial


## Locate `data/config`: explicit `opts.config_dir`, `REALM_CONFIG_DIR` env var, or canonical `DataRoot`
## (`REALM_DATA_DIR` -> `<exe>/data` -> `../data` -> `../../data` -> `res://data`), with editor upward fallback.
static func data_dir(opts := {}) -> String:
	var explicit := String(opts.get("config_dir", ""))
	if explicit != "":
		return explicit.simplify_path()
	var env_dir := OS.get_environment("REALM_CONFIG_DIR").strip_edges()
	if env_dir != "":
		return env_dir.simplify_path()
	var resolved := DataRoot.path("config")
	if DataRoot.has_override() or OS.has_feature("template") or FileAccess.file_exists(resolved.path_join("schema.json")):
		return resolved
	var cur := ProjectSettings.globalize_path("res://").simplify_path()
	for _i in 6:
		var cand := cur.path_join("data/config").simplify_path()
		if FileAccess.file_exists(cand.path_join("schema.json")):
			return cand
		var parent := cur.get_base_dir()
		if parent == cur or parent == "":
			break
		cur = parent
	return resolved


## opts: {preset = "old_empire", seed = 1, settlement = 4, years = 40, ignite_year = 20 (-1 = no fire),
## intensity = 200, delay_h = 6, threads = 6, config_dir?}. Returns {} and pushes an error when Chronicle is missing.
static func from_chronicle(opts: Dictionary) -> Dictionary:
	if not ClassDB.class_exists("Chronicle"):
		push_error("SiteSource: class Chronicle is not registered (bin/chronicle.*.dll)")
		return {}
	var dir := data_dir(opts)
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(int(opts.get("threads", 6)))
	# c-config: the journey's rule sets (key -> JSON text, JourneyKnobs.chronicle_sets) grow this Chronicle too.
	var sets: Dictionary = opts.get("sets", {}) if opts.get("sets") is Dictionary else {}
	var preset_p := dir.path_join("presets/%s.json" % opts.get("preset", "old_empire"))
	var made := false
	var schema := String(opts.get("schema", dir.path_join("schema.json")))      # packs' peoples: CultureRegistry.told's folder
	if sets.is_empty():
		made = bool(ch.create(preset_p, int(opts.get("seed", 1)), schema))
	else:
		made = bool(ch.create_with(preset_p, int(opts.get("seed", 1)), schema, sets))
	if not made:
		push_error("SiteSource: Chronicle.create failed: " + str(ch.get_error()))
		return {}
	var serial := int(opts.get("settlement", 4))
	var sid: int = (SETTLEMENT_TYPE << 56) | serial
	var years := int(opts.get("years", 40))
	var iy := int(opts.get("ignite_year", -1))
	var auto_h := bool(opts.get("auto_hamlet", false))
	if iy >= 0 and iy < years:
		ch.run_years(iy)
		if auto_h:
			var picked := _pick_auto_hamlet_serial(ch, serial)
			if picked != serial:
				serial = picked
				sid = (SETTLEMENT_TYPE << 56) | serial
		if not ch.debug_ignite(sid, int(opts.get("intensity", 200)), int(opts.get("delay_h", 6))):
			push_error("SiteSource: debug_ignite refused")
		ch.run_years(years - iy)
	else:
		ch.run_years(years)
		if auto_h:
			var picked := _pick_auto_hamlet_serial(ch, serial)
			if picked != serial:
				serial = picked
				sid = (SETTLEMENT_TYPE << 56) | serial
	var d: Dictionary = ch.get_site_descriptor(sid)
	var out: Dictionary = normalise(d)
	var local_notables: Array = []
	for p: Dictionary in ch.get_notables(0):
		if int(p.get("residence", 0)) == sid:
			local_notables.append(normalise(p))
	local_notables.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))
	out["notables"] = local_notables
	out["settlement_serial"] = serial
	out["json"] = ch.get_site_descriptor_json(sid)
	out["source"] = "chronicle %s seed %d s%d y%d%s" % [opts.get("preset", "old_empire"), int(opts.get("seed", 1)),
			serial, years, (" ignite@y%d:%d:%d" % [iy, int(opts.get("intensity", 200)), int(opts.get("delay_h", 6))]) if iy >= 0 else ""]
	return out


## Preserve exact 64-bit integers (e.g. Chronicle EntityIds >= 2^56) across Godot's double-precision JSON parser.
## Quote-aware scan so integer literals inside string values (such as embedded `"json": "..."`) are never altered.
static func _parse_json_i64(s: String) -> Variant:
	var n := s.length()
	var parts := PackedStringArray()
	var seg_start := 0
	var i := 0
	var in_str := false
	while i < n:
		var ch := s.unicode_at(i)
		if in_str:
			if ch == 92: # '\'
				i += 2
				continue
			if ch == 34: # '"'
				in_str = false
			i += 1
			continue
		if ch == 34: # '"'
			in_str = true
			i += 1
			continue
		if ch == 45 or (ch >= 48 and ch <= 57): # '-' or '0'..'9'
			var j := i + (1 if ch == 45 else 0)
			var dstart := j
			while j < n:
				var dc := s.unicode_at(j)
				if dc >= 48 and dc <= 57:
					j += 1
				else:
					break
			var digits := j - dstart
			var is_float := j < n and (s.unicode_at(j) == 46 or s.unicode_at(j) == 101 or s.unicode_at(j) == 69)
			if digits >= 15 and not is_float:
				if i > seg_start:
					parts.append(s.substr(seg_start, i - seg_start))
				parts.append("\"__i64:" + s.substr(i, j - i) + "\"")
				seg_start = j
			i = j
			continue
		i += 1
	if seg_start == 0:
		return JSON.parse_string(s)
	if seg_start < n:
		parts.append(s.substr(seg_start, n - seg_start))
	return JSON.parse_string("".join(parts))


static func from_json_text(text: String) -> Dictionary:
	var trimmed := text.strip_edges()
	var v: Variant = _parse_json_i64(trimmed)
	if typeof(v) != TYPE_DICTIONARY:
		# Fallback for CLI stdout prefixed with non-JSON log lines: scan lines from the bottom, then brace span.
		var lines := trimmed.split("\n", false)
		for i in range(lines.size() - 1, -1, -1):
			var line := lines[i].strip_edges()
			if line.begins_with("{") and line.ends_with("}"):
				var lv: Variant = _parse_json_i64(line)
				if typeof(lv) == TYPE_DICTIONARY:
					v = lv
					trimmed = line
					break
		if typeof(v) != TYPE_DICTIONARY:
			var first_brace := trimmed.find("{")
			var last_brace := trimmed.rfind("}")
			if first_brace >= 0 and last_brace > first_brace:
				var sub := trimmed.substr(first_brace, last_brace - first_brace + 1)
				var sv: Variant = _parse_json_i64(sub)
				if typeof(sv) == TYPE_DICTIONARY:
					v = sv
					trimmed = sub
	if typeof(v) != TYPE_DICTIONARY:
		push_error("SiteSource: not a site descriptor")
		return {}
	var out: Dictionary = normalise(v)
	if not out.has("notables") or not (out["notables"] is Array):
		out["notables"] = []
	out["json"] = trimmed
	out["source"] = "json"
	return out


static func from_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("SiteSource: cannot read " + path)
		return {}
	return from_json_text(f.get_as_text())


## Deep copy with every number an int (prosperity stays a float), every name a String and every vector an Array.
## Also fills `year` on history entries when omitted by the GDExtension Dictionary so DLL and JSON match.
static func normalise(v: Variant) -> Variant:
	match typeof(v):
		TYPE_DICTIONARY:
			var o := {}
			for k in v:
				var key := String(k)
				o[key] = float(v[k]) if key == "prosperity" else normalise(v[k])
			if o.has("tick") and not o.has("year") and (o.has("change") or o.has("event_kind") or o.has("kind_token")):
				var t: int = int(o["tick"])
				o["year"] = t / 518400 if t >= 0 else -((-t + 518399) / 518400)
			return o
		TYPE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY:
			var a: Array = []
			for x in v:
				a.append(normalise(x))
			return a
		TYPE_VECTOR2I:
			return [int(v.x), int(v.y)]
		TYPE_FLOAT:
			return int(v)
		TYPE_STRING:
			var sv := String(v)
			if sv.begins_with("__i64:"):
				return int(sv.substr(6))
			return sv
		TYPE_STRING_NAME:
			return String(v)
	return v
