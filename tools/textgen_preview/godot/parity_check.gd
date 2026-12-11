extends SceneTree
## Runs the textgen-preview parity table (tests/test_game_parity.py) through the real
## game/dialogue/text_grammar.gd. Not run in CI: it needs Godot 4.x and the game project.
##
##   python3 tools/textgen_preview/godot/export_parity.py /tmp/parity.json
##   godot --headless --path game --script <abs>/tools/textgen_preview/godot/parity_check.gd -- /tmp/parity.json
##
## Prints one line per mismatch and exits 1 if there is any.


class FakeRng:
	extends RefCounted
	var draws: Array = []

	func unit() -> float:
		return float(draws.pop_front()) if not draws.is_empty() else 0.0

	func below(n: int) -> int:
		return 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("usage: ... -- <parity.json>")
		quit(2)
		return
	var cases: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var TG: GDScript = load("res://dialogue/text_grammar.gd")
	var g: Object = TG.new("fantasy")
	g.lexicon = cases.lexicon
	var bad := 0
	var n := 0
	for c: Dictionary in cases.helpers:
		var a: Array = c.args
		var got: String
		match String(c.fn):
			"_end_punct":
				got = TG._end_punct(a[0])
			"_sentence_case":
				got = TG._sentence_case(a[0])
			"_lower_first":
				got = TG._lower_first(a[0])
			"_join_prefix":
				got = g._join_prefix(a[0], a[1])
			"_tidy":
				got = TG._tidy(a[0])
		n += 1
		if got != String(c.expected):
			bad += 1
			print("MISMATCH %s(%s): game %s, table %s" % [c.fn, JSON.stringify(a), JSON.stringify(got), JSON.stringify(c.expected)])
	for c: Dictionary in cases.ops:
		var sym := "quirk.tic" if String(c.op) == "quirk_interject" else "parity.sub"
		g.symbols = {}
		if c.sub != null:
			g.symbols[sym] = [{"t": String(c.sub), "w": 1.0, "tags": [], "when": [], "once": false}]
		g.voice = {"transforms": {"list": [{"id": "parity", "when": "true", "op": c.op, "symbol": sym, "chance": 1.0}]}}
		var rng := FakeRng.new()
		# draw 1: the chance roll (0.0 always passes); draw 2: the fragment pick, or the address side
		rng.draws = [0.0, float(c.unit)] if String(c.op) == "address" else [0.0, 0.0]
		var ctx := {"listener": {"address": String(c.address)}}
		var got2: String = g._transforms(String(c.line), ctx, rng, {})
		n += 1
		if got2 != String(c.expected):
			bad += 1
			print("MISMATCH op %s(%s, %s): game %s, table %s" % [c.op, JSON.stringify(c.line), JSON.stringify(c.sub), JSON.stringify(got2), JSON.stringify(c.expected)])
	for c: Dictionary in cases.mods:
		var got3: String = g._apply_mods(String(c.s), c.mods)
		n += 1
		if got3 != String(c.expected):
			bad += 1
			print("MISMATCH mods %s.%s: game %s, table %s" % [JSON.stringify(c.s), ".".join(c.mods), JSON.stringify(got3), JSON.stringify(c.expected)])
	print("parity: %d of %d rows match the game" % [n - bad, n])
	quit(1 if bad > 0 else 0)
