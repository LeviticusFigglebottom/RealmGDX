extends SceneTree
## Cloud CT, spec row P50: from a default New Journey the player knocks at Belorgard's ordinary homes, goes in by the
## interact key and sees by the furniture who lives there.
##   HO0  New Journey boots by the buttons; at least three homes have an inside
##   per home (n, s, nw, ne):
##   HO1  at the door the prompt names the house; the card names everybody who lives there, and says rightly who is in
##   HO2  "go in" sets him down inside, on the floor, and he can walk on from there (his own body, pushed 0.8 m); nobody fell
##   HO3  the pieces inside answer the key, each with words; three or more of them, at least two that are this house's own
##   HO4  the key at the doorway sets him outside again
##   then:
##   HO5  the journal tells who lives in each house he looked at closely
##   HO6  two homes told apart with the names hidden: no piece says the same in two houses
##   HO7  by day going in is no deed; at night, on people asleep, it is a Trespass, once and no more the same night
##   HO7p planted: with the household awake the same step is no Trespass
##   HO8  quick save and quick load keep what he has seen
##   godot --headless --path game --script res://tests/townlife/test_town_home_journey.gd
## Scaffolding: he is moved from door to door by the driver's run; the clock is moved to the night by ValleyOrientation.

const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var D: RefCounted
var v: LivingValley
var hv: HomeVisits


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _to_door(h: Dictionary) -> void:
	await D.run_to((h["door"] as Vector3) + (h["out"] as Vector3) * 1.3, h["door"])
	await D.frames(3)


func _choose(id: String) -> void:
	hv._card.choice_selected.emit(id)
	await D.frames(20)


func _trespasses() -> int:
	return v.session.deeds.log.filter(func(d: Dictionary) -> bool: return String(d.get("kind", "")) == "Trespass").size()


## Pushes his own body `m` metres along `dir` through whatever stands there; how far it came.
func _push(dir: Vector3, m: float) -> float:
	var a := v.player_actor.global_position
	for _i in int(m / 0.05):
		v.player_actor.move_and_collide(dir * 0.05)
	var b := v.player_actor.global_position
	return Vector2(b.x - a.x, b.z - a.z).length()


func _visit(site: String, h: Dictionary) -> Dictionary:
	var out := {"words": {}}
	await _to_door(h)
	var name := String(hv.vars_of(v, site)["name"])
	var pr: String = D.prompt()
	await D.press(&"interact")
	var people := hv.household(v, site)
	var said := String((hv.last_card.get("facts", [{"v": ""}]) as Array)[0]["v"])
	var st := hv.home_state(v, site)
	var in_words: String = HomeVisits.word({"home": "sub_home", "out": "sub_out", "asleep": "sub_night", "resting": "sub_resting"}[st])
	_gate("HO1 " + site, pr.contains(name) and hv.card_open() and not people.is_empty() and people.all(func(p: Dictionary) -> bool: return said.contains(String(p["name"])))
		and String(hv.last_card["subtitle"]) == in_words, "'%s'; %s; %s" % [pr, in_words, said])
	var falls := v.world.fall_net.respawns
	await _choose("go_in")
	await D.frames(40)
	var at := v.player_actor.global_position
	var sill := (h["door"] as Vector3).y
	var went := _push(-(h["out"] as Vector3), 0.8)
	_gate("HO2 " + site, hv.inside_of(v, at) == site and absf(at.y - sill) < 0.6 and went > 0.5 and v.world.fall_net.respawns == falls, "inside, on the floor, and walks on",
		"%.2f m over the sill, %.2f m further" % [at.y - sill, went])
	var own := 0
	var dumb: Array = []
	for i in (h["looks"] as Array).size():
		var lk: Dictionary = h["looks"][i]
		var kind := HomeVisits.plain_kind(String(lk["kind"]))
		if HomeVisits.look_text(site, kind) == "" or (out["words"] as Dictionary).has(kind):
			continue
		v.world.teleport_player(v.player_actor, (lk["pos"] as Vector3) + Vector3(0, 0.1, 0))
		await D.frames(6)
		hv.last_text = ""
		await D.press(&"interact")
		await D.frames(2)
		if hv.last_text == "":
			dumb.append("%s: '%s' at %s, inside %s" % [kind, D.prompt(), str((lk["pos"] as Vector3) - (h["door"] as Vector3)), hv.inside_of(v, v.player_actor.global_position)])
			continue
		out["words"][kind] = hv.last_text
		own += int(((HomeVisits.doc()["homes"][site] as Dictionary)["looks"] as Dictionary).has(kind))
	var stands: Array = (h["looks"] as Array).map(func(lk: Dictionary) -> String: return HomeVisits.plain_kind(String(lk["kind"])))
	var dead: Array = ((HomeVisits.doc()["homes"][site] as Dictionary)["looks"] as Dictionary).keys().filter(func(k: String) -> bool: return not stands.has(k))
	_gate("HO3 " + site, dead.is_empty() and dumb.is_empty() and (out["words"] as Dictionary).size() >= 3 and own >= 2, "%d pieces answer, %d of them this house's own" % [(out["words"] as Dictionary).size(), own],
		"%s; silent %s; words for what is not there %s" % [str((out["words"] as Dictionary).keys()), str(dumb), str(dead)])
	v.world.teleport_player(v.player_actor, (h["door"] as Vector3) - (h["out"] as Vector3) * 0.6 + Vector3(0, 0.1, 0))
	await D.frames(6)
	LJ.face(v, (h["door"] as Vector3) + (h["out"] as Vector3) * 3.0)
	await D.frames(3)
	var pr_out: String = D.prompt()
	await D.press(&"interact")
	await D.frames(20)
	_gate("HO4 " + site, hv.inside_of(v, v.player_actor.global_position) == "", "the key at the doorway sets him outside", pr_out)
	return out


func _run() -> void:
	D = TD.new(self, "town_home_journey")
	var j: Dictionary = await D.boot()
	v = D.v
	if not bool(j.get("ok", false)):
		_gate("HO0", false, "New Journey boots", str(j))
		quit(1)
		return
	var orient := ValleyOrientation.of(v)
	if orient != null and orient.has_method(&"choose"):
		orient.choose("skip")   # the guided road's offer, set aside by its button
	hv = ValleyLife.of(v).provider("home_visits") as HomeVisits
	var hs := hv.homes(v).duplicate()
	for t: String in hs.keys():
		if HomeVisits.trade_of(t) != "":
			hs.erase(t)              # the trade houses came later and answer another card: test_town_trade_rooms has them
	_gate("HO0", hs.size() >= 3, "New Journey boots; %d homes have an inside" % hs.size(), str(hs.keys()))
	var before := _trespasses()
	var said: Dictionary = {}
	var same: Array = []
	var journal_n := 0
	for site: String in hs.keys():
		var r := await _visit(site, hs[site])
		for t: String in (r["words"] as Dictionary).values():
			if said.has(t) and not (HomeVisits.doc()["looks"] as Dictionary).values().has(t):
				same.append("%s, %s: %s" % [said[t], site, t])
			said[t] = site
	for je: Dictionary in v.session.surfaces.player_state(v.local_slot).get("journal", []):
		journal_n += int(String(je.get("title", "")).begins_with(HomeVisits.word("known_title").get_slice("{", 0)))
	_gate("HO5", journal_n >= mini(3, hs.size()), "the journal tells of %d houses" % journal_n, "refused: '%s'; %s" % [hv.last_refusal, str((v.session.surfaces.player_state(v.local_slot).get("journal", []) as Array).map(func(e: Dictionary) -> String: return String(e.get("title", "?"))).slice(-6))])
	_gate("HO6", said.size() >= hs.size() * 3 and same.is_empty(), "%d different things seen; no house's own words in another" % said.size(), str(same))
	# ---- the night
	var day_deeds := _trespasses() - before
	var site0 := ""
	for _i in 30:
		for site: String in hs.keys():
			if hv.home_state(v, site) == "asleep":
				site0 = site
		if site0 != "":
			break
		ValleyOrientation.pass_minutes(v, 60)
		await D.frames(90)
	var n0 := _trespasses()
	if site0 != "":
		await _to_door(hs[site0])
		await D.press(&"interact")
		await _choose("go_in")
		await D.frames(90)
	var n1 := _trespasses()
	await D.frames(120)
	_gate("HO7", site0 != "" and day_deeds == 0 and n1 == n0 + 1 and _trespasses() == n1, "by day no deed; at %.1f h, on people asleep, one Trespass and no second" % TownLife.hour_of(v),
		"%s: day %d, night %d then %d" % [site0, day_deeds, n1 - n0, _trespasses() - n1])
	# The same step on people who are up: the household is made to sit awake for a second, and the night's mark is wiped.
	var r := hv._residents(v)
	var acts: Dictionary = {}
	for a: ValleyResidents.Agent in r.agents:
		if String(a.person.get("home", "")) == site0:
			acts[a] = a.act
			a.act = {}
	(TownLifeLog.of(v.session).part(v.local_slot, HomeVisits.PART).get("woken", {}) as Dictionary).clear()
	await D.frames(60)
	var awake := hv.home_state(v, site0)
	var n2 := _trespasses()
	for a: ValleyResidents.Agent in acts.keys():
		a.act = acts[a]
	await D.frames(60)
	_gate("HO7p", awake == "home" and n2 == n1 and _trespasses() == n1 + 1, "planted: with the household awake it is no Trespass; asleep again, it is", "%s, %d, %d" % [awake, n2 - n1, _trespasses() - n1])
	var seen := RealmRng.canonical_json(hv._seen(v))
	await D.press(&"quick_save")
	await D.frames(6)
	hv._seen(v).clear()
	await D.press(&"quick_load")
	await D.frames(40)
	v = D.launcher.active_world as LivingValley if D.launcher.active_world is LivingValley else v
	D.v = v
	hv = ValleyLife.of(v).provider("home_visits") as HomeVisits
	_gate("HO8", seen.length() > 10 and RealmRng.canonical_json(hv._seen(v)) == seen, "quick save and quick load keep what he has seen")
	print("TOWN HOME JOURNEY: %d/%d passed" % [checks - fails, checks])
	await D.finish()
	quit(1 if fails > 0 else 0)
