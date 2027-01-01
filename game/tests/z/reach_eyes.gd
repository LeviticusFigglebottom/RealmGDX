extends RefCounted
## Cloud Z: what stands on the screen, and which of it speaks of Belorgard. Not a test: preload it (probe_reach.gd).
## Every visible Label, RichTextLabel and Button under the root is read, whole; a word of the home town's own names is a finding where the
## journey never was there.

const HOME := ["Belorgard", "Sunken Flagon", "Flagon", "Marta", "Wilkin", "Aldric", "Orin ", "Maud ", "Wendel", "Garren", "Torwald", "Odile",
	"Edyth", "Dain ", "Vela ", "Maelis", "Tessa", "Harl ", "Brannoc", "Rusk", "Lyra", "Rowan"]

var tree: SceneTree
var found: Dictionary = {}        # text -> [where first, names, times]
var seen: Dictionary = {}


func _init(t: SceneTree) -> void:
	tree = t


func texts() -> PackedStringArray:
	var out := PackedStringArray()
	for n: Node in tree.root.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree():
			continue
		var t := ""
		if c is RichTextLabel:
			t = (c as RichTextLabel).get_parsed_text()
		elif c is Label:
			t = (c as Label).text
		elif c is Button:
			t = (c as Button).text
		t = String(TranslationServer.translate(t)).strip_edges() if t != "" else ""
		if t != "" and not out.has(t):
			out.append(t)
	return out


static func names_in(t: String) -> Array:
	return HOME.filter(func(h: String) -> bool: return (t + " ").contains(h)).map(func(h: String) -> String: return h.strip_edges())


## Reads the screen at `where`; returns what is new on it.
func look(where: String) -> PackedStringArray:
	var fresh := PackedStringArray()
	for t: String in texts():
		if seen.has(t):
			continue
		seen[t] = where
		fresh.append(t)
		var ns := names_in(t)
		if not ns.is_empty():
			found[t] = [where, ns]
			print("HOME-WORD at %s: %s in \"%s\"" % [where, ns, t.left(220).replace("\n", " / ")])
	return fresh
