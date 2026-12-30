class_name SiteReadings
extends RefCounted
## What is cut in stone or written down below ground, to be read in peace and found again (owner, 29 December: "read random things in
## different rooms", "very hard to see").
##   page   a text he reads opens on a page under the place's name, which he closes himself; in a fight it is said in passing, as ever
##   kept   whatever he has read stands in the journal under the place's name, riddle by riddle, open or solved
## The words are never saved: the save knows what he read (SiteDungeonSave clues_read), the place's plan says it again. A reference
## nobody here knows is passed over.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const PAGE_CHARS := 420                  # what the card shows on the smallest frame without a scroll; a longer text is turned

static var planted_one_page := false     # tests: a long text on one page
static var planted_deaf := false         # tests: a hurt leaves the page open


## The texts he has read in the place of `plan`: [{riddle ("" for lore), solved, text, parts}], those of one riddle together. `parts`: the
## same words by the room they were read in, [{at (the room's name), text}].
static func texts(plan: Dictionary, read: Array, solved: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if read.is_empty() or plan.is_empty():
		return out
	var s := SiteLive.site(plan)
	for pz: Dictionary in (s.puzzles as Dictionary).get("puzzles", []):
		var pid := String(pz.id)
		var parts: Array[Dictionary] = []
		var clues: Array = pz.get("clues", [])
		if read.has(pid + "/sign"):
			_put(parts, plan, String(pz.room), SitePuzzles.line(String((pz.text as Dictionary).intro), (pz.text as Dictionary).get("args", {})))
		for i in clues.size():
			var c: Dictionary = clues[i]
			var here := String(c.room) == String(pz.room)
			if not String(c.key).ends_with(".key") and (read.has("%s/clue%d" % [pid, i]) or read.has(SiteLive.far_ref(pz, String(c.room))) or here and read.has(pid + "/sign")):
				_put(parts, plan, String(c.room), SitePuzzles.clue_line(plan, c))
		if not parts.is_empty():
			out.append(_row(pid, solved.has(pid), parts))
	for list: String in ["clues", "lore"]:
		for c: Dictionary in (s.secrets as Dictionary).get(list, []):
			if read.has(String(c.id)) and String(c.get("text", "")) != "":
				var parts: Array[Dictionary] = []
				_put(parts, plan, String(c.get("room", "")), String(c.text))
				out.append(_row("", false, parts))
	return out


## `text`, read in room `room`, under that room's name: beside what else was read there.
static func _put(parts: Array[Dictionary], plan: Dictionary, room: String, text: String) -> void:
	for p: Dictionary in parts:
		if String(p.room) == room:
			p.text = "%s\n%s" % [p.text, text]
			return
	var at := SiteDungeonStory.room_label(plan, room) if room != "" else ""
	parts.append({"room": room, "at": at.left(1).to_upper() + at.substr(1), "text": text})      # ("the walk of pillars", at the head of a line)


static func _row(riddle: String, solved: bool, parts: Array[Dictionary]) -> Dictionary:
	return {"riddle": riddle, "solved": solved, "parts": parts, "text": "\n".join(parts.map(func(p: Dictionary) -> String: return String(p.text)))}


## The journal's rows: [{site_id, title, texts, lord}] of every place where he has read something, or fought its lord, by name. `lord`: what
## he has learnt of that one's strokes, {name, parts}, or {}.
static func places(session: Object, who: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var save := ValleySiteDungeons.save_of(session)
	if save == null:
		return out
	var roster: Variant = session.call(&"ensure_site_dungeon_roster")
	if not (roster is Dictionary):
		return out
	for sid: String in save.site_ids():
		var plan: Dictionary = ((roster as Dictionary).get("plans_by_site_id", {}) as Dictionary).get(sid, {})
		var near: Dictionary = ((roster as Dictionary).get("near_by_site_id", {}) as Dictionary).get(sid, {})
		if plan.is_empty():                         # the barrow every journey has stands on no roster
			plan = DbBarrow.plan_in(session, sid)
			near = DbBarrow.near_in(session) if not plan.is_empty() else near
		var rows := texts(plan, save.slot_state(who, sid).get("clues_read", []), save.site_state(sid).get("puzzles_solved", []))
		var lord := BossLessons.learnt(plan, near, save, who, sid)
		if not rows.is_empty() or not lord.is_empty():
			out.append({"site_id": sid, "title": SiteDungeonStory.title_name(plan, near), "texts": rows, "lord": lord})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.title) < String(b.title) if a.title != b.title else String(a.site_id) < String(b.site_id))
	return out


## `text` in pages, cut between sentences.
static func pages(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var page := ""
	for part: String in (PackedStringArray([text]) if planted_one_page else text.replace("\n", " \n").replace(". ", ".\u0001").replace("? ", "?\u0001").replace("! ", "!\u0001").split("\u0001", false)):
		if page != "" and page.length() + part.length() + 1 > PAGE_CHARS:
			out.append(page.strip_edges())
			page = ""
		page += ("" if page == "" else " ") + part
	if page.strip_edges() != "":
		out.append(page.strip_edges())
	return out


# ------------------------------------------------------------------ the page

var _card: InteractionCardPresenter
var _pages := PackedStringArray()
var _title := ""
var _at := 0
var _health := 0.0


## Whether thing `id` of slot `slot` is something to be read (a riddle's sign or stone, a note), not worked.
static func is_text(st: SitePuzzleStage, id: String) -> bool:
	if id.begins_with("h|"):
		var piece := id.get_slice("/", 1)
		return st != null and (piece == "sign" or piece.begins_with("clue"))
	return id.get_slice(":", 0) in ["s|clue", "s|lore", "clue", "lore"]


## Opens `text` under the place's name. False (and nothing opened) in a fight or when another page is in the way: then it is said in passing.
func open(lv: LivingValley, title: String, text: String) -> bool:
	if text.strip_edges() == "" or lv.is_in_fight() or lv.hud_orchestrator == null:
		return false
	_title = title
	_pages = pages(text)
	_at = 0
	_health = _hp(lv)
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "ReadingPagePresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice)
	_card.bind(lv.hud_orchestrator, lv.local_slot)
	return bool(_show().get("ok", false))


func _show() -> Dictionary:
	var choices: Array = []
	if _at < _pages.size() - 1:
		choices.append({"id": "turn", "text": ScreenWords.w("valley.reading.turn"), "enabled": true, "hint": ""})
	choices.append({"id": "close", "text": ScreenWords.w("valley.reading.close"), "enabled": true, "hint": ""})
	return _card.present({"title": _title, "subtitle": ScreenWords.w("valley.reading.page_of", {"n": _at + 1, "of": _pages.size()}) if _pages.size() > 1 else "",
		"body": _pages[_at], "show_hints": false, "show_close": _pages.size() > 1, "realm_material": "manuscript", "choices": choices})


func _on_choice(id: String) -> void:
	if id == "turn" and _at < _pages.size() - 1:
		_at += 1
		_show()
	else:
		close()


func close() -> void:
	if is_open():
		_card.dismiss()


func is_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


static func _hp(lv: LivingValley) -> float:
	return float(lv.player_actor.vitals.hp) if lv.player_actor != null and lv.player_actor.vitals != null else 0.0


## Four times a second below ground: a hurt (a dart, a fall of stone) shuts the page.
func tick(lv: LivingValley) -> void:
	var health := _hp(lv)
	if is_open() and health < _health - 0.01 and not planted_deaf:
		close()
	_health = health


## He used thing `id` of slot `slot` and it said `text`: opened as a page when it is something to read, and what stands on a riddle's
## own sign is remembered as its stones are. False: say it in passing.
func used(lv: LivingValley, slot: int, id: String, text: String) -> bool:
	var sd := lv.world.site_dungeons
	if not is_text(sd.puzzle_stage(slot), id):
		return false
	if id.begins_with("h|") and id.ends_with("/sign"):
		lv.session.submit_sim_command(lv.local_slot, &"site_dungeon_progress", {site_id = String(sd.state(slot).site_id), action = "read_clue", arg = id.trim_prefix("h|")})
	return open(lv, String(sd.banner(slot, sd.room_at(slot, lv.player_actor.global_position), lv.local_slot).get("title", "")), text)
