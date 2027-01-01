class_name ValleySpellCaster
extends Node
## Flame, Tide and Storm in the Living Valley (WS6, R15; MAGIC.md; GAME_PLAN M2 "Magic: Flame, Tide and Storm bolts
## and touch on MatterSim, with cause attribution"). It replaces the valley's generic "arcane" staff bolt with the
## inn's three substances, compiled by MagicSystem into MatterSim effect ops (paint / add_heat / discharge) under a
## BlameTable slot per cast, on a ValleyMatterSite (a Belorgard cottage on MatterSim). There is no per-spell or
## per-combo code here or below it: soak-then-shock, a door burning through and fire spreading are MatterSim's rules.
##
## Multiplayer-ready (docs/MULTIPLAYER_READY.md): nothing is a player singleton. Every player is a `player_slot`
## (register_player), the selected spell is per slot, and each cast is a GameCommand (op `cast`) submitted on this
## caster's CommandBus for the slot that owns the actor, executed by the site's MagicSystem.
##
## Budgets (data/magic/budgets.json, MAGIC.md §9): MagicSystem refuses a cast above min(magic.cell_cap, rank cap)
## cells, scales heat at the soft burning cap and refuses new ignitions at the hard cap. This node adds the matter
## focus: each site steps only the bricks within `perf.matter_radius_m` (24 m) of a player (MatterRegion focus
## points, one per slot), a site with no player within SLEEP_M does not step at all, and at most MAX_SITES sites are
## live (the oldest cold one is dropped first).
##
## Deeds (P1, MAGIC.md §7): the matter stack (MatterDeeds / MatterWatch) resolves Arson, Vandalism, Wound,
## BuildingDamaged and Extinguish from the blame slots. Each one is recorded here with its cause
## {player_slot, actor, act, blame_slot} and emitted as `deed_recorded`. The first Arson or BuildingDamaged a player
## causes on a site is also submitted to the Chronicle through the valley's existing deed path,
## QuestDirector.submit_deed_for_slot(chronicle, player_slot, "DEED_BURN_BUILDING", params, quest_log)
## (bind_session wires it; tests may set `deed_submit`). What the Chronicle and the witnesses do next is not here.
##
## Fire response (owner decision 8): residents near a site are FireResponse responders (the inn's default brain:
## the Bold fetch water from the butt and throw it, the rest flee). `crew_sync` (ValleyFireCrew) mirrors that onto
## the valley's drawn residents.

signal spell_selected(player_slot: int, index: int, spell_name: String)
signal cast_submitted(player_slot: int, result: Dictionary)
signal cast_refused(player_slot: int, spell: String, reason: String)
signal deed_recorded(deed: Dictionary)
signal route_opened(site_id: String, opening: StringName, info: Dictionary)
signal site_added(site: ValleyMatterSite)
signal site_removed(site: ValleyMatterSite)
## The degrade ladder moved (ws6b; ValleyMatterLadder): rung id "full", "ease", "strain" or "overload".
signal ladder_changed(rung_id: String, info: Dictionary)
signal composed_cast_executed(player_slot: int, result: Dictionary)
signal rune_triggered(event: Dictionary)
## A composed spell left the hand (whether or not it fell on a matter site): what the view and the sound follow.
signal form_cast(player_slot: int, school: String, form: String, origin: Vector3, point: Vector3, result: Dictionary)
signal ward_turned(ward_id: int, world_point: Vector3, result: Dictionary)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _JourneyKnobs := preload("res://core/journey_knobs.gd")
const _M9Bridge := preload("res://magic/valley_m9_spell_bridge.gd")

## The inn's three substances (scenes/inn/inn_evening.gd SPELLS); `element` is the staff tracer colour key and
## the audio school key.
const SPELLS := [
	{name = "Flame", bolt = "ember_dart", touch = "kindle", element = "fire", school = "heat"},
	{name = "Tide", bolt = "water_jet", touch = "douse", element = "water", school = "water"},
	{name = "Storm", bolt = "lightning", touch = "spark", element = "charge", school = "charge"},
]
const STEP_DT := 1.0 / 30.0
const MAX_STEPS_PER_FRAME := 3
const SITE_REACH_M := 14.0          # a bolt landing this near a cottage wakes that cottage's matter site
const SLEEP_M := 60.0               # a site with no player this near does not step
const MAX_SITES := 2
const RESIDENT_REACH_M := 30.0      # residents this near a site join its fire response
const SITE_TYPES := ["cottage", "granary"]   # valley buildings a site can be built for (CottageGrammar / M4 builder)
const PREWARM_M := 40.0             # live: a cottage this near a player is built on a worker thread ahead of a cast
const PREWARM_EVERY_S := 1.0

var registry: MatterRegistry
var data: MagicData
var m9_bridge: _M9Bridge = null
var _last_composed_exec: Dictionary = {}
var knobs := {
	"magic.cell_cap": 20000, "magic.cells_per_second": 60000, "magic.burning_cells_cap": 6000,
	"magic.cost_scale": 1.0, "magic.backlash": 1.0, "magic.cast_variance": 1.0, "magic.will_regen": 1.0,
	"perf.matter_radius_m": 24.0, "sim.fire_response": "organised", "sim.fire_response_delay_s": 20.0,
	"systems.fire_spread": true, "systems.magic": true, "magic.prevalence": "common",
}
## How fast Will comes back where magic is rare or everywhere (New Journey, magic.prevalence); in a world without it no
## spell answers at all (magic_silent).
const PREVALENCE_WILL := {"none": 0.0, "rare": 0.5, "common": 1.0, "everywhere": 2.0}
const NO_MAGIC := "valley.spell_caster.no_magic_here"
var sites: Array[ValleyMatterSite] = []
var magic_of := {}                  # site id -> MagicSystem
var views := {}                     # site id -> Node3D (holder with the site transform) when visuals are on
var slots := PlayerSlots.new()
var bus: CommandBus
var players := {}                   # player_slot -> {actor, person, getter}
var selection := {}                 # player_slot -> spell index
var residents := {}                 # resident id -> {pos (world), info, site}
var will := {}                      # actor -> Will pool, shared by every site's MagicSystem
var deed_log: Array[Dictionary] = []
var chronicle_log: Array[Dictionary] = []
var deed_submit: Callable           # (player_slot, action, params) -> Dictionary
var deed_sink: Callable             # (deed record) -> Variant: every record, e.g. ValleyDeedsPresenter.on_matter_deed
var settlement_id := 0
var plan_sites: Array = []          # the valley site plan's structures (live): {id, kind, type, pos, y, rot, seed}
var ground_fn: Callable             # (x, z) -> ground height (live)
var crew_sync: Callable             # (caster) -> void, after every matter step (ValleyFireCrew)
var own_sites: Callable             # lane DG: (at, reach) -> rows of what players raised near there (ValleyWorksFire)
var own_job: Callable               # lane DG: (row) -> what a worker needs to build it
var after_step: Callable            # lane DG: (caster) -> void, after every matter step
var visuals := false
var view_parent: Node3D = null
var drive_bodies := true            # FireResponse walks responders itself (the valley crew mirrors it)
var step_ms := PackedFloat32Array() # cost of each 30 Hz matter step, all sites, ms (perf report)
var sim_ms := PackedFloat32Array()  # of that, MatterSim.step_once alone
var step_keep := 1800
var steps := 0
var _acc := 0.0
var _reported := {}                 # "agent:site" -> true (one Chronicle burn deed per player per building)
var prewarm := true                 # live: build the nearest cottage's site on a worker thread (plan_sites set)
var sync_build := false             # a cast at an unbuilt plan site builds it in place (tests); live starts it async
var _pending := {}                  # site id -> {task, site, opts} being built on a worker thread (one at a time)
var _prewarm_t := 0.0
## ws6b: live, each 30 Hz step runs MatterSim (and the chunk meshes after it) on a worker thread while the main thread
## carries on; the results are taken in on a later frame (double-buffered: the main thread reads the last finished
## step while the worker computes the next). Every op that touches a sim happens on the main thread between steps,
## in the same order as the synchronous path, so a fixed step schedule gives the same burn (test_valley_matter_perf).
var async_step := false
var ladder := ValleyMatterLadder.new()
var ladder_frozen := false          # tests: keep the current rung whatever the cost
var main_ms := PackedFloat32Array() # main-thread matter cost per frame (tick + mesh swaps), ms
var worker_ms := PackedFloat32Array() # worker cost per async step (MatterSim + meshes), ms
var post_ms_log := PackedFloat32Array() # main-thread post-step per async step (bodies, watches, fire response), ms
var eye_fn: Callable                # () -> Vector3 world: where the meshes are wanted first (the camera); live
var _leaving: ValleyMatterSite = null     # it goes as soon as the step in flight is in
var _job := {}                      # the step in flight: {task, sites, results, ...}
var _lod := {}                      # site id -> ticks since its last step (sites with no player in focus)
var _fluid_pending := {}            # site id -> {chunk: true} fluid chunks still to mesh (worker-owned during a job)
var _time := 0.0
var will_waits := false             # he is held under the loading card: Will's clock stands (SpellField.tick)
var _will_t := 0.0                  # Will's clock (advanced by tick, or by step_once when a test steps directly)
var _in_tick := false
var _frame_us := 0
## Cloud WE (docs/cloud/we/fire.md): the weather that acts on the sites, a sim or whatever carries one (WeatherActs);
## the bound session unless a test sets its own. The rain falls inside each step, the wind asks once a second.
var weather_src: Variant = null:
	get:
		return weather_src if weather_src != null or _session_w == null else _session_w.get_ref()
var fire_wind := ValleyFireWind.new()
var _session_w: WeakRef = null      # the bound ValleySession: its notice board knows the spells a player has learned
## A learned spell's staff tracer and audio key, by its substance (the three SPELLS rows use these keys).
const ELEMENT_OF_SUBSTANCE := {"heat": "fire", "water": "water", "charge": "charge", "cold": "frost"}


func setup(opts: Dictionary = {}) -> ValleySpellCaster:
	registry = opts.get("registry", null)
	if registry == null:
		registry = MatterRegistry.new().load_all()
	data = opts.get("data", null)
	if data == null:
		data = MagicData.new().load_all()
	var kn: Dictionary = opts.get("knobs", {})
	for k: String in kn:
		knobs[k] = kn[k]
	visuals = bool(opts.get("visuals", false))
	async_step = bool(opts.get("async_step", async_step))
	ladder = ValleyMatterLadder.new().load_from(data.budgets)
	bus = CommandBus.new(slots)
	m9_bridge = _M9Bridge.new(int(opts.get("seed", 909)), opts.get("composer", null), opts.get("law_morph", null))
	m9_bridge.sync_knobs(knobs)
	return self


## Live wiring: the Chronicle deed path of a ValleySession (QuestDirector.submit_deed_for_slot).
func bind_session(session: Object) -> void:
	if session == null:
		return
	_session_w = weakref(session)
	_JourneyKnobs.apply_caster(knobs, _JourneyKnobs.overrides_of(session))   # the journey's magic and fire knobs (c-config)
	settlement_id = int(session.get("active_settlement_id"))
	fire_wind.world_seed = int(session.get("world_seed")) if session.get("world_seed") != null else 1
	var sess_bridge: Variant = session.get("m9_spell_bridge")
	if sess_bridge is _M9Bridge:
		m9_bridge = sess_bridge as _M9Bridge
	if m9_bridge != null:
		var m9w: Variant = session.get("m9_world")
		if m9w is M9WorldState:
			m9_bridge.bind_m9_world(m9w as M9WorldState)
		m9_bridge.sync_knobs(knobs)
	deed_submit = func(player_slot: int, action: String, params: Dictionary) -> Dictionary:
		var qd: Object = session.get("quest_director")
		var ch: Object = session.get("chronicle")
		if qd == null or ch == null:
			return {"ok": false, "error": "session not booted"}
		return qd.call(&"submit_deed_for_slot", ch, player_slot, action, params, session.get("quest_log"))


## The slot's own counter, as for every sender (CommandSource): one refused cast, or a body joined anew, used to leave this caster
## ahead or behind for good, and every cast after it was refused.
func _next_seq(player_slot: int) -> int:
	return int(slots.row(player_slot).get("last_client_seq", 0)) + 1


# ------------------------------------------------------------------ players and spell choice

## A player slot and its body. getter () -> Vector3 gives the body's feet in world metres.
func register_player(player_slot: int, actor_id: int, person_id: int = 0, getter: Callable = Callable()) -> void:
	players[player_slot] = {actor = actor_id, person = person_id, getter = getter}
	slots.join(actor_id, 0, player_slot)
	bus.register_actor(actor_id, _execute)
	if not selection.has(player_slot):
		selection[player_slot] = 0
	if m9_bridge != null:
		m9_bridge.ensure_slot(player_slot)
	for s in sites:
		_add_player_body(s, player_slot)


## Composes an M9 recipe (all 7 schools x all 7 forms) into `player_slot`'s spellbook.
func compose_spell(
	player_slot: int,
	substance: String,
	form: String,
	modifiers: Array = [],
	opts: Dictionary = {}
) -> Dictionary:
	if m9_bridge == null:
		m9_bridge = _M9Bridge.new()
	m9_bridge.sync_knobs(knobs)
	return m9_bridge.compose_for_slot(player_slot, substance, form, modifiers, opts)


func spellbook_of(player_slot: int) -> Array[Dictionary]:
	return m9_bridge.spellbook_of(player_slot) if m9_bridge != null else []


func select_composed_spell(player_slot: int, index: int) -> Dictionary:
	return m9_bridge.select_composed(player_slot, index) if m9_bridge != null else {}


## Evaluates M9 ward mitigation at `world_point` against `incoming_substance` damage.
func evaluate_ward(world_point: Vector3, incoming_substance: String, raw_damage: float) -> Dictionary:
	if m9_bridge == null:
		return {"ok": true, "warded": false, "final_damage": raw_damage}
	var site := site_near(world_point)
	# cloud SK magic: with no site here, the wards that stand on open ground answer (SpellField)
	var res := m9_bridge.evaluate_ward_mitigation(site.site_id if site != null else _M9Bridge.WORLD_SITE,
		site.to_local(world_point) if site != null else world_point, incoming_substance, raw_damage)
	if bool(res.get("warded", false)):
		ward_turned.emit(int(res.ward_id), world_point, res)
	return res


func export_m9_state() -> Dictionary:
	return m9_bridge.export_state_dict() if m9_bridge != null else {}


func import_m9_state(raw: Variant) -> Dictionary:
	if m9_bridge == null:
		m9_bridge = _M9Bridge.new()
	return m9_bridge.import_state_dict(raw)


## The spells `player_slot` can select: the three SPELLS, then every catalogue spell (data/magic/spells.json, so a
## data pack's rows too) the player has learned from an errand on the notice board (ValleyErrands.learned_spells).
## A learned spell is the same catalogue id for the bolt and the touch; MagicSystem refuses what the slot cannot cast.
## Then (cloud SK magic) the spells written in the slot's own book: {composed = index in the book, recipe}.
func spells_of(player_slot: int) -> Array:
	var out := _known_spells(player_slot)
	if m9_bridge != null:
		var book := m9_bridge.spellbook_of(player_slot)
		for i in book.size():
			var sub := String(book[i].get("substance", ""))
			out.append({name = ValleyMagicLife.spell_name(book[i]), bolt = "", touch = "", composed = i, recipe = book[i],
				element = String(ELEMENT_OF_SUBSTANCE.get(sub, sub)), school = sub})
	return out


func _known_spells(player_slot: int) -> Array:
	var out: Array = SPELLS.duplicate()
	var s: Object = _session_w.get_ref() if _session_w != null else null
	var board: Object = s.get(&"quest_board") if s != null else null
	if board == null or not board.has_method(&"errand_book"):
		return out
	var learned: Array[String] = board.call(&"errand_book").learned_spells(player_slot)
	if learned.is_empty():
		return out
	var words: Variant = DataRoot.load_json(DataPacks.theme_rel("magic/spells.json"))
	var names: Dictionary = (words as Dictionary).get("spells", {}) if words is Dictionary else {}
	for sid: String in learned:
		var row: Dictionary = data.spell(sid) if data != null else {}
		if row.is_empty():
			continue
		var sub := String(row.get("substance", ""))
		var nm: Variant = names.get(sid, {})
		out.append({name = String((nm as Dictionary).get("name", sid)) if nm is Dictionary else sid, bolt = sid, touch = sid,
			element = String(ELEMENT_OF_SUBSTANCE.get(sub, sub)), school = sub, learned = true})
	return out


func select_spell(player_slot: int, index: int) -> Dictionary:
	var book := spells_of(player_slot)
	var i := posmod(index, book.size())
	selection[player_slot] = i
	if book[i].has("composed"):
		m9_bridge.select_composed(player_slot, int(book[i].composed))
	spell_selected.emit(player_slot, i, String(book[i].name))
	return book[i]


func cycle_spell(player_slot: int, step := 1) -> Dictionary:
	return select_spell(player_slot, int(selection.get(player_slot, 0)) + step)


func spell_of(player_slot: int) -> Dictionary:
	var book := spells_of(player_slot)
	return book[posmod(int(selection.get(player_slot, 0)), book.size())]


## The staff tracer's colour key for the slot's spell (combat/ranged_arrow_projectile.gd SPELL_COLORS).
func element_of(player_slot: int) -> String:
	return String(spell_of(player_slot).element)


## The line a player reads when MagicSystem refuses a cast. Its reasons are for logs and tests ("too many cells
## (120 > 50)", "op paint not available yet (p2)"); the toast says what it means in the world.
static func refusal_line(why: String) -> String:
	var w := why.strip_edges().to_lower()
	if w in ["rot_today", "bowl"]:              # cloud SK magic: the theme's words (magic/walked.json)
		var d: Variant = DataPacks.theme_json("magic/walked.json")
		return String(((d as Dictionary).get("refuse", {}) as Dictionary).get("cast_" + w, "")) if d is Dictionary else ""
	if w.begins_with(ScreenWords.w(NO_MAGIC)):
		return ScreenWords.w("valley.spell_caster.nothing_answers_there_is_no")
	if w.begins_with("not enough will"):
		return ScreenWords.w("valley.spell_caster.the_spell_fizzles_your_will_is")
	if w.begins_with("too many cells"):
		return ScreenWords.w("valley.spell_caster.the_spell_fizzles_the_working")
	if w.begins_with("rank too low"):
		return ScreenWords.w("valley.spell_caster.the_spell_fizzles_that_working")
	if w.begins_with("caster is down"):
		return ScreenWords.w("valley.spell_caster.no_spell_answers_while_you_are")
	if w.begins_with("school disabled") or w.begins_with("op ") or w.begins_with("unknown spell"):
		return ScreenWords.w("valley.spell_caster.the_spell_fizzles_that_art_does")
	return ScreenWords.w("valley.spell_caster.the_spell_fizzles")


# ------------------------------------------------------------------ cloud SK: the magic skills' perks

## cloud SK: the bound session's skill book (null in a rig with no session: every perk then reads as none).
func sk_book() -> SkillBook:
	var s: Object = _session_w.get_ref() if is_instance_valid(_session_w) else null
	return LoreSk.book(s)


## cloud SK: the tree skill ("elements" or "mysteries") whose data lists `substance` among its schools, or "".
static func sk_skill_of(b: SkillBook, substance: String) -> String:
	if b == null or substance == "":
		return ""
	for sid: Variant in b.skills:
		var sk: Dictionary = b.skills[sid]
		if String(sk.get("kind", "")) == "magic" and (sk.get("schools", []) as Array).has(substance):
			return String(sid)
	return ""


## cloud SK: the slot's value of the key `<skill of substance><suffix>` (".will_cost_mult", ".overcast_add",
## ".backlash_mult", ".bolt_damage_mult"); `ident` when there is no book or the substance belongs to no magic skill.
static func sk_school_fx(b: SkillBook, player_slot: int, substance: String, suffix: String, ident: float) -> float:
	var sk := sk_skill_of(b, substance)
	if sk == "" or not b.effect_keys.has(sk + suffix):
		return ident
	return b.fx(player_slot, sk + suffix)


## cloud SK: how deep into Will debt a cast of `substance` may go, as a share of the pool (0.5 without a perk).
static func sk_debt_floor(b: SkillBook, player_slot: int, substance: String) -> float:
	return 0.5 + sk_school_fx(b, player_slot, substance, ".overcast_add", 0.0)


## cloud SK act (elements.act_blood): (slot, hp, pay) -> bool, the caster's own blood for the Will that is not there
## (SkActs sets it: the body is the scene's). `hand_mult`: what a spell from the bare hand costs (LivingValley).
var blood_fn: Callable = Callable()
var hand_mult := 1.0


## The health a cast of `sub` short by `short` Will would take, and takes it when `pay`. False: refused as ever.
func sk_blood(ps: int, sub: String, short: float, pay: bool) -> bool:
	if not blood_fn.is_valid() or sk_school_fx(sk_book(), ps, sub, ".act_blood", 0.0) < 1.0:
		return false
	return bool(blood_fn.call(ps, clampf(4.0 + 0.5 * short, 5.0, 25.0), pay))


## cloud SK: Will's comeback for a slot: {rate_mult (mysteries.will_regen_mult), wait_s (3 s x
## mysteries.regen_wait_mult)}.
static func sk_regen(b: SkillBook, player_slot: int) -> Dictionary:
	if not is_instance_valid(b) or player_slot < 0:
		return {"rate_mult": 1.0, "wait_s": 3.0}
	return {"rate_mult": b.fx(player_slot, "mysteries.will_regen_mult"), "wait_s": 3.0 * b.fx(player_slot, "mysteries.regen_wait_mult")}


## cloud SK: the size of a slot's Will pool: MagicSystem's 74 x mysteries.will_pool_mult.
static func sk_pool_max(b: SkillBook, player_slot: int) -> float:
	return 74.0 * (b.fx(player_slot, "mysteries.will_pool_mult") if is_instance_valid(b) and player_slot >= 0 else 1.0)


# ------------------------------------------------------------------ sites

## Adds a matter site for one valley building. opts as ValleyMatterSite.build (id, seed, xf, owner, ...).
## Builds it here (a cottage takes seconds: its grammar, then MatterSim settling every brick) unless a worker thread
## is already building it (prewarm), in which case this waits for that build.
func add_site(opts: Dictionary) -> ValleyMatterSite:
	var sid := String(opts.get("id", ""))
	for s in sites:
		if s.site_id == sid:
			return s
	if _pending.has(sid):
		return _finish_pending(sid)
	for other: String in _pending.keys():   # the shared registry is written while a site is built: one at a time
		_finish_pending(other)
	for s in sites:
		if s.site_id == sid:
			return s
	if sites.size() >= MAX_SITES:
		join_step()                       # built here and now: the caller waits in any case
		if not _drop_cold_site():
			return null
	return _attach_site(ValleyMatterSite.new().build(_site_opts(opts)))


func _site_opts(opts: Dictionary) -> Dictionary:
	var o := opts.duplicate()
	o["registry"] = registry
	o["focus_radius_m"] = float(knobs["perf.matter_radius_m"])
	if not o.has("owner"):
		o["owner"] = settlement_id
	return o


## Live: starts building the site of the valley cottage nearest `world_p` (within PREWARM_M) on a worker thread.
## One build at a time; the registry is shared, so two builds never run together.
func prewarm_near(world_p: Vector3) -> String:
	if not _pending.is_empty() or (plan_sites.is_empty() and not own_sites.is_valid()):
		return ""
	var pick := _nearest_plan_site(world_p, PREWARM_M)
	if pick.is_empty():
		return ""
	var sid := String(pick["id"])
	for s in sites:
		if s.site_id == sid:
			return ""
	if not _has_room():
		var nearer := false
		for s in sites:
			nearer = nearer or s.xf.origin.distance_to(world_p) <= PREWARM_M
		if nearer or not _drop_cold_site():
			return ""
	return sid if _start_build(pick) else ""


## Starts building a plan site on a worker thread (one build at a time). Returns false when one is already running.
func _start_build(pick: Dictionary) -> bool:
	if not _pending.is_empty():
		return false
	if not _has_room() and not _drop_cold_site():
		return false
	var sid := String(pick["id"])
	var o := _site_opts(_plan_opts(pick))
	var site := ValleyMatterSite.new()
	var holder := {}
	var want_meshes := visuals and async_step
	var task := WorkerThreadPool.add_task(func() -> void:
		site.build(o)
		if want_meshes:
			holder["meshes"] = ValleyMatterView.build_all(site.region), false, ScreenWords.w("valley.spell_caster.valley_matter_site"))
	_pending[sid] = {task = task, site = site, holder = holder}
	return true


func _plan_opts(pick: Dictionary) -> Dictionary:
	if String(pick["type"]) == "works":     # lane DG: what a player raised
		return {id = String(pick["id"]), kind = "works", seed = 0, works = own_job.call(pick)}
	return {id = String(pick["id"]), kind = String(pick["type"]), seed = int(pick["seed"]), xf = site_xf(pick), home = pick.get("home", {})}


## Lane DG: the live site whose box holds `world_p`, or null; and the player's house there woken on a worker.
func site_holding(world_p: Vector3) -> ValleyMatterSite:
	for s in sites:
		if s.contains_local(s.to_local(world_p)):
			return s
	return null


func wake_near(world_p: Vector3) -> void:
	if not _pending.is_empty() or not own_sites.is_valid():
		return
	var best := {}
	for r: Dictionary in own_sites.call(world_p, 1.0):
		if best.is_empty() or float(r["near"]) < float(best["near"]):
			best = r
	for s in sites:
		if not best.is_empty() and s.site_id == String(best["id"]):
			return
	if not best.is_empty():
		_start_build(best)


func _finish_pending(sid: String) -> ValleyMatterSite:
	var p: Dictionary = _pending[sid]
	WorkerThreadPool.wait_for_task_completion(int(p.task))
	_pending.erase(sid)
	return _attach_site(p.site, (p.holder as Dictionary).get("meshes", {}))


func _poll_pending() -> void:
	for sid: String in _pending.keys():
		if WorkerThreadPool.is_task_completed(int(_pending[sid].task)):
			_finish_pending(sid)


func _nearest_plan_site(world_p: Vector3, reach: float) -> Dictionary:
	var pick := {}
	var bd := reach
	for st: Dictionary in plan_sites:
		if String(st.get("kind", "")) != "structure" or not SITE_TYPES.has(String(st.get("type", ""))):
			continue
		var p2: Vector2 = st["pos"]
		var d := Vector2(world_p.x, world_p.z).distance_to(p2)
		if d < bd:
			bd = d
			pick = st
	if own_sites.is_valid():
		for r: Dictionary in own_sites.call(world_p, bd):
			if float(r["near"]) < bd:
				bd = float(r["near"])
				pick = r
	return pick


func _attach_site(site: ValleyMatterSite, meshes: Dictionary = {}) -> ValleyMatterSite:
	var magic := MagicSystem.new(data, site.region, site.actors, site.deeds)
	magic.apply_knobs(knobs)
	magic.will = will
	magic.knobs["magic.will_regen"] = 0.0     # Will is the caster's (charge_will / _regen_will), with or without a site
	magic.cast_refused.connect(func(actor: int, spell: String, why: String) -> void:
		cast_refused.emit(_slot_of_actor(actor), spell, why))
	site.fire.mode = StringName(String(knobs["sim.fire_response"]))
	site.fire.response_delay_s = maxf(0.0, float(knobs["sim.fire_response_delay_s"]))
	site.fire.drive_bodies = drive_bodies
	site.deeds.sink = func(d: Dictionary) -> void: _on_deed(site, d)
	site.watch.route_opened.connect(func(n: StringName, info: Dictionary) -> void: route_opened.emit(site.site_id, n, info))
	sites.append(site)
	magic_of[site.site_id] = magic
	for ps: int in players:
		_add_player_body(site, ps)
	for rid: int in residents:
		_maybe_add_resident(site, rid)
	if visuals:
		_add_view(site, magic, meshes)
	site_added.emit(site)
	return site


## The site whose box holds a world point, else the nearest within `reach` metres of its centre (or null).
func site_near(world_p: Vector3, reach := SITE_REACH_M) -> ValleyMatterSite:
	var best: ValleyMatterSite = null
	var bd := reach
	for s in sites:
		if s.contains_local(s.to_local(world_p)):
			return s
		var d := s.xf.origin.distance_to(world_p)
		if d <= bd:
			bd = d
			best = s
	return best


## Live: the site for the valley cottage nearest a world point, or null when none is near or it is not built yet.
## With `sync_build` off (the default) a missing site is started on a worker thread and this cast has no matter
## effect (a cottage takes seconds to wake: a frame must never wait for it); prewarm normally has it ready first.
func ensure_site_near(world_p: Vector3) -> ValleyMatterSite:
	var s := site_near(world_p)
	if s != null:
		return s
	var pick := _nearest_plan_site(world_p, SITE_REACH_M)
	if pick.is_empty():
		return null
	if sync_build:
		return add_site(_plan_opts(pick))
	_start_build(pick)
	return null


## Cloud WE: the wind is bringing fire to this building, so it wakes (on a worker thread, or here with `sync_build`).
func wake_plan_site(st: Dictionary) -> void:
	if sync_build:
		add_site({id = String(st["id"]), kind = String(st["type"]), seed = int(st["seed"]), xf = site_xf(st)})
	elif not _pending.has(String(st["id"])):
		_start_build(st)


## A site plan row's local -> world transform (voxel_overworld.gd: Basis(UP, rot * PI / 2), ground height).
func site_xf(st: Dictionary) -> Transform3D:
	var p2: Vector2 = st["pos"]
	var y := float(st["y"]) if st.has("y") else (float(ground_fn.call(p2.x, p2.y)) if ground_fn.is_valid() else 0.0)
	return Transform3D(Basis(Vector3.UP, float(int(st.get("rot", 0))) * PI * 0.5), Vector3(p2.x, y, p2.y))


func _drop_cold_site() -> bool:
	for s in sites:
		if s != _leaving and _is_cold(s):
			if _job.is_empty():
				remove_site(s)
			else:
				_leaving = s              # a worker is stepping it: it goes when that step is in (_tick_async), and no frame waits for it
			return true
	return false


func _is_cold(s: ValleyMatterSite) -> bool:
	if fire_wind.heat.has(s.site_id) or s.region.tick - s.lit_tick < 120:
		return false                      # sparks are on it, or it has just been lit and nobody has seen the flame yet
	var magic: MagicSystem = magic_of[s.site_id]
	return s.watch.fires.is_empty() and magic.bolts.is_empty() and magic.casts.is_empty()


## Whether another site may stand: one that is about to go does not count.
func _has_room() -> bool:
	return sites.size() - int(_leaving != null) < MAX_SITES


## The site that was to go when its step was in, unless somebody has cast on it since.
func _let_leave() -> void:
	var s := _leaving
	_leaving = null
	if s != null and sites.has(s) and _is_cold(s):
		remove_site(s)


func remove_site(s: ValleyMatterSite) -> void:
	if s == _leaving:
		_leaving = null
	join_step()                         # the worker may be stepping it
	sites.erase(s)
	magic_of.erase(s.site_id)
	_lod.erase(s.site_id)
	_fluid_pending.erase(s.site_id)
	if views.has(s.site_id):
		(views[s.site_id] as Node).queue_free()
		views.erase(s.site_id)
	site_removed.emit(s)
	s.dispose()


func _add_player_body(site: ValleyMatterSite, player_slot: int) -> void:
	var p: Dictionary = players[player_slot]
	var g: Callable = p.getter
	var info := {}
	if g.is_valid():
		info["getter"] = func() -> Vector3: return site.to_local(g.call())
	site.actors.register(int(p.actor), site.to_local(g.call()) if g.is_valid() else site.yard(0.0, 3.0), info)


## A resident who may see a fire and respond (FireResponse responder). info: {bold 0..100, role}.
func add_resident(resident_id: int, world_pos: Vector3, info: Dictionary = {}) -> void:
	residents[resident_id] = {pos = world_pos, info = info, site = ""}
	for s in sites:
		_maybe_add_resident(s, resident_id)


## The resident is let go by whichever house had them: they are free to be called to another. Nobody who has his hands full.
func release_resident(rid: int) -> bool:
	var r: Dictionary = residents.get(rid, {})
	if r.is_empty():
		return true
	for s in sites:
		if s.site_id == String(r.site):
			if StringName(str((s.fire.responders.get(rid, {}) as Dictionary).get("state", &"idle"))) != &"idle":
				return false
			s.fire.responders.erase(rid)
			s.fire.intents.erase(rid)
			s.actors.unregister(rid)
	residents.erase(rid)
	return true


func _maybe_add_resident(site: ValleyMatterSite, rid: int) -> void:
	var r: Dictionary = residents[rid]
	if String(r.site) != "" or site.xf.origin.distance_to(r.pos) > RESIDENT_REACH_M:
		return
	r.site = site.site_id
	var bold := int(r.info.get("bold", 50))
	site.actors.register(rid, site.to_local(r.pos), {traits = {bold = bold}})
	site.fire.add_responder(rid, {bold = bold, role = StringName(String(r.info.get("role", "")))})


## Where a resident's body is now (world), and what the fire response wants of them ({} when idle or unknown).
func resident_state(rid: int) -> Dictionary:
	var r: Dictionary = residents.get(rid, {})
	if r.is_empty() or String(r.site) == "":
		return {}
	for s in sites:
		if s.site_id == String(r.site):
			var resp: Dictionary = s.fire.responders.get(rid, {})
			var it: Dictionary = s.fire.intents.get(rid, {})
			return {state = resp.get("state", &"idle"), kind = it.get("kind", &"idle"), looks = s.to_world(resp["looks"]) if resp.has("looks") else Vector3.INF,
				pos = s.to_world(s.actors.position_of(rid)),
				target = s.to_world(it.get("target", s.actors.position_of(rid)) as Vector3), carrying = bool(resp.get("carrying", false))}
	return {}


## The valley moved a resident who is not responding: keep their body where they are.
func set_resident_position(rid: int, world_pos: Vector3) -> void:
	var r: Dictionary = residents.get(rid, {})
	if r.is_empty():
		return
	r.pos = world_pos
	for s in sites:
		if s.site_id == String(r.site):
			s.actors.set_position(rid, s.to_local(world_pos))


# ------------------------------------------------------------------ casting

## True in a journey begun without magic (New Journey: systems.magic off, or magic.prevalence none).
func magic_silent() -> bool:
	return not bool(knobs.get("systems.magic", true)) or String(knobs.get("magic.prevalence", "common")) == "none"


## Casts the slot's selected spell from `world_origin` (the hand) at `world_point` (the crosshair point).
## A bolt or touch that lands on no matter site has no matter effect (the staff tracer still flies).
## Returns {ok, matter, spell, element, site, why}.
func cast(player_slot: int, world_origin: Vector3, world_point: Vector3, touch := false) -> Dictionary:
	var sp := spell_of(player_slot)
	var spell := String(sp.touch if touch else sp.bolt)
	var out := {ok = false, matter = false, spell = spell, element = String(sp.element), school = String(sp.school),
		site = "", why = ""}
	if magic_silent():
		out.why = ScreenWords.w(NO_MAGIC)
		cast_refused.emit(player_slot, spell, ScreenWords.w(NO_MAGIC))
		cast_submitted.emit(player_slot, out)
		return out
	var p: Dictionary = players.get(player_slot, {})
	if p.is_empty():
		out.why = ScreenWords.w("valley.spell_caster.slot_has_no_body", {"player_slot": player_slot})
		return out
	var site := ensure_site_near(world_point) if not plan_sites.is_empty() or own_sites.is_valid() else site_near(world_point)
	# Will is spent on every cast, whether or not it lands on a matter site (a bolt in the barrow costs the same as one
	# at a cottage). A site's own MagicSystem checks the cast first, so a cast it would refuse costs nothing.
	var pre := (magic_of[site.site_id] as MagicSystem)._validate(int(p.actor), data.spell(spell)) if site != null else _validate_free(spell)
	if pre == "":
		pre = _hand_refuses(player_slot, String(sp.school))   # cloud SK magic
	if pre == "":
		var charged := charge_will(int(p.actor), spell)
		pre = String(charged.why)
		out["will_over"] = float(charged.get("over", 0.0))
	out["will"] = float(will_of(int(p.actor)).cur)
	if pre != "":
		out.why = pre
		cast_refused.emit(player_slot, spell, pre)
		cast_submitted.emit(player_slot, out)
		return out
	if site == null:
		out.ok = true
		out.why = ScreenWords.w("valley.spell_caster.still_waking") if not _pending.is_empty() else ScreenWords.w("valley.spell_caster.no_matter_here")
		cast_submitted.emit(player_slot, out)
		return out
	var n := _next_seq(player_slot)
	# cloud SK: the slot's backlash_mult for this school scales the overspend MagicSystem rolls backlash on.
	var sk_over := float(out.will_over) * sk_school_fx(sk_book(), player_slot, String(data.spell(spell).get("substance", sp.school)), ".backlash_mult", 1.0)
	var args := {spell = spell, point = site.to_local(world_point), origin = site.to_local(world_origin), site = site.site_id,
		will_over = sk_over}
	var why := bus.submit(GameCommand.make(int(p.actor), &"cast", args, player_slot, n))
	if why == "":
		bus.flush()
	out.ok = why == ""
	out.matter = why == ""
	out.site = site.site_id
	out.why = why
	cast_submitted.emit(player_slot, out)
	return out


## Casts a composed M9 spell (any of the 7 schools x 7 forms: touch, bolt, cone, wave, rune, ward, aura)
## through this caster's CommandBus (`cast_composed`) directly onto the target matter site.
func cast_composed(
	player_slot: int,
	world_origin: Vector3,
	world_point: Vector3,
	recipe_in: Variant = null,
	opts: Dictionary = {}
) -> Dictionary:
	if m9_bridge == null:
		m9_bridge = _M9Bridge.new()
	m9_bridge.sync_knobs(knobs)
	var recipe: Dictionary = {}
	if recipe_in is Dictionary:
		recipe = recipe_in as Dictionary
	elif recipe_in is int:
		recipe = m9_bridge.select_composed(player_slot, int(recipe_in))
	else:
		recipe = m9_bridge.selected_composed_of(player_slot)
	var sub := String(recipe.get("substance", ""))
	var form := String(recipe.get("form", ""))
	var out := {
		"ok": false, "matter": false, "substance": sub, "form": form,
		"display_name": String(recipe.get("display_name", "")), "site": "", "why": "",
	}
	if magic_silent():                                      # a written spell is no exception (cast says the same)
		out["why"] = ScreenWords.w(NO_MAGIC)
		cast_refused.emit(player_slot, String(out["display_name"]), ScreenWords.w(NO_MAGIC))
		return out
	var p: Dictionary = players.get(player_slot, {})
	if p.is_empty():
		out["why"] = ScreenWords.w("valley.spell_caster.slot_has_no_body", {"player_slot": player_slot})
		return out
	var site := ensure_site_near(world_point) if not plan_sites.is_empty() or own_sites.is_valid() else site_near(world_point)
	var actor_id := int(p.actor)
	var body := site.actors.body(actor_id) if (site != null and site.actors != null) else {}
	var pre := m9_bridge.validate_recipe(recipe, knobs, body)
	if pre == "":
		pre = _hand_refuses(player_slot, sub)                 # cloud SK magic
	if pre == "":
		var charged := _charge_will_cost(actor_id, float(recipe.get("will_cost", 1.0)), sub)
		pre = String(charged.why)
		out["will_over"] = float(charged.get("over", 0.0))
	out["will"] = float(will_of(actor_id).cur)
	if pre != "":
		out["why"] = pre
		cast_refused.emit(player_slot, String(recipe.get("id", sub + "_" + form)), pre)
		cast_submitted.emit(player_slot, out)
		return out
	if site == null:
		out["ok"] = true
		out["why"] = ScreenWords.w("valley.spell_caster.still_waking") if not _pending.is_empty() else ScreenWords.w("valley.spell_caster.no_matter_here")
		form_cast.emit(player_slot, sub, form, world_origin, world_point, out)
		cast_submitted.emit(player_slot, out)
		return out
	var n := _next_seq(player_slot)
	var args := {
		"substance": sub,
		"form": form,
		"modifiers": (recipe.get("modifiers", []) as Array).duplicate(),
		"reagent": String(recipe.get("bound_reagent", "")),
		"rank": int(recipe.get("rank", 3)),
		"biome_mult": float(opts.get("biome_mult", 1.0)),
		"point": site.to_local(world_point),
		"origin": site.to_local(world_origin),
		"site": site.site_id,
		# cloud SK: the slot's backlash_mult for this school scales the overspend the bridge rolls backlash on.
		"will_over": float(out.get("will_over", 0.0)) * sk_school_fx(sk_book(), player_slot, sub, ".backlash_mult", 1.0),
	}
	_last_composed_exec = {}
	var why := bus.submit(GameCommand.make(actor_id, _M9Bridge.OP_CAST_COMPOSED, args, player_slot, n))
	if why == "":
		bus.flush()
	var ex_ok := why == "" and bool(_last_composed_exec.get("ok", false))
	out["ok"] = ex_ok
	out["matter"] = ex_ok
	out["site"] = site.site_id
	out["why"] = why if why != "" else String(_last_composed_exec.get("error", ""))
	if ex_ok:
		out["exec"] = _last_composed_exec.duplicate(true)
		composed_cast_executed.emit(player_slot, _last_composed_exec.duplicate(true))
		form_cast.emit(player_slot, sub, form, world_origin, world_point, out)
	cast_submitted.emit(player_slot, out)
	return out


## cloud SK magic: a school that does not answer this hand today ("" = it does), asked before any Will is paid.
func _hand_refuses(player_slot: int, school: String) -> String:
	if school != "sanctity" or _session_w == null:
		return ""
	var s: Object = _session_w.get_ref()
	var gs := s.get(&"game_session") as GameSession if s != null else null
	var c := gs.get_subsystem(SpellCraft.SUB_NAME) as SpellCraft if gs != null else null   # (only looked at: a rig without it has no such rule)
	if c != null and c.has_mark(player_slot, "bowl"):
		return "bowl"                          # what the altar drank from is not heard (PlaceMagic)
	return "rot_today" if c != null and c.rot_today(player_slot) else ""



## cloud SK magic: sanctity's price: no Will comes back to this caster for `seconds`, whatever he casts meanwhile.
func hush_will(actor_id: int, seconds: float) -> void:
	var w := will_of(actor_id)
	w["hushed_until"] = maxf(float(w.get("hushed_until", -1e9)), _will_t + seconds)


func hush_left(actor_id: int) -> float:
	return maxf(0.0, float(will_of(actor_id).get("hushed_until", -1e9)) - _will_t)


func _charge_will_cost(actor_id: int, base_cost: float, substance := "") -> Dictionary:
	var w := will_of(actor_id)
	var cost := maxf(0.0, base_cost) * float(knobs["magic.cost_scale"])
	# cloud SK: the caster's magic skill (by the school) prices the cast and sets how deep into debt it may go.
	var b := sk_book()
	var ps := _slot_of_actor(actor_id)
	cost *= sk_school_fx(b, ps, substance, ".will_cost_mult", 1.0)
	var room := maxf(0.0, float(w.cur) + sk_debt_floor(b, ps, substance) * float(w.max))
	if cost > room:
		if not sk_blood(ps, substance, cost - room, true):
			return {why = ScreenWords.w("valley.spell_caster.not_enough_will"), cost = cost, over = 0.0}
		cost = room                                # cloud SK act: what Will there is, and blood for the rest
	var over := maxf(0.0, cost - float(w.cur))
	w.cur = float(w.cur) - cost
	w.last_cast = _will_t
	return {why = "", cost = cost, over = over}


## Bus executor for ops `cast` and `cast_composed` (every player actor registers it).
func _execute(cmd: GameCommand) -> void:
	var sid := String(cmd.args.get("site", ""))
	if cmd.op == _M9Bridge.OP_CAST_COMPOSED:
		if m9_bridge == null:
			return
		var target_site: ValleyMatterSite = null
		for s in sites:
			if s.site_id == sid:
				target_site = s
				break
		if target_site == null:
			_last_composed_exec = {"ok": false, "error": "site not loaded"}
			return
		_last_composed_exec = m9_bridge.execute_on_site(cmd, target_site, knobs, will_of(cmd.actor_id))
		return
	var magic: MagicSystem = magic_of.get(sid, null)
	if magic == null:
		return
	magic.execute(cmd)                  # a refusal comes back through magic.cast_refused (connected in add_site)


# ------------------------------------------------------------------ Will (every cast, with or without a matter site)

## The actor's Will pool (shared with every site's MagicSystem: same dictionary).
func will_of(actor_id: int) -> Dictionary:
	if not will.has(actor_id):
		will[actor_id] = {cur = 74.0, max = 74.0, last_cast = -1e9}   # MagicSystem.will_of's default pool
	# cloud SK: the caster's mysteries.will_pool_mult sets the pool's size (sk_pool_max); Will held is kept within it.
	var w: Dictionary = will[actor_id]
	# cloud SK magic: less what the spells bound to his blades keep back (SpellBinding).
	var ps := _slot_of_actor(actor_id)
	var mx := maxf(1.0, sk_pool_max(sk_book(), ps) - SpellBinding.held_will(_session_w.get_ref() if is_instance_valid(_session_w) else null, ps))
	if not is_equal_approx(float(w.max), mx):
		w.max = mx
		w.cur = minf(float(w.cur), mx)
	return w


## True when the slot's readied bolt would be refused for Will (charge_will's own rule), so the staff strikes instead.
func will_short(player_slot: int) -> bool:
	var p: Dictionary = players.get(player_slot, {})
	if p.is_empty():
		return false
	var w := will_of(int(p.actor))
	var readied := spell_of(player_slot)
	var row: Dictionary = readied.recipe if readied.has("recipe") else data.spell(String(readied.bolt))
	var cost := _row_cost(row) * float(knobs["magic.cost_scale"])
	# cloud SK: the same price and debt floor charge_will uses.
	var b := sk_book()
	var sub := String(row.get("substance", ""))
	cost *= sk_school_fx(b, player_slot, sub, ".will_cost_mult", 1.0)
	var short := cost - maxf(0.0, float(w.cur) + sk_debt_floor(b, player_slot, sub) * float(w.max))
	return short > 0.0 and not sk_blood(player_slot, sub, short, false)


## cloud SK magic: what a row costs in the valley: the walked price of its school and shape (SpellCraft.will_cost), else the
## catalogue's own, which goes by the matter the spell moves. A written spell carries its price (ValleyM9SpellBridge.cost_fn).
func _row_cost(row: Dictionary) -> float:
	var c := -1.0 if row.has("recipe_hash") else SpellCraft.will_cost(String(row.get("substance", "")), String(row.get("form", "")))
	return c if c >= 0.0 else float(row.get("will_cost", 0.0))


## Spends a spell's Will for `actor_id` (MagicSystem's rule: overcast into debt down to -50 % of the pool, refused
## below). Returns {why ("" or "not enough will"), cost, over (the overspend: MagicSystem's backlash chance)}.
func charge_will(actor_id: int, spell_id: String) -> Dictionary:
	var row := data.spell(spell_id)
	var w := will_of(actor_id)
	var cost := _row_cost(row) * float(knobs["magic.cost_scale"])
	# cloud SK: the caster's magic skill (by the school) prices the cast and sets how deep into debt it may go.
	var b := sk_book()
	var ps := _slot_of_actor(actor_id)
	var sub := String(row.get("substance", ""))
	cost *= sk_school_fx(b, ps, sub, ".will_cost_mult", 1.0) * hand_mult
	var room := maxf(0.0, float(w.cur) + sk_debt_floor(b, ps, sub) * float(w.max))
	if cost > room:
		if not sk_blood(ps, sub, cost - room, true):
			return {why = ScreenWords.w("valley.spell_caster.not_enough_will"), cost = cost, over = 0.0}
		cost = room                                # cloud SK act: what Will there is, and blood for the rest
	var over := maxf(0.0, cost - float(w.cur))
	w.cur = float(w.cur) - cost
	w.last_cast = _will_t
	return {why = "", cost = cost, over = over}


## A cast with no matter site under it: the checks MagicSystem makes that do not need a site (known spell, school, rank
## and cell caps; the default rank 5).
func _validate_free(spell_id: String) -> String:
	var row := data.spell(spell_id)
	if row.is_empty():
		return ScreenWords.w("valley.spell_caster.unknown_spell")
	var schools: Array = knobs.get("magic.schools", ["heat", "cold", "charge", "water", "earth", "sanctity"])
	if not schools.has(row.substance):
		return ScreenWords.w("valley.spell_caster.school_disabled")
	var cap := mini(int(knobs["magic.cell_cap"]), data.rank_cap(5))
	if int(row.get("cells_touched", 0)) > cap:
		return ScreenWords.w("valley.spell_caster.too_many_cells", {"cells_touched": int(row.get("cells_touched", 0)), "cap": cap})
	return ""


## Will comes back 3 s after the last cast at 1.5 % of the pool per second (MagicSystem's rule), wherever the caster is.
func _regen_will(dt: float) -> void:
	if will_waits:
		return
	_will_t += dt
	var b := sk_book()
	for id: int in will:
		var w: Dictionary = will_of(id)   # cloud SK: will_of keeps the pool's size (mysteries.will_pool_mult)
		# cloud SK: the caster's mysteries perks (sk_regen): how soon and how fast Will comes back.
		var rg := sk_regen(b, _slot_of_actor(id))
		if _will_t < float(w.get("hushed_until", -1e9)):
			continue                             # cloud SK magic: hush_will
		if _will_t - float(w.last_cast) >= float(rg.wait_s) and float(w.cur) < float(w.max):
			w.cur = minf(float(w.max), float(w.cur) + float(w.max) * 0.015 * float(knobs["magic.will_regen"]) * float(PREVALENCE_WILL.get(String(knobs["magic.prevalence"]), 1.0)) * float(rg.rate_mult) * dt)


# ------------------------------------------------------------------ stepping

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if not _job.is_empty():
			WorkerThreadPool.wait_for_task_completion(int(_job.task))
			_job = {}
		for sid: String in _pending:
			WorkerThreadPool.wait_for_task_completion(int(_pending[sid].task))
		_pending.clear()
		for site in sites:
			site.dispose()             # the closures that bind a site to itself (deed sink, body getters) let it go
		sites.clear()
		magic_of.clear()


func _physics_process(delta: float) -> void:
	tick(delta)


func _process(delta: float) -> void:
	var eye := Vector3.ZERO
	if visuals and is_inside_tree():
		var cam := get_viewport().get_camera_3d()
		eye = cam.global_position if cam else Vector3.ZERO
	update_views(eye, delta)


## Main thread, once per drawn frame: brings each site's look up to date (eye = camera, world metres), then closes
## the frame's main-thread matter cost (tick + this) into `main_ms`. Async: swaps in meshes the worker built (never
## touching a sim); sync: MatterView's own time-budgeted remesh.
func update_views(eye: Vector3, delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	for s in sites:
		var v: Node = views.get(s.site_id, null)
		if v == null or v.get_child_count() == 0:
			continue
		var av := v.get_child(0) as ValleyMatterView
		if av != null:
			av.swaps_per_frame = int(ladder.rung().swaps_per_frame)
			av.apply_built(delta)
		elif _job.is_empty():
			var mv := v.get_child(0) as MatterView
			if mv != null:
				mv.update(s.to_local(eye), delta)
	_frame_us += Time.get_ticks_usec() - t0
	main_ms.append(_frame_us / 1000.0)
	_frame_us = 0
	if main_ms.size() > step_keep * 2:
		main_ms = main_ms.slice(main_ms.size() - step_keep * 2)


## Advances the matter at a fixed 30 Hz (sync: at most MAX_STEPS_PER_FRAME steps per call, the rest is dropped;
## async: at most one step in flight, at the ladder's step rate).
func tick(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_time += delta
	_regen_will(delta)
	_in_tick = true
	if not _pending.is_empty():
		_poll_pending()
	if prewarm and (not plan_sites.is_empty() or own_sites.is_valid()):
		_prewarm_t += delta
		if _prewarm_t >= PREWARM_EVERY_S:
			_prewarm_t = 0.0
			for ps: int in players:
				var g: Callable = players[ps].getter
				if g.is_valid() and prewarm_near(g.call()) != "":
					break
	if async_step:
		_tick_async(delta)
		_in_tick = false
		_frame_us += Time.get_ticks_usec() - t0
		return
	_acc += delta
	var n := 0
	while _acc >= STEP_DT and n < MAX_STEPS_PER_FRAME:
		_acc -= STEP_DT
		step_once()
		n += 1
	if n >= MAX_STEPS_PER_FRAME:
		_acc = 0.0
	_in_tick = false
	_frame_us += Time.get_ticks_usec() - t0


## Synchronous step of every live site (tests and the fallback when async_step is off): the same pre / sim / post
## order the async path splits across the worker.
func step_once() -> void:
	if not _in_tick:
		_regen_will(STEP_DT)            # a host (a test) stepping directly: Will's clock runs with the steps
	join_step()
	var t0 := Time.get_ticks_usec()
	var stepping := _pre_step()
	var sim_us := 0
	for s in stepping:
		var ts := Time.get_ticks_usec()
		s.step_matter()
		sim_us += Time.get_ticks_usec() - ts
	_post_step(stepping, {})
	fire_wind.step(self)
	step_ms.append((Time.get_ticks_usec() - t0) / 1000.0)
	sim_ms.append(sim_us / 1000.0)
	_trim()


func _tick_async(delta: float) -> void:
	var dt_step := 1.0 / maxf(1.0, float(ladder.rung().step_hz))
	if not _job.is_empty():
		if not WorkerThreadPool.is_task_completed(int(_job.task)):
			_acc = minf(_acc + delta, dt_step)     # the sim falls behind real time rather than bursting
			return
		join_step()
	_let_leave()
	_acc += delta
	if _acc >= dt_step:
		_acc = minf(_acc - dt_step, dt_step)
		_kick()


## Async: one step for every site that should step now, on a worker thread. The main thread's part (focus points,
## the ladder's knobs, MagicSystem.tick: casts released, bolts flown, impacts written into the sim) runs here first.
func _kick() -> void:
	fire_wind.step(self)                 # between two steps: no worker holds a sim now
	var stepping := _pre_step()
	if stepping.is_empty():
		return
	var eyes := {}
	var e: Vector3 = eye_fn.call() if eye_fn.is_valid() else Vector3.ZERO
	for s in stepping:
		eyes[s.site_id] = s.to_local(e)
		if not _fluid_pending.has(s.site_id):
			_fluid_pending[s.site_id] = {}
	var job := {sites = stepping, eyes = eyes, meshes = visuals, mesh_ms = float(ladder.rung().mesh_ms),
		fluid = _fluid_pending, results = {}, ms = 0.0, sim = 0.0}
	job["task"] = WorkerThreadPool.add_task(_worker_step.bind(job), false, ScreenWords.w("valley.spell_caster.valley_matter_step"))
	_job = job


## Worker thread: MatterSim one tick per site, then the chunk meshes it dirtied (when visuals are on). Touches only
## the sites' regions and this job's dictionary; the main thread does not touch either until join_step().
func _worker_step(job: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	var sim_us := 0
	for s: ValleyMatterSite in job.sites:
		var ts := Time.get_ticks_usec()
		s.step_matter()
		sim_us += Time.get_ticks_usec() - ts
		s.watch.prefetch()              # the building's lattice count for the next watch step, read here, not on the main thread
		if bool(job.meshes):
			job.results[s.site_id] = ValleyMatterView.build_after_step(s.region, job.eyes[s.site_id], float(job.mesh_ms),
				(job.fluid as Dictionary)[s.site_id])
	job.sim = sim_us / 1000.0
	job.ms = (Time.get_ticks_usec() - t0) / 1000.0


## Waits for the step in flight (if any) and takes its results in. Anything that must touch a sim outside the step
## order (removing a site, a test reading cells) calls this first.
func join_step() -> void:
	if _job.is_empty():
		return
	var job := _job
	WorkerThreadPool.wait_for_task_completion(int(job.task))
	_job = {}
	var t0 := Time.get_ticks_usec()
	_post_step(job.sites, job.results)
	var post_ms := (Time.get_ticks_usec() - t0) / 1000.0
	worker_ms.append(float(job.ms))
	post_ms_log.append(post_ms)
	step_ms.append(float(job.ms) + post_ms)
	sim_ms.append(float(job.sim))
	_trim()
	if not ladder_frozen:
		var before := ladder.id()
		if ladder.record(_time, float(job.ms)):
			ladder_changed.emit(ladder.id(), {from = before, p95 = float(ladder.changes[-1].p95), t = _time})


## One step through the worker path, waited for (tests and hosts that want a fixed step schedule on the worker).
func step_async_once() -> void:
	_regen_will(STEP_DT)
	join_step()
	_kick()
	join_step()


func step_in_flight() -> bool:
	return not _job.is_empty()


## Sites to step this tick, after the main thread's pre-step work on each: focus points (one per player slot, at
## the ladder's focus scale), sim LOD (a site with no player inside its focus radius steps every `far_every` ticks;
## one with no player within SLEEP_M not at all), the ladder's cast radius and ignition refusal, MagicSystem.tick.
func _pre_step() -> Array[ValleyMatterSite]:
	var out: Array[ValleyMatterSite] = []
	var r := ladder.rung()
	var radius := float(knobs["perf.matter_radius_m"]) * float(r.focus_scale)
	var damp := WeatherActs.damp01(weather_src)
	for s in sites:
		s.rain_now = damp
		var pts: Array = []
		var near := false
		var in_focus := false
		for ps: int in players:
			var g: Callable = players[ps].getter
			var wp: Vector3 = g.call() if g.is_valid() else s.xf.origin
			pts.append(s.to_local(wp))
			var d := wp.distance_to(s.xf.origin)
			near = near or d <= SLEEP_M
			in_focus = in_focus or d <= radius
		if not near:
			continue
		if not in_focus and async_step:
			var k := int(_lod.get(s.site_id, 0)) + 1
			_lod[s.site_id] = k
			if k % maxi(1, int(r.far_every)) != 0:
				continue
		if not pts.is_empty():
			s.region.set_focus_points(pts, radius)
		var magic: MagicSystem = magic_of[s.site_id]
		magic.radius_scale = float(r.cast_radius_scale)
		# systems.fire_spread off (cloud T config): the fire system is off in this world, so no ignition takes and
		# nothing in the valley's matter can catch or spread (heat magic fizzles with MagicSystem's hard-cap tell).
		var no_fire := bool(r.refuse_ignition) or not bool(knobs.get("systems.fire_spread", true))
		magic.knobs["magic.burning_cells_cap"] = -1 if no_fire else knobs["magic.burning_cells_cap"]
		magic.tick(STEP_DT)
		out.append(s)
	return out


## After a site's sim stepped: bodies, watches, fire response, deeds (main thread), then the fire crew mirror.
func _post_step(stepped: Array, results: Dictionary) -> void:
	for s: ValleyMatterSite in stepped:
		if not sites.has(s):
			continue
		var t := Time.get_ticks_usec()
		s.actors.step(STEP_DT)
		t = _part("actors", t)
		var wk := s.watch.next_work()
		s.watch.step()
		t = _part("watch_" + wk, t)
		s.fire.step(STEP_DT)
		t = _part("fire", t)
		if is_instance_valid(m9_bridge):
			var trig := m9_bridge.step_site(s, knobs)
			for ev: Dictionary in trig:
				rune_triggered.emit(ev)
		s.deeds.tick = s.region.tick
		if results.has(s.site_id):
			var v: Node = views.get(s.site_id, null)
			if is_instance_valid(v) and v.get_child_count() > 0 and v.get_child(0) is ValleyMatterView:
				(v.get_child(0) as ValleyMatterView).queue_built(results[s.site_id])
		_part("meshes_queued", t)
	if crew_sync.is_valid():
		_part("crew", Time.get_ticks_usec(), crew_sync)
	if after_step.is_valid():
		_part("works", Time.get_ticks_usec(), after_step)
	steps += 1


## Post-step cost by part (perf report): part -> {max ms, at step, total ms, n}. With `fn`, calls it and times it.
var post_parts := {}


func _part(part: String, t0: int, fn: Callable = Callable()) -> int:
	if fn.is_valid():
		fn.call(self)
	var now := Time.get_ticks_usec()
	var ms := (now - t0) / 1000.0
	var e: Dictionary = post_parts.get(part, {})
	if e.is_empty():
		e = {max = 0.0, at = 0, total = 0.0, n = 0}
		post_parts[part] = e
	if ms > float(e.max):
		e.max = ms
		e.at = steps
	e.total = float(e.total) + ms
	e.n = int(e.n) + 1
	return now


func _trim() -> void:
	if step_ms.size() > step_keep:
		step_ms = step_ms.slice(step_ms.size() - step_keep)
		sim_ms = sim_ms.slice(sim_ms.size() - step_keep)
	if worker_ms.size() > step_keep:
		worker_ms = worker_ms.slice(worker_ms.size() - step_keep)
		post_ms_log = post_ms_log.slice(post_ms_log.size() - step_keep)


## {n, median, p95, max} of the last `last_n` samples (ms). key "step": each matter step (sync: all of it; async: the
## worker's part plus the main thread's post-step), "sim": MatterSim alone, "worker": the async worker's step,
## "main": the main thread's matter cost per frame (tick + mesh swaps; the PC lead's 4 ms target).
func perf_report(last_n := 0, key := "step") -> Dictionary:
	var src: PackedFloat32Array = {"step": step_ms, "sim": sim_ms, "worker": worker_ms, "main": main_ms, "post": post_ms_log}.get(key, step_ms)
	var a := src.slice(maxi(0, src.size() - last_n)) if last_n > 0 else src.duplicate()
	if a.is_empty():
		return {n = 0, median = 0.0, p95 = 0.0, max = 0.0}
	a.sort()
	return {n = a.size(), median = a[a.size() / 2], p95 = a[mini(a.size() - 1, int(a.size() * 0.95))], max = a[a.size() - 1]}


# ------------------------------------------------------------------ deeds

func _slot_of_actor(actor_id: int) -> int:
	for ps: int in players:
		if int(players[ps].actor) == actor_id:
			return ps
	return -1


## The blame slot of `actor`'s latest impact on a site (the cast's cause slot), 0 when none.
func _cast_slot(site: ValleyMatterSite, actor: int) -> int:
	var magic: MagicSystem = magic_of.get(site.site_id, null)
	if magic == null:
		return 0
	for i in range(magic.log.size() - 1, -1, -1):
		if int(magic.log[i].actor) == actor:
			return int(magic.log[i].slot)
	return 0


func _on_deed(site: ValleyMatterSite, d: Dictionary) -> void:
	var rec := d.duplicate()
	var agent := int(d.agent)
	var ps := _slot_of_actor(agent)
	# ValleyDeedsPresenter.on_matter_deed (ws5) reads slot (the acting player's slot), agent, kind_name, place (world
	# metres), magnitude and subkind. MatterDeeds' own `slot` is the Bubble's owner and `place` is site-local.
	rec["bubble_slot"] = int(d.get("slot", 0))
	rec["slot"] = ps
	rec["place_local"] = d.place
	rec["place"] = site.to_world(d.place as Vector3)
	rec["site"] = site.site_id
	rec["player_slot"] = ps
	rec["person"] = int(players[ps].person) if ps >= 0 else 0
	rec["cause"] = {player_slot = ps, actor = agent, act = d.subkind, blame_slot = _cast_slot(site, agent) if ps >= 0 else 0}
	rec["chronicle"] = {}
	if ps >= 0 and not site.works.is_empty() and int(site.works["slot"]) == ps and int(d.kind) in [MatterDeeds.Kind.ARSON, MatterDeeds.Kind.BUILDING_DAMAGED, MatterDeeds.Kind.VANDALISM]:
		deed_log.append(rec)                # lane DG: his own house and nobody else's: a folly, no crime
		return
	var burn := int(d.kind) == MatterDeeds.Kind.ARSON or int(d.kind) == MatterDeeds.Kind.BUILDING_DAMAGED
	var key := "%d:%s" % [agent, site.site_id]
	var first_burn := ps >= 0 and burn and not _reported.has(key)
	if first_burn:
		_reported[key] = true
	# The deed sink (ws5's ValleyDeedsPresenter.on_matter_deed) hears each deed once. A player's first burn of a building
	# reaches it as that building's Arson (MatterWatch may see the damage before a witness sees the fire), and later
	# burns of the same building by the same player are not sent again: one arson per player per building.
	var sunk: Variant = null
	if deed_sink.is_valid():
		if first_burn:
			var arson := rec.duplicate()
			arson["kind"] = MatterDeeds.Kind.ARSON
			arson["kind_name"] = "Arson"  # l10n: ok (kinds of deeds, as the Chronicle files them)
			arson["from_kind"] = String(d.kind_name)
			sunk = deed_sink.call(arson)
			if sunk is Dictionary and bool((sunk as Dictionary).get("smoulder", false)):
				_reported.erase(key)       # cloud WE: the rain put it out and nothing burned yet; if it takes after all, it is told
		elif not (burn and ps >= 0):
			sunk = deed_sink.call(rec)
	if first_burn:
		# The sink may own this building's Chronicle deed (the tithe granary: ValleyDeeds.burn_granary submits it). Then
		# the caster does not submit its own: no Chronicle deed is sent twice.
		var sd: Dictionary = sunk if sunk is Dictionary else {}
		if bool(sd.get("smoulder", false)):
			pass
		elif String(sd.get("chronicle", "")) != "":
			rec["chronicle"] = {"ok": bool(sd.get("chronicle_ok", false)), "action": "DEED_BURN_BUILDING", "via": "deed_sink",
				"deed": String(sd.get("chronicle", "")), "tick": int((sd.get("chronicle_result", {}) as Dictionary).get("tick", 0)),
				"site": site.site_id}
			chronicle_log.append(rec["chronicle"])
		else:
			rec["chronicle"] = _submit_burn(ps, site, rec)
	deed_log.append(rec)
	deed_recorded.emit(rec)


## The valley's Chronicle burn deed for a building a player's spell set alight.
func _submit_burn(player_slot: int, site: ValleyMatterSite, rec: Dictionary) -> Dictionary:
	var fp: Dictionary = site.watch.footprints.get(site.footprint_name, {})
	var lost := 0
	if not fp.is_empty() and int(fp.base_solid) > 0:
		var c := site.region.count_box(fp.from, fp.to, int(fp.stride))
		lost = clampi(100 - int(100.0 * float(c.solid) / float(fp.base_solid)), 0, 100)
	var params := {
		"place": settlement_id,
		"target": int(fp.get("owner", 0)) if int(fp.get("owner", 0)) != 0 else settlement_id,
		"amount": maxi(1, lost),
		"magnitude": float(rec.get("magnitude", 1.0)),
		"cause": rec.cause,
		"site": site.site_id,
	}
	var res := {"ok": false, "error": "no deed path bound", "action": "DEED_BURN_BUILDING", "params": params}
	if deed_submit.is_valid():
		res = deed_submit.call(player_slot, "DEED_BURN_BUILDING", params)
		res["params"] = params
	chronicle_log.append(res)
	return res


# ------------------------------------------------------------------ visuals (live only)

func _add_view(site: ValleyMatterSite, magic: MagicSystem, meshes: Dictionary = {}) -> void:
	var holder := Node3D.new()
	holder.name = "MatterSite_%s" % site.site_id
	var parent: Node = view_parent if view_parent != null else self
	parent.add_child(holder)
	holder.transform = site.xf
	if not plan_sites.is_empty():
		holder.position.y -= 0.014       # its strip of ground lies level with the valley's: a hair under, or the two flicker
	if async_step:
		var av := ValleyMatterView.new()
		holder.add_child(av)
		# build_all (when the site was built here, not on the worker) reads this new site's sim only: it is in no job
		av.bind_prebuilt(site.region, meshes if not meshes.is_empty() else ValleyMatterView.build_all(site.region))
		av.watch_actors(site.actors)
		av.watch_magic(magic)
		views[site.site_id] = holder
		return
	var v := MatterView.new()
	v.auto = false
	holder.add_child(v)
	v.bind(site.region)
	v.watch_actors(site.actors)
	v.watch_magic(magic)
	views[site.site_id] = holder


## The drawn view of a site (null when visuals are off): ValleyMatterView (async) or MatterView.
func view_of(site_id: String) -> MatterView:
	var h: Node = views.get(site_id, null)
	return h.get_child(0) as MatterView if h != null and h.get_child_count() > 0 else null
