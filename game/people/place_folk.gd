extends RefCounted
## Who lives at a place of the open country (people lane, docs/cloud/y/BODIES.md, "Its people"; data/surfacing/place_folk.json). One answer for
## all the 88 kinds: from the place's id, the world's seed, the day, the land's own people and the hour come who is there, what he
## wears and holds, what he does at which of the body's spots, and where he is when he is not to be seen. A pure function: no clock of
## the machine, no counter, nothing kept. What happened to somebody there is the place's own memory ("folk" in its state: slot ->
## {gone: "dead" | "moved" | ...}) and goes before everything said here.
##
##   var folk := PlaceFolk.of({id, kind, key, day, culture, biome, state, folk, sky})     # [{slot, id, who, calling, from, to}]
##   PlaceFolk.at_hour(folk[0], 9.5, sky, spots)                                       # {spot, does, holds, where}; spot "" = not to be seen

const LandDress := preload("res://people/land_dress.gd")
const REL := "surfacing/place_folk.json"
const LIVED := ["intact", "occupied"]          # in a ruin nobody lives (a kind may say otherwise: `states`)
const ALWAYS := [0.0, 24.0]
const ROUND_H := 0.25                          # work that goes to and fro (a calling's `rounds`) changes its spot this often

static func doc() -> Dictionary:
	return PoiStyle._json(REL)                 # read once, behind its own lock (the bodies grow on workers)


static func has_kind(kind: String) -> bool:
	return (doc()["kinds"] as Dictionary).has(kind)


## Can anybody be met there at all?
static func has_people(kind: String) -> bool:
	var r: Dictionary = (doc()["kinds"] as Dictionary).get(kind, {})
	return r.has("live") or r.has("come")


## Everybody of a place on that day, living there or come for the day; the same call gives the same people for ever.
static func of(place: Dictionary) -> Array:
	var out: Array = []
	var kind := String(place["kind"])
	var row: Dictionary = (doc()["kinds"] as Dictionary).get(kind, {})
	if row.is_empty() or String(place.get("state", "intact")) not in (row.get("states", LIVED) as Array):
		return out
	var told: Dictionary = place.get("folk", {})
	var n := {}
	for w: String in row.get("live", []):
		n[w] = int(n.get(w, 0)) + 1
		var slot := w if int(n[w]) == 1 else "%s%d" % [w, n[w]]
		if not (told.get(slot, {}) as Dictionary).has("gone"):
			out.append(_one(place, slot, w, slot, ALWAYS))
	var day := int(place.get("day", 0))
	var i := 0
	for c: Array in row.get("come", []):
		# Those who travel together come on the same days.
		var die := roll(place, "day%d%s" % [day, "" if bool(row.get("together", false)) else String(c[0])])
		i += 1
		if die >= float(c[1]):
			continue
		var slot := "%s@%d" % [c[0], day]
		if not (told.get(slot, {}) as Dictionary).has("gone"):
			out.append(_one(place, slot, String(c[0]), slot, [float(c[2]), float(c[3])]))
	return out


static func roll(place: Dictionary, what: String) -> float:
	return float(absi(hash("folk|%s|%d|%s" % [place["id"], int(place.get("key", 0)), what])) % 100003) / 100003.0


static func _one(place: Dictionary, slot: String, calling: String, face: String, hours: Array) -> Dictionary:
	var c: Dictionary = (doc()["callings"] as Dictionary)[calling]
	var sd := absi(hash("folk|%s|%d|face|%s" % [place["id"], int(place.get("key", 0)), face])) % 1000003
	var look: Dictionary = c.get("look", {})
	var who := {&"person_seed": sd, &"lineage_seed": sd % 9973 + 1, &"culture": StringName(String(place.get("culture", "hearthfolk"))),
		&"role": StringName(String(look.get("role", "commoner"))), &"wealth": StringName(String(look.get("wealth", "common"))),
		&"age_band": StringName(String(look.get("age_band", "adult"))), &"sex": StringName(String(look.get("sex", "f" if (sd & 1) == 1 else "m")))}
	var climate := LandDress.of(String(place.get("biome", "")), "", LandDress.seen(place.get("sky", {})))
	if climate != &"":
		who[&"climate"] = climate
	if look.has("gear_kit"):
		who[&"gear_kit"] = StringName(String(look["gear_kit"]))
	if c.has("calling"):
		who[&"calling"] = StringName(String(c["calling"]))
	return {"slot": slot, "id": "%s/%s" % [place["id"], slot], "kind": String(place["kind"]), "who": who, "calling": calling, "from": float(hours[0]), "to": float(hours[1])}


## What he is at now. `sky`: PoiSky.of there (who goes in from what is its rule). `spots`: the hooks the body has; a row whose spot it lacks is done at
## the place he is known by (person:...). `where` says in words where somebody is who is not to be seen.
static func at_hour(p: Dictionary, hour: float, sky := {}, spots: Array = []) -> Dictionary:
	var c: Dictionary = (doc()["callings"] as Dictionary)[p["calling"]]
	var home := String(c.get("home", "away"))
	if hour < float(p["from"]) or hour >= float(p["to"]):
		return {"spot": "", "does": "", "holds": "", "where": home}
	var known := ""
	for r: Array in c["day"]:
		if String(r[2]).begins_with("person:"):
			known = String(r[2])
			break
	for r: Array in c["day"]:
		if hour < float(r[0]) or hour >= float(r[1]):
			continue
		if _drives_in(p, sky) and not bool(c.get("stays_out", false)):
			return {"spot": "", "does": "", "holds": "", "where": String(c.get("under", "under a roof somewhere, till it is over"))}
		var spot := String(r[2])
		var round: Array = (c.get("rounds", {}) as Dictionary).get(spot, [])
		if not round.is_empty() and round.all(func(q: Array) -> bool: return q[0] in spots):
			var q: Array = round[int(floorf((hour - float(r[0])) / ROUND_H)) % round.size()]
			return {"spot": String(q[0]), "does": String(q[1]), "holds": String(q[2]), "brings": String(q[3]), "where": ""}
		if not spots.is_empty() and spot not in spots:
			spot = known
		return {"spot": spot, "does": String(r[3]), "holds": String(r[4]), "where": ""}
	if "bed" in spots and c.has("sleeps"):
		return {"spot": "bed", "does": "asleep", "holds": "", "where": ""}
	return {"spot": "", "does": "", "holds": "", "where": home}


static func _drives_in(p: Dictionary, sky: Dictionary) -> bool:
	return not sky.is_empty() and PoiSky.gone_in(String(p.get("kind", "")), PoiSky.MILD.merged(sky, true))


## Why nobody is at a place, and what shows that somebody was: {} where people live.
static func empty_of(kind: String) -> Dictionary:
	return ((doc()["kinds"] as Dictionary).get(kind, {}) as Dictionary).get("empty", {})
