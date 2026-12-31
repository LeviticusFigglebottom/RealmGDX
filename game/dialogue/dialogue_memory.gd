class_name DialogueMemory
extends RefCounted
## One player's [local] dialogue state (MULTIPLAYER_READY rule 9: per-player UI state keyed by player id; saved in
## the non-contract BUBL chunk): the per-speaker said-set (deed/rumour event ids already told to THIS player), the day
## of the last talk with each speaker, the recent-lines window (voice.json recent_penalty) and the town said-set
## (fragments realised today in this player's hearing; voice.json town_said_set). Nothing here is hashed.

var player_id := 0
var said: Dictionary = {}          # speaker -> {event_id: true}
var last_talk: Dictionary = {}     # speaker -> day index
var heard_of: Dictionary = {}      # person -> true: somebody has named them to this player (TalkMenu: whom he can ask about by name)
var first_talk: Dictionary = {}    # speaker -> day index of the first talk (cloud X: nobody is courted at first sight)
var recent: Array = []             # ["symbol#index", ...] newest last
var town: Dictionary = {}          # "symbol#index" -> day
var town_day := -1
var window := 24
## Every sentence said to this player today, by whom: "text hash" -> speaker (names masked, TextGrammar.sentence_keys). It
## reaches across mouths: a second speaker words it another way (docs/cloud/x/VOICE.md section 9). Cleared with `town`.
var spoken: Dictionary = {}
## Tests only (test_life_lines, the planted fault): true forgets what other mouths said, as before.
static var planted_off := false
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
	if not first_talk.has(speaker):
		first_talk[speaker] = today


## Whether they have spoken on an earlier day.
func met_before(speaker: int, today: int) -> bool:
	return first_talk.has(speaker) and int(first_talk[speaker]) < today


func set_day(day: int) -> void:
	current_day = day
	if town_day != day:
		town.clear()
		spoken.clear()
		town_day = day


## Called by TextGrammar for every fragment realised in this player's hearing.
func note_fragment(symbol: String, index: int) -> void:
	var k := "%s#%d" % [symbol, index]
	recent.append(k)
	if recent.size() > window:
		recent.pop_front()
	town.erase(k)               # said again: the newest is last (oldest_of)
	town[k] = current_day


## Of the fragments `indices` of `symbol`, all heard today, the third heard longest ago: a pool that is spent starts over
## from its beginning.
func oldest_of(symbol: String, indices: Array) -> Array:
	var want := {}
	for i: int in indices:
		want["%s#%d" % [symbol, i]] = i
	var out: Array = []
	for k: String in town:
		if want.has(k):
			out.append(want[k])
			if out.size() >= maxi(1, indices.size() / 3):
				break
	return out


## How many of the sentences `keys` the player heard today from somebody other than `speaker`.
func shared_with_others(keys: Array, speaker: int) -> int:
	if planted_off or town_day != current_day:
		return 0
	var n := 0
	for k: String in keys:
		if spoken.has(k) and int(spoken[k]) != speaker:
			n += 1
	return n


func note_said(keys: Array, speaker: int) -> void:
	for k: String in keys:
		if not spoken.has(k):
			spoken[k] = speaker


## Whether this player heard fragment `index` of `symbol` today (TextGrammar leaves it out while another fits:
## docs/cloud/x/VOICE.md, no line twice in a day).
func heard_today(symbol: String, index: int) -> bool:
	if planted_off:
		return false
	var k := "%s#%d" % [symbol, index]
	return town.has(k) and int(town[k]) == current_day and town_day == current_day


func penalty(symbol: String, index: int, _ctx: Dictionary) -> float:
	if planted_off:
		return 1.0
	var k := "%s#%d" % [symbol, index]
	var m := 1.0
	if k in recent:
		m *= recent_mult
	if town.has(k):
		m *= town_mult
	return m


func to_dict() -> Dictionary:
	return {"player_id": player_id, "said": said.duplicate(true), "last_talk": last_talk.duplicate(), "first_talk": first_talk.duplicate(), "recent": recent.duplicate(),
		"town": town.duplicate(), "town_day": town_day, "spoken": spoken.duplicate(), "heard_of": heard_of.keys().map(func(id: int) -> String: return str(id))}


static func from_dict(d: Dictionary) -> Object:
	var m = load("res://dialogue/dialogue_memory.gd").new(int(d.get("player_id", 0)))
	m.said = d.get("said", {}).duplicate(true)
	m.last_talk = d.get("last_talk", {}).duplicate()
	m.first_talk = d.get("first_talk", m.last_talk).duplicate()      # an older save: the last talk is the earliest known
	m.recent = d.get("recent", []).duplicate()
	m.town = d.get("town", {}).duplicate()
	m.town_day = int(d.get("town_day", -1))
	m.spoken = d.get("spoken", {}).duplicate()
	for id: Variant in d.get("heard_of", []):      # as text: a person's number is longer than a JSON number holds
		m.heard_of[int(String(id))] = true
	return m
