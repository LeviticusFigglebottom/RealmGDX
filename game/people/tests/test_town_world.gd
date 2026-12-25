extends SceneTree
## Cloud PR gate: the town's people speak of the realm, ruler, laws and dangers of the world they really stand in.
##   TW01 the store's ruler and realm are the Chronicle's own, in every preset (not the cast file's)
##   TW02 the six worlds do not read alike: what a line may ask for differs between any two of them
##   TW03 the ruler topic is offered and answers with the live ruler's world; the six answers differ
##   TW04 a world of the player's own rules (Old Empire with very many monsters, magic banned) speaks of them
##   TW05 every pool of world.json has a line that can be said in every one of the six worlds
##   TW07 three hundred draws of the notice board: the jobs that hang there differ between any two worlds, and lean as told
##   TW08 planted fault: without the lean the Dark Age's board has no more threats than an even one
##   TW09 strangers are told of the ruler or the danger unasked; hopes differ by world; small talk sees the true sky
##   TW06 planted fault: with the cast's constants, as before, all six read the same
##
##   godot --headless --path game --script res://people/tests/test_town_world.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Ctx := preload("res://dialogue/dialogue_context.gd")
const PRESETS: Array[String] = ["old_empire", "shattered_provinces", "free_cities", "frontier_colonies", "daggerfall_classic", "dark_age"]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _boot(preset: String, own := {}) -> ValleySession:
	var vs := ValleySession.new()
	var r := vs.boot({"preset": preset, "seed": 11, "jump_in_year": 5, "config_overrides": own})
	if not bool(r.get("ok", false)):
		push_error("boot %s: %s" % [preset, str(r.get("error", ""))])
	vs.deeds.ensure()
	vs.deeds.update_town_pressure()
	return vs


func _speakers(vs: ValleySession, n: int) -> Array:
	var ids: Array = vs.deeds.store.persons.keys().filter(func(i: int) -> bool: return String(vs.deeds.store.token(int(vs.deeds.store.persons[i].get("role", 0)))).begins_with("role."))
	ids.sort()
	return ids.slice(0, n)


## What `n` residents answer to "What do you make of the rulers here?".
func _answers(vs: ValleySession, n := 6) -> Array:
	var out: Array = []
	var pid := int(vs.game_session.slots.person_of(0))
	for id: int in _speakers(vs, n):
		var o: Dictionary = vs.deeds.dialogue.choose(pid, id, "open")
		if not str(o.get("menu", [])).contains("topic:ruler"):
			continue
		var r: Dictionary = vs.deeds.dialogue.choose(pid, id, "topic:ruler")
		out.append((r.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l.get("text", ""))))
	return out


## The kinds the world's board would post over many draws (the director's own choice, day after day).
func _board(vs: ValleySession, lean: bool) -> Dictionary:
	var d: Object = vs.quest_board.ensure_density()
	if not lean:
		d.set("kind_lean", {})
	var out := {}
	var none: Array[Dictionary] = []
	for day in 300:
		d.set("next_situation_id", 600000 + day)
		var k := String(d.call("_pick_kind_for_spawn", vs.active_settlement_id, none, 1000 + day * 40))
		out[k] = int(out.get(k, 0)) + 1
	return out


func _share(h: Dictionary, kinds: Array) -> float:
	var n := 0
	var all := 0
	for k: String in h:
		all += int(h[k])
		n += int(h[k]) if k in kinds else 0
	return float(n) / maxf(1.0, float(all))


func _go() -> void:
	await process_frame
	var u = U.new("town_world")
	var info := {}
	var said := {}
	var wrong := []
	var dead := []
	for p: String in PRESETS:
		var vs := _boot(p)
		var st: Object = vs.deeds.store
		var si: Dictionary = st.settlement_info
		info[p] = si["world"]
		var owner := 0
		for s: Dictionary in vs.chronicle.call(&"get_settlements"):
			if int(s["id"]) == vs.active_settlement_id:
				owner = int(s.get("owner", 0))
		for r: Dictionary in vs.chronicle.call(&"get_realms"):
			if int(r["id"]) == owner and (si["ruler"] != r["leader_name"] or si["faction"] != r["name"]):
				wrong.append([p, si["ruler"], r["leader_name"]])
		if String(si["ruler"]).contains("Ser Aldric of Belorgard"):
			wrong.append([p, "the cast's lord"])
		said[p] = _answers(vs)
		var g: Object = vs.deeds.dialogue.grammar
		var c: Dictionary = Ctx.bark_ctx(st, int(_speakers(vs, 1)[0]))
		for sym: String in ["world.rule.%s" % si["world"]["rule"], "world.fear", "world.ways"]:
			if String(g.realise(sym, c, 7, {})) == "":
				dead.append([p, sym])
		print("%s: %s | %s | %s\n   %s" % [p, si["ruler"], si["faction"], str(si["world"]), str((said[p] as Array).slice(0, 2))])
	u.check(wrong.is_empty(), "TW01 the ruler and realm are the Chronicle's", wrong)
	var same := []
	for i in PRESETS.size():
		for k in range(i + 1, PRESETS.size()):
			if str(info[PRESETS[i]]) == str(info[PRESETS[k]]):
				same.append([PRESETS[i], PRESETS[k]])
	u.check(same.is_empty(), "TW02 no two worlds read alike", same)
	var uniq := {}
	for p: String in PRESETS:
		uniq[str(said[p])] = true
	u.check(PRESETS.all(func(p: String) -> bool: return (said[p] as Array).size() >= 4) and uniq.size() == 6, "TW03 the ruler topic answers, and the six answers differ",
		PRESETS.map(func(p: String) -> int: return (said[p] as Array).size()))
	var own := _boot("old_empire", {"monsters.pressure": "very_high", "magic.legality": "banned"})
	var osi: Dictionary = own.deeds.store.settlement_info
	u.check(int(osi["world"]["wild"]) == 4 and (osi["policies"] as Array).has("magic_ban") and str(_answers(own)) != str(said["old_empire"]),
		"TW04 the player's own rules are spoken of", osi["world"])
	u.check(dead.is_empty(), "TW05 no pool is empty in any world", dead)
	var hope := {}
	for p: String in PRESETS:
		hope[p] = [3, 4, 5].map(func(i: int) -> String: return TownWorld.hope(info[p], i))
	var sky := _boot("dark_age")
	var talk: Object = sky.deeds.dialogue
	sky.weather_sim.set_weather_override("snow")
	var seen := String(talk.overrides_for(0).get("weather", ""))
	sky.weather_sim.set_weather_override("overcast")
	var pid := int(sky.game_session.slots.person_of(0))
	var told := 0
	var opened := []
	for id: int in _speakers(sky, 14):
		var ls: Array = (talk.choose(pid, id, "open") as Dictionary).get("lines", [])
		opened.append(ls.map(func(l: Dictionary) -> String: return String(l.get("text", ""))))
		told += 1 if ls.any(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "town") else 0
	print("strangers told: %d of %d %s" % [told, opened.size(), str(opened.slice(0, 6))])
	u.check(seen == "snow" and String(talk.overrides_for(0).get("weather", "")) == "cloudy" and told >= 4 and hope["dark_age"] != hope["old_empire"]
		and hope["frontier_colonies"] != hope["free_cities"], "TW09 told unasked, hopes by world, the true sky", [seen, told, hope])
	var hung := {}
	for p: String in PRESETS:
		hung[p] = _board(_boot(p), true)
		print("board %s: %s" % [p, str(hung[p])])
	var alike := []
	for i in PRESETS.size():
		for k in range(i + 1, PRESETS.size()):
			if str(hung[PRESETS[i]]) == str(hung[PRESETS[k]]):
				alike.append([PRESETS[i], PRESETS[k]])
	var even := _board(_boot("dark_age"), false)
	u.check(alike.is_empty() and _share(hung["dark_age"], ["threat", "missing_person", "heresy"]) > _share(hung["old_empire"], ["threat", "missing_person", "heresy"]),
		"TW07 the notice board hangs this world's own troubles", [alike, hung])
	u.check(_share(even, ["threat", "missing_person", "heresy"]) < _share(hung["dark_age"], ["threat", "missing_person", "heresy"]), "TW08 planted fault: without the lean it does not", even)
	var cast := {}
	for p: String in ["old_empire", "dark_age"]:
		cast[JSON.stringify(preload("res://people/valley_people.gd").build(11, 0, {}).settlement_info)] = true
	u.check(cast.size() == 1 and JSON.stringify(info["old_empire"]) != JSON.stringify(info["dark_age"]), "TW06 planted fault: the cast's constants are the same in every world", cast.size())
	await process_frame
	quit(u.finish())
