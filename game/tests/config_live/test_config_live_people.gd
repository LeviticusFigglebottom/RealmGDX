extends SceneTree
## Lane c-config gate: the journey's people and dialogue knobs reach Belorgard's people in the valley.
## ValleyDeeds.ensure (the valley's PersonStore, DialogueService and BarkDirector) now builds the store with the
## journey's overrides (JourneyKnobs.overrides_of(session)); before, it always took the schema defaults. Each knob is
## set alone on one valley, the other valley keeps the default, and the two must differ where a player meets it:
##   P0  plumbing: a booted ValleySession's people carry the journey's values (one real boot, all knobs at once)
##   P1  dialogue.verbosity / variety / quirk_tics / content.whimsy / dialogue.deed_talk /
##       dialogue.persuasion_difficulty: the same conversations (four residents, every topic, charm/bribe/threaten,
##       after the same witnessed theft) read differently
##   P2  dialogue.bark_rate: the barks a player standing among residents hears in five minutes
##   P3  player.crime_witnesses: who saw the same theft from the same places
##   P4  people.rumor_speed / people.deceit_rate / people.opinion_volatility / people.schedule_jitter: three days after
##       the same witnessed theft, who knows of it, how far the tale has grown, what they think of the stranger and
##       where they are
##   godot --headless --path game --script res://tests/config_live/test_config_live_people.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Save := preload("res://scenes/valley/valley_people_save.gd")
const START_TICK := 9 * 1440 + 10 * 60     # day 9, 10:00 (the valley's people are about)

## Knob -> the far value tried against the default, and the parts that must differ.
const CASES := {
	"dialogue.verbosity": ["terse", "talk"],
	"dialogue.variety": [0.0, "talk"],
	"dialogue.quirk_tics": [0.0, "talk"],
	"content.whimsy": [0.0, "talk"],
	"dialogue.deed_talk": [0.0, "talk"],
	"dialogue.persuasion_difficulty": [3.0, "talk"],
	"dialogue.bark_rate": [3.0, "barks"],
	"player.crime_witnesses": ["omniscient", "witnesses"],
	"people.rumor_speed": [3.0, "people"],
	"people.deceit_rate": [0.0, "people"],
	"people.opinion_volatility": [3.0, "people"],
	"people.schedule_jitter": [2.0, "people"],
}


class FakeChronicle extends RefCounted:
	var tick := 0
	func get_tick() -> int:
		return tick


class FakeGameSession extends RefCounted:
	var config_overrides: Dictionary = {}


class FakeSession extends RefCounted:
	var world_seed := 11
	var chronicle: FakeChronicle = FakeChronicle.new()
	var game_session: FakeGameSession = FakeGameSession.new()


func _initialize() -> void:
	var u = U.new("config_live_people")
	var schema: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DataRoot.schema_path()))
	var defs := {}
	for kd: Dictionary in schema.get("knobs", []):
		defs[String(kd["key"])] = kd

	# P0: the real valley boot hands the journey's knobs to Belorgard's people.
	var all_ov := {}
	for k: String in CASES:
		all_ov[k] = CASES[k][0]
	var s := ValleySession.new()
	var boot := s.boot({"seed": 3, "player_slots": [0], "jump_in_year": 1, "config_overrides": all_ov})
	u.check(bool(boot.get("ok", false)), "the valley boots with the journey's people knobs", boot.get("error", ""))
	if bool(boot.get("ok", false)):
		var st: Object = s.deeds.ensure()
		var miss: Array = []
		for k: String in all_ov:
			if str(st.knob(k)) != str(all_ov[k]):
				miss.append([k, st.knob(k)])
		u.check(miss.is_empty(), "P0: Belorgard's PersonStore reads every journey value, not the schema default", miss)
		var s0 := ValleySession.new()
		s0.boot({"seed": 3, "player_slots": [0], "jump_in_year": 1})
		var st0: Object = s0.deeds.ensure()
		u.check(str(st0.knob("dialogue.verbosity")) == str(defs["dialogue.verbosity"]["default"]),
			"P0: a journey that leaves them alone reads the defaults", st0.knob("dialogue.verbosity"))

	var base := _observe({})
	for k: String in CASES:
		var kd: Dictionary = defs.get(k, {})
		u.check(not kd.is_empty() and String(kd.get("reach", "")) == "live", "%s is offered as live" % k, kd.get("reach", ""))
		var got := _observe({k: CASES[k][0]})
		var part := String(CASES[k][1])
		u.check(String(got[part]) != String(base[part]), "%s: %s against %s changes the %s" % [k, str(CASES[k][0]), str(kd.get("default")), part],
			"%s vs %s" % [String(base[part]).substr(0, 60), String(got[part]).substr(0, 60)])
	quit(u.finish())


## What a player meets of one valley's people under `ov`: conversations, barks, witnesses, and the town two days on.
func _observe(ov: Dictionary) -> Dictionary:
	var fs := FakeSession.new()
	fs.chronicle.tick = START_TICK
	fs.game_session.config_overrides = ov.duplicate(true)
	var dl := ValleyDeeds.new(fs)
	var store: Object = dl.ensure()
	var pid := dl.join_slot(0, "Knob", "a grey cloak")
	var venue := int(store.venue)
	var folk: Array = Array(store.people_at(venue)).filter(func(id: int) -> bool: return id != pid)
	folk.sort()
	var out := {}
	# P3: the same theft seen (or not) by everyone in Belorgard, each at a fixed place and facing around the market.
	var victim := int(store.person_by_key(&"maelis_coin"))
	var everyone: Array = (store.persons as Dictionary).keys().filter(func(id: int) -> bool: return id != pid)
	everyone.sort()
	var obs: Array = []
	var i := 0
	for id: int in everyone:
		var ang := float(i) * 0.9
		obs.append({"id": id, "pos": Vector3(cos(ang), 0.0, sin(ang)) * (4.0 + 3.0 * float(i)), "facing": Vector3(-cos(ang + 1.2), 0.0, -sin(ang + 1.2))})
		i += 1
	var wit: Array = preload("res://people/crime_witness.gd").witnesses(store, pid, victim, Vector3.ZERO, obs)
	out["witnesses"] = str(wit)
	# The theft every valley shares (seen by all, so the gossip has something to carry).
	dl.record(0, &"theft", {"victim": victim, "observers": obs, "mode": "omniscient", "coin": 3})
	# P1: four residents, every topic, the three attitudes.
	var talk: Array = []
	for npc: int in folk.slice(0, 4):
		var r: Dictionary = dl.dialogue.choose(pid, npc, "open")
		talk.append(r.get("lines", []))
		for m: Dictionary in r.get("menu", []):
			var id := String(m.get("id", ""))
			if id == "farewell":
				continue
			var r2: Dictionary = dl.dialogue.choose(pid, npc, id)
			talk.append([id, r2.get("lines", []), r2.get("outcome", "")])
			if bool(r2.get("closed", false)):
				r2 = dl.dialogue.choose(pid, npc, "open")
	out["talk"] = str(talk)
	# P2: five minutes among the residents.
	var speakers := {}
	var j := 0
	for npc: int in folk:
		speakers[npc] = Vector3(float(j % 3) * 2.0, 0.0, float(j / 3) * 2.0)
		j += 1
	for step in 600:
		dl.barks.update(0.5, [{"id": pid, "pos": Vector3(1, 0, 1)}], speakers)
	out["barks"] = "%d %s" % [dl.barks.log.size(), str(dl.barks.log.map(func(e: Dictionary) -> String: return String(e.get("text", ""))))]
	# P4: three days on.
	store.advance_to(START_TICK + 3 * 1440 + 7 * 60)
	var cap: Dictionary = Save.capture(store, Save.STORE_SKIP)
	var v: Dictionary = cap.get("v", {})
	v.erase("knobs")
	out["people"] = str(v).sha256_text()
	return out
