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
var _passing_text := ""
var quiet := RoadQuiet.new()      # cloud Y (G137): the road's everyday life does not ask at every step


static func of(lv: Node) -> ValleyLife:
	var zzt := Time.get_ticks_usec()
	if lv == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_life.gd of:30")
	if lv.has_meta(META):
		return lv.get_meta(META) as ValleyLife
	zzt = LoadTrace.zz(zzt, "valley_life.gd of:32")
	var vl := ValleyLife.new()
	zzt = LoadTrace.zz(zzt, "valley_life.gd of:33")
	lv.set_meta(META, vl)
	zzt = LoadTrace.zz(zzt, "valley_life.gd of:34")
	vl.register_all(lv)
	zzt = LoadTrace.zz(zzt, "valley_life.gd of:35")
	return vl


## One line per B2 part. Keep this list sorted by name.
func register_all(_lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	add_provider("any_sword", AnySword.new())  # cloud PR: the levy's notice and the way to the recruiting serjeant (game/people/any_sword.gd)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:41")
	add_provider("captive", ValleyCaptive.new())  # cloud X: held at the outlaws' camp after a lost fight (valley_captive.gd)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:42")
	add_provider("carters", ValleyCarters.new())  # cloud MQ: grain for another town on a real cart (game/world/carters)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:43")
	add_provider("companions", ValleyCompanionLife.new())  # B2 part 3: recruit, follow, opinions, camp, gear
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:44")
	add_provider("earth_ways", EarthWays.new())  # lane DG: the ways digging matters (game/scenes/valley/dg/)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:45")
	add_provider("council_hall", TownCouncilHall.new())  # cloud CT, V91: the council's chamber under its hall (game/world/townlife/council_hall.gd)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:46")
	add_provider("entering", PlaceTroubles.new())  # cloud Y (G128): what is wrong in a town, found on coming into it (game/world/wild/entering)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:47")
	add_provider("factions", ValleyFactionHall.new())  # the realm's hall: join, rank, council, members' door
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:48")
	add_provider("habits", ValleyHabits.new())  # cloud MQ: quirks seen and heard of an evening (game/world/matters)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:49")
	add_provider("hamlets", ValleyHamlets.new())  # cloud MQ: what is going on in each hamlet of the near country (game/world/hamlets)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:50")
	add_provider("home_visits", HomeVisits.new())  # cloud CT, P50: the ordinary homes, knocked at and walked into (game/world/townlife/home_visits.gd)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:51")
	add_provider("horses", ValleyHorseDealings.new())  # cloud WE: other people's horses, his own stolen, saddlebags (scenes/valley/we)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:52")
	add_provider("hunting", ValleyHuntingLaw.new())  # cloud WE: the kept hunting, its forester, licence and post (scenes/valley/we)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:53")
	add_provider("hungry_night", HungryNight.new())  # cloud PR: what walks the roads after dark where the rules let it (game/world/wild/night)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:54")
	add_provider("homestead", ValleyHouseInside.Keys.new())  # lane N V118: inside the player's own house (n/valley_house_inside.gd)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:55")
	add_provider("law", ValleyLawLife.new())  # cloud X B2 part 5: lock-up, assize, fence (valley_law_life.gd)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:56")
	add_provider("lives", ValleyLivesLife.new())  # cloud X lives: the graveside, the cradle, what the town has to tell of both
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:57")
	add_provider("night", ValleyNightLife.new())  # cloud X night: the curfew, the watch, somebody in the dark (valley_night_life.gd)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:58")
	add_provider("magic", ValleyMagicLife.new())  # cloud SK: where magic is learned and spells are written (game/scenes/valley/sk/valley_magic_life.gd)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:59")
	add_provider("matters", ValleyMatters.new())  # cloud MQ: the town's quarrel, heard, joined, decided (game/world/matters)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:60")
	add_provider("named", ValleyNamed.new())  # cloud MQ: the day after, somebody names what he did (game/world/matters)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:61")
	add_provider("onward", ValleyOnward.new())  # cloud Y: short threads for days two to four (game/world/onward)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:62")
	add_provider("open_sky", ValleyOpenSky.new())  # cloud WE: heat, lightning on a height, gales and the signs of them in the open country (scenes/valley/we)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:63")
	add_provider("places", ValleyPlaces.new())  # cloud Y parts 3/4: wild places, nests and hunting grounds (game/world/wild/places)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:64")
	add_provider("pleas", ValleyPleas.new())  # cloud MQ: the people a notice is about, and the deed done with them (game/world/pleas)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:65")
	add_provider("plots", PlotLife.new())  # cloud U plot: the realm's plot as people who come to the player (game/world/realm/plot_life.gd)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:66")
	add_provider("property", ValleyHomesLife.new())  # B2 property: houses for sale, home, chest, furnishings, lodger (valley_homes_life.gd)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:67")
	add_provider("realm_laws", RealmLawLife.new())  # cloud U laws: the laws' page, the watch at curfew (game/world/realm/realm_law_life.gd)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:68")
	add_provider("roadlife", RoadLife.new())  # cloud U part 1: everyday traffic on every road (game/world/roadlife/)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:69")
	add_provider("rumours", ValleyRumours.new())  # cloud U parts 4/5: rumours that lead somewhere, signposts, the map's knowledge (game/world/rumours)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:70")
	add_provider("skill_book", ValleySkillBookLife.new())  # cloud SK: skill trees, learning by doing, choices by the fire (game/scenes/valley/sk)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:71")
	add_provider("skills", ValleySkillsLife.new())  # B2 skills: felt perks, skill toasts, forge trade, the drill-master
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:72")
	add_provider("teachers", ValleyTeachers.new())  # cloud SK: lessons in a skill from the people of the town, and books that teach (game/scenes/valley/sk/valley_teachers.gd)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:73")
	add_provider("town_sights", ValleyTownSights.new())  # cloud PR: what the square holds because of the world it lies in, and its one custom (game/world/townlife/town_sights.gd)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:74")
	add_provider("stealth", ValleyStealth.new())  # cloud X stealth: seen or not, and the eye on the HUD (x/valley_stealth.gd)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:75")
	add_provider("thief", ValleyThiefLife.new())  # cloud X stealth: a purse lifted, a locked chest (x/valley_thief_life.gd)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:76")
	add_provider("townlife", TownLife.new())  # cloud CT: the businesses inside a town's buildings (game/world/townlife/)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:77")
	add_provider("stories", ValleyStories.new())  # cloud MQ: the great stories, cast from the living world (game/world/stories/)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:78")
	add_provider("villains", ValleyVillains.new())  # cloud Y part 2: villains with a life (game/world/wild/villains/)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:79")
	add_provider("villages", ValleyVillages.new())  # cloud Y: the towns down the road, each with its own people and trouble (game/world/wild/villages)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:80")
	add_provider("wayside", WaysideLife.new())  # cloud U parts 2/3: life beside the road, animals crossing (game/world/wayside)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:81")
	add_provider("ways_down", ValleyWaysDown.new())  # cloud PR: people who live by the old holes under the hills (game/world/ways_down)
	zzt = LoadTrace.zz(zzt, "valley_life.gd register_all:82")
	add_provider("wild", WildEncounters.new())  # cloud Y part 1: encounters on the road and in the wild


func add_provider(name: String, p: Object) -> void:
	var zzt := Time.get_ticks_usec()
	if p == null or name == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_life.gd add_provider:88")
	if not _providers.has(name) and ThemeTown.runs("life:" + name):   # B5: a theme's own town runs the systems it names
		_order.append(name)
	zzt = LoadTrace.zz(zzt, "valley_life.gd add_provider:90")
	_providers[name] = p


func provider(name: String) -> Object:
	var zzt := Time.get_ticks_usec()
	return _providers.get(name, null)


func provider_names() -> Array[String]:
	var zzt := Time.get_ticks_usec()
	return _order.duplicate()


## The provider whose own closed room `pos` is in ("" for none): the street above it is out of reach there.
func room_of(lv: Node, pos: Vector3) -> String:
	var zzt := Time.get_ticks_usec()
	for n: String in _order:
		var p: Object = _providers[n]
		if p != null and p.has_method(&"holds_player") and bool(p.call(&"holds_player", lv, pos)):
			return n
	zzt = LoadTrace.zz(zzt, "valley_life.gd room_of:107")
	return ""


func candidates(lv: Node, pos: Vector3, fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_life.gd candidates:112")
	var only := room_of(lv, pos)
	zzt = LoadTrace.zz(zzt, "valley_life.gd candidates:113")
	for n: String in ([only] as Array[String] if only != "" else _order):
		var p: Object = _providers[n]
		if p == null or not p.has_method(&"interact_candidates"):
			continue
		for c: Variant in p.call(&"interact_candidates", lv, pos, fwd):
			if c is Dictionary:
				var d: Dictionary = c
				d["kind"] = KIND
				d["provider"] = n
				out.append(d)
	zzt = LoadTrace.zz(zzt, "valley_life.gd candidates:123")
	return quiet.filter(out, pos)


func prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var p: Object = _providers.get(String(t.get("provider", "")), null)
	zzt = LoadTrace.zz(zzt, "valley_life.gd prompt:128")
	if p == null or not p.has_method(&"interact_prompt"):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_life.gd prompt:130")
	return String(p.call(&"interact_prompt", lv, t))


func use(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var p: Object = _providers.get(String(t.get("provider", "")), null)
	zzt = LoadTrace.zz(zzt, "valley_life.gd use:135")
	if p == null or not p.has_method(&"use_interact_target"):
		return false
	zzt = LoadTrace.zz(zzt, "valley_life.gd use:137")
	return bool(p.call(&"use_interact_target", lv, t))


## A journey stands (boot, Continue, quick load): a provider with on_loaded(lv) lets go of what belonged to the last one.
func loaded(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	for n: String in _order:
		var p: Object = _providers[n]
		if p != null and p.has_method(&"on_loaded"):
			p.call(&"on_loaded", lv)


## Whether the words on the screen are a passer-by's or a beast's (they stand there a moment longer than the offer).
func _passing(lv: Node, text: String) -> bool:
	var zzt := Time.get_ticks_usec()
	for c: Dictionary in quiet.offered:
		if _passing_text != text and prompt(lv, c) == text:
			_passing_text = text
	zzt = LoadTrace.zz(zzt, "valley_life.gd _passing:153")
	return _passing_text == text


func tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var a := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_life.gd tick:158")
	if a != null and is_instance_valid(a):
		quiet.tick(a.global_position, dt)
		var ms := WildEncounters.town_edges_m(lv, a.global_position)
		var wild := provider("wild") as WildEncounters
		var places := provider("places") as ValleyPlaces
		if wild != null and places != null and WildEncounters.is_country(lv):
			ms.append_array(wild.place_edges_m(lv, places, a.global_position))
		quiet.ahead(ms)
		var hud: Variant = lv.get(&"hud")
		if hud is ValleyHUD and (hud as ValleyHUD).is_prompt_visible():
			quiet.heard(_passing(lv, (hud as ValleyHUD).prompt_text()))
	zzt = LoadTrace.zz(zzt, "valley_life.gd tick:169")
	for n: String in _order:
		var p: Object = _providers[n]
		if p != null and p.has_method(&"on_valley_tick"):
			p.call(&"on_valley_tick", lv, dt)
