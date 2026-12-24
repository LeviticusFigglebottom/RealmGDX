class_name ScoreWhy
extends RefCounted
## Why this music now: what is happening, in one word, and the reason in a line for the gauge. Pure: the same facts give
## the same answer. The order is the order of weight: what a man cannot look away from comes first.


## `players`: somebody plays an instrument within hearing. `news`: what the last notice means ("death", "" none) while
## it is fresh. `hunted_from`: so near a danger takes the music of road and wild away before a blow falls. Answers {state, reason}.
static func of(f: SoundFacts, news: String, players: bool, road_reach_m: float, hunted_from := 2.0) -> Dictionary:
	if f.down:
		return _s("down", "he lies on the ground: no music")
	if f.in_fight:
		return _s("battle", "he fights while the town is besieged") if f.siege and f.place != SoundFacts.DUNGEON else _s("fight", "somebody fights him")
	if players:
		return _s("players", "somebody plays here: no other music")
	if news != "":
		return _s(news, "news: %s" % f.news if f.news != "" else "it has just happened")
	if f.sitting != "":
		return _s(f.sitting, "he sits in the %s" % f.sitting)
	if f.vault:
		return _s("vault", "he is in the vault")
	if f.place == SoundFacts.DUNGEON:
		return _s("dread", "a deep level of a %s" % f.dungeon_kind) if f.dungeon_level > 1 or f.dungeon_kind == "crypt" else _s("dungeon", "under ground: %s" % f.dungeon_kind)
	if f.siege and f.town_near > 0.0:
		return _s("war", "the town is besieged")
	if f.holy > 0.5:
		return _s("holy", "beside a shrine")
	if f.town_near > 0.6:
		if f.night > 0.6:
			return _s("home_night" if f.town == "home" else "town_night", "a settlement by night")
		return _s("home", "the home village by day") if f.town == "home" else _s("town", "a town of the %s" % (f.people if f.people != "" else "hearthfolk"))
	if f.town_near > 0.0:
		return _s("none", "between the town and the country: neither")
	if f.place == SoundFacts.INSIDE:
		return _s("none", "in a house: only who plays in it")
	if f.head_under:
		return _s("none", "under water")
	if f.danger >= hunted_from:
		return _s("hunted", "something hunts near him: the music leaves off")
	if f.road_m <= road_reach_m:
		return _s("road_night", "on the road by night") if f.night > 0.6 else _s("road", "on the road by day")
	return _s("wild", "away from the road, %s" % f.biome)


static func _s(state: String, reason: String) -> Dictionary:
	return {"state": state, "reason": reason}
