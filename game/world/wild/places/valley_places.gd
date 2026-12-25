class_name ValleyPlaces
extends RefCounted
## Cloud Y parts 3/4: the walked valley's places outside the town, nests and hunting grounds, on the interact key.
## A ValleyLife provider ("places"); per LivingValley, for its own player slot (lv.local_slot). No RNG of its own
## (RealmRng keyed by the world seed, the place, the day and the attempt), no player singletons.
##
##   places   WildPlaces plans a bounded set of the 88 POI types on the countryside (anchors, biome natives, the
##            Chronicle's sites near the valley); walking up shows "[E] <prompt>", E opens a card with who is there,
##            the story (the Chronicle's battle, lair or events) and the choices of its template; outcomes are kept
##            in WildPlacesStore (shared: looted, tended, laid, cleared; per slot: used today, boons, discoveries)
##            and the world answers (looters come back after days, a tended shrine starts a rumour).
##   nests    WildNests lives each nest's and ground's population to today (season, famine, war) and the player
##            hunts a ground (stalk / track / snares: meat and hides into the pack through the item ledger) and
##            confronts a nest (scout / fight / drive off). The wolf den's fight wakes the valley's own wolf pack
##            (ValleyCombatEncounters); each wolf killed is one fewer in the den. Clearing a nest clears its LairSim
##            lair (lair_ref) too.
##   found    a place first seen (WildSight: within sight, faced, and a clear line from the eye over the ground and
##            through walls; owner's order 2026-12-22: no place is found while out of sight) is remembered per slot: a
##            toast, a journal line and a map pin.
##   country  REALM_REGION=1: WildCountry plans the wide country's places (along its roads, round its hamlets, one in
##            each empty page, and the region's farmstead) on the region's design and the seed; they join plan_list and
##            are offered, found and drawn on exactly as the valley's are. WildCountryNests gives it a few dens and
##            hunting grounds of its own (3-5), which join nest_list and live, are hunted and are found as the basin's.
##   nature   the PC nature lane's set pieces (RegionPager.places.items_in, read duck-typed: nothing when absent): the
##            ten kinds of data/surfacing/nature_acts.json that invite a hand get a prompt and a card of their own
##            (water, a shrine's boon, a reveal, an omen, luck, a find or a bite, a fey rest with a price, honey and
##            stings, who camped here). They are not "found" or pinned; the other kinds have no button.
##   roads    encounter_hooks(lv, pos) offers the "wild" director looters near a fresh battlefield, pilgrims toward
##            a shrine, a beast on a kill near a swollen nest, highwaymen near an occupied camp, a ghost at night;
##            on_encounter_outcome(lv, hook, choice, outcome) answers back (a nest loses a beast, looters scatter).

const PROVIDER := "places"
const CAND := "places:"
const REACH_DEFAULT_M := 5.0   # a place's prompt is offered this near (flat), unless wild_places.json valley.reach_m says
const VANTAGE_PREFIX := "vantage:"
const DISCOVER_M := 16.0       # a valley place is found within this when seen (wild_places.json valley.sight.sight_m)
const ACTS_REL := "surfacing/nature_acts.json"
const NAT := "nat:"             # a nature set piece's id: nat:<kind>:<key>
const NAT_POI := "n:"           # its entry in nature_acts.json places
const NAT_REACH_LOOK_M := 16.0  # set pieces are looked up this far round the player
const TICK_S := 0.5            # discovery, the den's wolves and the day are looked at this often
const WOLF_IDS: Array[String] = ["wolf_alpha", "wolf_stalker", "wolf_runner"]
const BANDIT_IDS: Array[String] = ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman"]
const TICKS_PER_DAY := 1440
## How long a driven-off nest leaves the roads alone (days).
const DRIVE_PAUSE_DAYS := 10
const DRIVE_FAIL_HURT := 0.12   # a drive that fails costs this share of your health
const LUCK_STALK := 0.15        # a luck boon's edge on a stalk
const SCOUTED_HURT := 0.6       # a nest fought after watching it (or with a luck boon) hurts this much as much
const WARD_MULT := 0.35         # a ward boon: the roads' hostile kinds this likely
const OMEN_MULT := 1.6          # an ill omen: this likely
const HOSTILE_KINDS: Array[String] = ["highwaymen", "deserters", "beast_on_kill", "ghost", "cultists", "looters"]
## Hunting draws: the monsters' hunt stream (RealmRng), keyed by the place, the day and the slot's attempt.
const STREAM_HUNT := RealmRng.STREAM_MON_HUNT

var wp: WildPlaces = null
var wn: WildNests = null
var wc: WildCountry = null
var acts: Dictionary = {}        # nature_acts.json
var country_list: Array = []     # WildCountry rows (also in plan_list), REALM_REGION=1 only
var country_nests: Array = []    # WildCountryNests rows (also in nest_list and wn), REALM_REGION=1 only
var wcn: WildCountryNests = null
var hunt: WildHunt = null        # the grounds hunted with bow and body (game/world/wild/hunt)
var country_ms := 0.0            # what planning the country took
var nature_source: Object = null # tests: an object with items_in(Rect2) in place of the region's set pieces
var risk_force := -1             # tests: -1 the draw decides; 0 a risk never strikes; 1 it always does
var _country_key := ""
var _nature_rows: Dictionary = {}   # nat id -> row, as offered
var plan_list: Array = []        # WildPlaces.plan rows
var nest_list: Array = []        # [{id, kind: nest | ground, pos: Vector3}]
var last_outcome: Dictionary = {}
var toast_log: Array[String] = []
var plan_count := 0              # times the valley was planned (tests: once per world and day)
var last_found: Dictionary = {}  # the last discovery: {id, journal, pin} (the surfaces' answers, "" = queued)
var finds := {}                     # each of them by its id (two may come at one glance)

var _lv: Node = null
var _plan_key := ""
var _acc := 0.0
var _card: InteractionCardPresenter = null
var _open: Dictionary = {}       # {type: place | nest | ground, id}
var _markers: Node3D = null
var scenic: ScenicStand = null      # the scenic places' own forms (the country on)
var dens := BeastLairs.new()          # the grown beasts of the dens with a body, live as he comes near
var bodies: PoiBodyStand = null     # the bodies of the 88 kinds, those that have one (world/pois/bodies)
var memory := ValleyMemory.new()    # the picture stone and the dark place: this world's past, near home
var _wolf_alive: Dictionary = {}


func _init() -> void:
	var zzt := Time.get_ticks_usec()
	acts = WildPlaces.load_json(ACTS_REL)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _init:92")
	wp = WildPlaces.new(WildPlaces.whole(acts))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _init:93")
	wn = WildNests.new()
	zzt = LoadTrace.zz(zzt, "valley_places.gd _init:94")
	wc = WildCountry.new(wp)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _init:95")
	wcn = WildCountryNests.new(wc)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _init:96")
	hunt = WildHunt.new(self)


# ------------------------------------------------------------------ readers

static func _session(lv: Node) -> ValleySession:
	var zzt := Time.get_ticks_usec()
	return lv.get(&"session") as ValleySession if lv != null else null


static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot")) if lv != null else 0


static func _world(lv: Node) -> ValleyWorld:
	var zzt := Time.get_ticks_usec()
	return lv.get(&"world") as ValleyWorld if lv != null else null


func store(lv: Node) -> WildPlacesStore:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd store:115")
	return WildPlacesStore.of(s) if s != null else null


static func _tick(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _tick:120")
	return int(s.chronicle.call(&"get_tick")) if s != null and s.chronicle != null else 0


static func today(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return _tick(lv) / TICKS_PER_DAY


static func hour(lv: Node) -> float:
	var zzt := Time.get_ticks_usec()
	return float(posmod(_tick(lv), TICKS_PER_DAY)) / 60.0


func _seed(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _seed:133")
	return int(s.world_seed) if s != null else 1


func _settlement_row(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _home_row(_session(lv))


static func _home_row(s: ValleySession) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if s == null or s.chronicle == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_places.gd _home_row:143")
	for r_v: Variant in s.chronicle.call(&"get_settlements"):
		if r_v is Dictionary and int((r_v as Dictionary).get("id", 0)) == int(s.active_settlement_id):
			return r_v
	zzt = LoadTrace.zz(zzt, "valley_places.gd _home_row:146")
	return {}


## The world's pull on the land and its people: famine, war (the valley's realm), prosperity.
func world_facts(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var row := _settlement_row(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd world_facts:152")
	var war := false
	zzt = LoadTrace.zz(zzt, "valley_places.gd world_facts:153")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd world_facts:154")
	if s != null and s.chronicle != null and not row.is_empty():
		for r_v: Variant in s.chronicle.call(&"get_realms"):
			if r_v is Dictionary and int((r_v as Dictionary).get("id", 0)) == int(row.get("owner", 0)):
				war = int((r_v as Dictionary).get("wars", 0)) > 0
	zzt = LoadTrace.zz(zzt, "valley_places.gd world_facts:158")
	return {"famine": bool(row.get("famine", false)), "war": war, "prosperity": float(row.get("prosperity", 1.0))}


# ------------------------------------------------------------------ the plan

## Which land stands round him: its seed and its plan's digest. A load builds the new land into the world that stands, so by the world
## alone a journey of the near country opened in one of the wide kept the wide one's places and dens. Asked of the land and not of the
## session, which is the new one already while the old land still stands.
func _land_key(lv: Node, w: ValleyWorld) -> String:
	var zzt := Time.get_ticks_usec()
	var region: Object = w.get(&"region")
	zzt = LoadTrace.zz(zzt, "valley_places.gd _land_key:168")
	var design: RegionDesign = region.get(&"design") if region != null else null
	zzt = LoadTrace.zz(zzt, "valley_places.gd _land_key:169")
	return "%d:%d:%s" % [w.get_instance_id(), _seed(lv), String(design.plan.get("digest", "")) if design != null else "none"]


func ensure_plan(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var w := _world(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:174")
	if w == null or w.landscape == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:176")
	var key := "%s:%d" % [_land_key(lv, w), today(lv)]
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:177")
	if key == _plan_key:
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:179")
	_plan_key = key
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:180")
	plan_count += 1
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:181")
	var us0 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:182")
	var lay := layout(w.landscape, _session(lv))
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:183")
	var us1 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:184")
	nest_list = lay["nests"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:185")
	plan_list = lay["places"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:186")
	_keep_valley(lv, w)
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:187")
	_plan_country(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:188")
	_go_the_rounds(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:189")
	plan_list.append_array(country_list)
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:190")
	plan_list.append_array(_war_places(lv, w))
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:191")
	for r: Dictionary in country_nests:
		nest_list.append({"id": String(r["id"]), "kind": String(r["kind"]), "pos": r["pos"]})
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:193")
	var us2 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:194")
	memory.refresh(lv, self)
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:195")
	_stand_bodies(lv, w)
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:196")
	var us3 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:197")
	_build_markers(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd ensure_plan:198")
	plan_us = {"layout": us1 - us0, "country": us2 - us1, "memory": us3 - us2, "markers": Time.get_ticks_usec() - us3}


## Where the places, nests and grounds stand on `landscape` for `s` (no side effects): {places, nests}. ValleyWorld
## asks it before the flora is sown, so each stands in a clearing (lane N review, ValleySight.clear_for_places).
func layout(landscape: Object, s: ValleySession) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := WildPlaces.ValleyTerrain.new(landscape)
	zzt = LoadTrace.zz(zzt, "valley_places.gd layout:205")
	var rows: Array = s.chronicle.call(&"get_sites", "") if s != null and s.chronicle != null else []
	zzt = LoadTrace.zz(zzt, "valley_places.gd layout:206")
	var home := _home_row(s)
	zzt = LoadTrace.zz(zzt, "valley_places.gd layout:207")
	var sid := int(s.active_settlement_id) if s != null else 0
	# The day's plan is the day before's while nothing it hangs on is another: the ground, the town, and the Chronicle's sites by it.
	zzt = LoadTrace.zz(zzt, "valley_places.gd layout:209")
	var key := [t.ground_key(), int(s.world_seed) if s != null else 1, sid, float(home.get("x", 0)), float(home.get("z", 0)), s != null,
		rows.filter(func(r: Variant) -> bool: return r is Dictionary and int((r as Dictionary).get("near", 0)) == sid and wp.chronicle_poi(r) != "")]
	zzt = LoadTrace.zz(zzt, "valley_places.gd layout:211")
	if key != _lay_key:
		_lay_kept = _layout_new(t, landscape, s, rows, home)
		_lay_key = key
	zzt = LoadTrace.zz(zzt, "valley_places.gd layout:214")
	return _lay_kept.duplicate(true)


var _lay_key: Array = []
var _lay_kept: Dictionary = {}
var plan_us: Dictionary = {}     # what the day's plan took, by part


func _layout_new(t: WildPlaces.Terrain, landscape: Object, s: ValleySession, rows: Array, home: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var nests: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _layout_new:224")
	var reserved: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _layout_new:225")
	var snap := float(wn.model.get("snap_m", 24.0))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _layout_new:226")
	for id: String in wn.ids:
		if wn.is_country(id):                               # the country's stand where they were planned (_plan_country)
			continue
		var r := wn.rec(id)
		var at := wp.snap(t, float(r["xz"][0]), float(r["xz"][1]), snap)
		if not at.is_finite():
			continue
		nests.append({"id": id, "kind": String(r["kind"]), "pos": at})
		reserved.append([Vector2(at.x, at.z), 30.0])
	zzt = LoadTrace.zz(zzt, "valley_places.gd _layout_new:235")
	var places := wp.plan(int(s.world_seed) if s != null else 1, t, rows, int(s.active_settlement_id) if s != null else 0,
		Vector2(float(home.get("x", 0)), float(home.get("z", 0))), reserved, ValleyMemory.own_places(int(s.active_settlement_id)) if s != null else [])
	zzt = LoadTrace.zz(zzt, "valley_places.gd _layout_new:237")
	ValleyMemory.face_roads(places, landscape)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _layout_new:238")
	for p: Dictionary in places:                        # one with a body: the ground it takes, behind where one stands
		if PoiBody.has_body(String(p["poi"])) and not bool(p.get("anchor", false)):
			var lie := PoiBody.site(t, String(p["poi"]), p)
			var hv := PoiBody.half_of(String(p["poi"]))
			p["mid"] = Vector3((lie["mid"] as Vector2).x, float(lie["y"]), (lie["mid"] as Vector2).y)
			p["radius"] = maxf(hv.x, hv.y)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _layout_new:244")
	return {"places": places, "nests": nests}


## The country's places of this design, the scenic ones among them: pure of the seed, the design and the valley's own places (no
## lair, no loaded page), kept for the design they were asked for, so that the woods know them before the first tree is sown.
static var _country_kept: Dictionary = {}

## A journey keeps them (`lay`, its record under `key`): found once, and read from there ever after.
static func _country_places(p_wp: WildPlaces, t: WildCountry.RegionTerrain, world_seed: int, valley_rows: Array, s: ValleySession = null, lay_key := "") -> Array:
	var zzt := Time.get_ticks_usec()
	var id := t.d.get_instance_id()
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_places:254")
	var lay := RegionLay.register(s) if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_places:255")
	var said := lay.said(lay_key, "places") if lay != null else ""
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_places:256")
	if int(_country_kept.get("design", 0)) == id and int(_country_kept.get("seed", 0)) == world_seed and (said == "" or String(_country_kept.get("said", "")) == said):
		return (_country_kept["list"] as Array).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_places:258")
	var t0 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_places:259")
	var c := WildCountry.new(p_wp)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_places:260")
	c.first = s != null and RegionSwitch.first(s.country_rev)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_places:261")
	var n := WildCountryNests.new(c)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_places:262")
	var list: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_places:263")
	var dens: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_places:264")
	if said != "":
		list = RegionLay.rows_of(said).filter(func(r: Dictionary) -> bool: return p_wp.places.has(String(r.get("poi", ""))))
		for rd: Dictionary in t.roads():
			for i in range(1, (rd["points"] as PackedVector2Array).size()):
				c.stats["roads_m"] = float(c.stats.get("roads_m", 0.0)) + rd["points"][i].distance_to(rd["points"][i - 1])
		var dens_said := lay.said(lay_key, "nests")
		dens = n.from_kept(RegionLay.rows_of(dens_said)) if dens_said != "" else n.plan(world_seed, t, list)
	else:
		# The kinds that stand in the valley on this seed whatever happens (not the Chronicle's new battles: those come and go
		# with the years, and a country place must not move for them).
		list = c.plan(world_seed, t, valley_rows.filter(func(r: Dictionary) -> bool: return String(r.get("source", "")) in ["anchor", "native"]))
		if not c.first:
			_give_room(c, t, list)
		dens = n.plan(world_seed, t, list)              # where the dens would lie if no beast had its lair yet: they keep their room
		c.add_scenic(world_seed, t, list, dens, float(n.rules.get("place_clear_m", 260.0)))
		if not c.first:                                 # a camp he knows does not begin to move
			CampRounds.plan(world_seed, t, c, list)
		else:
			leave_bare(t, list, s)
			leave_bare(t, dens, s)
		lay_bodies(t, list)
		if lay != null:
			said = lay.say(lay_key, "places", list)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_places:287")
	_country_kept = {"design": id, "seed": world_seed, "list": list, "said": said, "dens": nest_bodies(null, dens), "nests": dens.map(func(d: Dictionary) -> Vector3: return d["pos"]),
		"ms": float(Time.get_ticks_usec() - t0) / 1000.0, "roads_m": float(c.stats.get("roads_m", 0.0))}
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_places:289")
	return (list as Array).duplicate(true)


## The country's dens and grounds, kept with the journey as its places are; their numbers and words are the data's of today.
func _country_dens(t: WildCountry.RegionTerrain, world_seed: int, s: ValleySession, lay_key: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var lay := RegionLay.register(s) if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_dens:295")
	var said := lay.said(lay_key, "nests") if lay != null else ""
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_dens:296")
	if said != "":
		return wcn.from_kept(RegionLay.rows_of(said))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_dens:298")
	var rows := wcn.plan(world_seed, t, CampRounds.all_grounds(country_list))      # and clear of where a camp stands in another season
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_dens:299")
	if s != null and RegionSwitch.first(s.country_rev):
		leave_bare(WildCountry.RegionTerrain.new(t.d, t.hamlet_places), rows, s)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_dens:301")
	lay_bodies(WildCountry.RegionTerrain.new(t.d, t.hamlet_places), rows)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_dens:302")
	if lay != null:
		lay.say(lay_key, "nests", WildCountryNests.to_keep(rows))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _country_dens:304")
	return rows


## The places and dens (`rows`) of a journey of the first country had no bodies. One gets its body, on the very spot, where it fits and
## nobody has been: neither he nor any other of the journey has uncovered the map there, marked or found it, or done anything at it. All
## others stay as they were and say so in their row (`bare`), which is written down with them: decided once, for later he will have been
## at more of them.
const UNSEEN_M := 80.0

static func leave_bare(t: WildPlaces.Terrain, rows: Array, s: ValleySession) -> void:
	var zzt := Time.get_ticks_usec()
	var mk := MapKnowledge.register(s)
	zzt = LoadTrace.zz(zzt, "valley_places.gd leave_bare:315")
	var store := WildPlacesStore.of(s)
	zzt = LoadTrace.zz(zzt, "valley_places.gd leave_bare:316")
	for r: Dictionary in rows:
		var poi := String((r["rec"] as Dictionary).get("poi", "") if r.has("rec") else r["poi"])
		if not PoiBody.has_body(poi):
			continue
		var id := String(r["id"])
		var at := Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z)
		var far := PoiBody.half_of(poi).length() + UNSEEN_M
		var known := mk.anyone_was_near(at, far) or not (store.places.get(id, {}) as Dictionary).is_empty()
		for slot: int in store.slots:
			known = known or (store.slots[slot]["discovered"] as Dictionary).has(id)
		for slot2: int in mk.slots():
			known = known or mk.world_pins(slot2, 0).any(func(m: Dictionary) -> bool: return Vector2(float(m["x"]), float(m["z"])).distance_to(at) < far)
		if known or not bool(PoiBody.site(t, poi, {"poi": poi, "pos": r["pos"]})["clear"]):
			r["bare"] = true


## The same inside the valley, for every journey begun before places had bodies there: which ones stay as they were is decided at its first
## opening and written down by their ids; what the Chronicle makes later has its body.
static var keeps_valley := true  # (a test plants false)

func _keep_valley(lv: Node, w: ValleyWorld) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _keep_valley:338")
	var lay := RegionLay.register(s) if s != null and s.country_rev <= RegionSwitch.NEAR else null
	zzt = LoadTrace.zz(zzt, "valley_places.gd _keep_valley:339")
	if lay == null or not keeps_valley:
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _keep_valley:341")
	var key := RegionLay.key_of(_seed(lv), int(w.get(&"settlement_id")))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _keep_valley:342")
	if lay.said(key, "valley") == "":
		var rows := plan_list.filter(func(p: Dictionary) -> bool: return not bool(p.get("anchor", false))) + nest_bodies(wn, nest_list)
		var region: Object = w.get(&"region")
		leave_bare(_body_ground(w, region.get(&"design") if region != null else null), rows, s)
		lay.say(key, "valley", rows.filter(func(r: Dictionary) -> bool: return bool(r.get("bare", false))).map(func(r: Dictionary) -> String: return String(r["id"])))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _keep_valley:347")
	var bare := RegionLay.rows_of(lay.said(key, "valley"))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _keep_valley:348")
	for r: Dictionary in plan_list + nest_list:
		if String(r["id"]) in bare:
			r["bare"] = true
			r.erase("mid")                                      # (layout: the ground its body would take)
			r.erase("radius")


## How each body lies on its spot, into its row (`lay`): a later rule for fronts, or a body of another size, turns no house round that
## he knows (PoiBody.site).
static func lay_bodies(t: WildCountry.RegionTerrain, rows: Array) -> void:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in rows:
		var poi := String((r["rec"] as Dictionary).get("poi", "") if r.has("rec") else r["poi"])
		if not PoiBody.has_body(poi) or bool(r.get("bare", false)) or not PoiBody.planned(r).is_empty():
			continue
		var lie := PoiBody.site(t, poi, {"poi": poi, "pos": r["pos"]})
		r["lay"] = {"at": r["pos"], "mid": lie["mid"], "yaw": lie["yaw"], "fall": lie["fall"], "clear": lie["clear"]}


## A place whose body finds no clear ground where it was laid (a battlefield is forty metres wide, a road post three) goes further into
## the land, up to ROOM_M, to the nearest spot that has room. What worldgen laid stays where it lies. Those that find none stay too.
const ROOM_M: Array[float] = [12.0, 24.0, 36.0, 48.0]

static func _give_room(c: WildCountry, t: WildCountry.CountryTerrain, list: Array) -> void:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in list:
		var poi := String(r["poi"])
		if not PoiBody.has_body(poi) or not PoiBody.planned(r).is_empty() or bool(PoiBody.site(t, poi, r)["clear"]):
			continue
		var at: Vector3 = r["pos"]
		var found := false
		for m in ROOM_M:
			for k in 12:
				var q := Vector2(at.x, at.z) + Vector2.from_angle(TAU * float(k) / 12.0) * m
				if c.ground_ok(t, q.x, q.y) != "":
					continue
				var tried := r.duplicate()
				tried["pos"] = Vector3(q.x, t.height(q.x, q.y), q.y)
				if bool(PoiBody.site(t, poi, tried)["clear"]):
					r["pos"] = tried["pos"]
					found = true
					break
			if found:
				break


## ValleyWorld, before the country's woods are sown: their ground is kept from the first block on, on a load as well.
static func hold_country(landscape: Object, region: Object, hamlets: Array, s: ValleySession, world: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var woods: Object = region.get(&"places") as Object if region != null else null
	zzt = LoadTrace.zz(zzt, "valley_places.gd hold_country:395")
	if s == null or not is_instance_valid(woods) or not woods.has_method(&"hold"):
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd hold_country:397")
	var vp := ValleyPlaces.new()
	zzt = LoadTrace.zz(zzt, "valley_places.gd hold_country:398")
	var lay := vp.layout(landscape, s)
	zzt = LoadTrace.zz(zzt, "valley_places.gd hold_country:399")
	var list := _country_places(vp.wp, WildCountry.RegionTerrain.new(region.get(&"design"), hamlets), int(s.world_seed), lay["places"], s, RegionLay.key_of(int(s.world_seed), int(world.get(&"settlement_id"))))
	zzt = LoadTrace.zz(zzt, "valley_places.gd hold_country:400")
	var st := ScenicStand.new()
	zzt = LoadTrace.zz(zzt, "valley_places.gd hold_country:401")
	st.setup(world, list, int(s.world_seed), false)
	zzt = LoadTrace.zz(zzt, "valley_places.gd hold_country:402")
	var held := st.ground_held()
	zzt = LoadTrace.zz(zzt, "valley_places.gd hold_country:403")
	st.free()
	zzt = LoadTrace.zz(zzt, "valley_places.gd hold_country:404")
	var bh := PoiBodyStand.ground_held(WildCountry.RegionTerrain.new(region.get(&"design"), hamlets), CampRounds.all_grounds(list) + (_country_kept["dens"] as Array))
	zzt = LoadTrace.zz(zzt, "valley_places.gd hold_country:405")
	(held[0] as Array).append_array(bh[0])
	zzt = LoadTrace.zz(zzt, "valley_places.gd hold_country:406")
	(held[1] as Array).append_array(bh[1])
	zzt = LoadTrace.zz(zzt, "valley_places.gd hold_country:407")
	for at: Vector3 in _country_kept.get("nests", []):       # a den or a ground without a body of its own is found in the open too, not in a thicket (T)
		(held[0] as Array).append(Vector3(at.x, at.z, NEST_CLEAR_M))
	zzt = LoadTrace.zz(zzt, "valley_places.gd hold_country:409")
	(held[1] as Array).append_array(PlaceSigns.floors(WildCountry.RegionTerrain.new(region.get(&"design"), hamlets), list))      # no blade on the ways from the road
	zzt = LoadTrace.zz(zzt, "valley_places.gd hold_country:410")
	woods.call(&"hold", held[0], held[1])


## REALM_REGION=1: the country's own places, once a world (they hang on the seed and the region's design only).
func _plan_country(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var w := _world(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _plan_country:416")
	var region: Object = w.get(&"region") if w != null else null
	zzt = LoadTrace.zz(zzt, "valley_places.gd _plan_country:417")
	if region == null or region.get(&"design") == null:
		country_list = []
		_country_base = []
		country_nests = []
		wn.set_country([])
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _plan_country:423")
	var key := _land_key(lv, w)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _plan_country:424")
	if key == _country_key:
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _plan_country:426")
	_country_key = key
	zzt = LoadTrace.zz(zzt, "valley_places.gd _plan_country:427")
	var t := WildCountry.RegionTerrain.new(region.get(&"design"), w.get(&"hamlet_places") if w.get(&"hamlet_places") is Array else [],
		w.get(&"wild_monsters") as Object)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _plan_country:429")
	var bare := WildCountry.RegionTerrain.new(region.get(&"design"), t.hamlet_places)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _plan_country:430")
	var kept_key := RegionLay.key_of(_seed(lv), int(w.get(&"settlement_id")))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _plan_country:431")
	country_list = _country_places(wp, bare, _seed(lv), plan_list, _session(lv), kept_key)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _plan_country:432")
	_country_base = country_list
	zzt = LoadTrace.zz(zzt, "valley_places.gd _plan_country:433")
	country_nests = _country_dens(t, _seed(lv), _session(lv), kept_key)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _plan_country:434")
	wc.stats["ms"] = float(_country_kept.get("ms", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _plan_country:435")
	wc.stats["roads_m"] = float(_country_kept.get("roads_m", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _plan_country:436")
	wn.set_country(country_nests)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _plan_country:437")
	_stand_scenic(lv, w, region)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _plan_country:438")
	_set_signs(lv, w, region, bare)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _plan_country:439")
	country_ms = float(wc.stats.get("ms", 0.0)) + float(wcn.stats.get("ms", 0.0))


## Cloud U: the places war makes in the open country today (WarPlaces): camps, lines, border posts, fresh battlefields. They come and
## go with the day's plan and never stand where one of the country's own places does.
func _war_places(lv: Node, w: ValleyWorld) -> Array:
	var zzt := Time.get_ticks_usec()
	var region: Object = w.get(&"region")
	zzt = LoadTrace.zz(zzt, "valley_places.gd _war_places:446")
	if region == null or region.get(&"design") == null:
		return []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _war_places:448")
	return WarPlaces.of_world(lv, WildCountry.RegionTerrain.new(region.get(&"design"), w.get(&"hamlet_places") if w.get(&"hamlet_places") is Array else []), BASIN, country_list)


var _country_base: Array = []        # the country's rows as planned; country_list is how they lie this season (CampRounds)
var _round_season := ""


## The camps that move stand where the season has them. Whoever slept beside one when it went is told.
func _go_the_rounds(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var se := season_now(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _go_the_rounds:458")
	var was := country_list
	zzt = LoadTrace.zz(zzt, "valley_places.gd _go_the_rounds:459")
	country_list = CampRounds.as_of(_country_base, se)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _go_the_rounds:460")
	var a := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_places.gd _go_the_rounds:461")
	if _round_season != "" and _round_season != se and a != null and is_instance_valid(a):
		for r: Dictionary in was:
			if String(r["poi"]) == CampRounds.KIND and Vector2((r["pos"] as Vector3).x - a.global_position.x, (r["pos"] as Vector3).z - a.global_position.z).length() < 80.0 \
					and country_list.any(func(q: Dictionary) -> bool: return String(q["id"]) == String(r["id"]) and (q["pos"] as Vector3).distance_to(r["pos"]) > 1.0):
				_toast(lv, String(CampRounds.words()["moved"]))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _go_the_rounds:466")
	_round_season = se


## The season of the journey's own calendar today, in lower case.
func season_now(lv: Node, day := -1) -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd season_now:472")
	if s == null or s.weather_sim == null:
		return "summer"
	zzt = LoadTrace.zz(zzt, "valley_places.gd season_now:474")
	return s.weather_sim.season_on_day(today(lv) if day < 0 else day).to_lower()


## What an act says of a camp that moves: the tracks at a ground it has left, its people's own answer. Marks it on his map.
func _camp_words(lv: Node, p: Dictionary, choice_id: String, r: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var dirs: Array = (wp.data.get("words", {}) as Dictionary).get("dirs", [])
	zzt = LoadTrace.zz(zzt, "valley_places.gd _camp_words:480")
	if String(p["poi"]) == CampRounds.OLD and choice_id == "track":
		var camp := plan_row(String(p["camp"]))
		if not camp.is_empty():
			r["text"] = CampRounds.tracks(p, camp, dirs)
			know_camp(lv, camp)
	elif String(p["poi"]) == CampRounds.KIND and choice_id == "news":
		var more := CampRounds.next(p, season_now(lv), dirs)
		if more != "":
			r["text"] = (String(r["text"]) + " " + more).strip_edges()


const TOLD := "|camp"                # in a slot's `used`: the day he last knew where that camp stands


func know_camp(lv: Node, camp: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	(store(lv).slot(_slot(lv))["used"] as Dictionary)[String(camp["id"]) + TOLD] = today(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd know_camp:496")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd know_camp:497")
	if s != null and s.surfaces != null:
		var at: Vector3 = camp["pos"]
		s.surfaces.submit(_slot(lv), &"add_map_pin", {"pos": Vector2i(roundi(at.x), roundi(at.z)), "label": WildPlaces.cap(String((wp.places[CampRounds.KIND] as Dictionary)["title"]))})
		s.surfaces.flush()


## A camp he has seen, that has moved since he last knew where it stood, told of by somebody on the road ("" none). Marks it.
func camp_heard(lv: Node, from: Vector3) -> String:
	var zzt := Time.get_ticks_usec()
	ensure_plan(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd camp_heard:506")
	var sl := store(lv).slot(_slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_places.gd camp_heard:507")
	for r: Dictionary in country_list:
		var id := String(r["id"])
		if String(r["poi"]) != CampRounds.KIND or not r.has("rounds") or not (sl["discovered"] as Dictionary).has(id):
			continue
		var knew := maxi(int((sl["discovered"] as Dictionary)[id]), int((sl["used"] as Dictionary).get(id + TOLD, -1)))
		if CampRounds.at_in(r, season_now(lv, knew)) == int(r.get("round", 0)):
			continue
		know_camp(lv, r)
		return CampRounds.heard(from, r, (wp.data.get("words", {}) as Dictionary).get("dirs", []))
	zzt = LoadTrace.zz(zzt, "valley_places.gd camp_heard:516")
	return ""


var signs: PlaceSigns = null         # what leads a rider to a place of the open country: a trodden way, birds, a smoke


func _set_signs(lv: Node, w: Object, region: Object, t: WildCountry.CountryTerrain) -> void:
	var zzt := Time.get_ticks_usec()
	if is_instance_valid(signs):
		signs.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_places.gd _set_signs:525")
	signs = PlaceSigns.new()
	zzt = LoadTrace.zz(zzt, "valley_places.gd _set_signs:526")
	signs.name = "PlaceSigns"
	zzt = LoadTrace.zz(zzt, "valley_places.gd _set_signs:527")
	lv.add_child(signs)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _set_signs:528")
	signs.state_of = body_state.bind(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _set_signs:529")
	signs.setup(w, t, country_list, (region.get(&"design") as Object).get(&"sites"), bool(w.get(&"build_visuals_enabled")) and StandIns.shown())


## The scenic places' own forms (scenic_stand.gd), and the woods told to keep off their ground.
func _stand_scenic(lv: Node, w: Object, region: Object) -> void:
	var zzt := Time.get_ticks_usec()
	if is_instance_valid(scenic):
		scenic.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stand_scenic:536")
	scenic = ScenicStand.new()
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stand_scenic:537")
	scenic.name = "ScenicPlaces"
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stand_scenic:538")
	lv.add_child(scenic)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stand_scenic:539")
	scenic.setup(w, country_list, _seed(lv), bool(w.get(&"build_visuals_enabled")) and StandIns.shown())


## The bodies of the kinds that have one, the valley's and the country's (PoiBodyStand grows them as he comes near).
func _stand_bodies(lv: Node, w: ValleyWorld) -> void:
	var zzt := Time.get_ticks_usec()
	var region: Object = w.get(&"region")
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stand_bodies:545")
	var d: Object = region.get(&"design") if region != null else null
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stand_bodies:546")
	if not is_instance_valid(bodies) or bodies.world != w:
		if is_instance_valid(bodies):
			bodies.queue_free()
		bodies = PoiBodyStand.new()
		bodies.name = "PlaceBodies"
		lv.add_child(bodies)
		bodies.setup(w, _body_ground(w, d), _seed(lv), bool(w.get(&"build_visuals_enabled")) and StandIns.shown())
		bodies.state_of = body_state.bind(lv)
		bodies.sky_of = func(id: String) -> Dictionary: return sky_of_place(lv, plan_row(id))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stand_bodies:555")
	var ses := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stand_bodies:556")
	var home := ses.settlement_culture(ses.active_settlement_id) if ses != null else ""
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stand_bodies:557")
	var home_land := LandOf.home(ses) if ses != null else LandOf.MEADOW
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stand_bodies:558")
	var vt := WildPlaces.ValleyTerrain.new(w.landscape)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stand_bodies:559")
	bodies.set_rows((plan_list + nest_bodies(wn, nest_list)).filter(func(p: Dictionary) -> bool: return not bool(p.get("anchor", false)) and not _at_mouth(d, p["pos"])),
		func(x: float, z: float) -> String: return PoiSetpiecePlan._culture(d as RegionDesign, Vector2(x, z), String(d.call(&"biome_at", x, z)), _seed(lv), hash(Vector2i(int(x), int(z)))) if d != null and not BASIN.has_point(Vector2(x, z)) else (home if home != "" else "hearthfolk"),
		func(x: float, z: float) -> String: return String(d.call(&"biome_at", x, z)) if d != null and not BASIN.has_point(Vector2(x, z)) else _valley_biome(vt.district(x, z), home_land))


## The dens and nests whose record names a kind of place (`poi`) that has a body, as rows of the plan.
static func nest_bodies(p_wn: WildNests, list: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd nest_bodies:567")
	for n: Dictionary in list:
		var poi := String((n["rec"] as Dictionary if n.has("rec") else p_wn.rec(String(n["id"]))).get("poi", ""))
		if poi != "" and PoiBody.has_body(poi) and not bool(n.get("bare", false)):
			out.append({"id": String(n["id"]), "poi": poi, "pos": n["pos"], "nest": true, "lay": n.get("lay")})
	zzt = LoadTrace.zz(zzt, "valley_places.gd nest_bodies:571")
	return out


const BASIN := Rect2(-256, -256, 512, 512)
const MOUTH_M := 20.0               # a dungeon's mouth has its own body (DB, SiteMouths): no second one there


static func _at_mouth(d: Object, at: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	for e: Dictionary in (d.get(&"entrances") if d != null and d.get(&"entrances") is Array else []):
		if (e["pos"] as Vector2).distance_to(Vector2(at.x, at.z)) < MOUTH_M:
			return true
	zzt = LoadTrace.zz(zzt, "valley_places.gd _at_mouth:582")
	return false


## The land a place of the home basin is dressed for: its district's own where home is the meadow the districts are written for, else
## home's (a journey that begins in the desert has no meadow shrine).
func _valley_biome(district: String, home: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((wp.valley.get("districts", {}) as Dictionary).get(district, home)) if home == LandOf.MEADOW else home


## The ground bodies are laid on: the valley's own inside Belorgard's page, the country's design beyond it.
static func _body_ground(w: ValleyWorld, d: Object) -> WildPlaces.Terrain:
	var zzt := Time.get_ticks_usec()
	var v := WildPlaces.ValleyTerrain.new(w.landscape)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _body_ground:594")
	return v if d == null else BodyGround.new(v, WildCountry.RegionTerrain.new(d, w.get(&"hamlet_places") if w.get(&"hamlet_places") is Array else []))


class BodyGround extends WildPlaces.Terrain:
	var v: WildPlaces.Terrain
	var c: WildPlaces.Terrain
	func _init(p_valley: WildPlaces.Terrain, p_country: WildPlaces.Terrain) -> void:
		v = p_valley
		c = p_country
	func _at(x: float, z: float) -> WildPlaces.Terrain:
		return v if BASIN.has_point(Vector2(x, z)) else c
	func height(x: float, z: float) -> float:
		return _at(x, z).height(x, z)
	func taken(mid: Vector2, half: Vector2, yaw: float) -> bool:
		return _at(mid.x, mid.y).taken(mid, half, yaw)
	func road_edge(x: float, z: float) -> float:
		return _at(x, z).road_edge(x, z)
	func river_edge(x: float, z: float) -> float:
		return _at(x, z).river_edge(x, z)
	func building_clear(x: float, z: float) -> bool:
		return _at(x, z).building_clear(x, z)


## What a place's body is to show (PoiBody.spec_of): what was done to it, what the world does to it. The Chronicle and the store say it.
func body_state(id: String, lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p := plan_row(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:620")
	var day := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:621")
	if p.is_empty():
		if wn.rec(id).is_empty():
			return {}
		var kept := dens.held(id)
		var ns := nest_state(lv, id)                      # a den: how many are left, and whether anyone is (they lie low while driven off)
		var empty := wn.is_cleared(ns) or int(ns.get("paused_until", -1)) > day
		return {"state": "intact", "marks": kept if not kept.is_empty() else {"did": {}, "cleared": empty, "n": 0 if empty else int(ceilf(float(ns.get("n", 0.0))))},
			"facts": {"war": false, "famine": false, "prosperity": 1.0, "years": -1, "season": season_now(lv)}}
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:629")
	var pst: Dictionary = store(lv).place(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:630")
	var marks := {"did": {}}
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:631")
	for m: String in ["tended", "laid", "looted", "cleared"]:
		marks[m] = int(pst.get(m + "_until", -1)) > day
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:633")
	for m: String in PlaceMagic.LASTS:                   # done once and for good: the body may show it (PoiBody.marked)
		if int(pst.get(m, -1)) >= 0:
			marks[m] = true
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:636")
	var keys: Array = pst.keys()
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:637")
	keys.sort()                                          # a load brings them in another order
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:638")
	for k: String in keys:
		if k.begins_with(DID) and day - int(pst[k]) < PoiBody.DID_DAYS and day >= int(pst[k]):
			marks["did"][k.trim_prefix(DID)] = day - int(pst[k])
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:641")
	var rites := OldRites.done(String(p["poi"]), pst)     # cloud SK magic: once done, seen for good
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:642")
	if not rites.is_empty():
		marks["rites"] = rites
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:644")
	if _facts_day != day:
		_facts_day = day
		_facts = world_facts(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:647")
	var poi := String(p["poi"])
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:648")
	var tpl := String((wp.places.get(poi, {}) as Dictionary).get("template", ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:649")
	var state := "intact"
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:650")
	match tpl:
		"ruin", "battle", "grave", "haunt":
			state = "ruined" if tpl == "ruin" else "abandoned"
		"camp":
			state = "occupied" if not marks["cleared"] and (poi != "bandit_camp" or _camp_occupied(lv)) else "abandoned"
		"dweller", "work", "war_camp", "siege_lines", "border_post":
			state = "occupied"
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:657")
	var war: bool = bool((p.get("site", {}) as Dictionary).get("war", _facts["war"]))      # a border post: whether its own two realms are
	zzt = LoadTrace.zz(zzt, "valley_places.gd body_state:658")
	return {"state": state, "marks": marks, "facts": {"war": war, "famine": _facts["famine"], "prosperity": snappedf(float(_facts["prosperity"]), 0.25), "years": _years_ago(lv, p, day) if tpl == "battle" else -1, "season": season_now(lv)}}


var _years := {}                    # place id -> [day, how many years since what happened there]

func _years_ago(lv: Node, p: Dictionary, day: int) -> int:
	var zzt := Time.get_ticks_usec()
	var id := String(p["id"])
	zzt = LoadTrace.zz(zzt, "valley_places.gd _years_ago:665")
	if not _years.has(id) or int(_years[id][0]) != day:
		_years[id] = [day, int(lore_facts(lv, p).get("battle_years_ago", -1))]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _years_ago:667")
	return int(_years[id][1])


const DID := "did_"                 # in a place's shared state: the day a choice of its card was last taken there

var _facts: Dictionary = {}
var _facts_day := -1


func _tend_bodies(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if not is_instance_valid(bodies):
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _tend_bodies:679")
	var a := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_places.gd _tend_bodies:680")
	var eyes: Array[Vector3] = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _tend_bodies:681")
	if a != null and is_instance_valid(a):
		eyes.append(a.global_position)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _tend_bodies:683")
	bodies.tend(eyes, hour(lv), darkness(hour(lv)))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _tend_bodies:684")
	if is_instance_valid(signs):
		signs.tend(eyes, hour(lv))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _tend_bodies:686")
	if not eyes.is_empty():
		dens.tick(lv, self, eyes[0], hour(lv), season_now(lv))


## One of a den's live beasts fell (BeastLairs): one fewer lives there; the last one leaves it empty.
func beast_fell(lv: Node, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var ns := nest_state(lv, id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd beast_fell:693")
	if wn.take(id, ns, 1) == 0 or float(ns.get("n", 0.0)) < 1.0:
		ns["n"] = 0.0
		clear_nest(lv, id)
		_toast(lv, String((_nwords(id)["w"] as Dictionary).get("fight_clear", "")))


func _tend_scenic(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if not is_instance_valid(scenic):
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _tend_scenic:702")
	var a := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_places.gd _tend_scenic:703")
	var eyes: Array[Vector3] = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _tend_scenic:704")
	if a != null and is_instance_valid(a):
		eyes.append(a.global_position)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _tend_scenic:706")
	scenic.tend(eyes, darkness(hour(lv)))


## How dark it is out of doors, 0 to 1, for the lamps.
static func darkness(h: float) -> float:
	var zzt := Time.get_ticks_usec()
	return clampf(maxf((h - 18.5) / 1.5, (6.5 - h) / 1.5), 0.0, 1.0)


func place_by_id(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p := plan_row(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd place_by_id:716")
	return p if not p.is_empty() else (_nature_rows.get(id, {}) as Dictionary)


## A planned place (the valley's or the country's), never a set piece.
func plan_row(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for p: Dictionary in plan_list:
		if String(p["id"]) == id:
			return p
	zzt = LoadTrace.zz(zzt, "valley_places.gd plan_row:724")
	return {}


func nest_by_id(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for n: Dictionary in nest_list:
		if String(n["id"]) == id:
			return n
	zzt = LoadTrace.zz(zzt, "valley_places.gd nest_by_id:731")
	return {}


## Where a place stands (tests walk there): a place id, a nest id or a POI id (its first place).
func pos_of(lv: Node, id: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	ensure_plan(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd pos_of:737")
	for p: Dictionary in plan_list:
		if String(p["id"]) == id or String(p["poi"]) == id:
			return p["pos"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd pos_of:740")
	var n := nest_by_id(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd pos_of:741")
	return n["pos"] if not n.is_empty() else Vector3.INF


# ------------------------------------------------------------------ the nests' days

func nest_state(lv: Node, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := store(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd nest_state:748")
	if st == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_places.gd nest_state:750")
	wn.rules = JourneyWilds.den_scales(JourneyWilds.rules_of(_session(lv)))
	zzt = LoadTrace.zz(zzt, "valley_places.gd nest_state:751")
	if not st.nests.has(id):
		var f := wn.fresh_state(id)
		f["day"] = today(lv)
		st.nests[id] = f
	zzt = LoadTrace.zz(zzt, "valley_places.gd nest_state:755")
	return st.nests[id]


## Lives every nest and ground to today (once a day). The world's facts are read at the day's turn.
func live_to_today(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var st := store(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd live_to_today:761")
	if st == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd live_to_today:763")
	var d := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd live_to_today:764")
	var ses := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd live_to_today:765")
	wn.season_fixed = ses.weather_sim.season_fixed() if ses != null and ses.weather_sim != null else ""
	zzt = LoadTrace.zz(zzt, "valley_places.gd live_to_today:766")
	wn.season_shift = ses.weather_sim.season_shift_days() if ses != null and ses.weather_sim != null else 0
	zzt = LoadTrace.zz(zzt, "valley_places.gd live_to_today:767")
	wn.season_len = ses.weather_sim.season_days if ses != null and ses.weather_sim != null else WeatherClimateSim.DAYS_PER_SEASON
	zzt = LoadTrace.zz(zzt, "valley_places.gd live_to_today:768")
	if st.last_day == d and st.nests.has_all(wn.ids):       # an old save has none of the country's: they begin today
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd live_to_today:770")
	var facts := world_facts(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd live_to_today:771")
	for id: String in wn.ids:
		var ns := nest_state(lv, id)
		if bool(wn.rec(id).get("history", false)):
			_live_with_history(lv, id, ns, facts)
		for ev: Dictionary in wn.advance(id, ns, d, facts):
			if String(ev.get("kind", "")) == "resettled":
				var line := WildPlaces.fill(String(wn.words().get("resettled", "")), {"name": String((wn.rec(id).get("words", {}) as Dictionary).get("name", id))})
				st.add_log(d, "resettled", id, line)
				_rumour(lv, "wild_nest:%s:%d" % [id, d], line)
		_mirror_lair(lv, id, ns)
	# looters come back: a battlefield cleared long enough ago is fresh again (WildPlaces.states_of reads it)
	zzt = LoadTrace.zz(zzt, "valley_places.gd live_to_today:782")
	st.last_day = d


## The living den nearest to this town in the Chronicle, {} when there is none (or the world has no dens: an older save).
func history_den(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd history_den:788")
	if s == null or s.chronicle == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_places.gd history_den:790")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_places.gd history_den:791")
	for r_v: Variant in s.chronicle.call(&"get_sites", "lair"):
		var r: Dictionary = r_v
		if r.has("beasts") and int(r.get("near", 0)) == int(s.active_settlement_id) and int(r["beasts"]) > int(best.get("beasts", 0)):
			best = r
	zzt = LoadTrace.zz(zzt, "valley_places.gd history_den:795")
	return best


## The nest that is the town's den in the history lives by it: a strong den there is a fuller nest here, and when the
## town's men have emptied it, it is empty here, until beasts come back to it there (cloud PR).
func _live_with_history(lv: Node, id: String, ns: Dictionary, facts: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var den := history_den(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _live_with_history:802")
	facts.erase("den")
	zzt = LoadTrace.zz(zzt, "valley_places.gd _live_with_history:803")
	if not den.is_empty():
		ns["history_den"] = str(den["id"])
		facts["den"] = int(den["beasts"])
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _live_with_history:807")
	if not ns.has("history_den"):
		return                                              # no den was ever known here: the nest lives by itself
	zzt = LoadTrace.zz(zzt, "valley_places.gd _live_with_history:809")
	facts["den"] = 0
	zzt = LoadTrace.zz(zzt, "valley_places.gd _live_with_history:810")
	if String(ns["history_den"]) == "" or wn.is_cleared(ns):
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _live_with_history:812")
	ns["history_den"] = ""
	zzt = LoadTrace.zz(zzt, "valley_places.gd _live_with_history:813")
	clear_nest(lv, id, false)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _live_with_history:814")
	var line := WildPlaces.fill(String(wn.words().get("cleared_by_town", "")), {"name": String((wn.rec(id).get("words", {}) as Dictionary).get("name", id))})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _live_with_history:815")
	_rumour(lv, "wild_nest:%s:town:%d" % [id, today(lv)], line)


func _mirror_lair(lv: Node, id: String, ns: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _mirror_lair:820")
	var ref := int(wn.rec(id).get("lair_ref", 0))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _mirror_lair:821")
	if s == null or ref == 0 or s.lair_sim == null or not s.lair_sim.lairs_by_id.has(ref):
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _mirror_lair:823")
	var lair: Dictionary = s.lair_sim.lairs_by_id[ref]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _mirror_lair:824")
	if not bool(lair.get("cleared", false)):
		lair["population"] = clampi(int(round(float(ns.get("n", 0.0)))), 0, int(lair.get("capacity", 99)))


# ------------------------------------------------------------------ ValleyLife provider

## How near a place's prompt is offered: a place is an area (a ring of stones, a camp, a battlefield), not a post
## (QA audit 1 #10: the explorer stood 6-12 m from the stones, the den, the hollow and the camp and had nothing to press).
func reach_of(id: String) -> float:
	var zzt := Time.get_ticks_usec()
	var rm: Dictionary = wp.valley.get("reach_m", {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd reach_of:834")
	var p := place_by_id(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd reach_of:835")
	if not p.is_empty() and (String(p["poi"]).begins_with(NAT_POI) or String(p["poi"]).begins_with("site:")):
		var ar: Dictionary = acts.get("reach_m", {})
		var poi_a := String(p["poi"])
		return maxf(float(ar.get(poi_a.trim_prefix(NAT_POI), ar.get(poi_a, ar.get("default", REACH_DEFAULT_M)))), float(p.get("radius", 0.0)) + 1.5)
	zzt = LoadTrace.zz(zzt, "valley_places.gd reach_of:839")
	if not p.is_empty():
		var poi := String(p["poi"])
		var tpl := String((wp.places.get(poi, {}) as Dictionary).get("template", ""))
		var bonus := float((wp.data.get("country", {}) as Dictionary).get("reach_bonus_m", 0.0)) if String(p.get("source", "")) in [WildCountry.SOURCE, WarPlaces.SOURCE] else 0.0
		return bonus + float((rm.get("places", {}) as Dictionary).get(poi, (rm.get("templates", {}) as Dictionary).get(tpl, rm.get("default", REACH_DEFAULT_M))))
	zzt = LoadTrace.zz(zzt, "valley_places.gd reach_of:844")
	var r := wn.rec(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd reach_of:845")
	if not r.is_empty():
		return float(r.get("reach_m", rm.get("default", REACH_DEFAULT_M)))
	zzt = LoadTrace.zz(zzt, "valley_places.gd reach_of:847")
	var v := vantage_by_id(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd reach_of:848")
	return float(v.get("reach_m", REACH_DEFAULT_M)) if not v.is_empty() else 0.0


func vantage_by_id(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for v_v: Variant in wp.valley.get("vantages", []):
		if VANTAGE_PREFIX + String((v_v as Dictionary).get("id", "")) == id:
			return v_v
	zzt = LoadTrace.zz(zzt, "valley_places.gd vantage_by_id:855")
	return {}


func vantage_pos(lv: Node, id: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var v := vantage_by_id(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd vantage_pos:860")
	var w := _world(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd vantage_pos:861")
	if v.is_empty() or w == null:
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_places.gd vantage_pos:863")
	var x := float(v["xz"][0])
	zzt = LoadTrace.zz(zzt, "valley_places.gd vantage_pos:864")
	var z := float(v["xz"][1])
	zzt = LoadTrace.zz(zzt, "valley_places.gd vantage_pos:865")
	return Vector3(x, float(w.call(&"ground_y_at", x, z)) if w.has_method(&"ground_y_at") else 0.0, z)


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	ensure_plan(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd interact_candidates:870")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd interact_candidates:871")
	var run_m := float((wp.valley.get("reach_m", {}) as Dictionary).get("running", 0.0)) if _speed > RUN_MPS else 0.0
	zzt = LoadTrace.zz(zzt, "valley_places.gd interact_candidates:872")
	var at_thing := {}                                  # places at one of whose things he stands: there the key is the thing's, the place's own a step aside
	zzt = LoadTrace.zz(zzt, "valley_places.gd interact_candidates:873")
	if is_instance_valid(bodies):                       # an act of its card, at the thing itself
		for h: Dictionary in bodies.acts_near(pos):
			if _choice_open(lv, String(h["id"]), String(h["choice"])):
				var hp: Vector3 = h["pos"]
				out.append({"id": CAND + String(h["id"]) + ACT + String(h["choice"]), "pos": hp, "reach": PoiBodyStand.ACT_M, "fixed": true, "bias_deg": -20.0})
				if Vector2(hp.x - pos.x, hp.z - pos.z).length() <= AT_THING_M:
					at_thing[String(h["id"])] = true
	zzt = LoadTrace.zz(zzt, "valley_places.gd interact_candidates:880")
	for p: Dictionary in plan_list:
		if at_thing.has(String(p["id"])):
			continue
		var at: Vector3 = p["pos"]
		var reach := reach_of(String(p["id"]))
		if run_m > 0.0:                             # running past is not asking: the words come when he slows or stops
			reach = minf(reach, run_m)
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= reach:
			out.append({"id": CAND + String(p["id"]), "pos": Vector3(at.x, pos.y, at.z), "reach": reach, "fixed": true,
				"everyday": String(p["poi"]) == "site:farmstead"})
	zzt = LoadTrace.zz(zzt, "valley_places.gd interact_candidates:890")
	for n: Dictionary in nest_list:
		var at: Vector3 = n["pos"]
		var reach := reach_of(String(n["id"]))
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= reach:
			out.append({"id": CAND + String(n["id"]), "pos": Vector3(at.x, pos.y, at.z), "reach": reach, "fixed": true})
	zzt = LoadTrace.zz(zzt, "valley_places.gd interact_candidates:895")
	for r: Dictionary in nature_near(lv, pos):
		var at: Vector3 = r["pos"]
		var reach := reach_of(String(r["id"]))
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= reach:
			out.append({"id": CAND + String(r["id"]), "pos": Vector3(at.x, pos.y, at.z), "reach": reach, "fixed": true, "everyday": true})
	zzt = LoadTrace.zz(zzt, "valley_places.gd interact_candidates:900")
	for v_v: Variant in wp.valley.get("vantages", []):
		var v: Dictionary = v_v
		var at := Vector3(float(v["xz"][0]), pos.y, float(v["xz"][1]))
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= float(v.get("reach_m", REACH_DEFAULT_M)):
			out.append({"id": CAND + VANTAGE_PREFIX + String(v["id"]), "pos": at, "reach": float(v.get("reach_m", REACH_DEFAULT_M)),
				"fixed": true, "bias_deg": float(v.get("bias_deg", 0.0))})
	zzt = LoadTrace.zz(zzt, "valley_places.gd interact_candidates:906")
	return out


## What a rider passes: the title of the nearest place he could call at from here, on foot a few steps on ("" none).
const RIDER_M := 9.0

func place_beside(lv: Node, pos: Vector3) -> String:
	var zzt := Time.get_ticks_usec()
	ensure_plan(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd place_beside:914")
	var best := INF
	zzt = LoadTrace.zz(zzt, "valley_places.gd place_beside:915")
	var out := ""
	zzt = LoadTrace.zz(zzt, "valley_places.gd place_beside:916")
	for p: Dictionary in plan_list:
		var at: Vector3 = p["pos"]
		var d := Vector2(at.x - pos.x, at.z - pos.z).length()
		if d < best and d <= reach_of(String(p["id"])) + RIDER_M:
			best = d
			out = String((wp.places.get(String(p["poi"]), {}) as Dictionary).get("title", ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd place_beside:922")
	return out


const ACT := "#act:"
const AT_THING_M := 1.0
const NEST_CLEAR_M := 6.5
const OWN_WALLS_M := 30.0          # the far wall of the largest body lies this far from its spot
const JourneyKnobsT := preload("res://core/journey_knobs.gd")
const LandOf := preload("res://world/region/land_of.gd")


## Is `choice` on the card of place `id` as things stand?
func _choice_open(lv: Node, id: String, choice: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var row := _choice_row(lv, id, choice)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _choice_open:936")
	if OldRites.is_shut(String(plan_row(id).get("poi", "")), store(lv).place(id), choice):
		return false
	zzt = LoadTrace.zz(zzt, "valley_places.gd _choice_open:938")
	var need := String((row.get("effect", {}) as Dictionary).get("needs_state", ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _choice_open:939")
	if row.is_empty() or need == "":
		return not row.is_empty()
	zzt = LoadTrace.zz(zzt, "valley_places.gd _choice_open:941")
	var p := plan_row(id)                                # no key at the thing for what can only be refused (looters who are not there)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _choice_open:942")
	var ctx := _ctx(lv, p)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _choice_open:943")
	return need in wp.states_of(String(p["poi"]), ctx["st"], int(ctx["day"]), float(ctx["hour"]), ctx["facts"])


func _choice_row(lv: Node, id: String, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p := plan_row(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _choice_row:948")
	if p.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_places.gd _choice_row:950")
	var poi := String(p["poi"])
	zzt = LoadTrace.zz(zzt, "valley_places.gd _choice_row:951")
	var ctx := _ctx(lv, p)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _choice_row:952")
	for c: Dictionary in wp.choices_of(poi, wp.states_of(poi, ctx["st"], int(ctx["day"]), float(ctx["hour"]), ctx["facts"])):
		if String(c["id"]) == choice:
			return c
	zzt = LoadTrace.zz(zzt, "valley_places.gd _choice_row:955")
	return {}


## What the thing at `key` (a place's id, ACT, a choice) does by magic just now (PlaceMagic.at_thing), or {}.
func _magic_at(lv: Node, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var id := key.get_slice(ACT, 0)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _magic_at:961")
	return PlaceMagic.at_thing(lv, id, String(plan_row(id).get("poi", "")), key.get_slice(ACT, 1))


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var id := String(t.get("id", "")).trim_prefix(CAND)
	zzt = LoadTrace.zz(zzt, "valley_places.gd interact_prompt:966")
	if id.contains(ACT):
		var own := _magic_at(lv, id)
		if not own.is_empty():
			return "[@interact] " + String(own["text"])
		return "[@interact] " + String(_choice_row(lv, id.get_slice(ACT, 0), id.get_slice(ACT, 1)).get("text", ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd interact_prompt:971")
	var vt := vantage_by_id(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd interact_prompt:972")
	if not vt.is_empty():
		return "[@interact] " + String(vt.get("prompt", ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd interact_prompt:974")
	var p := place_by_id(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd interact_prompt:975")
	if not p.is_empty():
		return "[@interact] " + String((wp.places.get(String(p["poi"]), {}) as Dictionary).get("prompt", ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd interact_prompt:977")
	var r := wn.rec(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd interact_prompt:978")
	if not r.is_empty():
		var hl := ValleyHuntingLaw.of(lv)          # cloud WE: whose game it is, before he shoots
		return "[@interact] " + String((r.get("words", {}) as Dictionary).get("prompt", "")) + (hl.prompt_tail(lv, id) if hl != null else "")
	zzt = LoadTrace.zz(zzt, "valley_places.gd interact_prompt:981")
	return ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var id := String(t.get("id", "")).trim_prefix(CAND)
	zzt = LoadTrace.zz(zzt, "valley_places.gd use_interact_target:986")
	if id.contains(ACT):                                 # done here and now; the card says how it went
		var own := _magic_at(lv, id)
		open_card(lv, "place", id.get_slice(ACT, 0), {})
		choose(lv, String(own["id"]) if not own.is_empty() else id.get_slice(ACT, 1))
		return true
	zzt = LoadTrace.zz(zzt, "valley_places.gd use_interact_target:991")
	if not vantage_by_id(id).is_empty():
		look_out(lv, id)
		return true
	zzt = LoadTrace.zz(zzt, "valley_places.gd use_interact_target:994")
	if not place_by_id(id).is_empty():
		open_card(lv, "place", id, {})
		return true
	zzt = LoadTrace.zz(zzt, "valley_places.gd use_interact_target:997")
	var r := wn.rec(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd use_interact_target:998")
	if not r.is_empty():
		if hunt.body_of(id) != "" and not bool(r.get("snares", false)):       # no card: the prints are read, and he goes
			live_to_today(lv)
			discover(lv, id)
			last_outcome = hunt.read_sign(lv, id)
			return true
		open_card(lv, String(r["kind"]), id, {})
		return true
	zzt = LoadTrace.zz(zzt, "valley_places.gd use_interact_target:1006")
	return false


const SPEED_CAP_MPS := 6.0       # no more is needed to know that he runs or rides
const RUN_MPS := 3.6            # faster than a walk: he is passing, not looking

var _speed := 0.0               # the player's flat speed, eased over about a tenth of a second
var _speed_at := Vector3.INF


## The next eased speed after `moved_m` in `dt`. Bounded: a hitch crams several physics steps into one short frame, and a trip
## moves the body a long way in one; either would keep a place's words away after he has long stood still.
static func eased_speed(was: float, moved_m: float, dt: float) -> float:
	var zzt := Time.get_ticks_usec()
	return lerpf(was, minf(moved_m / maxf(dt, 0.0001), SPEED_CAP_MPS), clampf(dt * 10.0, 0.0, 1.0))


func _track_speed(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var a := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_places.gd _track_speed:1024")
	if a == null or not is_instance_valid(a) or dt <= 0.0:
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _track_speed:1026")
	var at := a.global_position
	zzt = LoadTrace.zz(zzt, "valley_places.gd _track_speed:1027")
	if _speed_at.is_finite():
		_speed = eased_speed(_speed, Vector2(at.x - _speed_at.x, at.z - _speed_at.z).length(), dt)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _track_speed:1029")
	_speed_at = at


var _day_people: Array[String] = []     # StandIns ids of those who work or live at a place, there by day


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_lv = lv
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_valley_tick:1037")
	_track_speed(lv, dt)
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_valley_tick:1038")
	hunt.tick(lv, dt)
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_valley_tick:1039")
	_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_valley_tick:1040")
	if _acc < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_valley_tick:1042")
	_acc = 0.0
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_valley_tick:1043")
	ensure_plan(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_valley_tick:1044")
	live_to_today(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_valley_tick:1045")
	_discover(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_valley_tick:1046")
	_watch_wolves(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_valley_tick:1047")
	_calm_pack(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_valley_tick:1048")
	_send_pack(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_valley_tick:1049")
	_tend_scenic(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_valley_tick:1050")
	_tend_bodies(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_valley_tick:1051")
	memory.tick(lv, self, darkness(hour(lv)))
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_valley_tick:1052")
	var rig: Variant = lv.get(&"atmosphere_rig")
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_valley_tick:1053")
	if _markers is StandIns and is_instance_valid(_markers) and rig is AtmosphereRig and is_instance_valid(rig):
		var h := (rig as AtmosphereRig).get_hour()
		for id: String in _day_people:
			(_markers as StandIns).set_person_shown(id, h >= 6.0 and h < 19.5)


# ------------------------------------------------------------------ found

func _stands_at(me: Vector3, p: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var at: Vector3 = p["pos"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stands_at:1063")
	return absf(at.y - me.y) < 5.0 and Vector2(at.x - me.x, at.z - me.z).length() <= minf(reach_of(String(p["id"])), 10.0)


func _discover(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var actor := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_places.gd _discover:1068")
	var st := store(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _discover:1069")
	if actor == null or not is_instance_valid(actor) or st == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _discover:1071")
	var found: Dictionary = st.slot(_slot(lv))["discovered"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _discover:1072")
	var keen := discover_m(lv) - DISCOVER_M      # cloud SK: the scout's eye sees a place from farther off
	zzt = LoadTrace.zz(zzt, "valley_places.gd _discover:1073")
	var we := WeWeatherLife.on(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _discover:1074")
	var air := we.eyes() if we != null else 1.0          # cloud WE: fog, rain and the dark shorten the player's sight too
	# Out of a town's streets nothing is found by looking: a mill over the roofs told him "Found" before his first step (Z, 25 December).
	zzt = LoadTrace.zz(zzt, "valley_places.gd _discover:1076")
	var streets := bool(WildEncounters.town_at(lv, actor.global_position)["in_town"])
	zzt = LoadTrace.zz(zzt, "valley_places.gd _discover:1077")
	for p: Dictionary in plan_list:
		if not found.has(String(p["id"])) and _stands_at(actor.global_position, p):      # where the key already offers it, it is found, whichever way he came
			discover(lv, String(p["id"]))
		elif streets:
			continue
		elif not found.has(String(p["id"])) and bool(sees(lv, p["pos"], (sight_m_of(String(p["id"])) + keen) * air, maxf(maxf(ScenicStand.tall_m(String(p["poi"])), PoiBody.tall_m(String(p["poi"])) * 0.8 if PoiBody.stands(p) else 0.0), ValleyMemory.tall_m(p)))["seen"]):
			discover(lv, String(p["id"]))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _discover:1084")
	for n: Dictionary in nest_list:                     # a nest or a ground is found the same way (QA: the den's wolves
		if not found.has(String(n["id"])) and bool(sees(lv, n["pos"], maxf(sight_m_of(String(n["id"])) * air * felt(lv, _slot(lv), "nose"), reach_of(String(n["id"])) + 2.0))["seen"]):   # bit first)
			discover(lv, String(n["id"]))


## How far off a place may be seen and found: a valley place within valley.sight.sight_m, a country place within
## country.sight_m, a nest or ground within its reach plus 6 m (never under the valley's).
func sight_m_of(id: String) -> float:
	var zzt := Time.get_ticks_usec()
	var base := float((wp.valley.get("sight", {}) as Dictionary).get("sight_m", DISCOVER_M))
	zzt = LoadTrace.zz(zzt, "valley_places.gd sight_m_of:1093")
	var p := plan_row(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd sight_m_of:1094")
	if not p.is_empty():
		if ValleyMemory.seen_m(p) > 0.0:
			return ValleyMemory.seen_m(p)
		if PoiBody.stands(p):                                  # a body is made out as far as it is tall
			return PoiBody.found_m(String(p["poi"]))
		if ScenicStand.seen_m(String(p["poi"])) > 0.0:         # a form is made out as far as it is tall and strange
			return ScenicStand.seen_m(String(p["poi"]))
		return float((wp.data.get("country", {}) as Dictionary).get("sight_m", base)) if String(p.get("source", "")) in [WildCountry.SOURCE, WarPlaces.SOURCE] else base
	zzt = LoadTrace.zz(zzt, "valley_places.gd sight_m_of:1102")
	return maxf(base, float(wcn.rules.get("sight_m", base)) if wn.is_country(id) else reach_of(id) + 6.0)


## The way the player looks (flat): the camera's yaw, else the body's facing.
func facing(lv: Node) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var pc: Variant = lv.get(&"player_ctrl")
	zzt = LoadTrace.zz(zzt, "valley_places.gd facing:1108")
	if pc is Object and is_instance_valid(pc) and (pc as Object).get(&"cam_yaw") != null:
		var yaw := float((pc as Object).get(&"cam_yaw"))
		return Vector3(-sin(yaw), 0.0, -cos(yaw))
	zzt = LoadTrace.zz(zzt, "valley_places.gd facing:1111")
	var a := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_places.gd facing:1112")
	if a != null and a.get(&"face_yaw") != null:
		return Vector3(sin(float(a.get(&"face_yaw"))), 0.0, cos(float(a.get(&"face_yaw"))))
	zzt = LoadTrace.zz(zzt, "valley_places.gd facing:1114")
	return Vector3.ZERO


## Does the player see the point `at` from where they stand, within `sight_m` (WildSight: the cone, the ground between,
## walls through a physics ray)? {seen, why}.
## `tall`: how high the thing there stands; its top shows over what hides its foot.
func sees(lv: Node, at: Vector3, sight_m: float, tall := 0.0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var actor := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_places.gd sees:1122")
	var w := _world(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd sees:1123")
	if actor == null or w == null:
		return {"seen": false, "why": "nobody"}
	zzt = LoadTrace.zz(zzt, "valley_places.gd sees:1125")
	var rules: Dictionary = (wp.valley.get("sight", {}) as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_places.gd sees:1126")
	rules["sight_m"] = sight_m
	zzt = LoadTrace.zz(zzt, "valley_places.gd sees:1127")
	if tall > 0.0:
		rules["post_h"] = (WildSight.rule(rules, "post_h") as Array) + [tall]
	zzt = LoadTrace.zz(zzt, "valley_places.gd sees:1129")
	var pos := actor.global_position
	zzt = LoadTrace.zz(zzt, "valley_places.gd sees:1130")
	if Vector2(at.x - pos.x, at.z - pos.z).length() > sight_m:
		return {"seen": false, "why": "far"}
	zzt = LoadTrace.zz(zzt, "valley_places.gd sees:1132")
	var eye := pos + Vector3(0.0, float(rules.get("eye_h", 1.6)), 0.0)
	zzt = LoadTrace.zz(zzt, "valley_places.gd sees:1133")
	var post := Vector3(at.x, float(w.ground_y_at(at.x, at.z)), at.z)
	zzt = LoadTrace.zz(zzt, "valley_places.gd sees:1134")
	return WildSight.sees(eye, facing(lv), post, Callable(w, &"ground_y_at"), rules, _wall_ray.bind(actor))


## A wall, a house, a rock between the eye and the post (the physics world): a hit within 2.5 m of the post is the
## place's own marker, not a wall. Trees are thin (WildSight): up to sight.trunks of them, each no more than
## 2 x sight.thin_m across, are looked past, as anyone does by a step to the side; a thicker wood hides.
## Somebody walking by hides nothing (lane N, ValleySight.blocker): only what stands is asked.
func _wall_ray(from: Vector3, to: Vector3, actor: Node3D) -> bool:
	var zzt := Time.get_ticks_usec()
	if not actor.is_inside_tree():
		return false
	zzt = LoadTrace.zz(zzt, "valley_places.gd _wall_ray:1144")
	var space := actor.get_world_3d().direct_space_state if actor.get_world_3d() != null else null
	zzt = LoadTrace.zz(zzt, "valley_places.gd _wall_ray:1145")
	if space == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_places.gd _wall_ray:1147")
	var rules: Dictionary = wp.valley.get("sight", {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _wall_ray:1148")
	var q := PhysicsRayQueryParameters3D.create(from, to)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _wall_ray:1149")
	var ex: Array[RID] = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _wall_ray:1150")
	if actor is CollisionObject3D:
		ex.append((actor as CollisionObject3D).get_rid())
	zzt = LoadTrace.zz(zzt, "valley_places.gd _wall_ray:1152")
	q.exclude = ex
	zzt = LoadTrace.zz(zzt, "valley_places.gd _wall_ray:1153")
	for _i in int(rules.get("trunks", 0)) + 1:
		var hit := space.intersect_ray(q)
		while not hit.is_empty() and not (hit["collider"] is StaticBody3D) and ex.size() < 12:
			ex.append(hit["rid"] as RID)
			q.exclude = ex
			hit = space.intersect_ray(q)
		if hit.is_empty():
			return false
		var hp: Vector3 = hit["position"]
		if Vector2(hp.x - to.x, hp.z - to.z).length() <= 2.5 or (is_instance_valid(scenic) and scenic.is_ancestor_of(hit["collider"] as Node)) \
				or (is_instance_valid(memory.stand) and memory.stand.is_ancestor_of(hit["collider"] as Node)) \
				or (is_instance_valid(bodies) and Vector2(hp.x - to.x, hp.z - to.z).length() <= OWN_WALLS_M and bodies.is_ancestor_of(hit["collider"] as Node)):      # its own walls: who comes from behind sees the place, not what hides it
			return false
		if not _is_thin(hit, float(rules.get("thin_m", 0.0))):
			return true
		q.from = hp + (to - from).normalized() * 0.05      # from inside it a ray does not meet it again
	zzt = LoadTrace.zz(zzt, "valley_places.gd _wall_ray:1169")
	return true


## Is what a ray met a trunk, a post, a stone: an upright box or drum no wider than `half_m` either way?
static func _is_thin(hit: Dictionary, half_m: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var sh := PhysicsServer3D.body_get_shape(hit["rid"], int(hit["shape"]))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _is_thin:1175")
	var d: Variant = PhysicsServer3D.shape_get_data(sh)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _is_thin:1176")
	if d is Vector3:                                       # a box: its half extents
		return maxf((d as Vector3).x, (d as Vector3).z) <= half_m
	zzt = LoadTrace.zz(zzt, "valley_places.gd _is_thin:1178")
	return d is Dictionary and (d as Dictionary).has("radius") and float((d as Dictionary)["radius"]) <= half_m


## From how far the local slot finds a place at the least: DISCOVER_M + scouting.find_m_add (cloud SK).
static func discover_m(lv: Node) -> float:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session") as Object if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover_m:1184")
	var bk := SkillBook.of(s) if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover_m:1185")
	return DISCOVER_M + (bk.fx(_slot(lv), "scouting.find_m_add") if bk != null else 0.0)


## Remembers a place as found by this slot: a toast, a journal line, a pin on the map. False when already found.
func discover(lv: Node, id: String, quiet := false) -> bool:
	var zzt := Time.get_ticks_usec()
	var st := store(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1191")
	var p := plan_row(id)                               # a set piece is never "found" (nor pinned)
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1192")
	var n := nest_by_id(id) if p.is_empty() else {}
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1193")
	if st == null or (p.is_empty() and n.is_empty()):
		return false
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1195")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1196")
	var found: Dictionary = st.slot(slot)["discovered"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1197")
	if found.has(id):
		return false
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1199")
	found[id] = today(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1200")
	var s_enc := WildEncounterLog.of(_session(lv)) if _session(lv) != null else null
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1201")
	var w: Dictionary = wp.data.get("words", {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1202")
	var vars: Dictionary
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1203")
	var at: Vector3
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1204")
	if not p.is_empty():
		vars = wp.vars_of(String(p["poi"]), [] as Array[String])
		at = p["pos"]
	else:
		var nw: Dictionary = _nwords(id)["vars"]
		vars = {"title": String(nw["name"]), "Title": String(nw["Name"]), "line": String(nw["sign"])}
		at = n["pos"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1211")
	if not quiet and s_enc != null:                     # one thing at a time: after a find the road is quiet for a while
		s_enc.hold(slot, WildEncounterDirector.hold_s(WildEncounterDirector.doc(), "place", WildEncounters.rate_of(_session(lv))))
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1213")
	if not quiet:
		var warn := String(wn.words().get("found_warn", "")) if not n.is_empty() and String(n["kind"]) == "nest" else ""
		_toast(lv, WildPlaces.fill(warn, _nwords(id)["vars"]) if warn != "" else WildPlaces.fill(String(w.get("discovered_toast", "{Title}")), vars))
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1216")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1217")
	last_found = {"id": id, "journal": "no surfaces", "pin": "no surfaces"}
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1218")
	finds[id] = last_found
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1219")
	if s != null and s.surfaces != null:
		last_found["journal"] = s.surfaces.submit(slot, &"add_journal", {"kind": &"discovery",
			"title": WildPlaces.cap(WildPlaces.fill(String(w.get("discovered_journal_title", "{title}")), vars)),
			"body": WildPlaces.fill(String(w.get("discovered_journal_body", "{line}")), vars)})
		last_found["pin"] = s.surfaces.submit(slot, &"add_map_pin", {"pos": Vector2i(roundi(at.x), roundi(at.z)), "label": WildPlaces.cap(String(vars.get("title", id)))})
		s.surfaces.flush()            # QA audit 1: found places reached the map only when something else flushed (a sleep)
	zzt = LoadTrace.zz(zzt, "valley_places.gd discover:1225")
	return true


## What the places of `rows` (plan_list, country_list) are called and where they are: [{id, title, pos}].
func titled(rows: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	return rows.map(func(p: Dictionary) -> Dictionary:
		return {"id": String(p["id"]), "title": String((wp.places.get(String(p["poi"]), {}) as Dictionary).get("title", p["poi"])), "pos": p["pos"]})


## What a found place is called and where it is: [{id, title, pos}] for every place, nest and ground.
func _all_spots() -> Array:
	var zzt := Time.get_ticks_usec()
	var out := titled(plan_list)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _all_spots:1237")
	for n: Dictionary in nest_list:
		out.append({"id": String(n["id"]), "title": String(_nwords(String(n["id"]))["vars"]["name"]), "pos": n["pos"]})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _all_spots:1239")
	return out


func _dir_word(from: Vector3, to: Vector3) -> String:
	var zzt := Time.get_ticks_usec()
	var dirs: Array = (wp.data.get("words", {}) as Dictionary).get("dirs", [])
	zzt = LoadTrace.zz(zzt, "valley_places.gd _dir_word:1244")
	if dirs.size() != 8:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_places.gd _dir_word:1246")
	var a := atan2(to.x - from.x, -(to.z - from.z))     # 0 = north (-z), clockwise
	zzt = LoadTrace.zz(zzt, "valley_places.gd _dir_word:1247")
	return String(dirs[posmod(roundi(a / (TAU / 8.0)), 8)])


## Marks on the map the places not yet found by this slot: the nearest `max_n` within `radius_m` of `from` (all of
## them when max_n <= 0). Quiet: the caller says it in one line. Returns [{id, title, dist, dir}].
func reveal_near(lv: Node, from: Vector3, radius_m: float, max_n := 1) -> Array:
	var zzt := Time.get_ticks_usec()
	var st := store(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd reveal_near:1254")
	if st == null:
		return []
	zzt = LoadTrace.zz(zzt, "valley_places.gd reveal_near:1256")
	var found: Dictionary = st.slot(_slot(lv))["discovered"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd reveal_near:1257")
	var cands: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd reveal_near:1258")
	for sp: Dictionary in _all_spots():
		var at: Vector3 = sp["pos"]
		var d := Vector2(at.x - from.x, at.z - from.z).length()
		if not found.has(String(sp["id"])) and d <= radius_m:
			cands.append([d, sp])
	zzt = LoadTrace.zz(zzt, "valley_places.gd reveal_near:1263")
	cands.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) or (is_equal_approx(float(a[0]), float(b[0])) and String(a[1]["id"]) < String(b[1]["id"])))
	zzt = LoadTrace.zz(zzt, "valley_places.gd reveal_near:1264")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd reveal_near:1265")
	for c: Array in cands:
		if max_n > 0 and out.size() >= max_n:
			break
		var sp: Dictionary = c[1]
		discover(lv, String(sp["id"]), true)
		out.append({"id": String(sp["id"]), "title": String(sp["title"]), "dist": roundi(float(c[0]) / 10.0) * 10, "dir": _dir_word(from, sp["pos"])})
	zzt = LoadTrace.zz(zzt, "valley_places.gd reveal_near:1271")
	return out


static func _titles(rs: Array) -> String:
	var zzt := Time.get_ticks_usec()
	var t: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _titles:1276")
	for r: Dictionary in rs:
		t.append(String(r["title"]))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _titles:1278")
	return ", ".join(t)


## E at a vantage: every place within its reveal_m not yet found goes on the map, once a day.
func look_out(lv: Node, vid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v := vantage_by_id(vid)
	zzt = LoadTrace.zz(zzt, "valley_places.gd look_out:1284")
	var st := store(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd look_out:1285")
	var w: Dictionary = wp.data.get("words", {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd look_out:1286")
	var out := {"ok": false, "id": vid, "revealed": []}
	zzt = LoadTrace.zz(zzt, "valley_places.gd look_out:1287")
	if v.is_empty() or st == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_places.gd look_out:1289")
	ensure_plan(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd look_out:1290")
	var used: Dictionary = st.slot(_slot(lv))["used"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd look_out:1291")
	var key := "%s|look" % vid
	zzt = LoadTrace.zz(zzt, "valley_places.gd look_out:1292")
	if int(used.get(key, -1)) == today(lv):
		out["text"] = String(w.get("vantage_once", ""))
	else:
		used[key] = today(lv)
		var rs := reveal_near(lv, vantage_pos(lv, vid), float(v.get("reveal_m", 200.0)), 0)
		out["ok"] = true
		out["revealed"] = rs
		out["text"] = WildPlaces.fill(String(w.get("vantage_line", "")), {"n": str(rs.size()), "list": _titles(rs)}) if not rs.is_empty() else String(w.get("vantage_none", ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd look_out:1300")
	last_outcome = out
	zzt = LoadTrace.zz(zzt, "valley_places.gd look_out:1301")
	_toast(lv, String(out["text"]))
	zzt = LoadTrace.zz(zzt, "valley_places.gd look_out:1302")
	return out


func is_discovered(lv: Node, id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var st := store(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd is_discovered:1307")
	return st != null and (st.slot(_slot(lv))["discovered"] as Dictionary).has(id)


# ------------------------------------------------------------------ the story the Chronicle gives

func lore_facts(lv: Node, p: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1314")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1315")
	if s == null or s.chronicle == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1317")
	var ch: Object = s.chronicle
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1318")
	var year := int(ch.call(&"get_year")) if ch.has_method(&"get_year") else 0
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1319")
	var realms := {}
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1320")
	for r_v: Variant in ch.call(&"get_realms"):
		if r_v is Dictionary:
			realms[int((r_v as Dictionary)["id"])] = String((r_v as Dictionary).get("name", ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1323")
	var home := _settlement_row(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1324")
	var hx := Vector2(float(home.get("x", 0)), float(home.get("z", 0)))
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1325")
	var site: Dictionary = p.get("site", {})
	# a battle: the place's own site, else the battlefield nearest the town
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1327")
	var bat := site if String(site.get("kind", "")) == "battlefield" else _nearest_site(ch, "battlefield", hx)
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1328")
	if not bat.is_empty():
		var src: Dictionary = bat.get("source", {})
		var sides: Array = src.get("sides", [])
		var lw: Dictionary = (wp.data.get("lore", {}) as Dictionary).get("battle", {})
		var side_txt := ""
		if sides.size() >= 2:
			side_txt = WildPlaces.fill(String(lw.get("sides", "{a} against {b}")), {"a": realms.get(int(sides[0]), "?"), "b": realms.get(int(sides[1]), "?")})
		elif sides.size() == 1:
			side_txt = WildPlaces.fill(String(lw.get("one_side", "{a}")), {"a": realms.get(int(sides[0]), "?")})
		out["battle"] = {"dead": int(src.get("dead", 0)), "year": int(bat.get("year", 0)), "sides": side_txt, "story": String(bat.get("story", ""))}
		out["battle_years_ago"] = _battle_years_ago(lv, p, bat, year)
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1339")
	var lair := site if String(site.get("kind", "")) == "lair" else _nearest_site(ch, "lair", hx)
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1340")
	if not lair.is_empty() and String(lair.get("story", "")) != "":
		out["occupant"] = {"story": String(lair.get("story", "")), "occupant": String(lair.get("occupant", ""))}
	# the valley's own history: an event at this town, picked by the place (so each place remembers its own)
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1343")
	var evs := _town_events(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1344")
	if not evs.is_empty():
		var pick: Dictionary = evs[posmod(RealmRng.hash_string(String(p.get("id", ""))), evs.size())]
		out["history"] = {"event": event_words(pick)}
		out["death"] = {"event": event_words(pick)}
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1348")
	var n := news_at(_news_events(s), _news_towns(lv), Vector2((p.get("pos", Vector3.ZERO) as Vector3).x, (p.get("pos", Vector3.ZERO) as Vector3).z), String(p.get("id", "")),
		store(lv).slot(_slot(lv))["used"], today(lv), int(ch.call(&"get_tick")) if ch.has_method(&"get_tick") else 0)
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1350")
	if not n.is_empty():
		out["rumour"] = {"event": news_words(n), "told": String(n["line"])}
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1352")
	if not site.is_empty() and String(site.get("story", "")) != "":
		out["story"] = {"line": String(site.get("story", ""))}
	zzt = LoadTrace.zz(zzt, "valley_places.gd lore_facts:1354")
	return out


## What they tell at a place (QA AUDIT_8: six places, one piece of news): what happened near it before what happened far off, the new before
## the old, each place with a leaning of its own, and nothing he has heard in NEWS_DAYS days. `towns`: [{sid, pos (x, z), name}].
## {line, near, days, m, dir (0 north .. 7), town}, {} when he has heard it all.
const NEWS_NEAR_M := 900.0
const NEWS_FAR_M := 6000.0           # how far off a town counts that is not in this country
const DAY_TICKS := 1440

static func news_at(evs: Array, towns: Array, at: Vector2, place_id: String, used: Dictionary, day: int, tick: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var by := {}
	zzt = LoadTrace.zz(zzt, "valley_places.gd news_at:1366")
	for t: Dictionary in towns:
		by[int(t["sid"])] = t
	zzt = LoadTrace.zz(zzt, "valley_places.gd news_at:1368")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_places.gd news_at:1369")
	var best_s := INF
	zzt = LoadTrace.zz(zzt, "valley_places.gd news_at:1370")
	for e: Dictionary in evs:
		var line := event_words(e)
		if line == "" or day - int(used.get(news_key(line), -99)) < NEWS_DAYS:
			continue
		var days := maxi(0, tick - int(e.get("tick", tick))) / DAY_TICKS
		var t: Dictionary = by.get(int(e.get("place", 0)), {})
		var m := at.distance_to(t["pos"]) if not t.is_empty() else NEWS_FAR_M
		var s := float(days) + m / 120.0 + float(RealmRng.hash_string(place_id + "|" + str(int(e.get("id", 0)))) & 0xFF) / 255.0 * 10.0 - float(e.get("importance", 0.0)) * 4.0
		if s < best_s:
			best_s = s
			var to := (t["pos"] as Vector2) - at if not t.is_empty() else Vector2.ZERO
			best = {"line": line, "near": m <= NEWS_NEAR_M, "days": days, "m": m, "dir": posmod(roundi(atan2(to.x, -to.y) / (TAU / 8.0)), 8), "town": String(t.get("name", ""))}
	zzt = LoadTrace.zz(zzt, "valley_places.gd news_at:1382")
	return best


## ... in words: near by they know when, and which way it lies; from far off it comes thin.
func news_words(n: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var w: Dictionary = wp.data.get("words", {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd news_words:1388")
	var when: Array = w["news_when"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd news_words:1389")
	var d := int(n["days"])
	zzt = LoadTrace.zz(zzt, "valley_places.gd news_words:1390")
	var said := String(when[0 if d <= 0 else 1 if d == 1 else 2 if d <= 6 else 3 if d <= 40 else 4 if d <= 400 else 5])
	zzt = LoadTrace.zz(zzt, "valley_places.gd news_words:1391")
	if not bool(n["near"]):
		return WildPlaces.fill(String(w["news_far"]), {"event": n["line"], "when": said})
	zzt = LoadTrace.zz(zzt, "valley_places.gd news_words:1393")
	return WildPlaces.fill(String(w["news_near" if float(n["m"]) > 250.0 and String(n["town"]) != "" else "news_here"]), {"event": n["line"], "when": said, "in": "" if String(n["line"]).contains(String(n["town"])) else WildPlaces.fill(String(w["news_in"]), {"town": n["town"]}), "dir": String((w["dirs"] as Array)[int(n["dir"])])})


## The towns news comes from: this country's, the home town at its middle, each with its Chronicle's id.
func _news_towns(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _news_towns:1399")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _news_towns:1400")
	var names := {}
	zzt = LoadTrace.zz(zzt, "valley_places.gd _news_towns:1401")
	for r_v: Variant in s.chronicle.call(&"get_settlements"):
		names[int((r_v as Dictionary).get("id", 0))] = String((r_v as Dictionary).get("name", ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _news_towns:1403")
	out.append({"sid": int(s.active_settlement_id), "pos": Vector2.ZERO, "name": names.get(int(s.active_settlement_id), "")})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _news_towns:1404")
	for t: Dictionary in WildEncounters.towns(lv):
		var sid := int(t.get("settlement_id", 0))
		if sid != 0 and sid != int(s.active_settlement_id):
			var q: Variant = t["pos"]
			out.append({"sid": sid, "pos": q if q is Vector2 else Vector2((q as Vector3).x, (q as Vector3).z), "name": names.get(sid, "")})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _news_towns:1409")
	return out


func _news_events(s: ValleySession) -> Array:
	var zzt := Time.get_ticks_usec()
	var ch: Object = s.chronicle
	zzt = LoadTrace.zz(zzt, "valley_places.gd _news_events:1414")
	var n := int(ch.call(&"event_count")) if ch.has_method(&"event_count") else 0
	zzt = LoadTrace.zz(zzt, "valley_places.gd _news_events:1415")
	return (ch.call(&"events_since", maxi(0, n - 600), 0.2, false) as Array).filter(func(e: Dictionary) -> bool: return not bool(e.get("secret", false)) and String(e.get("text", "")) != "" and int(e.get("place", 0)) != 0)


const NEWS := "news|"
const NEWS_DAYS := 7

static func news_key(line: String) -> String:
	var zzt := Time.get_ticks_usec()
	return NEWS + str(hash(line) & 0xFFFFFF)


static func hear(used: Dictionary, line: String, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	for k: String in used.keys():
		if k.begins_with(NEWS) and day - int(used[k]) >= NEWS_DAYS:
			used.erase(k)
	zzt = LoadTrace.zz(zzt, "valley_places.gd hear:1429")
	used[news_key(line)] = day


## A Chronicle event as the valley would tell it: a sentence without the record's tag, date or state words
## (AUDIT_2 #9: "SITUATION threat opens in Pellaemund").
static func event_words(ev: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return ChronicleFormat.told(String(ev.get("text", "")))


## How long ago this place's battle was: its own site's, or (a battlefield place of the valley's own) the nearest
## battle the Chronicle recorded near this town. -1 = no battle of its own (no looters, nothing fresh).
func _battle_years_ago(lv: Node, p: Dictionary, bat: Dictionary, year: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _battle_years_ago:1442")
	var own := String((p.get("site", {}) as Dictionary).get("kind", "")) == "battlefield"
	zzt = LoadTrace.zz(zzt, "valley_places.gd _battle_years_ago:1443")
	var near_town := s != null and int(bat.get("near", 0)) == int(s.active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _battle_years_ago:1444")
	if own or (String(p.get("poi", "")) == "battlefield" and near_town):
		return maxi(0, year - int(bat.get("year", year)))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _battle_years_ago:1446")
	return -1


## The facts a place's state needs (no lore): cheap enough for the roads' draws.
func _state_facts(lv: Node, p: Dictionary, wf: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var f := {"prosperity": float(wf.get("prosperity", 1.0))}
	zzt = LoadTrace.zz(zzt, "valley_places.gd _state_facts:1452")
	var site: Dictionary = p.get("site", {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _state_facts:1453")
	if String(site.get("kind", "")) == "battlefield":
		var s := _session(lv)
		var year := int(s.chronicle.call(&"get_year")) if s != null and s.chronicle != null and s.chronicle.has_method(&"get_year") else 0
		f["battle_years_ago"] = maxi(0, year - int(site.get("year", year)))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _state_facts:1457")
	if String(p.get("poi", "")) == "bandit_camp":
		f["occupied"] = _camp_occupied(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _state_facts:1459")
	return f


func _nearest_site(ch: Object, kind: String, hx: Vector2) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nearest_site:1464")
	var bd := INF
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nearest_site:1465")
	for r_v: Variant in ch.call(&"get_sites", kind):
		var r: Dictionary = r_v
		var d := Vector2(float(r.get("x", 0)), float(r.get("z", 0))).distance_to(hx)
		if d < bd or (d == bd and int(r.get("id", 0)) < int(best.get("id", 0))):
			bd = d
			best = r
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nearest_site:1471")
	return best


## The town (settlement id) `p` lies nearest to; `home` when there is no country round it.
static func _town_of(towns: Array, p: Dictionary, home: int) -> int:
	var zzt := Time.get_ticks_usec()
	var best := home
	zzt = LoadTrace.zz(zzt, "valley_places.gd _town_of:1477")
	var bd := INF
	zzt = LoadTrace.zz(zzt, "valley_places.gd _town_of:1478")
	var at: Vector3 = p["pos"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _town_of:1479")
	for h: Dictionary in towns:
		var d := (h["pos"] as Vector2).distance_to(Vector2(at.x, at.z))
		if int(h.get("settlement_id", 0)) != 0 and d < bd:
			bd = d
			best = int(h["settlement_id"])
	zzt = LoadTrace.zz(zzt, "valley_places.gd _town_of:1484")
	return best


func _town_events(lv: Node, sid := 0) -> Array:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _town_events:1489")
	var of := sid if sid != 0 else int(s.active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _town_events:1490")
	var ch: Object = s.chronicle
	zzt = LoadTrace.zz(zzt, "valley_places.gd _town_events:1491")
	var n := int(ch.call(&"event_count")) if ch.has_method(&"event_count") else 0
	zzt = LoadTrace.zz(zzt, "valley_places.gd _town_events:1492")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _town_events:1493")
	for e_v: Variant in ch.call(&"events_since", maxi(0, n - 600), 0.2, false):
		var e: Dictionary = e_v
		if int(e.get("place", 0)) == of and not bool(e.get("secret", false)) and String(e.get("text", "")) != "":
			e["text"] = told(String(e["text"]))
			out.append(e)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _town_events:1498")
	return out.slice(maxi(0, out.size() - 24))


## A Chronicle line as people tell it: no state tag ("ARMY", "SITUATION threat opens in ..."), one sentence, a full stop
## (QA audit 2: the barrow and the mills told the raw line).
static func told(raw: String) -> String:
	var zzt := Time.get_ticks_usec()
	var p := ChronicleFormat.parse_event_line(raw)
	zzt = LoadTrace.zz(zzt, "valley_places.gd told:1505")
	var line := String(ChronicleFormat.prose(String(p["tag"]), String(p["body"]))).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_places.gd told:1506")
	return line if line == "" or line.right(1) in [".", "!", "?", "\""] else line + "."


# ------------------------------------------------------------------ the card

func open_card(lv: Node, type: String, id: String, notice: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_lv = lv
	zzt = LoadTrace.zz(zzt, "valley_places.gd open_card:1513")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "WildPlacesCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_places.gd open_card:1519")
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_places.gd open_card:1520")
	_open = {"type": type, "id": id}
	zzt = LoadTrace.zz(zzt, "valley_places.gd open_card:1521")
	PlaceMagic.fresh(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd open_card:1522")
	live_to_today(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd open_card:1523")
	memory.freshen(lv, self)
	zzt = LoadTrace.zz(zzt, "valley_places.gd open_card:1524")
	discover(lv, id)                                    # what you open a card on you have seen
	zzt = LoadTrace.zz(zzt, "valley_places.gd open_card:1525")
	if type == "place":
		_card.present(_place_spec(lv, id, notice))
	else:
		_card.present(_nest_spec(lv, id, notice))
	zzt = LoadTrace.zz(zzt, "valley_places.gd open_card:1529")
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _ctx(lv: Node, p: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := store(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ctx:1535")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ctx:1536")
	var facts := lore_facts(lv, p)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ctx:1537")
	var wf := world_facts(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ctx:1538")
	facts["prosperity"] = wf["prosperity"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ctx:1539")
	if String(p.get("poi", "")) == "bandit_camp":
		facts["occupied"] = _camp_occupied(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ctx:1541")
	return {"day": today(lv), "hour": hour(lv), "money": _money(lv),
		"st": st.place(String(p["id"])), "slot_st": st.slot(_slot(lv)), "facts": facts}


## The crag's outlaws are the valley's own (ValleyCombatEncounters): the camp is empty while none of them stands.
func _camp_occupied(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var ce: Object = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_places.gd _camp_occupied:1548")
	if ce == null or not ce.has_method(&"get_target_status"):
		return true
	zzt = LoadTrace.zz(zzt, "valley_places.gd _camp_occupied:1550")
	var seen := false
	zzt = LoadTrace.zz(zzt, "valley_places.gd _camp_occupied:1551")
	for bid: String in BANDIT_IDS:
		var stt: Dictionary = ce.call(&"get_target_status", bid)
		if not stt.is_empty():
			seen = true
			if bool(stt.get("alive", false)):
				return true
	zzt = LoadTrace.zz(zzt, "valley_places.gd _camp_occupied:1557")
	return not seen


## The weather that lies on a place (PoiSky): the valley's own land for the valley's, the design's for the country's.
func sky_of_place(lv: Node, p: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if p.is_empty():
		return PoiSky.MILD
	zzt = LoadTrace.zz(zzt, "valley_places.gd sky_of_place:1564")
	var w := _world(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd sky_of_place:1565")
	var at: Vector3 = p["pos"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd sky_of_place:1566")
	var d: Object = (w.get(&"region") as Object).get(&"design") if w != null and w.get(&"region") != null else null
	zzt = LoadTrace.zz(zzt, "valley_places.gd sky_of_place:1567")
	var land := String(d.call(&"biome_at", at.x, at.z)) if d != null and not BASIN.has_point(Vector2(at.x, at.z)) else ""
	zzt = LoadTrace.zz(zzt, "valley_places.gd sky_of_place:1568")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd sky_of_place:1569")
	if land == "" and s != null:
		land = s.home_biome()
	zzt = LoadTrace.zz(zzt, "valley_places.gd sky_of_place:1571")
	return PoiSky.of(s, land)


func _place_spec(lv: Node, id: String, notice: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p := place_by_id(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1576")
	var poi := String(p["poi"])
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1577")
	var e: Dictionary = wp.places.get(poi, {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1578")
	var ctx := _ctx(lv, p)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1579")
	var states := wp.states_of(poi, ctx["st"], int(ctx["day"]), float(ctx["hour"]), ctx["facts"])
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1580")
	var w: Dictionary = wp.data.get("words", {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1581")
	var sw: Dictionary = w.get("states", {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1582")
	var st_words: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1583")
	for s: String in states:
		if s != "day" and s != "night" and sw.has(s):
			st_words.append(String(sw[s]))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1586")
	var sky := sky_of_place(lv, p)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1587")
	var away := PoiSky.gone_in(poi, sky) and String(e.get("template", "")) in ["work", "camp"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1588")
	var facts: Array = [{"k": String(w.get("facts_who", "Who")), "v": wp.occupant(poi, states) if not away else String((PoiSky.data()["words"] as Dictionary)["gone_in"])}]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1589")
	if not st_words.is_empty():
		facts.append({"k": String(w.get("facts_state", "State")), "v": ", ".join(st_words)})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1591")
	if PoiSky.words(poi, sky) != "":
		facts.append({"k": String(w.get("facts_weather", "")), "v": PoiSky.words(poi, sky)})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1593")
	var boons := _active_boons(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1594")
	if not boons.is_empty():
		facts.append({"k": String(w.get("facts_boon", "Blessing")), "v": ", ".join(boons)})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1596")
	facts.append({"k": String(w.get("facts_money", "")), "v": "%d" % int(ctx["money"])})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1597")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1598")
	var can_reveal := int((store(lv).slot(_slot(lv))["used"] as Dictionary).get("%s|reveal" % id, -1)) != today(lv) and _unfound_left(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1599")
	for c: Dictionary in wp.choices_of(poi, states):
		var hint := String(c.get("hint", ""))
		if can_reveal and bool((c.get("effect", {}) as Dictionary).get("reveal", false)):
			hint = (hint + " " + String(w.get("reveal_hint", ""))).strip_edges()
		if String((c.get("effect", {}) as Dictionary).get("bless", "")) != "" and TownBlessing.had_now(lv):
			hint = TownBlessing.word("refused")
		var no: Array = wp.refusal(poi, c, ctx, states)       # cloud CT, S12: what would be refused is shut, and says why
		var barred := PoiSky.shut(poi, String(c["id"]), sky)
		var why := String(no[1]) if String(no[1]) != "" else barred
		choices.append({"id": String(c["id"]), "text": String(c["text"]), "hint": hint if why == "" else why, "enabled": String(no[0]) == "" and barred == ""})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1609")
	if String(e.get("template", "")) == "shrine":          # cloud SK magic: a vigil teaches one school
		var washed := PlaceMagic.wash_row(lv)
		for wr: Dictionary in washed:
			wr["id"] = ValleyMagicLife.VIGIL + String(wr["id"])
		choices = choices.slice(0, choices.size() - 1) + washed + ValleyMagicLife.shrine_choices(lv) + choices.slice(choices.size() - 1)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1614")
	var trade := PlaceTrade.choices(lv, _slot(lv), p)      # cloud W: a load of what is made here, for the market
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1615")
	choices = choices.slice(0, choices.size() - 1) + trade + choices.slice(choices.size() - 1)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1616")
	choices = PlaceMagic.rows(lv, id, poi, choices)        # cloud SK magic: what is done at this place and nowhere else
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1617")
	var card := {"title": WildPlaces.cap(String(e.get("title", poi))), "subtitle": "" if String(e.get("title", poi)).to_lower().trim_prefix("the ") == String(wp.registry_row(poi).get("name", "")).to_lower() else String(wp.registry_row(poi).get("name", "")),
		"body": String(e.get("line", "")), "facts": facts, "notice": notice, "choices": choices, "show_hints": true}
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1619")
	OldRites.on_card(lv, self, id, card)                  # cloud SK magic: the one thing done here and nowhere else
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_spec:1620")
	return card


func _active_boons(lv: Node) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _active_boons:1625")
	var st := store(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _active_boons:1626")
	var b: Dictionary = st.slot(_slot(lv))["boons"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _active_boons:1627")
	var d := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _active_boons:1628")
	var prayed := TownBlessing.line_now(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _active_boons:1629")
	if prayed != "":
		out.append(prayed)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _active_boons:1631")
	var ks := b.keys()
	zzt = LoadTrace.zz(zzt, "valley_places.gd _active_boons:1632")
	ks.sort()
	zzt = LoadTrace.zz(zzt, "valley_places.gd _active_boons:1633")
	for k: Variant in ks:
		if int(b[k]) >= d:
			var does := String((wp.data.get("words", {}).get("does", {}) as Dictionary).get(boon_does(String(k)), ""))
			out.append(wp.boon_name(String(k)) + ((" (" + does + ")") if does != "" else ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _active_boons:1637")
	return out


## What a boon does (wild_places.json boons.<id>.does): reveal, ward, luck, omen.
func boon_does(id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((wp.data.get("boons", {}).get(id, {}) as Dictionary).get("does", ""))


## True while the slot holds a live boon that does `what`.
func has_boon_kind(lv: Node, what: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var st := store(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd has_boon_kind:1648")
	if st == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_places.gd has_boon_kind:1650")
	var b: Dictionary = st.slot(_slot(lv))["boons"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd has_boon_kind:1651")
	var d := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd has_boon_kind:1652")
	for k: Variant in b.keys():
		if int(b[k]) >= d and boon_does(String(k)) == what:
			return true
	zzt = LoadTrace.zz(zzt, "valley_places.gd has_boon_kind:1655")
	return false


## What a blessing of the wild is worth where it is felt: his wind (a factor), his horse's (what she spends), his warmth (added to his
## clothes'), a keeper's price (basis points). Without one: nothing changed. Bounded: two of a kind are one.
## Since 25 Dec (QA: nine names, one effect): calm (how well beasts find him), roots (what a rest mends), footing (the share of mud's and
## snow's hold he is spared), awe (a den's bite), call (how far his whistle carries), patience (how long a fish lets him wait), nose (how far
## off a den or a ground is found).
const FELT := {"wind": [1.0, 1.25], "mount": [1.0, 0.8], "warmth": [0.0, 0.3], "price": [0.0, -500.0], "calm": [1.0, 0.7], "roots": [1.0, 1.5],
	"footing": [0.0, 0.5], "awe": [1.0, 0.7], "call": [1.0, 2.0], "patience": [1.0, 0.6], "nose": [1.0, 1.6]}

static func felt(lv: Node, slot: int, what: String) -> float:
	var zzt := Time.get_ticks_usec()
	var f: Array = FELT[what]
	zzt = LoadTrace.zz(zzt, "valley_places.gd felt:1668")
	if not lv is LivingValley or slot != _slot(lv):
		return f[0]
	zzt = LoadTrace.zz(zzt, "valley_places.gd felt:1670")
	var pl := ValleyLife.of(lv).provider("places") as ValleyPlaces
	zzt = LoadTrace.zz(zzt, "valley_places.gd felt:1671")
	return f[1] if pl != null and pl.has_boon_kind(lv, "wind" if what == "mount" else what) else f[0]


func _unfound_left(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var st := store(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _unfound_left:1676")
	if st == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_places.gd _unfound_left:1678")
	var found: Dictionary = st.slot(_slot(lv))["discovered"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _unfound_left:1679")
	for sp: Dictionary in _all_spots():
		if not found.has(String(sp["id"])):
			return true
	zzt = LoadTrace.zz(zzt, "valley_places.gd _unfound_left:1682")
	return false


func _on_card_choice(choice_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var lv := _lv
	zzt = LoadTrace.zz(zzt, "valley_places.gd _on_card_choice:1687")
	if lv == null or not is_instance_valid(lv) or _open.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _on_card_choice:1689")
	choose(lv, choice_id)


## Takes a choice on the open card (the card's button does this). Returns the outcome (tests read last_outcome).
func choose(lv: Node, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var type := String(_open.get("type", ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd choose:1695")
	var id := String(_open.get("id", ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd choose:1696")
	var res: Dictionary
	zzt = LoadTrace.zz(zzt, "valley_places.gd choose:1697")
	if choice_id.begins_with(ValleyMagicLife.VIGIL):       # cloud SK magic
		res = ValleyMagicLife.keep_vigil(lv, choice_id)
	elif choice_id.begins_with(PlaceMagic.ACT):
		res = PlaceMagic.choose(lv, id, String(place_by_id(id).get("poi", "")), choice_id)
	elif choice_id.begins_with(OldRites.PRE):
		res = OldRites.take(lv, self, id, choice_id)
	elif type == "place":
		res = _place_choice(lv, id, choice_id)
	elif type == "ground":
		res = _ground_choice(lv, id, choice_id)
	else:
		res = _nest_choice(lv, id, choice_id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd choose:1709")
	last_outcome = res
	zzt = LoadTrace.zz(zzt, "valley_places.gd choose:1710")
	if bool(res.get("leave", false)) or bool(res.get("close", false)):
		if _card != null:
			_card.dismiss()
		return res
	zzt = LoadTrace.zz(zzt, "valley_places.gd choose:1714")
	var notice := {"title": String(res.get("title", "")), "text": String(res.get("text", ""))}
	zzt = LoadTrace.zz(zzt, "valley_places.gd choose:1715")
	if type == "place":
		_card.present(_place_spec(lv, id, notice))
	else:
		_card.present(_nest_spec(lv, id, notice))
	zzt = LoadTrace.zz(zzt, "valley_places.gd choose:1719")
	return res


func _place_choice(lv: Node, id: String, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p := place_by_id(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1724")
	var poi := String(p["poi"])
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1725")
	var ctx := _ctx(lv, p)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1726")
	var barred := PoiSky.shut(poi, choice_id, sky_of_place(lv, p))      # what the weather forbids is refused with its reason
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1727")
	if barred != "":
		return {"ok": false, "text": barred, "weather": true}
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1729")
	if choice_id == PlaceTrade.LOAD:
		return PlaceTrade.buy(lv, _slot(lv), p, ctx["st"], int(ctx["day"]), wp.in_hours("day", float(ctx["hour"])))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1731")
	var r := wp.resolve(poi, choice_id, ctx)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1732")
	if not bool(r.get("ok", false)) or bool(r.get("leave", false)):
		return r
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1734")
	if bool(r.get("sky", false)):                 # only a reading that is granted is made (it teaches a star shape)
		var ws: Variant = lv.get(&"wilderness_sites")
		if ws is ValleyWildernessSites and is_instance_valid(ws):
			ctx["sky_text"] = (ws as ValleyWildernessSites).read_sky(_slot(lv))
			r = wp.resolve(poi, choice_id, ctx)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1739")
	_camp_words(lv, p, choice_id, r)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1740")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1741")
	var st := store(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1742")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1743")
	var day := int(ctx["day"])
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1744")
	var w: Dictionary = wp.data.get("words", {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1745")
	_strike_risk(lv, id, choice_id, r, day)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1746")
	_pay(lv, int(r.get("pay_cp", 0)) - int(r.get("cost_cp", 0)))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1747")
	if int(r.get("minutes", 0)) > 0 and int(s.surfaces.slots.count()) <= 1:       # cloud CT: an hour's work takes its hour (TownLife._pass_time's rule)
		ValleyOrientation.pass_minutes(lv, int(r["minutes"]))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1749")
	if choice_id == "help":                       # cloud W: what he made reaches the nearest town
		r["text"] = (String(r["text"]) + " " + PlaceTrade.helped(lv, slot, p)).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1751")
	if float(r.get("drink", 0.0)) > 0.0:
		var vn := ValleyNeeds.of(lv)
		if vn != null and vn.active():
			vn.drink(slot, true)
			r["drank"] = true
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1756")
	if bool(r.get("trace", false)):
		_read_trace(lv, p, r, day)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1758")
	if String(r.get("item", "")) != "":
		var got := give(lv, [{"id": String(r["item"]), "count": int(r.get("count", 1))}])
		if not bool(got.get("ok", false)):
			r["text"] = String(r["text"]) + " " + String(w.get("no_pack", ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1762")
	_heal(lv, float(r.get("heal", 0.0)) - float(r.get("hurt", 0.0)))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1763")
	if String(r.get("bless", "")) != "":                 # a prayer's own gift, one a day at whichever shrine (cloud CT, TownBlessing)
		r["blessing"] = TownBlessing.pray(lv, String(r["bless"]))
		r["text"] = (String(r["text"]) + " " + String((r["blessing"] as Dictionary)["text"])).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1766")
	if String(r.get("boon", "")) != "":
		var b: Dictionary = st.slot(slot)["boons"]
		b[String(r["boon"])] = maxi(int(b.get(String(r["boon"]), -1)), day + int(r.get("boon_days", 1)) - 1)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1769")
	if String(r.get("used_key", "")) != "":
		(st.slot(slot)["used"] as Dictionary)[String(r["used_key"])] = day
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1771")
	var told_now := String(((ctx["facts"] as Dictionary).get("rumour", {}) as Dictionary).get("told", ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1772")
	if told_now != "" and String(r.get("text", "")).contains(told_now):
		hear(st.slot(slot)["used"], told_now, day)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1774")
	var pst := st.place(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1775")
	if PoiBody.has_body(poi) and is_instance_valid(bodies) and bodies.rows.has(id):      # its body shows it
		pst[DID + choice_id] = day
		bodies.answer(id, choice_id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1778")
	for k: Variant in (r["set"] as Dictionary).keys():
		pst[String(k)] = maxi(int(pst.get(String(k), -1)), int((r["set"] as Dictionary)[k]))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1780")
	if String(r.get("rumour", "")) == "tended":
		var tended := "tended_scenic" if poi.begins_with(WildPlaces.SCENIC) else ""
		var line := WildPlaces.fill(String(w.get(tended, "")) if tended != "" else String(wp.rules.get("tended_rumour", "")), {"title": String((wp.places[poi] as Dictionary).get("title", poi)),
			"town": String(s.settlement_name(int(s.active_settlement_id)))})
		st.add_log(day, "tended", id, line)
		_rumour(lv, "wild_place:%s:tended:%d" % [id, day], line)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1786")
	if bool(r.get("mark", false)) and s.surfaces != null:
		var at: Vector3 = p["pos"]
		s.surfaces.submit(slot, &"add_map_pin", {"pos": Vector2i(roundi(at.x), roundi(at.z)), "label": WildPlaces.cap(String((wp.places[poi] as Dictionary).get("title", poi)))})
		s.surfaces.flush()
	# What you learn here points you on (QA audit 1 #10: pray, look and listen gave words and nothing else): once a
	# day a place tells of the nearest place you have not found, and it goes on your map.
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1792")
	var used: Dictionary = st.slot(slot)["used"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1793")
	var own_n := int(r.get("reveal_n", 0))                  # an act that is itself about knowing (once a day by its own rule)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1794")
	if own_n > 0:
		var many := reveal_near(lv, p["pos"], 10000.0, own_n)
		if not many.is_empty():
			r["revealed"] = many
			r["text"] = (String(r["text"]) + " " + WildPlaces.fill(String(w.get("boon_reveal", "")), {"list": _titles(many)})).strip_edges()
	elif bool(r.get("reveal", false)) and int(used.get("%s|reveal" % id, -1)) != day:
		var rs := reveal_near(lv, p["pos"], 10000.0, 1)
		if not rs.is_empty():
			used["%s|reveal" % id] = day
			var rv: Dictionary = rs[0]
			r["revealed"] = rs
			r["text"] = (String(r["text"]) + " " + WildPlaces.fill(String(w.get("reveal_line", "")), {"title": String(rv["title"]), "dist": str(rv["dist"]), "dir": String(rv["dir"])})).strip_edges()
	# A boon that reveals (far sight from a ruin, a shepherd's eye...) marks what is near at once.
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1807")
	if String(r.get("boon", "")) != "" and boon_does(String(r["boon"])) == "reveal":
		var rs2 := reveal_near(lv, p["pos"], float(wp.rules.get("boon_reveal_m", 160.0)), 0)
		if not rs2.is_empty():
			r["revealed"] = (r.get("revealed", []) as Array) + rs2
			r["text"] = (String(r["text"]) + " " + WildPlaces.fill(String(w.get("boon_reveal", "")), {"list": _titles(rs2)})).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1812")
	if poi.begins_with(ValleyMemory.POI):
		memory.after(lv, self, id, choice_id, r)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _place_choice:1814")
	return r


## nature_acts.json `risk`: drawn once a use (RealmRng: the place, the day, the slot, the act); a luck boon held
## before the act makes it rarer. On a hit its keys replace the act's and its words are what you are told.
func _strike_risk(lv: Node, id: String, choice_id: String, r: Dictionary, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var risk: Dictionary = r.get("risk", {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _strike_risk:1821")
	if risk.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _strike_risk:1823")
	var pr := float(risk.get("p", 0.0)) * (float(acts.get("luck_risk_mult", 0.6)) if has_boon_kind(lv, "luck") else 1.0)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _strike_risk:1824")
	var u := RealmRng.draw_f01(_seed(lv), RealmRng.hash_string(id + "|" + choice_id) & 0x7FFFFFFF, STREAM_HUNT, day, 8192 + _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _strike_risk:1825")
	var hit := u < pr if risk_force < 0 else risk_force == 1
	zzt = LoadTrace.zz(zzt, "valley_places.gd _strike_risk:1826")
	r["risk_p"] = pr
	zzt = LoadTrace.zz(zzt, "valley_places.gd _strike_risk:1827")
	r["risk_hit"] = hit
	zzt = LoadTrace.zz(zzt, "valley_places.gd _strike_risk:1828")
	if not hit:
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _strike_risk:1830")
	for k: String in ["hurt", "heal", "boon", "boon_days", "item", "count"]:
		if risk.has(k):
			r[k] = risk[k]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _strike_risk:1833")
	r["boon_days"] = int(r.get("boon_days", 1))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _strike_risk:1834")
	r["text"] = String(risk.get("text", r.get("text", "")))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _strike_risk:1835")
	r["title"] = String((acts.get("words", {}) as Dictionary).get("risk_title", ""))


## nature_acts.json `trace`: who camped here (drawn from `traces`); the road director is offered that kind near here
## for trace_days (encounter_hooks), and the card says so.
func _read_trace(lv: Node, p: Dictionary, r: Dictionary, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var trs: Array = acts.get("traces", [])
	zzt = LoadTrace.zz(zzt, "valley_places.gd _read_trace:1842")
	if trs.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _read_trace:1844")
	var ws: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _read_trace:1845")
	for t: Dictionary in trs:
		ws.append(float(t.get("w", 1.0)))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _read_trace:1847")
	var i := RealmRng.pick_weighted_index(ws, _seed(lv), RealmRng.hash_string(String(p["id"])) & 0x7FFFFFFF, STREAM_HUNT, day, 4096 + _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _read_trace:1848")
	var tr: Dictionary = trs[i]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _read_trace:1849")
	var at: Vector3 = p["pos"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _read_trace:1850")
	var used: Dictionary = store(lv).slot(_slot(lv))["used"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _read_trace:1851")
	used["trace|%s|%d|%d" % [String(tr["kind"]), roundi(at.x), roundi(at.z)]] = day
	zzt = LoadTrace.zz(zzt, "valley_places.gd _read_trace:1852")
	r["trace_kind"] = String(tr["kind"])
	zzt = LoadTrace.zz(zzt, "valley_places.gd _read_trace:1853")
	r["text"] = String(tr.get("text", ""))


## The traces this slot read and that still hold near `pos`: [{kind, xz: Vector2, day, key}].
func traces_near(lv: Node, pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd traces_near:1859")
	var st := store(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd traces_near:1860")
	if st == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_places.gd traces_near:1862")
	var d := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd traces_near:1863")
	var used: Dictionary = st.slot(_slot(lv))["used"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd traces_near:1864")
	for k: Variant in used.keys():
		var parts := String(k).split("|")
		if parts.size() != 4 or parts[0] != "trace":
			continue
		var xz := Vector2(float(parts[2]), float(parts[3]))
		if d - int(used[k]) < int(acts.get("trace_days", 2)) and xz.distance_to(Vector2(pos.x, pos.z)) <= float(acts.get("trace_m", 420.0)):
			out.append({"kind": parts[1], "xz": xz, "day": int(used[k]), "key": String(k)})
	zzt = LoadTrace.zz(zzt, "valley_places.gd traces_near:1871")
	return out


# ------------------------------------------------------------------ the nature lane's set pieces (duck-typed)

## The object that answers items_in(Rect2) -> [{kind, pos: Vector2, yaw, radius, key, biome}]: a test's, else the
## region's set pieces (RegionPager.places, the PC nature lane; absent on a build without it). null when none.
func nature_api(lv: Node) -> Object:
	var zzt := Time.get_ticks_usec()
	if nature_source != null:
		return nature_source
	zzt = LoadTrace.zz(zzt, "valley_places.gd nature_api:1881")
	var w := _world(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd nature_api:1882")
	var region: Object = w.get(&"region") if w != null else null
	zzt = LoadTrace.zz(zzt, "valley_places.gd nature_api:1883")
	if region == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_places.gd nature_api:1885")
	for prop: StringName in [&"places", &"nature_places"]:
		var o: Variant = region.get(prop)
		# signal_fit: ok the door for the PC nature lane's set pieces
		if o is Object and is_instance_valid(o) and (o as Object).has_method(&"items_in"):
			return o
	zzt = LoadTrace.zz(zzt, "valley_places.gd nature_api:1890")
	return null


## The set pieces of the ten kinds that invite a hand near `pos` (NAT_REACH_LOOK_M), as place rows (poi n:<kind>).
func nature_near(lv: Node, pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var api := nature_api(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd nature_near:1896")
	if api == null:
		return []
	zzt = LoadTrace.zz(zzt, "valley_places.gd nature_near:1898")
	var kinds: Array = acts.get("kinds", [])
	zzt = LoadTrace.zz(zzt, "valley_places.gd nature_near:1899")
	var r := NAT_REACH_LOOK_M
	# signal_fit: ok NaturePlaces.items_in comes with the PC's nature lane (trial-s4b); nature_api asks first
	zzt = LoadTrace.zz(zzt, "valley_places.gd nature_near:1901")
	var got: Variant = api.call(&"items_in", Rect2(pos.x - r, pos.z - r, r * 2.0, r * 2.0))
	zzt = LoadTrace.zz(zzt, "valley_places.gd nature_near:1902")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd nature_near:1903")
	var w := _world(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd nature_near:1904")
	for it_v: Variant in (got if got is Array else []):
		if not (it_v is Dictionary):
			continue
		var it: Dictionary = it_v
		var kind := String(it.get("kind", ""))
		if not (kind in kinds) or not wp.places.has(NAT_POI + kind) or not (it.get("pos") is Vector2):
			continue
		var q: Vector2 = it["pos"]
		var id := "%s%s:%s" % [NAT, kind, str(it.get("key", "%d_%d" % [roundi(q.x), roundi(q.y)]))]
		var row := {"id": id, "poi": NAT_POI + kind, "pos": Vector3(q.x, float(w.ground_y_at(q.x, q.y)) if w != null else 0.0, q.y),
			"radius": float(it.get("radius", 0.0)), "source": "nature", "anchor": true, "site": {}, "biome": String(it.get("biome", ""))}
		_nature_rows[id] = row
		out.append(row)
	zzt = LoadTrace.zz(zzt, "valley_places.gd nature_near:1917")
	return out


## The copper the slot holds (the valley's one wallet, ValleySurfaces), and a change to it mirrored to ValleyPurse.
func _money(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _money:1923")
	return s.surfaces.call(&"coin_of", _slot(lv)) if s != null and s.surfaces != null else 0  # theme-lint: ok (ValleySurfaces API name)


func _pay(lv: Node, delta_cp: int) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _pay:1928")
	if delta_cp == 0 or s == null or s.surfaces == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _pay:1930")
	s.surfaces.call(&"credit_coin", _slot(lv), delta_cp)  # theme-lint: ok (ValleySurfaces API name)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _pay:1931")
	var wallet: Object = s.get(&"purse")  # theme-lint: ok (ValleySession field name)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _pay:1932")
	if wallet != null:
		wallet.call(&"reconcile", _slot(lv))


## Puts goods into the slot's pack (the item ledger's commodities, through ValleyEconomyBinding.award_hoard_result).
func give(lv: Node, goods: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var eco := ValleyEconomyBinding.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd give:1939")
	if eco == null:
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_places.gd give:1941")
	return eco.award_hoard_result(_slot(lv), {"ok": true, "coin_cp": 0, "commodities": goods, "items": []})  # theme-lint: ok (LootRoller hoard key)


## Heals (positive) or hurts (negative) the player's body by a share of its max health; a hurt never kills.
func _heal(lv: Node, share: float) -> void:
	var zzt := Time.get_ticks_usec()
	if is_zero_approx(share):
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _heal:1948")
	var actor := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_places.gd _heal:1949")
	if actor == null or not is_instance_valid(actor) or actor.vitals == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _heal:1951")
	var v := actor.vitals
	zzt = LoadTrace.zz(zzt, "valley_places.gd _heal:1952")
	v.hp = clampf(v.hp + share * (felt(lv, _slot(lv), "roots") if share > 0.0 else 1.0) * v.max_hp, 1.0, v.max_hp)


func _toast(lv: Node, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	toast_log.append(text)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _toast:1957")
	if toast_log.size() > 24:
		toast_log.remove_at(0)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _toast:1959")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_places.gd _toast:1960")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


func _rumour(lv: Node, rid: String, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _rumour:1966")
	var ql: Object = s.get(&"quest_log") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_places.gd _rumour:1967")
	if ql != null and text != "":
		ql.call(&"record_rumor", _slot(lv), {"rumor_id": rid, "settlement_id": int(s.active_settlement_id), "tick": _tick(lv), "text": text})


func _on_card_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	_open = {}
	zzt = LoadTrace.zz(zzt, "valley_places.gd _on_card_dismissed:1973")
	if _lv != null and is_instance_valid(_lv) and _lv.has_method(&"sync_modal_input_state"):
		_lv.call(&"sync_modal_input_state", true)


# ------------------------------------------------------------------ hunting grounds and nests

func _nwords(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w: Dictionary = wn.words().duplicate()
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nwords:1981")
	var rw: Dictionary = wn.rec(id).get("words", {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nwords:1982")
	w.merge(rw.get("say", {}) as Dictionary, true)          # a place's own way of saying a shared line
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nwords:1983")
	var vars := {"name": String(rw.get("name", id)), "Name": WildPlaces.cap(String(rw.get("name", id))), "sign": String(rw.get("sign", "")),
		"beast": String(rw.get("beast", "")), "beasts": String(rw.get("beasts", "")), "a_beast": String(rw.get("beast", ""))}
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nwords:1985")
	return {"w": w, "vars": vars}


func _hour_word(h: float) -> String:
	var zzt := Time.get_ticks_usec()
	var a := wn.activity_at(h)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _hour_word:1990")
	var hw: Dictionary = wn.words().get("hour_words", {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _hour_word:1991")
	return String(hw.get("high" if a >= 0.9 else ("mid" if a >= 0.6 else "low"), ""))


func _nest_spec(lv: Node, id: String, notice: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ns := nest_state(lv, id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_spec:1996")
	var nw := _nwords(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_spec:1997")
	var w: Dictionary = nw["w"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_spec:1998")
	var vars: Dictionary = nw["vars"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_spec:1999")
	var day := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_spec:2000")
	var season := wn.season_at(day)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_spec:2001")
	var facts: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_spec:2002")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_spec:2003")
	if String(wn.rec(id)["kind"]) == "ground":
		var slot_st := store(lv).slot(_slot(lv))
		facts.append({"k": String(w.get("facts_population", "")), "v": wn.band_word(id, ns)})
		facts.append({"k": String(w.get("facts_season", "")), "v": String((w.get("season", {}) as Dictionary).get(season, season))})
		facts.append({"k": String(w.get("facts_hour", "")), "v": _hour_word(hour(lv))})
		facts.append({"k": String(w.get("facts_tracked", "")), "v": "yes" if int((slot_st["tracked"] as Dictionary).get(id, -1)) == day else "no"})
		var wood_law := RealmLawLife.hunt_fact(lv, _slot(lv))      # cloud U laws: whose game it is
		if not wood_law.is_empty():
			facts.append(wood_law)
		if hunt.body_of(id) != "":                    # its beasts walk about: they are hunted, not drawn for
			choices.append({"id": "track", "text": WildHunt.word("read"), "hint": WildHunt.word("read_hint"), "enabled": true})
		else:
			choices.append({"id": "stalk", "text": WildPlaces.fill(String(w.get("stalk", "")), vars), "hint": String(w.get("stalk_hint", "")), "enabled": true})
			choices.append({"id": "track", "text": String(w.get("track", "")), "hint": String(w.get("track_hint", "")), "enabled": true})
		if bool(wn.rec(id).get("snares", false)):
			var set_day := int((slot_st["snares"] as Dictionary).get(id, -1))
			choices.append({"id": "snares", "text": String(w.get("snare_take" if set_day >= 0 else "snare_set", "")), "hint": String(w.get("snare_hint", "")), "enabled": true})
		choices.append({"id": "leave", "text": String(w.get("leave", "")), "hint": "", "enabled": true})
	else:
		var stages: Array = w.get("stage", [])
		facts.append({"k": String(w.get("facts_population", "")), "v": String(stages[clampi(wn.stage_of(id, ns), 0, stages.size() - 1)]) if not wn.is_cleared(ns) else String(w.get("raids_none", ""))})
		facts.append({"k": String(w.get("facts_season", "")), "v": String((w.get("season", {}) as Dictionary).get(season, season))})
		facts.append({"k": String(w.get("facts_raids", "")), "v": _raids_word(id, ns, day)})
		for c: Array in [["scout", "scout", "scout_hint"], ["fight", "fight", "fight_hint"], ["drive", "drive", "drive_hint"], ["leave", "nest_leave", ""]]:
			choices.append({"id": String(c[0]), "text": String(w.get(String(c[1]), "")), "hint": String(w.get(String(c[2]), "")) if String(c[2]) != "" else "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_spec:2028")
	var title_key := "ground_title" if String(wn.rec(id)["kind"]) == "ground" else "nest_title"
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_spec:2029")
	var body_key := "ground_body" if String(wn.rec(id)["kind"]) == "ground" else "nest_body"
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_spec:2030")
	var spec := {"title": WildPlaces.fill(String(w.get(title_key, "{Name}")), vars), "subtitle": "", "body": WildPlaces.fill(String(w.get(body_key, "{sign}")), vars),
		"facts": facts, "notice": notice, "choices": choices, "show_hints": true}
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_spec:2032")
	if ValleyHuntingLaw.of(lv) != null:
		ValleyHuntingLaw.of(lv).on_spec(lv, id, spec)        # cloud WE: the law of the ground, the licence, the forester
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_spec:2034")
	return spec


func _raids_word(id: String, ns: Dictionary, day: int) -> String:
	var zzt := Time.get_ticks_usec()
	var w: Dictionary = _nwords(id)["w"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _raids_word:2039")
	if wn.is_cleared(ns):
		return String(w.get("raids_none", ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _raids_word:2041")
	if int(ns.get("paused_until", -1)) > day:
		return String(w.get("raids_paused", ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _raids_word:2043")
	return String(w.get("raids_on", ""))


func _yield_words(goods: Array) -> String:
	var zzt := Time.get_ticks_usec()
	if goods.is_empty():
		return "nothing worth carrying home"
	zzt = LoadTrace.zz(zzt, "valley_places.gd _yield_words:2049")
	var parts: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _yield_words:2050")
	for g: Dictionary in goods:
		parts.append(wp.item_name(String(g["id"])) if int(g.get("count", 1)) <= 1 else "%d x %s" % [int(g["count"]), wp.item_name(String(g["id"]))])
	zzt = LoadTrace.zz(zzt, "valley_places.gd _yield_words:2052")
	return ", ".join(parts)


## What the hero brings home of `goods` under New Journey's rule on gathering; what comes to nothing is left out.
func _brought_home(lv: Node, goods: Array, key: int, day: int, n: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd _brought_home:2058")
	for i in goods.size():
		var g: Dictionary = goods[i]
		g["count"] = JourneyWilds.gathered(_session(lv), int(g.get("count", 1)), RealmRng.draw_f01(_seed(lv), key + i, STREAM_HUNT, day, 16384 + n))
		if int(g["count"]) > 0:
			out.append(g)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _brought_home:2063")
	return out


func _ground_choice(lv: Node, id: String, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ground_choice:2068")
	var st := store(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ground_choice:2069")
	var slot_st := st.slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ground_choice:2070")
	var ns := nest_state(lv, id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ground_choice:2071")
	var nw := _nwords(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ground_choice:2072")
	var w: Dictionary = nw["w"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ground_choice:2073")
	var vars: Dictionary = nw["vars"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ground_choice:2074")
	var day := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ground_choice:2075")
	var h := hour(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ground_choice:2076")
	var key := RealmRng.hash_string(id) & 0x7FFFFFFF
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ground_choice:2077")
	var out := {"ok": true, "choice": choice_id, "id": id, "taken": 0, "goods": []}
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ground_choice:2078")
	if hunt.body_of(id) != "":
		if choice_id == "track":
			return hunt.read_sign(lv, id)
		if choice_id == "stalk":                      # never offered: the beasts are out there
			out["ok"] = false
			return out
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ground_choice:2084")
	match choice_id:
		"stalk":
			var hunts: Dictionary = slot_st["hunts"]
			var hd: Array = hunts.get(id, [-1, 0])
			var n_today := int(hd[1]) if int(hd[0]) == day else 0
			if n_today >= int(wn.model.get("hunts_per_day", 2)):
				out["ok"] = false
				out["text"] = String(w.get("stalk_spent", ""))
				return out
			hunts[id] = [day, n_today + 1]
			var p := wn.stalk_chance(id, ns, h, int((slot_st["tracked"] as Dictionary).get(id, -1)) == day)
			if has_boon_kind(lv, "luck"):
				p = minf(0.95, p + LUCK_STALK)
			out["chance"] = p
			if RealmRng.draw_f01(_seed(lv), key, STREAM_HUNT, day, slot * 64 + n_today) < p and wn.take(id, ns, 1) == 1:
				var goods := _brought_home(lv, (wn.rec(id).get("yield", []) as Array).duplicate(true), key, day, slot * 64 + n_today)
				give(lv, goods)
				out["taken"] = 1
				out["goods"] = goods
				out["text"] = WildPlaces.fill(String(w.get("stalk_ok", "")), {"yield": _yield_words(goods)})
				if ValleyHuntingLaw.of(lv) != null and ValleyHuntingLaw.kept(id):
					out["law"] = ValleyHuntingLaw.of(lv).on_kill(lv, slot, id, (lv.get(&"player_actor") as Node3D).global_position)   # cloud WE
					out["text"] = String(out["text"]) + " " + ValleyHuntingLaw.of(lv).last_line
				else:
					out["text"] = (String(out["text"]) + " " + RealmLawLife.took_game(lv, slot)).strip_edges()      # the realm's forest law, where nobody keeps the ground
				if float(ns.get("n", 0.0)) <= wn.floor_of(id) + 0.5:
					_rumour(lv, "wild_ground:%s:thin:%d" % [id, day], WildPlaces.fill(String(w.get("hunted_rumour", "")), vars))
			else:
				out["text"] = String(w.get("stalk_miss", ""))
		"track":
			(slot_st["tracked"] as Dictionary)[id] = day
			var tv := vars.duplicate()
			tv["band"] = WildPlaces.cap(wn.band_word(id, ns))
			tv["season"] = String((w.get("season", {}) as Dictionary).get(wn.season_at(day), ""))
			out["text"] = WildPlaces.fill(String(w.get("track_line", "")), tv)
		"snares":
			var sn: Dictionary = slot_st["snares"]
			var set_day := int(sn.get(id, -1))
			if set_day < 0:
				sn[id] = day
				out["text"] = String(w.get("snare_set_ok", ""))
			elif set_day >= day:
				out["text"] = String(w.get("snare_take_early", ""))
			else:
				sn.erase(id)
				var caught := wn.take(id, ns, wn.snare_catch(id, ns, RealmRng.draw_f01(_seed(lv), key, STREAM_HUNT, day, 4096 + slot)))
				if caught > 0:
					var goods: Array = []
					for g: Dictionary in (wn.rec(id).get("yield", []) as Array):
						goods.append({"id": String(g["id"]), "count": int(g.get("count", 1)) * caught})
					goods = _brought_home(lv, goods, key, day, 8192 + slot)
					give(lv, goods)
					out["taken"] = caught
					out["goods"] = goods
					out["text"] = (WildPlaces.fill(String(w.get("snare_take_ok", "")), {"yield": _yield_words(goods)}) + " " + RealmLawLife.took_game(lv, slot)).strip_edges()
				else:
					out["text"] = String(w.get("snare_take_none", ""))
		_:
			out["leave"] = true
	zzt = LoadTrace.zz(zzt, "valley_places.gd _ground_choice:2143")
	return out


func _nest_choice(lv: Node, id: String, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ns := nest_state(lv, id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_choice:2148")
	var nw := _nwords(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_choice:2149")
	var w: Dictionary = nw["w"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_choice:2150")
	var vars: Dictionary = nw["vars"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_choice:2151")
	var day := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_choice:2152")
	var r := wn.rec(id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_choice:2153")
	var out := {"ok": true, "choice": choice_id, "id": id, "killed": 0}
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_choice:2154")
	var tracked: Dictionary = store(lv).slot(_slot(lv))["tracked"]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_choice:2155")
	var ready := int(tracked.get(id, -1)) == day           # watched from cover today: you know where they lie
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_choice:2156")
	match choice_id:
		"scout":
			tracked[id] = day
			var tv := vars.duplicate()
			var stages: Array = w.get("stage", [])
			tv["stage"] = WildPlaces.cap(String(stages[clampi(wn.stage_of(id, ns), 0, stages.size() - 1)])) if not wn.is_cleared(ns) else WildPlaces.cap(String(w.get("raids_none", "")))
			tv["season"] = String((w.get("season", {}) as Dictionary).get(wn.season_at(day), ""))
			tv["raids"] = _raids_word(id, ns, day)
			out["text"] = WildPlaces.fill(String(w.get("scout_line", "")), tv)
			var find: Dictionary = r.get("find", {})       # what they dragged in or shed: once in find.days
			if not find.is_empty() and int(ns.get("found_until", -1)) <= day:
				ns["found_until"] = day + int(find.get("days", 6))
				_leave_goods(lv, find, out)
		"fight":
			if wn.is_cleared(ns):
				out["text"] = String(w.get("fight_empty", ""))
			elif String(r.get("fight", "card")) == "live_pack" and _wake_pack(lv):
				ns["paused_until"] = -1                    # he went in after them: they are not lying low any more
				out["text"] = String(w.get("fight_live", ""))
				out["live"] = true
				out["close"] = true
				_toast(lv, String(out["text"]))
			elif dens.rouse(id):                           # they stand there: he goes in after them himself
				out["text"] = WildPlaces.fill(String(w.get("fight_live_den", "")), vars)
				out["live"] = true
				out["close"] = true
				_toast(lv, String(out["text"]))
			else:
				var frac := float(ns.get("n", 0.0)) / maxf(1.0, float(r.get("capacity", 1)))
				var killed := wn.take(id, ns, mini(2, int(ceil(float(ns.get("n", 0.0))))))
				if killed == 0:                                # less than one whole beast on the books is still the last one
					killed = 1
					ns["n"] = 0.0
				_heal(lv, -(0.15 + 0.25 * frac) * (SCOUTED_HURT if ready else 1.0) * felt(lv, _slot(lv), "awe"))
				out["killed"] = killed
				var goods: Array = []
				for g: Dictionary in (r.get("loot", []) as Array):
					goods.append({"id": String(g["id"]), "count": int(g.get("count", 1)) * killed})
				if killed > 0:
					give(lv, goods)
				var tv := vars.duplicate()
				tv["killed"] = killed
				tv["beasts_or_beast"] = String(vars["beast"]) if killed == 1 else String(vars["beasts"])
				out["text"] = WildPlaces.fill(String(w.get("fight_card", "")), tv)
				if wn.is_cleared(ns) or float(ns.get("n", 0.0)) < 1.0:
					clear_nest(lv, id)
					out["text"] = String(out["text"]) + " " + String(w.get("fight_clear", ""))
					out["cleared"] = true
		"drive":
			var frac := float(ns.get("n", 0.0)) / maxf(1.0, float(r.get("capacity", 1)))
			var season := wn.season_at(day)
			if wn.is_cleared(ns):
				out["text"] = String(w.get("fight_empty", ""))
			elif int(ns.get("paused_until", -1)) > day:
				out["text"] = String(w.get("drive_gone", ""))
				out["ok"] = false
			elif frac >= (0.95 if ready else 0.85) or (season == "winter" and frac >= (0.7 if ready else 0.6)):
				out["text"] = String(w.get("drive_fail", ""))
				out["ok"] = false
				_heal(lv, -DRIVE_FAIL_HURT)
			else:
				wn.pause(ns, day + DRIVE_PAUSE_DAYS)
				dens.drive(self, id)
				out["text"] = WildPlaces.fill(String(w.get("drive_ok", "")), {"days": DRIVE_PAUSE_DAYS})
				_leave_goods(lv, r.get("left", {}), out)
				_calm_pack(lv)
		_:
			out["leave"] = true
	zzt = LoadTrace.zz(zzt, "valley_places.gd _nest_choice:2224")
	return out


## Goods, coppers and the words of a nest's `find` or `left` record, into the slot's pack and purse and the outcome.
func _leave_goods(lv: Node, rec: Dictionary, out: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if rec.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _leave_goods:2231")
	var goods: Array = (rec.get("goods", []) as Array).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _leave_goods:2232")
	if not goods.is_empty():
		give(lv, goods)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _leave_goods:2234")
	_pay(lv, int(rec.get("pay_cp", 0)))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _leave_goods:2235")
	out["goods"] = goods
	zzt = LoadTrace.zz(zzt, "valley_places.gd _leave_goods:2236")
	out["pay_cp"] = int(rec.get("pay_cp", 0))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _leave_goods:2237")
	out["text"] = (String(out["text"]) + " " + String(rec.get("text", ""))).strip_edges()


## A driven-off pack lies low: the valley's own wolves break off and do not start on anyone who walks by until the
## pause is over (they still answer a blow); nor while a great story's meeting stands open beside the den (ValleyStories.keeps_peace). Read from the den's state every tick, so a save and a load keep it.
func _calm_pack(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var ce: Object = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_places.gd _calm_pack:2244")
	if ce == null or not ce.has_method(&"set_wolves_lie_low"):
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _calm_pack:2246")
	for id: String in wn.ids:
		if String(wn.rec(id).get("fight", "")) == "live_pack":
			ce.call(&"set_wolves_lie_low", int(nest_state(lv, id).get("paused_until", -1)) > today(lv) or is_zero_approx(wn.rule("keep"))
				or ValleyStories.keeps_peace(lv, pos_of(lv, id)))
			if ce.has_method(&"set_wolves_wary"):
				ce.call(&"set_wolves_wary", _rests_now(lv), _lure_of(lv))


## By day a wood's pack starts on nobody where the world is not a wild one, the den is not strong and it is not winter: it answers a
## blow, and hunts from dusk (the lead's yes of 25 December: the same three wolves met him on the second morning in every world).
static func pack_rests(h: float, wild: int, den: int, strong: int, season: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return h >= PROWL_TO + 1.0 and h < PROWL_FROM - 1.0 and wild <= 1 and den < strong and season != "winter"


## What draws a wolf nearer: he limps or bleeds, he runs, he has raw meat on him.
func _lure_of(lv: Node) -> float:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _lure_of:2263")
	var a := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_places.gd _lure_of:2264")
	if s == null or s.surfaces == null or a == null or not bool(s.surfaces.call(&"has_player", _slot(lv))):
		return 0.0
	zzt = LoadTrace.zz(zzt, "valley_places.gd _lure_of:2266")
	var st: Dictionary = s.surfaces.call(&"player_state", _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _lure_of:2267")
	var v: Variant = a.get(&"velocity")
	zzt = LoadTrace.zz(zzt, "valley_places.gd _lure_of:2268")
	var runs := v is Vector3 and Vector2((v as Vector3).x, (v as Vector3).z).length() > 4.6
	zzt = LoadTrace.zz(zzt, "valley_places.gd _lure_of:2269")
	return clampf((1.0 if int(st.get("hp", 100)) < 45 else 0.0) + (0.6 if runs else 0.0) + (0.6 if int(s.surfaces.call(&"goods_of", _slot(lv), &"meat_fish")) > 0 else 0.0), 0.0, 1.0)


var _rests := ["", false]


## Asked twice a second, read from the history twice an hour.
func _rests_now(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var k := "%d:%d:%d" % [_session(lv).get_instance_id(), today(lv), int(hour(lv) * 2.0)]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _rests_now:2278")
	if String(_rests[0]) != k:
		_rests = [k, pack_rests(hour(lv), _wild_level(lv), int(history_den(lv).get("beasts", 0)), int(wn.model.get("prowl_beasts", 10)), season_now(lv))]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _rests_now:2280")
	return bool(_rests[1])


var _wild_of := [0, 1]


## How wild this world's rules make it (TownWorld.levels: 1 is the usual).
func _wild_level(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _wild_level:2289")
	if s != null and int(_wild_of[0]) != s.get_instance_id():
		_wild_of = [s.get_instance_id(), int(TownWorld.levels(JourneyKnobsT.overrides_of(s)).get("wild", 1))]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _wild_level:2291")
	return int(_wild_of[1])


## Clears a nest: its beasts gone, its raids stopped, and LairSim's lair of the same den cleared too. The nest that is the
## town's den in the history (wild_nests.json `history`) is emptied there as well when a player did it.
func clear_nest(lv: Node, id: String, by_player := true) -> void:
	var zzt := Time.get_ticks_usec()
	var ns := nest_state(lv, id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd clear_nest:2298")
	var day := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd clear_nest:2299")
	wn.clear(id, ns, day)
	zzt = LoadTrace.zz(zzt, "valley_places.gd clear_nest:2300")
	var st := store(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd clear_nest:2301")
	st.add_log(day, "cleared", id, String((wn.rec(id).get("words", {}) as Dictionary).get("name", id)))
	zzt = LoadTrace.zz(zzt, "valley_places.gd clear_nest:2302")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd clear_nest:2303")
	var ref := int(wn.rec(id).get("lair_ref", 0))
	zzt = LoadTrace.zz(zzt, "valley_places.gd clear_nest:2304")
	if s != null and ref != 0:
		var ls := s.ensure_lair_sim(_slot(lv))
		if ls != null and ls.lairs_by_id.has(ref) and not bool((ls.lairs_by_id[ref] as Dictionary).get("cleared", false)):
			ls.clear_lair(ref, _slot(lv), 0, by_player and not bool(wn.rec(id).get("history", false)))
	zzt = LoadTrace.zz(zzt, "valley_places.gd clear_nest:2308")
	if s != null and bool(wn.rec(id).get("history", false)) and s.deeds != null and by_player:
		ns["history_den"] = ""                          # his own work: no news to him that it is empty
		s.deeds.den_cleared(_slot(lv))


## The wolf den's fight: the valley's own pack (ValleyCombatEncounters) wakes and comes for the player.
func _wake_pack(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var ce: Object = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_places.gd _wake_pack:2316")
	if ce == null or not ce.has_method(&"get_target_status") or not ce.has_method(&"_alert_wolf_pack"):
		return false
	zzt = LoadTrace.zz(zzt, "valley_places.gd _wake_pack:2318")
	var any := false
	zzt = LoadTrace.zz(zzt, "valley_places.gd _wake_pack:2319")
	for wid: String in WOLF_IDS:
		if bool((ce.call(&"get_target_status", wid) as Dictionary).get("alive", false)):
			any = true
	zzt = LoadTrace.zz(zzt, "valley_places.gd _wake_pack:2322")
	if any:
		ce.call(&"_alert_wolf_pack", "")
	zzt = LoadTrace.zz(zzt, "valley_places.gd _wake_pack:2324")
	return any


const PROWL_FROM := 20.5         # the dark (one idea of dark: 20:30 to 05:00)
const PROWL_TO := 5.0
var _prowl_key := ""


## Where the den's pack hunts tonight: Vector3.INF = at home. By night, when the town's den is strong in the history
## (`prowl_beasts` or more), it comes down to one of the roads outside the town, another one each night (cloud PR: a road
## in a Dark Age is a danger of its own; where no strong den lives the wolves stay in their wood).
func prowl_spot(lv: Node) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var h := hour(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2337")
	if h >= PROWL_TO and h < PROWL_FROM:
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2339")
	var id := ""
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2340")
	for n: String in wn.ids:
		if bool(wn.rec(n).get("history", false)):
			id = n
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2343")
	if id == "":
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2345")
	var ns := nest_state(lv, id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2346")
	var w := _world(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2347")
	if w == null or wn.is_cleared(ns) or int(ns.get("paused_until", -1)) > today(lv) or int(history_den(lv).get("beasts", 0)) < int(wn.model.get("prowl_beasts", 10)):
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2349")
	var den := pos_of(lv, id)
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2350")
	var band: Array = wn.model.get("prowl_m", [75.0, 130.0])
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2351")
	var at: Array[Vector2] = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2352")
	var lines: Dictionary = w.get_road_splines()
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2353")
	var names: Array = lines.keys()
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2354")
	names.sort()
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2355")
	for r: Variant in names:
		for p_v: Variant in lines[r]:
			var q := Vector2(p_v.x, p_v.y) if p_v is Vector2 else Vector2((p_v as Vector3).x, (p_v as Vector3).z)
			var d := q.length()
			if d >= float(band[0]) and d <= float(band[1]) and q.distance_to(Vector2(den.x, den.z)) >= 50.0 and w.river_edge_at(q.x, q.y) > 4.0:
				at.append(q)
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2361")
	if at.is_empty():
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2363")
	var night := today(lv) - (1 if h < PROWL_TO else 0)          # one night is one hunt, also after midnight
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2364")
	var s := at[RealmRng.draw_int_range(_seed(lv), RealmRng.hash_string(id) & 0x7FFFFFFF, STREAM_HUNT, night, 9001, 0, at.size() - 1)]
	zzt = LoadTrace.zz(zzt, "valley_places.gd prowl_spot:2365")
	return Vector3(s.x, w.ground_y_at(s.x, s.y), s.y)


func _send_pack(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var ce: Object = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_places.gd _send_pack:2370")
	if ce == null or not ce.has_method(&"set_wolf_prowl"):
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _send_pack:2372")
	var key := "%d:%d:%d" % [ce.get_instance_id(), today(lv), int(hour(lv) * 2.0)]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _send_pack:2373")
	if key == _prowl_key:
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _send_pack:2375")
	var to := prowl_spot(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _send_pack:2376")
	if not bool(ce.call(&"set_wolf_prowl", to)):
		return                                          # in a fight: asked again at the next tick
	zzt = LoadTrace.zz(zzt, "valley_places.gd _send_pack:2378")
	_prowl_key = key
	zzt = LoadTrace.zz(zzt, "valley_places.gd _send_pack:2379")
	if to.is_finite():
		_rumour(lv, "wild_nest:prowl:%d" % (today(lv) / 5), String(wn.words().get("prowl", "")))


## Each of the pack's wolves that dies is one fewer in the den; the den's last makes it cleared.
func _watch_wolves(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var ce: Object = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_places.gd _watch_wolves:2386")
	if ce == null or not ce.has_method(&"get_target_status"):
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _watch_wolves:2388")
	var den := ""
	zzt = LoadTrace.zz(zzt, "valley_places.gd _watch_wolves:2389")
	for id: String in wn.ids:
		if String(wn.rec(id).get("fight", "")) == "live_pack":
			den = id
	zzt = LoadTrace.zz(zzt, "valley_places.gd _watch_wolves:2392")
	if den == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _watch_wolves:2394")
	for wid: String in WOLF_IDS:
		var stt: Dictionary = ce.call(&"get_target_status", wid)
		if stt.is_empty():
			continue
		var alive := bool(stt.get("alive", false))
		if bool(_wolf_alive.get(wid, alive)) and not alive:
			var ns := nest_state(lv, den)
			if not wn.is_cleared(ns):
				wn.take(den, ns, 1)
				if float(ns.get("n", 0.0)) < 0.5:
					clear_nest(lv, den)
		_wolf_alive[wid] = alive


# ------------------------------------------------------------------ the roads (the "wild" director's draws)

func encounter_hooks(lv: Node, pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	ensure_plan(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd encounter_hooks:2412")
	live_to_today(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd encounter_hooks:2413")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_places.gd encounter_hooks:2414")
	var day := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd encounter_hooks:2415")
	var h := hour(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd encounter_hooks:2416")
	var radius := float(wn.model.get("hook_radius_m", 140.0))
	zzt = LoadTrace.zz(zzt, "valley_places.gd encounter_hooks:2417")
	var st := store(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd encounter_hooks:2418")
	if st == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_places.gd encounter_hooks:2420")
	var wf := world_facts(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd encounter_hooks:2421")
	var mult := (WARD_MULT if has_boon_kind(lv, "ward") else 1.0) * (OMEN_MULT if has_boon_kind(lv, "omen") else 1.0)
	zzt = LoadTrace.zz(zzt, "valley_places.gd encounter_hooks:2422")
	if not is_equal_approx(mult, 1.0):                  # a boon on the slot: the director scales these kinds
		for k: String in HOSTILE_KINDS:
			out.append({"kind": k, "mult": mult, "weight": 0.0, "source": PROVIDER, "ref": "boon"})
	zzt = LoadTrace.zz(zzt, "valley_places.gd encounter_hooks:2425")
	out.append_array(memory.hooks(lv, self, pos, radius))
	zzt = LoadTrace.zz(zzt, "valley_places.gd encounter_hooks:2426")
	for n: Dictionary in nest_list:
		var at: Vector3 = n["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() > radius or String(n["kind"]) != "nest":
			continue
		var id := String(n["id"])
		var pr := wn.pressure(id, nest_state(lv, id), day, h)
		if pr >= float(wn.model.get("swollen_at", 0.6)) * 0.5:
			var rw: Dictionary = wn.rec(id).get("words", {})
			out.append({"kind": "beast_on_kill", "weight": clampf(pr * 2.0, 0.0, 3.0), "source": PROVIDER, "ref": id,
				"facts": {"species": String(wn.rec(id).get("species", "")), "beasts": String(rw.get("beasts", "")), "den": String(rw.get("name", ""))}})
	zzt = LoadTrace.zz(zzt, "valley_places.gd encounter_hooks:2436")
	for tr: Dictionary in traces_near(lv, pos):          # a cold camp read: those who camped there are about
		out.append({"kind": String(tr["kind"]), "weight": float(acts.get("trace_weight", 1.4)), "source": PROVIDER, "ref": String(tr["key"]),
			"facts": {"place": String((wp.places.get(NAT_POI + "camp_ashes", {}) as Dictionary).get("title", ""))}})
	zzt = LoadTrace.zz(zzt, "valley_places.gd encounter_hooks:2439")
	for p: Dictionary in plan_list:
		var at: Vector3 = p["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() > radius:
			continue
		var poi := String(p["poi"])
		var states := wp.states_of(poi, st.place(String(p["id"])), day, h, _state_facts(lv, p, wf))
		var title := String((wp.places.get(poi, {}) as Dictionary).get("title", poi))
		var t := String((wp.places.get(poi, {}) as Dictionary).get("template", ""))
		if "fresh" in states:
			out.append({"kind": "looters", "weight": 1.5, "source": PROVIDER, "ref": String(p["id"]), "facts": {"place": title}})
		if t == "shrine" or poi == "standing_stones":
			out.append({"kind": "pilgrims", "weight": 1.2 if "tended" in states else 0.6, "source": PROVIDER, "ref": String(p["id"]), "facts": {"place": title}})
		if "occupied" in states:
			out.append({"kind": "highwaymen", "weight": 1.0, "source": PROVIDER, "ref": String(p["id"]), "facts": {"place": title}})
		if t == "haunt" and "night" in states and not ("laid" in states):
			out.append({"kind": "cultists" if poi == "sacrificial_altar" else "ghost", "weight": 0.8, "source": PROVIDER, "ref": String(p["id"]), "facts": {"place": title}})
	zzt = LoadTrace.zz(zzt, "valley_places.gd encounter_hooks:2455")
	return out


func on_encounter_outcome(lv: Node, hook: Dictionary, choice: String, outcome: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var st := store(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_encounter_outcome:2460")
	if st == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_encounter_outcome:2462")
	var ref := String(hook.get("ref", ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_encounter_outcome:2463")
	var day := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_encounter_outcome:2464")
	if ref.begins_with("trace|"):                       # met those whose camp you read: the trace is spent
		(st.slot(_slot(lv))["used"] as Dictionary).erase(ref)
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd on_encounter_outcome:2467")
	match String(hook.get("kind", "")):
		"beast_on_kill":
			if choice == "fight" and not wn.rec(ref).is_empty():
				var ns := nest_state(lv, ref)
				var k := maxi(1, int(outcome.get("killed", 1))) if bool(outcome.get("won", true)) else 0
				if k > 0:
					wn.take(ref, ns, k)
				if k > 0 and not wn.is_cleared(ns) and float(ns.get("n", 0.0)) < 1.0:
					clear_nest(lv, ref)
		"looters", "highwaymen":
			if choice in ["fight", "rob"] and bool(outcome.get("won", true)):
				var pst := st.place(ref)
				pst["cleared_until"] = maxi(int(pst.get("cleared_until", -1)), day + int(wp.rules.get("looters_return_days", 6)))
		"pilgrims":
			if choice in ["help", "talk", "join"]:
				var pst := st.place(ref)
				pst["tended_until"] = maxi(int(pst.get("tended_until", -1)), day + 3)
		"ghost", "cultists":
			if choice in ["help", "pay"]:
				var pst := st.place(ref)
				pst["laid_until"] = maxi(int(pst.get("laid_until", -1)), day + 10)


# ------------------------------------------------------------------ what stands at a place (visuals on only)

## The model a place shows is data: wild_places.json valley.props (by the place's id, else by its template).
func _build_markers(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var w0 := _world(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _build_markers:2495")
	var key := [lv.get_instance_id(), w0.get_instance_id() if w0 != null else 0, w0 != null and bool(w0.build_visuals_enabled) and StandIns.shown(),
		plan_list.map(func(p: Dictionary) -> Array: return [p["id"], p["poi"], p["pos"], p.get("anchor", false)]), nest_list.map(func(n: Dictionary) -> Array: return [n["id"], n["kind"], n["pos"], is_instance_valid(bodies) and bodies.rows.has(String(n["id"]))])]
	zzt = LoadTrace.zz(zzt, "valley_places.gd _build_markers:2497")
	if key == _markers_key and (_markers == null or is_instance_valid(_markers)):
		return                                            # a new day, and all stands where it stood
	zzt = LoadTrace.zz(zzt, "valley_places.gd _build_markers:2499")
	_markers_key = key
	zzt = LoadTrace.zz(zzt, "valley_places.gd _build_markers:2500")
	if _markers != null and is_instance_valid(_markers):
		_markers.queue_free()
		_markers = null
	zzt = LoadTrace.zz(zzt, "valley_places.gd _build_markers:2503")
	var w := _world(lv)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _build_markers:2504")
	if w == null or not w.build_visuals_enabled or not StandIns.shown():
		return
	zzt = LoadTrace.zz(zzt, "valley_places.gd _build_markers:2506")
	_day_people.clear()
	zzt = LoadTrace.zz(zzt, "valley_places.gd _build_markers:2507")
	var si := StandIns.make(lv, "WildPlaceMarkers")
	zzt = LoadTrace.zz(zzt, "valley_places.gd _build_markers:2508")
	_markers = si
	zzt = LoadTrace.zz(zzt, "valley_places.gd _build_markers:2509")
	var props: Dictionary = wp.valley.get("props", {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _build_markers:2510")
	var by_id: Dictionary = props.get("places", {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _build_markers:2511")
	var by_tpl: Dictionary = props.get("templates", {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _build_markers:2512")
	var by_nest: Dictionary = props.get("nests", {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _build_markers:2513")
	var plain := String(by_tpl.get("wonder", ""))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _build_markers:2514")
	for p: Dictionary in plan_list:
		if bool(p.get("anchor", false)) or String(p["poi"]).begins_with("site:") or String(p["poi"]).begins_with(ValleyMemory.POI) or ScenicStand.seen_m(String(p["poi"])) > 0.0 or PoiBody.stands(p):     # these stand already
			continue
		var poi := String(p["poi"])
		var tpl := String((wp.places.get(poi, {}) as Dictionary).get("template", ""))
		_stand_prop(si, w, String(by_id.get(poi, by_tpl.get(tpl, plain))), p["pos"])
		var who: Dictionary = (props.get("people", {}) as Dictionary).get(poi, (props.get("people", {}) as Dictionary).get(tpl, {}))
		if not who.is_empty():                                # the one the card says is there, by day
			var at: Vector3 = p["pos"]
			var f := StandIns.yaw_to(at, Vector3.ZERO)
			var beside := StandIns.low_ground(w, at + Vector3(cos(f), 0.0, -sin(f)) * 1.3)
			si.person("at_" + String(p["id"]), who.get("look", {}), beside, f, &"idle_look", StringName(String(who.get("holds", ""))))
			_day_people.append("at_" + String(p["id"]))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _build_markers:2527")
	for n: Dictionary in nest_list:
		if is_instance_valid(bodies) and bodies.rows.has(String(n["id"])):
			continue
		_stand_prop(si, w, String(by_nest.get(String(n["id"]), wn.rec(String(n["id"])).get("prop", by_tpl.get(String(n["kind"]), plain)))), n["pos"])


var _markers_key: Array = []


## The way a big model faces so that it stands on the side of the point with the fewest trees through it and the most
## level ground; the side away from the town where nothing tells them apart.
func _clear_side(w: Object, at: Vector3, face: float, sz: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	var ow: Variant = w.get(&"overworld")
	zzt = LoadTrace.zz(zzt, "valley_places.gd _clear_side:2540")
	var cells: Dictionary = (ow as Object).get(&"_tree_cells") if ow is Object and is_instance_valid(ow) else {}
	zzt = LoadTrace.zz(zzt, "valley_places.gd _clear_side:2541")
	var best := face
	zzt = LoadTrace.zz(zzt, "valley_places.gd _clear_side:2542")
	var best_s := INF
	zzt = LoadTrace.zz(zzt, "valley_places.gd _clear_side:2543")
	for k in 16:
		var f := face + TAU * float((k + 1) / 2) * (1.0 if k % 2 else -1.0) / 16.0
		var fwd := Vector3(sin(f), 0.0, cos(f))
		var side := Vector3(fwd.z, 0.0, -fwd.x)
		var s := 0.05 * float(k)
		var seen := {}
		for ix in 3:
			for iz in 4:                                    # its footprint, and the steps up to it
				var q := at - fwd * (float(iz) / 2.0 * sz.z + 0.5) + side * (float(ix - 1) * sz.x * 0.5) + fwd * 1.5
				var c := Vector2i(int(floor(q.x / 4.0)), int(floor(q.z / 4.0)))
				if cells.has(c) and not seen.has(c):
					seen[c] = true
					s += 1.0
				s += absf(float(w.call(&"ground_y_at", q.x, q.z)) - at.y) * 0.15
		if s < best_s - 0.001:
			best_s = s
			best = f
	zzt = LoadTrace.zz(zzt, "valley_places.gd _clear_side:2560")
	return best


## A big model stands behind the place's own point as seen from the town (the point stays clear to walk up to).
func _stand_prop(si: StandIns, w: Object, model: String, at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var props: Dictionary = wp.valley.get("props", {})
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stand_prop:2566")
	var k := float((props.get("scale", {}) as Dictionary).get(model, 1.0))
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stand_prop:2567")
	var sz := AiVoxelModels.size_m(model) * k
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stand_prop:2568")
	var face := StandIns.yaw_to(at, Vector3.ZERO)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stand_prop:2569")
	if sz.x > 2.2:
		face = _clear_side(w, at, face, sz)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stand_prop:2571")
	var back := Vector3(sin(face), 0.0, cos(face)) * (sz.z * 0.5 + 0.7 if sz.x > 2.2 else 0.0)
	zzt = LoadTrace.zz(zzt, "valley_places.gd _stand_prop:2572")
	si.prop(model, StandIns.low_ground(w, at - back, maxf(sz.x, sz.z) * 0.38), face, not (props.get("open", []) as Array).has(model), k)
