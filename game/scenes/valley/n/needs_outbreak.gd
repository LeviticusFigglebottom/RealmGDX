class_name NeedsOutbreak
extends RefCounted
## Lane N needs: a bounded fever going round Belorgard (docs/cloud/n/reach/needs.md). Pure and deterministic.
##
## Only a journey with `player.needs = full` plans one (ValleyNeeds). Its life, by Chronicle day (tick / 1440):
##   waiting  -> on `start_day` (1 or 2 days after the journey began, from the world seed) it begins: up to MAX_SICK
##               residents (picked from the seed, never the healer) fall sick;
##   active   -> each sick resident is well again `RECOVER_DAYS` (+ its place in the list) days after the start; the
##               outbreak ends when nobody is sick, and never later than MAX_DAYS after it began;
##   over     -> nothing more (one outbreak per journey: bounded, recovering, never a death).
## A player who stands near a sick resident while it is active may catch it (ValleyNeeds asks FullNeedsDiseaseSim,
## whose draw is RealmRng's STREAM_PLR_DISEASE); the healer's remedies cure it.
## World-scoped state (one per valley, not per slot), saved in ValleyNeedsSave's shared section.

const SCHEMA_VERSION := 1
const PHASES := ["none", "waiting", "active", "over"]
const MAX_SICK := 2
const RECOVER_DAYS := 2
const MAX_DAYS := 4
const DISEASE_ID := "camp_pox"

var phase := "none"
var start_day := -1
var end_day := -1
var sick: Dictionary = {}          # resident key -> the day that resident is well again
var recovered: Array[String] = []
var caught_by: Dictionary = {}     # str(slot) -> times a player caught it from a resident
## Cloud WE: those sick today of the Chronicle's plague (key -> the day they are well; ValleySickness, not saved here).
## The healer, her prices and the risk of catching it go by them as by the fever's own; the fever waits till it is over.
var going_round: Dictionary = {}


## Plans the outbreak for a journey that began on `journey_day` (idempotent: a planned one keeps its day).
func plan(world_seed: int, journey_day: int) -> void:
	var zzt := Time.get_ticks_usec()
	if phase != "none":
		return
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd plan:37")
	phase = "waiting"
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd plan:38")
	start_day = journey_day + 1 + posmod(RealmRng.hash_string("needs_outbreak:%d" % world_seed), 2)


func is_active() -> bool:
	var zzt := Time.get_ticks_usec()
	return phase == "active" or not going_round.is_empty()


func is_sick(key: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return phase == "active" and sick.has(key) or going_round.has(key)


## Everybody sick now, of the fever or the plague.
func sick_keys() -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out := _fevered()
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd sick_keys:52")
	for k: Variant in going_round.keys():
		if not (String(k) in out):
			out.append(String(k))
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd sick_keys:55")
	out.sort()
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd sick_keys:56")
	return out


func _fevered() -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd _fevered:61")
	for k: Variant in sick.keys():
		out.append(String(k))
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd _fevered:63")
	out.sort()
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd _fevered:64")
	return out


## Moves the outbreak to `day`. `keys`: the residents who could fall sick (adults; not the healer).
## Returns the events of this move, in order: "started", "recovered:<key>", "ended".
func advance(day: int, keys: Array, world_seed: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var ev: Array[String] = []
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd advance:71")
	if phase == "waiting" and not going_round.is_empty():
		start_day = maxi(start_day, day + 1)
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd advance:73")
	if phase == "waiting" and day >= start_day:
		phase = "active"
		var pool: Array[String] = []
		for k: Variant in keys:
			pool.append(String(k))
		pool.sort()
		var n := mini(MAX_SICK, pool.size())
		for i in n:
			var pick := posmod(RealmRng.hash_string("needs_outbreak_pick:%d:%d" % [world_seed, i]), pool.size())
			sick[pool[pick]] = start_day + RECOVER_DAYS + i
			pool.remove_at(pick)
		ev.append("started")
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd advance:85")
	if phase == "active":
		for k: String in _fevered():
			if day >= int(sick[k]) or day >= start_day + MAX_DAYS:
				sick.erase(k)
				recovered.append(k)
				ev.append("recovered:" + k)
		if sick.is_empty():
			phase = "over"
			end_day = day
			ev.append("ended")
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd advance:95")
	return ev


func to_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := {}
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd to_dict:100")
	for k: String in _fevered():
		s[k] = int(sick[k])
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd to_dict:102")
	return {"schema_version": SCHEMA_VERSION, "phase": phase, "start_day": start_day, "end_day": end_day,
		"sick": s, "recovered": recovered.duplicate(), "caught_by": caught_by.duplicate(true)}


static func validate(d: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return "unsupported schema_version"
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd validate:109")
	if not (String(d.get("phase", "")) in PHASES):
		return "unknown phase"
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd validate:111")
	for k: String in ["start_day", "end_day"]:
		var v: Variant = d.get(k, null)
		if not (v is int or (v is float and float(v) == floorf(float(v)))):
			return "%s must be a whole number" % k
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd validate:115")
	if not (d.get("sick", null) is Dictionary) or not (d.get("recovered", null) is Array) or not (d.get("caught_by", {}) is Dictionary):
		return "sick, recovered and caught_by must be a Dictionary, an Array and a Dictionary"
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd validate:117")
	if (d["sick"] as Dictionary).size() > MAX_SICK:
		return "more sick residents than an outbreak allows"
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd validate:119")
	return ""


func from_dict(d: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var err := validate(d)
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd from_dict:124")
	if err != "":
		return err
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd from_dict:126")
	phase = String(d["phase"])
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd from_dict:127")
	start_day = int(d["start_day"])
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd from_dict:128")
	end_day = int(d["end_day"])
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd from_dict:129")
	sick.clear()
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd from_dict:130")
	for k: Variant in (d["sick"] as Dictionary).keys():
		sick[String(k)] = int((d["sick"] as Dictionary)[k])
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd from_dict:132")
	recovered.clear()
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd from_dict:133")
	for k: Variant in (d["recovered"] as Array):
		recovered.append(String(k))
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd from_dict:135")
	caught_by = (d.get("caught_by", {}) as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "needs_outbreak.gd from_dict:136")
	return ""
