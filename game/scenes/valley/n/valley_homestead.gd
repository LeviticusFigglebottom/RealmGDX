class_name ValleyHomestead
extends Node3D
## Lane N home (docs/cloud/n/reach/home.md): a homestead BUILT from plans on a plot of land the player buys outside
## Belorgard's houses, furnished, slept in, and a small shop run from it, in the walked Living Valley.
##   PLOT     a land agent's table stands on a level, staked plot by a road near town (data/progression/
##            homestead_live.json plot.sites, placed with ValleyGroundedProps' ground rules). Interact: buy the plot
##            from the one purse (plot.price).
##   PLANS    the same table becomes the plan board: 3 plans (cottage, workshop, shopfront), each a
##            HomesteadBusinessSim plan (game/livelihoods/homestead_business.gd) with a bill per stage in the market's
##            own goods (stone, timber, iron), a plan fee and the builders' wage per stage.
##   BUILD    stuff is carried from the pack or sent for at the market (canonical &"buy" at today's price) and
##            stacked on site; the builders are paid stage by stage; on every new day (LivingClock.day_rolled) a paid
##            stage with its stuff on site gets a day of work, and when its days are done the stage's bill goes into
##            the homestead (&"homestead_deliver" through ValleySession.submit_sim_command). Each stage is visible:
##            the house the town's grammar draws for the plan (CottageGrammar.prefab, built on a worker thread),
##            cut at the stage's height; walls and roof are solid. Headless builds the same voxels and bodies, no mesh.
##   HOME     at the finished door: furnish the plan's slots (bed, hearth, chest, workbench, shelves: bought from the
##            joiner, &"homestead_furnish"), sleep in your own bed (ValleySurfaces.rest_at_home, then the living
##            clock runs to morning as the Flagon's rest does).
##   INSIDE   the finished house is walked into (ValleyHouseInside; its rooms and places: HomesteadRooms).
##   SHOP     a workshop or shopfront opens a small shop (&"business_open", stocked by hand): goods from the pack go on
##            the counter (one good makes units_per_good units), the player sets the price within the town's price
##            band (economy.price_band around the town stalls' price for that good), and every day the shop sells
##            (HomesteadBusinessSim.tick_business_day, bounded by the settlement's Chronicle demand and stock, price
##            elasticity, capacity, upkeep) into its till; the player takes the takings (&"business_withdraw").
##   WORLD    residents passing the player remark on the building, the home and the shop's prices against the
##            square's; the day's sales are told and written in the journal.
##   SAVES    ValleyHomesteadSave (TRVL valley_homestead) + the livelihoods (TRVL livelihoods_json).
## Per player slot, no singletons, RealmRng draws only, nouns and lines from data.

const OWN_HOURS := 6                 # cloud SK act: what a stage raised with one's own hands takes of the day
const NODE_NAME := "ValleyHomestead"
const DATA_PATH := "progression/homestead_live.json"
const HOME_ID := "plot_home"
const SHOP_ID := "plot_shop"
const S := 1.0 / 16.0
const TICK_S := 0.25
const REACH_M := 2.6
const MAX_DAYS_PER_ROLL := 14
const SAMPLE_M := 0.5
const FURTHER_M := 55.0                   # a plot with no clear ground about its spot is sought so far off, by a road
const VALLEY_M := 120.0                   # ... and then anywhere
const PAD_M := 0.45                       # the house prefab's pad reaches 8 voxels (0.5 m) under its floor
const GRAMMAR_TYPE := {"plot_cottage": "cottage", "plot_workshop": "longhouse", "plot_shopfront": "townhouse"}

static var _cfg: Dictionary = {}

var host: Node = null
var world: ValleyWorld = null
var visuals := true
## site index -> {pos: Vector3, yaw, xf: Transform3D, table: Vector3, door: Vector3, moved_m, nodes: {...}}
var sites: Dictionary = {}
## slot -> {site, plan, pile {good: n}, paid_stage, work_days, shop} (ValleyHomesteadSave.make_slot shape)
var state: Dictionary = {}
## slot -> {plan, task, pf, stage_shown, ...} the house's voxels for the slot's plan
var houses: Dictionary = {}
var last_toast := ""
var last_prompt := ""
var last_remark := ""
var remarks_said := 0
var last_day_report: Dictionary = {}     # slot -> {sold, revenue, stock, ...} of the last shop day
var days_seen := 0
var last_salvage: Dictionary = {}        # cloud SK: slot -> {good: n} the last stage gave back (engineering.salvage_frac; not saved)
var _seen_load := -1
var _landscape_id := 0
var _accum := 0.0
var _prompt_owned := false
var _card: InteractionCardPresenter = null
var _card_slot := 0
var _card_kind := ""
var _remark_cool: Dictionary = {}
var _clock_ref: WeakRef = null


static func of(p_host: Node) -> ValleyHomestead:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyHomestead:
		return n as ValleyHomestead
	var nb := ValleyHomestead.new()
	nb.name = NODE_NAME
	nb.host = p_host
	p_host.add_child(nb)
	return nb


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_cfg = (raw as Dictionary) if raw is Dictionary else {"plot": {}, "plans": [], "words": {}}
	return _cfg


## A player-facing line from the data's words, `{name}` filled from `args`.
static func word(key: String, args: Dictionary = {}) -> String:
	var v: Variant = (cfg().get("words", {}) as Dictionary).get(key, key)
	if v is Array:
		return String((v as Array)[0]) if not (v as Array).is_empty() else key
	return VoiceWords.fill(String(v), args)


static func lines(key: String) -> Array:
	var v: Variant = (cfg().get("words", {}) as Dictionary).get(key, [])
	return v as Array if v is Array else []


static func plan_def(plan_id: String) -> Dictionary:
	for p: Dictionary in (cfg().get("plans", []) as Array):
		if String(p.get("id", "")) == plan_id:
			return p
	return {}


static func plan_ids() -> Array[String]:
	var out: Array[String] = []
	for p: Dictionary in (cfg().get("plans", []) as Array):
		out.append(String(p.get("id", "")))
	return out


static func plot_price() -> int:
	return int((cfg().get("plot", {}) as Dictionary).get("price", 120))


static func stage_bill(plan_id: String, stage: int) -> Dictionary:
	var pd: Dictionary = HomesteadBusinessSim.HOMESTEAD_PLANS.get(plan_id, {})
	var st: Array = pd.get("stages", [])
	return (st[stage] as Dictionary).duplicate() if stage >= 0 and stage < st.size() else {}


static func stage_count(plan_id: String) -> int:
	return ((HomesteadBusinessSim.HOMESTEAD_PLANS.get(plan_id, {}) as Dictionary).get("stages", []) as Array).size()


static func stage_wage(plan_id: String, stage: int) -> int:
	var l: Array = plan_def(plan_id).get("labour", [])
	return int(l[stage]) if stage >= 0 and stage < l.size() else 0


static func stage_days(plan_id: String, stage: int) -> int:
	var l: Array = plan_def(plan_id).get("days", [])
	return maxi(1, int(l[stage])) if stage >= 0 and stage < l.size() else 1


func _slot() -> int:
	return int(host.get("local_slot")) if host != null else 0


## Cloud SK (engineering): a perk of `slot` (SkillBook.fx); `ident` with no book.
static func eng_fx(session: Object, slot: int, key: String, ident: float) -> float:
	var bk := SkillBook.of(session) if session != null else null
	return bk.fx(slot, key) if bk != null else ident


## The builders' days for a stage: the plan's, x engineering.days_mult (rounded, at least one).
static func build_days(session: Object, slot: int, plan_id: String, stg: int) -> int:
	return maxi(1, roundi(float(stage_days(plan_id, stg)) * eng_fx(session, slot, "engineering.days_mult", 1.0)))


## The builders' wage for a stage: the plan's, x engineering.wage_mult.
static func build_wage(session: Object, slot: int, plan_id: String, stg: int) -> int:
	return roundi(float(stage_wage(plan_id, stg)) * eng_fx(session, slot, "engineering.wage_mult", 1.0))


## What the mason asks for a plan: its fee x engineering.plan_fee_mult.
static func plan_fee(session: Object, slot: int, plan_id: String) -> int:
	return roundi(float(int(plan_def(plan_id).get("fee", 0))) * eng_fx(session, slot, "engineering.plan_fee_mult", 1.0))


## What a furnishing costs: its price x engineering.furnish_mult.
static func furnish_cost(session: Object, slot: int, item: String) -> int:
	return roundi(float(int((HomesteadBusinessSim.FURNISHINGS.get(item, {}) as Dictionary).get("cost_cp", 0))) * eng_fx(session, slot, "engineering.furnish_mult", 1.0))


## Offcuts of a finished stage's `bill` that come back to the pack: floor(n x engineering.salvage_frac) a good.
static func salvage_of(session: Object, slot: int, bill: Dictionary) -> Dictionary:
	var f := eng_fx(session, slot, "engineering.salvage_frac", 0.0)
	var out := {}
	for g: Variant in bill.keys():
		var n := int(floor(float(int(bill[g])) * f))
		if n > 0:
			out[String(g)] = n
	return out


func _session() -> ValleySession:
	var s: Variant = host.get("session") if host != null else null
	return s as ValleySession if s is ValleySession else null


func _actor(slot: int) -> RigActor:
	if host == null or slot != _slot():
		return null
	var a: Variant = host.get("player_actor")
	return a as RigActor if (a is RigActor and is_instance_valid(a)) else null


func _liv() -> LivelihoodsSession:
	var s := _session()
	return s.livelihoods if s != null else null


# ------------------------------------------------------------------ building the place

## Places the local slot's plot (and every slot's that has one), wires the save capture and the day, and puts back
## what the last load restored. Called from ValleyEconomyBinding.after_world_ready (boot, Continue, quick load).
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	if p_world == null or p_world.landscape == null:
		return
	var sess := _session()
	var ad := ValleyHomesteadSave.adapter_of(sess) if sess != null else null
	if ad != null:
		ad.capture_slot = Callable(self, &"capture_slot")
	if p_world != world or p_world.landscape.get_instance_id() != _landscape_id:
		_clear()
		world = p_world
		visuals = p_visuals
		_landscape_id = p_world.landscape.get_instance_id()
	_wire_clock()
	if ad != null and ad.load_seq != _seen_load:
		_seen_load = ad.load_seq
		for s0: Variant in state.keys():
			_drop_house(int(s0))
		state.clear()
		for s_v: Variant in ad.restored.keys():
			apply_restored(int(s_v), ad.take_restored(int(s_v)))
	if here(_slot()):
		var lt := Time.get_ticks_usec()
		_ensure_site(site_of(_slot()))
		LoadTrace.add("homestead.plot", lt)
	for s2: Variant in state.keys():
		_refresh_house(int(s2))


## Whether `slot`'s plot is in the valley now built: a plot not yet bought is offered in every valley; a bought one
## stands only in the valley of the settlement it was bought in (region on: other hamlets have none of it).
func here(slot: int) -> bool:
	if world == null:
		return false
	var st: Dictionary = state.get(slot, {})
	return st.is_empty() or int(st.get("settlement", 0)) == 0 or int(st.get("settlement", 0)) == world.settlement_id


func _clear() -> void:
	_wait_tasks()
	for c in get_children():
		remove_child(c)
		c.free()
	sites.clear()
	houses.clear()
	_card = null


func _wait_tasks() -> void:
	for h_v: Variant in houses.values():
		var t := int((h_v as Dictionary).get("task", -1))
		if t >= 0:
			WorkerThreadPool.wait_for_task_completion(t)
			(h_v as Dictionary)["task"] = -1


## Forgets the slot's house: its task finished, its nodes freed.
func _drop_house(slot: int) -> void:
	var hv: Dictionary = houses.get(slot, {})
	var t := int(hv.get("task", -1))
	if t >= 0:
		WorkerThreadPool.wait_for_task_completion(t)
	for n_v: Variant in (hv.get("nodes", {}) as Dictionary).values():
		if n_v is Node and is_instance_valid(n_v):
			remove_child(n_v as Node)
			(n_v as Node).free()
	houses.erase(slot)


func _exit_tree() -> void:
	var sess := _session()
	var ad := ValleyHomesteadSave.adapter_of(sess) if sess != null else null
	if ad != null:
		ad.capture_slot = Callable()
	_wait_tasks()
	houses.clear()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_clear_prompt()


func _wire_clock() -> void:
	var c: Variant = host.get("living_clock") if host != null else null
	if c is Node and is_instance_valid(c) and (c as Node).has_signal(&"day_rolled"):
		if not (c as Node).is_connected(&"day_rolled", _on_day_rolled):
			(c as Node).connect(&"day_rolled", _on_day_rolled)
		_clock_ref = weakref(c)


## The site a slot's plot stands on: its own when it has bought one, else the slot's (one plot per slot).
func site_of(slot: int) -> int:
	var st: Dictionary = state.get(slot, {})
	if st.has("site"):
		return int(st["site"])
	var n := maxi(1, ((cfg().get("plot", {}) as Dictionary).get("sites", []) as Array).size())
	return posmod(slot, n)


func _ensure_site(i: int) -> Dictionary:
	if sites.has(i):
		return sites[i]
	if world == null:
		return {}
	var pc: Dictionary = cfg().get("plot", {})
	var all: Array = pc.get("sites", [])
	if all.is_empty():
		return {}
	var sd: Dictionary = all[posmod(i, all.size())]
	var wa: Array = sd.get("want", [0.0, 0.0])
	var want := Vector2(float(wa[0]), float(wa[1]))
	var sz_a: Array = pc.get("size", [13.0, 11.0])
	var size := Vector2(float(sz_a[0]), float(sz_a[1]))
	var ta: Array = pc.get("table_at", [0.0, 6.5])
	var table_l := Vector3(float(ta[0]) - size.x * 0.5 + 1.0, 0.0, float(ta[1]))
	var spec := {"face": "road", "road_min": float(pc.get("road_min", 2.0))}
	var gp := ValleyGroundedProps.of(host)
	var fp := Rect2(-size * 0.5, size)
	var rec := {}
	var mine := _owner_of(i)
	if mine >= 0 and (state[mine] as Dictionary).has("at"):       # bought: it lies where his save says
		var k: Array = state[mine]["at"]
		rec = {"at": Vector2(float(k[0]), float(k[2])) / 1000.0, "y": float(k[1]) / 1000.0, "yaw": float(k[3]) / 1000.0}
	elif gp.world == world:
		# by a road first (the table, at the plot's front, within road_max of a road's edge), else anywhere clear
		var by_road := spec.duplicate()
		by_road["road_max"] = float(pc.get("road_max", 9.0))
		var near := float(sd.get("search", 30.0))
		rec = _find_ground(gp, by_road, fp, want, near, table_l)
		if rec.is_empty():
			rec = _find_ground(gp, spec, fp, want, near, table_l)
		if rec.is_empty() and mine >= 0:       # bought before its place was written down: as it was laid then, on the wanted spot, clear or not
			rec = {"at": want, "yaw": 0.0, "y": world.terrain_y_at(want.x, want.y)}
		# Nothing clear there: wider about it, then about the other plots' spots. Never where it is not clear.
		if rec.is_empty():
			rec = _find_ground(gp, by_road, fp, want, FURTHER_M, table_l, near)
		for other: Dictionary in all:
			if rec.is_empty() and other != sd:
				rec = _find_ground(gp, by_road, fp, Vector2(float(other["want"][0]), float(other["want"][1])), FURTHER_M, table_l, 0.0)
		if rec.is_empty():
			rec = _find_ground(gp, spec, fp, want, VALLEY_M, table_l, near)
	if rec.is_empty():
		push_warning("ValleyHomestead: no clear ground for plot %d near %s nor in the whole valley; none is for sale" % [i, want])
		sites[i] = {}
		return {}
	var at: Vector2 = rec["at"]
	var pos := Vector3(at.x, float(rec["y"]), at.y)
	var xf := Transform3D(Basis(Vector3.UP, float(rec["yaw"])), pos)
	var da: Array = pc.get("door_at", [0.0, 3.6])
	var site := {"index": i, "pos": pos, "yaw": float(rec["yaw"]), "xf": xf, "size": size, "moved_m": at.distance_to(want),
		"table": _ground(xf * table_l), "door": _ground(xf * Vector3(float(da[0]), 0.0, float(da[1]))), "nodes": {}}
	sites[i] = site
	if mine >= 0:
		state[mine]["at"] = _place_of(site)
	gp._keep.append(Vector3(at.x, at.y, size.length() * 0.5 + 0.5))   # later props and the make-way keep off it
	_build_table(site)
	return site


## Who has bought the plot of site `i` in the valley now built, or -1.
func _owner_of(i: int) -> int:
	for slot: int in state:
		if not (state[slot] as Dictionary).is_empty() and int(state[slot]["site"]) == i and here(slot):
			return slot
	return -1


## A site's place for the save: [x, y, z in mm, yaw in mrad].
static func _place_of(site: Dictionary) -> Array:
	var p: Vector3 = site["pos"]
	return [roundi(p.x * 1000.0), roundi(p.y * 1000.0), roundi(p.z * 1000.0), roundi(wrapf(float(site["yaw"]), -PI, PI) * 1000.0)]


func _ground(p: Vector3) -> Vector3:
	return Vector3(p.x, world.terrain_y_at(p.x, p.z), p.z)


## ValleyGroundedProps' rule for a footprint of our own: rings outward from `want`, the first level spot wins, else
## the nearest mostly level one. {at, yaw, y} or {}.
func _find_ground(gp: ValleyGroundedProps, spec: Dictionary, fp: Rect2, want: Vector2, reach: float, use_l: Vector3, from := -1.0) -> Dictionary:
	var best := {}
	var by := float(spec["road_max"]) + Vector2(use_l.x, use_l.z).length() + 2.0 if spec.has("road_max") else INF      # further off its front cannot reach
	var grain := SAMPLE_M if from < 0.0 else ValleyGroundedProps.FAR_GRAIN_M
	var n := int(ceil(reach / grain))
	for ring in range(int(ceil(from / grain)) if from >= 0.0 else 0, n + 1):      # within `from` it was looked at before
		var cands: Array[Vector2] = []
		if ring == 0:
			cands.append(want)
		else:
			var steps := ring * 8
			for k in steps:
				var a := TAU * float(k) / float(steps)
				cands.append(want + Vector2(cos(a), sin(a)) * float(ring) * grain)
		for at: Vector2 in cands:
			# Its middle, and for a plot by a road the road's own nearness, are asked before anything is turned or sampled.
			if world.road_edge_at(at.x, at.y) > by or gp._blocked(at, spec) != "":
				continue
			var yaw := gp._yaw_for(spec, at)
			var fit := _fit_plot(gp, spec, fp, at, yaw, use_l)
			if fit.is_empty():
				continue
			if float(fit["slope"]) <= ValleyGroundedProps.STEP_M + 0.001:
				return {"at": at, "yaw": yaw, "y": float(fit["y"])}
			if best.is_empty() or float(fit["slope"]) < float(best["slope"]):
				best = {"at": at, "yaw": yaw, "y": float(fit["y"]), "slope": float(fit["slope"])}
		if not best.is_empty() and ring * grain >= 2.0 + (best["at"] as Vector2).distance_to(want):
			break
	return best


## A plot fits where none of its ground is blocked (ValleyGroundedProps._blocked: roads, water, sites, lots, patrols,
## trees), its front (the table) is within road_max of a road when asked, and the ground rises no more than
## PAD_M under it: the builders level it, the house standing at the highest ground with its pad down to the lowest.
func _fit_plot(gp: ValleyGroundedProps, spec: Dictionary, fp: Rect2, at: Vector2, yaw: float, use_l: Vector3) -> Dictionary:
	if spec.has("road_max"):
		var u := Basis(Vector3.UP, yaw) * use_l
		var re := world.road_edge_at(at.x + u.x, at.y + u.z)
		if re > float(spec["road_max"]) or re < 1.0:
			return {}
	if gp._corner_blocked(spec, fp, at, yaw, PAD_M):
		return {}
	var lo := INF
	var hi := -INF
	var pts := ValleyGroundedProps._samples(fp, at, yaw)
	for first in 11:                                 # far apart first: most that cannot be is seen within a few looks
		for i in range(first, pts.size(), 11):
			var p := pts[i]
			var h := world.terrain_y_at(p.x, p.y)
			lo = minf(lo, h)
			hi = maxf(hi, h)
			if hi - lo > PAD_M or gp._blocked(p, spec) != "":
				return {}
	return {"y": hi, "slope": hi - lo}


## The land agent's table (later the plan board and the counter): a table with the roll on it and a stool, one merged
## mesh, one solid box.
func _build_table(site: Dictionary) -> void:
	var xf: Transform3D = site["xf"]
	var txf := Transform3D(xf.basis, site["table"])
	var tm := AiVoxelModels.model("table")
	var tsz: Array = tm.get("size", [16, 12, 16])
	var to: Array = tm.get("origin", [0, 0, 0])
	var top := float(int(tsz[1]) - int(to[1])) * S
	var parts: Array = [{"model": "table", "xf": Transform3D.IDENTITY},
		{"model": "ledger", "xf": Transform3D(Basis.IDENTITY, Vector3(0.0, top, 0.0))},
		{"model": "stool", "xf": Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.7))}]
	var body := StaticBody3D.new()
	body.name = "HomesteadTableBody_%d" % int(site["index"])
	body.collision_layer = 1
	body.collision_mask = 0
	body.transform = txf
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(0.4, float(tsz[0]) * S), maxf(0.4, top), maxf(0.4, float(tsz[2]) * S))
	cs.shape = box
	cs.position = Vector3(0.0, box.size.y * 0.5, 0.0)
	body.add_child(cs)
	add_child(body)
	(site["nodes"] as Dictionary)["table_body"] = body
	if visuals:
		var me := AiVoxelModels.merged(parts)
		if me != null:
			var mi := MeshInstance3D.new()
			mi.name = "HomesteadTable_%d" % int(site["index"])
			mi.mesh = me
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.transform = txf
			add_child(mi)
			(site["nodes"] as Dictionary)["table"] = mi
		if StandIns.shown():                             # the land agent behind the roll, facing whoever comes
			var agent := StandIns.new()
			agent.name = "LandAgent_%d" % int(site["index"])
			agent.host = host
			add_child(agent)
			var at: Vector3 = txf * Vector3(0.0, 0.0, -1.15)
			var fwd := txf.basis.z
			agent.person("agent", {"role": &"official", "wealth": &"wealthy"}, StandIns.low_ground(world, at), atan2(fwd.x, fwd.z), &"idle_look", &"ledger")
			(site["nodes"] as Dictionary)["agent"] = agent


# ------------------------------------------------------------------ the house in its stages

## The homestead dictionary of `slot` from the sim ({} none).
func home(slot: int) -> Dictionary:
	var liv := _liv()
	if liv == null or not liv.has_slot(slot):
		return {}
	return ((liv.homesteads.state_of(slot).get("homesteads", {}) as Dictionary).get(HOME_ID, {}) as Dictionary)


func business(slot: int) -> Dictionary:
	var liv := _liv()
	if liv == null or not liv.has_slot(slot):
		return {}
	return ((liv.homesteads.state_of(slot).get("businesses", {}) as Dictionary).get(SHOP_ID, {}) as Dictionary)


func stage(slot: int) -> int:
	return int(home(slot).get("stage", -1))


func phase(slot: int) -> String:
	var st: Dictionary = state.get(slot, {})
	if st.is_empty():
		return "sale"
	if String(st.get("plan", "")) == "" or home(slot).is_empty():
		return "plans"
	if not bool(home(slot).get("completed", false)):
		return "building"
	return "home"


## Starts (once per plan) the house's voxels on a worker thread: the town grammar's house for the plan's type,
## seeded by the homestead's own plan seed. The stage cut is applied when it lands (_poll_houses).
func _refresh_house(slot: int) -> void:
	var st: Dictionary = state.get(slot, {})
	var plan_id := String(st.get("plan", ""))
	if plan_id == "" or home(slot).is_empty() or not here(slot):
		return
	var hv: Dictionary = houses.get(slot, {})
	if hv.is_empty() or String(hv.get("plan", "")) != plan_id:
		var bp := CottageGrammar.plan_for({type = String(GRAMMAR_TYPE.get(plan_id, "cottage")), plan_seed = int(home(slot).get("plan_seed", 1))},
			{culture = "hearthfolk", biome = String(world.biome_id) if world != null else "temperate_meadow"})
		if CottageGrammar.plan_refused(bp) != "":
			bp = CottageGrammar.plan_for({type = "cottage", plan_seed = int(home(slot).get("plan_seed", 1))}, {culture = "hearthfolk", biome = "temperate_meadow"})
		# V118: the house is his to furnish (HomesteadRooms: a fixed place a slot, nobody else's furniture)
		bp.interior = {"rooms": HomesteadRooms, "slots": (home(slot).get("furnishings", {}) as Dictionary).keys(), "door_clear": 24,
			"seed": int(home(slot).get("plan_seed", 1))}
		hv = {"plan": plan_id, "out": {}, "stage_shown": -1, "nodes": {}}
		var out: Dictionary = hv["out"]
		hv["task"] = WorkerThreadPool.add_task(func() -> void: _build_house(bp, out), false, "homestead house")
		houses[slot] = hv
	_show_stage(slot)


## On the worker: the house's voxels, and the solid faces of the finished one (its rooms are walked in, V118).
static func _build_house(bp: BuildingPlan, out: Dictionary) -> void:
	var pf := CottageGrammar.prefab(bp)
	var sz: Vector3i = pf["size"]
	out["faces"] = (pf["vol"] as VoxelVolume).build_collision(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, house_off(pf) / S)     # (offsets count in voxels)
	out["pf"] = pf


## Where the house's voxel (0, 0, 0) lies from the plot's middle.
static func house_off(pf: Dictionary) -> Vector3:
	var lo: Vector3i = pf["lo"]
	var hi: Vector3i = pf["hi"]
	return Vector3(-float(lo.x + hi.x + 1) * 0.5, -float(int(pf["y0"])), -float(lo.z + hi.z + 1) * 0.5) * S


## True once the slot's house voxels are built (headless included).
func house_ready(slot: int) -> bool:
	var hv: Dictionary = houses.get(slot, {})
	return not hv.is_empty() and int(hv.get("task", -1)) < 0 and (hv.get("out", {}) as Dictionary).has("pf")


func _poll_houses() -> void:
	for s_v: Variant in houses.keys():
		var hv: Dictionary = houses[s_v]
		var t := int(hv.get("task", -1))
		if t >= 0 and WorkerThreadPool.is_task_completed(t):
			WorkerThreadPool.wait_for_task_completion(t)
			hv["task"] = -1
			_show_stage(int(s_v))


## Waits for the slot's house to be built (tools, tests and a load's first frame).
func finish_house(slot: int) -> void:
	var hv: Dictionary = houses.get(slot, {})
	var t := int(hv.get("task", -1))
	if t >= 0:
		WorkerThreadPool.wait_for_task_completion(t)
		hv["task"] = -1
		_show_stage(slot)


## The height (voxels of the house's own frame) a stage is cut at: the plinth, half the walls, the wall plate, all.
static func cut_y(pf: Dictionary, stage_i: int) -> int:
	var c: CottageBuilder = pf["c"]
	var sz: Vector3i = pf["size"]
	match stage_i:
		0:
			return -1
		1:
			return c.y0 + 6
		2:
			return c.y0 + int((c.wall_top - c.y0) * 0.5)
		3:
			return c.wall_top
	return sz.y - 1


## The slot's house in the stage the sim says: voxels cut at the stage's height (meshed when visuals are on), solid
## walls from the walls stage on, the front door's interact point.
func _show_stage(slot: int) -> void:
	if not house_ready(slot):
		return
	var hv: Dictionary = houses[slot]
	var stg := stage(slot)
	if stg == int(hv.get("stage_shown", -1)):
		return
	var pf: Dictionary = (hv["out"] as Dictionary)["pf"]
	var site: Dictionary = _ensure_site(site_of(slot))
	if site.is_empty():
		return
	for n_v: Variant in (hv["nodes"] as Dictionary).values():
		if n_v is Node and is_instance_valid(n_v):
			remove_child(n_v as Node)
			(n_v as Node).free()
	(hv["nodes"] as Dictionary).clear()
	hv["stage_shown"] = stg
	var c: CottageBuilder = pf["c"]
	var y0 := int(pf["y0"])
	var off := house_off(pf)
	hv["off"] = off
	var xf: Transform3D = site["xf"]
	# the front door (its own bay of the +z wall), a step out
	var leaf: Dictionary = (c.anchors.get(&"home", {}) as Dictionary).get("door", {})
	var door_x := float((leaf["hinge"] as Vector3i).x) + 1.0 + float(leaf["w"]) * 0.5 if not leaf.is_empty() else float(c.x0 + c.x1) * 0.5
	site["door"] = _ground(xf * Vector3(off.x + door_x * S, 0.0, off.z + float(c.z1) * S + 0.9))
	hv["cut_y"] = cut_y(pf, stg)
	if stg >= 3:
		var body := StaticBody3D.new()
		body.name = "HomesteadWalls_%d" % slot
		body.collision_layer = 1
		body.collision_mask = 0
		body.transform = xf
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(float(c.x1 - c.x0 + 1) * S, float(c.wall_top - y0) * S, float(c.z1 - c.z0 + 1) * S)
		cs.shape = box
		if stg >= stage_count(String(hv.get("plan", ""))):       # finished: its rooms stand open (ValleyHouseInside)
			var sh := ConcavePolygonShape3D.new()
			sh.set_faces((hv["out"] as Dictionary)["faces"])
			sh.backface_collision = true
			cs.shape = sh
		else:
			cs.position = off + Vector3(float(c.x0 + c.x1 + 1) * 0.5 * S, float(c.wall_top + y0) * 0.5 * S, float(c.z0 + c.z1 + 1) * 0.5 * S)
		body.add_child(cs)
		add_child(body)
		(hv["nodes"] as Dictionary)["walls"] = body
	if visuals and stg >= 1:
		var me := stage_mesh(slot)
		if me != null:
			var mi := MeshInstance3D.new()
			mi.name = "HomesteadHouse_%d" % slot
			mi.mesh = me
			mi.transform = xf
			var ow: Variant = world.overworld if world != null else null
			if ow != null and (ow as Object).has_method(&"material"):
				for si in me.get_surface_count():
					var gl := me.surface_get_name(si) == "glow" and (ow as Object).has_method(&"glow_material")
					mi.set_surface_override_material(si, (ow as Object).call(&"glow_material") if gl else (ow as Object).call(&"material"))
			add_child(mi)
			(hv["nodes"] as Dictionary)["mesh"] = mi


## The house's mesh as it stands at the shown stage (null before the foundation). Also used by tests in headless.
func stage_mesh(slot: int) -> ArrayMesh:
	if not house_ready(slot):
		return null
	var hv: Dictionary = houses[slot]
	var pf: Dictionary = (hv["out"] as Dictionary)["pf"]
	var cy := int(hv.get("cut_y", -1))
	if cy < 0:
		return null
	var sz: Vector3i = pf["size"]
	var v: VoxelVolume = pf["vol"]
	var cut := v
	if cy < sz.y - 1:
		cut = VoxelVolume.new()
		cut.create(sz)
		(pf["pal"] as VoxelPalette).apply_to(cut)
		cut.set_data(v.get_data())
		cut.fill_box(Vector3i(0, cy + 1, 0), sz - Vector3i.ONE, 0)
	# build_mesh counts its offset in voxels; given metres, the drawn house stood 3 m beside its own walls (V118)
	var m: Variant = cut.build_mesh(Vector2i(0, 0), Vector2i(sz.x, sz.z), S, (hv.get("off", Vector3.ZERO) as Vector3) / S)
	return m as ArrayMesh if m is ArrayMesh else null


# ------------------------------------------------------------------ the purse

func _coin(slot: int) -> int:
	var s := _session()
	return s.surfaces.coin_of(slot) if (s != null and s.surfaces != null and s.surfaces.has_player(slot)) else 0


## Takes `cp` from the one purse (ValleySurfaces, then every mirror and the player's Person). False when short.
func _pay(slot: int, cp: int) -> bool:
	var s := _session()
	if s == null or s.surfaces == null or not s.surfaces.has_player(slot):
		return false
	if s.purse != null:
		s.purse.reconcile(slot)
	if s.surfaces.coin_of(slot) < cp:
		return false
	s.surfaces.credit_coin(slot, -cp)
	_reconcile(slot)
	return true


func _reconcile(slot: int) -> void:
	var s := _session()
	if s == null:
		return
	if s.purse != null:
		s.purse.reconcile(slot)
	var deeds: Variant = s.get(&"deeds")
	if deeds != null and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)


func _goods(slot: int, good: String) -> int:
	var s := _session()
	return s.surfaces.goods_of(slot, StringName(good)) if (s != null and s.surfaces != null) else 0


## What of `good` may go on his counter: all but what he has promised a neighbour (ValleyLand.promised).
func _to_spare(slot: int, good: String) -> int:
	var land := host.get_node_or_null(ValleyLand.NODE_NAME) as ValleyLand if host != null else null
	return maxi(0, _goods(slot, good) - (land.promised(slot, good) if land != null else 0))


func _journal(slot: int, body: String) -> void:
	var s := _session()
	if s != null and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": &"home", "title": word("journal_title"), "body": body})
		s.surfaces.flush()


# ------------------------------------------------------------------ the player's choices

## What the slot's table offers now (card rows {id, text, hint, enabled}).
func table_choices(slot: int) -> Array:
	var out: Array = []
	var have := _coin(slot)
	match phase(slot):
		"sale":
			var price := plot_price()
			out.append({"id": "buy_plot", "text": word("buy_plot", {"price": price}), "enabled": have >= price,
				"hint": word("buy_plot_hint_ok" if have >= price else "buy_plot_hint_short", {"have": have, "price": price})})
		"plans":
			for pid: String in plan_ids():
				var bill := {}
				var wage := 0
				var days := 0
				for i in stage_count(pid):
					for g: Variant in stage_bill(pid, i).keys():
						bill[String(g)] = int(bill.get(String(g), 0)) + int(stage_bill(pid, i)[g])
					wage += build_wage(_session(), slot, pid, i)
					days += build_days(_session(), slot, pid, i)
				var parts: Array[String] = []
				for g2: String in ValleyHomesteadSave.GOODS:
					if bill.has(g2):
						parts.append("%d %s" % [int(bill[g2]), word(g2)])
				var fee := plan_fee(_session(), slot, pid)
				out.append({"id": "plan:" + pid, "text": word("plan_choice", {"name": word(pid), "fee": fee}),
					"enabled": have >= fee, "hint": word("plan_hint", {"bill": ", ".join(parts), "labour": wage, "days": days})})
			out.append({"id": "camp", "text": word("camp"), "enabled": _night(), "hint": word("camp_hint") if _night() else word("sleep_hint_day")})
		"building":
			var st: Dictionary = state[slot]
			var plan_id := String(st["plan"])
			var stg := stage(slot)
			var need := missing(slot)
			var s := _session()
			for g: String in ValleyHomesteadSave.GOODS:
				var want := int(need.get(g, 0))
				if want <= 0:
					continue
				var carry := _goods(slot, g)
				out.append({"id": "carry:" + g, "text": word("carry", {"good": word(g), "n": mini(carry, want)}), "enabled": carry > 0,
					"hint": word("carry_hint", {"have": carry, "want": want})})
				var each := s.surfaces.buy_price_for(slot, StringName(g)) if s != null else 99
				var avail := market_has(g)
				var afford := can_buy(s.surfaces, slot, g, have, mini(want, avail), night_cp(s)) if s != null else 0
				var lot := s.surfaces.trade_total(slot, &"buy", StringName(g), afford) if s != null else 0
				out.append({"id": "buy:" + g, "text": word("buy_good", {"good": word(g), "n": afford, "cost": lot}),
					"enabled": afford > 0, "hint": word("buy_good_hint", {"each": each}) if avail > 0 else word("market_out", {"good": word(g)})})
			if int(st.get("paid_stage", -1)) != stg:
				var wage := build_wage(s, slot, plan_id, stg)
				out.append({"id": "hire", "text": word("hire", {"next": word("next_stage_%d" % (stg + 1)), "wage": wage}),
					"enabled": have >= wage, "hint": word("hire_hint")})
				if SkActs.has_act(s, slot, "engineering.act_own_hands"):      # cloud SK act: no builders, his own back
					out.append({"id": "own_hands", "text": SkActs.words(s, "act.engineering.own", {"next": word("next_stage_%d" % (stg + 1))}),
						"enabled": not _night(), "hint": SkActs.words(s, "act.engineering.own.hint")})
			out.append({"id": "camp", "text": word("camp"), "enabled": _night(), "hint": word("camp_hint") if _night() else word("sleep_hint_day")})
		"home":
			var biz := business(slot)
			if not biz.is_empty():
				var kind := String(biz.get("kind", ""))
				var good := shop_good(kind)
				var units := int(((cfg().get("shop", {}) as Dictionary).get("units_per_good", {}) as Dictionary).get(kind, 1))
				var n := mini(_to_spare(slot, good), int((cfg().get("shop", {}) as Dictionary).get("stock_max_per_visit", 10)))
				out.append({"id": "stock", "text": word("stock", {"good": word(good), "n": n}), "enabled": n > 0,
					"hint": word("stock_hint", {"units": units})})
				var s2 := _session()
				var each := s2.surfaces.buy_price_for(slot, StringName(good)) if s2 != null else 99
				var nb := s2.surfaces.units_for(slot, &"buy", StringName(good), mini(int((cfg().get("shop", {}) as Dictionary).get("stock_max_per_visit", 10)), market_has(good)), have) if s2 != null else 0
				out.append({"id": "buy_stock", "text": word("buy_stock", {"good": word(good), "n": nb, "cost": s2.surfaces.trade_total(slot, &"buy", StringName(good), nb) if s2 != null else 0}), "enabled": nb > 0,
					"hint": word("buy_good_hint", {"each": each})})
				var band := price_band(slot)
				var price := int(biz.get("unit_price_cp", 0))
				var step := int((cfg().get("shop", {}) as Dictionary).get("price_step", 1))
				var hint := word("price_hint", {"lo": int(band["lo"]), "hi": int(band["hi"])})
				out.append({"id": "price_up", "text": word("price_up", {"price": mini(price + step, int(band["hi"]))}), "enabled": price < int(band["hi"]), "hint": hint})
				out.append({"id": "price_down", "text": word("price_down", {"price": maxi(price - step, int(band["lo"]))}), "enabled": price > int(band["lo"]), "hint": hint})
				var till := int(biz.get("treasury_cp", 0))
				out.append({"id": "collect", "text": word("collect", {"till": till}), "enabled": till > 0, "hint": ""})
	out.append({"id": "leave", "text": word("leave"), "hint": "", "enabled": true})
	return out


## What the finished door offers (sleep, furnish, open a shop).
func door_choices(slot: int) -> Array:
	var out: Array = []
	if phase(slot) != "home":
		return [{"id": "leave", "text": word("leave"), "hint": "", "enabled": true}]
	if host != null and slot == _slot() and ValleyHouseInside.find(host) != null and not ValleyHouseInside.sheltered(host):
		out.append({"id": "go_in", "text": word("go_in"), "enabled": true, "hint": word("go_in_hint")})
	var h := home(slot)
	var furn: Dictionary = h.get("furnishings", {})
	var has_bed := String(furn.get("bed", "")) != ""
	out.append({"id": "sleep", "text": word("sleep"), "enabled": has_bed and _night(), "hint": word("sleep_hint_none") if not has_bed else (word("sleep_hint_ok") if _night() else word("sleep_hint_day"))})
	var have := _coin(slot)
	var fmap: Dictionary = cfg().get("furnish", {})
	for sk: Variant in furn.keys():
		if String(furn[sk]) != "" or not fmap.has(String(sk)):
			continue
		var item := String(fmap[String(sk)])
		var cost := furnish_cost(_session(), slot, item)
		out.append({"id": "furnish:" + String(sk), "text": word("furnish", {"item": word(item), "slot": word(String(sk)), "cost": cost}),
			"enabled": have >= cost, "hint": word("furnish_hint")})
	if business(slot).is_empty():
		var st: Dictionary = state.get(slot, {})
		for kind: Variant in (plan_def(String(st.get("plan", ""))).get("shops", []) as Array):
			var req := String((HomesteadBusinessSim.BUSINESS_TYPES.get(String(kind), {}) as Dictionary).get("requires_slot", ""))
			var ok := req == "" or String(furn.get(req, "")) != ""
			out.append({"id": "open_shop:" + String(kind), "text": word("open_shop", {"kind": word(String(kind))}), "enabled": ok,
				"hint": word("open_shop_hint", {"good": word(shop_good(String(kind)))}) if ok else word("furnish", {"item": word(String(fmap.get(req, req))), "slot": word(req), "cost": int((HomesteadBusinessSim.FURNISHINGS.get(String(fmap.get(req, "")), {}) as Dictionary).get("cost_cp", 0))})})
	out.append({"id": "leave", "text": word("leave"), "hint": "", "enabled": true})
	return out


## Which of its two places in the house the piece stands in (HomesteadRooms: 0 its first, 1 the other).
func place_of(slot: int, slot_key: String) -> int:
	return int(((state.get(slot, {}) as Dictionary).get("places", {}) as Dictionary).get(slot_key, 0))


func set_place(slot: int, slot_key: String, which: int) -> bool:
	if phase(slot) != "home" or not slot_key in ValleyHomesteadSave.PLACES or not which in [0, 1]:
		return false
	var st: Dictionary = state[slot]
	var pl: Dictionary = (st.get("places", {}) as Dictionary).duplicate()
	pl.erase(slot_key)
	if which == 1:
		pl[slot_key] = 1
	st.erase("places")
	if not pl.is_empty():
		st["places"] = pl
	return true


## The stuff still wanted on site for the stage the builders are on: {good: n}.
func missing(slot: int) -> Dictionary:
	var st: Dictionary = state.get(slot, {})
	var bill := stage_bill(String(st.get("plan", "")), stage(slot))
	var pile: Dictionary = st.get("pile", {})
	var out := {}
	for g: Variant in bill.keys():
		var m := int(bill[g]) - int(pile.get(String(g), 0))
		if m > 0:
			out[String(g)] = m
	return out


## What Belorgard's market has of `good` today (its stock follows the Chronicle's price board each day).
func market_has(good: String) -> int:
	var s := _session()
	if s == null or s.surfaces == null:
		return 0
	return int(s.surfaces.market.stock.get(StringName(good), 0))


static func shop_good(kind: String) -> String:
	return String(((cfg().get("shop", {}) as Dictionary).get("goods", {}) as Dictionary).get(kind, "grain"))


## The town stalls' price for a unit of what the shop sells (the sim's fair price for the kind: its base, half of it
## following today's market price of its good), and the band the shop's price may move in (economy.price_band around it).
func price_band(slot: int) -> Dictionary:
	var biz := business(slot)
	var kind := String(biz.get("kind", "bakery"))
	var bdef: Dictionary = HomesteadBusinessSim.BUSINESS_TYPES.get(kind, {})
	var good := StringName(shop_good(kind))
	var s := _session()
	var base_g := int(ValleySurfaces.BASE_PRICES.get(good, 12))
	var now_g := s.surfaces.buy_price(good) if s != null else base_g
	# the sim's own fair price for the kind at today's index of its good (HomesteadBusinessSim.tick_business_day)
	var town := maxi(1, roundi(float(int(bdef.get("base_price_cp", 10))) * (0.5 + 0.5 * float(now_g) / float(maxi(1, base_g)))))
	var band := clampf(float(RankPrivileges.knob(s, "economy.price_band", 4.0)), 1.0, 8.0) if s != null else 4.0
	return {"town": town, "lo": maxi(1, ceili(float(town) / band)), "hi": maxi(1, floori(float(town) * band)), "band": band}


## The choice `choice_id` for `slot` ({ok, line, error}); the card's buttons and the tests come through here.
func choose(slot: int, choice_id: String) -> Dictionary:
	var s := _session()
	if s == null:
		return {"ok": false, "error": "no_session"}
	var parts := choice_id.split(":")
	var head := parts[0]
	var arg := parts[1] if parts.size() > 1 else ""
	match head:
		"buy_plot":
			if phase(slot) != "sale":
				return {"ok": false, "error": "owned"}
			if not _pay(slot, plot_price()):
				return {"ok": false, "error": "short", "line": word("short")}
			state[slot] = ValleyHomesteadSave.make_slot(site_of(slot), "", {}, -1, 0, "", world.settlement_id if world != null else 0)
			if not (sites.get(site_of(slot), {}) as Dictionary).is_empty():
				state[slot]["at"] = _place_of(sites[site_of(slot)])
			_journal(slot, word("journal_bought"))
			return {"ok": true, "line": word("bought_plot")}
		"plan":
			if phase(slot) != "plans" or plan_def(arg).is_empty():
				return {"ok": false, "error": "no_plan"}
			var fee := plan_fee(s, slot, arg)
			if not _pay(slot, fee):
				return {"ok": false, "error": "short", "line": word("short")}
			var r := s.submit_sim_command(slot, &"homestead_start", {"homestead_id": HOME_ID, "plan_id": arg,
				"site_name": word("plot_title")})
			if not bool(r.get("ok", false)):
				s.surfaces.credit_coin(slot, fee)
				_reconcile(slot)
				return {"ok": false, "error": String(r.get("error", "start"))}
			(state[slot] as Dictionary)["plan"] = arg
			_refresh_house(slot)
			return {"ok": true, "line": word("plan_chosen", {"name": word(arg)})}
		"carry":
			var want := int(missing(slot).get(arg, 0))
			var n := mini(want, _goods(slot, arg))
			if phase(slot) != "building" or n <= 0:
				return {"ok": false, "error": "nothing"}
			s.surfaces.credit_goods(slot, StringName(arg), -n)
			_reconcile(slot)
			_add_pile(slot, arg, n)
			return {"ok": true, "n": n, "line": word("carried", {"n": n, "good": word(arg)})}
		"buy":
			var want2 := int(missing(slot).get(arg, 0))
			if phase(slot) != "building" or want2 <= 0:
				return {"ok": false, "error": "nothing"}
			var n2 := can_buy(s.surfaces, slot, arg, _coin(slot), mini(want2, market_has(arg)), night_cp(s))
			if n2 <= 0:
				return {"ok": false, "error": "short", "line": word("short")}
			var g0 := _goods(slot, arg)
			s.surfaces.submit(slot, &"buy", {source = &"market", good = StringName(arg), qty = n2})
			s.surfaces.flush()
			_reconcile(slot)
			var got := _goods(slot, arg) - g0
			if got <= 0:
				return {"ok": false, "error": "market_refused", "line": word("short")}
			s.surfaces.credit_goods(slot, StringName(arg), -got)
			_reconcile(slot)
			_add_pile(slot, arg, got)
			return {"ok": true, "n": got, "line": word("bought_good", {"n": got, "good": word(arg)})}
		"hire":
			var st: Dictionary = state.get(slot, {})
			var stg := stage(slot)
			if phase(slot) != "building" or int(st.get("paid_stage", -1)) == stg:
				return {"ok": false, "error": "nothing"}
			if not _pay(slot, build_wage(s, slot, String(st["plan"]), stg)):
				return {"ok": false, "error": "short", "line": word("short")}
			st["paid_stage"] = stg
			st["work_days"] = 0
			return {"ok": true, "line": word("hired", {"next": word("next_stage_%d" % (stg + 1))})}
		"own_hands":
			# cloud SK act (engineering.act_own_hands): the stage without a wage: his own OWN_HOURS now, and a day more.
			var st4: Dictionary = state.get(slot, {})
			var stg4 := stage(slot)
			if phase(slot) != "building" or int(st4.get("paid_stage", -1)) == stg4 or not SkActs.has_act(s, slot, "engineering.act_own_hands"):
				return {"ok": false, "error": "nothing"}
			st4["paid_stage"] = stg4
			st4["work_days"] = -1
			var a4 := _actor(slot)
			if a4 != null and a4.vitals != null:
				a4.vitals.stamina = minf(a4.vitals.stamina, a4.vitals.max_stamina * 0.1)
			if host != null and slot == _slot():
				ValleyOrientation.pass_minutes(host, OWN_HOURS * 60)
			return {"ok": true, "line": SkActs.words(s, "act.engineering.own.done")}
		"furnish":
			var item := String((cfg().get("furnish", {}) as Dictionary).get(arg, ""))
			var cost := furnish_cost(s, slot, item)
			if phase(slot) != "home" or item == "":
				return {"ok": false, "error": "nothing"}
			if not _pay(slot, cost):
				return {"ok": false, "error": "short", "line": word("short")}
			var rf := s.submit_sim_command(slot, &"homestead_furnish", {"homestead_id": HOME_ID, "slot_key": arg, "item_id": item})
			if not bool(rf.get("ok", false)):
				s.surfaces.credit_coin(slot, cost)
				_reconcile(slot)
				return {"ok": false, "error": String(rf.get("error", "furnish"))}
			return {"ok": true, "line": word("furnished", {"item": word(item)})}
		"go_in":
			return {"ok": ValleyHouseInside.of(host).go(true)}
		"sleep":
			return sleep_at_home(slot)
		"camp":
			return sleep_at_home(slot, true)
		"buy_stock":
			var biz3 := business(slot)
			if biz3.is_empty():
				return {"ok": false, "error": "no_shop"}
			var good3 := shop_good(String(biz3["kind"]))
			var n4 := s.surfaces.units_for(slot, &"buy", StringName(good3), mini(int((cfg().get("shop", {}) as Dictionary).get("stock_max_per_visit", 10)), market_has(good3)), _coin(slot))
			if n4 <= 0:
				return {"ok": false, "error": "short", "line": word("short")}
			s.surfaces.submit(slot, &"buy", {source = &"market", good = StringName(good3), qty = n4})
			s.surfaces.flush()
			_reconcile(slot)
			return choose(slot, "stock:%d" % n4)      # bought for the counter, so all of it goes there
		"open_shop":
			if phase(slot) != "home" or not business(slot).is_empty():
				return {"ok": false, "error": "nothing"}
			var ro := s.submit_sim_command(slot, &"business_open", {"business_id": SHOP_ID, "homestead_id": HOME_ID, "kind": arg,
				"business_name": word(arg), "starting_float_cp": 0})
			if not bool(ro.get("ok", false)):
				return {"ok": false, "error": String(ro.get("error", "open"))}
			_liv().homesteads.set_hand_stocked(slot, SHOP_ID)
			s.submit_sim_command(slot, &"business_price", {"business_id": SHOP_ID, "unit_price": int(price_band(slot)["town"])})
			(state[slot] as Dictionary)["shop"] = arg
			return {"ok": true, "line": word("opened_shop", {"kind": word(arg)})}
		"stock":
			var biz := business(slot)
			if biz.is_empty():
				return {"ok": false, "error": "no_shop"}
			var kind := String(biz["kind"])
			var good := shop_good(kind)
			var n3 := mini(mini(_goods(slot, good), maxi(int(arg), _to_spare(slot, good))), int((cfg().get("shop", {}) as Dictionary).get("stock_max_per_visit", 10)))
			if n3 <= 0:
				return {"ok": false, "error": "nothing"}
			var units := n3 * int(((cfg().get("shop", {}) as Dictionary).get("units_per_good", {}) as Dictionary).get(kind, 1))
			s.surfaces.credit_goods(slot, StringName(good), -n3)
			_reconcile(slot)
			s.submit_sim_command(slot, &"business_stock", {"business_id": SHOP_ID, "units": units})
			_liv().homesteads.set_business_open(slot, SHOP_ID, true)
			return {"ok": true, "units": units, "line": word("stocked", {"n": n3, "good": word(good), "units": units})}
		"price_up", "price_down":
			var biz2 := business(slot)
			if biz2.is_empty():
				return {"ok": false, "error": "no_shop"}
			var band := price_band(slot)
			var step := int((cfg().get("shop", {}) as Dictionary).get("price_step", 1)) * (1 if head == "price_up" else -1)
			var p := clampi(int(biz2.get("unit_price_cp", 0)) + step, int(band["lo"]), int(band["hi"]))
			var rp := s.submit_sim_command(slot, &"business_price", {"business_id": SHOP_ID, "unit_price": p})
			return {"ok": bool(rp.get("ok", false)), "price": p, "line": word("priced", {"price": p})}
		"collect":
			var till := int(business(slot).get("treasury_cp", 0))
			if till <= 0:
				return {"ok": false, "error": "empty"}
			var rw := s.submit_sim_command(slot, &"business_withdraw", {"business_id": SHOP_ID, "amount_cp": till})
			_reconcile(slot)
			return {"ok": bool(rw.get("ok", false)), "n": till, "line": word("collected", {"n": till})}
	return {"ok": false, "error": "unknown_choice"}


func _add_pile(slot: int, good: String, n: int) -> void:
	var pile: Dictionary = (state[slot] as Dictionary)["pile"]
	pile[good] = int(pile.get(good, 0)) + n


## What a night costs a man without a bed: the Flagon's room and a meal. The builders' buying leaves him that much.
static func night_cp(s: ValleySession) -> int:
	return (s.surfaces.room_rate(&"sunken_flagon") if s != null and s.surfaces != null else 0) + ValleyNeeds.MEAL_PRICE


## How many of `most` units of `good` the site's buy button takes from `have` copper: it leaves `keep` for the night (it
## used to take the last copper, and he slept on the road); when that leaves none, one is still to be had if he can pay it.
static func can_buy(sf: ValleySurfaces, slot: int, good: String, have: int, most: int, keep: int) -> int:
	if sf == null or most <= 0:
		return 0
	var n := sf.units_for(slot, &"buy", StringName(good), most, maxi(0, have - keep))
	return n if n > 0 else sf.units_for(slot, &"buy", StringName(good), 1, have)


## Lane N time (QA audit 1 item 8): beds are for the night (ValleyOrientation.may_sleep); true without a valley.
func _night() -> bool:
	return host == null or ValleyOrientation.may_sleep(host)


## A night in the slot's own bed: the &"rest" outcome without an inn's lease (ValleySurfaces.rest_at_home), then the
## living clock runs to first light (ValleyOrientation.after_rest), as the Flagon's rest does, and the journey saves.
## `camp` true: a night rolled in a blanket on the slot's own plot while it is being built (no bed needed).
func sleep_at_home(slot: int, camp := false) -> Dictionary:
	var s := _session()
	var furn: Dictionary = home(slot).get("furnishings", {})
	if s == null:
		return {"ok": false, "error": "no_session"}
	if camp and not (phase(slot) in ["plans", "building"]):
		return {"ok": false, "error": "no_plot"}
	if not camp and (phase(slot) != "home" or String(furn.get("bed", "")) == ""):
		return {"ok": false, "error": "no_bed"}
	if host != null and slot == _slot() and not _night():
		return {"ok": false, "error": "not_night", "line": word("sleep_hint_day")}
	var fighting := ValleyRest.fight_refusal(host, slot) if slot == _slot() else ""
	if fighting != "":
		return {"ok": false, "error": "fight", "line": fighting}
	if camp and host != null and slot == _slot():
		var broken := ValleyWaking.of(host).break_sleep(slot)     # lane N waking: now and then a party near him wakes him
		if broken.has("ok"):
			return broken
	var before := int(s.surfaces.player_state(slot).get("rest_count", 0))
	var r: Dictionary = s.surfaces.rest_at_home(slot, &"plot" if camp else &"homestead", 8)
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("reason", "rest"))}
	var res := {"ok": true, "line": word("camped" if camp else "slept")}
	if host != null and slot == _slot():
		res["clock"] = ValleyOrientation.after_rest(host, before, _woken.bind(slot, before))
	return res


func _woken(slot: int, before: int) -> void:
	ValleyNeeds.of(host).after_sleep(slot, before)  # lane N: own bed or camp rests player.needs = full like the inn
	if host.has_method(&"request_valley_autosave"):
		host.call(&"request_valley_autosave", AutosaveManager.TRIGGER_SLEEP, word("home_sub"), true)


# ------------------------------------------------------------------ the days

func _on_day_rolled(_day_start: int, days: int) -> void:
	days_seen += maxi(1, days)
	var keys := state.keys()
	keys.sort()
	for s_v: Variant in keys:
		var slot := int(s_v)
		for _d in clampi(days, 1, MAX_DAYS_PER_ROLL):
			_work_day(slot)
		_shop_day(slot)


## One day of the builders: a paid stage with its whole bill on site gets a day; when its days are done the bill goes
## into the homestead and the next stage waits for its stuff and wage.
func _work_day(slot: int) -> void:
	var st: Dictionary = state[slot]
	if phase(slot) != "building":
		return
	var stg := stage(slot)
	var plan_id := String(st["plan"])
	if int(st.get("paid_stage", -1)) != stg or not missing(slot).is_empty():
		return
	st["work_days"] = int(st.get("work_days", 0)) + 1
	if int(st["work_days"]) < build_days(_session(), slot, plan_id, stg):   # cloud SK: engineering.days_mult
		return
	var bill := stage_bill(plan_id, stg)
	var r := _session().submit_sim_command(slot, &"homestead_deliver", {"homestead_id": HOME_ID, "materials": bill})
	if not bool(r.get("ok", false)):
		push_warning("ValleyHomestead: the builders could not finish stage %d: %s" % [stg, String(r.get("error", ""))])
		return
	var pile: Dictionary = st["pile"]
	for g: Variant in bill.keys():
		pile[String(g)] = maxi(0, int(pile.get(String(g), 0)) - int(bill[g]))
	st["paid_stage"] = -1
	st["work_days"] = 0
	# cloud SK: engineering.salvage_frac: offcuts of the stage come back to the pack.
	var back := salvage_of(_session(), slot, bill)
	if not back.is_empty():
		for g2: Variant in back.keys():
			_session().surfaces.credit_goods(slot, StringName(String(g2)), int(back[g2]))
		_reconcile(slot)
		last_salvage[slot] = back.duplicate()
	if bool(home(slot).get("completed", false)):
		_tell(slot, word("built_done", {"name": word(plan_id)}))
		_journal(slot, word("journal_built"))
	else:
		_tell(slot, word("stage_done", {"done": word("next_stage_%d" % (stg + 1))}))
	_refresh_house(slot)


## The shop's day as the sim ran it (LivelihoodsSession.advance_slot_day, ValleySession.advance_world_days): told to
## the player and written in the journal; a shop with nothing on the counter shuts (no upkeep while shut).
func _shop_day(slot: int) -> void:
	var biz := business(slot)
	if biz.is_empty():
		return
	var ledger: Array = biz.get("ledger", [])
	var kind := String(biz.get("kind", ""))
	if not ledger.is_empty():
		var e: Dictionary = ledger[ledger.size() - 1]
		var rep := {"day": int(e.get("day", 0)), "sold": int(e.get("units_sold", 0)), "revenue": int(e.get("revenue_cp", 0)),
			"net": int(e.get("net_profit_cp", 0)), "stock": int(biz.get("stock_units", 0)), "price": int(biz.get("unit_price_cp", 0)),
			"town": int(price_band(slot)["town"]), "till": int(biz.get("treasury_cp", 0))}
		if rep != last_day_report.get(slot, {}) and bool(biz.get("open", true)):
			last_day_report[slot] = rep
			var line := word("shop_day", {"kind": word(kind), "sold": rep["sold"], "revenue": rep["revenue"], "left": rep["stock"]})
			_tell(slot, line)
			_journal(slot, line)
	if int(biz.get("stock_units", 0)) <= 0 and bool(biz.get("open", true)):
		_liv().homesteads.set_business_open(slot, SHOP_ID, false)
		_tell(slot, word("shop_shut", {"kind": word(kind)}))


func _tell(slot: int, line: String) -> void:
	if slot == _slot():
		_toast(line)


# ------------------------------------------------------------------ interact, input, prompts

## What the interact key reaches from where `slot` stands: {"kind": "table" | "door", "distance_m"}, {} for nothing.
## Cloud Z: what this system would answer the interact key with, unless the valley's own pick is nearer (ValleyKeyGate).
func interact_target(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := _own_interact_target(slot)
	zzt = LoadTrace.zz(zzt, "valley_homestead.gd interact_target:1215")
	if not t.is_empty() and ValleyKeyGate.yields(host, float(t.get("distance_m", 0.0)), "land"):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_homestead.gd interact_target:1217")
	return t


func _own_interact_target(slot: int) -> Dictionary:
	var a := _actor(slot)
	if a == null or world == null:
		return {}
	var site: Dictionary = sites.get(site_of(slot), {})
	if site.is_empty() or not here(slot):
		return {}
	var p := a.global_position
	if ValleyHouseInside.takes_door(host, p):       # V118: on his step E goes in; inside, the house answers
		return {}
	var best := {}
	var best_d := REACH_M
	for k: String in ["table", "door"]:
		if k == "door" and phase(slot) != "home":
			continue
		var q: Vector3 = site[k]
		var d := Vector2(p.x - q.x, p.z - q.z).length()
		if d <= best_d and absf(p.y - q.y) < 2.5:
			best_d = d
			best = {"kind": k, "distance_m": d}
	return best


func try_interact(slot: int) -> bool:
	match String(interact_target(slot).get("kind", "")):
		"table":
			open_card(slot, "table")
			return true
		"door":
			open_card(slot, "door")
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if host == null or world == null or not is_inside_tree():
		return
	if host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode")):
		return
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	if bool(host.get("_in_dungeon")):
		return
	if event.is_action_pressed(&"interact", false, true):
		if try_interact(_slot()):
			get_viewport().set_input_as_handled()


func prompt_for(slot: int) -> String:
	match String(interact_target(slot).get("kind", "")):
		"table":
			var key: String = {"sale": "prompt_plot", "plans": "prompt_plans", "building": "prompt_site", "home": "prompt_shop"}[phase(slot)]
			return "[@interact] %s" % word(key)
		"door":
			return "[@interact] %s" % word("prompt_door")
	return ""


func _sync_prompt() -> void:
	var txt := prompt_for(_slot())
	_prompt_owned = ValleyKeyGate.put_words(host, txt, last_prompt, _prompt_owned)
	last_prompt = txt


func _clear_prompt() -> void:
	if not _prompt_owned:
		return
	_prompt_owned = false
	var h: Variant = host.get("hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"clear_prompt"):
		(h as Object).call(&"clear_prompt")


func _toast(line: String) -> void:
	if line == "":
		return
	last_toast = line
	var h: Variant = host.get("hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


# ------------------------------------------------------------------ the card

func open_card(slot: int, kind: String) -> void:
	_card_slot = slot
	_card_kind = kind
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "HomesteadCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(host.get("hud_orchestrator"), slot)
	_present({})
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func card_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


## The card as it stands: {title, subtitle, body, facts, choices}.
func card_spec(slot: int, kind: String) -> Dictionary:
	var title := ""
	var sub := ""
	var body := ""
	var facts: Array = []
	var choices: Array = []
	var st: Dictionary = state.get(slot, {})
	if kind == "door":
		var h := home(slot)
		var furn: Dictionary = h.get("furnishings", {})
		var names: Array[String] = []
		for sk: Variant in furn.keys():
			if String(furn[sk]) != "":
				names.append(word(String(furn[sk])))
		title = word("home_title", {"name": word(String(st.get("plan", "")))})
		sub = word("home_sub")
		body = word("home_body", {"comfort": int(h.get("comfort_score", 0)),
			"furnished": word("home_bare") if names.is_empty() else word("home_furnished", {"list": ", ".join(names)})})
		var greet := ValleyWeave.door_greeting(host, slot)  # lane N weave: the family who live here meet you
		body = (greet + " " + body) if greet != "" else body
		choices = door_choices(slot)
	else:
		match phase(slot):
			"sale":
				title = word("plot_title")
				sub = word("plot_sub")
				body = word("plot_body")
			"plans":
				title = word("plans_title")
				sub = word("plans_sub")
				body = word("plans_body")
			"building":
				var plan_id := String(st["plan"])
				var stg := stage(slot)
				var nxt := word("next_stage_%d" % (stg + 1))
				var prog := ""
				if not missing(slot).is_empty():
					prog = word("progress_wait_stuff", {"next": nxt})
				elif int(st.get("paid_stage", -1)) != stg:
					prog = word("progress_wait_wage", {"next": nxt})
				else:
					prog = word("progress_working", {"next": nxt, "left": stage_days(plan_id, stg) - int(st.get("work_days", 0))})
				title = word("site_title")
				sub = word(plan_id)
				body = word("site_body", {"name": word(plan_id), "stage": word("stage_%d" % stg), "progress": prog})
				var bill := stage_bill(plan_id, stg)
				var need: Array[String] = []
				var pile_s: Array[String] = []
				for g: String in ValleyHomesteadSave.GOODS:
					if bill.has(g):
						need.append("%d %s" % [int(bill[g]), word(g)])
					if int((st["pile"] as Dictionary).get(g, 0)) > 0:
						pile_s.append("%d %s" % [int((st["pile"] as Dictionary)[g]), word(g)])
				facts = [{"k": word("fact_stage"), "v": word("stage_%d" % stg)},
					{"k": word("fact_needs", {"next": nxt}), "v": ", ".join(need)},
					{"k": word("fact_on_site"), "v": ", ".join(pile_s) if not pile_s.is_empty() else "-"},
					{"k": word("fact_wage"), "v": word("wage_paid") if int(st.get("paid_stage", -1)) == stg else word("wage_due", {"wage": stage_wage(plan_id, stg)})}]
			"home":
				var biz := business(slot)
				title = word("shop_title")
				if biz.is_empty():
					sub = word(String(st.get("plan", "")))
					body = word("built_done", {"name": word(String(st.get("plan", "")))})
				else:
					var kind2 := String(biz["kind"])
					sub = word("shop_sub", {"kind": word(kind2)})
					body = word("shop_body", {"stock": int(biz.get("stock_units", 0)), "price": int(biz.get("unit_price_cp", 0)),
						"town": int(price_band(slot)["town"]), "till": int(biz.get("treasury_cp", 0))})
					var rep: Dictionary = last_day_report.get(slot, {})
					if not rep.is_empty():
						body += " " + word("shop_last", {"sold": int(rep["sold"]), "revenue": int(rep["revenue"])})
		choices = table_choices(slot)
	return {"title": title, "subtitle": sub, "body": body, "facts": facts, "choices": choices}


func _present(notice: Dictionary) -> void:
	var spec := card_spec(_card_slot, _card_kind)
	spec["notice"] = notice
	spec["show_hints"] = true
	spec["realm_material"] = "manuscript"
	_card.present(spec)


func _on_card_choice(choice_id: String) -> void:
	if choice_id == "leave" or choice_id == "":
		_card.dismiss()
		return
	var out := choose(_card_slot, choice_id)
	var line := String(out.get("line", ""))
	if choice_id in ["sleep", "camp", "go_in"] and bool(out.get("ok", false)):
		_card.dismiss()
		_toast(line)
		return
	if line != "":
		_toast(line)
	_present({"title": word("site_title") if _card_kind == "table" else word("home_sub"), "text": line})


func _on_card_dismissed() -> void:
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


# ------------------------------------------------------------------ the people

func _residents() -> ValleyResidents:
	var ai: Variant = host.get("ai_director") if host != null else null
	if ai is AiDirector and (ai as AiDirector).residents != null and is_instance_valid((ai as AiDirector).residents):
		return (ai as AiDirector).residents
	return null


## The remark a resident makes to the slot's player about its homestead now ("" none): the building, the home, or the
## shop's price against the square's.
func remark_for(slot: int, eid: int) -> String:
	var key := ""
	match phase(slot):
		"building":
			key = "remark_building"
		"home":
			var biz := business(slot)
			if biz.is_empty():
				key = "remark_done"
			else:
				var town := int(price_band(slot)["town"])
				var p := int(biz.get("unit_price_cp", 0))
				key = "remark_cheap" if p < town else ("remark_dear" if p > town else "remark_fair")
	if key == "":
		return ""
	var ls := lines(key)
	if ls.is_empty():
		return ""
	return String(ls[posmod(eid + remarks_said, ls.size())])


func _react_residents(dt: float) -> void:
	var slot := _slot()
	if phase(slot) == "sale" or phase(slot) == "plans":
		return
	var a := _actor(slot)
	var res := _residents()
	if a == null or res == null:
		return
	var rc: Dictionary = cfg().get("remark", {})
	var reach := float(rc.get("reach_m", 5.0))
	for k: Variant in _remark_cool.keys():
		_remark_cool[k] = float(_remark_cool[k]) - dt
	var p := a.global_position
	for ag: ValleyResidents.Agent in res.agents:
		if ag.phase != ValleyResidents.PH_AT and ag.phase != ValleyResidents.PH_WALK:
			continue
		if Vector2(ag.pos.x - p.x, ag.pos.z - p.z).length() > reach or float(_remark_cool.get(ag.eid, 0.0)) > 0.0:
			continue
		_remark_cool[ag.eid] = float(rc.get("every_s", 45.0))
		var minute := res.clock.minute_of_day() if res.clock != null else 0
		if not RealmRng.draw_chance(res.world_seed, ag.eid, RealmRng.STREAM_CNT_TEXT, minute, 0x40E + slot, float(rc.get("chance", 0.5))):
			continue
		var line := remark_for(slot, ag.eid)
		if line == "":
			continue
		remarks_said += 1
		last_remark = "%s: %s" % [ag.speaker, line]
		if res.gate != null:
			res.gate.say(ag.speaker, line, {"speaker_pos": ag.pos, "listener_pos": p, "listener_forward": -a.global_transform.basis.z,
				"priority": AmbientBarkGate.PRIORITY_BARK, "head_node": ag.rig if (ag.drawn and ag.rig != null) else null,
				"head_height": ag.rig.height if ag.rig != null else 1.7})
		return


func _physics_process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if world == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_homestead.gd _physics_process:1496")
	_accum += dt
	zzt = LoadTrace.zz(zzt, "valley_homestead.gd _physics_process:1497")
	if _accum < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_homestead.gd _physics_process:1499")
	var step := _accum
	zzt = LoadTrace.zz(zzt, "valley_homestead.gd _physics_process:1500")
	_accum = 0.0
	zzt = LoadTrace.zz(zzt, "valley_homestead.gd _physics_process:1501")
	_poll_houses()
	zzt = LoadTrace.zz(zzt, "valley_homestead.gd _physics_process:1502")
	_react_residents(step)


## The words follow the body every frame, after it has moved (ValleyKeyGate.put_words).
func _process(_dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if world != null:
		_sync_prompt()


# ------------------------------------------------------------------ save

## The slot's record for ValleyHomesteadSave ({} when it owns no plot).
func capture_slot(slot: int) -> Dictionary:
	var st: Dictionary = state.get(slot, {})
	if st.is_empty():
		return {}
	var out := ValleyHomesteadSave.make_slot(int(st["site"]), String(st["plan"]), st["pile"], int(st["paid_stage"]), int(st["work_days"]), String(st["shop"]),
		int(st.get("settlement", 0)), st.get("places", {}))
	if st.has("at"):
		out["at"] = (st["at"] as Array).duplicate()
	return out


func apply_restored(slot: int, d: Dictionary) -> void:
	if d.is_empty():
		state.erase(slot)
		return
	state[slot] = ValleyHomesteadSave.make_slot(int(d.get("site", 0)), String(d.get("plan", "")), d.get("pile", {}),
		int(d.get("paid_stage", -1)), int(d.get("work_days", 0)), String(d.get("shop", "")), int(d.get("settlement", 0)), d.get("places", {}))
	if d.has("at"):
		state[slot]["at"] = (d["at"] as Array).map(func(v: Variant) -> int: return int(v))
	_drop_house(slot)
