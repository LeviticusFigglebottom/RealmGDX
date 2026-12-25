class_name NewJourneyModel
extends UiPanelModel
## M10 New Journey, headless (Track 3b): the class (discipline) choice and the first-evening tutorial state for one
## player slot.
##
##   discipline_cards() one card per CreatorRules discipline, the chosen one marked, with "what this gives you".
##   choose(id)         sets the discipline (unknown ids are refused).
##   tutorial_card()    the current first-evening beat: eyebrow, title, body, the hint with this slot's keys, the
##                      step count; empty once every beat is done or the notes are silenced.
##   record_action(a)   an action this slot did (move, talk, open_journal, craft...): moves the tutorial on when the
##                      current beat asks for it. Beats and their actions are OnboardingOverlay.ARRIVAL_BEATS; the
##                      words are the G-35 `onboarding.*` keys.
##   to_dict / from_dict plain per-slot state for the slot's save.

const _Overlay := preload("res://ui/screens/onboarding_overlay.gd")
const FORMAT := "realm-new-journey-model/1"
## beat id -> short key used by the `onboarding.beat_<key>_*` strings.
const BEAT_KEYS := {
	"arrival_hearth": "arrival",
	"personal_tie": "tie",
	"boiling_situation": "situation",
	"dark_poi_world": "world",
	"first_deed": "deed",
}

var discipline := ""
var step := 0
var silenced := false
var actions_seen: Array[String] = []
var key_words: Dictionary = {}          # input action -> the key text this slot's binding shows


func _init(p_slot: int = 0, p_strings: UiStrings = null, p_key_words: Dictionary = {}) -> void:
	super(p_slot, p_strings)
	key_words = p_key_words.duplicate()
	discipline = CreatorRules.DEFAULT_DISCIPLINE


# ------------------------------------------------------------------ discipline

func choose(id: String) -> bool:
	if CreatorRules.discipline(id).is_empty():
		return false
	discipline = id
	return true


func discipline_cards() -> Array:
	var out: Array = []
	for d_v: Variant in CreatorRules.disciplines():
		var d: Dictionary = d_v
		var did := String(d.get("id", ""))
		var sel := did == discipline
		var gives: Array = d.get("gives", [])
		var lines: Array = [String(d.get("tagline", ""))]
		for g_v: Variant in (gives if sel else gives.slice(0, 2)):
			lines.append(String(g_v))
		var c := card("discipline.%s" % did, String(d.get("title", did.capitalize())), lines,
			status("active", "journey.chosen") if sel else status("idle", "journey.not_chosen"), true)
		c["discipline"] = did
		c["selected"] = sel
		c["text"] = String(d.get("text", "")) if sel else ""
		out.append(c)
	return out


# ------------------------------------------------------------------ tutorial

func beat_count() -> int:
	return _Overlay.ARRIVAL_BEATS.size()


func is_done() -> bool:
	return silenced or step >= beat_count()


func _hint_params(beat: Dictionary) -> Dictionary:
	var params := {}
	for a_v: Variant in beat.get("actions", []):
		var a := String(a_v)
		params[a] = String(key_words.get(a, t("journey.key_unbound", {"action": a.replace("_", " ")})))
	return params


## {} when done, else {id, eyebrow, title, body, hint, progress, step, total, status}.
func tutorial_card() -> Dictionary:
	if is_done():
		return {}
	var beat: Dictionary = _Overlay.ARRIVAL_BEATS[step]
	var bid := String(beat.get("id", ""))
	var k := String(BEAT_KEYS.get(bid, bid))
	var c := card("tutorial.%s" % bid, t("onboarding.beat_%s_title" % k), [t("onboarding.beat_%s_body" % k)],
		status("info", "journey.tutorial"), true)
	c["eyebrow"] = t("onboarding.beat_%s_eyebrow" % k)
	c["hint"] = t("onboarding.beat_%s_hint" % k, _hint_params(beat))
	c["progress"] = t("onboarding.progress", {"step": step + 1, "total": beat_count()})
	c["step"] = step
	c["total"] = beat_count()
	c["beat"] = bid
	return c


## Records one action; returns true when it finished the current beat.
func record_action(action_id: String) -> bool:
	if action_id == "" or is_done():
		return false
	if not (action_id in actions_seen):
		actions_seen.append(action_id)
	var beat: Dictionary = _Overlay.ARRIVAL_BEATS[step]
	if action_id in (beat.get("actions", []) as Array):
		step += 1
		return true
	return false


func silence() -> void:
	silenced = true


# ------------------------------------------------------------------ state

func to_dict() -> Dictionary:
	var seen := actions_seen.duplicate()
	seen.sort()
	return {"format": FORMAT, "slot": player_slot, "discipline": discipline, "step": step, "silenced": silenced,
		"actions_seen": seen}


func from_dict(d: Variant) -> bool:
	if not (d is Dictionary) or String((d as Dictionary).get("format", "")) != FORMAT:
		return false
	var dd: Dictionary = d
	var did := String(dd.get("discipline", CreatorRules.DEFAULT_DISCIPLINE))
	discipline = did if not CreatorRules.discipline(did).is_empty() else CreatorRules.DEFAULT_DISCIPLINE
	step = clampi(int(dd.get("step", 0)), 0, beat_count())
	silenced = bool(dd.get("silenced", false))
	actions_seen.clear()
	for a_v: Variant in dd.get("actions_seen", []):
		actions_seen.append(String(a_v))
	return true
