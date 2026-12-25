class_name ValleyFireWind
extends RefCounted
## The wind carries fire from roof to roof (cloud WE, docs/cloud/we/fire.md). Once a second of matter time it asks
## WeatherActs.ember_reach how far and which way sparks fly, and looks from every burning roof of ValleySpellCaster's
## sites at the other buildings a site can be built for. A roof downwind within reach gathers heat for CATCH_S, longer
## at the edge of the reach; at WARN of it the player is told and that building is woken on a worker thread; at the end
## its own thatch takes fire, under the blame of whoever lit the first roof. Water thrown on it (the crew's wetting, the
## player's own) sets the heat back; rain, a turn of the wind or the first fire going out ends it.
##
## What bounds it: ValleySpellCaster.MAX_SITES buildings are matter at once. While both burn, a third gathers no heat.
## Deterministic: the time a roof takes is drawn (RealmRng) from the world's seed, the building and the first fire.

signal warned(row: Dictionary)          # {id, from, to, agent, at (world), source (world)}
signal caught(row: Dictionary)

const EVERY_STEPS := 30
const CATCH_S := Vector2(40.0, 75.0)    # seconds of sparks a dry thatch stands, in a wind that reaches well past it
const WARN := 0.3
const COOL := 2.0                       # with no sparks on it a roof loses heat this many times faster
const CONE := 0.64                      # cosine of half the wedge the sparks spread over (50 degrees)
const ROOF_M := 1.6                     # a fire lower than this over the ground throws no sparks to a roof
const MIN_W := 3.0                      # nor a smaller one (MatterWatch's weight: some 5 burning cells)
const DOUSED_S := 25.0                  # a wetting sets a roof back this long
const BLAZE_S := 120.0                  # a building burnt by a deed, not by matter, glows and throws sparks this long

var heat := {}                          # building id -> {s, need, agent, act, warned, wet}
var blazes: Array[Dictionary] = []      # {id, at, agent, left}: burnt by the town's own deed (the granary's card)
var world_seed := 1
var _k := 0


## A building the town itself burnt (no matter in it): its embers fly for BLAZE_S, under `agent`'s blame.
func note_blaze(site_id: String, at: Vector3, agent: int) -> void:
	var zzt := Time.get_ticks_usec()
	for b in blazes:
		if String(b.id) == site_id:
			return
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd note_blaze:37")
	blazes.append({id = site_id, at = at, agent = agent, act = &"arson.torch", left = BLAZE_S})


## After every matter step of `c`; most of the time it only counts.
func step(c: ValleySpellCaster) -> void:
	var zzt := Time.get_ticks_usec()
	_k += 1
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd step:43")
	if _k < EVERY_STEPS:
		return
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd step:45")
	_k = 0
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd step:46")
	var dt := EVERY_STEPS * ValleySpellCaster.STEP_DT
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd step:47")
	if blazes.is_empty() and heat.is_empty() and not c.sites.any(func(s: ValleyMatterSite) -> bool: return not s.watch.fires.is_empty()):
		return
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd step:49")
	second(c, dt, WeatherActs.ember_reach(c.weather_src) if WeatherActs.thatch_refuses(c.weather_src) == &"" else Vector3.ZERO)


## One second of sparks with `reach` (which way, how far).
func second(c: ValleySpellCaster, dt: float, reach: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var srcs := sources(c)
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd second:55")
	for i in range(blazes.size() - 1, -1, -1):
		blazes[i].left = float(blazes[i].left) - dt
		if float(blazes[i].left) <= 0.0:
			blazes.remove_at(i)
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd second:59")
	var hit := {}
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd second:60")
	if reach.length() > 0.5:
		var full := c.sites.size() >= ValleySpellCaster.MAX_SITES and not c.sites.any(func(s: ValleyMatterSite) -> bool: return s.watch.fires.is_empty())
		for st: Dictionary in c.plan_sites:
			var id := String(st.get("id", ""))
			if String(st.get("kind", "")) != "structure" or not ValleySpellCaster.SITE_TYPES.has(String(st.get("type", ""))):
				continue
			var site := _site(c, id)
			if (site == null and full) or (site != null and not site.watch.fires.is_empty()) or blazes.any(func(b: Dictionary) -> bool: return String(b.id) == id):
				continue
			var best := 0.0
			for s: Dictionary in srcs:
				if String(s.id) == id:
					continue
				var share := sparks_on(st, s.at, reach)
				if share > best:
					best = share
					hit[id] = {st = st, src = s, share = share}
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd second:77")
	for id: String in heat.keys():
		if not hit.has(id):
			var h: Dictionary = heat[id]
			h.s = float(h.s) - dt * COOL
			if float(h.s) <= 0.0:
				heat.erase(id)
				var cooled := _site(c, id)
				if cooled != null:
					cooled.fire.ward = Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd second:86")
	for id: String in hit:
		_gather(c, id, hit[id], dt)


## How well sparks from `from` (world) reach the building `st` with the wind `reach`: 0 out of it, 1 close by.
static func sparks_on(st: Dictionary, from: Vector3, reach: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	var p := Vector2(from.x, from.z)
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd sparks_on:93")
	var to := nearest_on(st, p) - p
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd sparks_on:94")
	var w := Vector2(reach.x, reach.z)
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd sparks_on:95")
	var d := to.length()
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd sparks_on:96")
	if d > w.length() or w.length() < 0.5:
		return 0.0
	# Which way the building lies is asked of its middle: a long roof close by lies downwind though its corner does not.
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd sparks_on:99")
	if (((st["pos"] as Vector2) - p).normalized()).dot(w.normalized()) < CONE:
		return 0.0
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd sparks_on:101")
	return 1.0 - 0.7 * d / w.length()


## The nearest point of a building's lot to `p` (world x, z).
static func nearest_on(st: Dictionary, p: Vector2) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var half: Vector2 = st.get("half", Vector2(3.1, 3.1))
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd nearest_on:107")
	var c: Vector2 = st["pos"]
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd nearest_on:108")
	return Vector2(clampf(p.x, c.x - half.x, c.x + half.x), clampf(p.y, c.y - half.y, c.y + half.y))


## Every burning roof now: {id, at (world), agent, act}.
func sources(c: ValleySpellCaster) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd sources:114")
	for s in c.sites:
		for fid: int in s.watch.fires:
			var f: Dictionary = s.watch.fires[fid]
			if float(f.w) >= MIN_W and (f.pos as Vector3).y >= ROOF_M:
				out.append({id = s.site_id, at = s.to_world(f.pos), agent = int(f.agent), act = f.act, started = int(f.started)})
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd sources:119")
	for b in blazes:
		out.append({id = b.id, at = b.at, agent = b.agent, act = b.act, started = 0})
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd sources:121")
	return out


## The nearest building `st` could be lit from or light with this wind, for the words said beforehand: the ids within
## `reach` of building `id` on its lee side.
static func lee_of(plan_sites: Array, id: String, reach: Vector3) -> PackedStringArray:
	var zzt := Time.get_ticks_usec()
	var out := PackedStringArray()
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd lee_of:128")
	var me := {}
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd lee_of:129")
	for st: Dictionary in plan_sites:
		if String(st.get("id", "")) == id:
			me = st
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd lee_of:132")
	if me.is_empty() or reach.length() < 0.5:
		return out
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd lee_of:134")
	for st: Dictionary in plan_sites:
		if String(st.get("id", "")) == id or not ValleySpellCaster.SITE_TYPES.has(String(st.get("type", ""))) or String(st.get("kind", "")) != "structure":
			continue
		var at := nearest_on(me, st["pos"])
		if sparks_on(st, Vector3(at.x, 0.0, at.y), reach) > 0.0:
			out.append(String(st.id))
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd lee_of:140")
	return out


func _gather(c: ValleySpellCaster, id: String, hit: Dictionary, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var src: Dictionary = hit.src
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd _gather:145")
	if not heat.has(id):
		heat[id] = {s = 0.0, need = need_s(id, src), agent = int(src.agent), act = src.act, warned = false, wet = 0}
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd _gather:147")
	var h: Dictionary = heat[id]
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd _gather:148")
	h.s = float(h.s) + dt * float(hit.share)
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd _gather:149")
	var site := _site(c, id)
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd _gather:150")
	if site != null and site.fire.ward != Vector3.INF and wet_at(site, site.fire.ward):
		site.fire.wettings += 1              # whoever's water it is: a spell's, a bucket's
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd _gather:152")
	if site != null and site.fire.wettings > int(h.wet):
		h.s = maxf(0.0, float(h.s) - DOUSED_S * (site.fire.wettings - int(h.wet)))
		h.wet = site.fire.wettings
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd _gather:155")
	var st: Dictionary = hit.st
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd _gather:156")
	var near := nearest_on(st, Vector2((src.at as Vector3).x, (src.at as Vector3).z))
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd _gather:157")
	var row := {id = id, from = String(src.id), agent = int(h.agent), source = src.at,
		at = Vector3(near.x, (src.at as Vector3).y, near.y)}
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd _gather:159")
	if float(h.s) >= float(h.need) * WARN:
		if not bool(h.warned):
			h.warned = true
			if site != null:
				h.wet = site.fire.wettings
			warned.emit(row)
		if site == null:
			c.wake_plan_site(st)             # on a worker thread; it answers when it is built
		else:
			site.fire.ward = landing(site, row.at)
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd _gather:169")
	if float(h.s) >= float(h.need) and site != null:
		light(site, row.at, int(h.agent), h.act)
		heat.erase(id)
		site.fire.ward = Vector3.INF
		caught.emit(row)


## Whether the roof at a local point is wet: water stands on it, or its thatch has drunk some.
static func wet_at(site: ValleyMatterSite, p: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	if float(site.region.sample_world(p, 0.3)["liquid"]) > 0.02:
		return true
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd wet_at:180")
	var c := site.region.cell_of(p)
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd wet_at:181")
	for d: Vector3i in [Vector3i.ZERO, Vector3i(3, 0, 0), Vector3i(-3, 0, 0), Vector3i(0, 0, 3), Vector3i(0, 0, -3), Vector3i(0, -1, 0)]:
		if site.region.inside_cell(c + d) and float((site.region.sim.probe(c + d) as Dictionary)["soak"]) > 0.2:
			return true
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd wet_at:184")
	return false


## How many seconds of sparks building `id` stands from this first fire.
func need_s(id: String, src: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	return RealmRng.draw_float_range(world_seed, RealmRng.hash_string(id), RealmRng.STREAM_FIRE_SPREAD,
		RealmRng.hash_string(String(src.id)), int(src.get("started", 0)), CATCH_S.x, CATCH_S.y)


## Local point of `site`'s roof nearest the world point `at`, a little in from its edge.
static func landing(site: ValleyMatterSite, at: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var p := site.to_local(at)
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd landing:196")
	p.y = 0.0
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd landing:197")
	for k in 12:                             # from the wall inward until there is a roof overhead
		var c := ValleySiteRain.roof_cell(site.region, p)
		if c.y >= 0:
			var m := String(site.region.sim.get_material_name(site.region.sim.get_cell(c)))
			if site.region.fuel_of[int(site.region.ids.get(m, 0))] > 0.0:
				return site.region.cell_to_world(Vector3(c) + Vector3(0.5, 0.5, 0.5))
		p = p.move_toward(Vector3.ZERO, 0.35)
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd landing:204")
	return Vector3.INF


## Fire in the roof at the world point `at`, blamed on `agent` (0: nobody). `deep` cells under the thatch's face: a
## bolt's fire sits inside, where rain does not reach it. False when there is no roof there that burns.
static func light(site: ValleyMatterSite, at: Vector3, agent: int, act: StringName, deep := 0) -> bool:
	var zzt := Time.get_ticks_usec()
	var p := landing(site, at)
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd light:211")
	if p == Vector3.INF:
		return false
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd light:213")
	var slot := site.region.begin_act(agent, act) if agent != 0 else 0
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd light:214")
	site.lit_tick = site.region.tick
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd light:215")
	site.region.add_heat(slot, p - Vector3(0.0, deep * site.region.voxel_m, 0.0), 3.0, 1200.0)
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd light:216")
	return true


static func _site(c: ValleySpellCaster, id: String) -> ValleyMatterSite:
	var zzt := Time.get_ticks_usec()
	for s in c.sites:
		if s.site_id == id:
			return s
	zzt = LoadTrace.zz(zzt, "valley_fire_wind.gd _site:223")
	return null
