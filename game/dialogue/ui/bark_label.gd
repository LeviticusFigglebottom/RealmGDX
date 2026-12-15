class_name BarkLabel
extends Label3D
## A bark above an NPC's head: billboarded, outlined, sized in screen pixels so it stays legible in the close
## first-person camera and the far top-down one; fades in, holds for `duration`, fades out, frees itself.
##   BarkLabel.spawn(parent_node3d, head_pos, text, duration, priority) -> BarkLabel
## Crime / alarm barks (priority >= 80) are tinted red-gold; quirk tells (asterisk text) in italic grey.

const SkinLib := preload("res://ui/ui_skin.gd")
const Art := preload("res://ui/kit/ui_art.gd")

var _t := 0.0
var _dur := 3.5
static var _by_speaker: Dictionary = {}   # speaker id -> the label currently over their head
static var _active: Array = []            # live BarkLabels (so modals can hide floating 3D barks)
static var _all_hidden := false


## One label per speaker: a new bark replaces the previous one (pass speaker 0 to skip that).
static func spawn(parent: Node, at: Vector3, txt: String, duration: float = 3.5, priority: int = 20, speaker: int = 0) -> Label3D:
	if speaker != 0 and _by_speaker.has(speaker) and is_instance_valid(_by_speaker[speaker]):
		(_by_speaker[speaker] as Node).queue_free()
	var l: Label3D = load("res://dialogue/ui/bark_label.gd").new()
	if speaker != 0:
		_by_speaker[speaker] = l
	l._dur = duration
	l.text = plain(txt)
	l.position = at + Vector3(0, 0.45, 0)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.fixed_size = true
	l.pixel_size = 0.0011
	# Upright (billboarded), the kit's reading face, and an outline in place of a box behind the words.
	var body_font: Font = SkinLib.load_font(Art.FONT_BODY_SEMI)
	if body_font != null:
		l.font = body_font
	l.font_size = 28
	l.outline_size = 12
	l.outline_modulate = Color(0.03, 0.025, 0.02, 0.92)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.width = 520.0
	l.no_depth_test = true
	l.render_priority = 10
	if txt.begins_with("*") and txt.ends_with("*"):
		l.modulate = Color(0.82, 0.8, 0.74)
	elif priority >= 80:
		l.modulate = Color(1.0, 0.72, 0.5)
	else:
		l.modulate = Color(1.0, 0.97, 0.9)
	l.modulate.a = 0.0
	l.visible = not _all_hidden
	_active.append(l)
	parent.add_child(l)
	return l


## Hides or restores every live floating 3D bark (e.g. while the pause menu is up so barks never clip behind it).
static func set_all_visible(on: bool) -> void:
	_all_hidden = not on
	var keep := []
	for l in _active:
		if is_instance_valid(l):
			(l as Label3D).visible = on
			keep.append(l)
	_active = keep


## A bark as plain text: a whole-line emote (*hums*) loses its asterisks; an emote inside a line
## ("Gods' teeth, *hums a little tune*") becomes a bracketed aside ("Gods' teeth, (hums a little tune)").
static func plain(txt: String) -> String:
	var t := txt.strip_edges()
	if t.begins_with("*") and t.ends_with("*") and t.count("*") == 2:
		return t.substr(1, t.length() - 2)
	var re := RegEx.new()
	re.compile("[*]([^*]+)[*]")
	return re.sub(t, "($1)", true).replace("*", "")


func _process(dt: float) -> void:
	_t += dt
	var a := clampf(_t / 0.2, 0.0, 1.0) * clampf((_dur - _t) / 0.4, 0.0, 1.0)
	modulate.a = a
	if _t >= _dur:
		queue_free()
