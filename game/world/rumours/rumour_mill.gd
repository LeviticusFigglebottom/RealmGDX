class_name RumourMill
extends RefCounted
## Cloud U part 4 (docs/cloud/u/RUMOURS.md): who says what about which place, pure. Reads data/surfacing/rumours.json.
##
## A subject is a real thing near the town: {id, topic, level 0..3, name, pos: Vector3, road: road id or "",
## source: place | nest | ground | villain | heard}. A teller {kind, id, pos, name} picks one subject within reach that
## the slot has not heard of (weights: the teller's topics, heard_bonus on what travellers saw), draws its honesty
## from the teller table (true / exaggerated / false; `accurate` topics use accurate_odds), turns that into a claim
## {topic, level} and says it in the teller's voice with the way there. On arrival, outcome() compares the claim with
## what is there then: same topic at or under the real level -> true; same topic above it -> exaggerated; another
## topic or nothing there now -> false.
##
## Regulation (VISION 2.1): may_tell() holds a slot's open rumours about mean_open (a chance that falls to 0 at
## cap_open). Randomness: RealmRng STREAM_TRV_NEWS keyed by the world seed, the teller and the day only.

const DATA_REL := "surfacing/rumours.json"
const STREAM := RealmRng.STREAM_TRV_NEWS
const HONESTY: Array[String] = ["true", "exaggerated", "false"]

var data: Dictionary = {}
var reg: Dictionary = {}
## Planted faults for the model test: "liar_guard" makes every teller use plain odds (a guard no surer about outlaws),
## "no_regulate" lets may_tell always tell, "nondeterministic" mixes the call count into the draws.
var fault := ""
var _calls := 0


func _init(p_data: Dictionary = {}) -> void:
	data = p_data if not p_data.is_empty() else load_data()
	reg = data.get("regulation", {})


static func load_data() -> Dictionary:
	var d: Variant = DataRoot.load_json(DATA_REL)
	return d if d is Dictionary else {}


func teller_row(kind: String) -> Dictionary:
	var t: Dictionary = data.get("tellers", {})
	return t.get(kind, t.get("townsfolk", {}))


func teller_kind_of_role(role: String, age: String) -> String:
	var m: Dictionary = data.get("resident_roles", {})
	if age == "child":
		return String(m.get("child", "child"))
	return String(m.get(role, m.get("", "townsfolk")))


static func hash_id(s: String) -> int:
	return RealmRng.hash_string(s) & 0x7FFFFFFF


# ------------------------------------------------------------------ regulation

## True when a teller tells this slot something new now. open: the slot's open rumours.
func may_tell(seed: int, teller_id: String, day: int, n: int, open: int) -> bool:
	if fault == "no_regulate":
		return true
	var mean := int(reg.get("mean_open", 4))
	var cap := int(reg.get("cap_open", 8))
	if open < mean:
		return true
	if open >= cap:
		return false
	var p := float(cap - open) / float(cap - mean + 1)
	return RealmRng.draw_chance(seed, hash_id(teller_id), STREAM, day * 64 + 32 + n, 0, p)


func per_day(kind: String) -> int:
	return int(teller_row(kind).get("per_day", 1))


# ------------------------------------------------------------------ picking

## How far off a thing may lie that this teller still speaks of (m). With the country open those who travel know of places a mile
## and more away; a child knows what lies round the houses.
func reach_of(kind: String, country: bool) -> float:
	var near := float(reg.get("teller_reach_m", 320.0))
	if not country or fault == "short_reach":
		return near
	var far: Dictionary = reg.get("country_reach_m", {})
	return maxf(near, float(far.get(kind, far.get("", near))))


## The subject this teller talks about, {} when none fits. known: subject id -> rid the slot already holds.
func pick_subject(seed: int, teller: Dictionary, subjects: Array, known: Dictionary, day: int, n: int) -> Dictionary:
	var row := teller_row(String(teller.get("kind", "")))
	var topics: Dictionary = row.get("topics", {})
	var reach := reach_of(String(teller.get("kind", "")), bool(teller.get("country", false)))
	var tp: Vector3 = teller.get("pos", Vector3.ZERO)
	var cands: Array = []
	var weights: Array = []
	if bool(row.get("knows_first", false)):          # the one thing every stranger is told before the draw
		for sb: Dictionary in subjects:
			if bool(sb.get("first", false)) and int(sb.get("level", 0)) > 0 and not known.has(String(sb["id"])) and Vector2(sb["pos"].x - tp.x, sb["pos"].z - tp.z).length() <= reach:
				return sb
	for sv: Variant in subjects:
		var sb: Dictionary = sv
		if known.has(String(sb["id"])) or int(sb.get("level", 0)) <= 0:
			continue
		var w := float(topics.get(String(sb["topic"]), 0.0))
		if w <= 0.0:
			continue
		var p: Vector3 = sb["pos"]
		var d := Vector2(p.x - tp.x, p.z - tp.z).length()
		if d > reach:
			continue
		if String(sb.get("source", "")) == "heard":
			w *= float(row.get("heard_bonus", 1.0))
		w *= float(sb.get("press", 1.0))    # (what could cost him his life is on everybody's tongue)
		w *= 1.0 + (reach - d) / reach      # nearer things are talked of more
		cands.append(sb)
		weights.append(w)
	if cands.is_empty():
		return {}
	var i := RealmRng.pick_weighted(weights, seed, hash_id(String(teller.get("id", ""))), STREAM, day * 64 + n, _noise())
	return cands[i] if i >= 0 and i < cands.size() else {}


## How true this teller is about this subject: true | exaggerated | false.
func honesty(seed: int, teller: Dictionary, subject: Dictionary, day: int) -> String:
	var row := teller_row(String(teller.get("kind", "")))
	var odds: Array = row.get("odds", [0.6, 0.3, 0.1])
	if fault != "liar_guard" and String(subject.get("topic", "")) in (row.get("accurate", []) as Array):
		odds = row.get("accurate_odds", odds)
	var i := RealmRng.pick_weighted(odds, seed, hash_id(String(teller.get("id", ""))), STREAM, day * 64 + 48 + (hash_id(String(subject.get("id", ""))) & 15), _noise())
	return HONESTY[clampi(i, 0, 2)]


## The claim {topic, level, intended}: what the teller says is there.
func claim_of(seed: int, teller: Dictionary, subject: Dictionary, hon: String, day: int) -> Dictionary:
	var row := teller_row(String(teller.get("kind", "")))
	var topic := String(subject["topic"])
	var level := clampi(int(subject.get("level", 1)), 1, 3)
	match hon:
		"exaggerated":
			var up := mini(3, level + int(row.get("exaggerate_by", 1)))
			if up == level:
				return {"topic": topic, "level": level, "intended": "true"}
			return {"topic": topic, "level": up, "intended": "exaggerated"}
		"false":
			var pool: Array = []
			for t: Variant in row.get("false_topics", ["haunt"]):
				if String(t) != topic and (data.get("claims", {}) as Dictionary).has(String(t)):
					pool.append(String(t))
			if pool.is_empty():
				return {"topic": topic, "level": level, "intended": "true"}
			var tid := hash_id(String(teller.get("id", "")))
			var ft := String(RealmRng.pick_from(pool, seed, tid, STREAM, day * 64 + 56, _noise()))
			var fl := RealmRng.draw_int_range(seed, tid, STREAM, day * 64 + 57, _noise(), 1, 2)
			return {"topic": ft, "level": fl, "intended": "false"}
	return {"topic": topic, "level": level, "intended": "true"}


## What a claim turns out to be against what is there (truth_topic at truth_level 0..3).
static func outcome(claim_topic: String, claim_level: int, truth_topic: String, truth_level: int) -> String:
	if claim_topic != truth_topic or truth_level <= 0:
		return "false"
	return "true" if claim_level <= truth_level else "exaggerated"


func _noise() -> int:
	if fault == "nondeterministic":
		_calls += 1
		return _calls
	return 0


# ------------------------------------------------------------------ words

static func fill(tpl: String, vars: Dictionary) -> String:
	var s := tpl
	for k: Variant in vars.keys():
		s = s.replace("{" + String(k) + "}", str(vars[k]))
	return s


static func cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1) if s != "" else s


func claim_text(topic: String, level: int, name: String) -> String:
	var c: Dictionary = (data.get("claims", {}) as Dictionary).get(topic, {})
	return fill(String(c.get(str(clampi(level, 1, 3)), "{name}")), {"name": name, "Name": cap(name)})


func truth_text(topic: String, level: int, name: String) -> String:
	var c: Dictionary = ((data.get("claims", {}) as Dictionary).get(topic, {}) as Dictionary).get("truth", {})
	return fill(String(c.get(str(clampi(level, 0, 3)), "{name}")), {"name": name, "Name": cap(name)})


## The way there from the teller, in words: distance band, bearing, the road it lies along.
## `at` (the open country): {road_words, town}: the road's own words out there, and the town it lies by when that is not the
## teller's own.
func way_text(from: Vector3, to: Vector3, road_id: String, at := {}) -> String:
	var w: Dictionary = data.get("way", {})
	var d := Vector2(to.x - from.x, to.z - from.z)
	var dist := d.length()
	var band := "near" if dist < float(w.get("near_m", 90.0)) else ("mid" if dist < float(w.get("far_m", 170.0)) else "far")
	for row: Array in w.get("miles", []):              # past a good walk: in miles
		if dist >= float(row[0]):
			band = String(row[1])
	# Bearing: north is -z (the valley's quarry road runs north to negative z), east is +x.
	var ang := fposmod(atan2(d.x, -d.y), TAU)
	var dirs: Array = w.get("dir", ["north"])
	var dir := String(dirs[int(round(ang / (TAU / dirs.size()))) % dirs.size()])
	var vars := {"dist": String((w.get("dist", {}) as Dictionary).get(band, "")), "dir": dir}
	vars["town"] = String(at.get("town", ""))
	var by := fill(String(w.get("by", "")), vars) if vars["town"] != "" else ""
	if road_id != "":
		vars["road"] = String((w.get("roads", {}) as Dictionary).get(road_id, at.get("road_words", w.get("road_word", "the road"))))
		return fill(String(w.get("along", "{dist} {dir} along {road}")), vars) + by
	return fill(String(w.get("off", "{dist} {dir}")), vars) + by


## The road's words and the town the subject lies by, "" when it is the teller's own town or none is near.
static func where_of(teller: Dictionary, sb: Dictionary) -> Dictionary:
	var out := {}
	if String(sb.get("road_words", "")) != "":
		out["road_words"] = String(sb["road_words"])
	if String(sb.get("town", "")) != "" and String(sb["town"]) != String(teller.get("town", "")) and not String(out.get("road_words", "")).contains(String(sb["town"])):
		out["town"] = String(sb["town"])
	return out


func voice_line(kind: String, claim: String, way: String, seed: int, teller_id: String, day: int) -> String:
	var lines: Array = teller_row(kind).get("voice", ["{Claim}. {Way}."])
	var l := String(RealmRng.pick_from(lines, seed, hash_id(teller_id), STREAM, day * 64 + 60, _noise()))
	return fill(l, {"claim": claim, "Claim": cap(claim), "way": way, "Way": cap(way)})


func mark_words(kind: String, claim: String) -> String:
	return fill(String(teller_row(kind).get("mark", "they say {claim}")), {"claim": claim})


func danger_weight(topic: String) -> float:
	return float(((data.get("danger", {}) as Dictionary).get("topics", {}) as Dictionary).get(topic, 0.0))


## Everything a teller says now (pure): {} when there is nothing to tell, else {subject, honesty, claim_topic,
## claim_level, intended, text (the claim), way, line (spoken), mark (map words)}.
func compose(seed: int, teller: Dictionary, subjects: Array, known: Dictionary, day: int, n: int) -> Dictionary:
	var sb := pick_subject(seed, teller, subjects, known, day, n)
	if sb.is_empty():
		return {}
	var kind := String(teller.get("kind", "townsfolk"))
	var hon := honesty(seed, teller, sb, day) if not bool(teller.get("honest", false)) and not bool(sb.get("plain", false)) and not (bool(sb.get("first", false)) and bool(teller_row(kind).get("knows_first", false))) else String(HONESTY[0])      # lane N: at the inn's table the others would laugh
	var c := claim_of(seed, teller, sb, hon, day)
	var name := String(sb.get("name", ""))
	var text := claim_text(String(c["topic"]), int(c["level"]), name)
	if String(c["topic"]) == String(sb["topic"]):
		text += String(sb.get("because", ""))      # why it is so, where the game knows it; a tale of something else has no such reason
	var way := way_text(teller.get("pos", Vector3.ZERO), sb["pos"], String(sb.get("road", "")), where_of(teller, sb))
	var line := voice_line(kind, text, way, seed, String(teller.get("id", "")), day)
	var own: Array = sb.get("says", [])                  # what is said of this one and no other (the lands' own beasts); a liar has only his lie
	if not own.is_empty() and String(c["topic"]) == String(sb["topic"]):
		line = "%s %s." % [RealmRng.pick_from(own, seed, hash_id(String(teller.get("id", ""))), STREAM, day * 64 + 61, _noise()), cap(way)]
	return {"subject": sb, "honesty": hon, "claim_topic": String(c["topic"]), "claim_level": int(c["level"]), "intended": String(c["intended"]),
		"text": text, "way": way, "line": line, "mark": mark_words(kind, text)}
