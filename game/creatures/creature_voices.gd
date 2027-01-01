class_name CreatureVoices
extends RefCounted
## When the animals call, how loud, and what the caption says. It watches the animals the valley already has (the yard,
## the herds, the mules on the road, the wolves) and speaks for them; they do not know of it. Everything that can be
## tuned is data (data/ai/animal_voices.json); the cues are game/audio/creature_sounds.json.
##
##   idle    now and then, by day or by night as the species does; never two of one species close together
##   clip    with a clip that has a sound: the cockerel's crow, the dog's bark, a hen's wings
##   greet   to somebody who comes near quietly
##   alarm   as it runs; a flock's alarm is one or two voices, not all of them
##   foot    by the metres it goes, near the listener only
## A call is played where the animal stands through WorldAudioBridge, so the volume settings and the caption settings
## hold. Captions are for the player who cannot hear: near calls, seldom, and never over one that is up.

const POLL_S := 0.1
const FORGET_M := 12.0          # beyond the reach of its calls by this much, an animal's record stops being kept up

var play: Callable              # (cue, pos, db, reach, pitch, caption) -> void
var caption_free: Callable      # () -> bool: no caption is up
var world_seed := 1
var now := 0.0
## What was said, newest last (tests and tools): {species, kind, cue, pos, dist, db, caption, t}
var said: Array[Dictionary] = []
var counts := {"idle": 0, "clip": 0, "greet": 0, "alarm": 0, "foot": 0, "captions": 0, "fight": 0}
## () -> Array of fighting rows ({id, kind, pos, state, hp, fallen}: a bestiary's get_lock_on_candidates) for the
## beasts of a dungeon; their wind-up, hurt and death are spoken like the wolves' (`windup`, `hurt`, `kill` rows).
var fighters: Callable
## (ear) -> Array of [id, body, pos, clip, running]: the beasts of the open country near the ear (RegionFaunaView.heard).
var country: Callable

var _doc: Dictionary = {}
var _rules: Dictionary = {}
var _species: Dictionary = {}
var _kin: Dictionary = {}
var _rec: Dictionary = {}        # animal id -> {p, acc, state, clip, idle, rest, n}
var _last_kind: Dictionary = {}  # "species/kind" -> when
var _last_var: Dictionary = {}   # cue -> variant played last
var _last_idle := -1000.0
var _last_caption := -1000.0
var _caption_at: Dictionary = {} # caption text -> when
var _wait := 0.0
var _n := 0
var _ear := Vector3.INF
var _night := false
var told := {}                    # species whose wind-up voice combat-feel's tell already gives


func _init(p_seed: int = 1) -> void:
	world_seed = p_seed
	_doc = AiData.load_doc("animal_voices")
	_rules = _doc.get("rules", {}) as Dictionary
	_species = _doc.get("species", {}) as Dictionary
	_kin = _doc.get("kin", {}) as Dictionary
	# combat-feel's sound tell (impact_feel.json audio.telegraph_tell.by_kind) is the wind-up's voice when it names this
	# species' own wind-up cue: then it is not said here as well (one growl, one hiss).
	var tells: Variant = ((CombatData.combat("impact_feel").get("audio", {}) as Dictionary).get("telegraph_tell", {}) as Dictionary).get("by_kind", {})
	for kind: String in _species:
		var wu: Variant = ((_species[kind] as Dictionary).get("windup", {}) as Dictionary).get("cue")
		if wu is String and tells is Dictionary and String((tells as Dictionary).get(kind, "")).begins_with(String(wu)):
			told[kind] = true


func _f(id: int, lo: float, hi: float) -> float:
	_n += 1
	return RealmRng.draw_float_range(world_seed, id, RealmRng.STREAM_CNT_TEXT, _n, 0, lo, hi)


## One frame. `ear` is where the listener stands; `gait` how he moves (WildlifeHerds.gait_of).
func tick(dt: float, ear: Vector3, gait: String, night: bool, yards: Array[YardAnimals], wild: WildlifeHerds, traffic: RoadTraffic, combat: Object) -> void:
	now += dt
	if not _due.is_empty():
		_come_down()                      # on the beat, not at the next look round
	_wait += dt
	if _wait < POLL_S:
		return
	_wait = 0.0
	_ear = ear
	_night = night
	for yard in yards:                    # every settlement's animals share this one clock and its pauses
		if yard == null or not is_instance_valid(yard):
			continue
		for b in yard.beasts:
			_watch(b.id, b.species, Vector3(b.pos.x, b.y, b.pos.y), int(b.mode), b.clip, b.mode == YardAnimals.Mode.FLEE, gait)
	if wild != null:
		for a in wild.animals:
			var bolting := a.state == WildlifeHerds.FLEE and a.delay <= 0.0
			_watch(a.id, String(WildlifeHerds.CREATURE[a.species]), Vector3(a.pos.x, a.y + a.lift, a.pos.y), a.state, "", bolting, "")
	if traffic != null:
		for g in traffic.groups:
			if g.mules > 0:
				_watch(g.id, "mule", g.pos, 0, "", false, gait)
	if country.is_valid():
		for w: Array in (country.call(ear) as Array):
			_watch(int(w[0]), String(w[1]), w[2] as Vector3, 0, String(w[3]), bool(w[4]), "")
	if combat != null and is_instance_valid(combat):
		_watch_pack(combat.get(&"_wolves"))
		_watch_stags(combat.get(&"_stags"))
	if fighters.is_valid():
		watch_fighters(fighters.call() as Array)


## A dungeon's fighting beasts (rows as `fighters` gives them). Only kinds with a row in animal_voices.json speak.
func watch_fighters(rows: Array) -> void:
	_come_down()
	for row: Dictionary in rows:
		var kind := String(row.get("kind", ""))
		var sp: Dictionary = _species.get(kind, {}) as Dictionary
		if sp.is_empty():
			sp = _monster(kind)
		if sp.is_empty():
			continue
		var id := AiData.key_id(String(row.get("id", "")))
		var r: Dictionary = _rec.get(id, {}) as Dictionary
		if r.is_empty():
			r = {"state": "", "hp": float(row.get("hp", 0.0)), "alive": not bool(row.get("fallen", false)), "hurt_t": -1000.0}
			_rec[id] = r
		var p := (row.get("pos", Vector3.ZERO) as Vector3) + Vector3(0.0, float(sp.get("mouth_m", 0.5)), 0.0)
		var aggro := bool(row.get("aggro", false))
		if aggro and not bool(r.get("aggro", false)) and sp.has("notice") and now - float(_last_kind.get(kind + "/notice", -1000.0)) > NOTICE_GAP_S:
			_say(id, kind, sp, "notice", p, p.distance_to(_ear), "fight")
		r["aggro"] = aggro
		var leaping := bool(row.get("leaping", false))
		if leaping:
			_leaps(id, kind, r, row)
		if bool(r.get("leaping", false)) and not leaping:       # it has come down from its ledge
			_due.append({"t": now, "id": id, "species": kind, "p": row.get("pos", Vector3.ZERO), "h": float(row.get("height", 3.0)), "much": 1.0})
		r["leaping"] = leaping
		r["unhurt"] = bool(row.get("unhurt", false))
		_fight_voice(id, kind, sp, r, String(row.get("state", "")), not bool(row.get("fallen", false)), float(row.get("hp", 0.0)), p)


## A beast that lets one know before it fights (WildBestiary.warned): `how` is "warn" or "charge". Its own call, that of its
## kin, or its wind-up's growl.
func warning(species: String, at: Vector3, how: String) -> bool:
	var sp: Dictionary = _species.get(species, {}) as Dictionary
	if sp.is_empty():
		sp = _monster(species)
	var kind := how if sp.has(how) else "windup"
	return _say(AiData.key_id("%s@%d,%d" % [species, int(at.x), int(at.z)]), species, sp, kind, at, at.distance_to(_ear), "fight")


## One call by name (a spider moving on its web, before it lets go). False when that kind has no such call or it is too far.
func cry(kind: String, call: String, at: Vector3) -> bool:
	var sp: Dictionary = _species.get(kind, {}) as Dictionary
	return not sp.is_empty() and _say(AiData.key_id("%s|%s" % [kind, call]), kind, sp, call, at, at.distance_to(_ear), "fight")


## A monster's calls: its kin's row (animal_voices.json `kin`), as deep as its own figure says (data/creatures `voice`).
const NOTICE_GAP_S := 3.0
var _monsters: Dictionary = {}
func _monster(kind: String) -> Dictionary:
	if not _monsters.has(kind):
		var out := {}
		var v: Dictionary = CreatureLibrary.spec_of(DungeonBestiary.creature_of(kind)).get("voice", {}) as Dictionary
		var row: Dictionary = (_kin.get(String(v.get("kin", "")), {}) as Dictionary).duplicate(true)
		for k: Variant in row:
			(row[k] as Dictionary)["pitch"] = float((row[k] as Dictionary).get("pitch", 1.0)) * float(v.get("pitch", 1.0))
		if not row.is_empty():
			row.merge((_doc.get("arts", {}) as Dictionary).get(kind, {}) as Dictionary, true)
			out = row
			out["mouth_m"] = float(MonsterLook.stature(DungeonBestiary.creature_of(kind)).get("height", 1.0)) * 0.85
		_monsters[kind] = out
	return _monsters[kind] as Dictionary


## A body that comes down is heard, on the very beats at which it strikes the ground (its figure's `falls`): the heavier the
## deeper, the louder and the further.
var _due: Array[Dictionary] = []
func _will_fall(id: int, species: String, p: Vector3) -> void:
	var c := DungeonBestiary.creature_of(species)
	var h := float(MonsterLook.stature(c).get("height", 0.0))
	if h < MonsterPresence.FALLS_M:
		return
	var takes := float((MonsterLook.clips(c).get("dead", {}) as Dictionary).get("cycle_s", 1.2))
	for f: Array in MonsterPresence.falls_of(c):
		_due.append({"t": now + float(f[0]) * takes, "id": id, "species": species, "p": p, "h": h, "bulk": bulk_of(c), "much": float(f[1])})


## Its radius squared times its longer side (m3): what a man, a boar and a troll differ in, when all stand as high as a man.
static func bulk_of(creature: String) -> float:
	var st := MonsterLook.stature(creature)
	return pow(float(st.get("radius", 0.2)), 2.0) * maxf(float(st.get("height", 1.0)), float(st.get("length", 1.0)))


## The row for a body of this height and bulk: "great", "heavy" or "man".
func _falls_as(h: float, bulk: float) -> String:
	var F: Dictionary = _doc.get("fall", {})
	if h >= MonsterPresence.HEAVY_M or bulk >= float(F.get("great_bulk", 2.5)):
		return "great"
	return "heavy" if bulk >= float(F.get("heavy_bulk", 0.15)) else "man"


func _come_down() -> void:
	for i in range(_due.size() - 1, -1, -1):
		var q := _due[i]
		if now < float(q.t):
			continue
		_due.remove_at(i)
		var big := clampf(float(q.h) / 8.0, 0.0, 1.0)
		var how := _falls_as(float(q.h), float(q.get("bulk", 1.0)))
		var take: Array = (_doc.get("fall", {}) as Dictionary).get(how, ["thud_cloth", 0])
		var row := {"cue": String(take[0]), "n": int(take[1]), "reach": 22.0 + 60.0 * big, "db": (-9.0 if how == "man" else -5.0) + 5.0 * big - 7.0 * (1.0 - float(q.much)),
			"pitch": lerpf(1.18, 0.78, clampf(float(q.h) / 12.0, 0.0, 1.0)) if how == "great" else lerpf(1.0, 0.55, big) if how == "man" else 1.0}
		_say(int(q.id), String(q.species), {"fall": row, "mouth_m": 0.1}, "fall", q.p, (q.p as Vector3).distance_to(_ear), "fight")


## A great body throws itself off, and beats its wings if its figure can fly (`leap`): the bigger the louder and the lower.
func _leaps(id: int, kind: String, r: Dictionary, row: Dictionary) -> void:
	var L: Dictionary = _doc.get("leap", {})
	var p: Vector3 = row.get("pos", Vector3.ZERO)
	var h := float(row.get("height", 3.0))
	if not bool(r.get("leaping", false)):
		var beats: Array = (L.get("wings_at_s", []) as Array).duplicate() if MonsterLook.clips(DungeonBestiary.creature_of(kind)).has("fly") else []
		r["beats"] = beats.map(func(s: float) -> float: return now + s)
		_great(id, kind, "off", L, p, h)
	var due: Array = r.get("beats", [])
	if not due.is_empty() and now >= float(due[0]):
		due.pop_front()
		_great(id, kind, "wings", L, p + Vector3(0.0, h * 0.5, 0.0), h)


func _great(id: int, kind: String, what: String, L: Dictionary, p: Vector3, h: float) -> void:
	var take: Array = L.get(what, [])
	if take.size() < 2:
		return
	var big := clampf(h / 8.0, 0.0, 1.0)
	var row := {"cue": String(take[0]), "n": int(take[1]), "reach": 22.0 + 60.0 * big, "db": -5.0 + 7.0 * big, "pitch": lerpf(1.25, 0.9, clampf(h / 12.0, 0.0, 1.0))}
	_say(id, kind, {what: row, "mouth_m": 0.1}, what, p, p.distance_to(_ear), "fight")


## The fight's own calls: a wind-up as it begins, a hurt when the hp drops (not twice within HURT_GAP_S), a death cry.
const HURT_GAP_S := 0.45
func _fight_voice(id: int, species: String, sp: Dictionary, r: Dictionary, st: String, alive: bool, hp: float, p: Vector3) -> void:
	var d := p.distance_to(_ear)
	var was_alive: bool = bool(r.get("alive", alive))
	var was_hp := float(r.get("hp", hp))
	var was_st := String(r.get("fstate", ""))
	r["alive"] = alive
	r["hp"] = hp
	r["fstate"] = st
	if was_alive and not alive:
		_say(id, species, sp, "kill", p, d, "fight")
		_will_fall(id, species, p - Vector3(0.0, float(sp.get("mouth_m", 0.5)), 0.0))
	elif alive and hp < was_hp - 0.01 and now - float(r.get("hurt_t", -1000.0)) >= HURT_GAP_S:
		r["hurt_t"] = now
		if not bool(r.get("unhurt", false)):                  # (what hardly went through does not make him cry)
			_say(id, species, sp, "hurt", p, d, "fight")
	elif alive and st == "windup" and was_st != "windup" and not told.has(species):
		_say(id, species, sp, "windup", p, d, "fight")


## The calls of a species; the young of one have its own, higher, and nobody writes them down.
var _young: Dictionary = {}
func _row_of(species: String) -> Dictionary:
	if _species.has(species) or not species.ends_with("_young"):
		return _species.get(species, {}) as Dictionary
	if not _young.has(species):
		var out := (_species.get(species.trim_suffix("_young"), {}) as Dictionary).duplicate(true)
		for k: Variant in out:
			if out[k] is Dictionary and (out[k] as Dictionary).has("cue"):
				var v := out[k] as Dictionary
				v["pitch"] = float(v.get("pitch", 1.0)) * float(_rules.get("young_pitch", 1.45))
				v.erase("caption")
		_young[species] = out
	return _young[species] as Dictionary


## A call that belongs to a clip is said again while the clip goes on: a rattle does not stop because it was heard once.
func _again(species: String, sp: Dictionary, clip: String) -> bool:
	var kind := String((sp["clips"] as Dictionary)[clip])
	var s := float((sp.get(kind, {}) as Dictionary).get("again_s", 0.0))
	return s > 0.0 and now - float(_last_kind.get(species + "/" + kind, -1000.0)) >= s


func _watch(id: int, species: String, p: Vector3, state: int, clip: String, running: bool, gait: String) -> void:
	var sp := _row_of(species)
	if sp.is_empty():
		return
	var d := p.distance_to(_ear)
	var r: Dictionary = _rec.get(id, {}) as Dictionary
	if d > float(sp.get("reach", 40.0)) + FORGET_M:
		if not r.is_empty():
			r["p"] = Vector3.INF                  # it comes back as if it had stood there: no burst of steps
		return
	if r.is_empty():
		r = {"p": Vector3.INF, "acc": 0.0, "run": running, "clip": clip, "idle": now + _wait_for(id, sp) * _f(id, 0.15, 1.0), "rest": 0.0, "n": 0}
		_rec[id] = r
	var metres := p.distance_to(r["p"]) if r["p"] != Vector3.INF else 0.0
	r["p"] = p
	var fresh_run := running and not bool(r["run"])
	r["run"] = running
	var fresh_clip := clip != String(r["clip"])
	r["clip"] = clip
	if fresh_run:
		_alarm(id, species, sp, p, d)
	elif (sp.get("clips", {}) as Dictionary).has(clip) and _speaks(species, sp, clip, fresh_clip):
		_say(id, species, sp, String((sp["clips"] as Dictionary)[clip]), p, d, "clip")
	elif not running:
		_greet(id, species, sp, r, p, d, gait, state)
		_idle(id, species, sp, r, p, d)
	if metres > 0.0 and metres < 3.0:
		_foot(species, sp, r, p, d, metres, running)


func _speaks(species: String, sp: Dictionary, clip: String, fresh: bool) -> bool:      # a herd that takes one pose together says it with one voice
	var v := sp.get(String((sp["clips"] as Dictionary)[clip]), {}) as Dictionary
	return _again(species, sp, clip) if v.has("again_s") else fresh


func _wait_for(id: int, sp: Dictionary) -> float:
	var ev: Array = (sp.get("idle", {}) as Dictionary).get("every_s", [60.0, 120.0]) as Array
	return _f(id, float(ev[0]), float(ev[1]))


func _idle(id: int, species: String, sp: Dictionary, r: Dictionary, p: Vector3, d: float) -> void:
	if now < float(r["idle"]) or not sp.has("idle"):
		return
	var v: Dictionary = sp["idle"]
	var hours := String(v.get("when", "day"))
	if (hours == "day" and _night) or (hours == "night" and not _night):
		r["idle"] = now + _wait_for(id, sp)
		return
	# Somebody else has just called: it waits its turn instead of calling over them.
	if now - _last_idle < float(_rules.get("idle_gap_s", 2.5)) or now - float(_last_kind.get(species + "/idle", -1000.0)) < float(v.get("gap_s", 10.0)):
		r["idle"] = now + _f(id, 2.0, 7.0)
		return
	r["idle"] = now + _wait_for(id, sp)
	if _say(id, species, sp, "idle", p, d, "idle"):
		_last_idle = now


func _greet(id: int, species: String, sp: Dictionary, r: Dictionary, p: Vector3, d: float, gait: String, state: int) -> void:
	if not sp.has("greet") or now < float(r["rest"]) or _night or not gait in ["sneak", "walk"]:
		return
	var v: Dictionary = sp["greet"]
	# A dog whines as it runs up (its GREET mode); the rest when he is close by.
	var now_greets := state == int(YardAnimals.Mode.GREET) if bool(v.get("runs_up", false)) else d < float(v.get("near_m", 3.0))
	if not now_greets:
		return
	r["rest"] = now + float(v.get("rest_s", 60.0))
	_say(id, species, sp, "greet", p, d, "greet")


func _alarm(id: int, species: String, sp: Dictionary, p: Vector3, d: float) -> void:
	if not sp.has("alarm"):
		return
	var v: Dictionary = sp["alarm"]
	if now - float(_last_kind.get(species + "/alarm", -1000.0)) < float(v.get("gap_s", 4.0)):
		return
	if _say(id, species, sp, "alarm", p, d, "alarm") and sp.has("wings"):
		_say(id, species, sp, "wings", p, d, "")


func _foot(species: String, sp: Dictionary, r: Dictionary, p: Vector3, d: float, metres: float, running: bool) -> void:
	if not sp.has("foot"):
		return
	var v: Dictionary = sp["foot"]
	if d > float(v.get("reach", 12.0)) or (not running and bool(v.get("run_only", false))):
		return
	r["acc"] = float(r["acc"]) + metres
	var stride := float(v.get("run_m", 1.0) if running else v.get("walk_m", 0.5))
	if float(r["acc"]) < stride:
		return
	r["acc"] = fmod(float(r["acc"]), stride)
	_say(int(r["n"]), species, sp, "foot", p, d, "foot")


## The pack: its leader howls when it has seen somebody, and now and then at night; each snarls as it springs, growls
## as it gathers to spring, yelps when hurt and whimpers as it dies (_fight_voice).
func _watch_pack(wolves: Variant) -> void:
	if not (wolves is Array):
		return
	var sp: Dictionary = _species.get("wolf", {}) as Dictionary
	for w: Dictionary in (wolves as Array):
		var id := AiData.key_id(String(w["id"]))
		var st := String(w["state"]) if bool(w["alive"]) else "dead"
		var r: Dictionary = _rec.get(id, {}) as Dictionary
		if r.is_empty():
			r = {"state": st, "idle": now + _wait_for(id, sp) * _f(id, 0.2, 1.0)}
			_rec[id] = r
		var p := (w["pos"] as Vector3) + Vector3(0.0, 0.7, 0.0)
		var d := p.distance_to(_ear)
		var was := String(r["state"])
		r["state"] = st
		var alpha: bool = String(w.get("role", "")) == "alpha" or is_same(w, (wolves as Array)[0])
		var says := String(w.get("wary_says", "")) if st == "patrol" else ""
		var said := String(r.get("says", ""))
		r["says"] = says
		if says != said and says != "":                  # by day it warns him off, and starts on nobody
			_say(id, "wolf", sp, "alarm" if says == "howl" else "warn", p, d, "alarm")
		elif st != was and st == "howl" and alpha:
			_say(id, "wolf", sp, "alarm", p, d, "alarm")
		elif st != was and st == "active":
			_say(id, "wolf", sp, "strike", p, d, "alarm")
		elif alpha and st == "patrol":
			_idle(id, "wolf", sp, r, p, d)
		_fight_voice(id, "wolf", sp, r, st, bool(w["alive"]), float(w.get("hp", 0.0)), p)


func _watch_stags(stags: Variant) -> void:
	if not (stags is Array):
		return
	var sp: Dictionary = _species.get("stag", {}) as Dictionary
	for s: Dictionary in (stags as Array):
		var id := AiData.key_id(String(s["id"]))
		var st := String(s["state"]) if bool(s["alive"]) else "dead"
		var r: Dictionary = _rec.get(id, {}) as Dictionary
		if r.is_empty():
			r = {"state": st, "idle": now + _wait_for(id, sp) * _f(id, 0.2, 1.0)}
			_rec[id] = r
		var p := (s["pos"] as Vector3) + Vector3(0.0, 1.2, 0.0)
		var d := p.distance_to(_ear)
		var was := String(r["state"])
		r["state"] = st
		if st != was and st == "dead":
			_say(id, "stag", sp, "pain", p, d, "alarm")
		elif st != was and st == "fleeing":
			_alarm(id, "stag", sp, p, d)
		elif st == "grazing":
			_idle(id, "stag", sp, r, p, d)


## Speaks one kind of call for an animal at `p`: true when it was played (it is within the call's reach).
func _say(id: int, species: String, sp: Dictionary, kind: String, p: Vector3, d: float, count_as: String) -> bool:
	var v: Dictionary = sp.get(kind, {}) as Dictionary
	var reach := float(v.get("reach", sp.get("reach", 40.0)))
	if v.is_empty() or d > reach:
		return false
	var base := String(v["cue"])
	var of := maxi(1, int(v.get("n", 1)))
	var k := 1 + int(_f(id, 0.0, float(of) - 0.001))
	if of > 1 and k == int(_last_var.get(base, 0)):
		k = 1 + k % of                                # never the same one twice running
	_last_var[base] = k
	var cue := StringName("%s_%d" % [base, k]) if int(v.get("n", 1)) > 0 else StringName(base)
	_last_kind[species + "/" + kind] = now
	var db := float(v.get("db", -10.0))
	var pitch := float(v.get("pitch", 1.0)) * (1.0 + 0.05 * (RealmRng.draw_f01(world_seed, id, RealmRng.STREAM_CNT_TEXT, 7, 7) - 0.5))      # each has its own voice
	var caption := _caption(v, kind, d)
	counts[count_as if counts.has(count_as) else "clip"] = int(counts[count_as if counts.has(count_as) else "clip"]) + 1
	said.append({"species": species, "kind": kind, "cue": cue, "pos": p, "dist": d, "db": db, "caption": caption, "t": now, "id": id})
	if said.size() > 256:
		said.pop_front()
	if play.is_valid():
		play.call(cue, p + Vector3(0.0, float(sp.get("mouth_m", 0.5)) if kind != "foot" else 0.0, 0.0), db, reach, pitch, caption)
	return true


func _caption(v: Dictionary, kind: String, d: float) -> String:
	var text := String(v.get("caption", ""))
	if text == "" or d > float(v.get("caption_m", _rules.get("caption_m", 16.0))):
		return ""
	var gap := float(_rules.get("caption_gap_idle_s", 45.0) if kind in ["idle", "clip"] else _rules.get("caption_gap_s", 12.0))
	if not bool(v.get("always", false)):
		if now - _last_caption < gap or now - float(_caption_at.get(text, -1000.0)) < float(_rules.get("caption_again_s", 180.0)):
			return ""
		if caption_free.is_valid() and not bool(caption_free.call()):
			return ""
	_last_caption = now
	_caption_at[text] = now
	counts["captions"] = int(counts["captions"]) + 1
	return text
