class_name ValleyLife
extends RefCounted
## B2 "a life in the world" (cloud X): one place where the life systems (skills, factions, companions, property,
## law) offer themselves to the walked valley's interact key without each editing LivingValley's three interact
## functions.
##
## A provider is any Object with:
##   interact_candidates(lv: LivingValley, pos: Vector3, fwd: Vector3) -> Array   InteractPick candidates; each
##       needs a unique "id", "pos", "reach", "fixed" and may carry anything else. ValleyLife stamps "kind" = "life"
##       and "provider" = the provider's name.
##   interact_prompt(lv: LivingValley, t: Dictionary) -> String                    "[E] ..." words for the HUD
##   use_interact_target(lv: LivingValley, t: Dictionary) -> bool                  true when the key was used
## Optional: on_valley_tick(lv: LivingValley, dt: float) for a provider that also lives on the frame.
##
## Providers are registered by name in register_all() below: one line per part, so parallel lanes touch one line
## each. Per player slot only (MULTIPLAYER_READY): providers read lv.local_slot; nothing here is a singleton.

const META := &"valley_life"
const KIND := "life"

var _providers: Dictionary = {}   # name -> Object
var _order: Array[String] = []
var _tick_list: Array[Object] = []
var _cand_names: Array[String] = []
var _cand_list: Array[Object] = []
var _room_names: Array[String] = []
var _room_list: Array[Object] = []
var _passing_text := ""
var _quiet_last_pos := Vector3.INF
var _quiet_world_id := 0
var _quiet_places_n := -1
var quiet := RoadQuiet.new()      # cloud Y (G137): the road's everyday life does not ask at every step


static func of(lv: Node) -> ValleyLife:
	if lv == null:
		return null
	if lv.has_meta(META):
		return lv.get_meta(META) as ValleyLife
	var vl := ValleyLife.new()
	lv.set_meta(META, vl)
	vl.register_all(lv)
	return vl


## One line per B2 part. Keep this list sorted by name.
func register_all(_lv: Node) -> void:
	add_provider("any_sword", AnySword.new())  # cloud PR: the levy's notice and the way to the recruiting serjeant (game/people/any_sword.gd)
	add_provider("captive", ValleyCaptive.new())  # cloud X: held at the outlaws' camp after a lost fight (valley_captive.gd)
	add_provider("carters", ValleyCarters.new())  # cloud MQ: grain for another town on a real cart (game/world/carters)
	add_provider("companions", ValleyCompanionLife.new())  # B2 part 3: recruit, follow, opinions, camp, gear
	add_provider("earth_ways", EarthWays.new())  # lane DG: the ways digging matters (game/scenes/valley/dg/)
	add_provider("council_hall", TownCouncilHall.new())  # cloud CT, V91: the council's chamber under its hall (game/world/townlife/council_hall.gd)
	add_provider("entering", PlaceTroubles.new())  # cloud Y (G128): what is wrong in a town, found on coming into it (game/world/wild/entering)
	add_provider("factions", ValleyFactionHall.new())  # the realm's hall: join, rank, council, members' door
	add_provider("graves", GraveFire.new())  # lane creatures: a dead man asleep in his grave, and a light in the hand (game/world/wilds/grave_fire.gd)
	add_provider("fireside", ValleyFireside.new())  # who sits by the Flagon's fire because of what the hero did (valley_fireside.gd)
	add_provider("habits", ValleyHabits.new())  # cloud MQ: quirks seen and heard of an evening (game/world/matters)
	add_provider("hamlets", ValleyHamlets.new())  # cloud MQ: what is going on in each hamlet of the near country (game/world/hamlets)
	add_provider("home_visits", HomeVisits.new())  # cloud CT, P50: the ordinary homes, knocked at and walked into (game/world/townlife/home_visits.gd)
	add_provider("horses", ValleyHorseDealings.new())  # cloud WE: other people's horses, his own stolen, saddlebags (scenes/valley/we)
	add_provider("hunting", ValleyHuntingLaw.new())  # cloud WE: the kept hunting, its forester, licence and post (scenes/valley/we)
	add_provider("hungry_night", HungryNight.new())  # cloud PR: what walks the roads after dark where the rules let it (game/world/wild/night)
	add_provider("homestead", ValleyHouseInside.Keys.new())  # lane N V118: inside the player's own house (n/valley_house_inside.gd)
	add_provider("law", ValleyLawLife.new())  # cloud X B2 part 5: lock-up, assize, fence (valley_law_life.gd)
	add_provider("lives", ValleyLivesLife.new())  # cloud X lives: the graveside, the cradle, what the town has to tell of both
	add_provider("night", ValleyNightLife.new())  # cloud X night: the curfew, the watch, somebody in the dark (valley_night_life.gd)
	add_provider("magic", ValleyMagicLife.new())  # cloud SK: where magic is learned and spells are written (game/scenes/valley/sk/valley_magic_life.gd)
	add_provider("matters", ValleyMatters.new())  # cloud MQ: the town's quarrel, heard, joined, decided (game/world/matters)
	add_provider("named", ValleyNamed.new())  # cloud MQ: the day after, somebody names what he did (game/world/matters)
	add_provider("onward", ValleyOnward.new())  # cloud Y: short threads for days two to four (game/world/onward)
	add_provider("front", ValleyFront.new())  # cloud WE: weather one can read from afar, and it comes (scenes/valley/we)
	add_provider("open_sky", ValleyOpenSky.new())  # cloud WE: heat, lightning on a height, gales and the signs of them in the open country (scenes/valley/we)
	add_provider("places", ValleyPlaces.new())  # cloud Y parts 3/4: wild places, nests and hunting grounds (game/world/wild/places)
	add_provider("pleas", ValleyPleas.new())  # cloud MQ: the people a notice is about, and the deed done with them (game/world/pleas)
	add_provider("plots", PlotLife.new())  # cloud U plot: the realm's plot as people who come to the player (game/world/realm/plot_life.gd)
	add_provider("property", ValleyHomesLife.new())  # B2 property: houses for sale, home, chest, furnishings, lodger (valley_homes_life.gd)
	add_provider("realm_laws", RealmLawLife.new())  # cloud U laws: the laws' page, the watch at curfew (game/world/realm/realm_law_life.gd)
	add_provider("road_den", RoadDen.new())  # cloud W: the den whose beasts stop the town's carts (game/world/roadlife/road_den.gd)
	add_provider("roadlife", RoadLife.new())  # cloud U part 1: everyday traffic on every road (game/world/roadlife/)
	add_provider("rumours", ValleyRumours.new())  # cloud U parts 4/5: rumours that lead somewhere, signposts, the map's knowledge (game/world/rumours)
	add_provider("shelter", ValleyShelter.new())  # cloud WE: a roof as a reason to stop, and who else is under it (scenes/valley/we)
	add_provider("skill_book", ValleySkillBookLife.new())  # cloud SK: skill trees, learning by doing, choices by the fire (game/scenes/valley/sk)
	add_provider("skills", ValleySkillsLife.new())  # B2 skills: felt perks, skill toasts, forge trade, the drill-master
	add_provider("schools", ValleySchools.new())  # cloud SK: who teaches in the country's places, and the drill he does before them (game/scenes/valley/sk/valley_schools.gd)
	add_provider("ways", ValleyWays.new())  # cloud SK: the first lesson of magic, of the bow and of the light hand, each a small scene (game/scenes/valley/sk/valley_ways.gd)
	add_provider("teachers", ValleyTeachers.new())  # cloud SK: lessons in a skill from the people of the town, and books that teach (game/scenes/valley/sk/valley_teachers.gd)
	add_provider("town_sights", ValleyTownSights.new())  # cloud PR: what the square holds because of the world it lies in, and its one custom (game/world/townlife/town_sights.gd)
	add_provider("stealth", ValleyStealth.new())  # cloud X stealth: seen or not, and the eye on the HUD (x/valley_stealth.gd)
	add_provider("thief", ValleyThiefLife.new())  # cloud X stealth: a purse lifted, a locked chest (x/valley_thief_life.gd)
	add_provider("townlife", TownLife.new())  # cloud CT: the businesses inside a town's buildings (game/world/townlife/)
	add_provider("stories", ValleyStories.new())  # cloud MQ: the great stories, cast from the living world (game/world/stories/)
	add_provider("villains", ValleyVillains.new())  # cloud Y part 2: villains with a life (game/world/wild/villains/)
	add_provider("villages", ValleyVillages.new())  # cloud Y: the towns down the road, each with its own people and trouble (game/world/wild/villages)
	add_provider("way_meets", ValleyWayMeets.new())  # cloud WE: what the weather makes of the road between two places (scenes/valley/we)
	add_provider("wayside", WaysideLife.new())  # cloud U parts 2/3: life beside the road, animals crossing (game/world/wayside)
	add_provider("ways_down", ValleyWaysDown.new())  # cloud PR: people who live by the old holes under the hills (game/world/ways_down)
	add_provider("word_given", WordGiven.new())  # cloud W: loans, orders and a cart he walks beside, in the journal and on the goal line (game/quests/word_given.gd)
	add_provider("pines", CountryPines.new())  # lane N: a stand of wood by a town of the country (docs/cloud/n/reach/wishes.md)
	add_provider("wild", WildEncounters.new())  # cloud Y part 1: encounters on the road and in the wild
	add_provider("wilkin", ValleyWilkin.new())  # the first line: Marta's nephew under Hollowbone (valley_wilkin.gd)
	add_provider(ValleyOwnLife.NAME, ValleyOwnLife.new())  # cloud X: a journey that takes over a life begins in it (x/valley_own_life.gd)
	add_provider("wilkin_wagon", ValleyWagon.new())  # the first line: the Flagon's wagon on the crag and what is written in it (valley_wagon.gd)


func add_provider(name: String, p: Object) -> void:
	if p == null or name == "":
		return
	var existed := _providers.has(name)
	if not existed and ThemeTown.runs("life:" + name):   # B5: a theme's own town runs the systems it names
		_order.append(name)
	_providers[name] = p
	if existed:
		_rebuild_provider_lists()
	elif ThemeTown.runs("life:" + name):
		if p.has_method(&"on_valley_tick"):
			_tick_list.append(p)
		if p.has_method(&"interact_candidates"):
			_cand_names.append(name)
			_cand_list.append(p)
		if p.has_method(&"holds_player"):
			_room_names.append(name)
			_room_list.append(p)


func _rebuild_provider_lists() -> void:
	_tick_list.clear()
	_cand_names.clear()
	_cand_list.clear()
	_room_names.clear()
	_room_list.clear()
	for n: String in _order:
		var p: Object = _providers[n]
		if p == null:
			continue
		if p.has_method(&"on_valley_tick"):
			_tick_list.append(p)
		if p.has_method(&"interact_candidates"):
			_cand_names.append(n)
			_cand_list.append(p)
		if p.has_method(&"holds_player"):
			_room_names.append(n)
			_room_list.append(p)


func provider(name: String) -> Object:
	return _providers.get(name, null)


func provider_names() -> Array[String]:
	return _order.duplicate()


## The provider whose own closed room `pos` is in ("" for none): the street above it is out of reach there.
func room_of(lv: Node, pos: Vector3) -> String:
	for i in _room_list.size():
		if bool(_room_list[i].call(&"holds_player", lv, pos)):
			return _room_names[i]
	return ""


func candidates(lv: Node, pos: Vector3, fwd: Vector3) -> Array:
	var out: Array = []
	var only := room_of(lv, pos)
	if only != "":
		var p: Object = _providers.get(only, null)
		if p != null and p.has_method(&"interact_candidates"):
			for c: Variant in p.call(&"interact_candidates", lv, pos, fwd):
				if c is Dictionary:
					var d: Dictionary = c
					d["kind"] = KIND
					d["provider"] = only
					out.append(d)
	else:
		out = candidates_part(lv, pos, fwd, 0, 1)
	return quiet.filter(out, pos)


## Piece `k` of `of_n` of the providers' candidates above ground, not yet filtered (LivingValley.ask_step asks a piece a frame).
func candidates_part(lv: Node, pos: Vector3, fwd: Vector3, k: int, of_n: int) -> Array:
	var out: Array = []
	var n_all := _cand_list.size()
	for i in range(n_all * k / of_n, n_all * (k + 1) / of_n):
		var n := _cand_names[i]
		for c: Variant in _cand_list[i].call(&"interact_candidates", lv, pos, fwd):
			if c is Dictionary:
				var d: Dictionary = c
				d["kind"] = KIND
				d["provider"] = n
				out.append(d)
	return out


func prompt(lv: Node, t: Dictionary) -> String:
	var p: Object = _providers.get(String(t.get("provider", "")), null)
	if p == null or not p.has_method(&"interact_prompt"):
		return ""
	return String(p.call(&"interact_prompt", lv, t))


func use(lv: Node, t: Dictionary) -> bool:
	var p: Object = _providers.get(String(t.get("provider", "")), null)
	if p == null or not p.has_method(&"use_interact_target"):
		return false
	return bool(p.call(&"use_interact_target", lv, t))


## A journey stands (boot, Continue, quick load): a provider with on_loaded(lv) lets go of what belonged to the last one.
func loaded(lv: Node) -> void:
	for n: String in _order:
		var p: Object = _providers[n]
		if p != null and p.has_method(&"on_loaded"):
			p.call(&"on_loaded", lv)


## Whether the words on the screen are a passer-by's or a beast's (they stand there a moment longer than the offer).
func _passing(lv: Node, text: String) -> bool:
	for c: Dictionary in quiet.offered:
		if _passing_text != text and prompt(lv, c) == text:
			_passing_text = text
	return _passing_text == text


## Behind a card, after hours that passed there: one system a call does what the new hour asks of it all at once. True when one did.
func settle_hour(lv: Node) -> bool:
	for p: Object in _tick_list:
		if p.has_method(&"settle_hour") and bool(p.call(&"settle_hour", lv)):
			return true
	return false


func tick(lv: Node, dt: float) -> void:
	var a := lv.get(&"player_actor") as Node3D
	if a != null and is_instance_valid(a):
		var pos := a.global_position
		quiet.tick(pos, dt)
		var w: Variant = lv.get(&"world")
		var wid := (w as Object).get_instance_id() if w is Object and is_instance_valid(w) else 0
		var wild := _providers.get("wild", null) as WildEncounters
		var places := _providers.get("places", null) as ValleyPlaces
		var country := wild != null and places != null and WildEncounters.is_country(lv)
		var pn := places.plan_list.size() if country else 0
		var dx := pos.x - _quiet_last_pos.x
		var dz := pos.z - _quiet_last_pos.z
		if not _quiet_last_pos.is_finite() or wid != _quiet_world_id or pn != _quiet_places_n or dx * dx + dz * dz > 0.0004 or (country and wild._by_road.size() < pn):
			_quiet_last_pos = pos
			_quiet_world_id = wid
			_quiet_places_n = pn
			var ms := WildEncounters.town_edges_m(lv, pos)
			if country:
				ms.append_array(wild.place_edges_m(lv, places, pos))
			quiet.ahead(ms)
		var hud: Variant = lv.get(&"hud")
		if hud is ValleyHUD and (hud as ValleyHUD).is_prompt_visible() and not ValleyMounts.is_saddle_words((hud as ValleyHUD).prompt_text()):
			quiet.heard(_passing(lv, (hud as ValleyHUD).prompt_text()))
	for p: Object in _tick_list:
		p.call(&"on_valley_tick", lv, dt)
