extends SceneTree
## The first day's card stays under 220 du at the usual text size, whatever it holds (it stands over the world he walks in).
##   CH1  the five arrival beats and the five notes
##   CH2  every step of the guided road, for every way to fight and every reason to have come, the start choice, each yard
##        lesson: with the keys as they are named on the longest binding
##   CH3  no card lost its deed: the hint stands in full, the lesson names its key or its straw man, no quotation is left open
##   CH4  the journal keeps the step's full words
##   CH5  planted: the full words on the card are over the limit
##   CH6  a step's words for a town in a dearth: the whole card stands, under the limit
##   godot --headless --path game --script res://ui/tests/test_onboarding_card_height.gd

const LineT := preload("res://quests/orientation/orientation_line.gd")
const LIMIT := 220.0
const DRIVES: Array[String] = ["", "resident", "drive.debt", "drive.kin", "drive.vow", "drive.rival", "drive.heirloom"]
const KEYS := {"interact": "E", "move": "WASD", "block": "right mouse", "attack": "left mouse", "heavy_attack": "hold left mouse", "cast_bolt": "G", "swap_weapon": "Q", "open_journal": "J"}

## A town whose grain is dear, as far as the line reads one.
class _DearTown extends RefCounted:
	class Stalls extends RefCounted:
		var market := {"price_mult_bp": {&"grain": 40000}}
	var surfaces := Stalls.new()


var _failed := 0
var _checks := 0
var ov: OnboardingOverlay


func _initialize() -> void:
	_run.call_deferred()


func _ok(gid: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("  [%s] %s :: %s -- %s" % ["PASS" if cond else "FAIL", gid, what, str(detail)])


func _tall() -> float:
	for i in 3:
		await process_frame
	return maxf(ov._card.size.y, ov._card.get_combined_minimum_size().y)


func _run() -> void:
	PlayerController._ensure_actions()          # the keys the game binds: without them the card says "(unbound: Move Forward)" four times
	var stage := Control.new()
	stage.size = Vector2(1600, 900)
	root.add_child(stage)
	ov = OnboardingOverlay.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.viewport_h_override = 900
	stage.add_child(ov)
	ov.bind_slot(0, null, null, "Marta at the Sunken Flagon still keeps your father's ledger behind the bar.")
	var worst := 0.0
	var bad: Array = []
	for b in OnboardingOverlay.beat_count():
		var h: float = await _tall()
		worst = maxf(worst, h)
		if h > LIMIT:
			bad.append(["beat %d" % b, h])
		if b < OnboardingOverlay.beat_count() - 1:
			ov.advance_step(0)
	for n: String in OnboardingOverlay.CONTEXTUAL_HINTS:
		ov.trigger_contextual_hint(0, n)
		var h: float = await _tall()
		worst = maxf(worst, h)
		if h > LIMIT:
			bad.append([n, h])
		ov.dismiss_contextual_hint(0)
	_ok("CH1", bad.is_empty() and worst > 80.0, "the arrival beats and the notes, worst %.0f" % worst, bad)

	bad = []
	var lost: Array = []
	var journal_bad: Array = []
	var planted := 0.0
	var cards := 0
	worst = 0.0
	var resolve := func(t: String) -> String: return t.format(KEYS)
	for f: String in LineT.FLAVOURS:
		for drive: String in DRIVES:
			var l := LineT.new()
			l.offer(0, f, drive)
			var stops: Array[String] = ["offer", "arrival"]
			if drive == "":
				stops.append_array(LineT.step_ids().slice(1))
			for sid: String in stops:
				if sid == "arrival":
					l.begin(0)
				var lessons: Array = LineT.lesson_order(f) if sid == "yard" else [""]
				for les: String in lessons:
					var beat := l.beat(0, resolve)
					ov.set_quest_beat(0, beat)
					var h: float = await _tall()
					cards += 1
					worst = maxf(worst, h)
					var said := ov._body_lbl.text
					if h > LIMIT:
						bad.append([f, drive, sid, les, h])
					if ov._hint_lbl.text != String(beat["hint_resolved"]) or said.count("\"") % 2 != 0 or said.contains("{") or said.length() < 20:
						lost.append([f, sid, les, said])
					if les != "" and (not (said.contains("straw man") or said.contains("mouse") or said.contains("(G)")) or String(beat["lesson"]) != les
							or not ov._title_lbl.text.contains(LineT.lesson_text(les, "short", f))):
						lost.append([f, sid, les, ov._title_lbl.text, said])
					if sid != "offer" and String((l.quest_dict(0, sid)["surfaces"] as Dictionary)["journal_full"]) != l.step_body(0, sid):
						journal_bad.append([f, sid])
					ov._body_lbl.text = String(beat["body"])
					ov._layout()
					planted = maxf(planted, await _tall())
					if les != "":
						l.set_fact(0, les, 99)
				if sid != "offer" and sid != "yard" and drive == "":
					for c: String in LineT.requirements(sid, f):
						l.set_fact(0, c, 99)
	_ok("CH2", bad.is_empty() and cards > 60, "%d cards of the guided road, worst %.0f" % [cards, worst], bad.slice(0, 6))
	_ok("CH3", lost.is_empty(), "each still says what to do", lost.slice(0, 6))
	_ok("CH4", journal_bad.is_empty(), "the journal keeps the full words", journal_bad)
	_ok("CH5", planted > LIMIT, "planted: the full words are %.0f" % planted)
	var dl := LineT.new()
	dl.offer(0, "blade")
	dl.begin(0)
	var town := _DearTown.new()
	dl.session = town
	var dear: Array = []
	var dear_bad: Array = []
	for sid: String in LineT.step_ids():
		if not dl.is_dear(sid):
			continue
		(dl.get(&"_slots") as Dictionary)[0]["step"] = LineT.step_index(sid)
		var beat := dl.beat(0, resolve)
		ov.set_quest_beat(0, beat)
		var h: float = await _tall()
		dear.append([sid, h])
		if h > LIMIT or not ov._body_lbl.text.begins_with(LineT.step_text(sid, "card", "dear")) or LineT.step_text(sid, "card", "dear") == LineT.step_text(sid, "card", "default"):
			dear_bad.append([sid, h, ov._body_lbl.text])
	_ok("CH6", dear.size() > 0 and dear_bad.is_empty(), "a dearth's words stand whole on the card", dear_bad if not dear_bad.is_empty() else dear)
	# Where the realm forbids the spell the yard's last lesson is another one (OrientationLine.instead): its card fits too.
	var other: Array = []
	var other_bad: Array = []
	var banned := _BannedTown.new()
	for f: String in LineT.FLAVOURS:
		var ol := LineT.new()
		ol.offer(0, f)
		ol.begin(0)
		ol.session = banned
		(ol.get(&"_slots") as Dictionary)[0]["step"] = LineT.step_index("yard")
		for les: String in ol.lessons_for(0):
			var beat := ol.beat(0, resolve)
			ov.set_quest_beat(0, beat)
			var h: float = await _tall()
			if les == "throw":
				other.append([f, h])
				if h > LIMIT or String(beat["lesson"]) != "throw" or not ov._body_lbl.text.contains("crime") or not ov._body_lbl.text.contains("straw man") or ov._body_lbl.text.contains("{"):
					other_bad.append([f, h, ov._body_lbl.text])
			ol.set_fact(0, les, 99)
	_ok("CH7", other.size() == LineT.FLAVOURS.size() and other_bad.is_empty(), "the lesson instead of a forbidden spell stands whole on the card, and why", other_bad if not other_bad.is_empty() else other)
	print("ONBOARDING CARD HEIGHT: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _checks, _failed])
	quit(1 if _failed > 0 else 0)


class _BannedTown extends RefCounted:
	var config_overrides := {"magic.legality": "feared"}
	func settlement_culture() -> String:
		return "hearthfolk"
