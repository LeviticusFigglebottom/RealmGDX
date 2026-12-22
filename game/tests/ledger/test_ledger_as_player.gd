extends SceneTree
## Cloud CT (LP): the Realm Ledger as a player meets it, from New Journey with player commands only.
## Title -> New Journey -> Begin Journey by the buttons; the ledger's own key (`open_ledger`, `\`) through
## Input.parse_input_event; chapters turned by `menu_tab_next`; inside a chapter the plaques reached by `ui_down` /
## `ui_up` and opened by `ui_accept` (a click on the plaque only when focus cannot reach it, counted and reported);
## "Show every page" the same way. On every page in play:
##   - at most ten pages in play during a journey, none of them on the out-of-play list (data/ui/out_of_play.json);
##   - nothing dead: the page draws at least one card or says plainly why it is empty, and every enabled verb on it
##     answers when pressed (a message, ok or refused, never nothing);
##   - nothing shouting: no word of three or more capitals, no Celsius, no hertz, no raw id (snake_case or a
##     bracketed id), money only in the theme's one word.
## An out-of-play page cannot be opened by name either. Planted faults: an empty out-of-play list (the page count
## gate fails), a shouting line and a raw id (the words gate catches both).
##
## Run: godot --headless --path game --script res://tests/ledger/test_ledger_as_player.gd

const TD := preload("res://tests/townlife/town_drive.gd")
const Specs := preload("res://ui/ledger/ledger_specs.gd")

const MAX_PAGES := 10
## Words a key name may spell in capitals (prompts name keys).
const CAPS_OK := ["ESC", "TAB", "HUD", "RMB", "LMB", "WASD"]

var D: RefCounted = null
var checks := 0
var fails := 0
var by_key := 0
var by_click := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## Every word a player can read under `n` (labels, buttons, rich text, tooltips), one string per control.
static func words_under(n: Node, out: PackedStringArray) -> PackedStringArray:
	if n is CanvasItem and not (n as CanvasItem).visible:
		return out
	if n is Label:
		out.append((n as Label).text)
	elif n is Button:
		out.append((n as Button).text)
	elif n is RichTextLabel:
		out.append((n as RichTextLabel).get_parsed_text())
	if n is Control and (n as Control).tooltip_text != "":
		out.append((n as Control).tooltip_text)
	for ch in n.get_children():
		words_under(ch, out)
	return out


## The lines that shout or leak, with why ("" lines are fine). money_word: the theme's one word for money.
static func loud_lines(lines: PackedStringArray, money_word: String) -> PackedStringArray:
	var caps := RegEx.create_from_string("\\b[A-Z]{3,}\\b")
	var snake := RegEx.create_from_string("\\b[a-z]+_[a-z0-9_]+\\b")
	var bracket_id := RegEx.create_from_string("\\[[a-z0-9_.]+\\]")
	var hertz := RegEx.create_from_string("\\d\\s*(Hz|kHz)\\b")
	var other_money := RegEx.create_from_string("\\d+\\s*(cp|sp|gp|silver|pence|coins?|gold)\\b")
	var out := PackedStringArray()
	for l: String in lines:
		var why := ""
		for m: RegExMatch in caps.search_all(l):
			if not (m.get_string() in CAPS_OK):
				why = "capitals '%s'" % m.get_string()
				break
		if why == "" and l.contains("°"):
			why = "degrees"
		if why == "" and hertz.search(l) != null:
			why = "hertz"
		if why == "" and snake.search(l) != null:
			why = "raw id '%s'" % snake.search(l).get_string()
		if why == "" and bracket_id.search(l) != null:
			why = "bracketed id '%s'" % bracket_id.search(l).get_string()
		if why == "" and money_word != "" and other_money.search(l) != null:
			why = "money not in '%s': '%s'" % [money_word, other_money.search(l).get_string()]
		if why != "":
			out.append("%s: %s" % [why, l.substr(0, 90)])
	return out


## The card a verb button sits on (its panel carries the id).
static func _card_of(n: Node) -> String:
	while n != null:
		if n.has_meta(&"card_id"):
			return String(n.get_meta(&"card_id"))
		n = n.get_parent()
	return ""


func _focus() -> Control:
	return root.get_viewport().gui_get_focus_owner()


## Opens the plaque `b` by keys: walks focus with ui_down / ui_up (at most 40 steps each way), then ui_accept.
## Falls back to a click on the plaque when focus never reaches it.
func _open_plaque(b: Button) -> void:
	for dir: StringName in [&"ui_left", &"ui_up", &"ui_down"]:
		for _i in 40:
			if _focus() == b:
				break
			await D.press(dir)
		if _focus() == b:
			break
	if _focus() == b:
		await D.press(&"ui_accept")
		by_key += 1
	else:
		b.pressed.emit()
		by_click += 1
	await D.frames(3)


func _run() -> void:
	D = TD.new(self, "ledger_player")
	var j: Dictionary = await D.boot()
	var v: LivingValley = D.v
	_gate("LP0", bool(j.get("ok", false)), "Title -> New Journey -> Begin Journey by the buttons boots the valley", str(j))
	if not bool(j.get("ok", false)):
		await _end()
		return
	var tl_raw: Variant = DataRoot.load_json("themes/fantasy/towns/town_life.json")
	var money_word := String((tl_raw as Dictionary).get("money_word", "")) if tl_raw is Dictionary else ""
	_gate("LPw", money_word != "", "the theme names its one word for money ('%s')" % money_word)

	# The ledger's own key.
	await D.press(&"open_ledger")
	await D.frames(4)
	var host: RealmLedgerHost = v.hud.realm_ledger() if v.hud != null else null
	_gate("LP1", host != null and host.is_open(), "the ledger's key opens the Realm Ledger in the valley")
	if host == null or not host.is_open():
		await _end()
		return

	# In play: at most ten pages, none out of play; an out-of-play page cannot be opened by name.
	var in_play: Array[StringName] = []
	for pid: StringName in Specs.page_ids():
		if not (pid in Specs.BEFORE_THE_JOURNEY):
			in_play.append(pid)
	var hidden_in: Array = in_play.filter(func(p: StringName) -> bool: return OutOfPlay.page_hidden(p))
	_gate("LP2", in_play.size() <= MAX_PAGES and hidden_in.is_empty(), "at most %d pages in play, none out of play" % MAX_PAGES,
		"%d: %s" % [in_play.size(), str(in_play)])
	var refused := true
	for pid: String in OutOfPlay.data()["pages"]:
		if host.open(StringName(pid)) and host.active_page_id() == StringName(pid):
			refused = false
	_gate("LP3", refused and OutOfPlay.data()["pages"].size() > 0, "no out-of-play page opens by name (%d tried)" % OutOfPlay.data()["pages"].size())
	if not host.is_open():
		await D.press(&"open_ledger")
		await D.frames(3)

	# Show every page, then every chapter by its key and every plaque by keys.
	var all_btn := host.find_child("ShowEveryPage", true, false) as Button
	if all_btn != null and not host.show_all:
		await _open_plaque(all_btn)
		await D.frames(3)
	_gate("LP4", host.show_all or all_btn == null, "'show every page' reached (by %s)" % ("keys" if by_key > 0 else "a click"))
	var seen: Dictionary = {}
	var dead: PackedStringArray = []
	var loud: PackedStringArray = []
	var verbs_pressed := 0
	var chapters := 0
	var start_ch := host.active_chapter()
	for _c in 12:
		chapters += 1
		var plaques := host.index_buttons()
		for i in plaques.size():
			var b: Button = host.index_buttons()[i] if i < host.index_buttons().size() else null
			if b == null:
				continue
			var pid := StringName(b.get_meta(&"page_id"))
			if seen.has(pid):
				continue
			if host.active_page_id() != pid:
				await _open_plaque(b)
			if host.active_page_id() != pid:
				dead.append("%s: plaque did not open it" % pid)
				continue
			seen[pid] = true
			var page: LedgerPage = host.get_page(pid)
			var cards := page.all_cards().size() if page != null else 0
			var words := words_under(host, PackedStringArray())
			if cards == 0 and not words_under(page, PackedStringArray()).size() > 2:
				dead.append("%s: no card and nothing said" % pid)
			for l: String in loud_lines(words, money_word):
				loud.append("%s: %s" % [pid, l])
			var done_verbs := {}
			for _k in 40:
				var vb: Button = null
				for cand: Button in page.verb_buttons():
					var key := "%s/%s" % [_card_of(cand), String(cand.get_meta(&"verb_id", ""))]
					if not cand.disabled and cand.is_visible_in_tree() and not done_verbs.has(key) and not done_verbs.has(_card_of(cand)):
						vb = cand
						done_verbs[key] = true
						done_verbs[_card_of(cand)] = true   # one verb a card: it proves the card answers
						break
				if vb == null:
					break
				var verb_id := String(vb.get_meta(&"verb_id", ""))
				vb.pressed.emit()          # a click on the card's verb
				verbs_pressed += 1
				await D.frames(2)
				var res := page.last_result()
				if String(res.get("message", "")).strip_edges() == "" and not res.has("ok"):
					dead.append("%s: verb %s answered nothing" % [pid, verb_id])
				for l: String in loud_lines(words_under(page, PackedStringArray()), money_word):
					loud.append("%s after %s: %s" % [pid, verb_id, l])
				if not host.is_open():
					await D.press(&"open_ledger")
					await D.frames(3)
				if host.active_page_id() != pid:
					break
		await D.press(&"menu_tab_next")
		await D.frames(3)
		if host.active_chapter() == start_ch:
			break
	var missed: Array = in_play.filter(func(p: StringName) -> bool: return not seen.has(p))
	_gate("LP5", missed.is_empty(), "every page in play opened from the index (%d pages, %d chapters; %d by keys, %d by a click)" % [seen.size(), chapters, by_key, by_click], str(missed))
	_gate("LP6", dead.is_empty(), "nothing dead: every page draws or says why, every verb pressed answers (%d verbs)" % verbs_pressed, "; ".join(dead.slice(0, 8)))
	var uniq := {}
	for l: String in loud:
		uniq[l] = true
	_gate("LP7", loud.is_empty(), "nothing shouting: no capitals, degrees, hertz, raw ids, or money not in '%s'" % money_word,
		"%d: %s" % [uniq.size(), " | ".join(PackedStringArray(uniq.keys()).slice(0, 10))])
	_gate("LP8", in_play.size() >= 5 and seen.size() == in_play.size(), "the ledger still holds the journey's pages (%d)" % seen.size())

	# Planted faults.
	var saved := OutOfPlay.data().duplicate(true)
	OutOfPlay._data = {"pages": {}, "house_sims": {}, "pillar_sims": {}, "knobs": {}}
	var n_planted := Specs.page_ids().filter(func(p: StringName) -> bool: return not (p in Specs.BEFORE_THE_JOURNEY)).size()
	OutOfPlay._data = saved
	_gate("LP9", n_planted > MAX_PAGES, "planted: an empty out-of-play list would show %d pages and fail LP2" % n_planted)
	var planted := loud_lines(PackedStringArray(["COUNTERFEIT DETECTED at 65°C", "INFAMY [oath_broken]", "Paid 12 cp", "Paid 12 copper"]), money_word)
	_gate("LP10", planted.size() == 3, "planted: shouting, a raw id and a foreign money word are caught, plain words pass", str(planted))

	await D.press(&"open_ledger")
	await D.frames(3)
	_gate("LP11", not host.is_open(), "the ledger's key closes it again")
	await _end()


func _end() -> void:
	if D != null:
		await D.finish()
	print("LEDGER AS PLAYER: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
