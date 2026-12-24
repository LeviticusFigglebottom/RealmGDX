class_name ItemCard
extends RefCounted
## Items lane: the maker's tag as every page writes it: what the thing is, what it does set against what is worn in its
## place (a word and an arrow, never colour alone), what shape it is in, and where it came from. Fills a VBoxContainer;
## holds nothing.

const Page := preload("res://ui/screens/hub_page.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")
const STATE_WORDS := {"sound": "in good order", "worn": "worn", "damaged": "badly worn", "broken": "broken: a smith must remake it"}
const EATEN_WORDS: Array[String] = ["Spotted", "Pitted", "Deeply pitted", "Eaten", "Eaten through"]      # by corrosion step
const BY_HAND := {"sew": "Sewn by hand", "carve": "Carved by hand", "lace": "Laced by hand", "knap": "Knapped from the stone", "grind": "Ground on a wheel", "tan": "Tanned and shaped"}
const BAND_WORDS := {"crude": "rough work", "common": "plain work", "fine": "fine work", "masterwork": "a master's work"}


## opts: {rival: ItemModel (what is worn in its place), count, price: String, note: String, slot: int}
static func fill(box: VBoxContainer, it: ItemModel, opts: Dictionary = {}) -> void:
	var slot := int(opts.get("slot", 0))
	var head := Page.line(GearCatalog.title(it) + (" (%d)" % int(opts["count"]) if int(opts.get("count", 1)) > 1 else ""), "HeadingLabel")
	head.name = "CardItemTitle"
	box.add_child(head)
	box.add_child(Page.line(kind_line(it), "SubtitleLabel"))
	if String(opts.get("price", "")) != "":
		box.add_child(Page.line(String(opts["price"])))
	box.add_child(HSeparator.new())
	var rival: ItemModel = opts.get("rival", null)
	var other := {}
	if rival != null and rival != it and GearCatalog.kind(rival) == GearCatalog.kind(it):
		for r: Dictionary in GearCatalog.stat_rows(rival):
			other[String(r["key"])] = r
	var grid := GridContainer.new()
	grid.name = "CardStats"
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 14)
	grid.add_theme_constant_override(&"v_separation", 1)
	box.add_child(grid)
	var share := TableRules.food_share(opts.get("ledger", null), it, (opts["ledger"] as ItemLedger).now_tick()) if opts.get("ledger", null) != null else 1.0
	for r: Dictionary in GearCatalog.stat_rows(it):
		if String(r["key"]) == "food" and share < 1.0:      # cloud W: what a dish still gives after its days in the pack
			if share <= 0.0:
				continue
			r["value"] = float(r["value"]) * share
			r["text"] = "%.0f" % float(r["value"])
		grid.add_child(_cell(String(r["label"]), true))
		grid.add_child(_cell(String(r["text"]), false))
		grid.add_child(_cell(_against(r, other.get(String(r["key"]), {})), false, true))
	if not other.is_empty():
		box.add_child(Page.line("Set against your %s." % rival.display_name, "SubtitleLabel"))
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
			return BY_HAND[m]
	return line.substr(0, 1).to_upper() + line.substr(1)


static func _cell(text: String, grow: bool, small := false) -> Label:
	var l := Label.new()
	l.text = text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL if grow else Control.SIZE_SHRINK_END
	if small:
		l.theme_type_variation = &"SubtitleLabel"
		l.custom_minimum_size = Vector2(64, 0)
	elif not grow:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


static func _against(r: Dictionary, o: Dictionary) -> String:
	if o.is_empty():
		return ""
	var d := float(r["value"]) - float(o["value"])
	if absf(d) < 0.05 * maxf(0.2, absf(float(o["value"]))):
		return "same"
	var better := d * float(r["better"]) > 0.0
	return "%s %s" % ["▲" if d > 0.0 else "▼", "better" if better else "worse"]


static func kind_line(it: ItemModel) -> String:
	var k := GearCatalog.kind(it)
	var out := String((GearCatalog.doc()["words"]["kinds"] as Dictionary).get(String(k), ""))
	if k == &"weapon":
		out = "Two-handed weapon" if GearCatalog.hands_of(it) >= 2 else "One-handed weapon"
		if GearCatalog.is_focus(it):
			out = "Staff for spells"
	if k in [&"weapon", &"shield", &"armour"]:  # theme-lint: ok (item kind token)
		out += ", " + String(BAND_WORDS[GearCatalog.band(it)])
	return out


static func warnings(it: ItemModel) -> Array[String]:
	var out: Array[String] = []
	var st := String(it.condition.get("state", "sound"))
	if st != "sound":
		out.append(String(STATE_WORDS.get(st, st)).capitalize() if st != "broken" else "Broken: a smith must remake it")
	if it.condition.has(MendRules.PATCHED):
		out.append(MendRules.word("patched"))
	var eaten := int(it.condition.get("corrosion_steps", 0))       # cloud DB (P42): what an ooze has done to it
	if eaten > 0:
		out.append("%s with %s: a smith can clean it" % [EATEN_WORDS[clampi(eaten, 1, EATEN_WORDS.size()) - 1], String(it.condition.get("corrosion_material", "rust"))])
	if it.craft_spec.has(ValleyGear.LOAN_KEY):
		out.append(GearCatalog.word("borrowed") % String(it.craft_spec[ValleyGear.LOAN_KEY]))
	if it.is_stolen():
		out.append("Another's: honest traders refuse it")
	if it.promoted:
		out.append("Named in the chronicle")
	for q: String in it.quirks:
		out.append(Page.plain_name(q))
	return out


static func story(it: ItemModel, slot: int) -> Array[String]:
	var out: Array[String] = []
	if it.maker_name != "" and it.maker_name != "unknown":
		out.append("Made by %s, year\u00a0%d" % [PlayerWords.humanize(it.maker_name, slot), it.crafted_year])
	if it.process_summary.strip_edges() != "":
		out.append(work_words(it.process_summary))
	for i in range(maxi(0, it.history.size() - 2), it.history.size()):
		var ev: Dictionary = it.history[i]
		if String(ev.get("kind", "")) in ["forged", "quenched"]:
			continue
		out.append("Year %d: %s" % [int(ev.get("year", it.crafted_year)), InventoryScreen.provenance_words(PlayerWords.humanize(String(ev.get("details", "")), slot))])
	return out
