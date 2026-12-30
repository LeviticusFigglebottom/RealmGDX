extends SceneTree
## Stage 3 C2: the 14 secondary screens of docs/CLAUDE_VISUAL_HOOKUP_MAP.md §2.5 print no internal handles in what a
## player reads. Scans each file's string literals for the slot handle ("SLOT %d", "SLOT 0") and for simulation /
## tooling names (sim class names, catalog sizes, skin ids, "$i64", "SFX:" cue ids), and checks that every
## `screen.*` key those files ask for is in the G-35 table, so no raw key can reach the screen either.
## Headless: godot --headless --path game --script res://ui/tests/test_screen_jargon_scrub.gd   (exit = failed checks)

const FILES: Array[String] = [
	"res://ui/screens_m7/character_screen.gd",
	"res://ui/screens_m7/banking_council_screen.gd",
	"res://ui/screens_m7/companions_property_screen.gd",
	"res://ui/screens_m7/crime_status_screen.gd",
	"res://ui/hud/atlas_compass_overlay.gd",
	"res://scenes/menu/spawn_picker.gd",
	"res://net/coop_lobby_hud.gd",
	"res://scenes/hamlet/hamlet_activity_stations.gd",
	"res://scenes/hamlet/hamlet_living_events.gd",
	"res://scenes/dungeon/dungeon_alchemy_alcove.gd",
	"res://scenes/dungeon/dungeon_hazards_warden.gd",
	"res://scenes/dungeon/dungeon_reliquary_bridge.gd",
	"res://ui/l10n_runtime_bridge.gd",
	"res://polish/perf_telemetry_hud.gd",
]
## Tokens no player-facing string may carry. Matched case-sensitively inside string literals only.
const FORBIDDEN: Array[String] = [
	"SLOT %d", "SLOT 0", "Slot %d ·", "146-SFX", "UISKIN", "$I64", "$i64", "SFX:", "Sim Type", "LIVE SIM",
	"HERBALISMSIM", "M9ALCHEMYFORGE", "LOCKPICKTRAPSTEALTHSIM", "COMBATFEELDIRECTOR", "CombatFeelDirector",
	"LockpickTrapStealthSim", "CAPTIONSTRIP", "AUDIO TELEMETRY", "REALM TELEMETRY", "ISOLATED", "RLMNET",
	"Format-3", "DARK-STONE", "SMITHY TELEMETRY",
]

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % msg)
	else:
		_failed += 1
		print("  FAIL: %s" % msg)


## The string literals of one line, skipping comments.
static func _literals(line: String) -> PackedStringArray:
	var out := PackedStringArray()
	var code := line
	var i := 0
	var in_str := false
	var cur := ""
	while i < code.length():
		var ch := code[i]
		if not in_str and ch == "#":
			break
		if ch == "\"":
			if in_str:
				out.append(cur)
				cur = ""
			in_str = not in_str
		elif in_str:
			if ch == "\\" and i + 1 < code.length():
				cur += code[i + 1]
				i += 1
			else:
				cur += ch
		i += 1
	return out


func _run() -> void:
	print("=== test_screen_jargon_scrub ===")
	var strings := UiStrings.new(true, "en", UiStrings.DEFAULT_BASE_DIR, true)
	var key_re := RegEx.create_from_string("\"(screen\\.[a-z0-9_.]+)\"")
	for path: String in FILES:
		var f := FileAccess.open(path, FileAccess.READ)
		_ok(f != null, "%s opens" % path)
		if f == null:
			continue
		var text := f.get_as_text()
		var hits := PackedStringArray()
		var n := 0
		for line: String in text.split("\n"):
			n += 1
			# Error codes returned to callers (never shown as written) are not player text.
			if line.contains("\"error\":"):
				continue
			for lit: String in _literals(line):
				for tok: String in FORBIDDEN:
					if lit.contains(tok):
						hits.append("%d: %s" % [n, lit.substr(0, 60)])
		_ok(hits.is_empty(), "%s prints no internal handles %s" % [path.get_file(), str(hits)])
		var missing := PackedStringArray()
		# The locale bridge binds controls to its own G-35 runtime table (L10nTable), not to en_ui.json.
		for m: RegExMatch in key_re.search_all(text):
			if path.ends_with("l10n_runtime_bridge.gd") and not m.get_string(1).begins_with("screen.l10n."):
				continue
			var asked := m.get_string(1)
			if asked.ends_with("_") and not strings.keys_with_prefix(asked).is_empty():
				continue                    # the beginning of keys an id completes ("screen.crime.tab_" + tab)
			if not strings.has_key(asked):
				missing.append(m.get_string(1))
		_ok(missing.is_empty(), "%s asks only for keys in the table %s" % [path.get_file(), str(missing)])
	# The seat words a player sees.
	var sw := load("res://ui/kit/screen_words.gd")
	_ok(String(sw.seat(0)) == "Player 1" and String(sw.seat(3)) == "Player 4", "seats are counted from one (Player 1 for slot 0)")
	print("SCREEN_JARGON_SCRUB_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)
