class_name BarkLabel
extends Label3D
## A bark above an NPC's head: billboarded, outlined, sized in screen pixels so it stays legible in the close
## first-person camera and the far top-down one; fades in, holds for `duration`, fades out, frees itself.
##   BarkLabel.spawn(parent_node3d, head_pos, text, duration, priority) -> BarkLabel
## Crime / alarm barks (priority >= 80) are tinted red-gold. Only speech floats; stage directions are left out (`spoken`).

const SkinLib := preload("res://ui/ui_skin.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const EDGE_PX := 12.0
const HudLayout := preload("res://ui/kit/hud_layout.gd")

var _t := 0.0
var _dur := 3.5
var _card_k := 1.0
static var _by_speaker: Dictionary = {}   # speaker id -> the label currently over their head
static var _active: Array = []            # live BarkLabels (so modals can hide floating 3D barks)
static var _all_hidden := false


## One label per speaker: a new bark replaces the previous one (pass speaker 0 to skip that).
## What this speaker has over their head goes at once: they are speaking to him now.
static func hush(speaker: int) -> void:
	if _by_speaker.has(speaker) and is_instance_valid(_by_speaker[speaker]):
		(_by_speaker[speaker] as Node).queue_free()
	_by_speaker.erase(speaker)


static func spawn(parent: Node, at: Vector3, txt: String, duration: float = 3.5, priority: int = 20, speaker: int = 0) -> Label3D:
	if speaker != 0 and _by_speaker.has(speaker) and is_instance_valid(_by_speaker[speaker]):
		(_by_speaker[speaker] as Node).queue_free()
	var l: Label3D = load("res://dialogue/ui/bark_label.gd").new()
	if speaker != 0:
		_by_speaker[speaker] = l
	l._dur = duration
	l.text = spoken(txt) if txt.contains("*") else plain(txt)
	l.position = at + Vector3(0, 0.45, 0)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.fixed_size = true
	l.pixel_size = 0.0011
	# Upright (billboarded), the kit's reading face, and an outline in place of a box behind the words.
	var body_font: Font = SkinLib.load_font(Art.FONT_BODY_SEMI)
	if body_font != null:
		l.font = body_font
	l.font_size = 22
	l.outline_size = 12
	l.outline_modulate = Color(0.03, 0.025, 0.02, 0.92)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.width = 400.0
	l.no_depth_test = true
	l.render_priority = 10
	if priority >= 80:
		l.modulate = Color(1.0, 0.72, 0.5)
	else:
		l.modulate = Color(1.0, 0.97, 0.9)
	l.modulate.a = 0.0
	l.visible = not _all_hidden
	_active = _active.filter(func(x: Variant) -> bool: return is_instance_valid(x))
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
	return _plain(txt)


## What is said in a bark, without the stage directions (*hums*, "*rattles his dice* \"Care for a throw?\""): "" when
## nothing is said. An action is acted by the figure and told in the room log (`told`); it never floats as a word.
static func spoken(txt: String) -> String:
	var re := RegEx.new()
	# "Truly, truly, *rattles his dice* Mind, that's worth a penny": the action parted two sentences, and still does.
	re.compile(",(\\s*[*][^*]+[*]\\s*)(?=[A-Z](?<!I)|I[a-z])")
	var t := re.sub(txt, ".$1", true)
	re.compile("[*][^*]+[*]")
	t = re.sub(t, " ", true).replace("*", "").strip_edges()
	while t.contains("  "):
		t = t.replace("  ", " ")
	if t.ends_with(","):
		t = t.trim_suffix(",") + "."            # an oath that ran into a stage direction ends there
	if txt.strip_edges().begins_with("*") and t != "":
		t = t.left(1).to_upper() + t.substr(1)  # "*hic* pardon": what is said begins there
	if t.length() > 1 and t.begins_with("\"") and t.ends_with("\"") and t.count("\"") == 2:
		t = t.substr(1, t.length() - 2)
	return t


## What people call them: "Marta" for Marta Quillfeather, "Wendel" for Old Wendel Marsh, "Odile" for Sister Odile Vane,
## "Ser Aldric" for Ser Aldric of Belorgard.
static func known_as(full: String) -> String:
	var w := full.strip_edges().split(" ", false)
	if w.is_empty():
		return ""
	if w[0] in ["Ser", "Dame", "Lord", "Lady"] and w.size() > 1:
		return "%s %s" % [w[0], w[1]]
	if w.size() >= 3 and not (w[1] in ["of", "the"]) or (w.size() == 2 and w[0] in ["Sister", "Brother", "Old", "Young", "Goodwife", "Watchman", "Captain", "Sergeant", "Clerk", "Factor"]):
		return w[1]
	return w[0]


## A bark as one line of prose for the room log: "Brannoc rattles a pair of bone dice in his cup: Care for a throw?",
## "Wendel whittles curled pine shavings.", "Harl: Never near the water." A bare habit of one word is not worth telling: "".
static func told(speaker: String, txt: String) -> String:
	var said := spoken(txt)
	var re := RegEx.new()
	re.compile("^\\s*[*]([^*]+)[*]")
	var m := re.search(txt)
	if m == null:
		return "%s: %s" % [speaker, said] if said != "" else ""
	var act := m.get_string(1).strip_edges().trim_suffix(".")
	if act == "":
		return "%s: %s" % [speaker, said] if said != "" else ""
	act = act.substr(0, 1).to_lower() + act.substr(1)
	if not act.get_slice(" ", 0).ends_with("s"):    # "hic", "tink, tink, tink": a noise, nothing one can say he does
		act = ""
	if said != "":
		return "%s %s: %s" % [speaker, act, said] if act != "" else "%s: %s" % [speaker, said]
	return "%s %s." % [speaker, act] if act.contains(" ") else ""


## A line of talk with what its speaker does told apart from what they say: "Dull as ditchwater. *Hums a tune*" gives
## "Dull as ditchwater. *Marta hums a tune.*". What stays between asterisks is told, never said (the panel draws it as
## such); a habit of one word is left to the figure to act.
static func staged(speaker: String, txt: String) -> String:
	var parts: Array = [spoken(txt)]
	var opens := txt.strip_edges().begins_with("*")
	var re := RegEx.new()
	re.compile("[*][^*]+[*]")
	for m: RegExMatch in re.search_all(txt):
		var act := told(speaker, m.get_string())
		if act != "":
			parts.insert(0 if opens else parts.size(), "*%s*" % act)
		opens = false
	return " ".join(parts).strip_edges()


static func _plain(txt: String) -> String:
	var t := txt.strip_edges()
	if t.begins_with("*") and t.ends_with("*") and t.count("*") == 2:
		return t.substr(1, t.length() - 2)
	var re := RegEx.new()
	re.compile("[*]([^*]+)[*]")
	return re.sub(t, "($1)", true).replace("*", "")


func _process(dt: float) -> void:
	_t += dt
	# Two barks never sit on each other on screen: when a newer bark lands over this one, this one bows out
	# (fades in 0.25 s). The words stay in the caption log; the room only shows one voice at a spot.
	if _t < _dur - 0.25 and _covered_by_newer():
		_dur = _t + 0.25
	# Never over a HUD card (help, onboarding, story card): stand back to nothing while it would cross one (P4 ui).
	# Nor cut by the screen's edge: half a sentence is not read, it is in the way.
	var box := _screen_box()
	var vp_r := get_viewport().get_visible_rect().grow(-EDGE_PX)
	# A window smaller than the margins (minimised, headless) has no inside to be cut by.
	var cut := box.size != Vector2.ZERO and vp_r.size.x > 0.0 and vp_r.size.y > 0.0 and not vp_r.encloses(box)
	var over_card := HudLayout.covers_card(box) or cut
	_card_k = move_toward(_card_k, 0.0 if over_card else 1.0, dt / 0.2)
	var a := clampf(_t / 0.2, 0.0, 1.0) * clampf((_dur - _t) / 0.4, 0.0, 1.0) * _card_k
	modulate.a = a
	if _t >= _dur:
		queue_free()


## Screen box of this bark (px): the anchor point projected, the text block above it. Label3D is fixed_size, so
## its on-screen size is a share of the viewport height.
func _screen_box() -> Rect2:
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	if cam == null or not is_inside_tree() or cam.is_position_behind(global_position):
		return Rect2()
	var vh := vp.get_visible_rect().size.y
	var k := pixel_size / (2.0 * tan(deg_to_rad(cam.fov) * 0.5)) * vh
	var line_h := float(font_size) * k * 1.25
	var lines := maxf(1.0, ceilf(float(text.length()) * float(font_size) * 0.5 / width))
	var w := minf(width, float(text.length()) * float(font_size) * 0.5) * k
	var c := cam.unproject_position(global_position)
	return Rect2(c.x - w * 0.5, c.y - line_h * lines * 0.5, w, line_h * lines)


func _covered_by_newer() -> bool:
	if not visible:
		return false
	var mine := _screen_box()
	if mine.size == Vector2.ZERO:
		return false
	var idx := _active.find(self)
	if idx < 0:
		return false
	for i in range(idx + 1, _active.size()):
		var o: Variant = _active[i]
		if is_instance_valid(o) and o != self and (o as Label3D).visible and o.has_method(&"_screen_box"):
			var r: Rect2 = o._screen_box()
			if r.size != Vector2.ZERO and mine.intersects(r):
				return true
	return false
