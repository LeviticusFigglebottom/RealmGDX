extends RefCounted
## Larger text without cut words (docs/cloud/t/CONTROLS_WORDS.md): a wrapping Label or Button is never laid out
## narrower than its longest word, so a word is never broken in two at a large text size. `keep(c)` sets the
## control's minimum width once its theme is known, and again whenever its theme or text size changes.
##
##     WholeWords.keep(status_label)


static func keep(c: Control) -> void:
	if c == null:
		return
	if not c.theme_changed.is_connected(_fit.bind(c)):
		c.theme_changed.connect(_fit.bind(c))
	# New text asks for a new minimum: fit again (the same words give the same width, so it settles at once).
	if not c.minimum_size_changed.is_connected(_fit.bind(c)):
		c.minimum_size_changed.connect(_fit.bind(c))
	if c.is_inside_tree():
		_fit(c)
	elif not c.tree_entered.is_connected(_fit.bind(c)):
		c.tree_entered.connect(_fit.bind(c), CONNECT_ONE_SHOT)


## The width of the longest word of `c`'s text in its own font, plus its box's padding.
static func longest_word_px(c: Control) -> float:
	var text := String(c.get("text"))
	var f := c.get_theme_font(&"font")
	var fs := c.get_theme_font_size(&"font_size")
	if f == null:
		return 0.0
	var w := 0.0
	for word: String in text.split(" ", false):
		w = maxf(w, f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var sb := c.get_theme_stylebox(&"normal")
	return ceilf(w + (sb.get_minimum_size().x if sb != null else 0.0) + 2.0)


static func _fit(c: Control) -> void:
	if c == null or not is_instance_valid(c) or not c.is_inside_tree():
		return
	# The width the control was made with is its floor; what was set here goes back when the text is made smaller.
	var now := c.custom_minimum_size.x
	if not c.has_meta(&"whole_words") or not is_equal_approx(float(c.get_meta(&"whole_words")), now):
		c.set_meta(&"whole_words_floor", now)
	var w := maxf(longest_word_px(c), float(c.get_meta(&"whole_words_floor")))
	c.set_meta(&"whole_words", w)
	if not is_equal_approx(w, now):
		c.custom_minimum_size.x = w
