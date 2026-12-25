class_name TownWorld
extends RefCounted
## What kind of world the walked town stands in, read from the living Chronicle and the journey's rules (cloud PR).
##
## The people's talk took its ruler, realm, safety and laws from the cast file (valley_cast.json `settlement`), so in
## every world they named the same lord and the same bridge toll. `refresh` writes the true ones into the store's
## settlement_info, where DialogueContext.world already reads them, and adds `world`, the few facts a line may ask for:
##
##   rule     none | colony | free_city | council | theocracy | chiefdom | vast (one realm holds half the towns or more)
##            | feuding (FEUDING or more, none large) | wide (the same in a large land where war is no habit: too far apart to
##            quarrel) | crown
##   hold     firm | shaky (SHAKY), "" without a realm
##   realms   how many realms stand      share   the part of the held towns this town's realm holds (0..1)
##   wars     how many wars the town's realm is in
##   wild     0..4, monsters.pressure    undead, bandits, cults, guilds   0..3 (off, few, normal, many)
##   trade    0..1: a land that lives by trade (trade_level: many guilds, a council or a free city, many caravans)
##   quarrel  open | settled, with quarrel_a, quarrel_b (the two guilds), quarrel_over and quarrel_end: the quarrel of the
##            town's guilds, while the stories hold one (StoryEngine.town_facts); absent otherwise
##   hungry   the roads are walked by night (monsters.pressure very_high or monsters.undead plentiful)
##   deep     0..3, how thick the land is with old places to go down into (deep_level, from world.dungeon_density: 0 as usual)
##   borders  true where war is the land's habit (HABIT: wars frequent by the rules, or feuding realms): towns change hands
##   muster   "war" | "roll", while a recruiting serjeant takes any sword for it (AnySword); absent otherwise
##   fell_town, fell_to, fell_from, fell_ago, fell_here   the nearest town that changed hands in living memory (TownFalls)
##   magic    culture | free | licensed | feared | banned        climate   frozen .. hot
##
## Keyed to facts and rules, never to a preset's name: a world of the player's own making speaks the same way.
## A law is named only when the world keeps it (policies: conscription, tolls, magic_ban). Pure reads; no draws.

const JK := preload("res://core/journey_knobs.gd")
## This many realms and none of them near the size to end it (FEUD_SHARE of the held towns): a land of feuding lords.
const FEUDING := 5
const FEUD_SHARE := 0.35
const VAST_SHARE := 0.5
const LEVELS := {"off": 0, "none": 0, "few": 1, "rare": 1, "low": 1, "normal": 2, "medium": 2, "many": 3, "plentiful": 3, "high": 3, "very_high": 4}
## Below this legitimacy or cohesion people doubt that their realm will hold.
const SHAKY := 0.45
## war_frequency at this level and more makes war a land's habit; a world.size at this level is a wide one.
const HABIT := 3
const WIDE := 3
const SIZES := {"tiny": 0, "small": 1, "medium": 2, "large": 3, "huge": 4}
## world.dungeon_density from which old places are talked of, lived by, and what the land is known for (deep 1, 2, 3).
const DEEP_AT := [1.15, 1.4, 1.75]
const NUMBERS := ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "a dozen or more"]
const KINDS := ["free_city", "council", "theocracy", "chiefdom", "colony"]
## A tax this far over a fair ruler's (2 in 100) is one people complain of.
const HARD_TAX := 0.025


## Rewrites `store.settlement_info` for the town `row` (one get_settlements() row) in `session`'s world.
static func refresh(store: Object, session: Object, row: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if store == null or session == null or row.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:53")
	var ch: Object = session.get(&"chronicle") as Object
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:54")
	var realms: Array = []
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:55")
	if ch != null and ch.has_method(&"get_realms"):
		realms = (ch.call(&"get_realms") as Array).filter(func(r: Variant) -> bool:
			return r is Dictionary and bool((r as Dictionary).get("alive", false)) and int((r as Dictionary).get("settlements", 0)) > 0)
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:58")
	var owner := int(row.get("owner", 0))
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:59")
	var realm := {}
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:60")
	var held := 0
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:61")
	for r: Dictionary in realms:
		held += int(r["settlements"])
		if int(r.get("id", 0)) == owner:
			realm = r
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:65")
	var policy: Dictionary = ch.call(&"get_realm_policy", owner) if owner != 0 and ch != null and ch.has_method(&"get_realm_policy") else {}
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:66")
	var w := facts(realms.size(), realm, held, JK.overrides_of(session), realms)
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:67")
	w.merge(road_facts(session, int(row.get("id", 0))))
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:68")
	var si: Dictionary = (store.settlement_info as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:69")
	for k: String in ["safety", "prosperity", "food_security", "unrest", "garrison", "walls"]:
		if row.has(k):
			si[k] = row[k]
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:72")
	if realms.is_empty() and owner == 0 and ch != null and not ch.has_method(&"get_realms"):
		return w           # a stand-in Chronicle (tests, tools): the cast's own words stand
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:74")
	si["government"] = String(realm.get("government", "none")) if not realm.is_empty() else "none"
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:75")
	if realm.is_empty():
		si["faction"] = "nobody's realm"
		si["ruler"] = "the elders"
	else:
		si["faction"] = String(realm.get("name", ""))
		si["ruler"] = String(realm.get("leader_name", "")) if String(realm.get("leader_name", "")) != "" else "an empty seat"
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:81")
	si["policies"] = policies(policy, w)
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:82")
	w.merge(_quarrel(session))
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:83")
	w.merge(TownFalls.top(session))
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:84")
	var muster := AnySword.call_of(session)
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:85")
	if not muster.is_empty():
		w["muster"] = String(muster["war"])
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:87")
	si["world"] = w
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:88")
	store.settlement_info = si
	zzt = LoadTrace.zz(zzt, "town_world.gd refresh:89")
	return w


## The people of a house in the town (the Flagon's regulars have a store of their own) live where the town's people live: its
## name, ruler, realm, laws and world are `town`'s (a store refresh() keeps), the house keeps its own air. Told anew at
## every coming in, so a ruler who fell since is fallen here too.
static func lodge(house: Object, town: Object) -> bool:
	var zzt := Time.get_ticks_usec()
	if house == null or town == null or (town.settlement_info as Dictionary).is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "town_world.gd lodge:98")
	var si: Dictionary = (town.settlement_info as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "town_world.gd lodge:99")
	if (house.settlement_info as Dictionary).has("ambience"):
		si["ambience"] = house.settlement_info["ambience"]
	zzt = LoadTrace.zz(zzt, "town_world.gd lodge:101")
	house.settlement_info = si
	zzt = LoadTrace.zz(zzt, "town_world.gd lodge:102")
	if town.get(&"town_names") is Dictionary and house.get(&"town_names") is Dictionary:
		house.set(&"town_names", (town.get(&"town_names") as Dictionary).duplicate(true))      # the realm's enemy, by its name
	zzt = LoadTrace.zz(zzt, "town_world.gd lodge:104")
	var said := String(si.get("name", ""))
	zzt = LoadTrace.zz(zzt, "town_world.gd lodge:105")
	if said != "":
		(house.names as Dictionary)[house.settlement_id] = {"name": said, "first": said}
	zzt = LoadTrace.zz(zzt, "town_world.gd lodge:107")
	return true


## What lies down the road from settlement `from_id` in the wide country (the session's roster, laid from its plan): `far_city` the
## greatest place of these parts by name, `far_way` the quarter it lies in, `far_real` whether it is a city, `far_town` and
## `far_town_way` the other great place. {} in the near country, and in the greatest place itself but for `far_here`.
const CITY_TIER := 3
static func road_facts(session: Object, from_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vm: Object = session.get(&"valley_map") as Object if session != null else null
	zzt = LoadTrace.zz(zzt, "town_world.gd road_facts:116")
	if vm == null or not (vm.get(&"hamlets") is Array):
		return {}
	zzt = LoadTrace.zz(zzt, "town_world.gd road_facts:118")
	var here := Vector2.ZERO
	zzt = LoadTrace.zz(zzt, "town_world.gd road_facts:119")
	var part := {}
	zzt = LoadTrace.zz(zzt, "town_world.gd road_facts:120")
	for h: Variant in vm.get(&"hamlets"):
		if not (h is Dictionary):
			continue
		if int((h as Dictionary).get("settlement_id", 0)) == from_id:
			here = (h as Dictionary).get("pos_m", Vector2.ZERO)
		if String((h as Dictionary).get("part", "")) in ["town", "city"]:
			part[String(h["part"])] = h
	zzt = LoadTrace.zz(zzt, "town_world.gd road_facts:127")
	if not part.has("city"):
		return {}
	zzt = LoadTrace.zz(zzt, "town_world.gd road_facts:129")
	var c: Dictionary = part["city"]
	zzt = LoadTrace.zz(zzt, "town_world.gd road_facts:130")
	var out := {"far_city": String(c["name"]), "far_real": int(c.get("plan_tier", 0)) >= CITY_TIER, "far_here": int(c["settlement_id"]) == from_id,
		"far_way": way_word((c["pos_m"] as Vector2) - here)}
	zzt = LoadTrace.zz(zzt, "town_world.gd road_facts:132")
	if part.has("town") and int(part["town"]["settlement_id"]) != from_id:
		out["far_town"] = String(part["town"]["name"])
		out["far_town_way"] = way_word((part["town"]["pos_m"] as Vector2) - here)
	zzt = LoadTrace.zz(zzt, "town_world.gd road_facts:135")
	return out


## The quarter a way over the map leads to (x east, y south).
static func way_word(d: Vector2) -> String:
	var zzt := Time.get_ticks_usec()
	return ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"][posmod(roundi(rad_to_deg(d.angle_to(Vector2.UP)) / -45.0), 8)]


static func facts(realms: int, realm: Dictionary, held: int, ov: Dictionary, all: Array = []) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var share := float(realm.get("settlements", 0)) / maxf(1.0, float(held))
	zzt = LoadTrace.zz(zzt, "town_world.gd facts:145")
	var gov := String(realm.get("government", "monarchy"))
	zzt = LoadTrace.zz(zzt, "town_world.gd facts:146")
	var rule := "crown"
	zzt = LoadTrace.zz(zzt, "town_world.gd facts:147")
	if realm.is_empty():
		rule = "none"
	elif gov in KINDS:
		rule = gov
	elif share >= VAST_SHARE:
		rule = "vast"
	elif realms >= FEUDING and share < FEUD_SHARE:
		rule = "wide" if int(SIZES.get(String(ov.get("world.size", "medium")), 2)) >= WIDE and _level(ov, "politics.war_frequency", 1) < HABIT else "feuding"
	zzt = LoadTrace.zz(zzt, "town_world.gd facts:155")
	var out := {"rule": rule, "hold": "" if realm.is_empty() else ("shaky" if minf(float(realm.get("legitimacy", 1.0)), float(realm.get("cohesion", 1.0))) < SHAKY else "firm"),
		"realms": realms, "realms_said": NUMBERS[realms] if realms < NUMBERS.size() else "a score of", "share": snappedf(share, 0.01), "wars": int(realm.get("wars", 0)),
		"magic": String(ov.get("magic.legality", "culture")), "climate": String(ov.get("world.climate", "temperate"))}    # land: ok, the rule the realm was made with, no place
	zzt = LoadTrace.zz(zzt, "town_world.gd facts:158")
	out.merge(levels(ov))
	zzt = LoadTrace.zz(zzt, "town_world.gd facts:159")
	out["deep"] = deep_level(ov)
	zzt = LoadTrace.zz(zzt, "town_world.gd facts:160")
	out["borders"] = rule == "feuding" or _level(ov, "politics.war_frequency", 1) >= HABIT
	zzt = LoadTrace.zz(zzt, "town_world.gd facts:161")
	out["trade"] = trade_level(ov, gov if not realm.is_empty() else "")
	zzt = LoadTrace.zz(zzt, "town_world.gd facts:162")
	if int(out["wars"]) == 0:                                      # others' war: the largest realm in one, and its foe
		var a := {}
		for r: Dictionary in all:
			if int(r.get("wars", 0)) > 0 and (a.is_empty() or int(r["settlements"]) > int(a["settlements"])):
				a = r
		for r: Dictionary in all:
			if not a.is_empty() and Array(a.get("at_war_with", [])).has(int(r.get("id", 0))):
				out["far_a"] = String(a["name"])
				out["far_b"] = String(r["name"])
				break
	zzt = LoadTrace.zz(zzt, "town_world.gd facts:172")
	out["dread"] = int(out["wild"]) >= 4 or int(out["undead"]) >= 3 or int(out["bandits"]) >= 3 or int(out["wars"]) > 0 or out.has("far_a")   # theme-lint: ok (a level, not shown)
	zzt = LoadTrace.zz(zzt, "town_world.gd facts:173")
	out["hungry"] = is_hungry(ov)      # the dark is hungry here (HungryNight): nobody is easy about anything
	zzt = LoadTrace.zz(zzt, "town_world.gd facts:174")
	return out


## Do this world's rules send something along the roads by night (monsters.pressure very_high, monsters.undead plentiful)?
static func is_hungry(ov: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return _level(ov, "monsters.pressure", 1) >= 4 or _level(ov, "monsters.undead", 2) >= 3


## How much of each trouble the journey's rules bring (LEVELS).
static func levels(ov: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"wild": _level(ov, "monsters.pressure", 1), "undead": _level(ov, "monsters.undead", 2), "bandits": _level(ov, "factions.bandits", 2),
		"cults": _level(ov, "factions.cults", 1), "guilds": _level(ov, "factions.guilds", 2)}


## How thick the land is with old places, 0 (as usual, or fewer) .. 3 (DEEP_AT).
static func deep_level(ov: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var d := float(ov.get("world.dungeon_density", 1.0))
	zzt = LoadTrace.zz(zzt, "town_world.gd deep_level:191")
	return DEEP_AT.filter(func(x: float) -> bool: return d >= x).size()


## The same for a session's world; nothing of the Chronicle is read.
static func deep_of(session: Object) -> int:
	var zzt := Time.get_ticks_usec()
	return deep_level(JK.overrides_of(session)) if session != null else 0


## How far the land lives by trade, 0 (the usual) .. 1: many guilds, a realm without a throne, more caravans than usual.
## Rules, never a preset's name: a player who sets them himself gets the same roads.
static func trade_level(ov: Dictionary, government: String) -> float:
	var zzt := Time.get_ticks_usec()
	var t := 0.4 if _level(ov, "factions.guilds", 2) >= 3 else 0.0
	zzt = LoadTrace.zz(zzt, "town_world.gd trade_level:203")
	t += 0.4 if government in ["free_city", "council"] else 0.0
	zzt = LoadTrace.zz(zzt, "town_world.gd trade_level:204")
	t += 0.5 * clampf(float(ov.get("economy.caravan_density", 1.0)) - 1.0, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "town_world.gd trade_level:205")
	return snappedf(clampf(t, 0.0, 1.0), 0.01)


## What the townsfolk know of the quarrel of their guilds ({} without one).
static func _quarrel(session: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var gs: Object = session.get(&"game_session") as Object
	zzt = LoadTrace.zz(zzt, "town_world.gd _quarrel:211")
	var e: Variant = gs.call(&"get_subsystem", StoryEngine.SUB_NAME) if gs != null else null
	zzt = LoadTrace.zz(zzt, "town_world.gd _quarrel:212")
	return (e as StoryEngine).town_facts() if e is StoryEngine else {}


## The facts of the town the session is in now ({} without a living world).
static func of_session(session: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	zzt = LoadTrace.zz(zzt, "town_world.gd of_session:218")
	if ch == null or not ch.has_method(&"get_realms") or not ch.has_method(&"get_settlements"):
		return {}
	zzt = LoadTrace.zz(zzt, "town_world.gd of_session:220")
	var sid := int(session.get(&"active_settlement_id")) if session.get(&"active_settlement_id") != null else 0
	zzt = LoadTrace.zz(zzt, "town_world.gd of_session:221")
	var owner := 0
	zzt = LoadTrace.zz(zzt, "town_world.gd of_session:222")
	for s: Variant in ch.call(&"get_settlements"):
		if s is Dictionary and int((s as Dictionary).get("id", 0)) == sid:
			owner = int((s as Dictionary).get("owner", 0))
			break
	zzt = LoadTrace.zz(zzt, "town_world.gd of_session:226")
	var realm := {}
	zzt = LoadTrace.zz(zzt, "town_world.gd of_session:227")
	var held := 0
	zzt = LoadTrace.zz(zzt, "town_world.gd of_session:228")
	var n := 0
	zzt = LoadTrace.zz(zzt, "town_world.gd of_session:229")
	var all: Array = []
	zzt = LoadTrace.zz(zzt, "town_world.gd of_session:230")
	for r: Variant in ch.call(&"get_realms"):
		if r is Dictionary and bool((r as Dictionary).get("alive", false)) and int((r as Dictionary).get("settlements", 0)) > 0:
			n += 1
			all.append(r)
			held += int((r as Dictionary)["settlements"])
			if owner != 0 and int((r as Dictionary).get("id", 0)) == owner:
				realm = r
	zzt = LoadTrace.zz(zzt, "town_world.gd of_session:237")
	return facts(n, realm, held, JK.overrides_of(session), all)


## What a stranger has seen on his way in: the one thing that marks this world most (orientation.json `world_arrival`),
## "" where nothing does.
static func arrival_key(w: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if w.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "town_world.gd arrival_key:245")
	if int(w.get("deep", 0)) >= 3 and int(w.get("wild", 1)) < 4:      # what the land is known for, war or no war
		return "deep_war" if int(w.get("wars", 0)) > 0 else "deep"
	zzt = LoadTrace.zz(zzt, "town_world.gd arrival_key:247")
	if int(w.get("wars", 0)) > 0:
		return "vast_war" if String(w.get("rule", "")) == "vast" else "war"      # an empire's war is not a feud
	zzt = LoadTrace.zz(zzt, "town_world.gd arrival_key:249")
	if int(w.get("wild", 1)) >= 4:
		return "wild"
	zzt = LoadTrace.zz(zzt, "town_world.gd arrival_key:251")
	if w.has("far_a"):
		return "far_war"
	zzt = LoadTrace.zz(zzt, "town_world.gd arrival_key:253")
	if String(w.get("rule", "")) in ["none", "colony"]:
		return "colony"
	zzt = LoadTrace.zz(zzt, "town_world.gd arrival_key:255")
	if String(w.get("rule", "")) in ["free_city", "council"] or int(w.get("guilds", 2)) >= 3:
		return "guilds"
	zzt = LoadTrace.zz(zzt, "town_world.gd arrival_key:257")
	if String(w.get("rule", "")) == "feuding":
		return "feuding"
	zzt = LoadTrace.zz(zzt, "town_world.gd arrival_key:259")
	if String(w.get("rule", "")) == "vast":
		return "vast_shaky" if String(w.get("hold", "")) == "shaky" else "vast"
	zzt = LoadTrace.zz(zzt, "town_world.gd arrival_key:261")
	return ""


## What troubles this world brings to a notice board: kind of situation -> weight against the others (1 is usual).
## A world with nothing marked about it leans nowhere.
static func board_lean(w: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "town_world.gd board_lean:268")
	if w.is_empty():
		return out
	zzt = LoadTrace.zz(zzt, "town_world.gd board_lean:270")
	var add := func(kind: String, m: float) -> void: out[kind] = float(out.get(kind, 1.0)) * m
	zzt = LoadTrace.zz(zzt, "town_world.gd board_lean:271")
	var wild := int(w.get("wild", 1))
	zzt = LoadTrace.zz(zzt, "town_world.gd board_lean:272")
	if wild >= 2:
		add.call("threat", 1.0 + 0.9 * float(wild - 1))
		add.call("missing_person", 1.0 + 0.4 * float(wild - 1))
	zzt = LoadTrace.zz(zzt, "town_world.gd board_lean:275")
	if int(w.get("bandits", 2)) >= 3:
		add.call("caravan_missing", 2.6)
		add.call("threat", 1.4)
	zzt = LoadTrace.zz(zzt, "town_world.gd board_lean:278")
	if int(w.get("cults", 1)) >= 3:
		add.call("heresy", 3.0)
	zzt = LoadTrace.zz(zzt, "town_world.gd board_lean:280")
	if int(w.get("guilds", 2)) >= 3:
		add.call("debt", 2.6)
		add.call("ambition_blocked", 2.6)
	zzt = LoadTrace.zz(zzt, "town_world.gd board_lean:283")
	if int(w.get("deep", 0)) >= 2:
		add.call("missing_person", 1.0 + 0.4 * float(w["deep"]))
		add.call("lost_item", 1.0 + 0.3 * float(w["deep"]))
	zzt = LoadTrace.zz(zzt, "town_world.gd board_lean:286")
	if int(w.get("wars", 0)) > 0:
		add.call("siege", 1.6)
		add.call("feud", 1.6)
	zzt = LoadTrace.zz(zzt, "town_world.gd board_lean:289")
	match String(w.get("rule", "crown")):
		"vast":
			add.call("plot_forming", 2.2)
			add.call("succession", 1.8)
		"feuding":
			add.call("feud", 2.6)
			add.call("siege", 1.8)
		"none", "colony":
			add.call("shortage", 2.4)
			add.call("lost_item", 1.6)
			add.call("plot_forming", 0.2)
			add.call("succession", 0.1)
			add.call("siege", 0.3)
		"free_city", "council":
			add.call("debt", 1.4)
			add.call("plot_forming", 1.5)
	zzt = LoadTrace.zz(zzt, "town_world.gd board_lean:305")
	return out


## Whether the kind of world gives its people their hopes (`hope`); elsewhere each has a want of his own (DialogueContext).
static func sets_hopes(w: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(w.get("rule", "")) in ["none", "colony", "vast", "feuding"] or int(w.get("wild", 1)) >= 4


## Whether there is a guild whose seat somebody could want.
static func has_guild_seat(w: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return int(w.get("guilds", 2)) >= 1 and not String(w.get("rule", "")) in ["none", "colony"]


## What a person here hopes for ("One day I'll have ..."), by the world they live in.
static func hope(w: Dictionary, id: int) -> String:
	var zzt := Time.get_ticks_usec()
	var pool: Array = ["a workshop of my own", "a bit of land with my name on it"]
	zzt = LoadTrace.zz(zzt, "town_world.gd hope:321")
	match String(w.get("rule", "")):
		"none", "colony":
			pool = ["a field past the last fence", "a stone house on my own claim", "a well that nobody else drinks from"]
		"vast":
			pool = ["a post in the capital", "the bailiff's chair", "a seal of my own"]
		"feuding":
			pool = ["the lord's favour", "a quiet farm no army marches through", "a captain's pay"]
	zzt = LoadTrace.zz(zzt, "town_world.gd hope:328")
	if int(w.get("deep", 0)) >= 3:
		pool = ["a rope that I trust", "a door nobody has opened yet", "a map with no white on it", "one good find, and then a chair by the fire"]
	zzt = LoadTrace.zz(zzt, "town_world.gd hope:330")
	if int(w.get("wild", 1)) >= 4:
		pool = ["a house with stone walls and one good door", "a winter with nobody missing at the end of it", "a dog that never sleeps"]
	elif int(w.get("guilds", 2)) >= 3:
		pool = pool + ["the guild seat", "a stall under the guild's own roof"]
	zzt = LoadTrace.zz(zzt, "town_world.gd hope:334")
	return String(pool[posmod(id, pool.size())])


## The laws people speak of, each only while the world keeps it.
static func policies(policy: Dictionary, w: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_world.gd policies:340")
	if int(policy.get("army_troops", 0)) > 0:
		out.append("conscription")      # RealmWatch: Belorgard's own march with the realm's host
	zzt = LoadTrace.zz(zzt, "town_world.gd policies:342")
	if float(policy.get("tax_rate", 0.0)) >= HARD_TAX:
		out.append("tolls")
	zzt = LoadTrace.zz(zzt, "town_world.gd policies:344")
	if String(w.get("magic", "")) == "banned":
		out.append("magic_ban")
	zzt = LoadTrace.zz(zzt, "town_world.gd policies:346")
	return out


static func _level(ov: Dictionary, key: String, fallback: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(LEVELS.get(String(ov.get(key, "")), fallback))
