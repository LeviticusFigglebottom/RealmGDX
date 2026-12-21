class_name UiPanelModel
extends RefCounted
## Shared base for the headless panel models (game/ui/models/): one model per player slot, no Node, no singleton.
## A panel (a Control) reads a model's plain dictionaries and draws them; the model never draws and never holds a
## Control. Every word a player reads comes from the G-35 string table (UiStrings, game/ui/strings/en_ui.json) by
## key, so the panels are translation-ready and the theme lint sees no prose in code.
##
## Status descriptors are colour-blind safe: each status carries a tone (the skin picks the colour), a mark of its
## own shape and a word, so colour is never the only signal (G-34).
##
## MULTIPLAYER_READY: `player_slot` is set once per model; models for two slots share no state.

const MAX_SLOT := 254

## status id -> {tone, mark}. Tones are skin roles, not colours. Each mark is a distinct shape.
const STATUS := {
	"ready": {"tone": "good", "mark": "✓"},
	"caution": {"tone": "caution", "mark": "△"},
	"blocked": {"tone": "danger", "mark": "✕"},
	"idle": {"tone": "muted", "mark": "—"},
	"info": {"tone": "info", "mark": "◇"},
	"active": {"tone": "good", "mark": "●"},
	"warning": {"tone": "caution", "mark": "▲"},
	"critical": {"tone": "danger", "mark": "◆"},
}

## Error families a raw backend error is sorted into, first match wins: [family, [needles]].
## The player reads `error.action.<family>`; the raw text stays in `detail` for logs and dev tools only.
const ERROR_FAMILIES: Array = [
	["short_of_funds", ["insufficient_coin", "insufficient_funds", "not enough coin", "cannot afford", "treasury", "afford"]],  # theme-lint: ok (backend error tokens)
	["rank_too_low", ["rank_too_low", "standing_too_low", "rank", "standing", "not_officer"]],
	["not_yours", ["not_owned", "owner_mismatch", "ownership_mismatch", "unauthorized", "confiscated", "not yours", "not_sworn"]],
	["not_allowed", ["disabled", "forbidden", "banned", "illegal", "embargo", "not allowed", "ruined", "uninhabitable", "not_for_sale"]],
	["bad_input", ["missing arg", "has type", "not plain data", "unknown op"]],
	["not_ready", ["inactive", "unregistered", "not initialized", "not booted", "not_joined", "unavailable", "not active",
		"null_", "no_slot", "no_binding", "no_actor", "not in the world", "pending"]],
	["already_done", ["already", "duplicate", "active", "walls_max", "at_peace"]],
	["not_found", ["unknown", "not found", "no such", "missing", "bad_kind", "bad_realm", "bad_settlement"]],
	["bad_input", ["invalid", "negative", "must be", "out of range", "bad_", "mismatch", "exceeds"]],
]

static var _shared_strings: UiStrings = null

var player_slot := 0
var strings: UiStrings = null


func _init(p_slot: int = 0, p_strings: UiStrings = null) -> void:
	player_slot = clampi(p_slot, 0, MAX_SLOT)
	strings = p_strings if p_strings != null else shared_strings()


## One English table for every model that is not handed its own (loading the table is the costly part).
static func shared_strings() -> UiStrings:
	if _shared_strings == null:
		_shared_strings = UiStrings.new(true, UiStrings.DEFAULT_LOCALE, UiStrings.DEFAULT_BASE_DIR, false)
	return _shared_strings


func t(key: String, params: Dictionary = {}) -> String:
	return strings.tr_key(key, params)


func tp(key: String, count: int, params: Dictionary = {}) -> String:
	return strings.tr_plural(key, count, params)


## {id, tone, mark, word}; `word_key` overrides the default `status.<id>` word.
func status(id: String, word_key: String = "") -> Dictionary:
	var row: Dictionary = STATUS.get(id, STATUS["info"])
	return {
		"id": id if STATUS.has(id) else "info",
		"tone": String(row["tone"]),
		"mark": String(row["mark"]),
		"word": t(word_key if word_key != "" else "status.%s" % id),
	}


## Sorts a raw backend error (code or sentence) into a family. Empty -> "".
static func error_family(raw: String) -> String:
	var low := raw.strip_edges().to_lower()
	if low == "":
		return ""
	for fam_v: Variant in ERROR_FAMILIES:
		var fam: Array = fam_v
		for needle_v: Variant in (fam[1] as Array):
			if low.find(String(needle_v)) >= 0:
				return String(fam[0])
	return "generic"


## {family, text, detail}: what the player reads for a raw backend error. `prefix` lets a model try its own
## precise key first (`<prefix>.<raw code>`), e.g. the spell composer's `error.spell.exceeds_cell_cap`.
func error_message(raw: String, prefix: String = "") -> Dictionary:
	var code := raw.strip_edges()
	if code == "":
		return {"family": "", "text": "", "detail": ""}
	if prefix != "" and strings.has_key("%s.%s" % [prefix, code]):
		return {"family": code, "text": t("%s.%s" % [prefix, code]), "detail": raw}
	var fam := error_family(code)
	return {"family": fam, "text": t("error.action.%s" % fam), "detail": raw}


## A card: {id, title, lines, status, enabled, reason}. Panels draw cards the same way on every screen.
func card(id: String, title: String, lines: Array, st: Dictionary, enabled: bool, reason: String = "") -> Dictionary:
	return {"id": id, "title": title, "lines": lines.duplicate(), "status": st, "enabled": enabled, "reason": reason}
