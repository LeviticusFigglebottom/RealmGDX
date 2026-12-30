class_name LordShow
extends RefCounted
## What a lord of a hall shows of his fight: which clip answers to the stroke he is making, and what is left on his body.
##
## The rules put two things in his record: `tell`, the shape of the wind-up now on him (`heavy` PARRY, `sweep` NO PARRY,
## `gaze` LOOK AWAY, "" a plain blow; a named stroke has a clip of its own name), and `turns_s`, how long before it lands
## a false stroke turns into its other shape (0: it is what it seems). `tell` may already have changed when it has turned.
## A body made for this has the clips `rear`/`strike`, `rear2`/`strike2`, `blow` (wind-up to 0.5, then the stroke),
## `feint` and `reel`; any other body is not touched.
##
## Its file also says what one takes from it by hand: `trophy` {parts, bone, at: metres in the body's own frame as it lies,
## low: how high its lowest point is then}, with a coat `taken` (the body without it) and a coat `alone` (it without the body).


static func is_lord(spec: Dictionary) -> bool:
	return spec.has("trophy")


## How bloody a hide is drawn that has bled `blood` (0..1). A few cuts turn a wolf red; a great body shows them and stays what it is.
const BLOOD_ON_THE_GREAT := 0.42

static func blood_on(spec: Dictionary, blood: float) -> float:
	return clampf(blood, 0.0, 1.0) * (BLOOD_ON_THE_GREAT if is_lord(spec) else 1.0)


## Which clip and how far in it, for `clip` "rear" or "strike" at `phase` (a strike's phase: 0.55 is the landing).
## `left_s` until it lands, `whole_s` the whole wind-up, `strike_s` the part of it that is drawn as the stroke itself.
static func stroke(spec: Dictionary, tell: String, turns_s: float, clip: String, phase: float, left_s: float, whole_s: float, strike_s: float) -> Array:
	var clips := spec.get("clips", {}) as Dictionary
	var fe := spec.get("feint", {}) as Dictionary
	if turns_s > 0.0 and not fe.is_empty():
		var turn := float(fe["turn"])
		var end := float(fe["end"])
		if clip == "strike":
			return [String(fe["hit"]), phase] if fe.has("hit") else ["feint", lerpf(end, 1.0, phase)]
		if left_s > turns_s:
			return ["feint", turn * clampf((whole_s - left_s) / maxf(whole_s - turns_s, 0.05), 0.0, 1.0)]
		return ["feint", lerpf(turn, end, clampf((turns_s - left_s) / maxf(turns_s - strike_s, 0.05), 0.0, 1.0))]
	match tell:
		"heavy":
			return [clip, phase]
		"sweep":
			return [clip + "2", phase]
		"gaze":
			if clips.has("gaze"):
				return ["gaze", phase * 0.8 if clip == "rear" else lerpf(0.8, 1.0, phase)]
	if clips.has("blow"):
		return ["blow", phase * 0.5 if clip == "rear" else 0.5 + phase * 0.5]
	return [clip, phase]


## A quick blow is told by the body alone: no word on the screen can be read in that time. So where the wind-up is short the body goes
## up at once and stands there, clear, CLEAR_S before it strikes; the blow falls when it always did. As far as there is time: it is
## never up in less than QUICKEST_S, or it would jump. A longer wind-up is played as it was made. `wind_s`: the wind-up without the
## stroke itself. The false strokes keep their own time (`stroke`).
const CLEAR_S := 0.4
const QUICKEST_S := 0.16
const WINDS := {"rear": 1.0, "rear2": 1.0, "rear_2h": 1.0, "rear_c": 1.0, "rear2_c": 1.0, "blow": 0.5, "gaze": 0.8}      # how far of the clip it is
static var planted_slow := false         # (test: every wind-up spread over its time, as it was)
static var _up_at := {}

static func raise_s(wind_s: float) -> float:
	return maxf(2.0 * (wind_s - CLEAR_S), QUICKEST_S)


static func wound(spec: Dictionary, clip: String, phase: float, wind_s: float) -> float:
	if planted_slow or not WINDS.has(clip) or wind_s < 0.05:
		return phase
	var top := float(WINDS[clip])
	var up := _is_up(spec, clip, top)
	var quick := raise_s(wind_s)
	if up / top * wind_s <= quick:
		return phase
	var t := clampf(phase / top, 0.0, 1.0) * wind_s
	if t >= quick:
		return lerpf(up, top, (t - quick) / maxf(wind_s - quick, 0.01))
	return up * (1.0 - pow(1.0 - t / quick, 2.0))


## By which part of a wind-up a blow from a side has turned the body.
static func turned_by(wind_s: float) -> float:
	return 0.5 if planted_slow else minf(0.5, raise_s(wind_s) / maxf(wind_s, 0.05))


## From which key on the wind-up only holds: the first after which nothing is far from how it ends.
static func _is_up(spec: Dictionary, clip: String, top: float) -> float:
	var id := "%s/%s" % [spec.get("id", spec.get("name", spec.get("doc", ""))), clip]
	if _up_at.has(id):
		return float(_up_at[id])
	var keys: Array = (((spec.get("clips", {}) as Dictionary).get(clip, {}) as Dictionary).get("keys", []) as Array).filter(func(k: Dictionary) -> bool: return float(k["t"]) <= top + 0.001)
	var at := top
	if keys.size() > 1:
		var end := (keys[-1] as Dictionary).get("pose", {}) as Dictionary
		var all := _apart((keys[0] as Dictionary).get("pose", {}), end)
		for i in range(keys.size() - 1, 0, -1):
			if _apart((keys[i] as Dictionary).get("pose", {}), end) > all * 0.15:
				break
			at = float(keys[i]["t"])
	_up_at[id] = at
	return at


static func _apart(a: Dictionary, b: Dictionary) -> float:
	var sum := 0.0
	for bone: String in b.keys() + a.keys().filter(func(k: String) -> bool: return not b.has(k)):
		var p: Array = a.get(bone, [])
		var q: Array = b.get(bone, [])
		for i in 3:
			sum += absf((float(p[i]) if i < p.size() else 0.0) - (float(q[i]) if i < q.size() else 0.0))
	return sum


## How high the blow of that shape comes, metres, for a body `size_k` times its own size (its file's `needs.tall`, measured from
## the clips); `lies`: a false stroke; `with_it`: with a piece of the hall in his hand (`carrying`), which goes far higher.
## 0 when nobody measured it.
static func blow_height(spec: Dictionary, tell: String, lies: bool, size_k: float, with_it := false) -> float:
	var held := (spec.get("needs", {}) as Dictionary).get("carried", {}) as Dictionary
	if with_it and not held.is_empty():
		return float(held.get("sweep" if tell == "sweep" else "heavy", 0.0)) * size_k
	var tall := (spec.get("needs", {}) as Dictionary).get("tall", {}) as Dictionary
	var key := "false" if lies else (tell if tell in ["heavy", "sweep", "gaze"] else "plain")
	return float(tall.get(key, tall.get("plain", 0.0))) * size_k


## The shape he strikes in under a roof that is `roof_m` over the ground he stands and strikes on: the one he meant when it goes
## under it, else his plain blow (it may be parried, guarded and stepped away from, so a phase keeps all three answers), else
## the lowest he has. Never through the roof. Ask as the wind-up begins and let the rules follow the answer.
const ROOF_GAP_M := 0.1

static func under_roof(spec: Dictionary, tell: String, lies: bool, size_k: float, roof_m: float, with_it := false) -> String:
	if blow_height(spec, tell, lies, size_k, with_it) + ROOF_GAP_M <= roof_m:
		return tell
	if blow_height(spec, "", false, size_k, with_it) + ROOF_GAP_M <= roof_m or not (spec.get("needs", {}) as Dictionary).has("tall"):
		return ""
	return "sweep" if blow_height(spec, "sweep", false, size_k, with_it) < blow_height(spec, "", false, size_k, with_it) else ""


## A body that loses a limb by its false stroke (`mend` {open}: the clip of that name, up to `open` maimed, from there the
## limb grows back). While `maimed_s` is above 0 in its record it has no blow with that limb: neither PARRY nor NO PARRY.
## It stays off as long as he is open, and grows in GROW_S after that; the opening itself is not made longer.
const GROW_S := 1.0

static func maim(spec: Dictionary, rec: Dictionary, dt: float) -> void:
	if not spec.has("mend"):
		return
	if float(rec.attack_t) >= 0.0 and float(rec.get("turns_s", 0.0)) > 0.0:
		rec["maimed_s"] = GROW_S
		rec["maimed_for"] = 0.0
	elif rec.has("maimed_s"):
		if float(rec.reel_t) > 0.0:
			rec["maimed_for"] = float(rec.maimed_for) + dt
		else:
			rec["maimed_s"] = float(rec.maimed_s) - dt
			if float(rec.maimed_s) <= 0.0:
				rec.erase("maimed_s")


## What is shown of it: [clip, phase, whether the coat `stump` is on].
static func maimed(spec: Dictionary, rec: Dictionary, clip: String, phase: float) -> Array:
	if not rec.has("maimed_s") or clip in ["feint", "dead"]:
		return [clip, phase, false]
	if clip != "stand":
		return [clip, phase, true]
	var open := float((spec["mend"] as Dictionary)["open"])
	if float(rec.reel_t) > 0.0:
		return ["mend", open * float(rec.maimed_for) / maxf(float(rec.maimed_for) + float(rec.reel_t), 0.05), false]
	return ["mend", lerpf(open, 1.0, 1.0 - float(rec.maimed_s) / GROW_S), false]


## The coat for the `n`th phase of his fight (0, 1, 2), for a body that has coats `second` and `third`.
static func face(spec: Dictionary, now: int, n: int) -> int:
	var i := (spec.get("coats", {}) as Dictionary).keys().find(["", "second", "third"][clampi(n, 0, 2)])
	return i if n > 0 and i >= 0 else now


## What the hall makes of him besides his blows: `show` {clip, from, s} in his record is played before everything, once over `s`
## seconds from the fight's time `from`, and holds its last moment till it is taken away; a clip that loops goes on by itself.
## A dead one shows only the way he ends (`ends` in his file). [clip, phase], phase -1: it runs by itself; []: nothing.
static func event(spec: Dictionary, rec: Dictionary, now: float) -> Array:
	var sh := rec.get("show", {}) as Dictionary
	var clip := String(sh.get("clip", ""))
	var c := (spec.get("clips", {}) as Dictionary).get(clip, {}) as Dictionary
	if c.is_empty() or (not bool(rec.get("alive", true)) and not (spec.get("ends", []) as Array).has(clip)):
		return []
	if not bool(c.get("once", false)):
		return [clip, -1.0]
	return [clip, clampf((now - float(sh.get("from", now))) / maxf(float(sh.get("s", c.get("cycle_s", 1.0))), 0.05), 0.0, 1.0)]


## With a piece of the hall in his hand (`in_hand` in his record) he stands, goes and strikes otherwise: the clip `clip`_c.
## Only what the tell says counts then: `sweep` low and all round, anything else down before him.
static func carrying(spec: Dictionary, rec: Dictionary, clip: String) -> String:
	if String(rec.get("in_hand", "")) == "":
		return ""
	var c := clip + ("2" if clip in ["rear", "strike"] and String(rec.get("tell", "")) == "sweep" else "") + "_c"
	return c if (spec.get("clips", {}) as Dictionary).has(c) else ""


## Whether the piece is on his body now: while he has it, and from the moment it breaks out of the floor (`tears` in his file).
static func has_it(spec: Dictionary, rec: Dictionary, clip: String, phase: float) -> bool:
	return String(rec.get("in_hand", "")) != "" or (spec.has("tears") and clip == "tear" and phase >= float(spec["tears"]))


## The coat of a lord's body: whole, without what was taken from it, or only that.
static func coat(spec: Dictionary, now: int, taken: bool, alone: bool) -> int:
	if not taken and not alone:
		return now
	return maxi(0, (spec.get("coats", {}) as Dictionary).keys().find("alone" if alone else "taken"))


## Where the thing lies that is taken by hand, for a body drawn at `at` (its transform): where a hand reaches for it.
static func trophy_at(spec: Dictionary, at: Transform3D, alone: bool) -> Vector3:
	var t := spec.get("trophy", {}) as Dictionary
	if t.is_empty():
		return at.origin
	var p := t["at"] as Array
	return at * Vector3(float(p[0]), float(p[1]) - (float(t["low"]) if alone else 0.0), float(p[2]))


## The last moment of `clip`, for good, for who comes back when the fight is long over and its record gone: a body that is
## stone to the end (`still` in his file). `at` in the world. False: he has no such end, somebody else must stand there.
static func stand_still(parent: Node3D, species: String, clip: String, at: Vector3, yaw: float, size_k := 1.0) -> bool:
	var id := DungeonBestiary.creature_of(species)
	if not CreatureLibrary.has(id) or not (CreatureLibrary.spec_of(id).get("ends", []) as Array).has(clip):
		return false
	var crowd := CreatureCrowd.make("StandsStill", id, [], 1, true)
	crowd.layers |= InteriorView.BODY_LAYER
	parent.add_child(crowd)
	crowd.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size_k), at)
	var play := CreatureCrowd.Play.new()
	play.clip = int((crowd.motion_clips[clip] as Dictionary)["i"])
	play.last = play.clip
	play.phase = 0.9999
	crowd.begin()
	crowd.add(Transform3D.IDENTITY, play, 0)
	crowd.finish()
	return true
