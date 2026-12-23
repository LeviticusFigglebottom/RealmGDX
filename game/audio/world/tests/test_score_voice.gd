extends SceneTree
## The score's voice: which piece for which situation, and why; never two musics at once through a scripted day; danger
## on the beat, its end by an ending; pauses kept; the others silent; a tune only from hands that play. Each rule has a
## fault planted that the same measure must catch.
##   godot --headless --path game --script res://audio/world/tests/test_score_voice.gd

const DT := 0.05
const ONE_PIECE_S := 0.3                 # so long two voices may lie over each other at a cut

var _fails := 0
var _n := 0


class Hud extends Node:
	var music_director: AdaptiveMusicDirector = null


class Host extends Node3D:
	var hud_orchestrator: Hud = null


func _check(ok: bool, what: String) -> void:
	_n += 1
	if not ok:
		_fails += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


## A stage of its own: {host, ws, s, f}.
func _stage(p_seed: int) -> Dictionary:
	var host := Host.new()
	root.add_child(host)
	var bank := SoundBank.new()
	host.add_child(bank)
	bank.setup()
	var hud := Hud.new()
	host.add_child(hud)
	host.hud_orchestrator = hud
	hud.music_director = AdaptiveMusicDirector.new()
	hud.add_child(hud.music_director)
	hud.music_director.setup(bank, null, 0, 1)
	hud.music_director.set_state(AdaptiveMusicDirector.STATE_PEACEFUL_SETTLEMENT, 0.0)
	bank.set_music(&"shop_theme", 0.0)
	var ws := WorldSound.mount(host, bank, null, p_seed, 0, [&"score"])
	ws.host = null
	ws.set_process(false)
	var s := ws.layer(&"score") as ScoreVoice
	s.by_hand = true
	for id: String in s.pieces:
		s._ask(id)
	for k in 2000:
		s._take_loaded()
		if s._asked.is_empty():
			break
		await process_frame
	return {"host": host, "ws": ws, "s": s, "f": ws.facts, "bank": bank, "dir": hud.music_director}


func _set_facts(f: SoundFacts, d: Dictionary) -> void:
	for key: String in d:
		f.set(key, d[key])


const COUNTRY := {"place": &"open", "town": "", "town_near": 0.0, "people": "", "road_m": 99.0, "night": 0.0, "in_fight": false, "siege": false, "down": false,
	"holy": 0.0, "sitting": "", "vault": false, "dungeon_kind": "", "dungeon_level": 0, "head_under": false, "danger": 0.0, "peril": 0.0}


func _run() -> void:
	OS.set_environment("REALM_WORLD_SOUND", "1")
	_why()
	await _day()
	await _danger()
	await _pauses_end()
	await _bears()
	await _news()
	await _others()
	await _tavern()
	await _peril()
	await _hunted()
	await _lands()
	await _ballads()
	await _clock()
	print("score_voice: %d checks, %d failed" % [_n, _fails])
	quit(1 if _fails else 0)


# ---- why now --------------------------------------------------------------------------------------------------------

func _why() -> void:
	var rows := [
		[{"road_m": 2.0}, "", false, "road"], [{"road_m": 2.0, "night": 1.0}, "", false, "road_night"], [{}, "", false, "wild"],
		[{"town": "home", "town_near": 1.0}, "", false, "home"], [{"town": "home", "town_near": 1.0, "night": 1.0}, "", false, "home_night"],
		[{"town": "t3", "town_near": 1.0, "people": "fjordfolk"}, "", false, "town"], [{"town": "t3", "town_near": 0.3}, "", false, "none"],
		[{"place": &"dungeon", "dungeon_kind": "cave"}, "", false, "dungeon"], [{"place": &"dungeon", "dungeon_kind": "cave", "dungeon_level": 2}, "", false, "dread"],
		[{"place": &"dungeon", "dungeon_kind": "vault", "vault": true}, "", false, "vault"], [{"holy": 1.0}, "", false, "holy"],
		[{"town": "home", "town_near": 1.0, "siege": true}, "", false, "war"], [{"town": "home", "town_near": 1.0, "siege": true, "in_fight": true}, "", false, "battle"],
		[{"siege": true, "in_fight": true, "place": &"dungeon"}, "", false, "fight"], [{"in_fight": true, "sitting": "council"}, "death", true, "fight"],
		[{"sitting": "council"}, "", false, "council"], [{"sitting": "court"}, "", false, "court"], [{"town": "home", "town_near": 1.0}, "death", false, "death"],
		[{"town": "home", "town_near": 1.0}, "feast", false, "feast"], [{"town": "home", "town_near": 1.0}, "", true, "players"], [{"down": true, "in_fight": true}, "", false, "down"],
		[{"place": &"inside"}, "", false, "none"]]
	var wrong := 0
	for r: Array in rows:
		var f := SoundFacts.new(0)
		_set_facts(f, COUNTRY)
		_set_facts(f, r[0])
		var w := ScoreWhy.of(f, r[1], r[2], 14.0)
		_check(w["state"] == r[3] and String(w["reason"]).length() > 5, "why %s: %s, not %s" % [r[0], w, r[3]])
		_set_facts(f, {"in_fight": true, "down": false})
		wrong += int(ScoreWhy.of(f, r[1], r[2], 14.0)["state"] != r[3])
	_check(wrong >= rows.size() - 3, "planted: with a fight in it nearly every answer is another one (%d)" % wrong)


# ---- a day ----------------------------------------------------------------------------------------------------------

## Plays [seconds, facts] rows and measures: the longest time two musics lie over each other, how much is silent.
func _play(st: Dictionary, rows: Array) -> Dictionary:
	var s := st["s"] as ScoreVoice
	var over := 0.0
	var worst := 0.0
	var quiet := {}
	var whole := {}
	var k := 0
	for r: Array in rows:
		_set_facts(st["f"], r[1])
		for i in int(float(r[0]) / DT):
			s.tick(DT, st["f"])
			var heard := s.heard_count()
			over = over + DT if heard > 1 else 0.0
			worst = maxf(worst, over)
			whole[s.state] = float(whole.get(s.state, 0.0)) + DT
			if heard == 0:
				quiet[s.state] = float(quiet.get(s.state, 0.0)) + DT
			k += 1
			if k % 400 == 0:
				await process_frame
	return {"over": worst, "quiet": quiet, "whole": whole, "log": s.log_.duplicate(true)}


func _day_rows() -> Array:
	var home := COUNTRY.merged({"town": "home", "town_near": 1.0, "people": "hearthfolk"}, true)
	var fjord := COUNTRY.merged({"town": "t1", "town_near": 1.0, "people": "fjordfolk"}, true)
	var road := COUNTRY.merged({"road_m": 1.0}, true)
	return [[420, home], [30, COUNTRY.merged({"town": "home", "town_near": 0.3}, true)], [900, road], [40, road.merged({"in_fight": true}, true)], [300, road],
		[60, COUNTRY.merged({"holy": 1.0}, true)], [600, COUNTRY], [420, fjord], [200, fjord.merged({"sitting": "council"}, true)],
		[20, fjord.merged({"news": "event.Death", "news_seq": 5}, true)], [250, fjord], [400, COUNTRY.merged({"place": &"dungeon", "dungeon_kind": "cave"}, true)],
		[35, COUNTRY.merged({"place": &"dungeon", "dungeon_kind": "cave", "in_fight": true}, true)], [8, COUNTRY.merged({"place": &"dungeon", "dungeon_kind": "cave", "down": true}, true)],
		[200, COUNTRY.merged({"place": &"dungeon", "dungeon_kind": "cave"}, true)], [900, road.merged({"night": 1.0}, true)], [600, home.merged({"night": 1.0}, true)],
		[200, home.merged({"siege": true}, true)], [50, home.merged({"siege": true, "in_fight": true}, true)], [120, home.merged({"siege": true}, true)], [300, home]]


## The gaps between a piece that ended by itself and the next one of the same state, and between two beginnings.
func _gaps(log_: Array, rules: Dictionary) -> Dictionary:
	var pauses: Array = []
	var ended := {}
	var begins: Array = []
	for e: Dictionary in log_:
		if e["what"] == "end" and e["how"] == "its end":
			ended = e
		elif e["what"] == "state":
			ended = {}
		elif e["what"] == "begin":
			if not ended.is_empty() and ended["piece"] == e["piece"]:
				var want: Array = ((rules["states"] as Dictionary)[e["state"]] as Dictionary)["pause_s"]
				pauses.append([e["state"], float(e["t"]) - float(ended["t"]), float(want[0]) - 0.2])
			begins.append(e)
	return {"pauses": pauses, "begins": begins}


func _day() -> void:
	var st: Dictionary = await _stage(7)
	var got: Dictionary = await _play(st, _day_rows())
	var log_: Array = got["log"]
	var rules := (st["s"] as ScoreVoice).rules
	var g := _gaps(log_, rules)
	var began := (g["begins"] as Array).map(func(e: Dictionary) -> String: return "%s<%s" % [e["piece"], e["state"]])
	print("  the day: ", " ".join(PackedStringArray(began)))
	print("  overlap %.2f s; silent share on the road %.0f %%, in the wild %.0f %%, at home %.0f %%" % [got["over"], 100.0 * _share(got, "road"), 100.0 * _share(got, "wild"), 100.0 * _share(got, "home")])
	_check(float(got["over"]) <= ONE_PIECE_S, "never two musics: %.2f s" % got["over"])
	for want: String in ["home<home", "road_day<road", "fight<fight", "wild<wild", "town@fjordfolk<town", "council<council", "death<death", "dungeon<dungeon", "loss<loss", "road_night<road_night", "war<war", "victory<victory"]:
		_check(want in began, "the day has %s" % want)
	_check(_share(got, "road") > 0.6 and _share(got, "wild") > 0.6, "silence is the normal state on the road")
	_check((g["pauses"] as Array).all(func(p: Array) -> bool: return p[1] >= p[2]), "pauses kept: %s" % [g["pauses"]])
	_check(log_.all(func(e: Dictionary) -> bool: return e["what"] != "begin" or String(e["reason"]).length() > 5), "every piece has its reason")
	var late := (g["begins"] as Array).filter(func(e: Dictionary) -> bool: return e["state"] in ["home", "road", "wild", "town", "road_night", "home_night", "dungeon"])
	var near := 0
	for k in range(1, late.size()):
		near += int(float(late[k]["t"]) - float(late[k - 1]["t"]) < float(rules["least_between_s"]))
	_check(near == 0, "no two quiet pieces begin within %s s" % rules["least_between_s"])
	st["host"].queue_free()
	# The same seed: the same day. Another seed: other pauses.
	var again: Dictionary = await _stage(7)
	var got2: Dictionary = await _play(again, _day_rows())
	_check(str(got2["log"]) == str(log_), "the same seed gives the same day")
	again["host"].queue_free()
	# Planted: a cut that lets the old piece lie under the new one, and pauses that are not kept.
	var bad: Dictionary = await _stage(8)
	((bad["s"] as ScoreVoice).rules as Dictionary)["cut_s"] = 4.0
	for key: String in ((bad["s"] as ScoreVoice).rules["states"] as Dictionary):
		(((bad["s"] as ScoreVoice).rules["states"] as Dictionary)[key] as Dictionary)["pause_s"] = [1.0, 2.0]
	var got3: Dictionary = await _play(bad, _day_rows())
	_check(float(got3["over"]) > ONE_PIECE_S, "planted: a slow cut is heard as two musics (%.2f s)" % got3["over"])
	_check(str(got3["log"]) != str(log_), "planted: another seed is another day")
	var g3 := _gaps(got3["log"], rules)
	_check(not (g3["pauses"] as Array).all(func(p: Array) -> bool: return p[1] >= p[2]), "planted: pauses of a second are seen")
	bad["host"].queue_free()


func _share(got: Dictionary, state: String) -> float:
	return float((got["quiet"] as Dictionary).get(state, 0.0)) / maxf(1.0, float((got["whole"] as Dictionary).get(state, 0.0)))


# ---- danger ---------------------------------------------------------------------------------------------------------

func _off_the_line(s: ScoreVoice, id: String, at: float, beats: bool) -> float:
	var b: Array = (s.pieces[id] as Dictionary)["bars_ms"]
	var n := int((s.pieces[id] as Dictionary)["beats_a_bar"]) if beats else 1
	var best := 1e9
	for k in b.size():
		var t := float(b[k]) / 1000.0
		var next := float(b[mini(k + 1, b.size() - 1)]) / 1000.0
		for j in n:
			best = minf(best, absf(lerpf(t, next, float(j) / n) - at))
	return best


func _danger() -> void:
	var st: Dictionary = await _stage(3)
	var s := st["s"] as ScoreVoice
	var home := COUNTRY.merged({"town": "home", "town_near": 1.0}, true)
	await _play(st, [[40, home]])
	_check(String(s.now.get("id", "")) == "home", "home plays")
	var t0 := s._clock
	await _play(st, [[4, home.merged({"in_fight": true}, true)]])
	_check(String(s.now.get("id", "")) == "fight", "four seconds on, the fight's music plays")
	var cut: Dictionary = s.log_.filter(func(e: Dictionary) -> bool: return e["what"] == "cut").back()
	var beat := float(cut["at"])
	_check(float(cut["t"]) - t0 < 2.6, "danger enters fast: %.2f s" % (float(cut["t"]) - t0))
	_check(_off_the_line(s, "home", beat, true) < 0.002, "and on the beat")
	_check(_off_the_line(s, "home", beat + 0.17, true) > 0.05, "planted: off the beat is seen")
	await _play(st, [[70, home.merged({"in_fight": true}, true)]])
	_check(s.log_.any(func(e: Dictionary) -> bool: return e["what"] == "loop") and String(s.now.get("id", "")) == "fight", "a long fight: the piece goes round")
	await _play(st, [[14, home]])
	var ending := s.log_.filter(func(e: Dictionary) -> bool: return e["what"] == "ending")
	_check(ending.size() == 1 and _off_the_line(s, "fight", float(ending[0]["at"]), false) < 0.002, "it leaves by its ending, from a bar line")
	_check(s.now.is_empty() and s.log_.any(func(e: Dictionary) -> bool: return e["what"] == "end" and e["piece"] == "fight" and e["how"] == "its end"), "and is over")
	var end_t := float((s.log_.filter(func(e: Dictionary) -> bool: return e["what"] == "end").back() as Dictionary)["t"])
	await _play(st, [[130, home]])
	var next := s.log_.filter(func(e: Dictionary) -> bool: return e["what"] == "begin").back() as Dictionary
	_check(String(next["piece"]) != "home" or float(next["t"]) - end_t > 45.0, "after a fight, silence")
	# The war's drums are a layer: in with the blades, at a bar line, out with them.
	var siege := home.merged({"siege": true}, true)
	await _play(st, [[25, siege]])
	_check(String(s.now.get("id", "")) == "war" and float((s._layers["drums"] as Array)[0]) == 0.0, "the siege's music without its drums: %s" % s.row())
	await _play(st, [[5, siege.merged({"in_fight": true}, true)]])
	var lay := s.log_.filter(func(e: Dictionary) -> bool: return e["what"] == "layer")
	_check(lay.size() == 1 and float((s._layers["drums"] as Array)[0]) == 1.0 and _off_the_line(s, "war", float(lay[0]["at"]), false) < 0.002 and String(s.now["id"]) == "war", "the drums enter at a bar line, the piece goes on")
	st["host"].queue_free()


## A siege does not wait till the road's pause is over; the wood does.
func _pauses_end() -> void:
	var st: Dictionary = await _stage(3)
	var s := st["s"] as ScoreVoice
	for r: Array in [["war", {"town": "home", "town_near": 1.0, "siege": true}, true], ["wild", {}, false]]:
		await _play(st, [[30, COUNTRY.merged({"town": "home", "town_near": 0.3}, true)]])
		if not s.now.is_empty():
			s._end("its end")
		s.wait_s = 200.0
		await _play(st, [[25, COUNTRY.merged(r[1], true)]])
		_check((String(s.now.get("id", "")) == r[0]) == r[2], "%s after 25 s of a long pause: %s" % [r[0], s.row()])
	st["host"].queue_free()


## Facts that flicker do not change the music with them.
func _bears() -> void:
	for planted: bool in [false, true]:
		var st: Dictionary = await _stage(5)
		var s := st["s"] as ScoreVoice
		if planted:
			for key: String in (s.rules["states"] as Dictionary):
				((s.rules["states"] as Dictionary)[key] as Dictionary)["hold_s"] = 0.0
			s.rules["fight_leaves_after_s"] = 0.0
		var rows: Array = [[60, COUNTRY.merged({"road_m": 1.0}, true)]]
		for k in 40:
			rows.append([1.0, COUNTRY.merged({"road_m": 1.0, "in_fight": true}, true)])
			rows.append([2.0, COUNTRY.merged({"road_m": 30.0, "holy": float(k % 2)}, true)])
		await _play(st, rows)
		var changes := s.log_.filter(func(e: Dictionary) -> bool: return e["what"] == "state").size()
		_check((changes <= 6) != planted, "%sforty flickers change the state %d times" % ["planted: " if planted else "", changes])
		st["host"].queue_free()


## Every notice of the land is not a piece of music.
func _news() -> void:
	for planted: bool in [false, true]:
		var st: Dictionary = await _stage(9)
		var s := st["s"] as ScoreVoice
		if planted:
			s.rules["news_between_s"] = 0.0
			((s.rules["states"] as Dictionary)["death"] as Dictionary)["pause_s"] = [1.0, 1.0]
		var rows: Array = [[2, COUNTRY]]
		for k in 10:
			rows.append([90, COUNTRY.merged({"news": "event.Death", "news_seq": k + 1}, true)])
		await _play(st, rows)
		var n := s.log_.filter(func(e: Dictionary) -> bool: return e["what"] == "begin" and e["piece"] == "death").size()
		_check((n >= 1 and n <= 2) != planted, "%sten deaths told in a quarter of an hour: %d laments" % ["planted: " if planted else "", n])
		st["host"].queue_free()


func _others() -> void:
	var st: Dictionary = await _stage(2)
	var bank := st["bank"] as SoundBank
	var d := st["dir"] as AdaptiveMusicDirector
	var s := st["s"] as ScoreVoice
	await _play(st, [[2, COUNTRY]])
	for k in 30:
		d.tick_music(0.1)
		bank.tick_crossfade(0.1)
	var sounds := d._players.filter(func(p: AudioStreamPlayer) -> bool: return p.playing and p.volume_db > -60.0).size() + bank._music_players.filter(func(p: AudioStreamPlayer) -> bool: return p.playing and p.volume_db > -60.0).size()
	_check(d.yields and bank.music_yields and sounds == 0, "the older music is silent while the score is mounted (%d sound)" % sounds)
	_check(bank.set_music(&"inn_theme", 0.0)["source"] == "yields" and bank.current_music() == &"", "and begins nothing")
	_check(d.set_state(AdaptiveMusicDirector.STATE_TAVERN_HEARTH, 0.0)["ok"] and d.current_state() == AdaptiveMusicDirector.STATE_TAVERN_HEARTH, "the director keeps its state")
	var host := st["host"] as Node
	host.remove_child(st["ws"])
	(st["ws"] as Node).free()
	_check(not d.yields and not bank.music_yields, "when the score goes, they may again")
	_check(String(bank.set_music(&"inn_theme", 0.0)["source"]) != "yields" and bank.current_music() == &"inn_theme", "planted: without it the bank does play")
	host.queue_free()


## With the mixer's own clock (the dummy driver mixes too): the place in the piece is the player's, also with a layer
## and after a jump.
func _clock() -> void:
	var st: Dictionary = await _stage(6)
	var s := st["s"] as ScoreVoice
	s.by_hand = false
	_set_facts(st["f"], COUNTRY.merged({"town": "home", "town_near": 1.0, "siege": true, "in_fight": true}, true))
	s.state = "battle"
	s._begin("war", 0.0)
	_check(s._voices[s._on].player.stream is AudioStreamSynchronized, "the war is one stream with its drums in it")
	var a := await _real(s, st["f"], 1.0)
	s._sound_from("war", 20.0)
	var b := await _real(s, st["f"], 1.0)
	_check(absf(a - 1.0) < 0.25 and absf(b - 21.0) < 0.25, "after a second it is at %.2f s, after a jump to 20 s and a second at %.2f s" % [a, b])
	st["host"].queue_free()


func _real(s: ScoreVoice, f: SoundFacts, seconds: float) -> float:
	var t0 := Time.get_ticks_usec()
	var last := t0
	while Time.get_ticks_usec() - t0 < int(seconds * 1e6):
		await process_frame
		var t := Time.get_ticks_usec()
		s.tick((t - last) / 1e6, f)
		last = t
	return s._voices[s._on].player.get_playback_position() + AudioServer.get_time_since_last_mix()


# ---- how bad the fight is -------------------------------------------------------------------------------------------

func _peril() -> void:
	_check(SoundFacts.peril_of(1.0, 0.0) < 0.4 and SoundFacts.peril_of(3.0, 0.0) >= 0.4 and SoundFacts.peril_of(5.0, 0.0) >= 0.75, "one foe is a scuffle, three are bad, five are worse")
	_check(SoundFacts.peril_of(1.0, 0.8) >= 0.4 and SoundFacts.peril_of(3.0, 0.7) >= 0.75 and SoundFacts.peril_of(0.0, 1.0) == 0.0, "his own blood makes it worse, but only in a fight")
	var st: Dictionary = await _stage(5)
	var s := st["s"] as ScoreVoice
	var fight := COUNTRY.merged({"in_fight": true, "peril": 0.2}, true)
	await _play(st, [[6, fight]])
	_check(String(s.now.get("id", "")) == "fight" and _on(s) == [], "one foe: the fight's four players alone (%s)" % [_on(s)])
	await _play(st, [[4, fight.merged({"peril": 0.5}, true)]])
	_check(_on(s) == ["hard"], "three foes: the war drum and the sawing string with them (%s)" % [_on(s)])
	await _play(st, [[4, fight.merged({"peril": 0.9}, true)]])
	_check(_on(s) == ["dire", "hard"], "five: the horn too (%s)" % [_on(s)])
	await _play(st, [[4, fight.merged({"peril": 0.7}, true)]])
	_check(_on(s) == ["dire", "hard"], "a little better is not better yet")
	await _play(st, [[4, fight.merged({"peril": 0.2}, true)]])
	_check(_on(s) == [], "one is left: the four alone again")
	var off := 0.0
	var steps := s.log_.filter(func(e: Dictionary) -> bool: return e["what"] == "layer")
	for e: Dictionary in steps:
		off = maxf(off, _off_the_line(s, "fight", float(e["at"]), false))
	_check(steps.size() == 4 and off < 0.001, "four changes, each at a bar line (%d, %.3f s off)" % [steps.size(), off])
	_check(_off_the_line(s, "fight", float(steps[0]["at"]) + 0.3, false) > 0.05, "planted: a change off the bar is seen")
	_check(s._voices[s._on].player.stream is AudioStreamSynchronized, "the layers are one stream: they cannot run apart")
	(s.rules["states"]["fight"] as Dictionary).erase("layers_from")        # planted: a fight that is only on or off
	await _play(st, [[4, fight.merged({"peril": 0.9}, true)]])
	_check(_on(s) == [], "planted: without its numbers a fight has one loudness")
	st["host"].queue_free()


func _on(s: ScoreVoice) -> Array:
	var out: Array = s._layers.keys().filter(func(l: String) -> bool: return float((s._layers[l] as Array)[0]) > 0.5)
	out.sort()
	return out


## Something hunts near him on the road: the music comes to its phrase's end, and it is still until it is gone.
func _hunted() -> void:
	var st: Dictionary = await _stage(6)
	var s := st["s"] as ScoreVoice
	var road := COUNTRY.merged({"road_m": 2.0, "danger": 0.0}, true)
	await _play(st, [[90, road]])
	_check(String(s.now.get("id", "")) == "road_day", "the road has its piece (%s)" % s.row())
	var begun := s.log_.filter(func(e: Dictionary) -> bool: return e["what"] == "begin").size()
	await _play(st, [[30, road.merged({"danger": 0.5}, true)]])
	_check(s.now.is_empty() and s.state == "hunted", "wolves thirty metres off: it has left off within half a minute")
	var end: Dictionary = s.log_.filter(func(e: Dictionary) -> bool: return e["what"] == "end").back()
	_check(_off_the_line(s, "road_day", float(end["at"]), false) < 0.1 and String(end["how"]) == "a phrase's end", "and not in the middle of a phrase (%s)" % end)
	await _play(st, [[200, road.merged({"danger": 0.5}, true)]])
	_check(s.log_.filter(func(e: Dictionary) -> bool: return e["what"] == "begin").size() == begun, "while they are there nothing begins")
	await _play(st, [[3, road.merged({"danger": 1.0, "in_fight": true}, true)]])
	_check(String(s.now.get("id", "")) == "fight", "the first blow: the fight's music, out of silence")
	var f := SoundFacts.new(0)
	_set_facts(f, road.merged({"danger": 0.5}, true))
	_check(String(ScoreWhy.of(f, "", false, 14.0)["state"]) == "road", "planted: without its number the danger is not heard")
	_set_facts(st["f"], {"danger": 0.0, "peril": 0.0})
	st["host"].queue_free()


## The wild has another music in another kind of country, and every biome has one.
func _lands() -> void:
	var st: Dictionary = await _stage(9)
	var s := st["s"] as ScoreVoice
	var by := {}
	for b: Dictionary in (DataRoot.load_json("biomes/_index.json") as Dictionary)["biomes"]:
		_set_facts(st["f"], {"biome": String(b["id"])})
		var ids := s.ids_for("wild")
		_check(ids.size() == 1 and s.pieces.has(ids[0]), "the wild of %s has its piece: %s" % [b["id"], ids])
		by.get_or_add(ids[0] if not ids.is_empty() else "", []).append(b["id"])
	_check(by.size() == 8 and (by["wild"] as Array).has("temperate_meadow") and (by["wild@cold"] as Array).has("tundra"), "eight lands by ear: %s" % [by.keys()])
	_set_facts(st["f"], {"biome": "a_mods_own"})
	_check(s.ids_for("wild") == ["wild"] as Array[String], "a biome nobody knows has the score as it is written")
	s._lands["tundra"] = "no_such_land"                   # planted
	_set_facts(st["f"], {"biome": "tundra"})
	_check(s.ids_for("wild") == ["wild"] as Array[String], "planted: a land without its file does not make the wild silent")
	_set_facts(st["f"], {"biome": "temperate_meadow"})
	st["host"].queue_free()


# ---- ballads --------------------------------------------------------------------------------------------------------

func _ballads() -> void:
	var st: Dictionary = await _stage(4)
	var s := st["s"] as ScoreVoice
	var peoples: Array = ((DataRoot.load_json("cultures/_index.json") as Dictionary)["cultures"] as Array).map(func(c: Dictionary) -> String: return String(c["id"]))
	var lacks: Array[String] = []
	for p: String in peoples:
		var row: Dictionary = s.pieces.get("ballad@" + p, {})
		if row.is_empty() or (row.get("layers", []) as Array).is_empty() or (row.get("lines_ms", []) as Array).size() < 4:
			lacks.append(p)
	_check(lacks.is_empty() and peoples.size() >= 11, "every people has a ballad with a singer and its lines (%s lack it)" % [lacks])
	var bank := st["bank"] as SoundBank
	var man := {"pos": Vector3(3, 0, 0), "plays": true, "sings": "man", "name": "Pip"}
	s.players.add("pip", func() -> Dictionary: return man)
	s.players.words_fn = func(_h: Node) -> Array: return ["Barefoot came the bread to Belorgard.", "Who broke the granary door?"]
	var home := COUNTRY.merged({"town": "home", "town_near": 1.0, "people": "hearthfolk", "pos": Vector3.ZERO}, true)
	var sung := await _until_sung(st, home)
	_check(sung == "ballad@hearthfolk" and s.players.singing == "man", "he sings his own people's ballad with a man's voice (%s)" % s.players.row())
	var both := s.players._p.stream as AudioStreamSynchronized
	_check(both != null and both.stream_count == 2 and absf(both.get_sync_stream(0).get_length() - both.get_sync_stream(1).get_length()) < 0.01, "voice and hands are one stream of one length")
	bank.clear_slot_logs()
	await _play(st, [[70, home]])
	var caps := bank.captions_for_slot(0).filter(func(c: Dictionary) -> bool: return c["cue_name"] == &"bark_singer")
	_check(caps.size() == 2 and String(caps[0]["speaker"]) == "Pip" and String(caps[0]["raw_text"]).begins_with("Barefoot"), "the world's songs are shown under it, a line each, under his name (%d)" % caps.size())
	# Between ballads there are tunes for hands alone.
	var tunes := s.log_.filter(func(e: Dictionary) -> bool: return e["what"] == "tune")
	await _play(st, [[400, home]])
	tunes = s.log_.filter(func(e: Dictionary) -> bool: return e["what"] == "tune")
	var with_voice := tunes.filter(func(e: Dictionary) -> bool: return e["sung"] != "").size()
	_check(with_voice >= 2 and with_voice < tunes.size(), "not every tune is sung: %d of %d" % [with_voice, tunes.size()])
	# Who does not sing plays only.
	man["sings"] = ""
	var before := with_voice
	await _play(st, [[80, home]])
	s.log_.clear()
	await _play(st, [[300, home]])
	_check(s.log_.filter(func(e: Dictionary) -> bool: return e["what"] == "tune" and e["sung"] != "").is_empty(), "who does not sing, plays (before: %d sung)" % before)
	# Another people, another song; behind a wall no word is made out.
	man["sings"] = "either"
	man["within"] = true
	var far := home.merged({"town": "t3", "people": "fjordfolk"}, true)
	bank.clear_slot_logs()
	sung = await _until_sung(st, far)
	await _play(st, [[60, far]])
	_check(sung == "ballad@fjordfolk", "in a town of the fjordfolk it is theirs (%s)" % sung)
	_check(s.players.behind and bank.captions_for_slot(0).filter(func(c: Dictionary) -> bool: return c["cue_name"] == &"bark_singer").is_empty(), "through a wall one hears that somebody sings, not what")
	_check(s.players.voice_for("ballad@fjordfolk", "woman") == "" and s.players.voice_for("ballad@hearthfolk", "woman") == "woman", "planted: a voice the song has not is not claimed")
	_set_facts(st["f"], {"people": ""})
	st["host"].queue_free()


func _until_sung(st: Dictionary, facts: Dictionary) -> String:
	var s := st["s"] as ScoreVoice
	for k in 1200:
		await _play(st, [[0.5, facts]])
		if s.players.singing != "" and s.players.tune != "" and s.players.tune.ends_with(String(facts["people"])):
			return s.players.tune
	return ""


# ---- the tavern -----------------------------------------------------------------------------------------------------

func _tavern() -> void:
	var st: Dictionary = await _stage(4)
	var s := st["s"] as ScoreVoice
	var host := st["host"] as Node3D
	var man := {"pos": Vector3(6, 0, 0), "plays": false}
	var home := COUNTRY.merged({"town": "home", "town_near": 1.0, "pos": Vector3.ZERO}, true)
	await _play(st, [[20, home]])
	_check(s.players.tune == "", "nobody plays: no tune")
	_check(String(s.now.get("id", "")) == "home", "and the village has its own music")
	s.players.add("pip", func() -> Dictionary: return man)
	await _play(st, [[3, home]])
	_check(s.players.who == "", "he sits there with his mug: no tune")
	man["plays"] = true
	for k in 100:
		await _play(st, [[0.5, home]])
		if s.players.tune != "":
			break
	_check(s.players.tune != "" and s.players._p.global_position.distance_to(Vector3(6, 1.2, 0)) < 0.01, "he plays: a tune, from where he sits (%s)" % s.players.row())
	_check(s.now.is_empty() and s.heard_count() == 1, "and no other music over it")
	var first := s.players.tune
	var seen := {}
	for k in 600:
		await _play(st, [[0.5, home]])
		if s.players.tune != "":
			seen[s.players.tune] = true
	_check(seen.size() >= 4, "in five minutes he plays several tunes, not one (%s after %s)" % [seen.keys(), first])
	for k in 100:
		await _play(st, [[0.5, home]])
		if s.players.tune != "":
			break
	var brawl: Dictionary = await _play(st, [[20, home.merged({"in_fight": true}, true)]])
	_check(s.players.tune == "" and String(s.now.get("id", "")) == "fight" and float(brawl["over"]) <= ONE_PIECE_S, "a brawl: he puts the lute down, and only then the fight's music")
	for k in 200:
		await _play(st, [[0.5, home]])
		if s.players.tune != "":
			break
	man["plays"] = false
	await _play(st, [[0.7, home]])
	_check(s.players.tune == "" and s.heard_count() == 0, "his hands stop: the tune stops")
	man["plays"] = true
	await _play(st, [[2, home]])
	await physics_frame
	await physics_frame
	await _play(st, [[1, home]])
	_check(not s.players.behind and s.players._p.attenuation_filter_cutoff_hz > 5000.0, "in one room it is clear")
	var wall := StaticBody3D.new()                           # planted: the same place with a wall between
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.3, 6, 6)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(3, 1, 0)
	host.add_child(wall)
	await physics_frame
	await physics_frame
	await _play(st, [[1, home]])
	_check(s.players.behind and s.players._p.attenuation_filter_cutoff_hz < 1000.0, "behind a wall it is dull")
	_set_facts(st["f"], {"pos": Vector3(200, 0, 0)})
	await _play(st, [[1, {}]])
	_check(s.players.who == "", "far off, nothing")
	host.queue_free()
