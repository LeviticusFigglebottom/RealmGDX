class_name DialogueMemory
extends RefCounted
## One player's [local] dialogue state (MULTIPLAYER_READY rule 9: per-player UI state keyed by player id; saved in
## the non-contract BUBL chunk): the per-speaker said-set (deed/rumour event ids already told to THIS player), the day
## of the last talk with each speaker, the recent-lines window (voice.json recent_penalty) and the town said-set
## (fragments realised today in this player's hearing; voice.json town_said_set). Nothing here is hashed.

var player_id := 0
var said: Dictionary = {}          # speaker -> {event_id: true}
var last_talk: Dictionary = {}     # speaker -> day index
var recent: Array = []             # ["symbol#index", ...] newest last
var town: Dictionary = {}          # "symbol#index" -> day
var town_day := -1
var window := 24
var recent_mult := 0.15
var town_mult := 0.05
var current_day := 0


func _init(p_player: int = 0) -> void:
	player_id = p_player


func was_told(speaker: int, event_id: int) -> bool:
	return said.get(speaker, {}).has(event_id)


func mark_told(speaker: int, event_id: int) -> void:
	if not said.has(speaker):
		said[speaker] = {}
	said[speaker][event_id] = true


func days_since_talk(speaker: int, today: int) -> int:
	if not last_talk.has(speaker):
		return 999
	return today - int(last_talk[speaker])


func mark_talk(speaker: int, today: int) -> void:
	last_talk[speaker] = today


func set_day(day: int) -> void:
	current_day = day
	if town_day != day:
		town.clear()
		town_day = day


## Called by TextGrammar for every fragment realised in this player's hearing.
func note_fragment(symbol: String, index: int) -> void:
	var k := "%s#%d" % [symbol, index]
	recent.append(k)
	if recent.size() > window:
		recent.pop_front()
	town[k] = current_day


## Whether this player heard fragment `index` of `symbol` today (TextGrammar leaves it out while another fits:
## docs/cloud/x/VOICE.md, no line twice in a day).
func heard_today(symbol: String, index: int) -> bool:
	var k := "%s#%d" % [symbol, index]
	return town.has(k) and int(town[k]) == current_day and town_day == current_day


func penalty(symbol: String, index: int, _ctx: Dictionary) -> float:
	var k := "%s#%d" % [symbol, index]
	var m := 1.0
	if k in recent:
		m *= recent_mult
	if town.has(k):
		m *= town_mult
	return m


func to_dict() -> Dictionary:
	return {"player_id": player_id, "said": said.duplicate(true), "last_talk": last_talk.duplicate(), "recent": recent.duplicate(),
		"town": town.duplicate(), "town_day": town_day}


static func from_dict(d: Dictionary) -> Object:
	var m = load("res://dialogue/dialogue_memory.gd").new(int(d.get("player_id", 0)))
	m.said = d.get("said", {}).duplicate(true)
	m.last_talk = d.get("last_talk", {}).duplicate()
	m.recent = d.get("recent", []).duplicate()
	m.town = d.get("town", {}).duplicate()
	m.town_day = int(d.get("town_day", -1))
	return m
