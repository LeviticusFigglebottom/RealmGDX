extends RefCounted
## B9 localisation completeness, runtime half (docs/cloud/t/REACH_B9.md): finds string-table keys that leak to the
## player. l10n_lint reads literal keys only; a key built at run time from an id ("directive.kind.declare_war:<id>")
## is invisible to it, and shows on screen as "[missing:<key>]" (UiStrings dev mode) or as the bare key (release).
## This audit reads what a player would read: the text of every visible control under a root, after the live
## session has filled it.
##
## A finding is one of:
##   missing   the text holds the dev-mode sentinel "[missing:"
##   raw_key   the whole text (or one line of it) is a dotted key whose first part is a namespace of en_ui.json
##             ("panel.", "directive.", "ledger." ...): the release build's fallback for a missing key
## Pure reads: nothing is changed. No theme words, no player singletons.

const MISSING_MARK := "[missing:"
const _RAW_KEY_RE := "^[a-z][a-z0-9_]*(\\.[a-z0-9_:\\-]+)+$"

var namespaces: Dictionary = {}     # first key segment -> true (from the string table)
var _re: RegEx = null


func _init(strings_or_keys: Variant = null) -> void:
	_re = RegEx.new()
	_re.compile(_RAW_KEY_RE)
	var keys: Array = []
	if strings_or_keys is UiStrings:
		keys = Array((strings_or_keys as UiStrings).all_keys())
	elif strings_or_keys is Array or strings_or_keys is PackedStringArray:
		keys = Array(strings_or_keys)
	for k_v: Variant in keys:
		var k := String(k_v)
		if k.find(".") > 0:
			namespaces[k.get_slice(".", 0)] = true


## Findings for one piece of player-visible text.
func scan_text(text: String, where: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if text == "":
		return out
	if text.find(MISSING_MARK) >= 0:
		out.append({"kind": "missing", "where": where, "text": text.substr(0, 120)})
		return out
	for line: String in text.split("\n"):
		var s := line.strip_edges()
		if s == "" or _re.search(s) == null:
			continue
		if namespaces.has(s.get_slice(".", 0)):
			out.append({"kind": "raw_key", "where": where, "text": s.substr(0, 120)})
	return out


## Every visible control under `root`: Label, Button, RichTextLabel (parsed text), LineEdit placeholder, TabBar
## titles, OptionButton items and tooltips.
func scan_tree(root: Node, tag: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if root == null or not is_instance_valid(root):
		return out
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CanvasItem and not (n as CanvasItem).visible:
			continue
		for ch in n.get_children():
			stack.append(ch)
		var c := n as Control
		if c == null:
			continue
		var where := "%s%s" % [(tag + " ") if tag != "" else "", String(root.get_path_to(c))]
		var texts: Array[String] = []
		if c is Label:
			texts.append((c as Label).text)
		elif c is Button:
			texts.append((c as Button).text)
		elif c is RichTextLabel:
			texts.append((c as RichTextLabel).get_parsed_text())
		elif c is LineEdit:
			texts.append((c as LineEdit).placeholder_text)
		if c is TabBar:
			var tb := c as TabBar
			for i in tb.tab_count:
				texts.append(tb.get_tab_title(i))
		if c is OptionButton:
			var ob := c as OptionButton
			for i in ob.item_count:
				texts.append(ob.get_item_text(i))
		texts.append(c.tooltip_text)
		for t: String in texts:
			out.append_array(scan_text(t, where))
	return out


## Findings for strings inside a model's view data, read only under the fields a page shows.
const SHOWN_FIELDS := ["title", "subtitle", "lines", "reason", "text", "word", "label", "heading", "body", "hint",
	"empty", "name", "summary", "caption"]


func scan_view(v: Variant, where: String, depth: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if depth > 8:
		return out
	if v is Dictionary:
		var d: Dictionary = v
		for k_v: Variant in d.keys():
			var k := String(k_v)
			var val: Variant = d[k_v]
			if val is String and k in SHOWN_FIELDS:
				out.append_array(scan_text(String(val), "%s.%s" % [where, k]))
			elif val is Array and k in SHOWN_FIELDS:
				for i in (val as Array).size():
					var item: Variant = (val as Array)[i]
					if item is String:
						out.append_array(scan_text(String(item), "%s.%s[%d]" % [where, k, i]))
					else:
						out.append_array(scan_view(item, "%s.%s[%d]" % [where, k, i], depth + 1))
			elif val is Dictionary or val is Array:
				out.append_array(scan_view(val, "%s.%s" % [where, k], depth + 1))
	elif v is Array:
		for i in (v as Array).size():
			out.append_array(scan_view((v as Array)[i], "%s[%d]" % [where, i], depth + 1))
	return out


static func summary(findings: Array) -> String:
	var parts: Array[String] = []
	for i in mini(findings.size(), 6):
		var f: Dictionary = findings[i]
		parts.append("%s '%s' at %s" % [String(f["kind"]), String(f["text"]), String(f["where"])])
	return "; ".join(parts) + (" (+%d more)" % (findings.size() - 6) if findings.size() > 6 else "")
