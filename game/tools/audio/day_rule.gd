extends RefCounted
## data/audio/day_rule.json at work: out of "what sounded when, and how loud at the ear" it makes the few numbers that tell a dead
## hour from a living one and a living one from a crowd, and says which of them lie outside the rule of their place and hour.
## Pure: no node, no clock. heard_session.gd (scen=round3) feeds it a real session, test_day_rule.gd the layers' decisions.
##
##   frames   [[t, [[cue, level, loop, began], ...]], ...]   t in seconds, evenly spaced; level in LUFS at the listener;
##            `began`: when this sound began (two of one cue are told apart by it)
##   measure(frames)              -> the numbers
##   judge(m, place, hour, long)  -> what is outside, one line each; [] when all is well

const DATA := "audio/day_rule.json"

var doc: Dictionary = {}
var _known: Dictionary = {}                 # cue -> its row


func _init(p_doc: Dictionary) -> void:
	doc = p_doc


func of(cue: String) -> Dictionary:
	if not _known.has(cue):
		for row: Array in (doc["classes"] as Dictionary)["rows"]:
			if cue.begins_with(String(row[0])):
				_known[cue] = row[1]
				break
	return _known[cue]


## One name for all variants of a sound: "pl_owl_2" and "pl_owl_3" are the owl.
static func base(cue: String) -> String:
	var cut := cue.rfind("_")
	return cue.left(cut) if cut > 0 and cue.substr(cut + 1).is_valid_int() else cue


static func _power(level: float) -> float:
	return pow(10.0, level / 10.0)


func part_of(hour: float) -> String:
	var parts: Dictionary = doc["parts"]
	for key: String in parts:
		if key != "_why":
			var a := float(parts[key][0])
			var b := float(parts[key][1])
			if (hour >= a and hour < b) if a < b else (hour >= a or hour < b):
				return key
	return ""


func limits(place: String, hour: float) -> Dictionary:
	var p: Dictionary = (doc["places"] as Dictionary)[place]
	return p["*"] if p.has("*") else p[part_of(hour)]


## The rows of a frame that are truly heard: not faint, and not covered by all the others together.
func audible(rows: Array) -> Array:
	var l: Dictionary = doc["listen"]
	var faint := float(l["faint_db"])
	var under := _power(-float(l["mask_db"]))
	var all := 0.0
	for r: Array in rows:
		all += _power(float(r[1]))
	var out: Array = []
	for r: Array in rows:
		var p := _power(float(r[1]))
		if float(r[1]) > faint and p > (all - p) * under:
			out.append(r)
	return out


func measure(frames: Array) -> Dictionary:
	if frames.size() < 2:
		return {}
	var step := (float(frames[-1][0]) - float(frames[0][0])) / float(frames.size() - 1)
	var n := frames.size()
	var gap := 0.0
	var gap_max := 0.0
	var gap_at := 0.0
	var rest := 0.0
	var rest_max := 0.0
	var bare := 0
	var still := 0
	var music := 0
	var once: Array[int] = []
	var front: Array[int] = []
	var front_by: Dictionary = {}
	var starts: Dictionary = {}               # cue -> [when it began]
	var bed := 0.0
	for f: Array in frames:
		var t := float(f[0])
		var names: Dictionary = {}
		var asks: Dictionary = {}
		var event := false
		var plays := false
		for r: Array in audible((f[1] as Array).filter(func(q: Array) -> bool: return String(of(String(q[0]))["class"]) != "music")):
			if bool(r[2]):                            # a bed, or the murmur of many: it runs on, whatever happens
				bed += _power(float(r[1])) / n
				continue
			event = true                              # (is there life? asked without the music, which comes and goes)
			var list: Array = starts.get_or_add(String(r[0]), [])
			if not list.has(float(r[3])):
				list.append(float(r[3]))
		for r: Array in audible(f[1]):
			var cue := String(r[0])
			var row := of(cue)
			names[base(cue)] = true
			if String(row["class"]) == "music":
				plays = true
			elif bool(r[2]):
				continue
			if bool(row.get("front", false)):
				asks[String(row["class"]) if bool(row.get("together", false)) else base(cue) if String(row["class"]) != "talk" else cue] = true
		gap = 0.0 if event else gap + step
		if gap > gap_max:
			gap_max = gap
			gap_at = t - gap
		rest = 0.0 if event or plays else rest + step
		rest_max = maxf(rest_max, rest)
		bare += 0 if event or plays else 1
		still += 0 if event else 1
		music += 1 if plays else 0
		once.append(names.size())
		front.append(asks.size())
		if asks.size() > 1:
			var k := " + ".join(PackedStringArray(_sorted(asks.keys())))
			front_by[k] = float(front_by.get(k, 0.0)) + step
	once.sort()
	front.sort()
	var again := {}
	var events := 0
	for cue: String in starts:
		events += (starts[cue] as Array).size()
		var most := _most_a_minute(starts[cue])
		if most > int(of(cue).get("again", 3)):
			again[cue] = most
	var secs := step * n
	return {"s": snappedf(secs, 0.1), "gap_s": snappedf(gap_max, 0.1), "gap_at": snappedf(gap_at - float(frames[0][0]), 0.1), "rest_s": snappedf(rest_max, 0.1), "bare": snappedf(float(bare) / n, 0.001), "still": snappedf(float(still) / n, 0.001),
		"music": snappedf(float(music) / n, 0.001), "at_once": once[int(0.95 * (n - 1))], "at_once_top": once[-1], "front": front[int(0.95 * (n - 1))], "front_top": front[-1],
		"front_by": front_by, "events_min": snappedf(events * 60.0 / secs, 0.1), "again": again, "bed_db": snappedf(10.0 * log(maxf(bed, 1e-12)) / log(10.0), 0.1), "starts": starts}


static func _sorted(a: Array) -> Array:
	a.sort()
	return a


static func _most_a_minute(at: Array) -> int:
	at.sort()
	var most := 0
	var from := 0
	for i in at.size():
		while float(at[i]) - float(at[from]) >= 60.0:
			from += 1
		most = maxi(most, i - from + 1)
	return most


## `long`: the frames cover enough hours to speak of the music's share.
func judge(m: Dictionary, place: String, hour: float, long := false) -> Array[String]:
	var l := limits(place, hour)
	var out: Array[String] = []
	if float(m["gap_s"]) > float(l["gap_s"]):
		out.append("dead: %.1f s without an event (at most %.0f)" % [m["gap_s"], l["gap_s"]])
	if float(m["gap_s"]) < float(l["rest_s"]):
		out.append("no rest: %.1f s without an event at the longest (at least %.1f)" % [m["gap_s"], l["rest_s"]])
	if float(m["still"]) < float(l["bare"][0]):                              # (the music's share has its own rule)
		out.append("busy: no event %.0f%% of the time (at least %.0f%%)" % [100.0 * float(m["still"]), 100.0 * float(l["bare"][0])])
	if float(m["bare"]) > float(l["bare"][1]):
		out.append("empty: bed alone %.0f%% of the time (at most %.0f%%)" % [100.0 * float(m["bare"]), 100.0 * float(l["bare"][1])])
	if int(m["at_once"]) > int(l["at_once"]):
		out.append("crowd: %d sounds audible at once (at most %d)" % [m["at_once"], l["at_once"]])
	if int(m["front"]) > int(l["front"]):
		out.append("crowd: %d voices ask for the ear at once (at most %d)" % [m["front"], l["front"]])
	for cue: String in m["again"]:
		out.append("again: %s %d times in a minute (at most %d)" % [cue, m["again"][cue], int(of(cue).get("again", 3))])
	if long and (float(m["music"]) < float(l["music"][0]) or float(m["music"]) > float(l["music"][1])):
		out.append("music: %.0f%% of the time (%.0f to %.0f%%)" % [100.0 * float(m["music"]), 100.0 * float(l["music"][0]), 100.0 * float(l["music"][1])])
	return out
