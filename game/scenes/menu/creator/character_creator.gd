class_name CharacterCreator
extends Control
## New Journey, part two: who you are (docs/slice/creator/SCHEMA.md). One wide window in the menu's gilt: the
## choices on the left, the live, turnable figure on the right (HeroPreview: the real voxel rig the valley will
## spawn), four pages as tabs:
##   Appearance   presets and Randomise; body, build, height, skin; eyes, brows, nose, mouth; hair, beard and
##                their colours; scars and marks; voice (with a sample bark). Face rows pull the camera in.
##   Lifepath     four stages (raised, youth, became, the road), each a row of illustrated cards; choosing a
##                card moves on to the next stage.
##   Discipline   blade, bow, staff or both, each with "what this gives you"; the figure changes into its dress
##                and holds its weapon.
##   Summary      the name, the look in a line, the path, what you carry and know; Begin.
## Keyboard and pad: every control is a focusable Button; the tabs cycle with the page buttons in the footer.
## Emits back_requested (Back on the first page) and begin_requested(creator) with the finalized chunk.

const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const UiWindowT := preload("res://ui/kit/ui_window.gd")
const PadNavT := preload("res://ui/kit/pad_nav.gd")
const CardButton := preload("res://ui/kit/card_button.gd")

signal back_requested
signal begin_requested(creator: Dictionary)
signal changed

const PAGES: Array[String] = ["look", "lifepath", "discipline", "summary"]
const PAGE_TITLES := {"look": "Appearance", "lifepath": "Lifepath", "discipline": "Discipline", "summary": "Summary"}
const WINDOW_MAX := Vector2(1540, 840)
const LEFT_W := 640.0
const STAGE_NUMERALS := ["I", "II", "III", "IV", "V"]
## A voxel postcard per lifepath option (M6WatchMode.render_voxel_postcard: biome, colour, tag, tier, fire).
const OPTION_ART := {
	"raised.farmstead": ["temperate plain", "#9a8a3a", "GROWTH", 1, false],
	"raised.market_town": ["river lake", "#b0803a", "CHARTER", 3, false],
	"raised.march_fort": ["pine upland", "#8a3a2e", "WAR", 2, false],
	"raised.cloister": ["forest wood", "#c9b98a", "PEACE", 2, false],
	"youth.drover": ["arid steppe", "#a07a40", "PEACE", 1, false],
	"youth.poacher": ["forest wood", "#4a6a3a", "PEACE", 1, false],
	"youth.apprentice": ["temperate plain", "#c06a2a", "GROWTH", 2, true],
	"youth.scribe": ["river lake", "#5a6a8a", "CHARTER", 3, false],
	"became.sellsword": ["temperate plain", "#a8402e", "WAR", 2, false],
	"became.hunter": ["pine upland", "#5a8a4a", "PEACE", 1, false],
	"became.hedge_witch": ["dark ash", "#5a7a6a", "PLAGUE", 1, false],
	"became.smuggler": ["river lake", "#3f5a78", "CHARTER", 3, false],
	"drive.debt": ["temperate plain", "#7a2a22", "CROWN", 3, false],
	"drive.kin": ["temperate plain", "#8a9a4a", "GROWTH", 1, false],
	"drive.vow": ["dark ash", "#5a5560", "PLAGUE", 1, false],
	"drive.rival": ["arid steppe", "#b0803a", "WAR", 2, false],
	"drive.heirloom": ["river lake", "#c9a24a", "CHARTER", 2, false],
}
## Player words for skill ids (the summary reads as a page of a book, not a key list); the weapon families as the
## character screen names them, the magic skills by school as the discipline cards do.
const SKILL_WORDS := {
	"blade": "Blade", "short": "Short blades", "heavy": "Heavy weapons", "polearm": "Polearm", "ranged": "Ranged",
	"unarmed": "Unarmed", "skill.magic.heat": "Heat magic", "skill.magic.cold": "Cold magic",
	"skill.magic.charge": "Storm magic", "skill.magic.water": "Water magic", "skill.magic.earth": "Earth magic",
	"skill.magic.sanctity": "Sanctity", "athletics": "Athletics", "stealth": "Stealth", "speech": "Speech",
	"trade": "Trade", "craft": "Craft", "lore": "Lore", "riding": "Riding",
}
## Player words for the weapons a discipline puts in the pack.
const WEAPON_WORDS := {
	"arming_sword": "an arming sword", "recurve_bow": "a recurve bow", "spell_staff": "a spell staff",
	"rondel_dagger": "a rondel dagger", "great_dane_axe": "a Dane axe", "heater_shield": "a heater shield",
}
const FALLBACK_NAMES: Array[String] = ["Wynn Ashby", "Maud Fenwick", "Hale Corrow", "Tamsin Reed", "Isolde Vane",
	"Elsabet Marr", "Brannock Hythe", "Ysolde Penn"]

var creator: Dictionary = {}
var page := "look"
var stage_idx := 0
var name_suggestions: Array[String] = []
var text_scale := 1.0
var player_slot := 0

var window: UiWindowT
var preview: HeroPreview
var _left: VBoxContainer
var _pad_nav: Node = null
var _body_host: VBoxContainer
var _status: Label
var _back_btn: Button
var _next_btn: Button
var _random_btn: Button
var _name_edit: LineEdit
var _voice_player: AudioStreamPlayer
var _rand_counter := 0
var _name_idx := 0
var _focus_after_build := true
var _scroll: ScrollContainer
var _more: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if creator.is_empty():
		creator = CreatorRules.default_creator()
	_build()


## Starts a fresh character (or keeps `keep` if it is a creator chunk), with names to suggest.
func open(seed_val: int, names: Array = [], keep: Dictionary = {}) -> void:
	name_suggestions.clear()
	for n: Variant in names:
		if String(n).strip_edges() != "":
			name_suggestions.append(String(n).strip_edges())
	if keep.get("appearance") is Dictionary:
		creator = keep.duplicate(true)
	else:
		creator = CreatorRules.default_creator()
		creator.appearance = young_adult(HeroLook.random_appearance(seed_val), seed_val)
		creator.name = name_suggestions[0] if not name_suggestions.is_empty() else FALLBACK_NAMES[absi(seed_val) % FALLBACK_NAMES.size()]
		creator = CreatorRules.finalize(creator)
	page = "look"
	stage_idx = 0
	if preview != null:
		preview.set_framing(&"face")
	if is_inside_tree():
		_refresh_preview(true)
		_rebuild_page()


## The first face a New Journey shows is a young adult (lead's ruling, round eight: it was a white-bearded elder before
## anything was chosen): grey or white hair takes a colour of youth, picked from the same seed. Presets, Randomise and
## the player's own choices still reach every colour.
static func young_adult(appearance: Dictionary, seed_val: int) -> Dictionary:
	var a := appearance.duplicate(true)
	var hair: Dictionary = a.get("hair", {}) as Dictionary
	if String(hair.get("colour", "")) in ["grey", "white"]:
		var dark: bool = String(a.get("skin", "")) in ["bronze", "umber", "ebony"]
		var pool: Array = ["black", "dark_brown"] if dark else ["black", "dark_brown", "brown", "auburn", "ginger", "blond"]
		hair["colour"] = String(pool[absi(seed_val * 7 + 3) % pool.size()])
		a["hair"] = hair
	return HeroLook.normalize(a)


func result() -> Dictionary:
	return CreatorRules.finalize(creator)


# ---------- building ----------

func _build() -> void:
	window = UiWindowT.new()
	window.name = "CharacterCreatorWindow"
	window.configure({"realm_material": "menu_gilt", "max_size": WINDOW_MAX, "dock": UiWindowT.DOCK_CENTER,
		"scrim_alpha": 0.5, "text_scale": text_scale, "show_close": false})
	add_child(window)
	window.set_title("Who You Are", "Step 3 of 3 · Appearance")
	window.panel.name = "CharacterCreatorPanel"
	var tabs: Array = []
	for p: String in PAGES:
		tabs.append({"id": p, "text": PAGE_TITLES[p]})
	window.set_tabs(tabs, page)
	window.tab_selected.connect(func(id: String) -> void:
		if id != page:
			set_page(id))
	var row := HBoxContainer.new()
	row.name = "CreatorColumns"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override(&"separation", 18)
	window.content().add_child(row)
	# Left: the page's choices, scrolling.
	# The column is a stack: the scroll, and over its foot a fade with "More below" while there is more to read
	# (round three, P4's finding: "Why you came" ran under the edge with no hint).
	var stack := Control.new()
	stack.name = "CreatorLeftStack"
	stack.custom_minimum_size = Vector2(LEFT_W, 0)
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.clip_contents = true
	row.add_child(stack)
	var scroll := ScrollContainer.new()
	scroll.name = "CreatorScroll"
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(scroll)
	_scroll = scroll
	_more = _more_hint()
	stack.add_child(_more)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override(&"margin_right", 14)
	scroll.add_child(pad)
	_left = VBoxContainer.new()
	_left.name = "CreatorBody"
	_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left.add_theme_constant_override(&"separation", 10)
	pad.add_child(_left)
	_body_host = _left
	# Right: the figure in a recessed frame, with its turn controls under it.
	var right := VBoxContainer.new()
	right.name = "PreviewColumn"
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override(&"separation", 8)
	# The figure and its buttons scroll together on a canvas too low for both; else this does nothing.
	var right_scroll := (load("res://ui/kit/outer_scroll.gd") as GDScript).new() as ScrollContainer
	right_scroll.name = "PreviewScroll"
	row.add_child(right_scroll)
	right_scroll.add_child(right)
	var frame := PanelContainer.new()
	frame.name = "PreviewFrame"
	frame.theme_type_variation = &"InnerRecessPanel"
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(frame)
	preview = HeroPreview.new()
	preview.name = "HeroPreview"
	preview.framing = &"face"           # the first view a new player gets is the face
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.custom_minimum_size = Vector2(280, 180)   # it fills the column; the minimum gives way on a short canvas (CONTROLS_WORDS.md)
	preview.tooltip_text = "Drag to turn. Scroll to look closer."
	frame.add_child(preview)
	# A flow, not a box: at the largest text size the four buttons wrap under the figure instead of pushing the
	# window past the screen (CONTROLS_WORDS.md).
	var turn_row := HFlowContainer.new()
	turn_row.name = "TurnRow"
	turn_row.alignment = FlowContainer.ALIGNMENT_CENTER
	turn_row.add_theme_constant_override(&"h_separation", 10)
	turn_row.add_theme_constant_override(&"v_separation", 6)
	right.add_child(turn_row)
	turn_row.add_child(_button("TurnLeftButton", "‹ Turn", "Turn the figure to its right.", func() -> void: preview.turn(HeroPreview.TURN_STEP)))
	turn_row.add_child(_button("FaceButton", "Face", "Look at the face.", func() -> void: preview.set_framing(&"face")))
	turn_row.add_child(_button("FullButton", "Full figure", "Step back to see all of them.", func() -> void: preview.set_framing(&"body")))
	turn_row.add_child(_button("TurnRightButton", "Turn ›", "Turn the figure to its left.", func() -> void: preview.turn(-HeroPreview.TURN_STEP)))
	# Footer.
	var foot := window.footer_row
	foot.visible = true
	_back_btn = _button("CreatorBackButton", "Back", "", func() -> void: _go(-1))
	foot.add_child(_back_btn)
	_status = Label.new()
	_status.name = "CreatorStatusLabel"
	_status.theme_type_variation = &"SubtitleLabel"
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # wraps at large text, never cut short with "..."
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status.custom_minimum_size = Vector2(240, 0)   # a few lines at most, not one word a line
	foot.add_child(_status)
	_random_btn = _button("CreatorRandomiseButton", "Randomise", "A new face and figure (keeps your path).", func() -> void:
		_rand_counter += 1
		randomise_appearance(int(creator.appearance.get("seed", 0)) * 31 + _rand_counter * 7919 + 17))
	foot.add_child(_random_btn)
	_next_btn = _button("CreatorNextButton", "Next", "", func() -> void: _go(1))
	foot.add_child(_next_btn)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "VoicePreview"
	_voice_player.bus = &"Master"
	add_child(_voice_player)
	_left_stack = stack
	_fit_canvas()
	get_viewport().size_changed.connect(_fit_canvas)
	_refresh_preview(true)
	_rebuild_page()
	_attach_pad_nav()


var _left_stack: Control


## On a small canvas (a large interface scale) the choices' column and the figure give way, not the words
## (docs/cloud/t/UI_SCALE.md).
func _fit_canvas() -> void:
	if not is_inside_tree() or _left_stack == null:
		return
	var canvas := Metrics.canvas_size(get_viewport())
	_left_stack.custom_minimum_size.x = minf(LEFT_W, canvas.x * 0.59)
	preview.custom_minimum_size = Vector2(280, 180) if canvas.y >= 700.0 else Vector2(240, 100)


## The fade at the column's foot: transparent to the window's wine, and "More below" in small italic.
func _more_hint() -> Control:
	var fade := TextureRect.new()
	fade.name = "MoreBelowFade"
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := Gradient.new()
	g.set_color(0, Color(Color("#2e0c0f"), 0.0))
	g.set_color(1, Color(Color("#2e0c0f"), 0.96))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 64
	fade.texture = gt
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.anchor_left = 0.0
	fade.anchor_right = 1.0
	fade.anchor_top = 1.0
	fade.anchor_bottom = 1.0
	fade.offset_top = -64.0
	fade.offset_right = -14.0
	var l := _label("More below  ▾", &"SubtitleLabel", false, 15)
	l.name = "MoreBelowLabel"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.add_child(l)
	fade.visible = false
	return fade


func _process(_dt: float) -> void:
	if _scroll == null or _more == null:
		return
	var bar := _scroll.get_v_scroll_bar()
	var more := bar.max_value - bar.page > bar.value + 4.0
	if _more.visible != more:
		_more.visible = more


func _button(node_name: String, text: String, tip: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(on_press)
	return b


func _label(text: String, variation: StringName = &"", wrap := false, font_du := 0) -> Label:
	var l := Label.new()
	l.text = text
	if variation != &"":
		l.theme_type_variation = variation
	if font_du > 0:
		l.add_theme_font_size_override(&"font_size", Metrics.font(font_du, text_scale, Metrics.FLOOR_BODY))
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size = Vector2(120, 0)
	return l


# ---------- navigation ----------

func set_page(p: String) -> void:
	if not p in PAGES:
		return
	page = p
	if window != null:
		window.select_tab(p, false)
	_rebuild_page()
	if p == "look":
		preview.set_framing(&"face")      # the first view a player sees is the face they are making
	_refresh_preview(true)


func _go(dir: int) -> void:
	var i := PAGES.find(page)
	if dir < 0:
		if page == "lifepath" and stage_idx > 0:
			set_stage(stage_idx - 1)
			return
		if i <= 0:
			back_requested.emit()
			return
		set_page(PAGES[i - 1])
		if page == "lifepath":
			set_stage(CreatorRules.stage_ids().size() - 1)
		return
	if page == "lifepath" and stage_idx < CreatorRules.stage_ids().size() - 1:
		set_stage(stage_idx + 1)
		return
	if i >= PAGES.size() - 1:
		begin()
		return
	set_page(PAGES[i + 1])
	if page == "lifepath":
		set_stage(0)


func set_stage(i: int) -> void:
	stage_idx = clampi(i, 0, CreatorRules.stage_ids().size() - 1)
	if page != "lifepath":
		set_page("lifepath")
	else:
		_rebuild_page()


func begin() -> void:
	var c := result()
	var errs := CreatorRules.validate(c)
	if not errs.is_empty():
		_status.text = "Not yet: %s" % errs[0]
		if errs[0].begins_with("name"):
			set_page("summary")
		return
	creator = c
	begin_requested.emit(c)


func _sync_chrome() -> void:
	var i := PAGES.find(page)
	var sub := "%s" % PAGE_TITLES[page]
	if page == "lifepath":
		var st := CreatorRules.stage(CreatorRules.stage_ids()[stage_idx])
		sub = "Lifepath %s of %d · %s" % [STAGE_NUMERALS[stage_idx], CreatorRules.stage_ids().size(), String(st.get("prompt", ""))]
	window.set_title("Who You Are", "Step 3 of 3 · %s" % sub)
	_back_btn.text = "Back"
	_random_btn.visible = page == "look"
	var last := i == PAGES.size() - 1
	_next_btn.text = "Begin Journey" if last else ("Next stage" if page == "lifepath" and stage_idx < CreatorRules.stage_ids().size() - 1 else "Next: %s" % PAGE_TITLES[PAGES[mini(i + 1, PAGES.size() - 1)]])
	_next_btn.theme_type_variation = &"PrimaryButton" if last else &""
	var der: Dictionary = CreatorRules.resolve(creator)
	var disc := CreatorRules.discipline(String(creator.get("discipline", "")))
	_status.text = "%s · %s · %s" % [String(creator.get("name", "")), String(disc.get("title", "")), coin_words(int(der.get("coin_cp", 0)))]


## A purse in the game's own money: crowns (10 pennies each), as the inn and the ledger count it.
static func coin_words(cp: int) -> String:
	var crowns := cp / 10
	var pence := cp % 10
	if crowns == 0 and pence == 0:
		return "an empty purse"
	var out := ("%d crown%s" % [crowns, "" if crowns == 1 else "s"]) if crowns != 0 else ""
	if pence != 0:
		out += ("%s%d penn%s" % [" and " if out != "" else "", pence, "y" if pence == 1 else "ies"])
	return out


## A lifepath option's effects in player words with their numbers ("Wits +5 · Lore 10, Holy magic 5 · Prayer
## beads · 4 crowns"), built from the option's own data so the line always says what the choice does.
static func effects_line(o: Dictionary) -> String:
	var parts: Array[String] = []
	var at: Dictionary = o.get("attributes", {}) if o.get("attributes") is Dictionary else {}
	var at_s: Array[String] = []
	for k: Variant in at:
		at_s.append("%s %+d" % [String(k).capitalize(), int(at[k])])
	if not at_s.is_empty():
		parts.append(", ".join(at_s))
	var sk: Dictionary = o.get("skills", {}) if o.get("skills") is Dictionary else {}
	var sk_s: Array[String] = []
	for k: Variant in sk:
		sk_s.append("%s %d" % [skill_word(String(k)), int(sk[k])])
	if not sk_s.is_empty():
		parts.append(", ".join(sk_s))
	for k: Variant in o.get("kit", []):
		parts.append(String(CreatorRules.kit_item(String(k)).get("name", String(k).replace("_", " "))))
	var cp := int(o.get("coin_cp", 0))
	if cp > 0:
		parts.append(coin_words(cp))
	elif cp < 0:
		parts.append("%s poorer" % coin_words(-cp))
	return "  ·  ".join(parts) if not parts.is_empty() else String(o.get("grants_line", ""))


static func skill_word(id: String) -> String:
	return String(SKILL_WORDS.get(id, id.replace("skill.magic.", "").replace("_", " ").capitalize()))


## Lane b-pad: keyboard / gamepad reach. Focus lands on the page's first choice (never the name field); LB / RB
## (Q / E) step the pages; the menu's back key (B / Esc) steps back as before (MainMenu owns it).
func _attach_pad_nav() -> void:
	if _pad_nav != null:
		return
	_pad_nav = PadNavT.attach(self, {
		focus_root = window,
		preferred = func() -> Control: return PadNavT.first_focusable(_left),
		on_tab = func(d: int) -> void: set_page(PAGES[clampi(PAGES.find(page) + d, 0, PAGES.size() - 1)]),
	})


func _rebuild_page() -> void:
	if _left == null:
		return
	if _pad_nav != null and _pad_nav.call(&"has_focus_inside"):
		_pad_nav.call_deferred(&"focus_page")
	for c in _left.get_children():
		_left.remove_child(c)
		c.queue_free()
	match page:
		"look":
			_build_look()
		"lifepath":
			_build_lifepath()
		"discipline":
			_build_discipline()
		"summary":
			_build_summary()
	_sync_chrome()


func _refresh_preview(_rebuild := false) -> void:
	if preview == null:
		return
	var disc := CreatorRules.discipline(String(creator.get("discipline", "blade")))
	preview.set_appearance(creator.get("appearance", {}), String(disc.get("dress", HeroLook.DEFAULT_DRESS)))
	if page in ["discipline", "summary"]:
		var lo: Array = disc.get("loadout", [])
		if not lo.is_empty():
			var r: Array = lo[0]
			preview.set_held(String(r[0]), String(r[1]) if r.size() > 1 else "steel", String(r[2]) if r.size() > 2 else "")
	changed.emit()


# ---------- appearance ----------

func _look_value(path: String) -> Variant:
	var a: Dictionary = creator.appearance
	var parts := path.split(".")
	var cur: Variant = a
	for p in parts:
		cur = (cur as Dictionary).get(p, "") if cur is Dictionary else ""
	return cur


## Sets one appearance key ("skin", "face.nose", "hair.colour", "voice.pitch"...) and refreshes the figure.
func set_look(path: String, value: Variant) -> void:
	var a: Dictionary = (creator.appearance as Dictionary).duplicate(true)
	var parts := path.split(".")
	if parts.size() == 1:
		a[parts[0]] = value
	else:
		(a[parts[0]] as Dictionary)[parts[1]] = value
	a.seed = 0
	creator.appearance = HeroLook.normalize(a)
	_refresh_preview()
	if path.begins_with("face.") or path.begins_with("beard") or path == "marks" or path.begins_with("hair"):
		preview.set_framing(&"face")
	elif path in ["build", "height", "body"]:
		preview.set_framing(&"body")
	_rebuild_page()


func apply_preset(id: String) -> void:
	var a := HeroLook.preset(id)
	if a.is_empty():
		return
	creator.appearance = a
	_refresh_preview()
	_rebuild_page()


func randomise_appearance(seed_val: int) -> void:
	creator.appearance = HeroLook.random_appearance(seed_val)
	_refresh_preview()
	_rebuild_page()


## VISION P3: takes ready-made character `id` whole (name, face, lifepath, discipline) and shows its summary; every
## page can still change it.
func apply_pregen(id: String) -> void:
	var c := CreatorRules.pregen_creator(id)
	if c.is_empty():
		return
	creator = c
	_refresh_preview(true)
	set_page("summary")


func _build_look() -> void:
	var pregens := CreatorRules.pregens()
	if not pregens.is_empty():
		_left.add_child(_label("Ready-made characters", &"SectionLabel"))
		var gr := GridContainer.new()
		gr.name = "PregenRow"
		gr.columns = 2
		gr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gr.add_theme_constant_override(&"h_separation", 10)
		gr.add_theme_constant_override(&"v_separation", 8)
		_left.add_child(gr)
		for p: Dictionary in pregens:
			var gid := String(p.get("id", ""))
			gr.add_child(CardButton.build("Pregen_%s" % gid, String(p.get("name", "")), [String(p.get("pitch", ""))], {
				"subtitle": String(p.get("title", "")), "text_scale": text_scale,
				"on_press": func() -> void: apply_pregen(gid)}))
		_left.add_child(_label("Or make your own", &"SubtitleLabel"))
	_left.add_child(_label("Begin from a face", &"SectionLabel"))
	var pr := HFlowContainer.new()
	pr.name = "PresetRow"
	pr.add_theme_constant_override(&"h_separation", 8)
	pr.add_theme_constant_override(&"v_separation", 8)
	_left.add_child(pr)
	for p: Dictionary in HeroLook.presets():
		var pid: String = p.id
		pr.add_child(_button("Preset_%s" % pid, String(p.label), HeroLook.describe(p.appearance), func() -> void: apply_preset(pid)))
	_left.add_child(_label("Figure", &"SectionLabel"))
	_left.add_child(_selector("Body", "body", "body"))
	_left.add_child(_selector("Build", "build", "build"))
	_left.add_child(_selector("Height", "height", "height"))
	_left.add_child(_swatches("Skin", "skin", "skin", "ramp", 1))
	_left.add_child(_label("Face", &"SectionLabel"))
	_left.add_child(_selector("Eyes", "eyes", "face.eyes"))
	_left.add_child(_swatches("Eye colour", "eye_colour", "face.eye_colour", "iris", -1))
	_left.add_child(_selector("Brows", "brows", "face.brows"))
	_left.add_child(_selector("Nose", "nose", "face.nose"))
	_left.add_child(_selector("Mouth", "mouth", "face.mouth"))
	_left.add_child(_label("Hair", &"SectionLabel"))
	_left.add_child(_selector("Hair", "hair_style", "hair.style"))
	_left.add_child(_swatches("Hair colour", "hair_colour", "hair.colour", "ramp", 0))
	_left.add_child(_selector("Beard", "beard_style", "beard.style"))
	if String(_look_value("beard.style")) != "none":
		_left.add_child(_swatches("Beard colour", "hair_colour", "beard.colour", "ramp", 0, true))
	_left.add_child(_label("Marks of the road", &"SectionLabel"))
	_left.add_child(_marks_row())
	_left.add_child(_label("Voice", &"SectionLabel"))
	var vrow := _selector("Voice", "voice", "voice.id")
	_left.add_child(vrow)
	var prow := HBoxContainer.new()
	prow.name = "Row_voice_pitch"
	prow.add_theme_constant_override(&"separation", 8)
	var pl := _label("Pitch", &"", false, 17)
	pl.custom_minimum_size = Vector2(150, 0)
	prow.add_child(pl)
	var pitch := int(_look_value("voice.pitch"))
	prow.add_child(_stepper("voice_pitch", ["Lowest", "Low", "Middle", "High", "Highest"][pitch + 2], "Lower", "Higher",
		func() -> void: set_look("voice.pitch", clampi(int(_look_value("voice.pitch")) - 1, -2, 2)),
		func() -> void: set_look("voice.pitch", clampi(int(_look_value("voice.pitch")) + 1, -2, 2))))
	prow.add_child(_button("HearVoiceButton", "Hear it", "A few words in this voice.", func() -> void: play_voice()))
	_left.add_child(prow)


## A row: label, then one compact stepper "‹  Lean  ›" (round three, P4's finding: the framed buttons drew as
## ": ‹ ‹ :" with the value far off in the middle of the row). Cycles through the table's ids.
func _selector(title: String, table: String, path: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Row_%s" % path.replace(".", "_")
	row.add_theme_constant_override(&"separation", 8)
	var l := _label(title, &"", false, 17)
	l.custom_minimum_size = Vector2(150, 0)
	row.add_child(l)
	var ids := HeroLook.ids(table)
	var cur := String(_look_value(path))
	var idx := maxi(ids.find(cur), 0)
	row.add_child(_stepper(path.replace(".", "_"), HeroLook.label(table, cur), "Previous %s" % title.to_lower(), "Next %s" % title.to_lower(),
		func() -> void: set_look(path, ids[posmod(idx - 1, ids.size())]),
		func() -> void: set_look(path, ids[posmod(idx + 1, ids.size())])))
	return row


## One stepper control: a flat chevron, the value, a flat chevron, close together. The chevrons are plain glyph
## buttons (no frame, so no corner studs); hover and focus show a gilt underline. Node names keep "Prev_<id>",
## "Value", "Next_<id>" for tests and pad navigation.
func _stepper(id: String, value: String, prev_tip: String, next_tip: String, on_prev: Callable, on_next: Callable) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.name = "Stepper_%s" % id
	box.add_theme_constant_override(&"separation", 2)
	var chevron := func(node_name: String, glyph: String, tip: String, cb: Callable) -> Button:
		var b := _button(node_name, glyph, tip, cb)
		b.custom_minimum_size = Vector2(36, 36)
		b.add_theme_font_size_override(&"font_size", Metrics.font(24, text_scale, Metrics.FLOOR_BODY))
		var none := StyleBoxEmpty.new()
		for st: StringName in [&"normal", &"pressed", &"disabled", &"hover_pressed"]:
			b.add_theme_stylebox_override(st, none)
		var hover := StyleBoxFlat.new()
		hover.bg_color = Color(0.91, 0.78, 0.42, 0.10)
		hover.border_color = Color("#e8c66a")
		hover.border_width_bottom = 2
		b.add_theme_stylebox_override(&"hover", hover)
		b.add_theme_stylebox_override(&"focus", hover)
		b.add_theme_color_override(&"font_color", Color("#e8c66a"))
		b.add_theme_color_override(&"font_hover_color", Color("#fff1c4"))
		return b
	box.add_child(chevron.call("Prev_%s" % id, "‹", prev_tip, on_prev))
	var v := _label(value, &"", false, 17)
	v.name = "Value"
	v.custom_minimum_size = Vector2(96, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(v)
	box.add_child(chevron.call("Next_%s" % id, "›", next_tip, on_next))
	return box


## A row of colour swatches; `shade` picks the ramp entry shown (-1 = the entry is a single colour key).
func _swatches(title: String, table: String, path: String, key: String, shade: int, with_same := false) -> Control:
	var box := VBoxContainer.new()
	box.name = "Row_%s" % path.replace(".", "_")
	box.add_theme_constant_override(&"separation", 4)
	var cur := String(_look_value(path))
	var head := HBoxContainer.new()
	var l := _label(title, &"", false, 17)
	l.custom_minimum_size = Vector2(150, 0)
	head.add_child(l)
	head.add_child(_label(HeroLook.label(table, cur) if cur != "" else "As the hair", &"SubtitleLabel"))
	box.add_child(head)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 6)
	flow.add_theme_constant_override(&"v_separation", 6)
	box.add_child(flow)
	if with_same:
		var same := _swatch_button("Swatch_%s_same" % path.replace(".", "_"), Color("#3a3028"), cur == "", "As the hair")
		same.text = "="
		same.pressed.connect(func() -> void: set_look(path, ""))
		flow.add_child(same)
	for id: String in HeroLook.ids(table):
		var e := HeroLook.entry(table, id)
		var col: Color
		if shade < 0:
			col = Color.html(String(e.get(key, "#808080")))
		else:
			var r: Array = e.get(key, ["#808080"])
			col = Color.html(String(r[mini(shade, r.size() - 1)]))
		var sid := id
		var b := _swatch_button("Swatch_%s_%s" % [path.replace(".", "_"), id], col, id == cur, String(e.get("label", id)))
		b.pressed.connect(func() -> void: set_look(path, sid))
		flow.add_child(b)
	return box


func _swatch_button(node_name: String, col: Color, selected: bool, tip: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(40, 40)
	for st: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.set_corner_radius_all(2)
		sb.set_border_width_all(3 if selected else (2 if st in [&"hover", &"focus"] else 1))
		sb.border_color = Color("#e8c66a") if selected else (Color("#f2e6c8") if st in [&"hover", &"focus"] else Color("#1a1410"))
		b.add_theme_stylebox_override(st, sb)
	return b


func _marks_row() -> Control:
	var flow := HFlowContainer.new()
	flow.name = "Row_marks"
	flow.add_theme_constant_override(&"h_separation", 8)
	flow.add_theme_constant_override(&"v_separation", 8)
	var cur: Array = (creator.appearance as Dictionary).get("marks", [])
	var none := _button("Mark_none", "None", "A clean face.", func() -> void: set_look("marks", []))
	none.toggle_mode = true
	none.set_pressed_no_signal(cur.is_empty())
	flow.add_child(none)
	for id: String in HeroLook.ids("marks"):
		var mid := id
		var b := _button("Mark_%s" % id, HeroLook.label("marks", id), "Up to two.", func() -> void: toggle_mark(mid))
		b.toggle_mode = true
		b.set_pressed_no_signal(id in cur)
		flow.add_child(b)
	return flow


func toggle_mark(id: String) -> void:
	var cur: Array = ((creator.appearance as Dictionary).get("marks", []) as Array).duplicate()
	if id in cur:
		cur.erase(id)
	else:
		cur.append(id)
		while cur.size() > HeroLook.MAX_MARKS:
			cur.pop_front()
	set_look("marks", cur)


func play_voice() -> void:
	var vn := HeroLook.voice_notes(creator.appearance, 5)
	var stream := ProceduralFoley.synthesize_bark(vn.notes, float(vn.cadence), int(creator.appearance.get("seed", 0)))
	if stream != null and _voice_player != null:
		_voice_player.stream = stream
		_voice_player.play()


# ---------- lifepath ----------

func choose_option(stage_id: String, option_id: String, advance := true) -> void:
	var lp: Dictionary = (creator.get("lifepath", {}) as Dictionary).duplicate()
	lp[stage_id] = option_id
	creator.lifepath = lp
	creator = CreatorRules.finalize(creator)
	var ids := CreatorRules.stage_ids()
	if advance and page == "lifepath" and stage_idx < ids.size() - 1 and ids[stage_idx] == stage_id:
		stage_idx += 1
	_rebuild_page()


func _build_lifepath() -> void:
	var ids := CreatorRules.stage_ids()
	var lp: Dictionary = creator.get("lifepath", {})
	var steps := HBoxContainer.new()
	steps.name = "StageRow"
	steps.add_theme_constant_override(&"separation", 6)
	_left.add_child(steps)
	for i in ids.size():
		var si := i
		var st := CreatorRules.stage(ids[i])
		var chosen := CreatorRules.option(String(lp.get(ids[i], "")))
		var b := _button("Stage_%s" % ids[i], STAGE_NUMERALS[i], "%s %s" % [String(st.get("prompt", "")), String(chosen.get("title", ""))], func() -> void: set_stage(si))
		b.toggle_mode = true
		b.set_pressed_no_signal(i == stage_idx)
		b.theme_type_variation = &"PrimaryButton" if i == stage_idx else &""
		steps.add_child(b)
	var sid: String = ids[stage_idx]
	var stg := CreatorRules.stage(sid)
	_left.add_child(_label(String(stg.get("prompt", "")), &"HeadingLabel"))
	var cur := String(lp.get(sid, ""))
	for o_v: Variant in stg.get("options", []):
		var o: Dictionary = o_v
		var oid := String(o.id)
		var sel := oid == cur
		var card := PanelContainer.new()
		card.name = "Option_%s" % oid.replace(".", "_")
		card.theme_type_variation = &"SelectedCardPanel" if sel else &"CardPanel"
		card.modulate = Color(1, 1, 1, 1) if sel else Color(0.80, 0.78, 0.76, 1)
		_left.add_child(card)
		var h := HBoxContainer.new()
		h.add_theme_constant_override(&"separation", 12)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(h)
		var art: Array = OPTION_ART.get(oid, ["temperate plain", "#c9a24a", "PEACE", 2, false])
		var img := M6WatchMode.render_voxel_postcard(String(art[0]), Color.html(String(art[1])), String(art[2]), int(art[3]), bool(art[4]), "creator_%s" % oid)
		var pic := TextureRect.new()
		pic.name = "Picture"
		pic.texture = ImageTexture.create_from_image(img) if img != null else null
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.custom_minimum_size = Vector2(120, 86)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(pic)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override(&"separation", 2)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(v)
		var t := _label(String(o.get("title", oid)), &"", true, 19)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(t)
		var body := _label(String(o.get("text", "")), &"", true, 16)
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(body)
		var g := _label(effects_line(o), &"SubtitleLabel", true)
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(g)
		var pick := Button.new()
		pick.name = "Choose"
		pick.toggle_mode = true
		pick.set_pressed_no_signal(sel)
		pick.focus_mode = Control.FOCUS_ALL
		pick.tooltip_text = String(o.get("title", ""))
		var none := StyleBoxEmpty.new()
		for s: StringName in [&"normal", &"pressed", &"hover", &"hover_pressed", &"disabled"]:
			pick.add_theme_stylebox_override(s, none)
		pick.add_theme_stylebox_override(&"focus", Art.slice("menu_gilt/line_glow", {"modulate": Color(1, 1, 1, 0.3)}))
		pick.pressed.connect(func() -> void: choose_option(sid, oid))
		card.add_child(pick)


# ---------- discipline ----------

func choose_discipline(id: String) -> void:
	if CreatorRules.discipline(id).is_empty():
		return
	creator.discipline = id
	creator = CreatorRules.finalize(creator)
	_refresh_preview()
	_rebuild_page()


func _build_discipline() -> void:
	_left.add_child(_label("How do you fight?", &"HeadingLabel"))
	_left.add_child(_label("Your discipline sets what you carry and know at the start, how you dress, and how the people who teach you in your first days will teach you. Anything can be learned later.", &"", true, 16))
	var cur := String(creator.get("discipline", ""))
	for d_v: Variant in CreatorRules.disciplines():
		var d: Dictionary = d_v
		var did := String(d.id)
		var sel := did == cur
		var card := PanelContainer.new()
		card.name = "Discipline_%s" % did
		card.theme_type_variation = &"SelectedCardPanel" if sel else &"CardPanel"
		card.modulate = Color(1, 1, 1, 1) if sel else Color(0.80, 0.78, 0.76, 1)
		_left.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override(&"separation", 3)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(v)
		var t := _label(String(d.get("title", did)), &"HeadingLabel")
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(t)
		var tag := _label(String(d.get("tagline", "")), &"SubtitleLabel", true)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(tag)
		if sel:
			var txt := _label(String(d.get("text", "")), &"", true, 16)
			txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(txt)
			var gh := _label("What this gives you", &"SectionLabel")
			gh.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(gh)
			for line: Variant in d.get("gives", []):
				var gl := _label("·  %s" % String(line), &"", true, 16)
				gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				v.add_child(gl)
		else:
			var short := _label(" · ".join(PackedStringArray((d.get("gives", []) as Array).slice(0, 2))), &"", true, 15)
			short.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(short)
		var pick := Button.new()
		pick.name = "Choose"
		pick.toggle_mode = true
		pick.set_pressed_no_signal(sel)
		pick.focus_mode = Control.FOCUS_ALL
		pick.tooltip_text = String(d.get("title", ""))
		var none := StyleBoxEmpty.new()
		for s: StringName in [&"normal", &"pressed", &"hover", &"hover_pressed", &"disabled"]:
			pick.add_theme_stylebox_override(s, none)
		pick.add_theme_stylebox_override(&"focus", Art.slice("menu_gilt/line_glow", {"modulate": Color(1, 1, 1, 0.3)}))
		pick.pressed.connect(func() -> void: choose_discipline(did))
		card.add_child(pick)


# ---------- summary ----------

func set_character_name(n: String) -> void:
	creator.name = n.strip_edges().left(CreatorRules.NAME_MAX)
	if _name_edit != null and is_instance_valid(_name_edit) and _name_edit.text != creator.name:
		_name_edit.text = creator.name
	_sync_chrome()


func suggest_name() -> void:
	var pool: Array[String] = name_suggestions.duplicate()
	for n: String in FALLBACK_NAMES:
		if not n in pool:
			pool.append(n)
	_name_idx = (_name_idx + 1) % pool.size()
	set_character_name(pool[_name_idx])


func _build_summary() -> void:
	creator = CreatorRules.finalize(creator)
	var der: Dictionary = creator.derived
	var nrow := HBoxContainer.new()
	nrow.name = "NameRow"
	nrow.add_theme_constant_override(&"separation", 10)
	_left.add_child(nrow)
	var nl := _label("Name", &"SectionLabel")
	nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nrow.add_child(nl)
	_name_edit = LineEdit.new()
	_name_edit.name = "NameEdit"
	_name_edit.max_length = CreatorRules.NAME_MAX
	_name_edit.text = String(creator.get("name", ""))
	_name_edit.placeholder_text = "What do they call you?"
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.custom_minimum_size = Vector2(260, 42)
	_name_edit.text_changed.connect(func(t: String) -> void:
		creator.name = t.strip_edges().left(CreatorRules.NAME_MAX)
		_sync_chrome())
	nrow.add_child(_name_edit)
	nrow.add_child(_button("SuggestNameButton", "Suggest", "Another name from these parts.", func() -> void: suggest_name()))
	_left.add_child(_label(HeroLook.describe(creator.appearance), &"", true, 17))
	var lp: Dictionary = creator.get("lifepath", {})
	var path_lines: Array[String] = []
	for i in CreatorRules.stage_ids().size():
		var o := CreatorRules.option(String(lp.get(CreatorRules.stage_ids()[i], "")))
		if not o.is_empty():
			path_lines.append("%s.  %s" % [STAGE_NUMERALS[i], String(o.get("title", ""))])
	_left.add_child(_label("Your road here", &"SectionLabel"))
	for l: String in path_lines:
		_left.add_child(_label(l, &"", true, 16))
	var disc := CreatorRules.discipline(String(creator.get("discipline", "")))
	_left.add_child(_label("Discipline: %s" % String(disc.get("title", "")), &"SectionLabel"))
	# Attributes as five short bars with their numbers (colour is never the only signal).
	var grid := GridContainer.new()
	grid.name = "AttributeGrid"
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 10)
	grid.add_theme_constant_override(&"v_separation", 4)
	_left.add_child(grid)
	var attrs: Dictionary = der.get("attributes", {})
	for a: String in CreatorRules.ATTRIBUTES:
		var al := _label(a.capitalize(), &"", false, 16)
		al.custom_minimum_size = Vector2(110, 0)
		grid.add_child(al)
		var bar := ProgressBar.new()
		bar.min_value = 0
		bar.max_value = 100
		bar.value = int(attrs.get(a, 50))
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(300, 14)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(bar)
		grid.add_child(_label(str(int(attrs.get(a, 50))), &"", false, 16))
	var sk: Dictionary = der.get("skills", {})
	var sk_parts: Array[String] = []
	var keys := sk.keys()
	keys.sort_custom(func(x: Variant, y: Variant) -> bool: return int(sk[x]) > int(sk[y]))
	for k: Variant in keys:
		sk_parts.append("%s %d" % [skill_word(String(k)), int(sk[k])])
	_left.add_child(_label("Skills", &"SectionLabel"))
	_left.add_child(_label(", ".join(sk_parts), &"", true, 16))
	var kit_names: Array[String] = []
	for k: Variant in der.get("kit", []):
		var item := CreatorRules.kit_item(String(k))
		kit_names.append(String(item.get("name", String(k).replace("_", " "))).to_lower())
	var lo_names: Array[String] = []
	var d_rows: Array = disc.get("loadout", [])
	for r: Variant in d_rows:
		var ra: Array = r
		var w := String(WEAPON_WORDS.get(String(ra[0]), "a " + String(ra[0]).replace("_", " ")))
		if ra.size() > 2 and String(ra[2]) != "":
			w += " and " + String(WEAPON_WORDS.get(String(ra[2]), "a " + String(ra[2]).replace("_", " ")))
		lo_names.append(w)
	_left.add_child(_label("You carry", &"SectionLabel"))
	var carry := ", ".join(lo_names)
	if not kit_names.is_empty():
		carry += "; " + ", ".join(kit_names)
	_left.add_child(_label("%s; and %s." % [carry.left(1).to_upper() + carry.substr(1), coin_words(int(der.get("coin_cp", 0)))], &"", true, 16))
	var spells: Array = der.get("spells", [])
	if not spells.is_empty():
		_left.add_child(_label("You know %s." % " and ".join(PackedStringArray(spells)), &"", true, 16))
	var drive := CreatorRules.option(String(lp.get("drive", "")))
	if not drive.is_empty():
		_left.add_child(_label("Why you came", &"SectionLabel"))
		_left.add_child(_label(String(drive.get("text", drive.get("title", ""))), &"", true, 16))
