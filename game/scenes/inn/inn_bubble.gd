extends Node3D
## The host Bubble of "One Evening at the Inn" (M2): the glue between every M2 system, headless-capable.
##
##   PersonStore (InnSeed; stand-in Chronicle)  <- every deed (combat, matter, theft) and every SIM command
##   ActorHost: PlayerSlots + CommandBus + actors (players and inn regulars, all RigActors)
##   DialogueService + BarkDirector             <- dialogue_choice commands; deeds -> crime barks
##   MatterRegion (the inn) + MatterActors + MatterWatch + FireResponse + MatterDeeds + MagicSystem (op `cast`)
##
## MULTIPLAYER_READY: there is no player singleton. `players` is keyed by slot; every player action arrives as a
## GameCommand on the host bus (presentation sends them through the slot's CommandSource); the store, the matter
## region and the actors are the authority; `state_hash()` covers store + bus journal (`full_hash()` adds the
## actors). Time compression (rest) is a world-level request that needs every joined slot (rule 8). Per-player
## facts (how a player looks, their content.gore for dialogue) live in the store's per-person extras or arrive
## through that player's own `prefs` command: nothing per-player is a process-wide static.
##
## Config knobs read here (store.knobs, schema defaults + overrides): magic.* (MagicSystem.apply_knobs),
## time.day_length_min (clock rate), time.rest_compression (how fast a granted rest runs), sim.fire_response and
## sim.fire_response_delay_s (FireResponse), dialogue.bark_rate (BarkDirector). magic.fire_spread_rate is applied
## to the matter registry before the region is built (inn_evening._make_region).
##
## Wiring done here (owner-requested integrator items):
##   host.deeds.sink / matter deeds.sink -> _deed() -> store.submit_deed (witnesses re-resolved by sight line)
##   bus.sim_sink -> dialogue first, then take_item (theft) / request_compression (rest), else store.submit
##   actor.handlers[cast] -> MagicSystem.execute; actor.handlers[use] -> doors and props
##   MatterActors.damage_sink -> RigActor vitals (down / defeat through the actor's own rules)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Seed := preload("res://people/inn_seed.gd")
const InnCaptionsT := preload("res://scenes/inn/inn_captions.gd")
const E := preload("res://people/people_enums.gd")
const Svc := preload("res://dialogue/dialogue_service.gd")
const Barks := preload("res://dialogue/bark_director.gd")
const Ctx := preload("res://dialogue/dialogue_context.gd")
const Presenter := preload("res://people/inn_presenter.gd")
const Layout := preload("res://people/inn_layout.gd")
const Witness := preload("res://people/crime_witness.gd")
const OpeningT := preload("res://people/opening.gd")
const OpeningDirectorT := preload("res://people/opening_director.gd")
const NpcT := preload("res://scenes/inn/inn_npc.gd")
const SettleQueueT := preload("res://matter/settle_queue.gd")
const FallNetT := preload("res://actors/player/fall_net.gd")
const CollisionStreamT := preload("res://actors/player/collision_stream.gd")

const S := 1.0 / 16.0
const SHOCK_LOCK_S := 2.0              # a shocked regular convulses this long before they react
const PLAYER_GAP_SEATED_M := 0.85      # a player's body is kept this far (flat) from a seated regular
const MATTER_DT := 1.0 / 30.0
const PICK_REACH := 1.8
const EVENING_HOUR := 18

signal caption(text: String, kind: String)                    # HUD caption log (presentation)
## Set by the scene when its caption strip carries the barks: one written copy, so none floats in the room.
var float_barks := true
signal bark_shown(speaker: int, text: String, priority: int, at: Vector3)
signal dialogue_response(player_id: int, resp: Dictionary)
signal player_downed(slot: int, info: Dictionary)
signal deed_recorded(deed: Dictionary)
signal day_changed(day: int)

var scene: Node3D                       # the inn scene (vpos, world volume, doors)
var store: Object
var host: ActorHost
var dialogue: Object
var barks: Object
var arrival_director: OpeningArrivalDirector = null
var region: MatterRegion
var registry: MatterRegistry
var mactors: MatterActors
var mdeeds: MatterDeeds
var watch: MatterWatch
var fire: FireResponse
var magic: MagicSystem
var npcs: Dictionary = {}               # person id -> InnNpc
var players: Dictionary = {}            # slot -> {person, actor, source}
var actors_by_id: Dictionary = {}       # actor id -> RigActor
var deed_log: Array = []                # every deed as submitted to the store (tests, captions)
var refusals: Array = []
var slow_ticks: Array = []              # [frame, actor, ms, mode] over 20 ms (diagnostics)
var perf := {}                         # smoothed ms per matter tick by stage (diagnostics)
var damage_log: Array = []             # matter harm as applied (tests)
var headless := false
var run_clock := true                   # the game clock advances with real time (tests drive it by hand)
## WS2: true while a door entry waits for the room's collision to finish streaming: the people, their barks and the
## arrival director wait too, so the first ten minutes start when the room is there (and replay frame for frame).
var people_hold := false
var people_released_frame := -1         # host.frame on which people_hold let go (TM09: the same on every replay)
var spawn_at := Vector3.ZERO            # the inn door (world)
var door_at := Vector3.ZERO             # where arrivals come in
var ways := RoomWay.new()              # the room's floor, for whoever must find round its tables
var _mourned_till := -1                # store tick; -1: nobody lies dead here
var _barred := {}                      # guards who have said that they wait at the door
var strongbox_at := Vector3.ZERO
var props: Dictionary = {}              # name -> {pos, kind, owner, taken}
var doors: Array = []                   # DungeonDoor nodes (use op)
const FETCH_S := 7.0                  # to the watch house and back at a run
var _fetching := {}                    # a killing the watch is being fetched for: {killer, s}
var arrest_opened := {}                 # "guard:player:event" -> true
var down_t := {}                        # slot -> seconds downed
var _clock_acc := 0.0
var _matter_acc := 0.0
var _last_hour := -1
var _picked := {}                       # "player:npc:day" -> true
var _seat_cache := {}
var game_min_real_s := 1.25            # time.day_length_min 30: 1 game minute = 1.25 real seconds (48x)
var _rest_day0 := 0
var rest_compression := 120.0          # time.rest_compression: a granted rest runs this much faster
var resting := false                    # a granted rest is running (the clock is compressed)
var _rest_target := -1
## Fall-through protection (docs/BACKLOG.md "Fall-through"), per player slot: the region collision streams in
## nearest-first (InnMatterView.stream), a body whose chunk has no collision yet is held (not ticked), a player that
## outruns the build is fenced back, and the FallNet respawns a body that ends up out of the world anyway.
var net: FallNetT
var held := {}                          # slot -> physics frames held (its chunk had no collision yet)
var fenced := {}                        # slot -> physics frames the collision fence turned it back
var npc_rescues := 0                    # regulars put back at the door after dropping under the kill plane
var _to_place := {}                     # actor id -> true: stand it on the floor on the next physics frame
## Debris must fall (BACKLOG M2 follow-up, captures 10/12): MatterWatch drops unsupported bits round a watched door
## only. Round every fire (and for a while where one went out) the Bubble drops whatever the fire left hanging: a
## burnt deck's last strips, charred studs, a beam end. SETTLE_BOX cells either side of the fire, every SETTLE_TICKS.
## One box per pass, a pass every 4 sim ticks (7.5 boxes a second; it was 4 boxes every 15 ticks, 8 a second, and a
## pass stalled the frame for 75-128 ms: M2 verifier). A spot's passes alternate between the islands (settle_unsupported)
## and the single cells left hanging (MatterRegion.hanging_stubs: a charred stud end glued to the wall by one face).
## A spot's first pass notes the stubs that were there before its fire (a hat on a peg is content, not debris).
## Since 2026-12-11 the work runs in a time-budgeted queue (matter/settle_queue.gd): each sim tick it gets
## SETTLE_BUDGET_WORK; a new spot's box is scanned a few rows at a time, and after that only the bricks the sim reports
## busy or burning are rescanned and only the components and cells next to a change are looked at. The drained
## result is the old full settle's (scenes/inn/tests/test_settle_drain.gd). The old pass below is the `oldsettle`
## control (it stalled a frame for 9 ms median and 30-41 ms at the 99th percentile; the M2 recheck's NO-GO).
const SETTLE_BUDGET_WORK := 14000       # work units a sim tick (settle_queue.gd: deterministic, ~3.5 ms here)
var settle_q: SettleQueueT              # the queue (null with the `oldsettle` control)
var settle_legacy := false
var settle_no_fair_sched := false       # control `nofairsched` (test_settle_arson must FAIL)
var settle_off := false                 # tests (test_settle_drain): no settle at all while a fire is scripted
var settle_forced_evicts := 0           # busy spots evicted before finishing their own work (want 0)
var settle_total_us := 0                # all settle work so far (diagnostics: cost per second of fire)
var settle_slow: Array = []             # calls over 10 ms with their parts, ms (diagnostics)
const SETTLE_TICKS := 4
const SETTLE_PER := 1                   # spots settled per pass (round robin: a big fire costs no more per tick)
const SETTLE_BOX := Vector3i(16, 16, 16)
const SETTLE_MERGE := 12                # a burning cell this near a known spot belongs to it (voxels)
const SETTLE_STUBS := 256               # stubs a pass drops at most (the rest go on the spot's next pass)
const SETTLE_ISLAND := 1024             # a component this big is held (a 4096 flood cost 86 ms in a full sweep)
var burnt_spots: Array = []             # [cell, ticks left, passes, stubs there before the fire (cell -> true)]
var settled := 0                        # cells dropped as debris round fires
var stubs_dropped := 0                  # of those, single hanging cells
var settle_ms := 0.0                    # worst pass (diagnostics)
var settle_ms_kind := {}                # worst pass by kind: keep, islands, stubs (diagnostics)
var settle_times := PackedFloat32Array() # every pass, ms (diagnostics: the sweep checks the 99th percentile)
var settle_passes := 0
var _settle_next := 0
var stair_foot := Vector3.INF           # fire responders change floors by the stair (no navmesh yet)
var stair_top := Vector3.INF
var deck_y := INF                        # world y of the balcony floor


func setup(p_scene: Node3D, p_region: MatterRegion, p_registry: MatterRegistry, knob_overrides := {}) -> void:
	scene = p_scene
	region = p_region
	registry = p_registry
	headless = DisplayServer.get_name() == "headless"
	store = Seed.build(0x5EED, knob_overrides)
	host = ActorHost.new()
	host.name = "ActorHost"
	host.paused = true                   # stepped from _physics_process below
	add_child(host)
	host.deeds.sink = func(d: Dictionary) -> void: _deed(d, "combat")
	host.bus.sim_sink = _sim_command
	CommandOps.register(&"use", CommandOps.Route.BUBBLE, ["target"])
	dialogue = Svc.new(store)
	dialogue.witness_fn = func(agent: int, target: int) -> Array:
		var a: RigActor = actors_by_id.get(agent)
		return witnesses_of(agent, target, a.global_position + Vector3(0, 1.0, 0) if a else Vector3.ZERO)
	dialogue.response.connect(_on_dialogue_response)
	dialogue.outcome.connect(_on_dialogue_outcome)
	barks = Barks.new(store)
	barks.bark.connect(_on_bark)
	barks.tell.connect(func(sid: int, cue: String) -> void:
		if arrival_director != null:
			for s_k: int in players.keys():
				arrival_director.observe_tell(s_k, sid, cue)
		_tells.append([sid, cue, TELL_WAITS_S])
		_do_tells(0.0))
	arrival_director = OpeningDirectorT.new(store, store.seed)
	# Matter + magic on the inn region.
	mactors = MatterActors.new(region)
	mactors.track_hp = false
	mactors.damage_sink = _matter_damage
	mdeeds = MatterDeeds.new()
	mdeeds.watch_harm(mactors)
	mdeeds.sink = func(d: Dictionary) -> void: _deed(d, "matter")
	mdeeds.event_sink = func(e: Dictionary) -> void:
		caption.emit("%s." % String(e.kind).capitalize(), "event")
	watch = MatterWatch.new(region, mdeeds)
	watch.route_opened.connect(func(n: StringName, o: Dictionary) -> void:
		caption.emit(ScreenWords.w("inn.bubble.the_way_through_is_open_burned", {"opening_name": _opening_name(n), "agent": store.display_name(int(o.get("agent", 0))) if int(o.get("agent", 0)) != 0 else "nobody"}), "world"))
	watch.fire_started.connect(func(_f: Dictionary) -> void: caption.emit(ScreenWords.w("inn.bubble.fire"), "world"))
	fire = FireResponse.new(region, watch, mactors, mdeeds)
	fire.drive_bodies = false
	fire.alarm_raised.connect(func(id: int, _f: Dictionary) -> void:
		if npcs.has(id):
			barks.say(id, "bark.fire.alarm", 80, 0, "fire"))
	fire.response_delay_s = maxf(0.0, float(store.knob("sim.fire_response_delay_s", 20.0)))
	fire.mode = StringName(store.knob("sim.fire_response", "organised"))
	game_min_real_s = maxf(0.05, float(store.knob("time.day_length_min", 30.0)) * 60.0 / 1440.0)
	rest_compression = maxf(1.0, float(store.knob("time.rest_compression", 120.0)))
	magic = MagicSystem.new(MagicData.new().load_all(), region, mactors, mdeeds)
	magic.apply_knobs(store.knobs)
	magic.impact.connect(_on_spell_impact)
	magic.locator = func(id: int) -> Dictionary:
		var a: RigActor = actors_by_id.get(id)
		if a == null:
			return {pos = Vector3.ZERO, dir = Vector3.FORWARD}
		var d := Vector3(sin(a.face_yaw), 0, cos(a.face_yaw)) * cos(a.aim_pitch) + Vector3(0, -sin(a.aim_pitch), 0)
		return {pos = a.global_position, dir = d.normalized()}
	net = FallNetT.new("InnBubble")
	if scene.has_method("out_of_world"):
		net.probe = scene.out_of_world
		net.spot_ok = scene.has_floor
		net.kill_y = float(scene.get("kill_y"))
		net.bounds = scene.world_box()
	net.disabled = bool(scene.get("control_nonet")) if scene.get("control_nonet") != null else false
	magic.cast_refused.connect(func(id: int, spell: String, why: String) -> void:
		refusals.append([id, spell, why])
		if store.is_player(id):
			caption.emit(ScreenWords.w("inn.bubble.the_fizzles", {"spell": spell.replace("_", " "), "why": why}), "refusal"))


## Spawns every inn regular as a RigActor (hidden when the schedule says they are away).
func spawn_npcs(mat: Material, glow: Material) -> void:
	for id: int in npc_ids():
		spawn_npc(id, mat, glow)
	refresh_schedule(true)


## P1 perf: the regulars one at a time (the launcher's staged inn build spawns one a frame; then refresh_schedule).
func npc_ids() -> Array:
	var ids: Array = []
	for id: int in store.persons.keys():
		if not store.is_player(id):
			ids.append(id)
	ids.sort()
	return ids


func spawn_npc(id: int, mat: Material, glow: Material) -> void:
	var seats := Layout.seats()
	if true:
		var ex: Dictionary = store.extra.get(id, {})
		var look := StringName(ex.get("look", ""))
		var js: ValleySession = scene.call(&"journey_session") if scene != null and scene.has_method(&"journey_session") else null
		var desc := InnGuest.desc(_key_of(id), js.world_seed, StringName(js.settlement_culture(js.active_settlement_id))) if js != null else InnGuest.desc(_key_of(id))          # people lane: a body and face like everybody else's
		if desc.is_empty():
			desc = _figure_for(look)
		var npc: RigActor = NpcT.new()
		npc.actor_id = id
		npc.name = "Npc_%s" % store.first_name(id)
		var seat: StringName = ex.get("seat", &"")
		var sp: Dictionary = seats.get(seat, {})
		var at: Vector3 = spawn_at
		if not sp.is_empty():
			at = scene.vpos(Vector3(sp.pos.x, DungeonBuilder.FY, sp.pos.y)) if sp.pos is Vector2 else scene.vpos(sp.pos)
		npc.position = at
		add_child(npc)
		npc.global_position = at
		var role := String(store.token(int(store.persons[id].role)))
		var is_guard := role == "role.guard"
		npc.setup(desc, RigWorld.style(&"brute" if is_guard else &"default"), mat, glow, &"blade" if is_guard else &"")
		npc.begin(int(id & 0x7fffffff))
		npc.configure(id, _key_of(id), store.persons[id].traits, is_guard)
		npc.young = TownDead.young(String(ex.get("age_band", "adult")))
		npc.safe_pos = door_at
		npc.door_at = door_at
		npc.ways = ways
		npcs[id] = npc
		actors_by_id[id] = npc
		host.add_actor(npc)
		npc.hit_taken.connect(func(info: Dictionary) -> void: _on_npc_hit(npc, info))
		npc.downed.connect(func(info: Dictionary) -> void:
			if not npc.may_die() and store.is_player(int(info.get("attacker_id", 0))):      # why no further blow will end them
				caption.emit(TownDead.why_not(store.display_name(id), npc.needed), "crime"))
		npc.go_away()


func _key_of(id: int) -> StringName:
	for k in ["marta", "brannoc", "odile", "wendel", "pip", "harl", "mags", "tobble", "rusk"]:
		if store.person_by_key(StringName(k)) == id:
			return StringName(k)
	return &""


func _figure_for(look: StringName) -> Dictionary:
	if look == &"innkeeper":
		return RigParts.innkeeper()
	var r := NpcLook.patron_recipe(look)
	if r.is_empty():
		return RigParts.villager()
	r["pose"] = &"stand"            # the living body stands up to walk and fight; it sits with the rig's sit pose
	r.erase("head_rest")
	r.erase("eyes")
	return RigParts.patron(NpcLook.from_patron_recipe(r))


## Joins a player: a Person in the store, a PlayerSlot on the host bus, a body at the inn door, the opening tie.
## Returns {person, actor, source, opening}.
func join_player(slot: int, display_name: String, look_phrase: String, mat: Material, glow: Material, at := Vector3.INF, preset := "", journey := {}, tie_partner := "*") -> Dictionary:
	if players.is_empty():
		# the session starts with its first player: arrival stamps (and the journal) count from here, so a
		# replay does not depend on how many frames the load took
		host.frame = 0
		host.bus.journal.clear()
	var pid: int = store.player_join(slot, display_name, {"location": store.venue, "look_phrase": look_phrase})
	# Cloud PR: whoever lives a resident's life has no stranger's tie at the inn either; the house knows them (KnownHere).
	var op: Dictionary = KnownHere.apply(store, pid, journey) if KnownHere.taken_over(journey) else OpeningT.apply(store, pid, "preset" if preset != "" else "", preset, tie_partner)
	store.advance_ticks(0)
	var pos := spawn_at + spawn_offset(slot) if at == Vector3.INF else at
	var a := RigWorld.spawn_actor(self, pos, 0.0, mat, glow, CreatorJourney.slot_desc_or(slot, RigParts.villager(RigWorld.look(0))), InnDiscipline.spawn_family(slot), pid)
	a.name = "Player%d" % slot
	HeroVoice.mount(a, slot)   # P5: the character's voice for the player's barks
	InnDiscipline.mount(a, slot)   # P5: the character's discipline weapon in hand (bow and staff shoot); none without a creator
	var s := host.join_player(a, slot)
	actors_by_id[pid] = a
	_bind_actor(a)
	a.downed.connect(func(info: Dictionary) -> void: _on_player_downed(slot, info))
	var src := host.source_for(s)
	players[s] = {person = pid, actor = a, source = src, opening = op}
	if arrival_director != null:
		arrival_director.register_player(s, pid, op)
	held[s] = 0
	fenced[s] = 0
	net.track(a, pos)
	_to_place[a.actor_id] = true
	store.extra[pid]["player_look"] = {"look_phrase": look_phrase, "armed": true}
	a.executed.connect(func(cmd: GameCommand) -> void:
		if cmd.op == &"prefs" and cmd.args.has("gore"):
			# content.gore is a per-player knob (MULTIPLAYER_READY rule 10): it shapes this player's dialogue only
			dialogue.player_knobs[pid] = {"content.gore": String(cmd.args.gore)}
			barks.player_knobs[pid] = {"content.gore": String(cmd.args.gore)})
	caption.emit(op.get("hook", ""), "opening")
	return players[s]


## Where slot N arrives: side by side in the tunnel before the inn door (two bodies never share a spot).
static func spawn_offset(slot: int) -> Vector3:
	if slot <= 0:
		return Vector3.ZERO
	var k := (slot + 1) / 2
	return Vector3(0.75 * k * (1.0 if slot % 2 == 1 else -1.0), 0.0, 0.0)


## A script or test moved a body: forget its old safe spots (the safety net would otherwise respawn it there).
func teleported(a: RigActor) -> void:
	net.teleported(a, a.global_position)


func _bind_actor(a: RigActor) -> void:
	a.handlers[&"cast"] = func(actor: RigActor, cmd: GameCommand) -> void:
		if actor.is_down() or actor.yielded:
			return
		magic.execute(cmd)
	a.handlers[&"use"] = func(actor: RigActor, cmd: GameCommand) -> void: _use(actor, cmd)
	mactors.register(a.actor_id, a.global_position, {getter = func() -> Vector3: return a.global_position,
		traits = {bold = int(roundf(float(a.traits.get("bold", 0.0)) * 100.0))}, hp = a.vitals.hp})
	if npcs.has(a.actor_id) and not fire.responders.has(a.actor_id):
		var n = npcs[a.actor_id]
		fire.add_responder(a.actor_id, {bold = int(50.0 + 50.0 * float(n.bold)), role = &"guard" if n.guard else &""})


# ------------------------------------------------------------------ the clock and the schedule

func _physics_process(delta: float) -> void:
	if store == null or region == null:
		return
	# Actors first (controllers -> bus -> actors in id order; the host's own _physics_process is paused so the
	# Bubble owns the order), then matter (30 Hz), magic, fire minds, then the people clock.
	var th := Time.get_ticks_usec()
	_collision_step(delta)
	_host_step(delta)
	_guard_bodies()
	perf.host = float(perf.get("host", 0.0)) * 0.9 + (Time.get_ticks_usec() - th) / 10000.0
	_matter_acc += delta
	while _matter_acc >= MATTER_DT:
		_matter_acc -= MATTER_DT
		matter_tick()
	var tp := Time.get_ticks_usec()
	_fetch_watch(delta)
	_people_tick(delta)
	perf.people = float(perf.get("people", 0.0)) * 0.9 + (Time.get_ticks_usec() - tp) / 10000.0


## ActorHost.step, inlined so the Bubble can time each actor (same order: controllers, scripted, bus, actors).
func _host_step(dt: float) -> void:
	host.frame += 1
	for pc in host.controllers:
		if is_instance_valid(pc) and is_instance_valid(pc.actor):
			pc.poll(dt)
	for f in host.scripted:
		f.call(host.frame, dt)
	host.bus.step(host.frame)
	var stream: CollisionStreamT = _stream()
	for a in host.actors:
		if is_instance_valid(a):
			if _to_place.has(a.actor_id) or (stream != null and not stream.ready_at(a.global_position)):
				# held: its chunk has no collision yet (or it waits to be stood on the floor); velocity is kept
				var s := _slot_of(a)
				if s >= 0:
					held[s] = int(held.get(s, 0)) + 1
				continue
			var t0 := Time.get_ticks_usec()
			a.tick(dt)
			var us := Time.get_ticks_usec() - t0
			if us > 20000:
				slow_ticks.append([host.frame, a.name, us / 1000.0, String(a.get("mode")) if "mode" in a else "", a.get("move_ms"), a.global_position.snapped(Vector3.ONE * 0.1)])
	_keep_players_off_seated()
	_slide_off_heads()


## Whether anybody's head is near enough under `a` to be stood on: only then is it worth a look at what is under the feet.
static var heads_known := true          # (false: always looked, as it was)
func _over_somebody(a: RigActor) -> bool:
	if not heads_known:
		return true
	for o: Variant in host.actors:
		if is_instance_valid(o) and o != a:
			var at := (o as RigActor).global_position
			if a.global_position.y > at.y + 0.6 and Vector2(a.global_position.x - at.x, a.global_position.z - at.z).length() < a._capsule.radius + (o as RigActor)._capsule.radius + 0.1:
				return true
	return false


## Nobody stands on another body's head (M2 verifier: a player stood on seated Wendel's and Pip's heads, 1.4 m over
## the floor, and slot 0 rode 26 voxels up on slot 1). A body whose floor this frame was another actor slides off
## it, away from that actor's middle, and falls to the floor. Host side, in actor order (the same on every replay).
const HEAD_SLIDE := 0.05                         # m per physics frame (3 m/s)
var head_slides := 0


func _slide_off_heads() -> void:
	if bool(scene.get("control_noheadslide")):
		return
	for a in host.actors:
		if not is_instance_valid(a):
			continue
		# resting on another body from above (on its head or the round of its shoulders, on the floor or perched
		# on a contact too steep to count as floor: such a body was left wedged 1.4 m up beside the other's head)
		var under: RigActor = null
		var floor_contact := false
		for i in a.get_slide_collision_count():
			var k := a.get_slide_collision(i)
			var o = k.get_collider()
			if k.get_normal().y > 0.2:
				floor_contact = true
			if k.get_normal().y > 0.2 and o is RigActor and o != a and a.global_position.y > (o as RigActor).global_position.y + 0.6:
				under = o
				break
		# No floor contact reported but on the floor: ask what is right under the feet. Two cases: wedged between a
		# head and a low ceiling (the tunnel by the inn door: two bodies are 52 voxels, the tunnel 49) the frame's
		# only contact is the ceiling; and a body at rest on a head (velocity 0, kept there by floor snap, which
		# reports no slide collision: a player dropped on seated Brannoc stayed 1.6 m up for good).
		if under == null and a.is_on_floor() and not floor_contact and _over_somebody(a):
			var kc := KinematicCollision3D.new()
			if a.test_move(a.global_transform, Vector3(0, -0.05, 0), kc):
				var o2 = kc.get_collider()
				if o2 is RigActor and o2 != a and kc.get_normal().y > 0.2 and a.global_position.y > (o2 as RigActor).global_position.y + 0.6:
					under = o2
		if under == null:
			continue
		var d := Vector3(a.global_position.x - under.global_position.x, 0, a.global_position.z - under.global_position.z)
		var dir := d.normalized() if d.length() > 0.01 else Vector3(sin(a.rotation.y), 0, cos(a.rotation.y))
		a.add_collision_exception_with(under)        # the head it rests on is not in the way of sliding off it
		for turn in [0.0, PI * 0.5, -PI * 0.5, PI, PI * 0.25, -PI * 0.25]:
			var step: Vector3 = dir.rotated(Vector3.UP, turn) * HEAD_SLIDE
			if not a.test_move(a.global_transform, step):
				a.global_position += step
				break
		a.remove_collision_exception_with(under)
		a.velocity.y = minf(a.velocity.y, -0.5)
		head_slides += 1


func _stream() -> CollisionStreamT:
	var mv = scene.get("mview") if scene != null else null
	return mv.stream if mv != null else null


func _slot_of(a: RigActor) -> int:
	for s: int in players:
		if players[s].actor == a:
			return s
	return -1


func player_positions() -> Array:
	var out := []
	var slots := players.keys()
	slots.sort()
	for s: int in slots:
		out.append((players[s].actor as RigActor).global_position)
	return out


## Before the actors move: the region collision streams in nearest the players and dirty (burned) chunks are rebuilt;
## new bodies are stood on the floor once the collision under them is in the physics space.
func _collision_step(delta: float) -> void:
	var mv = scene.get("mview") if scene != null else null
	var focus := player_positions()
	if mv != null:
		mv.physics_step(delta, focus)
	if scene.has_method("stair_ramp_step"):
		scene.stair_ramp_step(delta)
	if _to_place.is_empty():
		return
	var stream: CollisionStreamT = _stream()
	for id: int in _to_place.keys():
		var a: RigActor = actors_by_id.get(id)
		if a == null or not is_instance_valid(a):
			_to_place.erase(id)
			continue
		var control := stream != null and stream.disabled_fence     # control `nofence`: no waiting, no hold
		if stream != null and not control and not stream.ready_around(a.global_position):
			continue
		if place_on_floor(a) or control:
			_to_place.erase(id)


## Stands a body on the floor under it (a downward ray, then lifted up to 8 voxels until the standing capsule is
## clear: uneven voxel ground blocks a capsule placed exactly on the hit). False if no floor yet.
func place_on_floor(a: RigActor) -> bool:
	var space := get_world_3d().direct_space_state
	var at := a.global_position
	for r: Vector3 in [Vector3.ZERO, Vector3(0.25, 0, 0), Vector3(-0.25, 0, 0), Vector3(0, 0, 0.25), Vector3(0, 0, -0.25), Vector3(0.5, 0, 0), Vector3(-0.5, 0, 0)]:
		var top := at + r + Vector3(0, 1.5, 0)
		var q := PhysicsRayQueryParameters3D.create(top, top + Vector3(0, -6.0, 0), 1)
		var hit := space.intersect_ray(q)
		if hit.is_empty() or (hit.normal as Vector3).y < 0.7:
			continue
		var sq := PhysicsShapeQueryParameters3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = RigActor.RADIUS
		cap.height = RigActor.HEIGHT
		sq.shape = cap
		sq.collision_mask = 1
		for h in 9:
			var feet: Vector3 = hit.position + Vector3(0, 0.02 + h * S, 0)
			sq.transform = Transform3D(Basis(), feet + Vector3(0, RigActor.HEIGHT * 0.5 + 0.01, 0))
			if space.intersect_shape(sq, 1).is_empty():
				a.global_position = feet
				a.velocity = Vector3.ZERO
				a.reset_physics_interpolation()
				net.teleported(a, feet)
				return true
	return false


## After the actors moved: the fence turns back a player that outran the collision build, and the safety net
## catches any body out of the world (every player slot; regulars under the kill plane go back to the door).
func _guard_bodies() -> void:
	var stream: CollisionStreamT = _stream()
	var slots := players.keys()
	slots.sort()
	for s: int in slots:
		var a: RigActor = players[s].actor
		if _to_place.has(a.actor_id):
			continue
		if stream != null and stream.fence(a):
			fenced[s] = int(fenced.get(s, 0)) + 1
		net.check(a)
	for id: int in npcs:
		var n = npcs[id]
		if n.is_present() and n.global_position.y < net.kill_y:
			npc_rescues += 1
			push_warning("InnBubble: %s dropped under the kill plane at %s; back to the door" % [store.first_name(id), n.global_position])
			n.global_position = door_at
			n.velocity = Vector3.ZERO
			n.reset_physics_interpolation()


## A seated regular is held on the bench and their legs and lap reach past their capsule: a player walking into
## them would put the first-person camera inside the body. Keep every player's body a step away (host side, in
## slot order, so it is the same on every replay).
func _keep_players_off_seated() -> void:
	var slots := players.keys()
	slots.sort()
	for s: int in slots:
		var a: RigActor = players[s].actor
		if a.is_down():
			continue
		for id: int in npcs:
			var n = npcs[id]
			if not n.is_present() or n.sitting == &"" or n.mode != &"seat":
				continue
			var d := Vector3(a.global_position.x - n.global_position.x, 0.0, a.global_position.z - n.global_position.z)
			if absf(a.global_position.y - n.global_position.y) > 1.0 or d.length() >= PLAYER_GAP_SEATED_M:
				continue
			var dir := d.normalized() if d.length() > 0.01 else Vector3(sin(n.rotation.y), 0, cos(n.rotation.y))
			a.global_position += dir * (PLAYER_GAP_SEATED_M - d.length())


func matter_tick() -> void:
	var focus := []
	for s: int in players:
		focus.append((players[s].actor as RigActor).global_position)
	if not focus.is_empty():
		region.set_focus_points(focus)
	var t0 := Time.get_ticks_usec()
	magic.tick(MATTER_DT)
	var t1 := Time.get_ticks_usec()
	region.step_once()
	var t2 := Time.get_ticks_usec()
	mactors.step(MATTER_DT)
	var t3 := Time.get_ticks_usec()
	watch.step()
	var t4 := Time.get_ticks_usec()
	fire.step(MATTER_DT)
	var t5 := Time.get_ticks_usec()
	for k: String in ["magic", "region", "actors", "watch", "fire"]:
		perf[k] = float(perf.get(k, 0.0)) * 0.9
	perf.magic += (t1 - t0) / 10000.0
	perf.region += (t2 - t1) / 10000.0
	perf.actors += (t3 - t2) / 10000.0
	perf.watch += (t4 - t3) / 10000.0
	perf.fire += (t5 - t4) / 10000.0
	mdeeds.tick = region.tick
	if settle_off:
		pass
	elif settle_legacy:
		if region.tick % SETTLE_TICKS == 0:
			_settle_round_fires()
	else:
		_settle_tick()
	for id: int in npcs:
		var n = npcs[id]
		var it: Dictionary = fire.intents.get(id, {})
		var kind := StringName(it.get("kind", &""))
		if kind == &"flee":
			# FireResponse flees straight away from the fire, which in a stone cellar is usually into a wall
			# (and a capsule ground against rough voxel rock is slow). Flee to the open floor by the door instead.
			it = {kind = &"flee", target = door_at}
		elif kind in [&"fetch", &"throw"]:
			it = _route(n, it)
		n.fire_intent = it


## One sim tick of the settle queue: new burning spots every SETTLE_TICKS (merged as before), the bricks that changed,
## then queued work within SETTLE_BUDGET_WORK. A spot lives 30 s after its fire was last seen there (and until its
## queue is empty).
func _settle_tick() -> void:
	if settle_q == null:
		settle_q = SettleQueueT.new().setup(region)
		settle_q.half = SETTLE_BOX
		settle_q.max_island = SETTLE_ISLAND
		settle_q.budget_work = SETTLE_BUDGET_WORK
	settle_q.no_fair_sched = settle_no_fair_sched
	var t0 := Time.get_ticks_usec()
	var q := settle_q
	var made := 0
	if region.tick % SETTLE_TICKS == 0:
		for sp: Dictionary in region.hot_spots(64):
			var col: Color = sp.color
			if sp.w < 0.3 or col.r < 0.8 or col.b > 0.6:
				continue
			var c := region.cell_of(sp.pos)
			var known := false
			for e in q.spots:
				if (e.c as Vector3i).distance_squared_to(c) < SETTLE_MERGE * SETTLE_MERGE:
					e.ticks_left = 900
					known = true
			if not known:
				q.add_spot(c, 900)
				made += 1
	if q.spots.is_empty():
		return
	var t1 := Time.get_ticks_usec()
	q.note_bricks(region.tick)
	var t2 := Time.get_ticks_usec()
	q.step()
	var t3 := Time.get_ticks_usec()
	for i in range(q.spots.size() - 1, -1, -1):
		var e = q.spots[i]
		e.ticks_left -= 1
		if e.ticks_left <= 0:
			var done_now: bool = q.spot_done(e)
			var quiet_stale: bool = (not e.busy()) and e.ticks_left < -180
			var force_evict: bool = e.ticks_left < (-300 if q.no_fair_sched else -1800)
			if done_now or quiet_stale or force_evict:
				if e.busy():
					settle_forced_evicts += 1
				q.remove_spot(i)
	settled = q.settled
	stubs_dropped = q.stubs_dropped
	burnt_spots.clear()
	for e in q.spots:
		burnt_spots.append([e.c, e.ticks_left, e.stage, e.keep])
	var us := Time.get_ticks_usec() - t0
	if us > 10000 and settle_slow.size() < 40:
		settle_slow.append({ms = us / 1000.0, spots = (t1 - t0) / 1000.0, made = made, bricks = (t2 - t1) / 1000.0,
			step = (t3 - t2) / 1000.0, step_inner = q.last_us / 1000.0, units = q.units, n = q.spots.size()})
	settle_total_us += us
	var ms := us / 1000.0
	settle_ms = maxf(settle_ms, ms)
	settle_ms_kind["step"] = settle_ms
	settle_passes += 1
	if settle_times.size() < 100000:
		settle_times.append(ms)


func _settle_round_fires() -> void:
	# every burning brick, not the watch's merged fire centres: a fire spreads metres from its centre, and what
	# it leaves hanging at the far end must fall too (the sweep found two charred stud ends 23 voxels out)
	for sp: Dictionary in region.hot_spots(64):
		var col: Color = sp.color
		if sp.w < 0.3 or col.r < 0.8 or col.b > 0.6:   # one burning cell is enough to leave something hanging
			continue
		var c := region.cell_of(sp.pos)
		var known := false
		for e: Array in burnt_spots:
			if (e[0] as Vector3i).distance_squared_to(c) < SETTLE_MERGE * SETTLE_MERGE:
				e[1] = 900                   # 30 s (sim ticks, 30 Hz) more after its last sighting here
				known = true
		if not known:
			# a new spot goes next in the round, so its first pass (which notes what hung there before) comes soon
			var at := _settle_next % (burnt_spots.size() + 1) if not burnt_spots.is_empty() else 0
			burnt_spots.insert(at, [c, 900, 0, {}])
	var t0 := Time.get_ticks_usec()
	for k in mini(SETTLE_PER, burnt_spots.size()):
		_settle_next = _settle_next % burnt_spots.size()
		var e: Array = burnt_spots[_settle_next]
		var lo: Vector3i = e[0] - SETTLE_BOX
		var hi: Vector3i = e[0] + SETTLE_BOX
		var passes := int(e[2])
		var tk := Time.get_ticks_usec()
		var kind := "keep" if passes == 0 else ("islands" if passes % 2 == 1 else "stubs")
		if passes == 0:
			for s: Vector3i in region.hanging_stubs(lo, hi):
				(e[3] as Dictionary)[s] = true
		elif passes % 2 == 1:
			settled += region.settle_unsupported(lo, hi, SETTLE_ISLAND, true)
		else:
			var drop := []
			for s: Vector3i in region.hanging_stubs(lo, hi):
				if not (e[3] as Dictionary).has(s):
					drop.append(s)
			# a dropped stub can leave the next one hanging (a charred lath two cells long): follow them, locally
			var rounds := 0
			var dropped := 0
			while not drop.is_empty() and rounds < 16 and dropped < SETTLE_STUBS:
				var n := region.drop_cells(drop)
				settled += n
				stubs_dropped += n
				dropped += n
				var next := {}
				for c: Vector3i in drop:
					for s: Vector3i in region.hanging_stubs(c - Vector3i.ONE, c + Vector3i.ONE):
						if not (e[3] as Dictionary).has(s):
							next[s] = true
				drop = next.keys()
				rounds += 1
		e[2] = passes + 1
		settle_ms_kind[kind] = maxf(float(settle_ms_kind.get(kind, 0.0)), (Time.get_ticks_usec() - tk) / 1000.0)
		settle_passes += 1
		_settle_next += 1
	if not burnt_spots.is_empty():
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		settle_total_us += Time.get_ticks_usec() - t0
		settle_ms = maxf(settle_ms, ms)
		if settle_times.size() < 100000:
			settle_times.append(ms)
	for i in range(burnt_spots.size() - 1, -1, -1):
		var e: Array = burnt_spots[i]
		e[1] = int(e[1]) - SETTLE_TICKS
		if int(e[1]) <= 0:
			burnt_spots.remove_at(i)


## Fire responders walk in straight lines; a fire on the balcony (or a bucket at the butt seen from it) is on the
## other floor. Until there is a navmesh, send them by the stair: foot -> top going up, top -> foot going down.
## The returned intent's target is the waypoint, with `via = true`.
func _route(n: RigActor, it: Dictionary) -> Dictionary:
	if stair_foot == Vector3.INF or deck_y == INF:
		return it
	var tgt: Vector3 = it.target
	var p := n.global_position
	var want_up := tgt.y > deck_y - 0.4
	var is_up := p.y > deck_y - 0.4
	if want_up == is_up:
		return it
	var on_stair := p.y > stair_foot.y + 0.25 and p.y < deck_y - 0.4
	var flat_to := func(q: Vector3) -> float: return Vector2(q.x - p.x, q.z - p.z).length()
	var via: Vector3
	if want_up:
		via = stair_top if on_stair or flat_to.call(stair_foot) < 0.5 else stair_foot
	else:
		via = stair_foot if on_stair or flat_to.call(stair_top) < 0.5 else stair_top
	return {kind = it.kind, target = via, via = true}


func _people_tick(delta: float) -> void:
	if people_hold:
		var st: CollisionStreamT = _stream()
		if st != null and not st.complete():
			return
		people_hold = false
		people_released_frame = host.frame
	if resting:
		# a granted rest: the clock runs time.rest_compression times faster until the evening it was asked for
		# (SettledLine tells him so for as long as it lasts, and which key ends it)
		_clock_acc += delta * rest_compression
		while _clock_acc >= game_min_real_s and store.tick < _rest_target:
			_clock_acc -= game_min_real_s
			advance_minutes(1)
		if store.tick >= _rest_target:
			_finish_rest()
	elif run_clock:
		_clock_acc += delta
		while _clock_acc >= game_min_real_s:
			_clock_acc -= game_min_real_s
			advance_minutes(1)
	# Barks for every hearer (every player in this Bubble).
	var hearers := []
	var spk_map := speakers()
	var slot_keys := players.keys()
	slot_keys.sort()
	for s: int in slot_keys:
		var a: RigActor = players[s].actor
		var hpos := a.global_position + Vector3(0, 1.5, 0)
		hearers.append({"id": int(players[s].person), "pos": hpos})
		if arrival_director != null:
			var emitted_q: Array = arrival_director.step_slot(s, delta, barks, hpos, spk_map)
			for ev_v in emitted_q:
				if ev_v is Dictionary:
					var ev: Dictionary = ev_v
					caption.emit("%s: %s" % [String(ev.get("speaker_name", "")), String(ev.get("text", ""))], "tell")
	barks.update(delta, hearers, spk_map)
	_do_tells(delta)
	_tick_mourning()
	_guard_duty(delta)
	for s: int in down_t.keys():
		down_t[s] = float(down_t[s]) + delta
		var a: RigActor = players[s].actor
		if float(down_t[s]) >= 6.0 and a.downed_t >= 0.0 and not a.dead:
			down_t.erase(s)
			if _taken.has(s):
				var by := String(_taken[s])
				_taken.erase(s)
				taken_out.emit(s, by)
				if taken_out.has_connections():
					continue                    # he wakes in the cell, not here
			a.get_up(0.35)
			var b := mactors.body(a.actor_id)
			if not b.is_empty():
				b.dead = false
			caption.emit(ScreenWords.w("inn.bubble.you_come_to_aching"), "world")


func advance_minutes(n: int) -> void:
	store.advance_ticks(n)
	var h: int = store.hour_of(store.tick)
	if h != _last_hour:
		_last_hour = h
		refresh_schedule(resting)      # while resting nobody is watching the door: place, don't walk in


func speakers() -> Dictionary:
	var out := {}
	for id: int in npcs:
		var n = npcs[id]
		if n.is_present() and not n.is_down():
			out[id] = n.rig.eye_global() if n.rig.has_method(&"eye_global") else n.global_position + Vector3(0, 1.5, 0)
	return out


## Applies the store's schedule to the bodies: who is here, on which seat, doing what.
func refresh_schedule(instant: bool) -> void:
	if _room_mourns():
		return
	var rows: Array = Presenter.patrons(store)
	var here := {}
	for r: Dictionary in rows:
		here[int(r.person)] = r
	var seats := Layout.seats()
	for id: int in npcs:
		var n = npcs[id]
		if n.dead or (n.spoken_to() and not instant):    # nobody is sent off or to another seat in the middle of a talk: the next hour does it
			continue
		if not here.has(id):
			# the watch on patrol and anyone gone home: they leave by the door
			if n.is_present() and n.mode in [&"seat", &"stand", &"walk"]:
				n.go_away()
				mactors.unregister(id)
			continue
		var r: Dictionary = here[id]
		var act := StringName(r.action)
		var seat := StringName(r.seat)
		var standing: bool = act in [&"watch", &"wipe"] or seat in [&"door", &"innkeeper"] or bool(seats.get(seat, {}).get("stand", false))
		if String(r.recipe.get("pose", "")) == "stand":
			standing = true
		var pos: Vector3 = scene.vpos(r.pos)
		var yaw := float(r.yaw)
		if not n.is_present():
			if instant:
				n.place_at_seat(pos, yaw, act, standing)
			else:
				n.arrive(door_at, pos, yaw, act, standing)
				caption.emit(ScreenWords.w("inn.bubble.comes_in", {"store": store.first_name(id)}), "world")
			_bind_actor(n)
		elif n.mode in [&"seat", &"stand"]:
			if n.seat_action != act:
				n.seat_action = act
				n.place_at_seat(pos, yaw, act, standing)
		else:
			n.seat_pos = pos
			n.seat_yaw = yaw
			n.seat_action = act
			n.standing_post = standing


# ------------------------------------------------------------------ commands (host side)

func source_of(slot: int) -> CommandSource:
	return players[slot].source


## SIM-routed commands (journaled): dialogue first, then the Bubble-resolved ones, else the store.
func _sim_command(cmd: GameCommand) -> void:
	if dialogue.handle_command(cmd):
		var npc: RigActor = npcs.get(int(cmd.args.get("npc", 0)))
		var me: RigActor = actors_by_id.get(cmd.actor_id)
		if npc != null and me != null and String(cmd.args.get("choice", "")) != "farewell":
			npc.talk_to = me
		elif npc != null:
			npc.talk_to = null
		return
	match cmd.op:
		&"take_item":
			_take_item(cmd)
		&"request_compression":
			if resting:
				return
			var granted: bool = store.request_compression(store.slot_of(cmd.actor_id), float(cmd.args.get("factor", 60.0)))
			if granted:
				rest_until_evening()
			else:
				caption.emit(ScreenWords.w("inn.bubble.is_ready_to_rest_waiting_for", {"store": store.first_name(cmd.actor_id)}), "world")
		_:
			store.submit(cmd.actor_id, cmd.op, cmd.args, cmd.client_seq)


## Doors and props: `use {target: "door:<i>"}` or `use {target: "prop:<hearth|well|thatch>"}`.
func _use(a: RigActor, cmd: GameCommand) -> void:
	var t := String(cmd.args.get("target", ""))
	if t.begins_with("door:"):
		var i := int(t.get_slice(":", 1))
		if i >= 0 and i < doors.size() and (doors[i] as Node3D).global_position.distance_to(a.global_position) < 3.5:
			doors[i].toggle()
	elif t.begins_with("prop:"):
		var pk := t.get_slice(":", 1)
		if props.has(pk):
			var p: Dictionary = props[pk]
			var ppos: Vector3 = p.get("pos", Vector3.INF)
			if ppos != Vector3.INF and ppos.distance_to(a.global_position) < 4.0:
				match pk:
					"hearth":
						caption.emit(ScreenWords.w("inn.bubble.you_warm_your_hands_by_the"), "world")
					"well":
						caption.emit(ScreenWords.w("inn.bubble.you_draw_cold_water_from_the"), "world")
					"thatch":
						caption.emit(ScreenWords.w("inn.bubble.dry_golden_thatch_bundles"), "world")


## Pickpocketing and lifting: the host checks reach and the purse, resolves witnesses by sight line, and the
## Theft becomes a Deed (journaled through the store like every other).
func _take_item(cmd: GameCommand) -> void:
	var a: RigActor = actors_by_id.get(cmd.actor_id)
	var from := int(cmd.args.get("from", 0))
	var item := String(cmd.args.get("item", "purse"))
	if a == null or a.is_down():
		return
	var at := Vector3.INF
	var victim := from
	if props.has(item):
		var p: Dictionary = props[item]
		if bool(p.taken):
			caption.emit(ScreenWords.w("inn.bubble.nothing_left_in_it"), "refusal")
			return
		at = p.pos
		victim = int(p.owner)
	elif npcs.has(from) and (npcs[from] as Node).call(&"is_present"):      # by day most of them are out: nobody's purse hangs here then
		at = (npcs[from] as RigActor).global_position + Vector3(0, 0.8, 0)
	if at == Vector3.INF or a.global_position.distance_to(at) > PICK_REACH + 0.8:
		caption.emit(ScreenWords.w("inn.bubble.out_of_reach"), "refusal")
		return
	var day: int = store.day_of(store.tick)
	var k := "%d:%d:%s:%d" % [cmd.actor_id, victim, item, day]
	if _picked.has(k):
		caption.emit(ScreenWords.w("inn.bubble.you_already_lifted_that"), "refusal")
		return
	_picked[k] = true
	var coin := mini(int(store.persons[victim].wealth / E.FX_ONE), 5 if item == "purse" else 12)
	if coin <= 0:
		caption.emit("Empty.", "refusal")
		return
	if props.has(item):
		props[item].taken = true
	var d := {kind = E.deed_kind(&"Theft"), kind_name = ScreenWords.w("inn.bubble.theft"), subkind = &"purse" if item == "purse" else StringName(item),
		agent = cmd.actor_id, targets = [victim], place = at, magnitude = 0.6, payload = [coin, 0], witnesses = [],
		slot = store.slot_of(cmd.actor_id), bubble_seq = 0}
	_deed(d, "theft")
	var sum := VoiceWords.money(coin * JourneyPurse.CP_PER_CROWN)   # the Person's wealth counts crowns; the purse coppers
	caption.emit(ScreenWords.w("inn.bubble.you_lift_from", {"sum": sum, "store": store.first_name(victim)}) if item == "purse" else ScreenWords.w("inn.bubble.you_take_of_s_takings", {"sum": sum, "store": store.first_name(victim)}), "deed")


## Rest until the next evening (a granted compression request). The clock then runs time.rest_compression times
## faster (default 120x: a whole day in about 15 s at day_length_min 30) and the schedule plays out on the way;
## `_finish_rest` puts everyone back on their evening spots. `instant` jumps at once (tools).
func rest_until_evening(instant := false) -> void:
	var day: int = store.day_of(store.tick)
	var target: int = (day + 1) * 1440 + EVENING_HOUR * 60
	if store.hour_of(store.tick) < EVENING_HOUR - 6:
		target = day * 1440 + EVENING_HOUR * 60
	_rest_target = target
	resting = true
	_rest_day0 = day
	_clock_acc = 0.0
	caption.emit(ScreenWords.w("inn.bubble.you_rest_until_tomorrow_evening"), "world")
	if instant:
		while store.tick < target:
			advance_minutes(mini(60, target - store.tick))
		_finish_rest()


## He gets up before the evening he asked for: the clock stays where it is, and a rest not taken mends nothing.
func break_rest() -> void:
	if not resting:
		return
	resting = false
	_rest_target = -1
	_clock_acc = 0.0
	_last_hour = store.hour_of(store.tick)
	refresh_schedule(true)
	var now_day := int(store.day_of(store.tick))
	if now_day != _rest_day0:
		if arrival_director != null:
			for s_k: int in players.keys():
				arrival_director.observe_day_advanced(s_k, now_day)
		day_changed.emit(now_day)
	caption.emit(ScreenWords.w("inn.bubble.you_get_up_before_evening"), "world")


func _finish_rest() -> void:
	resting = false
	_rest_target = -1
	_clock_acc = 0.0
	_last_hour = store.hour_of(store.tick)
	for id: int in npcs:
		var n = npcs[id]
		if n.is_down() and not n.dead:
			n.get_up(1.0)
		if not n.dead:
			n.foe = null
			n.talk_to = null
			n.go_away()
	refresh_schedule(true)
	for s: int in players:
		var a: RigActor = players[s].actor
		if a.is_down() and not a.dead:
			a.get_up(1.0)
		a.vitals.reset()
		var w := magic.will_of(a.actor_id)
		w.cur = w.max
	var new_day := int(store.day_of(store.tick))
	if arrival_director != null:
		for s_k: int in players.keys():
			arrival_director.observe_day_advanced(s_k, new_day)
	day_changed.emit(new_day)
	var when := String(scene.call(&"realm_date")) if scene != null and scene.has_method(&"realm_date") else ScreenWords.w("inn.bubble.day", {"new_day": new_day})
	caption.emit(ScreenWords.w("inn.bubble.you_rest_it_is_evening_again", {"when": when}), "world")


# ------------------------------------------------------------------ deeds

## Every Bubble deed (combat, matter, theft) -> one contract-shaped record -> the store; witnesses re-resolved by
## sight line (CrimeWitness: facing cones, hearing, a physics ray, the PPL_Witness notice roll).
func _deed(d: Dictionary, source: String) -> void:
	var kind := int(d.get("kind", 0))
	var agent := int(d.get("agent", 0))
	var targets: Array = []
	for t in d.get("targets", []):
		targets.append(int(t) if store.persons.has(int(t)) else 0)
	var pos := Vector3.ZERO
	var pl: Variant = d.get("place", Vector3.ZERO)
	if pl is Dictionary:
		pos = (pl as Dictionary).get("pos", Vector3.ZERO)
	elif pl is Vector3:
		pos = pl
	var victim: int = targets[0] if not targets.is_empty() else 0
	var kname: StringName = E.DEED_KINDS[kind] if kind >= 0 and kind < E.DEED_KINDS.size() else &"None"
	var loud_crime := kname in LOUD_CRIMES
	var wit: Array = witnesses_of(agent, victim, pos, loud_crime) if agent != 0 else []
	var mag := clampf(float(d.get("magnitude", 1.0)), 0.05, 2.0)
	if source == "matter" and kind == MatterDeeds.Kind.WOUND:
		mag = clampf(mag / 20.0, 0.1, 1.5)
	var payload: Array = d.get("payload", [0, 0])
	var rec := {"kind": kind, "subkind": String(d.get("subkind", "")), "agent": agent, "targets": targets,
		"place": int(store.venue), "magnitude": mag, "payload": [int(payload[0]) if payload.size() > 0 else 0, int(payload[1]) if payload.size() > 1 else 0],
		"witnesses": wit, "trace": 2 if not wit.is_empty() else 1, "attribution": 0,
		"slot": int(d.get("slot", -1)), "bubble_seq": int(d.get("bubble_seq", 0))}
	if kind == E.deed_kind(&"Theft"):
		rec.payload = [int(payload[0]), 0]
	store.submit_deed(rec)
	store.advance_ticks(0)           # apply deed immediately to store (B1: alive/outlaw/warrant state live this tick)
	var said := rec.duplicate()
	said.kind = E.DEED_KINDS[kind] if kind >= 0 and kind < E.DEED_KINDS.size() else &"None"
	barks.on_deed(said)              # BarkDirector reads token kinds
	var logged := rec.duplicate()
	logged.kind_name = String(E.DEED_KINDS[kind]) if kind >= 0 and kind < E.DEED_KINDS.size() else str(kind)
	logged.source = source
	logged.tick = store.tick
	logged.pos = pos
	deed_log.append(logged)
	if arrival_director != null and int(logged.slot) >= 0:
		arrival_director.observe_deed(int(logged.slot), logged)
	if kname == &"Kill" and agent != 0 and store.is_player(agent):
		_on_inn_murder(agent, victim, pos, wit)
	deed_recorded.emit(logged)


const LOUD_CRIMES: Array[StringName] = [&"Kill", &"Assault", &"Wound", &"Arson"]
const INN_LOUD_HEAR_MULT := 4.5          # 4.0 m * 4.5 = 18.0 m: covers the entire lit taproom for loud violence


## Who saw it: present, awake NPCs by facing cone, hearing and a clear physics line.
## Loud violent crimes (Kill / Assault / Wound / Arson) carry across the taproom so seated patrons cannot sit
## oblivious 5 m from a murder; stealth / pickpocketing keeps normal 4 m hearing.
func witnesses_of(agent: int, victim: int, act_pos: Vector3, loud := false) -> Array:
	var obs := observers()
	if loud:
		for o: Dictionary in obs:
			o["hear"] = INN_LOUD_HEAR_MULT
	return Witness.witnesses(store, agent, victim, act_pos, obs, _los)


## The room's eyes, as CrimeWitness reads them (also the awareness eye's: InnHud).
func observers() -> Array:
	var obs := []
	for id: int in npcs:
		var n = npcs[id]
		if not n.is_present() or n.is_down():
			continue
		var eye: Vector3 = n.global_position + Vector3(0, 1.1 if n.sitting != &"" else 1.5, 0)
		obs.append({"id": id, "pos": eye, "facing": Vector3(sin(n.rotation.y), 0, cos(n.rotation.y)),
			"awake": n.seat_action != &"sleep" or n.mode != &"seat"})
	return obs


func _los(from: Vector3, to: Vector3) -> bool:
	if not is_inside_tree():
		return true
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit.position as Vector3).distance_to(to) < 0.35


# ------------------------------------------------------------------ hits, matter harm, defeat

func _on_npc_hit(npc: RigActor, info: Dictionary) -> void:
	var a: RigActor = info.get("attacker")
	if a == null:
		return
	# Friends and the watch join in when a player starts a fight in the inn; timid nearby patrons stand and flee
	# instead of sitting calmly drinking beside a brawl (B1).
	if store.is_player(a.actor_id):
		for id: int in npcs:
			var n = npcs[id]
			if n == npc or not n.is_present() or n.is_down():
				continue
			var dist: float = (n as Node3D).global_position.distance_to(npc.global_position)
			if _fences(n) and (n.guard or store.opinion(id, npc.actor_id) >= 40) and dist < 14.0 and n.mode != &"fight":
				n.engage(a, 30.0)
				barks.say(id, "bark.crime.assault", 88, 0, "crime")
			elif not n.guard and dist < 10.0 and n.mode in [&"seat", &"stand", &"talk"]:
				if _fences(n) and store.opinion(id, npc.actor_id) >= 15:
					n.engage(a, 24.0)
				else:
					n.foe = a
					n._stand_off_bench()
					n.anim.action = &""
					n.anim.authored_w = 0.0
					n.talk_to = null
					n.mode = &"flee"
					n.fight_t = 14.0
				barks.say(id, "bark.crime.assault", 80, 0, "crime")


## B1: A killing inside the Sunken Flagon breaks the room open immediately: the watch and the bold go at him, the innkeeper calls out from
## her bar, who was closest to the dead kneels by them, everybody else makes for the door. If the watch is away he is fetched.
func _on_inn_murder(agent: int, victim: int, _pos: Vector3, wit: Array) -> void:
	var killer: RigActor = actors_by_id.get(agent)
	if killer == null or not is_instance_valid(killer):
		return
	var guard_engaged := false
	var saw := false
	ways.stale()
	_mourned_till = (int(store.day_of(store.tick)) + (1 if store.hour_of(store.tick) >= 6 else 0)) * 1440 + 6 * 60
	var near := 0
	for id: int in npcs:
		if id != victim and npcs[id].is_present() and not npcs[id].is_down() and not _fences(npcs[id]) and npcs[id].key != &"marta" \
				and store.opinion(id, victim) >= 20 and (near == 0 or store.opinion(id, victim) > store.opinion(near, victim)):
			near = id
	for id: int in npcs:
		var n = npcs[id]
		if id == victim or not n.is_present() or n.is_down():
			continue
		if not (id in wit) and (n as Node3D).global_position.distance_to(killer.global_position) > 16.0:
			continue
		saw = true
		if n.key == &"marta":
			n.call_out(killer)
			barks.say(id, "bark.crime.call_guard", 99, 0, "crime")
		elif id == near and actors_by_id.has(victim):
			n.kneel_by((actors_by_id[victim] as Node3D).global_position)
		elif _fences(n):
			n.engage(killer, 60.0)
			if n.guard:
				guard_engaged = true
			barks.say(id, "bark.crime.kill", 98, 0, "crime")
		else:
			n.foe = null
			n.anim.authored_w = 0.0
			n.leave_or_hold()
			barks.say(id, "bark.crime.kill", 94, 0, "crime")
	if saw and not guard_engaged and _fetching.is_empty():
		_fetching = {"killer": agent, "s": FETCH_S}


## Somebody has run for Watchman Rusk: he comes through the door when they can have been there and back (C5: he stood in it in the
## instant of the killing).
func _fetch_watch(dt: float) -> void:
	if _fetching.is_empty():
		return
	_fetching["s"] = float(_fetching["s"]) - dt
	if float(_fetching["s"]) > 0.0:
		return
	var killer: RigActor = actors_by_id.get(int(_fetching["killer"]))
	_fetching = {}
	var rusk_id := int(store.person_by_key(&"rusk"))
	var rusk = npcs.get(rusk_id)
	if killer == null or not is_instance_valid(killer) or killer.is_down() or rusk == null or rusk.is_down() or rusk.dead:
		return
	if not rusk.is_present():
		rusk.arrive(door_at, killer.global_position, 0.0, &"watch", true)
		_bind_actor(rusk)
	rusk.engage(killer, 60.0)
	barks.say(rusk_id, "bark.crime.kill", 100, 0, "crime")
	caption.emit(ScreenWords.w("inn.bubble.watch_bursts", {"who": store.first_name(rusk_id)}), "crime")


## A harmful spell that lands on a regular is an attack on them, as a blow is: they turn on the caster (Bold /
## Hot / the watch) or back away, and friends and the watch nearby join in (the same rules as a melee hit,
## _on_npc_hit). A benign one (a splash of Tide) is not an attack, so soak-then-shock can be set up; the shock is.
func _on_spell_impact(caster: int, spell: String, _point: Vector3, hit_actor: int, substance: String) -> void:
	if hit_actor == 0 or hit_actor == caster:
		return
	if store.is_player(caster) and store.persons.has(hit_actor):
		# what landed, readably (the HUD log): a soaked body is the point of Tide-then-Storm
		var who: String = store.first_name(hit_actor)
		var soak := float(mactors.body(hit_actor).get("soak", 0.0))
		var line := ScreenWords.w("inn.bubble.your_hits", {"spell": spell.replace("_", " "), "who": who})
		if substance == "water":
			line = ScreenWords.w("inn.bubble.your_soaks", {"spell": spell.replace("_", " "), "who": who, "soak": ScreenWords.w("inn.bubble.to_the_skin") if soak > 0.6 else ""})
		elif substance == "charge" and soak > 0.3:
			line = ScreenWords.w("inn.bubble.your_strikes_soaked_the_charge", {"spell": spell.replace("_", " "), "who": who})
		caption.emit(line, "deed")
	if not MagicSystem.HARMFUL.has(String(magic.data.spell(spell).get("legality_class", ""))):
		return
	# a charge locks the body up for as long as it runs (the spell's discharge seconds), then they react
	_provoke(hit_actor, caster, SHOCK_LOCK_S if substance == "charge" else 0.0)


func _provoke(victim: int, agent: int, delay := 0.0) -> void:
	var n = npcs.get(victim)
	var a: RigActor = actors_by_id.get(agent)
	if n == null or a == null or not n.is_present() or n.is_down() or not store.is_player(agent):
		return
	if n.mode == &"fire" or (n.mode in [&"fight", &"flee"] and n.foe == a):
		return
	n.provoked_after(a, delay)
	_on_npc_hit(n, {attacker = a})


## Somebody lies dead in the room by a player's hand: till six in the morning nobody sits, sings or talks of the day here.
func _room_mourns() -> bool:
	return _mourned_till >= 0


func _tick_mourning() -> void:
	if is_inside_tree() and not people_hold and not npcs.is_empty():
		if not ways.begun():
			var room := Rect2(Vector2(door_at.x, door_at.z), Vector2.ZERO)
			for s: Dictionary in Layout.seats().values():
				var at: Vector3 = scene.vpos(Vector3(s.pos.x, DungeonBuilder.FY, s.pos.y)) if s.pos is Vector2 else scene.vpos(s.pos)
				room = room.expand(Vector2(at.x, at.z))
			ways.begin(room.grow(2.0), door_at.y - 0.05)
		ways.tick(get_world_3d().direct_space_state)
	for id: int in npcs:
		var n = npcs[id]
		n.mourns = _room_mourns()
		if n.left_room:
			n.left_room = false
			n.go_away()
			mactors.unregister(id)
		elif _room_mourns() and n.mode in [&"seat", &"walk"] and not n.is_down() and n.key != &"marta":
			n.leave_or_hold()                   # whoever comes to, or sat with his back to it
		if n.mode == &"hold" and not _barred.has(id) and (n as Node3D).global_position.distance_to(door_at) < 1.0:
			_barred[id] = true
			caption.emit(ScreenWords.w("inn.bubble.watch_waits", {"who": store.first_name(id)}), "crime")
		# Who is in the room is in the matter book, who is not is not, by whichever way they came or went: a spell, a fire and a
		# shock know nobody else (a guest who stood there was flown through).
		if n.is_present() != mactors.bodies.has(id) and not planted_out_of_book:
			book_mended.append([String(n.key), String(n.mode), int(store.tick)])
			if n.is_present():
				_bind_actor(n)
			else:
				mactors.unregister(id)
	if _room_mourns() and store.tick >= _mourned_till:
		_mourned_till = -1
		_barred.clear()
		for id: int in npcs:
			if npcs[id].dead and npcs[id].is_present():         # taken up in the night
				npcs[id].go_away()
				mactors.unregister(id)
			npcs[id].mourns = false
		refresh_schedule(true)


var book_mended: Array = []            # [who, doing what, when]: whom the pass above found wrongly in or out of the book
static var planted_out_of_book := false      # op_lint: static ok, tests only (test_first_evening_old_room FE10): as it was until 30 December


## Who steps up to a man with a blade: the watch, and who has the heart for it. The innkeeper has her house to think of, and nobody young.
func _fences(n: RigActor) -> bool:
	return n.guard or n.retaliate and n.key != &"marta" and not n.young


## Tests only (test_first_evening_old_room FE10): whoever fire or shock brings down is booked as killed, as it was until 29 December.
static var planted_lying_is_dead := false


## Matter harm (fire, heat, shock) lands on the actor's own vitals; 0 hp goes through the actor's defeat rules. Whether they are dead
## the actor alone says: who only lies there and gets up again is no killing in the book. False: no harm was taken, nothing to book.
func _matter_damage(id: int, amount: float, kind: StringName, cause: Dictionary) -> bool:
	var a: RigActor = actors_by_id.get(id)
	if a == null:
		return true
	if a.is_down():
		return false
	damage_log.append({id = id, amount = amount, kind = kind, agent = int(cause.get("agent", 0)), tick = region.tick})
	if kind == &"shock" and amount > 1.0 and npcs.has(id):
		_provoke(id, int(cause.get("agent", 0)), SHOCK_LOCK_S)     # caught by a bolt's reach through the wet
	a.vitals.hp -= amount
	if amount > 2.0:
		a.anim.hit_react(Vector3(0, 0, -1), clampf(amount / 15.0, 0.2, 1.0))
	if a.vitals.hp <= 0.0:
		var attacker: RigActor = actors_by_id.get(int(cause.get("agent", 0)))
		var info := {attacker = attacker, family = &"", dtype = String(kind), zone = &"torso", kind = &"matter", heavy = false,
			push = Vector3.ZERO, dir = Vector3.ZERO, damage = amount}
		a._fall(info, Vector3(0, 0, -1), 0)
		var b := mactors.body(id)
		if not b.is_empty():
			b.dead = a.dead or planted_lying_is_dead
	return true


signal taken_out(slot: int, guard: String)      # struck down by the watch over a crime of his (InnEvening leads him out, to the cell)
static var planted_goes_free := false      # op_lint: static ok, tests only: he gets up in the same room, free, as until 29 December
var _taken := {}                                # slot -> the guard's name, "" when the room itself brought him down

func _on_player_downed(slot: int, info: Dictionary) -> void:
	down_t[slot] = 0.0
	var pv: Dictionary = info.get("preview", {})
	player_downed.emit(slot, info)
	caption.emit(ScreenWords.w("inn.bubble.you_are_down"), "defeat")
	_taken.erase(slot)
	var by := int(info.get("attacker_id", 0))
	var guard: bool = npcs.has(by) and npcs[by].guard
	var crimes: Array = deed_log.filter(func(d: Dictionary) -> bool: return int(d.get("agent", 0)) == int(players[slot].person) and not (d.get("witnesses", []) as Array).is_empty() \
			and String(d.get("kind_name", "")) in ["Kill", "Assault", "Wound", "Theft", "Arson"])
	if npcs.has(by) and not planted_goes_free and (guard and not crimes.is_empty() or crimes.any(func(d: Dictionary) -> bool: return String(d["kind_name"]) == "Kill")):
		_taken[slot] = store.first_name(by) if guard else ""
		caption.emit(ScreenWords.w("inn.bubble.the_watch_has_you"), "crime")


func _on_dialogue_outcome(pid: int, npc_id: int, what: String) -> void:
	var npc = npcs.get(npc_id)
	var me: RigActor = actors_by_id.get(pid)
	if npc != null:
		npc.talk_to = null
	match what:
		"combat":
			if npc != null and me != null:
				npc.engage(me, 60.0)
				caption.emit(ScreenWords.w("inn.bubble.draws_steel", {"store": store.first_name(npc_id)}), "world")
		"jailed":
			caption.emit(ScreenWords.w("inn.bubble.you_go_quietly_a_night_in_the"), "world")
		"fined":
			caption.emit(ScreenWords.w("inn.bubble.you_pay_the_fine"), "world")


## The watch acts on an arrest goal: walks up to the wanted player and opens the arrest conversation.
func _guard_duty(_dt: float) -> void:
	for id: int in npcs:
		var n = npcs[id]
		if not n.guard or not n.is_present() or n.is_down() or n.mode == &"fight":
			continue
		var g: Dictionary = store.goals_of(id)
		if StringName(g.get("goal", "")) != &"arrest":
			continue
		var target := int(g.get("target", 0))
		if not store.is_player(target):
			continue                     # an arrest of a regular stays in the sim (no scene to play yet)
		var k := "%d:%d:%d" % [id, target, int(g.get("cause", 0))]
		if arrest_opened.has(k):
			continue
		var t: RigActor = actors_by_id.get(target)
		if t == null or t.is_down():
			continue
		var d: float = n.global_position.distance_to(t.global_position)
		if d > 2.2:
			if n.mode in [&"seat", &"stand"] or (n.mode == &"walk" and n.walk_then != &"talk"):
				n._stand_off_bench()
				n.anim.authored_w = 0.0
				n.walk_to = t.global_position
				n.walk_then = &"talk"
				n.mode = &"walk"
			elif n.mode == &"walk":
				n.walk_to = t.global_position
			continue
		arrest_opened[k] = true
		n.mode = &"talk"
		n.talk_to = t
		n.seat_pos = n.global_position if n.standing_post else n.seat_pos
		caption.emit(ScreenWords.w("inn.bubble.blocks_your_way", {"store": store.first_name(id)}), "world")
		dialogue.choose(target, id, "open")


# ------------------------------------------------------------------ presentation hooks

func _on_dialogue_response(pid: int, resp: Dictionary) -> void:
	var enriched := resp
	if arrival_director != null:
		var sl := int(store.slot_of(pid))
		if sl >= 0 and arrival_director.has_slot(sl):
			enriched = arrival_director.enrich_dialogue_response(sl, pid, resp)
	var who := int(enriched.get("npc", 0))
	var speaker: RigActor = actors_by_id.get(who)
	if speaker != null and is_instance_valid(speaker):
		ResidentTalk.play_lines(speaker.rig, who, enriched.get("lines", []), int((store.person(who) as Dictionary).get("mood", 0)), actors_by_id.get(pid))
	dialogue_response.emit(pid, enriched)


## "Mags whittles at a stick of pine." is written when Mags does it: it waits while she walks or has her hands full, and is
## left out when that goes on.
const TELL_WAITS_S := 25.0
const TELL_S := 9.0
var _tells: Array = []


func _do_tells(dt: float) -> void:
	for i in range(_tells.size() - 1, -1, -1):
		var e: Array = _tells[i]
		var n: RigActor = npcs.get(int(e[0]))
		var habit: StringName = SaidGestures.TELLS.get(String(e[1]), SaidGestures.STILL)
		var does := SaidGestures.at_table(habit, n) if n != null else &"yes"
		e[2] = float(e[2]) - dt
		if does == &"no" or (n != null and does == &"yes" and not n.rig.act_out(habit, TELL_S)):
			if float(e[2]) <= 0.0:
				_tells.remove_at(i)
			continue
		_tells.remove_at(i)
		caption.emit(InnCaptionsT.tell_prose(store.first_name(int(e[0])), String(e[1])), "tell")   # lane scenes: prose, not "(Mags: stare)"


func _on_bark(sid: int, text: String, priority: int, kind: String, duration: float) -> void:
	if _room_mourns() and not (kind in ["crime", "fire"]):
		return                              # no knots and no weather over a dead man
	var n = npcs.get(sid)
	if n != null and text.contains("*"):
		match SaidGestures.at_table(SaidGestures.of(text), n):
			&"yes": n.rig.act_out(SaidGestures.of(text), maxf(duration, TELL_S))
			&"no":
				text = SaidGestures.bare(text)
				if text == "":
					return
	var at: Vector3 = (n.global_position + Vector3(0, 1.7, 0)) if n != null else Vector3.ZERO
	if arrival_director != null:
		for s_k: int in players.keys():
			arrival_director.observe_bark(s_k, sid, BarkLabel.plain(text), kind)
	bark_shown.emit(sid, text, priority, at)
	if not headless and n != null and float_barks and BarkLabel.spoken(text) != "":
		BarkLabel.spawn(self, at, text, duration, priority, sid)


func _opening_name(n: StringName) -> String:
	return String(props.get(String(n), {}).get("label", String(n).replace("_", " ")))


# ------------------------------------------------------------------ replication / determinism

func state_hash() -> int:
	return hash([store.state_hash(), host.bus.journal_hash()])


func full_hash() -> int:
	return hash([store.state_hash(), host.bus.journal_hash(), host.state_hash()])
