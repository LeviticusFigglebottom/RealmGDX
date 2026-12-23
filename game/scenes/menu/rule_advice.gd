extends RefCounted
## What New Journey says when the rules clash (docs/GAME_PLAN.md 5.4; SPEC_LEDGER P111, P109): the Chronicle's own rule
## report (M6SchemaConfig.parse_rule_report) in the player's words, the worst first, and a button that sets the rule the
## report suggests. The rules that clash are the schema's (`rules`); only their words and three missing suggestions are here.
## Stateless; preload it.

const Words := preload("res://ui/kit/screen_words.gd")

const ORDER := {"error": 0, "warn": 1, "adjust": 2, "info": 3}
const HEADS := {"error": "menu.clash.head_error", "warn": "menu.clash.head_warn", "adjust": "menu.clash.head_adjust", "info": "menu.clash.head_info"}
## Rules the schema warns of without saying what to do.
const MORE_ADVICE := {"R04_massive_world": {"world.size_km": 8.0}, "R14_stagnation": {"sim.stagnation_guard": true}, "R16_short_days_full_needs": {"player.needs": "wet_cold"}}


## The hits in the order they are told: what cannot grow, what clashes, what was corrected, what is only worth knowing.
static func sorted(hits: Array) -> Array:
	var out := hits.duplicate()
	var at := {}
	for i in hits.size():
		at[(hits[i] as Dictionary).get("id", "")] = i
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x := int(ORDER.get(a.severity, 3))
		var y := int(ORDER.get(b.severity, 3))
		return int(at[a.id]) < int(at[b.id]) if x == y else x < y)
	return out


## One hit as a sentence, the severity's word first.
static func told(sc: M6SchemaConfig, hit: Dictionary) -> String:
	var id := String(hit.get("id", ""))
	var key := "menu.clash." + id.get_slice("_", 0).to_lower()
	var params := {}
	var re := RegEx.create_from_string("(\\S+) ([\\d.]+) -> ([\\d.]+)")      # "settlement.density 3 -> 1.2"
	var m := re.search(String(hit.get("action", "")))
	if m != null:
		params = {"rule": sc.rule_label(m.get_string(1)), "a": _num(m.get_string(2).to_float()), "b": _num(m.get_string(3).to_float())}
	var line := UiPanelModel.shared_strings().tr_key(key, params, String(hit.get("message", "")))   # a rule without words of its own: its message
	return "%s: %s" % [Words.w(String(HEADS.get(String(hit.get("severity", "info")), HEADS["info"]))), line]


## A rule set outside the range the game has been tried at.
static func untried(sc: M6SchemaConfig, row: Dictionary) -> String:
	var tried: Array = row.get("supported_range", [])
	if tried.size() != 2:
		return ""
	var v: Variant = row["value"]
	var shown := " / ".join((v as Array).map(func(x: Variant) -> String: return _num(x))) if v is Array else _num(v)
	return Words.w("menu.clash.untried", {"rule": sc.rule_label(String(row["key"])), "value": shown, "a": _num(tried[0]), "b": _num(tried[1])})


static func _num(v: Variant) -> String:
	return String.num(float(v), 2).trim_suffix(".0")


## The rules to set instead: {key: value}, {} when there is nothing to advise.
static func advice(sc: M6SchemaConfig, id: String) -> Dictionary:
	for r: Dictionary in sc.rules:
		if String(r.get("id", "")) == id:
			var s: Dictionary = r.get("suggest", MORE_ADVICE.get(id, {}))
			for key: String in s:
				if not sc.is_offered(key):     # a rule he cannot find on the page is no advice
					return {}
			return s
	return {}


static func advice_words(sc: M6SchemaConfig, fix: Dictionary) -> String:
	var parts := PackedStringArray()
	for key: String in fix:
		parts.append(Words.w("menu.clash.set", {"rule": sc.rule_label(key), "value": JourneyRules.value_words(sc.get_knob_def(key), fix[key])}))
	return ", ".join(parts)


## A line for `hit`, and under it the button that takes the advice. `after` is called when the rules are set.
static func row(sc: M6SchemaConfig, hit: Dictionary, line: Label, after: Callable) -> Control:
	var vb := VBoxContainer.new()
	vb.name = "Clash_" + String(hit.get("id", "")).get_slice("_", 0)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 4)
	line.name = "ClashWords"
	line.text = told(sc, hit)
	vb.add_child(line)
	var fix := advice(sc, String(hit.get("id", "")))
	if not fix.is_empty():
		var b := Button.new()
		b.name = "TakeAdvice"
		b.text = advice_words(sc, fix)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void:
			for key: String in fix:
				sc.set_knob(key, fix[key], true)
			after.call())
		vb.add_child(b)
	return vb
