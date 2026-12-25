extends RefCounted
## The walked town's story of its own troubles (cloud P): for every TownPressure matter (siege, famine, plague, fire, ruins,
## war, hunger, unrest, want, plenty) the stage it is at, so the people can say it the way a person would:
##   coming  TownPressure.looming sees it ahead (a realm at war fears a siege; a thin larder fears hunger)
##   here    TownPressure.from_settlement lists it
##   easing  it has lifted, for EASING_DAYS (the town still feels it: TownPressure.ease recovers over about a week)
##   over    after that, for OVER_DAYS more ("since the fire..."), then the town stops talking about it
## A threat that is seen coming and then passes by is dropped, not "over". Plenty and want ease, then drop (no "over").
## It also keeps, per town, which player Persons were away while a hard matter was here (the "you left us" remark).
##
## State lives in PersonStore.town_story (saved in the snapshot's meta, never hashed: presentation only):
##   {"sid": settlement id, "m": {reason: {"st": stage, "at": tick the stage began, "from": tick first seen}},
##    "left": {"<sid>": {"<player person id>": [reason, tick]}}}
## Pure functions on that Dictionary; ValleyDeeds.update_town_pressure steps it from the Chronicle.

const COMING := "coming"
const HERE := "here"
const EASING := "easing"
const OVER := "over"
const STAGES := [COMING, HERE, EASING, OVER]

const DAY := 1440
const EASING_DAYS := 5
const OVER_DAYS := 21
## Worst first: the order the town reaches for when it has more than one trouble.
const SEVERITY := ["siege", "fire", "famine", "plague", "ruins", "war", "hunger", "unrest", "want", "plenty"]
## Matters a player is remarked on for being away while they were here.
const HARD := ["siege", "fire", "famine", "war"]
## Matters that are not talked of once eased (a good harvest is not a story; want lifts quietly).
const NO_LINGER := ["plenty", "want"]


## One step at `tick`: `here` and `coming` are TownPressure.from_settlement(...).reasons and TownPressure.looming(...).
## `away` lists player Person ids not in the town now (ValleyDeeds: a slot travelling elsewhere).
## Returns the stages that began on this step, [[reason, stage], ...] (the notice board posts them).
static func step(state: Dictionary, sid: int, here: Array, coming: Array, tick: int, away: Array = []) -> Array:
	var zzt := Time.get_ticks_usec()
	var began: Array = []
	zzt = LoadTrace.zz(zzt, "town_story.gd step:38")
	if int(state.get("sid", 0)) != sid:
		state["sid"] = sid
		state["m"] = {}
	zzt = LoadTrace.zz(zzt, "town_story.gd step:41")
	if not state.has("m"):
		state["m"] = {}
	zzt = LoadTrace.zz(zzt, "town_story.gd step:43")
	if not state.has("left"):
		state["left"] = {}
	zzt = LoadTrace.zz(zzt, "town_story.gd step:45")
	var m: Dictionary = state["m"]
	zzt = LoadTrace.zz(zzt, "town_story.gd step:46")
	for r_v: Variant in here:
		var r := String(r_v)
		var e: Dictionary = m.get(r, {})
		if String(e.get("st", "")) != HERE:
			var first := int(e.get("from", tick)) if String(e.get("st", "")) == COMING else tick
			m[r] = {"st": HERE, "at": tick, "from": first}
			began.append([r, HERE])
	zzt = LoadTrace.zz(zzt, "town_story.gd step:53")
	for r_v: Variant in coming:
		var r := String(r_v)
		if r in here:
			continue
		var e: Dictionary = m.get(r, {})
		var st := String(e.get("st", ""))
		if st == "" or st == OVER:
			m[r] = {"st": COMING, "at": tick, "from": tick}
			began.append([r, COMING])
		elif st == HERE:
			m[r] = {"st": EASING, "at": tick, "from": int(e.get("from", tick))}
			began.append([r, EASING])
	zzt = LoadTrace.zz(zzt, "town_story.gd step:65")
	var keys := m.keys()
	zzt = LoadTrace.zz(zzt, "town_story.gd step:66")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "town_story.gd step:67")
	for r_v: Variant in keys:
		var r := String(r_v)
		if r in here or r in coming:
			continue
		var e: Dictionary = m[r]
		var st := String(e.get("st", ""))
		var since := tick - int(e.get("at", tick))
		if st == COMING or (st == EASING and r in NO_LINGER and since >= EASING_DAYS * DAY):
			m.erase(r)
		elif st == HERE:
			m[r] = {"st": EASING, "at": tick, "from": int(e.get("from", tick))}
			began.append([r, EASING])
		elif st == EASING and since >= EASING_DAYS * DAY:
			m[r] = {"st": OVER, "at": tick, "from": int(e.get("from", tick))}
			began.append([r, OVER])
		elif st == OVER and since >= OVER_DAYS * DAY:
			m.erase(r)
	# who was away while a hard matter was here (kept per town, so a return to this town is remembered)
	zzt = LoadTrace.zz(zzt, "town_story.gd step:85")
	if not away.is_empty():
		var worst := ""
		for r: String in SEVERITY:
			if r in HARD and r in here:
				worst = r
				break
		if worst != "":
			var lk := str(sid)
			var left: Dictionary = (state["left"] as Dictionary).get(lk, {})
			for pid_v: Variant in away:
				var pk := str(int(pid_v))
				if not left.has(pk):
					left[pk] = [worst, tick]
			state["left"][lk] = left
	zzt = LoadTrace.zz(zzt, "town_story.gd step:99")
	return began


## The town's matters, most pressing first: here (worst first), then coming, easing, over.
## Each {reason, stage, days (whole days at this stage), since (days since first seen)}.
static func matters(state: Dictionary, tick: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_story.gd matters:106")
	var m: Dictionary = state.get("m", {})
	zzt = LoadTrace.zz(zzt, "town_story.gd matters:107")
	for r_v: Variant in m:
		var e: Dictionary = m[r_v]
		out.append({"reason": String(r_v), "stage": String(e.get("st", HERE)),
			"days": maxi(0, (tick - int(e.get("at", tick))) / DAY), "since": maxi(0, (tick - int(e.get("from", tick))) / DAY)})
	zzt = LoadTrace.zz(zzt, "town_story.gd matters:111")
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := STAGES_ORDER.find(String(a.stage))
		var sb := STAGES_ORDER.find(String(b.stage))
		if sa != sb:
			return sa < sb
		return _sev(String(a.reason)) < _sev(String(b.reason)))
	zzt = LoadTrace.zz(zzt, "town_story.gd matters:117")
	return out


const STAGES_ORDER := [HERE, COMING, EASING, OVER]
## Plenty or want that has lasted this long is ordinary life: the town goes back to its quiet talk.
const SETTLED_DAYS := 10


## The matters the town still talks of: matters() without plenty or want that has settled in (SETTLED_DAYS).
static func live_matters(state: Dictionary, tick: int) -> Array:
	var zzt := Time.get_ticks_usec()
	return matters(state, tick).filter(func(m: Dictionary) -> bool:
		return not (String(m.reason) in NO_LINGER and String(m.stage) == HERE and int(m.days) >= SETTLED_DAYS))


static func _sev(r: String) -> int:
	var zzt := Time.get_ticks_usec()
	var i := SEVERITY.find(r)
	zzt = LoadTrace.zz(zzt, "town_story.gd _sev:133")
	return i if i >= 0 else SEVERITY.size()


## The stage of `reason` now ("" when the town is not talking of it).
static func stage_of(state: Dictionary, reason: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(((state.get("m", {}) as Dictionary).get(reason, {}) as Dictionary).get("st", ""))


## [reason, tick] when player Person `pid` was away from town `sid` while a hard matter was here; [] when not.
static func left_during(state: Dictionary, sid: int, pid: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var left: Dictionary = (state.get("left", {}) as Dictionary).get(str(sid), {})
	zzt = LoadTrace.zz(zzt, "town_story.gd left_during:144")
	var v: Variant = left.get(str(pid), [])
	zzt = LoadTrace.zz(zzt, "town_story.gd left_during:145")
	return (v as Array).duplicate() if v is Array else []


## Players `away` from town `sid` (they moved on while the store followed them): remembered as having left if a hard
## matter was here when they went.
static func note_left(state: Dictionary, sid: int, away: Array) -> void:
	var zzt := Time.get_ticks_usec()
	if away.is_empty() or int(state.get("sid", 0)) != sid:
		return
	zzt = LoadTrace.zz(zzt, "town_story.gd note_left:153")
	var m: Dictionary = state.get("m", {})
	zzt = LoadTrace.zz(zzt, "town_story.gd note_left:154")
	var worst := ""
	zzt = LoadTrace.zz(zzt, "town_story.gd note_left:155")
	for r: String in SEVERITY:
		if r in HARD and String((m.get(r, {}) as Dictionary).get("st", "")) == HERE:
			worst = r
			break
	zzt = LoadTrace.zz(zzt, "town_story.gd note_left:159")
	if worst == "":
		return
	zzt = LoadTrace.zz(zzt, "town_story.gd note_left:161")
	if not state.has("left"):
		state["left"] = {}
	zzt = LoadTrace.zz(zzt, "town_story.gd note_left:163")
	var lk := str(sid)
	zzt = LoadTrace.zz(zzt, "town_story.gd note_left:164")
	var left: Dictionary = (state["left"] as Dictionary).get(lk, {})
	zzt = LoadTrace.zz(zzt, "town_story.gd note_left:165")
	for pid_v: Variant in away:
		var pk := str(int(pid_v))
		if not left.has(pk):
			left[pk] = [worst, int((m[worst] as Dictionary).get("at", 0))]
	zzt = LoadTrace.zz(zzt, "town_story.gd note_left:169")
	state["left"][lk] = left
