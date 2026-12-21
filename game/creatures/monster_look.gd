class_name MonsterLook
extends RefCounted
## What a monster species is to look at, for whatever fields it (dungeon bestiaries, the wilds): its creature-kit figure,
## how high and thick it stands, which of its looks one body wears, what a blow on it rings like. All of it is read from
## the figure's own file (data/creatures/<id>.json: `stature`, `leader`, `impact`, written by tools/creatures/); no code
## here knows a species by name.

const DEFAULT := {"height": 1.4, "radius": 0.36, "length": 0.8, "clear": 0.0}


static func has(creature: String) -> bool:
	return creature != "" and CreatureLibrary.has(creature)


## {height, radius, length, clear} in metres; {} when the figure states none (the farm and forest animals).
static func stature(creature: String) -> Dictionary:
	return CreatureLibrary.spec_of(creature).get("stature", {}) as Dictionary


static func impact(creature: String, fallback := "flesh") -> String:
	return String(CreatureLibrary.spec_of(creature).get("impact", fallback))


static func clips(creature: String) -> Dictionary:
	return CreatureLibrary.spec_of(creature).get("clips", {}) as Dictionary


## Which coat a body wears: a leader its leader's look, the rest the others in turn, so a band is mixed and its head
## can be picked out. `uid` any number of its own.
static func coat(creature: String, uid: int, leads: bool) -> int:
	var spec := CreatureLibrary.spec_of(creature)
	var names: Array = (spec.get("coats", {"plain": {}}) as Dictionary).keys()
	var head := names.find(String(spec.get("leader", "")))
	if head >= 0 and leads:
		return head
	if head < 0 or names.size() < 2:
		return posmod(uid, names.size())
	var i := posmod(uid, names.size() - 1)
	return i if i < head else i + 1


## A size that fits under `headroom` metres of roof, never below 0.45 of its own (a young one), 1.0 in the open.
static func fit(creature: String, headroom: float) -> float:
	var h := float(stature(creature).get("height", DEFAULT["height"]))
	return clampf(headroom / maxf(h, 0.1), 0.45, 1.0)
