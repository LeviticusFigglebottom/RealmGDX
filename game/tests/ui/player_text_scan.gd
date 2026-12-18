extends RefCounted
## Finds builders' words in what a player can read: milestone and job numbers, ids, class names, units of the engine,
## file paths. Preload it; `scan(node)` reads every visible Label, RichTextLabel, Button, OptionButton and tooltip.

const BAD := [
	"\\b[MWG]-?\\d{1,2}[a-d]?\\b", "\\bJOB-?\\d", "\\bS\\d{2,3}\\b", "\\bSLOT[ _]?\\d", "(?<!Weapon |Spell )\\b[Ss]lot[ _]\\d", "user://|res://", "\\.(?:json|gd|tscn|mp3|png)\\b",
	"(?i)\\bvox(?:el|els)?\\b", "(?i)\\bbacklog\\b", "(?i)\\brollouts?\\b", "(?i)\\bcanonical\\b", "(?i)\\bplaceholder\\b", "(?i)\\btodo\\b", "(?i)\\bPOIs?\\b",
	"(?i)\\bdebug\\b", "(?i)\\btelemetry\\b", "(?i)\\bschema\\b", "(?i)\\bregistry\\b", "(?i)\\bpipeline\\b", "(?i)\\bbuilder\\b", "\\bSKIN\\b|\\bSkin:", "\\bRNG\\b",
	"\\b[A-Z][a-z]+(?:[A-Z][a-z0-9]+)+\\b", "(?i)\\bpillars? registry\\b|\\bliving pillar\\b",
	"\\bY\\d+ M\\d\\d\\b", "\\bKind \\d",
	"\\b[a-z0-9]+_[a-z0-9_]+\\b", "\\b[a-z]{2,}\\.[a-z]{2,}(?:\\.[a-z]+)*\\b", "\\b(?:Milli|Bps?|Cp)\\b", "\\$[a-z]\\w*", "#[0-9a-fA-F]{6}\\b", "%[sdf]", "(?i)\\b(?:null|nil|nan)\\b",
]

static var _re: Array = []


## The first builders' word in `t`, or "".
static func bad_word(t: String) -> String:
	if _re.is_empty():
		for p: String in BAD:
			_re.append(RegEx.create_from_string(p))
	for r: RegEx in _re:
		var m := r.search(t)
		if m != null:
			return m.get_string()
	return ""


static func text_of(n: Node) -> String:
	if n is RichTextLabel:
		return (n as RichTextLabel).get_parsed_text()
	if n is Label or n is Button:
		return n.atr(String(n.get("text")))
	if n is LineEdit:
		return (n as LineEdit).placeholder_text
	return ""


## [[node name, bad word, text]...] for everything in sight under `root`.
static func scan(root: Node) -> Array:
	var out := []
	for n: Node in root.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree():
			continue
		for t: String in [text_of(n), c.tooltip_text]:
			var b := bad_word(t)
			if b != "":
				out.append([String(n.name), b, t.substr(0, 90).replace("\n", " / ")])
	return out
