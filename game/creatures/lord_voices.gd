class_name LordVoices
extends Node
## What a lord's body is heard to do, besides his calls (data/ai/animal_voices.json `lords`, by figure; the sounds are rows of
## data/audio/deeds.json): the arm of ice that breaks by his false stroke, grates while he stands open and grows back, the
## hum of a whole hive that stops when hers begins. Read off the bestiary's records as they are drawn; the rules know nothing
## of it. Loops have a player of their own at his body and end over 40 ms (LoopVoice).
##   breaks, breaks_s   the crack runs down the arm so long before the stroke lands: the report falls on the landing
##   open               goes on from then until he closes
##   mends              as the limb begins to grow (LordShow.GROW_S)
##   goes, goes_every_s a creak now and then as he walks, not in a stroke
##   hum                goes on while he is awake; not through a false stroke, not after his death
##   last               once, as the hum has stopped for good

var deed: Callable                   # (when, world position) -> void
var loop: Callable                   # (when, under) -> LoopVoice or null
var heard: Array = []                # [when, uid, s], newest last (tests)
var _now := 0.0
var _rows: Dictionary = {}
var _of: Dictionary = {}             # uid -> {at: Node3D, open, hum: LoopVoice or null, cracked, was_maimed, next, alive}


func _init(doc: Dictionary = {}) -> void:
	name = "LordVoices"
	_rows = (doc if not doc.is_empty() else AiData.load_doc("animal_voices")).get("lords", {}) as Dictionary


## `recs`: the occupants near the listener (DungeonBestiary.occupants).
func step(dt: float, recs: Array) -> void:
	_now += dt
	var here := {}
	for rec: Dictionary in recs:
		var row: Dictionary = _rows.get(String(rec.get("figure", "")), {})
		if row.is_empty() or not rec.get("drawn") is Vector3:
			continue
		var uid := int(rec.uid)
		here[uid] = true
		if not _of.has(uid):
			var n := Node3D.new()
			add_child(n)
			_of[uid] = {"at": n, "open": null, "hum": null, "cracked": false, "maimed": false, "next": _now + 3.0, "alive": bool(rec.alive)}
		_one(row, rec, _of[uid])
	for uid: int in _of.keys():
		if not here.has(uid):
			_end(_of[uid], "open")
			_end(_of[uid], "hum")
			(_of[uid].at as Node3D).queue_free()
			_of.erase(uid)


func _one(row: Dictionary, rec: Dictionary, o: Dictionary) -> void:
	(o.at as Node3D).global_position = (rec.drawn as Vector3) + Vector3.UP * float(row.get("high_m", 1.5))
	var alive := bool(rec.alive)
	var left := float(rec.get("hold_t", 0.0))
	var falsely := alive and left > 0.0 and float(rec.get("turns_s", 0.0)) > 0.0
	var maimed := alive and rec.has("maimed_s")
	var open := maimed and float(rec.get("reel_t", 0.0)) > 0.0
	# the arm
	if falsely and left <= float(row.get("breaks_s", 0.66)) and not bool(o.cracked):
		o.cracked = true
		_say(row, "breaks", rec, o)
	elif not falsely:
		o.cracked = false
	_hold(row, "open", rec, o, maimed and (open or float(rec.maimed_s) >= LordShow.GROW_S))
	if maimed and not open and float(rec.maimed_s) < LordShow.GROW_S and not bool(o.maimed):
		o.maimed = true
		_say(row, "mends", rec, o)
	elif not maimed or open:
		o.maimed = false
	# his weight as he goes
	if alive and String(rec.get("clip", "")) == "walk" and left <= 0.0 and _now >= float(o.next) and row.has("goes"):
		var gap: Array = row.get("goes_every_s", [4.0, 9.0])
		o.next = _now + lerpf(float(gap[0]), float(gap[1]), RealmRng.draw_f01(int(rec.uid), 0, RealmRng.STREAM_CNT_TEXT, 11, heard.size()))
		_say(row, "goes", rec, o)
	# the hive
	var stroke: bool = left > 0.0 or float(rec.get("attack_t", -1.0)) >= 0.0
	var hums: bool = alive and bool(rec.get("awake", true)) and not falsely and not (o.get("hushed", false) and stroke)
	o["hushed"] = falsely or (bool(o.get("hushed", false)) and stroke)
	_hold(row, "hum", rec, o, hums)
	if bool(o.alive) and not alive:
		_say(row, "last", rec, o)
	o.alive = alive


func _say(row: Dictionary, what: String, rec: Dictionary, o: Dictionary) -> void:
	if not row.has(what):
		return
	heard.append([what, int(rec.uid), _now])
	if deed.is_valid():
		deed.call(String(row[what]), (o.at as Node3D).global_position)


func _hold(row: Dictionary, what: String, rec: Dictionary, o: Dictionary, yes: bool) -> void:
	if not row.has(what):
		return
	if yes and not is_instance_valid(o[what]):
		heard.append([what, int(rec.uid), _now])
		o[what] = loop.call(String(row[what]), o.at) if loop.is_valid() else null
		if not is_instance_valid(o[what]):              # (nobody to play it: noted once)
			var mute := Node.new()
			(o.at as Node3D).add_child(mute)
			o[what] = mute
	elif not yes and is_instance_valid(o[what]):
		heard.append([what + ".ends", int(rec.uid), _now])
		_end(o, what)


## The node it stood at may go before it is silent: it fades under this one.
func _end(o: Dictionary, what: String) -> void:
	var v: Variant = o[what]
	o[what] = null
	if v is LoopVoice and is_instance_valid(v):
		(v as LoopVoice).reparent(self)
		(v as LoopVoice).leave()
	elif is_instance_valid(v):
		(v as Node).queue_free()
