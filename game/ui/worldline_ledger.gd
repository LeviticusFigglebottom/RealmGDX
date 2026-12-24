class_name WorldlineLedger
extends PanelContainer
## The player's Worldline (GAME_PLAN 4.2: "The Worldline view marks events whose causal chain reaches one of your
## deeds"): a live, read-only page over the journey's own Chronicle. It is the player surface; the two-world
## divergence viewer (`WorldlineView.run_scenario`) stays a developer tool for debug builds.
##
## - Reads the live Chronicle only (`events_since`, `view().worldline(id)`, `view().why(id)`), never runs a second
##   world, so it costs one scan of the newest `scan_limit` events when it opens.
## - Lists the player's deeds (ValleySession.deed_history, per `player_slot`) and then what followed: every recent
##   event the Chronicle traces back to them, newest first, each with the first links of its "why" chain.
## - Parchment page in the ChronicleBook's inks (contrast >= 4.5:1), upright text, no raw keys, no player singletons.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _ChronicleBook = preload("res://ui/chronicle_book.gd")
const HubPage := preload("res://ui/screens/hub_page.gd")
const _ChronicleFormat = preload("res://core/chronicle_format.gd")

const DEFAULT_SCAN_LIMIT := 3000
const DEFAULT_MAX_EVENTS := 24
const WHY_LINES := 2

const DEED_LINES := {
	"burn_granary": "worldline.you_put_the_granary_to_the",
	"deliver_grain": "worldline.you_brought_grain_to_the_hungry",
	"kill_bandit_captain": "worldline.you_slew_the_bandit_captain",
	"raid_caravan": "worldline.you_fell_upon_a_caravan_on_the",
	"escort_caravan": "worldline.you_saw_a_caravan_safely_to",
}

const INK := Color("#2a190d")
const INK_SOFT := Color("#4e3822")
const INK_RED := Color("#7c2418")

var report: Dictionary = {}
var _ui_built := false
var _body: VBoxContainer


func _ready() -> void:
	_ensure_ui()
	if not report.is_empty():
		_render()


## Builds the page data for `player_slot` from the live session. Pure read; safe to call headless.
static func build_live_report(session: ValleySession, player_slot: int = 0, scan_limit: int = DEFAULT_SCAN_LIMIT, max_events: int = DEFAULT_MAX_EVENTS) -> Dictionary:
	var out := {"ok": false, "deeds": [], "events": [], "scanned": 0, "player_slot": player_slot}
	if session == null or session.chronicle == null:
		return out
	var ch: Object = session.chronicle
	var us0 := Time.get_ticks_usec()
	var names := {}
	for s in ch.call(&"get_settlements"):
		if s is Dictionary:
			names[int((s as Dictionary)["id"])] = String((s as Dictionary).get("name", ""))
	var deeds: Array[Dictionary] = []
	for d: Dictionary in session.deed_history:
		if int(d.get("player_slot", -1)) != player_slot:
			continue
		var kind := String(d.get("deed", ""))
		var tick := int(d.get("tick", 0))
		deeds.append({
			"deed": kind,
			"line": ScreenWords.w(DEED_LINES.get(kind, kind.replace("_", " ").capitalize())),
			"place_name": String(names.get(int(d.get("settlement_id", 0)), session.settlement_name(int(d.get("settlement_id", 0))))),
			"tick": tick,
			"date": _ChronicleFormat.format_date_short(tick),
			"followed": int(d.get("worldline_count", 0)),
			# cloud M part 4: what the deed did, in the Chronicle's numbers, by surface (ValleyDeedConsequences).
			"effects": ValleyDeedConsequences.effects_now(session, d, player_slot),
		})
	deeds.reverse()
	var events: Array[Dictionary] = []
	var total := int(ch.call(&"event_count"))
	var start := maxi(0, total - maxi(1, scan_limit))
	var view: Object = ch.call(&"view")
	if not deeds.is_empty():
		var evs: Array = ch.call(&"events_since", start, 0.0, false)
		for i in range(evs.size() - 1, -1, -1):
			if events.size() >= max_events:
				break
			var ev_v: Variant = evs[i]
			if not (ev_v is Dictionary):
				continue
			var ev: Dictionary = ev_v
			var eid := int(ev.get("id", 0))
			if not bool(view.call(&"worldline", eid)):
				continue
			var dec: Dictionary = _ChronicleBook._decorate_event(ev, view, names, true)
			var why: Array = dec.get("why", [])
			# The first why line is the event itself; the chain starts at the next one.
			var chain: Array[String] = []
			for j in range(1, mini(why.size(), 1 + WHY_LINES)):
				chain.append(String(why[j]))
			events.append({
				"id": eid,
				"tick": int(dec.get("tick", 0)),
				"date": String(dec.get("date", "")),
				"place_name": String(dec.get("place_name", "")),
				"text": String(dec.get("body", "")),
				"why": chain,
			})
	out["ok"] = true
	out["deeds"] = deeds
	out["events"] = events
	out["scanned"] = total - start
	out["date"] = String(ch.call(&"get_date"))
	out["tick"] = int(ch.call(&"get_tick"))
	out["build_usec"] = Time.get_ticks_usec() - us0
	return out


## The player's text size (accessibility.text_size): the page is written again in it.
var text_scale := 1.0


func set_text_scale(v: float) -> void:
	if is_equal_approx(v, text_scale):
		return
	text_scale = v
	_render()


func _px(base: int) -> int:
	return roundi(base * text_scale)


func display_report(p_report: Dictionary) -> void:
	report = p_report
	if is_inside_tree():
		_ensure_ui()
		_render()


## Plain text of the page, for headless checks and screen readers.
static func export_plain_text(p_report: Dictionary) -> String:
	var lines: PackedStringArray = []
	var deeds: Array = p_report.get("deeds", [])
	if deeds.is_empty():
		lines.append(empty_line())
		return "\n".join(lines)
	lines.append(ScreenWords.w("worldline.your_deeds"))
	for d: Dictionary in deeds:
		lines.append("%s, %s (%s)" % [String(d["line"]), String(d["place_name"]), String(d["date"])])
		for fx: Dictionary in d.get("effects", []):
			lines.append("    " + String(fx["text"]))
	lines.append(ScreenWords.w("worldline.what_followed"))
	var evs: Array = p_report.get("events", [])
	if evs.is_empty():
		lines.append(quiet_line())
	for e: Dictionary in evs:
		lines.append("%s  %s%s" % [String(e["date"]), String(e["text"]), (" (%s)" % String(e["place_name"])) if String(e["place_name"]) != "" else ""])
		for w: String in e.get("why", []):
			lines.append("    because: " + w)
	return "\n".join(lines)


static func empty_line() -> String:
	return ScreenWords.w("worldline.nothing_you_have_done_has")


static func quiet_line() -> String:
	return ScreenWords.w("worldline.no_ripple_has_reached_the")


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	# The page is this PanelContainer itself, so its height follows the text and the window's scroll can reach it all.
	var sb := StyleBoxEmpty.new()          # the window's vellum is the page; a second flat sheet on it read as a web card
	sb.set_content_margin_all(12)
	add_theme_stylebox_override(&"panel", sb)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override(&"separation", 8)
	add_child(_body)


func _render() -> void:
	if not _ui_built:
		return
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var deeds: Array = report.get("deeds", [])
	if deeds.is_empty():
		var said := Label.new()
		said.text = empty_line()
		_body.add_child(HubPage.empty_state(said))
		return
	_body.add_child(_ChronicleBook._ink_label(ScreenWords.w("worldline.your_deeds"), _px(19), INK))
	for d: Dictionary in deeds:
		_body.add_child(_ChronicleBook._ink_label("%s, at %s. %s" % [String(d["line"]), String(d["place_name"]), String(d["date"])], _px(17), INK, true))
		for fx: Dictionary in d.get("effects", []):
			_body.add_child(_ChronicleBook._ink_label("    " + String(fx["text"]), _px(15), INK_SOFT, true))
	_body.add_child(HSeparator.new())
	_body.add_child(_ChronicleBook._ink_label(ScreenWords.w("worldline.what_followed"), _px(19), INK))
	var evs: Array = report.get("events", [])
	if evs.is_empty():
		_body.add_child(_ChronicleBook._ink_label(quiet_line(), _px(17), INK_SOFT, true))
	for e: Dictionary in evs:
		var card := _ChronicleBook._parchment_card(Color("#fcf0cb"), INK_RED)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override(&"separation", 3)
		card.add_child(vb)
		var place := String(e.get("place_name", ""))
		vb.add_child(_ChronicleBook._ink_label("%s%s" % [String(e["date"]), ("  ·  " + place) if place != "" else ""], _px(15), INK_RED, true))
		vb.add_child(_ChronicleBook._ink_label(String(e["text"]), _px(17), INK, true))
		for w: String in e.get("why", []):
			vb.add_child(_ChronicleBook._ink_label("because " + w, _px(15), INK_SOFT, true))
		_body.add_child(card)
