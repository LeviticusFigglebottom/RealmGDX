class_name ItemCard
extends RefCounted
## Items lane: the maker's tag as every page writes it: what the thing is, what it does set against what is worn in its
## place (in words with an arrow before them, never colour alone), what shape it is in, and where it came from. Fills a VBoxContainer;
## holds nothing.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Page := preload("res://ui/screens/hub_page.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")
const STATE_WORDS := {"sound": "items.item_card.in_good_order", "worn": "worn", "damaged": "items.item_card.badly_worn", "broken": "items.item_card.broken_a_smith_must_remake_it"}
const EATEN_WORDS: Array[String] = ["items.item_card.eaten.spotted", "items.item_card.eaten.pitted", "items.item_card.eaten.deeply_pitted", "items.item_card.eaten.eaten", "items.item_card.eaten.eaten_through"]      # by corrosion step
const BY_HAND := {"sew": "items.item_card.sewn_by_hand", "carve": "items.item_card.carved_by_hand", "lace": "items.item_card.laced_by_hand", "knap": "items.item_card.knapped_from_the_stone", "grind": "items.item_card.ground_on_a_wheel", "tan": "items.item_card.tanned_and_shaped"}
const BAND_WORDS := {"crude": "items.item_card.rough_work", "common": "items.item_card.plain_work", "fine": "items.item_card.fine_work", "masterwork": "items.item_card.a_masters_work"}


## opts: {rival: ItemModel (what is worn in its place), count, price: String, why: String (the price in a line), note: String, slot: int}
static func fill(box: VBoxContainer, it: ItemModel, opts: Dictionary = {}) -> void:
	var slot := int(opts.get("slot", 0))
	var top: VBoxContainer = opts.get("head", box)      # the name and the price may stand beside a picture
	var head := Page.line(GearCatalog.title(it) + (" (%d)" % int(opts["count"]) if int(opts.get("count", 1)) > 1 else ""), "HeadingLabel")
	head.name = "CardItemTitle"
	top.add_child(head)
	top.add_child(Page.line(kind_line(it), "SubtitleLabel"))
	if String(opts.get("price", "")) != "":
		top.add_child(Page.line(String(opts["price"])))
	if String(opts.get("why", "")) != "":
		top.add_child(Page.line(String(opts["why"]), "SubtitleLabel"))
	if top == box and not GearCatalog.stat_rows(it).is_empty():
		box.add_child(HSeparator.new())
	var rival: ItemModel = opts.get("rival", null)
	var other := {}
	if rival != null and rival != it and GearCatalog.kind(rival) == GearCatalog.kind(it):
		for r: Dictionary in GearCatalog.stat_rows(rival):
			other[String(r["key"])] = r
	if not other.is_empty():                              # first what he wants to know: better or worse than his own, and in what
		for w: String in against_lines(it, rival):
			box.add_child(Page.line(w))
	elif bool(opts.get("bare", false)):
		box.add_child(Page.line(ScreenWords.w("items.item_card.nothing_there"), "SubtitleLabel"))
	var grid := GridContainer.new()
	grid.name = "CardStats"
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 14)
	grid.add_theme_constant_override(&"v_separation", 1)
	box.add_child(grid)
	var share := TableRules.food_share(opts.get("ledger", null), it, (opts["ledger"] as ItemLedger).now_tick()) if opts.get("ledger", null) != null else 1.0
	for r: Dictionary in GearCatalog.stat_rows(it):
		if String(r["key"]) == "food" and share < 1.0:      # cloud W: what a dish still gives after its days in the pack
			if share <= 0.0:
				continue
			r["value"] = float(r["value"]) * share
			r["text"] = ScreenWords.w("items.stat.food.value", {"n": "%.0f" % float(r["value"])})
		grid.add_child(_cell(String(r["label"]), true))
		grid.add_child(_cell(String(r["text"]), false))
	for w: String in TableRules.card_lines(opts.get("ledger", null), it):      # cloud W: how a dish keeps, what it does
		box.add_child(Page.line(w))
	for w: String in warnings(it):
		box.add_child(Page.line(w, "SectionLabel"))
	if String(opts.get("note", "")) != "":
		box.add_child(Page.line(String(opts["note"])))
	for w: String in story(it, slot):
		box.add_child(Page.line(w, "SubtitleLabel"))


## How it was made, as a person would say it: "sew at forge" is a record's shorthand.
static func work_words(s: String) -> String:
	var line := s.strip_edges()
	for m: String in BY_HAND:
		if line.begins_with(m + " at "):
			return ScreenWords.said(BY_HAND[m])
	return line.substr(0, 1).to_upper() + line.substr(1)


static var planted_wide := false      # tests only: as it was


static func _cell(text: String, grow: bool) -> Label:
	var l := Label.new()
	l.text = text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL if grow else Control.SIZE_SHRINK_END
	if grow and not planted_wide:         # the words give way, not the page: a card as wide as its longest line pushed the list beside it about
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(84, 0)
		l.ready.connect(_whole_words.bind(l))
	if not grow:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


## Its words wrap between words and never inside one: with the largest letters "Damage" was wider than its column.
static func _whole_words(l: Label) -> void:
	var f := l.get_theme_font(&"font")
	var px := l.get_theme_font_size(&"font_size")
	for w: String in l.text.split(" ", false):
		l.custom_minimum_size.x = maxf(l.custom_minimum_size.x, ceilf(f.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + 1.0)


## The thing set against the one he has in its place, in words: "Beside your steel arming sword:", "▲ Better: hits harder, reaches farther.",
## "▼ Worse: slower." A difference nobody would feel is none.
static func against_lines(it: ItemModel, rival: ItemModel) -> Array[String]:
	var other := {}
	for o: Dictionary in GearCatalog.stat_rows(rival):
		other[String(o["key"])] = o
	var good: Array[String] = []
	var ill: Array[String] = []
	for r: Dictionary in GearCatalog.stat_rows(it):
		var o: Dictionary = other.get(String(r["key"]), {})
		if o.is_empty():
			continue
		var d := (float(r["value"]) - float(o["value"])) * float(r["better"])
		if absf(d) < 0.05 * maxf(0.2, absf(float(o["value"]))):
			continue
		(good if d > 0.0 else ill).append(ScreenWords.w("items.stat.%s.%s" % [r["side"], "more" if d > 0.0 else "less"]))
	var name := GearCatalog.plain(rival)
	name = name.left(1).to_lower() + name.substr(1) if rival.custom_name == "" else name
	if good.is_empty() and ill.is_empty():
		return [ScreenWords.w("items.item_card.as_good", {"name": name})]
	var out: Array[String] = [ScreenWords.w("items.item_card.beside_your", {"name": name})]
	if not good.is_empty():
		out.append(ScreenWords.w("items.item_card.better", {"how": ", ".join(good)}))
	if not ill.is_empty():
		out.append(ScreenWords.w("items.item_card.worse", {"how": ", ".join(ill)}))
	return out


static func kind_line(it: ItemModel) -> String:
	if it.has_meta(&"about"):            # goods and papers say what they are good for
		return String(it.get_meta(&"about"))
	var k := GearCatalog.kind(it)
	var out := String((GearCatalog.doc()["words"]["kinds"] as Dictionary).get(String(k), ""))
	if k == &"weapon":
		out = ScreenWords.w("items.item_card.two_handed_weapon") if GearCatalog.hands_of(it) >= 2 else ScreenWords.w("items.item_card.one_handed_weapon")
		if GearCatalog.is_focus(it):
			out = ScreenWords.w("items.item_card.staff_for_spells")
	if k in [&"weapon", &"shield", &"armour"]:  # theme-lint: ok (item kind token)
		out += ", " + ScreenWords.w(BAND_WORDS[GearCatalog.band(it)])
	return out


static func warnings(it: ItemModel) -> Array[String]:
	var out: Array[String] = []
	var st := String(it.condition.get("state", "sound"))
	if st != "sound":
		out.append(ScreenWords.w(STATE_WORDS.get(st, st)).capitalize() if st != "broken" else ScreenWords.w("items.item_card.broken_a_smith_must_remake_it_2"))
	if it.condition.has(MendRules.PATCHED):
		out.append(MendRules.word("patched"))
	var eaten := int(it.condition.get("corrosion_steps", 0))       # cloud DB (P42): what an ooze has done to it
	if eaten > 0:
		out.append(ScreenWords.w("items.item_card.a_smith_can_clean_it", {"eaten": ScreenWords.w(EATEN_WORDS[clampi(eaten, 1, EATEN_WORDS.size()) - 1]), "material": String(it.condition.get("corrosion_material", "rust"))}))
	if it.craft_spec.has(ValleyGear.LOAN_KEY):
		out.append(GearCatalog.word("borrowed") % String(it.craft_spec[ValleyGear.LOAN_KEY]))
	if it.is_stolen():
		out.append(ScreenWords.w("items.item_card.anothers_honest_traders_refuse"))
	if it.promoted:
		out.append(ScreenWords.w("items.item_card.named_in_the_chronicle"))
	for q: String in it.quirks:
		out.append(Page.plain_name(q))
	return out


static func story(it: ItemModel, slot: int) -> Array[String]:
	var out: Array[String] = []
	if it.maker_name != "" and it.maker_name != "unknown":
		out.append(ScreenWords.w("items.item_card.made_by_year", {"humanize": PlayerWords.humanize(it.maker_name, slot), "crafted_year": int(it.crafted_year)}))
	if it.process_summary.strip_edges() != "":
		out.append(work_words(it.process_summary))
	for i in range(maxi(0, it.history.size() - 2), it.history.size()):
		var ev: Dictionary = it.history[i]
		if String(ev.get("kind", "")) in ["forged", "quenched"]:
			continue
		out.append(ScreenWords.w("items.item_card.year", {"year": int(ev.get("year", it.crafted_year)), "details": InventoryScreen.provenance_words(PlayerWords.humanize(String(ev.get("details", "")), slot))}))
	return out
