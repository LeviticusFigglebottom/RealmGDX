class_name DbBossLive
extends Node
## Cloud DB item 2 (docs/cloud/db/BOSSES.md): a boss fight in a mounted site level, on the occupants' own bestiary.
##
## ValleySiteDungeons._install makes one under each level of a site whose plan has a boss (DbBossBook.card) and keeps
## it in its slot state (`boss`). On the boss's level it finds the boss body (the first body of the boss pack, bestiary
## id "site_<pack key>#0"), names it, gives it its health and poise, holds its escort in the walls when a phase calls
## them out, and then, each frame, reads the fight off the bestiary:
##   - a new wind-up of the boss: DbBossFight says what it is; the tell is lengthened or shortened to it (the drawn
##     wind-up is the rule's, OccupantBody), a signature says its line (with the answer when the striker knows the
##     weakness) and its cue (the `cue` signal: sound and look ids for the PC), and its blow is weighted (`deal_k`,
##     DungeonBestiary._blow); a gaze lands on whoever faces it when the wind-up ends;
##   - a blow on the boss: its phase follows its health; a new phase staggers it, says its line and cue and starts its
##     room actions: adds (the held escort comes out), dark (the room's lights go down and its tells come quicker),
##     collapse (stones, warned by dust, that hurt whoever stands under them, the boss too), flood (hurts all but those
##     up by the dais), fire (patches of burning floor), ward (the boss takes a fifth until its anchors are broken);
##   - how much a blow hurts it: DbBossFight.taken_k, given to the bestiary as the boss record's `taken_k`.
## Its points (ValleySiteDungeons.nearest_use/use_point, id "b|<point>"): the book and the survivor that teach the
## weakness (over the bus: site_dungeon_progress "boss_learn"), the ward's anchors, and the other ways out ("boss_end",
## DbBossEnd). No trap and no hazard here kills: like the site's traps they leave a breath (the boss's own blows can).
## Per player slot (known weaknesses are the striker's own); SiteRng on the plan's seed; no theme nouns.

signal said(text: String)

var speaking := false                 # the notice going out now is this fight's own
signal cue(kind: String, sound: String, visual: String)

const NODE_NAME := "DbBoss"
const S := 1.0 / 16.0
const KEY := 0x0B0E
const POINT_REACH_M := 2.2
const PLACE_CLEAR_VOX := 24.0
const HELD_S := 1.0e9
const SEEN_MORE_M := 0.2              # a blow hurts a hand's breadth beyond what is drawn
var _string := 0                       # blows since he last stood and breathed
var _recover0 := -1.0                 # his body's own pause after a blow
const TURN_S := 2.6                   # a phase's face is turned in this long (the clip `signature` of a body that has faces)

var sd: ValleySiteDungeons = null
var slot := -1
var level := 0
var site_id := ""
var plan: Dictionary = {}
var near: Dictionary = {}
var built: Dictionary = {}
var card: Dictionary = {}
var fight: DbBossFight = null
var best: DungeonBestiary = null
var boss_id := ""
var add_ids: Array[String] = []
var points: Dictionary = {}          # point id -> {kind, cell: Vector3i (absolute voxel) | follow: true, ending?}
var arena_check: Dictionary = {}
var engaged := false
var finished := false
var swing_n := 0
var base_windup := 0.6
var body_hp := 0.0                    # the body's own health before it was made a boss
var lines: Array[String] = []         # every line said (the HUD gets each by `said`; tests read them)
var cues: Array = []                  # every cue [kind, sound, visual]
var drawn := false                    # somebody looks at this level
var marks: Dictionary = {}            # a hazard's number -> BossSigns: what is seen of it
var _mark_n := 0
var _grit: Array = []                 # of stones that have landed
var hazards: Array = []               # live stones and fire: {kind, at (world), lands, until, hit}
var bowls: LordBowls = null              # the bowls his dark is answered with, where his hall has some
var event: LordEvent = null            # his hall has pieces with a state: arrival, charge, a phase by a deed, an end (LordEvent)
var sealed := false
var _last_windup_at := -1.0
var _gaze_at := -1.0
var turned_n := 0                      # false strokes shown so far
var lessons: BossLessons = null       # what his strokes say to the one who fights him
var _cur: Dictionary = {}
var _room: Dictionary = {}            # action -> {next: sim time}
var _dark_until := -1.0
var _lights: Array = []               # [OmniLight3D, energy]
var _rng: SiteRng = null
var _burn_acc := 0.0
var _burn_at := -1.0
var _left_line := ""                  # "one thing is left ...": taken back when he takes it (QA AUDIT_11 row 8: it had to wait and came minutes later)
var _worn: Node3D = null              # his own thing, seen on him (DbLordThing)
var _worn_item := ""
var fall: LordFall = null              # what his hall does now that he is slain
var _falling: Variant = null          # Array while his fall is being told: what is said goes in here and is shown as one
var _tell_line := ""                  # the tell of the stroke now on his body: said late it would be a false one
var reach: Dictionary = {}            # the boss's level: the cells a player can stand on (its trophy lies on one)
var _trophy_seen: Node3D = null       # the plain stand-in of a trophy nobody draws yet
var _trophy_rec: Dictionary = {}      # the body it is on, until it is taken
var hosted := false                   # his hall is no roster site's (DbBarrow): nothing of a level's furnishing is asked for
var household: Array[String] = []     # those of his hall who are his by the place, not by his pack: they stand back when he rises
var seen: Dictionary = {}             # how far his body draws each blow (DbBossBook.of_body "reach"): it hurts no farther; {} a borrowed body
var turns_until := -1.0               # sim time until which he shows the face of a new phase: he stands, faces them, strikes at nobody
static var faces: Object = null       # (tests put their own show_phase in)
var resumed := 0                      # the phase the save found him in (0: he had not been fought)
var _nearest := false                  # the cells looked through come nearest first (near_cells)
var _adds_called := false             # some phase of his calls the escort by name (else his second phase does)


## The fight for the level of `prep` (ValleySiteDungeons.prepare) standing in `slot`, or null when the plan has no boss.
static func make(p_sd: ValleySiteDungeons, p_slot: int, prep: Dictionary, site: Dictionary, bestiary: DungeonBestiary, session: Object) -> DbBossLive:
	var t := Time.get_ticks_usec()
	var c := DbBossBook.card(site.get("plan", {}), site.get("near", {}))
	t = _lap(p_sd, "card", t)
	if c.is_empty():
		return null
	var n := DbBossLive.new()
	n.name = NODE_NAME
	n.sd = p_sd
	n.slot = p_slot
	n.level = int(prep.get("level", 0))
	n.site_id = String(site.get("site_id", ""))
	n.plan = site.get("plan", {})
	n.near = site.get("near", {})
	n.hosted = bool(n.plan.get("hosted", false))
	n.built = prep.get("built", {})
	n.card = c
	n._rng = SiteRng.new(int(n.plan.get("seed", 0)), KEY).fork(n.level)
	var save := SiteDungeonSave.of(session) if session != null else null
	var tags: Array = save.boss_end_tags(n.site_id) if save != null else []
	n.sealed = tags.any(func(t: Variant) -> bool: return String(t).begins_with("sealed@")) and not tags.has("starved")
	var settled := save != null and (int(save.site_state(n.site_id).get("boss_slain", 0)) != 0 or save.boss_settled(n.site_id))
	if n.sealed and save != null and session != null:
		var d0 := int(String(tags.filter(func(t: Variant) -> bool: return String(t).begins_with("sealed@"))[0]).trim_prefix("sealed@"))
		var days := int((DbBossBook.rules().get("endings", {}) as Dictionary).get("starve_days", 3))
		if DbBossEnd.today(session) >= d0 + days and session.has_method(&"submit_sim_command"):
			session.call(&"submit_sim_command", 0, &"site_dungeon_progress", {site_id = n.site_id, action = "boss_end", arg = "starved"})
			settled = true
			n.sealed = false
	t = _lap(p_sd, "save", t)
	n._place_points(prep.get("reach", {}), settled, prep.get("near_cells", prep.get("room_cells", {})), prep.has("near_cells"))
	t = _lap(p_sd, "points", t)
	if n.level == int(c.level):
		n.reach = prep.get("reach", {})
	n._show_trophy()
	t = _lap(p_sd, "trophy", t)
	n._field_alone(bestiary)
	t = _lap(p_sd, "field", t)
	if n.level == int(c.level) and bestiary != null and not settled:
		n.best = bestiary
		n.arena_check = DbBossBook.arena(n.built, String(c.room), prep.get("reach", {}), {}, _stands_m(bestiary, String(c.pack_key)))
		t = _lap(p_sd, "arena", t)
		n.fight = DbBossFight.new(c.def, {}, n.arena_check.get("drop", []))
		n.fight.feints = int(n.plan.get("tier", 1)) >= int((DbBossBook.rules().get("feint", {}) as Dictionary).get("tier_min", 2))
		t = _lap(p_sd, "fight", t)
		n._take_body()
		t = _lap(p_sd, "his numbers", t)
		n._resume(save.boss_phase(n.site_id) if save != null else 0)
		t = _lap(p_sd, "body", t)
	n.drawn = not (prep.get("meshes", []) as Array).is_empty()
	if n.level == int(c.level) and ((c.def as Dictionary).has("event") or not LordPieces.of(n.plan).is_empty()):
		n.best = bestiary
		n.finished = settled
		n.event = LordEvent.make(n, n.drawn)
		if n.event != null and n.event.H.has("circles_mps") and not n.boss_rec().is_empty():
			n.boss_rec()["circles_mps"] = float(n.event.H.circles_mps)      # between two blows he goes round the hero on his guard (DungeonBestiary._circle)
		_lap(p_sd, "event", t)
	return n


## What each part of putting him there costs the frame (ValleySiteDungeons.step_ms).
static func _lap(p_sd: ValleySiteDungeons, part: String, since_us: int) -> int:
	if p_sd != null:
		p_sd._note("the lord: " + part, since_us)
	return Time.get_ticks_usec()


## How high the boss of pack `key` stands at his tallest, metres; 0 when his body's file does not say.
static func _stands_m(b: DungeonBestiary, key: String) -> float:
	var rec := b.find("site_%s#0" % key)
	if rec.is_empty():
		return 0.0
	return float(DbBossBook.of_body("needs", String(rec.get("figure", rec.species))).get("high", 0.0)) * float(rec.get("size_k", 1.0))


# ------------------------------------------------------------------ the phase in the save

## A save made in the middle of the fight finds him in the phase it had come to, with the health that phase begins at: the
## face he had, never less health than he had, and nothing won by saving. (Of the escort, the anchors and the stones
## nothing is kept: that phase's room begins anew.) Whoever goes out, takes a stair or falls gives it up: forget().
func _resume(p: int) -> void:
	var rec := boss_rec()
	var n := mini(p, fight.phases().size() - 1)
	if rec.is_empty() or n <= 0:
		return
	resumed = n
	fight.phase = n
	var ai: MonsterAI = rec.ai
	var left := String(LordEvent.read(_save(), site_id).get("hp", ""))      # (a phase that began by a deed: he had more left than its own share)
	ai.hp = ai.max_hp * maxf(float(fight.phase_row(n).get("at", 1.0)), clampf(left.to_float(), 0.0, 1.0))
	rec["face"] = n


## What the room does as a fight goes on from the save: everything the phases so far have begun (a ward only when it is
## this phase's own), and the escort when it would have been called by now.
func _room_so_far() -> Array:
	var out: Array = []
	for i in fight.phase + 1:
		for a: Variant in fight.phase_row(i).get("room", []):
			if not fight.drop.has(String(a)) and not out.has(String(a)) and (String(a) != "ward" or i == fight.phase):
				out.append(String(a))
	if fight.phase > 0 and not _adds_called:
		out.append("adds")
		_adds_called = true
	return out


func _mark_phase(n: int) -> void:
	var save := _save()
	var sess := _session()
	if save == null or sess == null or not sess.has_method(&"submit_sim_command"):
		return
	sess.call(&"submit_sim_command", 0, &"site_dungeon_progress", {site_id = site_id, action = "boss_phase", arg = str(n)})


## The hero has left the fight by his own feet or was carried from it: whoever comes back finds a boss who has rested.
## (Not for a load, which puts him where the save was made.)
static func forget(session: Object) -> void:
	var save := SiteDungeonSave.of(session) if session != null else null
	if save == null or not session.has_method(&"submit_sim_command"):
		return
	for sid: Variant in save.site_ids():
		if save.boss_phase(String(sid)) > 0:
			session.call(&"submit_sim_command", 0, &"site_dungeon_progress", {site_id = String(sid), action = "boss_phase", arg = "0"})
		if not (save.site_state(String(sid)).get("boss_hall", []) as Array).is_empty() and int(save.site_state(String(sid)).get("boss_slain", 0)) == 0 and not save.boss_settled(String(sid)):
			session.call(&"submit_sim_command", 0, &"site_dungeon_progress", {site_id = String(sid), action = "boss_hall", arg = "seen=1"})      # his hall is whole again too


# ------------------------------------------------------------------ the body

func _take_body() -> void:
	var want := "site_%s#0" % String(card.pack_key)
	var pre := "site_%s#" % String(card.pack_key)
	var rec := {}
	for r: Dictionary in best.occupants:
		if String(r.id) == want:
			rec = r
		elif String(r.id).begins_with(pre):
			add_ids.append(String(r.id))
		elif bool(r.get("db_household", false)):
			household.append(String(r.id))
	if rec.is_empty():
		return
	boss_id = want
	var def: Dictionary = card.def
	var ai: MonsterAI = rec.ai
	var k := clampf(float(def.get("hp_k", 1.0)), 1.0, float(DbBossBook.rules().get("hp_k_max", 4.0)))
	body_hp = ai.max_hp
	var dk := float(rec.get("dmg_k", 1.0))                # the delve setting's weight, on top of the band
	var stats: Dictionary = ai.species_data.get("stats", {})
	var fit := DbBossBook.body_band(ai.max_hp * k, float(stats.get("damage", 12.0)) / maxf(dk, 0.01), int(plan.get("tier", 1)))
	ai.species_data = ai.species_data.duplicate(true)      # its own: its kin keep their blows
	(ai.species_data["stats"] as Dictionary)["damage"] = float(fit.damage) * dk
	rec["blow_max"] = float(fit.damage) * dk * float((DbBossBook.rules().get("body_band", {}) as Dictionary).get("deal_k_max", 9.0))      # whatever else weighs on a stroke of his (DungeonBestiary._blow)
	ai.max_hp = float(fit.health) * clampf(float(def.get("band_k", 1.0)), 0.5, 2.5)   # (a body that shatters needs more of it)
	if sealed:
		ai.max_hp *= float((DbBossBook.rules().get("endings", {}) as Dictionary).get("sealed_hp_k", 0.55))
	ai.hp = ai.max_hp
	ai.morale = 100.0                                      # a lord does not run at the last of his health: his last part is fought (played 30 Dec: the troll fled 21 s)
	rec.max_poise = maxf(float(def.get("poise", rec.max_poise)), float((DbBossBook.rules().get("body_band", {}) as Dictionary).get("poise_min", 0.0)))
	rec.poise = rec.max_poise
	rec.display_name = String(card.name)
	rec["db_boss"] = String(card.id)
	rec["guard_k"] = float((DbBossBook.rules().get("body_band", {}) as Dictionary).get("guard_k", 1.0))
	rec["taken_k"] = _taken_k
	var look := String((def.get("look_as", {}) as Dictionary).get(String(rec.species), ""))
	if look != "":
		rec["look_as"] = look                  # (the people's painter: a figure of his own among his kind)
	rec["opens"] = _open_for
	base_windup = float(rec.windup_s)
	lessons = BossLessons.new(self)
	seen = DbBossBook.of_body("reach", String(rec.get("figure", rec.species)))
	if not seen.is_empty():                                # his own body: he comes as near as his shorter blow needs
		rec["reach_m"] = maxf(0.2, _near_reach(rec) + SEEN_MORE_M - maxf(float(rec.radius), float(rec.front_m)) - DungeonBestiary.PLAYER_RADIUS_M - 0.35)
	# the escort waits in the walls until a phase calls it out (at most adds_max of them), or, when none does, until the
	# boss's first later phase that leaves the room alone: every boss is met alone first, so his tells can be learnt
	_adds_called = false
	for ph: Variant in def.get("phases", []):
		if ((ph as Dictionary).get("room", []) as Array).has("adds"):
			_adds_called = true
	_hold_escort()
	_wear(rec)
	if hosted:
		rec["db_seated"] = true          # he keeps his seat until somebody comes into his hall, or strikes him there


## His one own thing is seen on him in the fight (a body that draws its own piece needs nothing of ours).
func _wear(rec: Dictionary) -> void:
	var item := SiteTrophy.item_for(plan, String(card.id))
	if DbLordThing.too_small(item):      # a ring on a finger: told of, not hung beside his hand
		return
	if String(SiteTrophy.body_row(SiteTrophy.figure_of(plan)).get("piece", "")) != "":
		return
	_worn = DbLordThing.node(item)
	if _worn == null:
		return
	_worn.name = "LordThing"
	add_child(_worn)
	_worn_item = item
	_worn_follows()


## It goes where his drawn body goes, and off him when he has fallen (then it lies there: _show_trophy).
func _worn_follows() -> void:
	if _worn == null:
		return
	var rec := boss_rec()
	if finished or rec.is_empty() or not bool(rec.alive):
		_worn.queue_free()
		_worn = null
		return
	var high := best._height_of(rec)
	var at: Vector3 = best.cell_to_world(rec.cell)                    # as his body is drawn, not where the rules have it this tenth of a second
	if rec.get("drawn_at") is Vector3:
		at = best.world_base + (rec.drawn_at as Vector3)
	elif rec.get("drawn") is Vector3:
		at = rec.drawn
	var basis := Basis(Vector3.UP, float(rec.get("drawn_yaw", (rec.get("body", {}) as Dictionary).get("yaw", rec.yaw))))
	var p := DbLordThing.hang(_worn_item, high, float(rec.radius), maxf(float(rec.radius), float(rec.front_m)))
	_worn.global_transform = Transform3D(basis.scaled(Vector3.ONE * DbLordThing.size_on(high)), at + basis * p)


## The escort waits, at most adds_max of them.
func _hold_escort() -> void:
	_quiet_escort()
	for id: String in add_ids.slice(0, int(DbBossBook.rules().get("adds_max", 4))):
		var a := best.find(id)
		if not a.is_empty() and bool(a.alive):
			a.reel_t = HELD_S
			a.reel_kind = ""
			a["db_held"] = true


## He rises from his seat, and those of his hall who live stand back from the one he will meet alone.
func _rise(rec: Dictionary, at: Vector3) -> void:
	if not bool(rec.get("db_seated", false)):
		return
	rec.erase("db_seated")
	rec.reel_t = float(DbBarrow.rules().get("rise_s", 1.2))
	rec.reel_kind = ""
	rec.rise_anim_t = 0.0
	if at.is_finite():
		best._face(rec, at)
	add_ids.append_array(household)
	for id: String in household:
		var a := best.find(id)
		if not a.is_empty():
			a.hold_t = 0.0
			(a.ai as MonsterAI).state = &"idle"
	_hold_escort()


## One of his household who is struck while he stands back has been called out by it; one felled by what breaks bones
## (the second time too, which the bestiary does not ask) is not there to be called again.
func _provoked(hit: Dictionary) -> void:
	var id := String(hit.get("target_id", ""))
	var a := best.find(id) if household.has(id) else {}
	if a.is_empty():
		return
	var dt := String(hit.get("damage_type", ""))
	if bool(hit.get("defeated", false)) and ((a.rise_unless as Array).has(dt) or DungeonBestiary.BURN_UNLESS.has(dt)):
		a.bones_broken = true
	if bool(a.get("db_held", false)):
		a.erase("db_held")
		a.reel_t = minf(float(a.reel_t), 0.3)


## Those who come at his call are his household, not his equals (rules.body_band.escort).
func _quiet_escort() -> void:
	var E: Dictionary = (DbBossBook.rules().get("body_band", {}) as Dictionary).get("escort", {})
	if E.is_empty():
		return
	var low := DbBossBook.body_band(0.0, 0.0, int(plan.get("tier", 1)))
	for id: String in add_ids:
		var a := best.find(id)
		if a.is_empty():
			continue
		var ai: MonsterAI = a.ai
		ai.max_hp = minf(ai.max_hp, float(low.health) * float(E.get("health", 1.0)))
		ai.hp = minf(ai.hp, ai.max_hp)
		ai.species_data = ai.species_data.duplicate(true)
		var st: Dictionary = ai.species_data["stats"]
		st["damage"] = minf(float(st.get("damage", 12.0)), float(low.damage) * float(E.get("damage", 1.0)) * float(a.get("dmg_k", 1.0)))


## Shot at from where no way leads: a door barred from his own side is his to open. True when one opened makes a way.
func _open_for(rec: Dictionary, hero: Vector3) -> bool:
	var sess := _session()
	if sess == null or best.paths == null or not sess.has_method(&"submit_sim_command"):
		return false
	var mps: Dictionary = built.get("mission_points", {})
	for id: String in best.paths.shut.keys():
		if not id.begins_with("oneway:"):
			continue
		var from := String((mps.get(id, {}) as Dictionary).get("from_room", ""))
		var at := _from_point(id)
		if from == "" or not at.is_finite():
			continue
		var there := best.paths.way(Vector3(rec.cell), best.world_to_cell(at))
		if there.is_empty() or best.cell_to_world(there[-1]).distance_to(at) > 2.0:
			continue                                 # not on its open side, or no way to it
		var box: Array = best.paths.shut[id]
		best.paths.open_door(id)
		var pts := best.paths.way(Vector3(rec.cell), hero)
		if pts.is_empty() or pts[-1].distance_to(hero) * S > 2.0:
			best.paths.shut_door(id, box[0], box[1])
			continue
		sess.call(&"submit_sim_command", int((best._rows[0] as Dictionary).get("slot", 0)) if not best._rows.is_empty() else 0, &"site_dungeon_progress",
			{site_id = site_id, action = "open_oneway", arg = id.trim_prefix("oneway:")})
		sd.sync_blockers(slot)
		_say(DbBossBook.line(card, "unbars"))
		_cue(fight.phase, "unbars")
		return true
	return false


## Where whoever opens point `id` stands, in the world.
func _from_point(id: String) -> Vector3:
	var mp: Dictionary = (built.get("mission_points", {}) as Dictionary).get(id, {})
	return sd._stand_world(slot, mp.pos as Vector3i) if mp.get("pos") is Vector3i else Vector3.INF


func boss_rec() -> Dictionary:
	return best.find(boss_id) if best != null and is_instance_valid(best) and boss_id != "" else {}


func known(player_slot: int) -> bool:
	var save := _save()
	return save != null and not save.boss_known(player_slot, site_id).is_empty()


func _save() -> SiteDungeonSave:
	var w: Object = sd.world if sd != null else null
	return SiteDungeonSave.of(w.get(&"session")) if w != null else null


func _session() -> Object:
	return sd.world.get(&"session") if sd != null and sd.world != null else null


const TURN_K := 0.2                      # while he turns the face of a new part to them he is whole, and hardly hurt: he is to be looked at then,
                                         # not hewn at (two lords fell to one who only swings, 30 December)


## What he says as he rises: his own words, or the shorter ones his hall was laid out with (`lord.intro`).
func _intro() -> String:
	var L := LordBowls.of(plan)
	return String(L.intro) if L.has("intro") else DbBossBook.line(card, "intro")


func _taken_k(rec: Dictionary, dtype: String, striker: int) -> float:
	if fight == null:
		return 1.0
	return fight.taken_k(dtype, float(rec.hold_t) > 0.0 and float(rec.hold_t) < 50.0, known(striker)) * (event.guard_k() if event != null else 1.0) * (TURN_K if best.sim_time < turns_until else 1.0)



# ------------------------------------------------------------------ the frame

func _ready() -> void:
	if best != null and not best.combat_hit.is_connected(on_hit):
		best.combat_hit.connect(on_hit)
		best.enemy_attack_resolved.connect(_was_met)
	_learns_sounds()


func _process(_dt: float) -> void:
	_worn_follows()
	if (_trophy_seen != null or not _trophy_rec.is_empty()) and not SiteTrophy.is_open(_session(), site_id):   # taken, by whoever took it
		if _trophy_seen != null:
			_trophy_seen.queue_free()
			_trophy_seen = null
		if not _trophy_rec.is_empty():
			_trophy_rec["taken"] = true      # the figure is drawn without it (LordShow)
			_trophy_rec = {}
	step()
	mark_hazards()


## One look at the fight (each frame; tests call it after a combat tick).
func step() -> void:
	if finished and best != null and is_instance_valid(best):
		if event != null:
			event.tick(boss_rec(), {}, best.sim_time)      # his end goes on after him
		if fall != null:
			fall.tick(best.sim_time)
			if fall.done():
				fall = null
	if fight == null or finished or best == null or not is_instance_valid(best):
		return
	var rec := boss_rec()
	if rec.is_empty():
		return
	if not bool(rec.alive):
		_finish(rec)
		return
	var who := _nearest_row(rec)
	if not engaged:
		if who.is_empty() or sd.room_at(slot, (who.actor as Node3D).global_position) != String(card.room):
			return
		if bool(rec.get("unaware", false)) and not bool(rec.awake):
			return                                 # he came round behind him (SitePostsLive): met when he is noticed, or strikes
		if event != null and event.holds(who) and (planted_robbed or int(rec.hurt_by_slot) < 0):      # (whose hoard was opened, DungeonBestiary.rouse_keeper, waits for nobody to come near)
			return
		engaged = true
		_rise(rec, (who.actor as Node3D).global_position)
		rec.awake = true
		rec.lurk = false                       # a boss does not hide on his ceiling from one who has come for him
		rec.hurt_by_slot = int(who.slot)
		var intro := _intro() if resumed == 0 else DbBossBook.line(card, "phases/%d" % resumed)
		if known(int(who.slot)) and not hosted:      # (in the barrow his book lies a room before him, and one line is read as he comes)
			intro += " " + DbBossBook.line(card, "known_intro", {"known": DbBossBook.line(card, "weakness/known")})
		_say(intro)
		_cue(resumed)
		_start_room(fight.opening_room() if resumed == 0 else _room_so_far(), int(who.slot))
		if event != null:
			event.begin(who)
	var now := best.sim_time
	if now < turns_until:                      # his face is turning: whole, whatever strikes him meanwhile
		rec.hold_t = 0.0
		rec.special = ""
		rec.reel_t = maxf(float(rec.reel_t), turns_until - now)
		rec.reel_kind = ""
		if not who.is_empty():
			best._face(rec, (who.actor as Node3D).global_position)
	if _tell_line != "" and float(rec.hold_t) <= 0.0:
		_unsay_tell()
	if lessons != null:
		lessons.step(rec, now)
	if _follows or _presses:                   # it is his own blow he follows: the breath between two attackers is not for him
		best._token_free_at = minf(best._token_free_at, now)
	# a new wind-up
	if rec.has("windup_at") and float(rec.windup_at) != _last_windup_at and float(rec.hold_t) > 0.0:
		_last_windup_at = float(rec.windup_at)
		swing_n += 1
		var striker := int(who.get("slot", 0))
		var was_dark := fight.dark
		fight.dark = was_dark and SiteLoot.spare_k(_session(), striker, "dark") > 0.0       # (one who sees in the dark has his whole tell)
		var w := fight.windup(swing_n, base_windup, known(striker), rec.has("maimed_s"), _against_a_shield())
		fight.dark = was_dark
		if String(w.sig) == "" and String(w.stroke) == "":      # his everyday blow comes fast, never faster than one can see it
			w.s = maxf(float(w.s), float(DbBossBook.rules().get("plain_min_s", 0.0)))
			if _follows:                          # into a guard he has just broken he strikes as fast as he may
				w.s = minf(float(w.s), float(DbBossBook.rules().get("plain_min_s", 0.0)))
		_follows = false
		_presses = false
		_cur = w
		rec.hold_t = maxf(0.05, float(w.s) - (now - float(rec.windup_at)))
		if was_dark:
			_heard(rec)
		rec.windup_s = float(w.s)
		_shape(rec, w)
		_tolled = 0
		rec["turns_s"] = float(w.turns_s)      # a false stroke is one from the start: its sign shows (0: it is what it seems)
		rec["blow_yaw"] = float(rec.yaw)
		lessons.unlearnt(rec, striker)
		_runs_out(rec, w, float(w.s))
		if String(w.stroke) != "":
			_tell_stroke(String(w.stroke), String(w.read), striker)
		if String(w.sig) != "":
			lessons.begins(String(w.sig), String(w.read), striker)
			_cue(fight.phase, "tell_" + String(w.sig))
			if bool(w.gaze):
				_gaze_at = float(rec.windup_at) + float(w.s)
				rec["gaze_until"] = _gaze_at
	# a false stroke: it turns into the other shape while there is still time to answer that one
	if not (_cur.get("into", {}) as Dictionary).is_empty() and float(rec.hold_t) > 0.0 and float(rec.hold_t) <= float(_cur.turns_s):
		_cur = (_cur.into as Dictionary).duplicate()
		_shape(rec, _cur)
		_runs_out(rec, _cur, float(rec.hold_t))
		turned_n += 1
		lessons.begins(String(_cur.stroke) if String(_cur.stroke) != "" else String(_cur.sig), String(_cur.read), int(who.get("slot", 0)), true)
		_cue(fight.phase, ("stroke_" if String(_cur.stroke) != "" else "tell_") + String(rec.tell))
	# a named stroke: he turns after the hero until he commits, then its line stands
	if String(_cur.get("stroke", "")) != "" and float(rec.hold_t) > float(_cur.commit_s) and not who.is_empty() and (event == null or not event.at_stone()):
		var to := (who.actor as Node3D).global_position - best.cell_to_world(rec.cell)
		if Vector2(to.x, to.z).length() > 0.05:
			rec.yaw = atan2(to.x, to.z)
			rec["blow_yaw"] = rec.yaw
			if is_instance_valid(_low):
				_low.global_rotation.y = float(rec.yaw)
	_toll(rec)
	if _gaze_at > now and String(rec.reel_kind) == "staggered" and float(rec.reel_t) > 0.0:
		_gaze_off(rec)                         # struck out of it: a gaze broken off finds nobody
	if _gaze_at > 0.0 and now >= _gaze_at:
		_gaze_off(rec)
		_gaze(rec)
	if event != null:
		event.tick(rec, who, now)
	_apart(rec, now)
	BossCaster.tick(self, rec, who, now)              # cloud SK magic: the one spell of a boss that has one
	_room_tick(rec, now)


## What a raised guard does to him (his row's `shield`): blow upon blow held by it, and he takes the stroke no guard holds; a guard
## he has broken he does not wait for.
var fallen_card := ""                  # what was told when he fell
var name_hold := false                 # the key is being held to speak his name (DbBarrow)
var _held_in_row := 0
var _follows := false
var _presses := false
var _shield_told := false

func _against_a_shield() -> String:
	var s: Dictionary = fight.def.get("shield", {})
	if _follows:
		return "plain"
	return String(s.get("then", "")) if not s.is_empty() and _held_in_row >= int(s.get("held", 2)) else ""


func _was_met(ev: Dictionary) -> void:
	var s: Dictionary = fight.def.get("shield", {}) if fight != null else {}
	if s.is_empty() or String(ev.get("attacker_id", "")) != boss_id:
		return
	match String(ev.get("result", "")):
		"blocked":
			_held_in_row += 1
			var him := best.find(boss_id)
			if not him.is_empty() and String(him.reel_kind) == "recover" and s.has("press_s"):      # he presses on: a guard that only holds wins little time
				him.reel_t = minf(float(him.reel_t), float(s.press_s))
				_presses = true
		"guard_break":
			_held_in_row = 0
			_follows = true
			var rec := best.find(boss_id)
			if not rec.is_empty() and String(rec.reel_kind) == "recover":
				rec.reel_t = minf(float(rec.reel_t), float(s.get("follow_s", 0.1)))
			var row: Dictionary = best._row_for(best._rows, (rec.ai as MonsterAI).target_slot) if not rec.is_empty() else {}
			var act := row.get("actor") as RigActor       # the one he struck, nobody beside him
			if act != null and is_instance_valid(act) and String(_cur.get("read", "")) == "dodge" and not act.is_down():      # what no guard holds comes through it, though never to the death
				var had := act.vitals.hp
				act.vitals.hp = maxf(minf(had, 1.0), had - float(ev.get("damage", 0.0)) * float(s.get("through", 0.0)))
				ev["hp_lost"] = float(ev.get("hp_lost", 0.0)) + had - act.vitals.hp
				if not _shield_told:                  # once a fight he says what it was
					_shield_told = true
					_say(DbBossBook.line(card, "shield"))
			if act != null and is_instance_valid(act) and act.fsm.state == ActionFSM.State.STAGGER and act.fsm.stagger_len < float(s.get("arm_s", 0.0)):
				act.fsm.stagger(float(s.arm_s))
		_:
			_held_in_row = 0


## Two blows from two sides never land closer together than `blows_apart_s`: the later one is held back, and shown as much longer.
func _apart(rec: Dictionary, now: float) -> void:
	var least := float(DbBossBook.rules().get("blows_apart_s", 0.0))
	if least <= 0.0:
		return
	var by: Array = []
	for o: Dictionary in [rec] + (add_ids + household).map(func(id: String) -> Dictionary: return best.find(id)):
		if o.is_empty() or by.has(o):
			continue
		if o.has("held_back") and float(o.hold_t) <= 0.0:      # his next blow takes as long as ever
			o.windup_s = float(o.windup_s) - float(o.held_back)
			o.erase("held_back")
		if bool(o.alive) and float(o.hold_t) > 0.0 and not bool(o.get("db_held", false)) and float(o.hold_t) < 10.0:
			o["lands_at"] = now + float(o.hold_t)
		if float(o.get("lands_at", -INF)) > now - least:
			by.append(o)
	by.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.lands_at) < float(b.lands_at))
	for i in range(1, by.size()):
		var o2: Dictionary = by[i]
		var late := float((by[i - 1] as Dictionary).lands_at) + least - float(o2.lands_at)
		if late <= 0.0 or float(o2.hold_t) <= 0.0:
			continue
		if o2 == rec and (_gaze_at > now or event != null and (event.at_stone() or event.charging != "")):
			var o1: Dictionary = by[i - 1]              # (these go by a clock of their own: the other waits for them)
			if float(o1.hold_t) > 0.0:
				_hold_back(o1, float(o2.lands_at) + least - float(o1.lands_at), rec)
			continue
		_hold_back(o2, late, rec)


func _hold_back(o: Dictionary, late: float, rec: Dictionary) -> void:
	o.hold_t = float(o.hold_t) + late
	o.windup_s = float(o.windup_s) + late
	o.lands_at = float(o.lands_at) + late
	if o != rec:                                    # (the lord's own is told anew for every blow)
		o["held_back"] = float(o.get("held_back", 0.0)) + late


var _low: BossSigns = null             # the rim of the low blow that is on him
static var planted_no_rim := false     # (test: the low blow is not seen on the floor)

## The grit of a low blow, for the `secs` until it falls.
func _runs_out(rec: Dictionary, w: Dictionary, secs: float, far := 0.0) -> void:
	if is_instance_valid(_low):
		_low.queue_free()                  # (he was struck out of it, or its blow is past)
	_low = null
	if bool(w.get("low", false)) and not planted_no_rim:
		_low = BossSigns.low(self, best.cell_to_world(rec.cell as Vector3), far if far > 0.0 else low_reach(rec), float(w.cone_deg), float(rec.yaw), secs, swing_n)


## As far as the blow that is on him finds somebody, from his middle.
static func low_reach(rec: Dictionary) -> float:
	return maxf(float(rec.radius), float(rec.get("front_m", 0.0))) + float(rec.reach_m) + float(rec.get("blow_reach_add_m", 0.0)) + DungeonBestiary.PLAYER_RADIUS_M + 0.35


var _tolled := 0                       # tolls sounded for the blow that is on him

## A counted stroke (DbBossFight.stroke `tolls`): the bell, and a light on his raised weapon with it, brighter each time. Counted back from the
## landing, so that the last toll and the blow are one, however long he was held back.
func _toll(rec: Dictionary) -> void:
	var n := int(_cur.get("tolls", 0))
	if n <= 0 or float(rec.hold_t) <= 0.0 or not DbBossFight.tolls_now(_tolled, n, float(_cur.toll_s), float(rec.hold_t)):
		return
	_tolled += 1
	rec["tolled"] = _tolled
	_cue(fight.phase, "toll")
	_gleam(best.cell_to_world(rec.cell as Vector3) + Vector3.UP * (best._height_of(rec) + 0.3), 1.2 + 0.9 * _tolled, 2.6)


## In his dark one hears him before one sees him: a breath, his foot on the stone, and the crown catches what light there is.
func _heard(rec: Dictionary) -> void:
	_cue(fight.phase, "breath")
	var at := best.cell_to_world(rec.cell as Vector3)
	var v: Variant = sd.get(&"host") if sd != null else null
	var bank: Variant = (v as Object).get(&"sound_bank") if v is Object and is_instance_valid(v) else null
	if bank is SoundBank and is_instance_valid(bank):
		(bank as SoundBank).play_3d(&"pl_breath_near", at + Vector3.UP * 1.6, SoundBank.BUS_SFX, 12, slot, 0.8, 3.0, 28.0, "")
		(bank as SoundBank).play_3d(&"pe_step_stone_heavy", at, SoundBank.BUS_SFX, 11, slot, 0.85, 3.0, 24.0, "")
	_gleam(at + Vector3.UP * (best._height_of(rec) + 0.15) + Vector3(sin(float(rec.yaw)), 0.0, cos(float(rec.yaw))) * 0.45, 2.4, 1.8)


func _gleam(at: Vector3, energy: float, far_m: float) -> void:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	if _glint == null:
		_glint = OmniLight3D.new()
		_glint.name = "Glint"
		_glint.top_level = true
		_glint.light_color = Color("ffd98a")
		_glint.shadow_enabled = false
		add_child(_glint)
	_glint.omni_range = far_m
	_glint.global_position = at
	var tw := _glint.create_tween()
	tw.tween_property(_glint, ^"light_energy", 0.0, 0.5).from(energy)


var _glint: OmniLight3D = null


## The sign of the named stroke `st` (BossLessons), and its cue every time.
func _tell_stroke(st: String, read: String, striker := 0) -> void:
	lessons.begins(st, read, striker)
	_cue(fight.phase, "stroke_" + st)


## The wind-up now on his body is of shape `w` (DbBossFight.shape): what the blow, the telegraph's colour and the body
## read. rec.tell: "heavy", "sweep", "gaze", a named stroke's id, or "" for a plain blow; it changes when a stroke turns.
func _shape(rec: Dictionary, w: Dictionary) -> void:
	rec["tell"] = String(w.get("shown", "")) if String(w.get("shown", "")) != "" else (String(w.stroke) if String(w.stroke) != "" else String(w.sig))
	rec["deal_k"] = float(w.deal_k)
	rec["guard_break_blow"] = bool(w.guard_break)
	rec["parry_reel_k"] = float(w.parry_reel_k)
	rec["blow_cone_deg"] = float(w.cone_deg)
	rec["blow_reach_add_m"] = float(w.reach_add_m)
	if not seen.is_empty():                    # as far as this stroke is drawn, and what a named one adds of its own
		var far := float(seen.get(rec.tell, seen.get("plain", 0.0)))
		if float(w.get("false_reach_m", 0.0)) > 0.0:       # a false stroke of which only a part lands
			far = minf(far, float(w.false_reach_m))
		rec["blow_reach_add_m"] = float(w.reach_add_m) + far * float(rec.size_k) - _near_reach(rec)
		if float(w.get("false_cone_deg", 0.0)) > 0.0:
			rec["blow_cone_deg"] = float(w.false_cone_deg)
			rec["blow_yaw"] = float(rec.yaw)
	rec["blow_low"] = bool(w.get("low", false))
	rec["tolls"] = int(w.get("tolls", 0))
	rec["stroke"] = String(w.stroke)
	if not LordBowls.of(plan).is_empty():       # in a hall laid by hand he strikes in strings, and then stands and breathes: that is when one strikes him, or drinks
		if _recover0 < 0.0:
			_recover0 = float(rec.recover_s)
		_string += 1
		var spent := bool(w.get("big", false)) or _string >= int(DbBossBook.rules().get("string", 3))
		rec.recover_s = _recover0 + (float(DbBossBook.rules().get("spent_s", 0.0)) if spent else 0.0)
		if spent:
			_string = 0


## The shorter of his plain and his heavy blow, from his middle.
func _near_reach(rec: Dictionary) -> float:
	return minf(float(seen.get("plain", 9.0)), float(seen.get("heavy", 9.0))) * float(rec.size_k)


## A new phase of his begins: a body with faces turns to that one, in place of the stagger, and strikes at nobody until it
## is done; one without is staggered as ever. (DungeonBestiary.show_phase comes with the bodies.)
func _show_phase(rec: Dictionary, n: int) -> void:
	rec["face"] = n
	if event != null and event.starts_at_once():
		return                                 # (what his hall has him do then is the sign of it: he does not stand to be looked at first)
	var by: Object = faces if faces != null else best
	# signal_fit: ok (DungeonBestiary.show_phase comes with the bosses' own bodies, claude/prod-roost-beast; until then no face turns)
	if not by.has_method(&"show_phase"):
		return
	by.call(&"show_phase", rec, n, TURN_S)
	if faces == null and not MonsterLook.clips(String(rec.get("figure", ""))).has("signature"):
		return
	turns_until = best.sim_time + TURN_S
	rec.reel_t = TURN_S
	rec.reel_kind = ""
	if (rec.ai as MonsterAI).state == &"telegraph":
		rec.ai.call("_transition", &"stalk")      # the blow he had begun is let go


func _gaze_off(rec: Dictionary) -> void:
	_gaze_at = -1.0
	rec.erase("gaze_until")


static var planted_robbed := false       # tests only: he lets himself be robbed where he lies, as before

func _nearest_row(rec: Dictionary) -> Dictionary:
	var me := best.cell_to_world(rec.cell)
	var out := {}
	var bd := INF
	for row: Dictionary in best._rows:
		var a := row.get("actor") as Node3D
		if a == null or not is_instance_valid(a):
			continue
		var d := a.global_position.distance_to(me)
		if a is RigActor and (a as RigActor).is_down():
			d += 1000.0                            # one who lies there is nobody to fight while another stands
		if d < bd:
			bd = d
			out = row
	return out


## A blow landed on someone in this level: when it was the boss, its phase follows its health.
func on_hit(hit: Dictionary) -> void:
	if fight == null or finished:
		return
	if String(hit.get("target_id", "")) != boss_id:
		_provoked(hit)
		return
	var rec := boss_rec()
	if rec.is_empty():
		return
	if not engaged:
		engaged = true
		_rise(rec, Vector3.INF)
		_say(_intro())
	if bowls != null and fight.warded:
		bowls.glance(best.cell_to_world(rec.cell) + Vector3.UP * 1.2)
	if event != null:
		event.struck()
		if bool(hit.get("blocked", false)):
			event.turned_blow()
	var ai: MonsterAI = rec.ai
	_phases(fight.on_hp(ai.hp / maxf(ai.max_hp, 1.0)) if not bool(hit.get("defeated", false)) else [], int(hit.get("slot", 0)))
	if bool(hit.get("defeated", false)):
		_finish(rec)


## The phases he has just come into (DbBossFight.on_hp, on_deed), one after another.
func _phases(evs: Array, striker: int) -> void:
	var rec := boss_rec()
	for ev: Dictionary in evs:
		rec.hold_t = 0.0
		rec.reel_t = float(ev.reel_s)
		rec.reel_kind = "staggered"
		_gaze_off(rec)
		_show_phase(rec, int(ev.phase))
		_mark_phase(int(ev.phase))
		var by_blows := DbBossBook.line(card, "hall/phase_%d_by_blows" % int(ev.phase)) if event != null and not event.by_deed else ""
		_say(by_blows if by_blows != "" else DbBossBook.line(card, "phases/%d" % int(ev.phase)))      # (what its words speak of has to have happened)
		_cue(int(ev.phase))
		var acts: Array = (ev.room as Array).duplicate()
		if not _adds_called and (fight.phase_row(int(ev.phase)).get("room", []) as Array).is_empty():
			acts.append("adds")                   # (a phase that has the room itself against him needs nobody more)
			_adds_called = true
		if event != null:
			event.phase_began(rec)
		_start_room(acts, striker)


func _finish(_rec: Dictionary) -> void:
	if finished:
		return
	finished = true
	_unsay_tell()
	_lights_back()
	hazards.clear()
	_room.clear()
	# What his last blow brings is one thing to read: how he falls (a hall made for him has its own words) and what becomes of his people.
	_falling = []
	if event != null:
		event.ended(_rec)
	if _falling.is_empty():
		_say(DbBossBook.line(card, "slain"))
	if hosted:
		_household_falls()                    # (his own words say that they fall with him)
	fall = LordFall.make(self)
	if fall.begin(_rec, add_ids) > 0 and not hosted:
		_say(DbBossBook.line(card, "fallen/people"))
	for id: String in add_ids:
		var a := best.find(id)
		if not a.is_empty() and bool(a.get("db_held", false)):
			a.reel_t = 0.0                    # (one with no way out comes out to a dead master)
	_hear("slain")
	var all := " ".join(PackedStringArray(_falling))
	_falling = null
	var got := DbBossBook.plain_thing(DbBossEnd.relic_of(_session(), site_id))
	var card_lines := [all, DbBossBook.line(card, "holds", {"relic": got, "whose": DbBossBook.line(card, "whose")}) if got != "" else "", (sd as DbBarrow).what_now(_here_slot()) if hosted and sd is DbBarrow else ""]
	card_lines = card_lines.filter(func(t: String) -> bool: return t != "")
	if not card_lines.is_empty():
		fallen_card = "\n".join(PackedStringArray(card_lines))      # he is down; what you hold; where to go now
		best.notice_alone.emit(fallen_card)
		best.fall_told.emit(String(card.name) if bool(card.named) else String(card.body))      # (no second notice tells it)
	_leave_trophy()


## The dead of his hall stood at his word: with him they fall, and stay down.
func _household_falls() -> void:
	var n := 0
	for id: String in household:
		var a := best.find(id)
		if a.is_empty():
			continue
		a.bones_broken = true
		a.rise_at = -1.0
		if bool(a.alive):
			a.alive = false
			a.corpse_t = 0.0
			a.hold_t = 0.0
			a.special = ""
			n += 1


static func _bones_whole(rec: Dictionary) -> bool:
	return not bool(rec.alive) and not bool(rec.bones_broken) and float(rec.rise_s) > 0.0


# ------------------------------------------------------------------ the one thing taken from the body by hand

## The slain boss's body leaves its trophy (SiteTrophy) where it lies: at the body file's `trophy` point when it has one
## (life.points, the standing figure's, turned as he faced), else where he fell; on the nearest floor a player can stand
## on, clear of the level's other points.


func _leave_trophy() -> void:
	var rec := boss_rec()
	var session := _session()
	if rec.is_empty() or session == null:
		return
	rec["lies_at"] = Transform3D(Basis(Vector3.UP, float(rec.yaw)), best.cell_to_world(rec.cell))
	rec["alone"] = false
	rec["taken"] = false
	var w := SiteTrophy.lies(String(rec.get("figure", rec.species)), rec.lies_at as Transform3D, false)
	var c := SiteTrophy.spot(reach, _abs_cell(w), built.get("origin", Vector3i.ZERO) as Vector3i, _others())
	var r: Variant = session.call(&"submit_sim_command", maxi(0, int(rec.get("hurt_by_slot", 0))), &"site_dungeon_progress",
		{site_id = site_id, action = "trophy_lay", arg = SiteTrophy.lay_arg(level, c, SiteTrophy.item_for(plan, String(card.id)))})
	if r is Dictionary and bool((r as Dictionary).get("ok", false)):
		_trophy_rec = rec
		_show_trophy()
		_left_line = SiteTrophy.words("trophy_left", SiteTrophy.state(session, site_id, plan, near))
		if hosted:
			_left_line = ""                     # (the card of his fall has told it)
		else:
			_say(_left_line)


## The place built again after he was slain: SiteTrophy.with_alone had his body fielded so that his figure can show the
## thing without him. It is dead from the start: it neither fights, wakes, rises, drops a hoard nor counts as a kill.
func _field_alone(bestiary: DungeonBestiary) -> void:
	var rec := bestiary.find("site_%s#0" % String(card.pack_key)) if bestiary != null and fight == null and points.has("trophy") else {}
	if rec.is_empty():
		return
	var at := sd._stand_world(slot, points["trophy"].cell as Vector3i)
	var xf := Transform3D(Basis(Vector3.UP, float(rec.yaw)), at)
	var off := SiteTrophy.lies(String(rec.get("figure", rec.species)), xf, true) - at
	xf.origin -= Vector3(off.x, 0.0, off.z)          # so the thing itself is at the point
	rec.merge({alive = false, awake = false, lurk = false, hold_t = 0.0, corpse_t = 2.0, rise_at = -1.0, bones_broken = true,
		loot_rolled = true, cell = bestiary.world_to_cell(at), alone = true, taken = false, lies_at = xf}, true)
	(rec.ai as MonsterAI).hp = 0.0
	_trophy_rec = rec


func _abs_cell(w: Vector3) -> Vector3i:
	return Vector3i(sd.world_cell(slot, w).floor()) + (built.get("origin", Vector3i.ZERO) as Vector3i)


func _furnishing() -> Array:
	if hosted:
		return []
	var out := SiteLive.points(plan, level).values()
	for id: Variant in (sd.state(slot).get("posts_at", []) as Array):
		out.append({pos = id})
	return out


## Every other thing on the level that answers the interact key.
func _others() -> Array[Vector3i]:
	var out: Array[Vector3i] = [built.get("entrance_pos", Vector3i.ZERO) as Vector3i]
	for m: Variant in (built.get("mission_points", {}) as Dictionary).values():
		out.append((m as Dictionary).get("was", (m as Dictionary).pos) as Vector3i)
	for v: Variant in (built.get("link_points", {}) as Dictionary).values():
		out.append(v as Vector3i)
	for v: Variant in _furnishing():
		out.append((v as Dictionary).pos as Vector3i)
	for p: Variant in points.values():
		if (p as Dictionary).has("cell") and not String((p as Dictionary).kind) in ["end", "anchor"]:
			out.append((p as Dictionary).cell as Vector3i)
	return out


## An open trophy of this level is a point of it, whether its body lies there or not. A plain stand-in is drawn while the
## body's file names no piece of its own (`trophy.piece`: the figures' lane draws that one from SiteTrophy.state).
func _show_trophy() -> void:
	var t := SiteTrophy.state(_session(), site_id, plan, near)
	if String(t.state) != "open" or int(t.level) != level or points.has("trophy"):
		return
	var c := t.cell as Vector3i
	if not reach.is_empty() and not reach.has(c - (built.get("origin", Vector3i.ZERO) as Vector3i)):
		c = SiteTrophy.spot(reach, c, built.get("origin", Vector3i.ZERO) as Vector3i, _others())   # the place was built anew since
	points["trophy"] = {kind = "trophy", cell = c}
	if String(t.piece) == "":
		_trophy_seen = SiteTrophy.stand_in(String(t.item))
		add_child(_trophy_seen)
		_trophy_seen.position = sd._stand_world(slot, c)      # (this node has no place of its own: its child stands in the world's frame)


# ------------------------------------------------------------------ the room

func _centre_world() -> Vector3:
	var rm: Dictionary = (built.rooms as Dictionary).get(String(card.room), {})
	if not rm.has("centre") and rm.has("lo"):          # (the barrow's rooms say only their corners: his dark put out no light, for it looked elsewhere)
		return sd._stand_world(slot, Vector3i((int(rm.lo.x) + int(rm.hi.x)) / 2, int(rm.get("floor_y", rm.lo.y)), (int(rm.lo.z) + int(rm.hi.z)) / 2))
	return sd._stand_world(slot, rm.get("centre", Vector3i.ZERO) as Vector3i)


func _start_room(actions: Array, striker: int) -> void:
	var R: Dictionary = (DbBossBook.rules().get("room", {}) as Dictionary)
	var now := best.sim_time
	for a_v: Variant in actions:
		var a := String(a_v)
		var r: Dictionary = R.get(a, {})
		match a:
			"adds":
				var n := 0
				var most := _adds_out() - (_out_now() if _add_turn else 0)      # so many of them fight at once: three who strike by turns leave no breath between two blows
				var held := func(id: String) -> bool: return bool(best.find(id).get("db_held", false))
				# who still waits comes before one who was felled gets up again; when a turn comes round only they do
				for id: String in add_ids.filter(held) + ([] if _add_turn else add_ids.filter(func(id: String) -> bool: return not held.call(id))):
					if n >= most:
						_next_add = maxf(_next_add, 0.0)
						_add_for = striker
						break
					var rec := best.find(id)
					if household.has(id) and not rec.is_empty() and _bones_whole(rec):
						rec.rise_at = now + DungeonBestiary.STIR_S      # felled, and nobody broke his bones: he comes again
						_called[id] = rec.rise_at
						rec.hurt_by_slot = striker
						n += 1
						continue
					if rec.is_empty() or not bool(rec.get("db_held", false)):
						continue
					rec.reel_t = 0.0
					rec.erase("db_held")
					rec.awake = true
					rec.hurt_by_slot = striker
					n += 1
				if n > 0 and not _add_turn and not hosted:      # (in the barrow his own words call them)
					_say(DbBossBook.line(card, "room/adds"))
			"ward":
				fight.raise_ward(known(striker))
				_ward_points()
				_say(DbBossBook.line(card, "ward_up", {"anchor": DbBossBook.line(card, "anchor")}))
			"dark" when _bowls() != null:
				bowls.dark(now)
				fight.dark = true
				_lights_down(float(r.get("light_k", 0.12)))
				if not _quiet():                      # (the phase's own line has said it, and the hall shows it)
					_say(DbBossBook.line(card, "room/dark_warn"))
				_cue(fight.phase, "dark")
				_room[a] = {next = now}
			"dark":
				_room[a] = {next = now + float(r.get("warn_s", 1.5)), warned = true}
				if not hosted:                        # (he has just said it himself, and one line at a time is read in a fight)
					_say(DbBossBook.line(card, "room/dark_warn"))
			"flood":
				_room[a] = {next = now + float(r.get("rise_s", 4.0))}
				_say(DbBossBook.line(card, "room/flood"))
			_:
				_room[a] = {next = now}


## How many of his people fight at once; the others stand and wait. One in a hall laid by hand; as many as the place says (`adds_out`,
## the barrow of every journey) or all of them.
func _adds_out() -> int:
	return 1 if not LordBowls.of(plan).is_empty() else maxi(1, int(plan.get("adds_out", 99)))


func _out_now() -> int:
	return add_ids.filter(func(id: String) -> bool:
		var a := best.find(id)
		return not a.is_empty() and bool(a.alive) and not bool(a.get("db_held", false))).size()


## The next of his people steps out some seconds after one before him has fallen.
var _next_add := -1.0                     # -1: nobody is to come; 0: when one who is out falls; else at this time
var _add_for := 0
var _add_turn := false                    # the next of those who wait, not a call for all of them

## Bones nobody broke stand up again of themselves (DungeonBestiary): he too waits until none of the others is out and the breath
## between two of them is over, or two would fight at once where one may.
var _called := {}                         # id: when he whom a call raised will stand

func _risers_wait(now: float) -> void:
	if _adds_out() >= add_ids.size():
		return
	var pause := float(plan.get("next_add_s", DbBossBook.rules().get("next_add_s", 6.0)))
	var room_left := _adds_out() - _out_now() - int(_next_add >= 0.0)
	for id: String in add_ids:
		var rec := best.find(id)
		if rec.is_empty() or bool(rec.alive) or float(rec.rise_at) < 0.0 or float(rec.rise_at) >= DungeonBestiary.DORMANT_AT:
			continue
		if float(rec.rise_at) == float(_called.get(id, -1.0)):
			continue
		if room_left <= 0:
			rec.rise_at = maxf(float(rec.rise_at), now + pause)
		elif float(rec.rise_at) <= now + DungeonBestiary.STIR_S:
			room_left -= 1


func _add_tick(now: float) -> void:
	_risers_wait(now)
	if _next_add < 0.0:
		return
	if _out_now() >= _adds_out():
		_next_add = 0.0
		return
	if _next_add == 0.0:
		_next_add = now + float(plan.get("next_add_s", DbBossBook.rules().get("next_add_s", 6.0)))
	elif now >= _next_add:
		_next_add = -1.0
		if add_ids.any(func(id2: String) -> bool: return bool(best.find(id2).get("db_held", false))):
			_add_turn = true                     # (the next of those who wait, not another call)
			_start_room(["adds"], _add_for)
			_add_turn = false


func _room_tick(rec: Dictionary, now: float) -> void:
	_add_tick(now)
	var R: Dictionary = (DbBossBook.rules().get("room", {}) as Dictionary)
	for a: String in _room.keys():
		var st: Dictionary = _room[a]
		var r: Dictionary = R.get(a, {})
		if now < float(st.next):
			continue
		match a:
			"collapse", "fire":
				var n := int(r.get("stones" if a == "collapse" else "patches", 3))
				var lands := now + float(r.get("warn_s", 1.5))
				for p: Vector3 in DbBossFight.spots(_centre_world(), n, r.get("ring_m", [1.5, 5.5]), _rng):
					hazards.append({kind = a, at = p, lands = lands, until = lands + (float(r.get("last_s", 0.0)) if a == "fire" else 0.0), hit = false})
				rec["room_act"] = a                    # what he does to the room, and the sim time at which it lands
				rec["room_lands"] = lands
				_say(DbBossBook.line(card, "room/%s_warn" % a))
				_cue(fight.phase, a)
				st.next = now + float(r.get("every_s", 8.0))
			"flood":
				for row: Dictionary in best._rows:
					var act := row.get("actor") as RigActor
					if act == null or not is_instance_valid(act) or sd.room_at(slot, act.global_position) != String(card.room):
						continue
					var dais := sd._stand_world(slot, ((built.mission_points as Dictionary).get("boss", {}) as Dictionary).get("pos", Vector3i.ZERO) as Vector3i)
					if Vector2(act.global_position.x - dais.x, act.global_position.z - dais.z).length() > float(r.get("safe_m", 2.6)):
						_hurt(act, float(r.get("hurt", 3.0)), "room/flood_hurt")
				st.next = now + float(r.get("every_s", 2.0))
			"dark" when bowls != null:
				if bowls.until < 0.0:                    # (he lost his dark a while ago, and takes it again)
					_start_room(["dark"], -1)
				elif bowls.tick(now):
					_bowls_burn(now, String(bowls.row.get("waited", "")))
			"dark":
				if _dark_until < 0.0:
					fight.dark = true
					_dark_until = now + float(r.get("dur_s", 12.0))
					_lights_down(float(r.get("light_k", 0.12)))
					if not hosted or not bool(st.get("warned", false)):
						_say(DbBossBook.line(card, "room/dark"))
					st.erase("warned")
					_cue(fight.phase, "dark")
					st.next = _dark_until
				else:
					fight.dark = false
					_dark_until = -1.0
					_lights_back()
					_say(DbBossBook.line(card, "room/dark_back"))
					st.next = now + maxf(1.0, float(r.get("every_s", 26.0)) - float(r.get("dur_s", 12.0)))
	# stones fall and fire burns
	var keep: Array = []
	var said_fire := false
	_burn_acc += clampf(now - _burn_at, 0.0, 0.25) if _burn_at >= 0.0 else 0.0   # the fight's own clock, not the frame's
	_burn_at = now
	var burn_now := false
	var fr: Dictionary = R.get("fire", {})
	if _burn_acc >= float(fr.get("burn_every_s", 0.5)):
		_burn_acc = 0.0
		burn_now = true
	for h: Dictionary in hazards:
		if now < float(h.lands):
			keep.append(h)
			continue
		if String(h.kind) == "collapse":
			if not bool(h.hit):
				h.hit = true
				_stone(h, rec)
			continue
		if now <= float(h.until):
			if burn_now or not bool(h.hit):
				if not bool(h.hit):
					h.hit = true
					if not said_fire:
						said_fire = true                 # one line a volley of fire, not one a patch
						_say(DbBossBook.line(card, "room/fire"))
				for row: Dictionary in best._rows:
					var act := row.get("actor") as RigActor
					if act != null and is_instance_valid(act) and _flat(act.global_position, h.at as Vector3) <= float(fr.get("radius_m", 1.2)) and _open_to(act, h.at as Vector3):
						_hurt(act, float(fr.get("hurt", 5.0)), "room/fire_hurt")
			keep.append(h)
	hazards = keep


const GRIT_LIES := 12                 # so many spots of grit stay where stones came down

## Every stone on its way and every burning spot is seen where it does its harm (until 30 December they were a line of words alone).
func mark_hazards() -> void:
	if not drawn or not is_inside_tree() or best == null or not is_instance_valid(best) or hazards.is_empty() and marks.is_empty():
		return
	var now := best.sim_time
	var there := {}
	for h: Dictionary in hazards:
		if not h.has("mark"):
			_mark_n += 1
			h["mark"] = _mark_n
			var at := h.at as Vector3
			if String(h.kind) == "fire":
				marks[_mark_n] = BossSigns.fire(self, at, float(((DbBossBook.rules().room as Dictionary).fire as Dictionary).radius_m), _mark_n)
			else:
				var rm: Dictionary = (built.rooms as Dictionary)[String(card.room)]
				var pal := built.pal as VoxelPalette
				marks[_mark_n] = BossSigns.stone(self, at, Vector2.ONE * 2.0 * float(((DbBossBook.rules().room as Dictionary).collapse as Dictionary).radius_m), \
					maxf(2.0, (int((rm.hi as Vector3i).y) - int(rm.floor_y) - 4) * 0.0625), maxf(0.05, float(h.lands) - now), pal.color_of(int((pal.groups[&"drock"] as Array)[0])), _mark_n, true)
		there[int(h.mark)] = float(h.lands)
		if String(h.kind) == "fire" and now >= float(h.lands):
			(marks[int(h.mark)] as BossSigns).burn()
	for k: int in marks.keys():
		if there.has(k):
			continue
		var m := marks[k] as BossSigns
		marks.erase(k)
		if m.kind == "stone" and not finished:
			m.lies()
			_grit.append(m)
			if _grit.size() > GRIT_LIES:
				(_grit.pop_front() as Node).queue_free()
		else:
			m.queue_free()


## The bowls of his hall, when it was laid out with some (LordBowls); made when first asked for.
func _bowls() -> LordBowls:
	if bowls == null and not LordBowls.bowls_in(LordBowls.of(plan)).is_empty() and not built.is_empty():
		bowls = LordBowls.make(self, LordBowls.of(plan))
		add_child(bowls)
	return bowls


## They burn again: his dark is over, for a while.
func _bowls_burn(now: float, text: String) -> void:
	bowls.over()
	fight.dark = false
	_lights_back()
	_say(text)
	if _room.has("dark"):
		(_room["dark"] as Dictionary).next = now + LordBowls.AGAIN_S


func _stone(h: Dictionary, rec: Dictionary) -> void:
	var r: Dictionary = ((DbBossBook.rules().get("room", {}) as Dictionary).get("collapse", {}) as Dictionary)
	var rad := float(r.get("radius_m", 1.4))
	var hit_any := false
	for row: Dictionary in best._rows:
		var act := row.get("actor") as RigActor
		if act != null and is_instance_valid(act) and _flat(act.global_position, h.at as Vector3) <= rad and _open_to(act, h.at as Vector3):
			_hurt(act, float(r.get("hurt", 16.0)), "room/collapse")
			hit_any = true
	if bool(rec.alive) and _flat(best.cell_to_world(rec.cell), h.at as Vector3) <= rad + float(rec.radius):
		var ai: MonsterAI = rec.ai
		var rows: Array = best._rows
		var striker := int((rows[0] as Dictionary).get("slot", 0)) if not rows.is_empty() else 0
		best._damage_occupant(rec, ai.max_hp * float(r.get("boss_hurt_frac", 0.08)), "crush", striker, Vector3.DOWN, 80, "room")
		_say(DbBossBook.line(card, "room/collapse_boss"))
	elif not hit_any:
		pass


## No shut door and no wall between a man and what burns or falls there.
func _open_to(act: RigActor, at: Vector3) -> bool:
	return not best.wall_between(best.world_to_cell(Vector3(at.x, act.global_position.y, at.z)), best.world_to_cell(act.global_position))


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


const HARMS := {"room/flood_hurt": "water", "room/fire_hurt": "fire", "room/collapse": "stones"}


## What of a harm of the room or of his gaze is left to the player `act` (a lord's thing in the pack: SiteLoot.spare_k).
func _spared(act: RigActor, what: String) -> float:
	for row: Dictionary in best._rows:
		if row.get("actor") == act:
			return SiteLoot.spare_k(_session(), int(row.get("slot", 0)), what)
	return 1.0


func _hurt(act: RigActor, hp: float, line_path: String) -> void:
	if act.vitals == null or act.is_down():
		return
	hp *= _spared(act, String(HARMS.get(line_path, "")))
	act.vitals.hp = maxf(1.0, act.vitals.hp - hp)
	lessons.harmed(line_path, hp)
	_say(DbBossBook.line(card, line_path))


func _gaze(rec: Dictionary) -> void:
	var g: Dictionary = (DbBossBook.rules().get("signatures", {}) as Dictionary).get("gaze", {})
	var me := best.cell_to_world(rec.cell)
	for row: Dictionary in best._rows:
		var act := row.get("actor") as RigActor
		if act == null or not is_instance_valid(act) or act.is_down():
			continue
		var to := me - act.global_position
		to.y = 0.0
		if to.length() > float(g.get("range_m", 14.0)):
			continue
		var fwd := Vector3(sin(act.face_yaw), 0.0, cos(act.face_yaw))
		if to.length() < 0.01 or rad_to_deg(fwd.angle_to(to.normalized())) <= float(g.get("cone_deg", 70.0)) * 0.5:
			var held := act.fsm != null and act.fsm.state == ActionFSM.State.BLOCK      # behind a raised guard: his wind, not his health
			if act.vitals != null:
				var sk := _spared(act, "gaze")
				if not held:
					act.vitals.hp = maxf(1.0, act.vitals.hp - float(g.get("hurt", 20.0)) * sk)
				act.vitals.stamina = act.vitals.stamina * lerpf(1.0, float(g.get("stamina_k", 0.5)), sk)
			_say(DbBossBook.line(card, "gaze_held" if held else "gaze_hit"))
			lessons.gazed(int(row.get("slot", 0)), not held)
		else:
			lessons.gazed(int(row.get("slot", 0)), false)
			_say(DbBossBook.line(card, "gaze_miss"))


func _lights_down(k: float) -> void:
	_lights_back()
	var vis: Node = get_parent().get_node_or_null("DungeonVisuals") if get_parent() != null and not hosted else get_parent()   # (the barrow's lights hang beside its walls)
	if vis == null:
		return
	var rm: Dictionary = (built.rooms as Dictionary).get(String(card.room), {})
	var c := _centre_world()
	var reach := float(mini((rm.hi as Vector3i).x - (rm.lo as Vector3i).x, (rm.hi as Vector3i).z - (rm.lo as Vector3i).z)) * S
	for n: Node in vis.find_children("*", "OmniLight3D", true, false):
		var l := n as OmniLight3D
		if _flat(l.global_position, c) <= reach:
			_lights.append([l, l.light_energy])
			l.light_energy *= k


func _lights_back() -> void:
	for p: Array in _lights:
		if is_instance_valid(p[0]):
			(p[0] as OmniLight3D).light_energy = float(p[1])
	_lights.clear()


# ------------------------------------------------------------------ points

## For the worker that builds level `lv`: the floor of the rooms _place_points looks for a place in, the cells nearest a room's middle first
## ({room: cells}). A great hall has seventy thousand, and to look through them all on the frame was the longest step of a stair.
static func near_cells(p_plan: Dictionary, p_built: Dictionary, lv: int, sorted: Dictionary) -> Dictionary:
	var pk := DbBossBook.boss_pack(p_plan)
	if pk.is_empty():
		return {}
	var rooms: Dictionary = p_built.get("rooms", {})
	var origin: Vector3i = p_built.get("origin", Vector3i.ZERO)
	var entry := String(p_built.get("entry", ""))
	var want: Array[String] = []
	if lv == 0:
		want.append(entry)
	if lv == int(pk.get("level", 0)):
		var ante := record_room(p_plan, rooms, String(pk.get("room", "")), entry)
		if not want.has(ante):
			want.append(ante)
	var out := {}
	for rid: String in want:
		var pool: Array = sorted.get(rid, [])
		var mid := _middle(rooms, rid, origin)
		var order: Array = []
		for i in pool.size():
			var c: Vector3i = pool[i]
			order.append([_off_middle(c, mid), i])         # (as far: the earlier one, as the search takes them)
		order.sort()
		var cells: Array[Vector3i] = []
		for o: Array in order:
			var at: Vector3i = pool[int(o[1])]
			cells.append(at)
		out[rid] = cells
	return out


static func _middle(rooms: Dictionary, rid: String, origin: Vector3i) -> Vector3:
	return Vector3(((rooms.get(rid, {}) as Dictionary).get("centre", Vector3i.ZERO) as Vector3i) - origin)


static func _off_middle(c: Vector3i, mid: Vector3) -> float:
	return Vector3(c).distance_to(mid) + absf(float(c.x - int(mid.x))) * 0.01


## `nearest`: the cells of `sorted` are near_cells' own.
func _place_points(reach: Dictionary, settled: bool, sorted := {}, nearest := false) -> void:
	_nearest = nearest
	if settled or reach.is_empty():
		return
	var def: Dictionary = card.def
	var from: Array = plan.get("learnt_from", (def.get("weakness", {}) as Dictionary).get("from", []))
	var rooms: Dictionary = built.get("rooms", {})
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	var rids: Array = rooms.keys()
	rids.sort()
	var cells: Dictionary = sorted if nearest or not sorted.is_empty() else SiteDungeonOccupants._cells_by_room(rooms, rids, reach, origin)
	var avoid: Array[Vector3i] = []
	for m: Variant in (built.get("mission_points", {}) as Dictionary).values():
		avoid.append((m as Dictionary).get("was", (m as Dictionary).pos) as Vector3i)
	for v: Variant in (built.get("link_points", {}) as Dictionary).values():
		avoid.append(v as Vector3i)
	for v: Variant in _furnishing():       # clues and puzzles: they would take the key pressed at his book
		avoid.append((v as Dictionary).pos as Vector3i)
	avoid.append(built.get("entrance_pos", Vector3i.ZERO) as Vector3i)
	var entry := String(built.get("entry", ""))
	if level == 0:
		if from.has("survivor"):
			var c := _cell_in(cells, entry, rooms, origin, avoid, 56.0)
			if c.x > -9999:
				points["survivor"] = {kind = "survivor", cell = c}
				avoid.append(c)
		for e: Variant in def.get("endings", []):
			if String((e as Dictionary).get("result", "")) == "sealed" and not sealed:
				var c2 := _cell_in(cells, entry, rooms, origin, avoid, 40.0)
				if c2.x > -9999:
					points["end:" + String((e as Dictionary).id)] = {kind = "end", ending = String((e as Dictionary).id), cell = c2}
					avoid.append(c2)
	if level != int(card.level):
		return
	if from.has("record"):
		var br := record_room(plan, rooms, String(card.room), entry)
		var c3 := _cell_in(cells, br, rooms, origin, avoid, 40.0)
		if c3.x > -9999:
			points["record"] = {kind = "record", cell = c3}
			avoid.append(c3)
	var dais: Vector3i = ((built.get("mission_points", {}) as Dictionary).get("boss", {}) as Dictionary).get("pos", (rooms.get(String(card.room), {}) as Dictionary).get("centre", Vector3i.ZERO))
	var k := 0
	for e: Variant in def.get("endings", []):
		var ed: Dictionary = e
		if String(ed.get("result", "")) == "sealed":
			continue
		if String(ed.get("kind", "")) in ["spare", "leave"] or hosted:      # (in the barrow it is said to his face)
			points["end:" + String(ed.id)] = {kind = "end", ending = String(ed.id), follow = true}
		else:
			points["end:" + String(ed.id)] = {kind = "end", ending = String(ed.id), cell = dais + Vector3i(k * 26, 0, 0)}
			k += 1


## The room his book lies in. From country number 5 on it is the last one on the level that nobody can go round: whoever comes to him has
## been through it. Before that, the one whose middle is nearest to his, which may be a side room behind a wall.
static func record_room(p_plan: Dictionary, rooms: Dictionary, boss_room: String, entry: String) -> String:
	if RegionSwitch.number() < RegionSwitch.TOWNED or planted_aside or String(p_plan.get("site_id", "")) == DbBarrow.site_id_of():
		return _antechamber(rooms, boss_room, entry)
	var G := SiteMission.graph(p_plan)
	if not G.has(entry) or not G.has(boss_room):
		return _antechamber(rooms, boss_room, entry)
	var way := [boss_room]                       # the shortest way in, loops and all, within this level
	var from := {entry: ""}
	var q: Array = [entry]
	while not q.is_empty():
		var cur: String = q.pop_front()
		for nb: Array in G[cur]:
			if not from.has(nb[0]) and rooms.has(nb[0]):
				from[nb[0]] = cur
				q.append(nb[0])
	if not from.has(boss_room):
		return _antechamber(rooms, boss_room, entry)
	while String(way[0]) != entry:
		way.push_front(from[way[0]])
	for i in range(way.size() - 2, 0, -1):
		if not reached_without(G, rooms, entry, boss_room, String(way[i])):
			return String(way[i])
	return entry


## Can he come from `entry` to `to` on this level and never set foot in `without`?
static func reached_without(G: Dictionary, rooms: Dictionary, entry: String, to: String, without: String) -> bool:
	var been := {entry: true}
	var q: Array = [entry]
	while not q.is_empty():
		for nb: Array in G[q.pop_front()]:
			if String(nb[0]) == without or been.has(nb[0]) or not rooms.has(nb[0]):
				continue
			if String(nb[0]) == to:
				return true
			been[nb[0]] = true
			q.append(nb[0])
	return false


static var planted_aside := false          # (test: the book where it lay, in the nearest room, wherever the way goes)


## The room next to the boss room (its nearest other than the entry when it can be), where its book lies.
static func _antechamber(rooms: Dictionary, boss_room: String, entry: String) -> String:
	var bc: Vector3 = Vector3((rooms.get(boss_room, {}) as Dictionary).get("centre", Vector3i.ZERO))
	var best_id := ""
	var bd := INF
	var ids: Array = rooms.keys()
	ids.sort()
	for id: String in ids:
		if id == boss_room:
			continue
		var d := bc.distance_to(Vector3((rooms[id] as Dictionary).get("centre", Vector3i.ZERO))) + (10000.0 if id == entry else 0.0)
		if d < bd:
			bd = d
			best_id = id
	return best_id if best_id != "" else entry


## A stand cell (absolute) in room `rid` nearest its middle and at least `clear` voxels from every cell of `avoid`
## (Vector3i(-9999...) when it has none).
## A cramped room gets it closer to its other things (half the clearance, then a quarter) rather than none: what teaches
## the weakness must be there to be found.
func _cell_in(cells: Dictionary, rid: String, rooms: Dictionary, origin: Vector3i, avoid: Array[Vector3i], clear: float) -> Vector3i:
	for k: float in [1.0, 0.5, 0.25]:
		var c := _cell_clear(cells, rid, rooms, origin, avoid, clear * k)
		if c.x > -9999:
			return c
	return Vector3i(-9999, -9999, -9999)


func _cell_clear(cells: Dictionary, rid: String, rooms: Dictionary, origin: Vector3i, avoid: Array[Vector3i], clear: float) -> Vector3i:
	var pool: Array = cells.get(rid, [])
	var mid := _middle(rooms, rid, origin)
	var best_c := Vector3i(-9999, -9999, -9999)
	var bd := INF
	for c_v: Variant in pool:
		var c: Vector3i = c_v
		var d := _off_middle(c, mid) if not _nearest else 0.0
		if d >= bd:                                # farther than one already found: no need to hold it against everything about it
			continue
		var ok := true
		for a: Vector3i in avoid:
			if Vector3(c + origin).distance_to(Vector3(a)) < clear:
				ok = false
				break
		if not ok:
			continue
		bd = d
		best_c = c + origin
		if _nearest:
			break
	return best_c


func _ward_points() -> void:
	for id: String in points.keys():
		if id.begins_with("anchor:"):
			points.erase(id)
	var rm: Dictionary = (built.rooms as Dictionary).get(String(card.room), {})
	var c: Vector3i = rm.get("centre", Vector3i.ZERO)
	var ring := int(float(((DbBossBook.rules().get("room", {}) as Dictionary).get("ward", {}) as Dictionary).get("ring_m", 4.5)) * 16.0)
	for i in fight.anchors_left:
		var a := TAU * float(i) / float(maxi(1, fight.anchors_left)) + 0.4
		points["anchor:%d" % i] = {kind = "anchor", cell = c + Vector3i(roundi(cos(a) * ring), 0, roundi(sin(a) * ring))}


## The points in use now: {id: world position}.
func use_points() -> Dictionary:
	var out := {}
	var rec := boss_rec()
	for id: String in points:
		var p: Dictionary = points[id]
		if String(p.kind) == "trophy" and not SiteTrophy.is_open(_session(), site_id):
			continue
		if String(p.kind) == "end":
			if finished or (fight == null and not p.has("cell")) or (event != null and not event.end_open(String(p.get("ending", "")))) or not _may_end(String(p.get("ending", ""))):
				continue
		if bool(p.get("follow", false)):
			if rec.is_empty() or not bool(rec.alive):
				continue
			out[id] = best.cell_to_world(rec.cell)
		else:
			out[id] = sd._stand_world(slot, p.cell as Vector3i)
	return out


## In a hall that says when (`end_from`, the phase): not before he is brought so low, and only for one who knows his name.
## In the barrow of every journey: for one who has read his name, and only while he stands open (or the key is being held:
## DbNameHold). Elsewhere, as it was.
func _may_end(ending: String) -> bool:
	var from := _end_from()
	if from < 0:
		if not hosted or fight == null:
			return true
		return (stands_open() or name_hold) and (not bool(fight.ending(ending).get("needs_known", false)) or known(_here_slot()))
	if fight == null or fight.phase < from:
		return false
	return not bool(fight.ending(ending).get("needs_known", false)) or known(_here_slot())


## Thrown out of his guard: broken, parried, or between two parts of the fight.
func stands_open() -> bool:
	var rec := boss_rec()
	return engaged and not finished and not rec.is_empty() and bool(rec.alive) and float(rec.reel_t) > 0.0 and (String(rec.reel_kind) == "staggered" or best.sim_time < turns_until)


## The phase from which an ending stands open in this hall; -1 where the hall says nothing.
func _end_from() -> int:
	return int(event.H.get("end_from", -1)) if event != null else -1


## Who plays at this screen.
func _here_slot() -> int:
	var w: Node = sd.world if sd != null else null
	var v: Variant = w.get_parent().get(&"local_slot") if w != null and w.get_parent() != null else null
	return int(v) if v != null else 0


func prompt(pid: String, player_slot := 0) -> String:
	var p: Dictionary = points.get(pid, {})
	match String(p.get("kind", "")):
		"record":
			return DbBossBook.line(card, "record_prompt", {"what": DbBossBook.line(card, "what")})
		"survivor":
			return DbBossBook.line(card, "survivor_prompt", {"who": DbBossBook.line(card, "who")})
		"bowl":
			return String(bowls.row.get("prompt", ""))
		"anchor":
			return DbBossBook.line(card, "anchor_prompt", {"anchor": DbBossBook.line(card, "anchor")})
		"trophy":
			return SiteTrophy.words("trophy_prompt", SiteTrophy.state(_session(), site_id, plan, near))
		"offer", "wheel":
			return DbBossBook.line(card, "hall/%s_prompt" % pid)
		"end":
			var e := DbBossFight.new(card.def).ending(String(p.ending))
			return DbBossBook.line(card, "endings/%s/prompt" % String(p.ending), {"cost": str(absi(int(e.get("cost_cp", 0))))})
	return ""


## `player_slot` uses point `pid`. {ok, why, text, opened, events, results}: ValleySiteDungeons.use_point's shape.
func use(pid: String, player_slot: int) -> Dictionary:
	var out := {ok = false, why = "", text = "", opened = [], events = [], results = []}
	var p: Dictionary = points.get(pid, {})
	var session := _session()
	match String(p.get("kind", "")):
		"trophy":
			var r0: Variant = session.call(&"submit_sim_command", player_slot, &"site_dungeon_progress", {site_id = site_id, action = "trophy_take"}) if session != null else {}
			(out.results as Array).append(r0)
			var a0: Dictionary = ((r0 as Dictionary).get("result", r0) as Dictionary) if r0 is Dictionary else {}
			out.ok = bool(a0.get("ok", false))
			out.why = String(a0.get("why", ""))
			out.text = SiteTrophy.words("trophy_took" if out.ok else ("trophy_gone" if out.why == "trophy_taken" else "trophy_refused"),
				SiteTrophy.state(session, site_id, plan, near))
			if out.ok:
				points.erase(pid)
				if _left_line != "":
					_unsay(_left_line)
					_left_line = ""
		"record", "survivor":
			var src := String(p.kind)
			var save := _save()
			var first := save != null and not save.boss_known(player_slot, site_id).has(src)
			var r: Variant = session.call(&"submit_sim_command", player_slot, &"site_dungeon_progress", {site_id = site_id, action = "boss_learn", arg = src}) if session != null else {}
			(out.results as Array).append(r)
			out.ok = true
			out.text = DbBossBook.line(card, "weakness/%s" % src)
			if first:
				out.text += " " + DbBossBook.line(card, "learnt_toast", {"known": DbBossBook.line(card, "weakness/known")})
				_say(DbBossBook.line(card, "learnt"))
		"bowl":
			var b := bowls.kindle(int(p.n))
			out.ok = true
			out.text = String(b.text)
			if bool(b.last):
				_bowls_burn(best.sim_time, out.text)
				var lord := boss_rec()
				if not lord.is_empty():
					lord.hold_t = 0.0
					lord.reel_t = float(((DbBossBook.rules().get("room", {}) as Dictionary).get("ward", {}) as Dictionary).get("break_reel_s", 2.0))
					lord.reel_kind = "staggered"
			elif int(p.n) < bowls.lit:                     # one took fire in its turn: he shrinks from it, and that is the breath to run to the next
				var from := boss_rec()
				if not from.is_empty():
					from.hold_t = 0.0
					from.reel_t = maxf(float(from.reel_t), float(((DbBossBook.rules().get("room", {}) as Dictionary).get("ward", {}) as Dictionary).get("kindle_reel_s", 1.4)))
					from.reel_kind = "staggered"
			else:
				_say(out.text)
		"anchor":
			points.erase(pid)
			var last := fight.break_anchor()
			out.ok = true
			if last:
				out.text = DbBossBook.line(card, "ward_down", {"anchor": DbBossBook.line(card, "anchor")})
				var rec := boss_rec()
				if not rec.is_empty():
					rec.hold_t = 0.0
					rec.reel_t = float(((DbBossBook.rules().get("room", {}) as Dictionary).get("ward", {}) as Dictionary).get("break_reel_s", 2.0))
					rec.reel_kind = "staggered"
			else:
				out.text = DbBossBook.line(card, "anchor_broken", {"anchor": DbBossBook.line(card, "anchor"), "left": str(fight.anchors_left)})
			_say(out.text)
		"offer", "wheel":
			points.erase(pid)
			out.ok = event != null
			out.text = event.used(pid) if event != null else ""
		"end":
			var eid := String(p.ending)
			var f := fight if fight != null else DbBossFight.new(card.def)
			var e := f.ending(eid)
			var why := "" if not e.is_empty() else "no_such_ending"
			if why == "":
				why = f.ending_why(e, known(player_slot), maxi(0, DbBossEnd.purse(session, player_slot)) if session != null else 0)
			if why == "" and (event != null and not event.end_open(eid) or f.phase < _end_from()):
				why = "needs_phase"
			if why != "":
				out.why = why
				out.text = DbBossBook.line(card, {"needs_known": "end_needs_known", "needs_phase": "end_needs_phase", "short_funds": "end_short_funds"}.get(why, "end_needs_phase"),
					{"cost": str(absi(int(e.get("cost_cp", 0))))})
				return out
			var r2: Variant = session.call(&"submit_sim_command", player_slot, &"site_dungeon_progress", {site_id = site_id, action = "boss_end", arg = eid}) if session != null else {}
			(out.results as Array).append(r2)
			var rr: Dictionary = ((r2 as Dictionary).get("result", r2) as Dictionary) if r2 is Dictionary else {}
			var ok2 := bool(rr.get("ok", false))
			out.ok = ok2
			if not ok2:
				out.why = String(rr.get("why", rr.get("error", "refused")))
				out.text = DbBossBook.line(card, {"needs_known": "end_needs_known", "short_funds": "end_short_funds"}.get(out.why, "end_needs_phase"),
					{"cost": str(absi(int(e.get("cost_cp", 0))))})
				return out
			out.events = rr.get("events", [])
			out.text = DbBossBook.line(card, "endings/%s/done" % eid, {"cost": str(absi(int(e.get("cost_cp", 0))))})
			_say(out.text)
			_ended(String(e.get("result", "gone")), bool(e.get("forfeit_reward", false)))
	return out


## The boss leaves the fight by an ending: gone (its body and escort go), slain (it falls), sealed (it stays, starving).
func _ended(result: String, forfeit := false) -> void:
	for id: String in points.keys():
		if String((points[id] as Dictionary).kind) in ["end", "record", "survivor", "anchor", "bowl", "offer", "wheel"]:
			points.erase(id)
	if result == "sealed":
		return
	finished = true
	if event != null:
		event.let_go(result)
	_lights_back()
	hazards.clear()
	_room.clear()
	if best == null:
		return
	var ids: Array[String] = [boss_id]
	if result == "gone":
		ids.append_array(add_ids)
	for id: String in ids:
		var rec := best.find(id)
		if rec.is_empty() or not bool(rec.alive):
			continue
		rec.alive = false
		rec.hold_t = 0.0
		rec.rise_at = -1.0
		rec.corpse_t = 1.0e6 if result == "gone" else 0.0      # gone: out of sight at once; slain: it falls
	if result == "slain" and not forfeit:      # (what buries his hoard buries this with it)
		_leave_trophy()


# ------------------------------------------------------------------ words

func _say(t: String) -> void:
	var s := t.strip_edges()
	if s == "":
		return
	lines.append(s)
	if lines.size() > 64:
		lines.remove_at(0)
	said.emit(s)
	if _falling is Array:
		(_falling as Array).append(s)          # (told together, _finish)
		return
	if best != null and is_instance_valid(best):
		speaking = true
		best.notice.emit(s)
		speaking = false


## A place that shows what it is (SitePreset `quiet`) says one short line at a time.
func _quiet() -> bool:
	return bool(plan.get("quiet", false))


## True while he fights: the loot and the bones of lesser foes are not spoken over him then (LivingValley._tick_foes).
func holds_the_floor() -> bool:
	return engaged and not finished and not speaking


## Line `t` is no longer so: it is taken off the panel (`waiting_only`: read to its end where it stands), and not said later.
func _unsay(t: String, waiting_only := false) -> void:
	if best != null and is_instance_valid(best):
		best.notice_back.emit(t.strip_edges(), waiting_only)


## The tell of a stroke: when the next one comes, or this one has landed, it is not said any more.
func _say_tell(t: String) -> void:
	_unsay_tell()
	_tell_line = t
	if t != "" and best != null and is_instance_valid(best):
		best.notice_sign.emit(t, float(boss_rec().get("hold_t", 1.0)))      # (a sign and nothing else: what it teaches is said when the blow has fallen)


## A line that is a sign: the screen may show it at once, before what waits, and drop it when `lands_s` have gone by (DungeonBestiary.notice_sign).
func _say_sign(t: String, lands_s: float) -> void:
	if t.strip_edges() != "" and best != null and is_instance_valid(best):
		best.notice_sign.emit(t.strip_edges(), lands_s)
	_say(t)


func _unsay_tell() -> void:
	if _tell_line != "":
		_unsay(_tell_line, true)
	_tell_line = ""


func _cue(ph: int, what := "phase") -> void:
	var cs: Array = (card.get("tx", {}) as Dictionary).get("cues", [])
	var c: Dictionary = cs[clampi(ph, 0, cs.size() - 1)] if not cs.is_empty() else {}
	cues.append([what, String(c.get("sound", "")), String(c.get("visual", ""))])
	if cues.size() > 64:
		cues.remove_at(0)
	cue.emit(what, String(c.get("sound", "")), String(c.get("visual", "")))
	_hear(what, String(c.get("sound", "")))


const SOUNDS_REL := "dungeons/boss_sounds.json"
const HIS_LISTS := {"place_sounds": &"pl_quake", "people_sounds": &"pe_horn_lur"}      # list -> one it holds; of the lists beside sounds.json those his sounds are in, and the valley's ear has not read by itself (it does when one first comes by a mill)
var heard: Array = []                 # [what, the sound of game/audio it is] (tests, the newest last)

func _bridge() -> WorldAudioBridge:
	var host: Node = sd.world.get_parent() if is_instance_valid(sd) and is_instance_valid(sd.world) else null
	var b: Variant = host.get(&"audio_bridge") if host != null else null
	return b as WorldAudioBridge if b is WorldAudioBridge and is_instance_valid(b) else null


## As his level is entered, not in the frame of the first blow.
func _learns_sounds() -> void:
	var b := _bridge()
	if b == null or not is_instance_valid(b.sound_bank):
		return
	for l: String in HIS_LISTS:
		if b.sound_bank.variants_of(HIS_LISTS[l]).is_empty():
			b.sound_bank.add_manifest("res://audio/%s.json" % l)


## What a moment of his fight sounds like (boss_sounds.json: a deed in his hall by its kind, else the sound his phase names), where he is.
func _hear(what: String, sound := "") -> void:
	var v: Variant = ThemeData.load_json(SOUNDS_REL)
	var D: Dictionary = v if v is Dictionary else {}
	var row: Variant = (D.get("deeds", {}) as Dictionary).get(what, null)
	if row == null and (what == "phase" or what.begins_with("tell_") or what.begins_with("stroke_")):
		row = (D.get("sounds", {}) as Dictionary).get(sound, null)
	if not (row is Array) or (row as Array).size() < 3:
		return
	heard.append([what, String(row[0])])
	if heard.size() > 64:
		heard.remove_at(0)
	var bridge := _bridge()
	var rec := boss_rec()
	if bridge != null and not rec.is_empty():
		bridge.play_deed(StringName(String(row[0])), best.cell_to_world(rec.cell) + Vector3(0.0, 1.2, 0.0), -1, float(row[1]), float(row[2]), float(D.get("far_m", 40.0)))


## What the fight is now (tests, a HUD): {boss, name, phase, hp, warded, anchors, dark, hazards, engaged, finished}.
func state() -> Dictionary:
	var rec := boss_rec()
	var ai: MonsterAI = rec.ai if not rec.is_empty() else null
	return {boss = String(card.id), name = String(card.name), phase = fight.phase if fight != null else 0,
		hp = ai.hp if ai != null else 0.0, max_hp = ai.max_hp if ai != null else 0.0, warded = fight != null and fight.warded,
		anchors = fight.anchors_left if fight != null else 0, dark = fight != null and fight.dark, hazards = hazards.size(),
		engaged = engaged, finished = finished, arena = arena_check}


## The name a slay of `pack_key` in `site_id` records on the weapon (ValleyCausalRipples' victim name): the boss's
## own, or "" when the pack is not the boss's (or the plan has no boss).
static func victim_name(plan: Dictionary, near: Dictionary, action: String, arg: String) -> String:
	var c := DbBossBook.card(plan, near)
	if c.is_empty():
		return ""
	if (action == "slay" and arg == String(c.pack_key)) or action == "boss_end":
		return String(c.name)
	return ""
