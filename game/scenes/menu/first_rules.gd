class_name FirstRules
extends VBoxContainer
## The eight settings that change a player's life most, on New Journey's first page (SPEC_LEDGER P88): each a name, one
## choice in plain words and one line of what it changes. Which eight, their words and their choices are data
## (JourneyWords.first_page); the values go through the page's own M6SchemaConfig.set_knob, so Advanced shows the same
## setting and a journey takes it as it takes any other. A value no choice names (a world's own, or one set by hand in
## Advanced) is listed as it is. By keys and by pad as every choice of the menu (polish/pad_controls.gd).

signal changed(key: String)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const WholeWords := preload("res://ui/kit/whole_words.gd")
const WordRow := preload("res://ui/kit/word_row.gd")
const PadControls := preload("res://polish/pad_controls.gd")
const COLUMNS_PX := 860.0      # page width at text size 1 from which names and choices stand in columns
const NAME_PX := 205.0
const CHOICE_PX := 225.0

var schema_config: M6SchemaConfig = null
var text_scale := 1.0
var rows: Dictionary = {}      # key -> {option, values, line, name}


static func make(cfg: M6SchemaConfig, p_text_scale := 1.0) -> FirstRules:
	var f := FirstRules.new()
	f.name = "FirstRules"
	f.schema_config = cfg
	f.text_scale = p_text_scale
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.add_theme_constant_override(&"separation", 8)
	f._build()
	return f


func _build() -> void:
	var head := Label.new()
	head.name = "FirstRulesHead"
	head.text = String(JourneyWords.doc().get("first_page_title", ""))
	head.theme_type_variation = &"SectionLabel"
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(head)
	var under := Label.new()
	under.name = "FirstRulesUnder"
	under.text = String(JourneyWords.doc().get("first_page_under", ""))
	under.theme_type_variation = &"SubtitleLabel"
	under.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(under)
	for r: Dictionary in JourneyWords.first_page():
		if schema_config.is_offered(String(r["key"])):
			add_child(_row(r))
	resized.connect(_line_up)
	theme_changed.connect(_line_up)
	sync()


## Names and choices stand in columns of their own while the page is wide enough for a line beside them; on a narrow
## page or with large text each row goes on on a second line instead (WordRow).
func _line_up() -> void:
	var wide := size.x / maxf(1.0, text_scale) >= COLUMNS_PX
	for key: String in rows:
		for part: String in ["name", "option"]:
			var c := (rows[key] as Dictionary)[part] as Control
			var want := (NAME_PX if part == "name" else CHOICE_PX) * text_scale if wide else 0.0
			if not is_equal_approx(c.custom_minimum_size.x, want):
				c.set_deferred(&"custom_minimum_size", Vector2(want, 0.0))


## One setting to a row, the rows under each other: left and right on a pad step the choice, so up and down must reach
## every one of them.
func _row(r: Dictionary) -> Control:
	var key := String(r["key"])
	var row := WordRow.new() as Container
	row.name = "First_" + key.replace(".", "_")
	row.set(&"separation", 14)
	row.set(&"line_separation", 2)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nm := Label.new()
	nm.name = "RuleName"
	nm.text = String(r["name"])
	nm.theme_type_variation = &"HeadingLabel"
	nm.add_theme_font_size_override(&"font_size", _fs(18))
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(nm)
	var ob := OptionButton.new()
	ob.name = "Choice"
	ob.fit_to_longest_item = true
	ob.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ob.tooltip_text = "%s. %s" % [String(r["name"]), JourneyWords.line(key)]
	PadControls.wire_option(ob)
	row.add_child(ob)
	var ln := Label.new()
	ln.name = "Line"
	ln.text = JourneyWords.line(key)
	ln.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ln.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ln.add_theme_font_size_override(&"font_size", _fs(16))
	WholeWords.keep(ln)
	row.add_child(ln)
	var values: Array = []
	for c: Dictionary in r["choices"]:
		ob.add_item(String(c["text"]))
		values.append(c["value"])
	rows[key] = {"option": ob, "values": values, "line": ln, "name": nm, "own": values.size()}
	ob.item_selected.connect(_on_chosen.bind(key))
	return row


func _fs(base: float) -> int:
	return Metrics.font(base, text_scale, Metrics.FLOOR_LABEL)


func _on_chosen(idx: int, key: String) -> void:
	var vals: Array = (rows[key] as Dictionary)["values"]
	if idx < 0 or idx >= vals.size():
		return
	var res := schema_config.set_knob(key, vals[idx], true)
	if bool(res.get("ok", false)):
		changed.emit(key)
	sync()


## Shows what the settings hold now (another world was picked, Advanced changed one).
func sync() -> void:
	for key: String in rows:
		var row: Dictionary = rows[key]
		var ob := row["option"] as OptionButton
		var vals: Array = row["values"]
		while vals.size() > int(row["own"]):          # a value listed only because it was held
			vals.pop_back()
			ob.remove_item(ob.item_count - 1)
		var now: Variant = schema_config.get_value(key)
		var at := -1
		for i in vals.size():
			if _same(vals[i], now):
				at = i
		if at < 0:
			vals.append(now)
			ob.add_item(held_words(now, not schema_config.get_user_overrides().has(key)))
			at = vals.size() - 1
		ob.select(at)


static func _same(a: Variant, b: Variant) -> bool:
	if (a is float or a is int) and (b is float or b is int):
		return is_equal_approx(float(a), float(b))
	return typeof(a) == typeof(b) and a == b


## A value no choice names: what the picked world brings, or what the player set in Advanced.
static func held_words(v: Variant, of_world: bool) -> String:
	var t := M6SchemaConfig._trim_num(v) if v is float or v is int else M6SchemaConfig.option_label(str(v)).to_lower()
	return ScreenWords.put(ScreenWords.w("new_game.this_worlds_own_s") if of_world else ScreenWords.w("new_game.as_you_set_it_s"), [t])
