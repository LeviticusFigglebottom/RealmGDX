class_name MonsterLook
extends RefCounted
## What a monster species is to look at, for whatever fields it (dungeon bestiaries, the wilds): its creature-kit figure,
## how high and thick it stands, which of its looks one body wears, what a blow on it rings like. All of it is read from
## the figure's own file (data/creatures/<id>.json: `stature`, `leader`, `impact`, written by tools/creatures/); no code
## here knows a species by name.

const DEFAULT := {"height": 1.4, "radius": 0.36, "length": 0.8, "clear": 0.0}


static var season := -1                # 0 spring .. 3 winter, set by the world's director; -1: nobody has said


static func has(creature: String) -> bool:
	return creature != "" and CreatureLibrary.has(creature)


## {height, radius, length, clear} in metres; {} when the figure states none (the farm and forest animals).
static func stature(creature: String) -> Dictionary:
	return CreatureLibrary.spec_of(creature).get("stature", {}) as Dictionary


## How far before its middle each drawn blow of a great one comes, metres at size 1: {plain, heavy, sweep}; {} when its file
## says nothing. A fight that lets a blow hurt just so far is never unfair to the eye.
static func reach(creature: String) -> Dictionary:
	return CreatureLibrary.spec_of(creature).get("reach", {}) as Dictionary


## {high, half}: its tallest moment and its widest to a side in all it does, metres at size 1, for whoever lays out its hall.
static func needs(creature: String) -> Dictionary:
	return CreatureLibrary.spec_of(creature).get("needs", {}) as Dictionary


static func impact(creature: String, fallback := "flesh") -> String:
	return String(CreatureLibrary.spec_of(creature).get("impact", fallback))


static func clips(creature: String) -> Dictionary:
	return CreatureLibrary.spec_of(creature).get("clips", {}) as Dictionary


## The clip of a figure nearest to what a scene asks of it, in the words of the farm and forest animals as well as the
## monsters': a scene that wants a beast `alert`, `crouch`ed on its kill or `sit`ting gets what this one has for that.
static func clip_for(creature: String, want: String) -> String:
	var has_c := clips(creature)
	if has_c.has(want):
		return want
	for c: String in ({"alert": ["notice", "stand"], "crouch": ["feed", "rest"], "sit": ["rest"], "lie": ["rest"], "graze": ["feed"], "eat": ["feed"],
			"notice": ["alert"], "feed": ["crouch", "graze"], "rest": ["lie", "sleep", "sit"], "run": ["gallop", "walk"]}.get(want, []) as Array):
		if has_c.has(c):
			return c
	return "stand"


## What to draw for a species that a scene (a road encounter, a den) wants to show: [creature, coat, size]. Every species of
## the game has a body of its own; [] only for one no data knows. `uid` any number of its own, so a pack is mixed.
static func stand_in(species: String, uid := 0, leads := false) -> Array:
	var c := DungeonBestiary.creature_of(species)
	if not has(c):
		return []
	return [c, coat(c, uid, leads), float(age(c, uid, leads, INF)[1])]


## Which coat a body wears: a leader its leader's look, the rest the others in turn, so a band is mixed and its head
## can be picked out. `uid` any number of its own.
## In a kind that goes with the year (`seasons`) it is one of the looks it has now.
static func coat(creature: String, uid: int, leads: bool) -> int:
	var spec := CreatureLibrary.spec_of(creature)
	if LordShow.is_lord(spec):
		return 0                                  # its other coats are what is left of it (LordShow)
	var names: Array = (spec.get("coats", {"plain": {}}) as Dictionary).keys()
	var year := spec.get("seasons", []) as Array
	if season >= 0 and season < year.size():
		var now := year[season] as Array
		return maxi(0, names.find(String(now[posmod(uid, now.size())])))
	var head := names.find(String(spec.get("leader", "")))
	if head >= 0 and leads:
		return head
	if head < 0 or names.size() < 2:
		return posmod(uid, names.size())
	var i := posmod(uid, names.size() - 1)
	return i if i < head else i + 1


## A size that fits under `headroom` metres of roof, never below 0.45 of its own (a young one's half), 1.0 in the open.
static func fit(creature: String, headroom: float) -> float:
	var h := float(stature(creature).get("height", DEFAULT["height"]))
	return clampf(headroom / maxf(h, 0.1), 0.12 if ages(creature).size() > 1 else 0.45, 1.0)


## A kind that is met young, grown and ancient ({name: size}); {} for the rest.
static func ages(creature: String) -> Dictionary:
	return CreatureLibrary.spec_of(creature).get("ages", {}) as Dictionary


## How old this one is: [name, size]. `roll` any number of its own. One in three is young, one in five ancient, a lair's
## leader never young; none is older than its roof is high.
static func age(creature: String, roll: int, leads: bool, headroom: float) -> Array:
	var all := ages(creature)
	var h := float(stature(creature).get("height", DEFAULT["height"]))
	if all.is_empty():
		return ["", fit(creature, headroom)]
	var r := posmod(roll, 15)
	var want := "ancient" if r < 3 else ("young" if r < 8 and not leads else "grown")
	for n: String in [want, "grown", "young"]:
		if float(all.get(n, 99.0)) <= float(all.get(want, 1.0)) and float(all[n]) * h <= headroom:
			return [n, float(all[n])]
	return ["young", minf(float(all["young"]), fit(creature, headroom))]
