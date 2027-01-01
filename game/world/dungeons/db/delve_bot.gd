class_name DelveBot
extends RefCounted
## One proof bot playing one site dungeon from its mouth (docs/cloud/db/BOTS.md), on a sim clock, deterministic by
## seed. It plays only as a player can:
##   - it walks over the stand cells SiteDungeonWalk floods with the blockers still shut (re-flooded after every door
##     it opens), a coarse grid of them (4 x 4 voxels a node) for its paths, and the dwellers are ticked as it walks;
##   - it uses what is in reach through ValleySiteDungeons.use_point / use_s_point (keys, locks, levers, secrets,
##     one-way doors, rewards, traps; clues, lore, puzzles), whose effects go over the CommandBus
##     (site_dungeon_progress), and goes up and down by ValleySiteDungeons.take_link;
##   - it fights the level's own DungeonBestiary with a RigActor hero: its swings through DungeonFight.perform_swing
##     (the live swing: reach, arc, profiles, walls), the dwellers' blows through RigActor.receive_hit (block, parry,
##     dodge), and it sees a tell only as the HUD shows it (get_lock_on_candidates + DungeonBestiary.telegraph_shown).
## The skill (data/dungeons/db/bots.json `skills`) decides how a tell is read and answered, which room comes next, when
## to drink, bind, catch breath or go back up, and whether clues are read and puzzles solved, forced or skipped.
## What it measures: DelveBot.run() returns one result row (see `_blank_result`).

const CO := 4                       # voxels per coarse grid node (x and z)
const CY := 8                       # voxels per coarse grid step in y
const MAX_RISE := 12                # voxels between two grid nodes' floors that still join them (a stair's 4 a step)
const NEAR_M := 1.6                 # a point is walked to within this (ValleySiteDungeons reach is 2.2 m)
const LEASH_M := 22.0               # DungeonBestiary.LEASH_M: an awake dweller this far off has let him go
const MAX_ACTIONS := 4000           # a runaway guard: decisions per run

var world: DelveBotWorld
var sd: ValleySiteDungeons
var session: ValleySession
var _purse0 := 0                  # what he had on him before
var save: SiteDungeonSave
var slot := 1
var site_id := ""
var plan: Dictionary = {}
var skill_id := ""
var skill: Dictionary = {}
var cfg: Dictionary = {}
var pace: Dictionary = {}
var setting: Dictionary = {}        # the delve setting's row (delve_settings.json), {} when none
var R: SiteRng
var hero: RigActor
var loadout: WeaponLoadoutController
var fight: DungeonFight
var pslot := 0

var t := 0.0                        # sim seconds of play in the dungeon
var level := 0
var out: Dictionary = {}
var kit: Dictionary = {}            # item id -> count
var item_heal: Dictionary = {}      # item id -> hp (items.json heal + food / 4, as ValleyGear._body_uses)

# per level memory: level -> {visited, peeked, used, searched, spotted, read, dead_ends}
var mem: Dictionary = {}
var _walk: Dictionary = {}          # the current flood (SiteDungeonWalk.lint with the shut blockers)
var _dirty := true
var _nodes: Dictionary = {}         # coarse key Vector3i -> fine stand cell Vector3i (volume-local)
var _room_of: Dictionary = {}       # coarse key -> room id ("" between rooms)
var _room_cells: Dictionary = {}    # room id -> Array of coarse keys
var _cur_room := ""
var _empty_run := 0
var _seen_tell: Dictionary = {}     # attacker id -> sim time a tell of it was last on screen
var _answer: Dictionary = {}        # attacker id -> {read, how, at} for its wind-up now on screen
var _blows: Array = []              # enemy_attack_resolved rows of this tick
var _best_hooked: Dictionary = {}   # bestiary instance id -> true
var _last_swing := -1
var _swing_ready_at := 0.0
var _press_down := false
var _blocking := false
var _actions := 0
var _supplied: Dictionary = {}      # level -> true once its setting supplies were taken
var _last_down_untold := false
var prof := {}                     # phase -> ms (REALM_BOTS_VERBOSE)
var _last_exchange := 0.0          # sim time a blow last landed either way (a stalemate guard)
var _force_id := ""                # a dweller he walks up to and strikes first
var _threat_s := INF                # seconds until the soonest read tell lands
var _ignored: Dictionary = {}       # dweller id -> true: no way to it (until a door opens or the level changes)
var _chase: Array = []
var _chase_goal := Vector3i(-999, -999, -999)
var _chase_at := -99.0
var _tries: Dictionary = {}         # room -> walks that ended short of it
var _epoch := 0                    # grid rebuilds (a path planned before one is stale)
var _read_room: Dictionary = {}     # stone, patch, gaze or ward -> read or not (_reads)
var _last_tell := -99.0           # sim time any foe near was last seen winding up
var _clear_goal := Vector3.INF    # where he goes to have a clear line at a foe behind a corner
var to_the_last := false            # he goes on when the place is cleared, until nothing is left to do (the puzzles' gate)
var doors_open := false             # the level stands with every door open (the boss duels: the way to him is won)
var _open_until := -1.0           # sim time until which the foe that struck at nothing stands open
var _lord_blows: Array = []              # every blow of the lord he is before that met him: what it was, how long shown, what he did about it
var _lord_from := {}                     # how he came before him: {at_s, hp, kit}; empty while he is not
var _last_blows: Array[String] = []      # the last ten that met him, for who reads how he fell
var boss_done_at := -1.0           # sim time the boss fell or was settled
var _flee_to := Vector3.INF        # where he runs from under a stone or off a fire, and until when he holds to it
var _flee_until := -1.0
var _hunted: Dictionary = {}       # dweller id -> times he went after it when nothing else was left
var _refused: Dictionary = {}      # [level, point id] -> _progress() when it was refused
var _doing := "walk"                # what the clock is spent on now: walk, fight, solve, use, look, mend, wait
var _spent: Dictionary = {}         # that -> seconds (result `spent`)
var _look_next := ""                # a room just entered for the first time
var _look_from := Vector3i.ZERO
var _pace_k := 1.0                  # how much of his walk he goes at
var _looked: Dictionary = {}        # [level, room] -> true once he has looked it over (skill `look`)
var _waits: Dictionary = {}        # riddle point id -> true: looked at, its answer lies in a room he has not read yet
var _no_waiting := false            # nothing else is left to do: he forces or skips what waits
var _first_on := false
var only_first := false              # the run ends with the first fight (test_db_first_room)
var decides: DelveBotPosts = null   # what a dungeon asks him to decide (POSTS.md)
var _refused_puzzles: Dictionary = {}   # puzzle id -> _learnt() when its key or what is told of it was missing
var _things_done := 0               # bells rung, levers pulled, stones read
var _hops := 0                      # levels changed since anything new happened (a guard against shuttling)


func _init(p_world: DelveBotWorld, p_site_id: String, p_skill_id: String, p_cfg: Dictionary, p_setting: Dictionary, seed_v: int) -> void:
	world = p_world
	sd = world.site_dungeons
	session = world.session
	save = SiteDungeonSave.of(session)
	site_id = p_site_id
	slot = world.slot_of(site_id)
	plan = (session.site_dungeon_roster.get("plans_by_site_id", {}) as Dictionary).get(site_id, {})
	cfg = p_cfg
	pace = cfg.get("pace", {})
	skill_id = p_skill_id
	skill = (cfg.get("skills", {}) as Dictionary).get(skill_id, {})
	setting = p_setting
	pslot = int(cfg.get("player_slot", 0))
	_purse0 = session.purse.coin(pslot) if session.purse != null else 0
	# the place is in the draw too: with the row's seed alone every place gave a skill the same luck (no steady bot
	# ever brought the weapon the town had named)
	R = SiteRng.new(seed_v ^ (RealmRng.hash_string("%s|%s|%d" % [String(plan.get("kind", "")), String(plan.get("size", "")), int(plan.get("tier", 0))]) & 0x3fffffff), RealmRng.hash_string("delve_bot:" + skill_id) & 0x7fffffff)
	var f := FileAccess.open(GearCatalog.DATA, FileAccess.READ)
	var items: Variant = JSON.parse_string(f.get_as_text()) if f != null else {}
	if not (items is Dictionary):
		items = {}
	var things: Dictionary = (items as Dictionary).get("things", {})
	for id: String in things.keys():
		var it: Dictionary = things[id]
		var h := float(it.get("heal", 0.0)) + float(it.get("food", 0.0)) * 0.25
		if h > 0.0:
			item_heal[id] = h
	for id: String in (cfg.get("kit", {}) as Dictionary).keys():
		kit[id] = int(cfg.kit[id])
	out = _blank_result()
	decides = DelveBotPosts.new(self)


func _blank_result() -> Dictionary:
	var stats: Dictionary = plan.get("stats", {})
	return {site_id = site_id, kind = String(plan.get("kind", "")), size = String(plan.get("size", "")), tier = int(plan.get("tier", 0)),
		skill = skill_id, levels = (plan.get("levels", []) as Array).size(), rooms = int(stats.get("rooms", 0)),
		cleared = false, boss_reached = false, boss_slain = false, has_boss = false, minutes = 0.0, deaths = 0, retreats = 0,
		downtime_h = 0.0, supplies_used = 0, supplies_found = 0, dead_ends = 0, longest_dead_end = 0, revisits = 0,
		rooms_seen = 0, empty_in_a_row = 0, puzzles = 0, puzzles_solved = 0, puzzles_forced = 0, puzzles_skipped = 0, puzzles_far = 0, own_used = 0,
		clues_read = 0, secrets_found = 0, traps_sprung = 0, traps_disarmed = 0, loot_found = 0, kill_loot = 0, purse_cp = 0,
		blows_taken = 0, blows_parried = 0, blows_blocked = 0, untold_hits = 0, untold_deaths = 0, unexplained_hp = 0.0,
		kills = 0, faction = "", packs = [], weapon = "", armoured = false, swings = 0, swing_hits = 0, ended = "", first_fight = {}, spent = {}, posts = [], notes = []}


# ------------------------------------------------------------------ the run

func run() -> Dictionary:
	if plan.is_empty() or slot < 1:
		out.ended = "no_site"
		return out
	var who: Array = []
	for pk: Dictionary in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		if String(pk.get("role", "")) == "boss":
			out.has_boss = true
		who.append("%s:%s" % [String(pk.get("role", "")), String(pk.get("species", ""))])
	out.packs = who
	out.faction = String(plan.get("faction", ""))
	_spawn_hero()
	if not _enter_level(0, ""):
		out.ended = "no_level"
		_teardown()
		return out
	var cap_s := float(pace.get("run_cap_min", 240.0)) * 60.0
	var verbose := OS.get_environment("REALM_BOTS_VERBOSE") == "1"
	while _actions < MAX_ACTIONS:
		_actions += 1
		if verbose:
			print("  bot %s a=%d t=%.0fs lv=%d room=%s seen=%d hp=%.0f deaths=%d ms=%d" % [skill_id, _actions, t, level, _cur_room,
				int(out.rooms_seen), hero.hp, int(out.deaths), Time.get_ticks_msec()], " ", str(prof))
		if _is_cleared() and not to_the_last:
			out.ended = "cleared"
			break
		if only_first and float((out.first_fight as Dictionary).get("s", 0.0)) > 0.0:
			out.ended = "first_fight"
			break
		if t > cap_s:
			out.ended = "time_cap"
			break
		if int(out.deaths) + int(out.retreats) > maxi(int(pace.get("max_returns", 3)), int(pace.get("returns_per_level", 0)) * (plan.levels as Array).size()):
			out.ended = "gave_up"
			break
		if not _step():
			out.ended = "stuck"
			_why_stuck()
			break
	if out.ended == "":
		out.ended = "action_cap"
	_finish()
	_teardown()
	return out


func _is_cleared() -> bool:
	return int(save.site_state(site_id).get("cleared", 0)) == 1


## One decision: use what is here, else walk to the next thing worth doing (this level, then another).
func _step() -> bool:
	_refresh()
	if OS.get_environment("REALM_BOTS_VERBOSE") == "1":
		print("   step")
	if hero.is_down():
		_fallen()
		return true
	if _look_next != "" and _look_next == _cur_room:
		_look_over(_look_next)
		if hero.is_down():
			return true
	_look_next = ""
	# 0. what the place asks him to decide: a price, a post, a fire, a den's question
	if decides.step():
		return true
	# 1. a usable point in reach of the room he is in (or a room he can reach and knows of)
	var task := _next_task()
	if not task.is_empty():
		_do_task(task)
		return true
	# 2. a room he has not seen
	var room := _pick_room()
	if room != "":
		_walk_to_room(room)
		return true
	# 2b. somebody still about on this level whom he fought and lost sight of: he goes after him (three times each)
	if _hunt():
		return true
	# 2c. a riddle whose answer he never found: he makes do without it
	if not _waits.is_empty() and not _no_waiting:
		_no_waiting = true
		_waits.clear()
		return true
	_no_waiting = false
	# 3. another level with work left
	var link := _pick_link()
	if link != "" and _hops <= 8 * (plan.levels as Array).size() + 6:
		_take_link(link)
		return true
	return false


## One who looks round (skill `look`): he stops inside the door, turns to every light of the room, goes to what stands in
## it as far as he can, and along its walls to its far end, before he does anything with it. Seconds and paces: bots.json.
func _look_over(room: String) -> void:
	var lk: Dictionary = skill.get("look", {})
	if lk.is_empty() or _looked.has([level, room]):
		return
	_looked[[level, room]] = true
	_wait_as("look", float(lk.get("door_s", 2.0)))
	if hero.is_down() or _cur_room != room:
		return
	var built: Dictionary = sd.state(slot).built
	var rm: Dictionary = (built.rooms as Dictionary).get(room, {})
	if rm.is_empty():
		return
	var lo := Vector3(rm.lo as Vector3i)
	var hi := Vector3(rm.hi as Vector3i)
	var lights := 0
	for k: String in (built.anchors as Dictionary):
		if not k in ["torches", "braziers", "bowls", "hearth", "lamps", "candles", "fungus", "crystal", "wisps", "shaft"]:
			continue
		for v: Variant in (built.anchors as Dictionary)[k]:
			if (v is Vector3 or v is Vector3i) and AABB(lo, hi - lo).has_point(Vector3(v)):
				lights += 1
	var turns := mini(int(ceil(lights / maxf(1.0, float(lk.get("lights_a_look", 3.0))))), int(lk.get("max_looks", 5)))
	_wait_as("look", turns * float(lk.get("light_s", 0.8)))
	if String((rm.get("role", ""))) in ["set_piece", "boss"] or (built.get("mission_points", {}) as Dictionary).has("set_piece:" + room):
		_wait_as("look", float(lk.get("piece_s", 6.0)))
	# round it once: to the cell of the room farthest from him, then to the one farthest from both
	for turn in int(lk.get("corners", 2)):
		if hero.is_down() or _cur_room != room:
			return
		var here := _key_of(hero.global_position)
		var fl := _flood_from(here)
		var goal := here
		var bd := 0.0
		for c: Vector3i in _room_cells.get(room, []):
			if not (fl.dist as Dictionary).has(c):
				continue
			var d := float((fl.dist as Dictionary)[c])
			if turn > 0:
				d = minf(d, Vector3(c - _look_from).length())
			if d > bd:
				bd = d
				goal = c
		if turn == 0:
			_look_from = here
		if goal == here:
			return
		var was := _doing
		_doing = "look"
		_pace_k = float(lk.get("pace", 0.7))
		_walk_path(_path_to(fl, goal))
		_pace_k = 1.0
		_doing = was


func _wait_as(what: String, sec: float) -> void:
	var was := _doing
	_doing = what
	_wait(sec)
	_doing = was


func _hunt() -> bool:
	var b := _best()
	if b == null:
		return false
	var here := _key_of(hero.global_position)
	var fl := _flood_from(here)
	for row: Dictionary in b.get_lock_on_candidates(pslot, false):
		var id := String(row.id)
		if bool(row.get("fallen", false)) or int(_hunted.get(id, 0)) >= 3 or not _can_reach(row.feet as Vector3):
			continue
		var goal := _key_of(row.feet as Vector3)
		if not (fl.dist as Dictionary).has(goal):
			continue
		_hunted[id] = int(_hunted.get(id, 0)) + 1
		_ignored.erase(id)
		_do_task({kind = "foe", id = id, room = sd.room_at(slot, row.feet as Vector3), goal = goal, fl = fl})
		return true
	return false


# ------------------------------------------------------------------ hero

func _spawn_hero() -> void:
	var mat := StandardMaterial3D.new()
	hero = RigWorld.spawn_actor(world, Vector3.ZERO, 0.0, mat, mat, {}, &"blade", 90000 + slot)
	hero.slot = pslot
	hero.set_physics_process(false)
	var wcfg: Dictionary = cfg.get("weapon", {})
	loadout = WeaponLoadoutController.new(pslot)
	# what the journey gave him (the one ItemLedger: his quick cells, what he wears turns blows as ValleyGear has it);
	# a melee weapon from bots.json `weapon` when he has none in hand (a bow, bare hands)
	# taken once, as the journey began (every run starts from the same hero: the blows of one run wear his armour in
	# the ledger, the loot of one fills his pack; the next run must not inherit them, or no run could be replayed)
	if _kit0.is_empty():
		_kit0 = {weapons = {}, turned = {}}
		var gear := PlayerGear.of(session, pslot)
		if gear != null and gear.active():
			var lo0 := WeaponLoadoutController.new(pslot)
			gear.sync_loadout(lo0)
			_kit0.weapons = lo0.export_state_dict()
			for z: String in ["head", "torso", "arms", "legs"]:
				for dt: String in ["cut", "pierce", "crush", "heat", "cold", "shock"]:
					(_kit0.turned as Dictionary)["%s|%s" % [z, dt]] = gear.turned(z, dt)
	if not (_kit0.weapons as Dictionary).is_empty():
		loadout.import_state_dict(_kit0.weapons)
	if not (_kit0.turned as Dictionary).is_empty():
		out.armoured = true
		var turned: Dictionary = _kit0.turned
		hero.armour_turn = func(zone: StringName, dtype: String) -> float:
			var z := String({&"head": "head", &"arm": "arms", &"leg": "legs"}.get(zone, "torso"))
			return float(turned.get("%s|%s" % [z, dtype], turned.get("%s|cut" % z, 0.0)))
	var arch := String(loadout.get_active_loadout().get("archetype", WeaponLoadoutController.UNARMED))
	if not loadout.is_armed() or arch in (cfg.get("not_melee", []) as Array) or arch == WeaponLoadoutController.UNARMED:
		loadout.equip_slot(1, String(wcfg.get("archetype", "")), String(wcfg.get("tier", "")), "")
		loadout.select_slot(1)
	_fit_weapon()
	_choose_weapon()
	_fit_for_tier()
	out.weapon = _arch()
	var fam := SceneGear.family_of(loadout)
	if fam != &"":
		hero.family = fam
		hero.fsm.family = fam
	CombatProfiles.bind(hero.fsm, _arch(), StringName(String(wcfg.get("profile", "tp"))))
	fight = DungeonFight.new(self)


func _teardown() -> void:
	sd.unmount(slot)
	if hero != null and is_instance_valid(hero):
		hero.get_parent().remove_child(hero)
		hero.free()
	hero = null


# DungeonFight host (the same calls LivingValley answers)
func fight_actor(_s: int) -> RigActor:
	return hero
func fight_ctrl(_s: int) -> PlayerController:
	return null
func fight_loadout(_s: int) -> WeaponLoadoutController:
	return loadout
func fight_foes(_s: int) -> Variant:
	return _best()
func fight_profile(_s: int) -> String:
	return String((cfg.get("weapon", {}) as Dictionary).get("profile", "tp"))
func fight_archetype(_s: int) -> String:
	return _arch()
func fight_aim_ray(_s: int) -> Dictionary:
	return {origin = hero.global_position + Vector3(0.0, 1.5, 0.0), forward = Vector3(sin(hero.face_yaw), 0.0, cos(hero.face_yaw))}
func fight_shot_exclude(_s: int) -> Array[RID]:
	var a: Array[RID] = []
	return a
func fight_feel(_s: int) -> CombatFeelHooks:
	return null
func fight_trail(_s: int) -> WeaponTrailVfx:
	return null
func fight_weapons(_s: int) -> Array:
	return [null, null]
func fight_combat_sys() -> CombatSys:
	return null
func fight_audio(_s: int) -> WorldAudioBridge:
	return null
func fight_hitstop(_s: int, _sec: float) -> void:
	pass


## What he learnt of the dwellers before he came (the mouth's signs, the town's talk: who lives there) picks his
## weapon from bots.json `arsenal` by their weaknesses (species `weak` / `resist`, MonsterData), when the skill does
## (`choose_weapon`); kept when what he has is as good.
func _choose_weapon() -> void:
	if not R.chance(float(skill.get("choose_weapon", 0.0))):
		return
	var md := _monster_data()
	var species: Array = []
	for pk: Dictionary in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		species.append(String(pk.get("species", "")))
	if species.is_empty():
		return
	var score := func(dt: String) -> float:
		var sum := 0.0
		for sid: String in species:
			var res: Dictionary = md.resolve_species(sid)
			var m: Dictionary = res.get("matter", {}) if bool(res.get("ok", false)) else {}
			sum += float((m.get("weak", {}) as Dictionary).get(dt, (m.get("resist", {}) as Dictionary).get(dt, 1.0)))
		return sum / float(species.size())
	var best := ""
	var best_s := float(score.call(DungeonBestiary._dtype_of(loadout.get_active_moveset()))) + 0.05
	var wcfg: Dictionary = cfg.get("weapon", {})
	var probe := WeaponLoadoutController.new(pslot)
	for a: Variant in cfg.get("arsenal", []):
		probe.equip_slot(1, String(a), String(wcfg.get("tier", "")), "")
		probe.select_slot(1)
		var sc := float(score.call(DungeonBestiary._dtype_of(probe.get_active_moveset())))
		if sc > best_s:
			best_s = sc
			best = String(a)
	if best != "":
		loadout.equip_slot(1, best, String(wcfg.get("tier", "")), "")
		loadout.select_slot(1)
		out.notes.append("brought %s for the dwellers' weakness" % best)


static var _md: MonsterData = null
static var _kit0: Dictionary = {}           # the journey's hero as he began: quick cells and what his armour turns


static func _monster_data() -> MonsterData:
	if _md == null:
		_md = MonsterData.new()
		_md.load_all()
	return _md


## By the deeper tiers he no longer carries the dagger he set out with (bots.json fit.<tier>.weapon).
func _fit_weapon() -> void:
	var w := ""
	var at := 0
	for k: String in (cfg.get("fit", {}) as Dictionary).keys():
		if k.is_valid_int() and int(k) <= int(plan.get("tier", 1)) + int(cfg.get("fit_up", 0)) and int(k) > at:
			at = int(k)
			w = String((cfg.fit[k] as Dictionary).get("weapon", ""))
	if w != "":
		loadout.equip_slot(1, w, String((cfg.get("weapon", {}) as Dictionary).get("tier", "")), "")
		loadout.select_slot(1)


## A hero fit for the place's tier (bots.json `fit`, the highest row at or under the tier): his Vigor (max health by
## the vitals rule 100 x (0.7 + 0.006 x Vigor)) and what more he carries.
func _fit_for_tier() -> void:
	var fit: Dictionary = cfg.get("fit", {})
	var row := {}
	for k: String in fit.keys():
		if k.is_valid_int() and int(k) <= int(plan.get("tier", 1)) + int(cfg.get("fit_up", 0)) and (row.is_empty() or int(k) > int(row.get("_t", 0))):
			row = (fit[k] as Dictionary).duplicate()
			row["_t"] = int(k)
	if row.is_empty():
		return
	var add := float(row.get("turn_add", 0.0))
	if add > 0.0:
		var base: Callable = hero.armour_turn
		hero.armour_turn = func(zone: StringName, dtype: String) -> float:
			return clampf((float(base.call(zone, dtype)) if base.is_valid() else 0.0) + add, 0.0, 0.7)
	if row.has("vigor"):
		hero.vitals.max_hp = float(hero.vitals.max_hp) * (0.7 + 0.006 * float(row.vigor))
		hero.vitals.hp = hero.vitals.max_hp
	for id: String in (row.get("kit_add", {}) as Dictionary).keys():
		kit[id] = int(kit.get(id, 0)) + int(row.kit_add[id])


## The weapon he carries (bots.json `weapon`: an archetype of WeaponKit).
func _arch() -> String:
	return String(loadout.get_active_loadout().get("archetype", (cfg.get("weapon", {}) as Dictionary).get("archetype", "")))


func _best() -> DungeonBestiary:
	var st := sd.state(slot)
	var b: Variant = st.get("bestiary", null)
	return b as DungeonBestiary if b is DungeonBestiary and is_instance_valid(b) else null


## The boss fight of the level he is on (DbBossLive), null when there is none.
func boss_live() -> DbBossLive:
	var v: Variant = sd.state(slot).get("boss", null)
	return v as DbBossLive if v is DbBossLive and is_instance_valid(v) else null


## What a boss's room asks of him beyond blow and guard, when he reads it (the skill's read_tell, drawn once for each
## stone, patch, gaze and ward): out from under the dust and off the fire, up to the dais when the water rises, his
## face turned from a gaze, the anchors broken while the ward holds. True when it took this tick.
func _boss_moves(dt: float) -> bool:
	var bl := boss_live()
	if bl == null or bl.fight == null or not bl.engaged or bl.finished:
		return false
	var by := float(pace.get("walk_mps", 2.6)) * 1.6 * dt
	var here := hero.global_position
	if t < _flee_until and _flee_to.distance_to(here) > 0.15 and _close_in(_flee_to, by) and hero.global_position.distance_to(here) > 0.01:
		return true                                # on his way out from under it already
	_flee_until = -1.0
	if bl.event != null and _hall_moves(bl, by):
		return true
	for h: Dictionary in bl.hazards:
		var at: Vector3 = h.at
		var burns := String(h.kind) == "fire" and t_fight() >= float(h.lands)      # felt, not read
		if Vector2(at.x - here.x, at.z - here.z).length() > 1.9 or (not burns and not _reads("%s@%.2f,%.2f,%.2f" % [String(h.kind), float(h.lands), at.x, at.z])):
			continue
		var away := Vector3(here.x - at.x, 0.0, here.z - at.z)
		away = away.normalized() if away.length() > 0.05 else Vector3(1.0, 0.0, 0.0)
		for far: float in [2.4, 1.5]:
			for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4]:
				var goal := here + away.rotated(Vector3.UP, turn) * far
				if _can_reach(goal) and _close_in(goal, by) and hero.global_position.distance_to(here) > 0.01:
					_flee_to = goal
					_flee_until = t + 1.2
					return true
		if _step_straight(here + away * 3.0, by):
			return true
	if bl.fight.warded and bool(skill.get("kindles", true)) and _reads("ward"):
		var near_id := ""
		var nd := INF
		var pts := bl.use_points()
		for id: String in pts:
			if id.begins_with("anchor:") and (pts[id] as Vector3).distance_to(here) < nd:
				nd = (pts[id] as Vector3).distance_to(here)
				near_id = id
		if near_id == "":                          # bowls (LordBowls) are lit from the smallest on: who reads the ward has seen the row of them all the way here
			var least := 1 << 20
			for id2: String in pts:
				if id2.begins_with("bowl:") and int(id2.trim_prefix("bowl:")) < least:
					least = int(id2.trim_prefix("bowl:"))
					near_id = id2
					nd = (pts[id2] as Vector3).distance_to(here)
		if near_id != "":
			if nd <= DbBossLive.POINT_REACH_M:
				sd.use_point(slot, "b|" + near_id, pslot, _cur_room)
				return true
			return _close_in(pts[near_id], by)
	return false


## The pieces of the hall the lord of this level was given (LordPieces), null in any other.
func _hall() -> LordPieces:
	var bl := boss_live()
	return bl.event.pieces if bl != null and bl.event != null else null


func _hall_changed(_id: String, _was: String, _now: String) -> void:
	_dirty = true


## The dragon breathes or is on its way along its line: he makes for what will stand it, before he thinks of blows.
var _burns_since := -1.0

func _hides(dt: float) -> bool:
	var bl := boss_live()
	if bl == null or not bl.event is LordRoost or bl.finished or (bl.event as LordRoost).mode == "ground":
		return false
	var b := bl.best
	var go := bl.event.cover(b.world_to_cell(hero.global_position), bool(skill.get("uses_room", true)))
	if not go.is_finite():
		_burns_since = -1.0
		return false
	# he who did not see it coming feels it: nobody stands on in a fire he is burning in
	var r := bl.event as LordRoost
	var burns := r.mode == "breath_out" and r.in_fan(bl.boss_rec(), b.world_to_cell(hero.global_position)) and not b.wall_between(bl.boss_rec().cell as Vector3, b.world_to_cell(hero.global_position))
	_burns_since = (t if _burns_since < 0.0 else _burns_since) if burns else -1.0
	if not _reads("cover@%d" % int(b.sim_time / 6.0)) and not (burns and t - _burns_since > 0.4):
		return false
	if _blocking:
		hero.command(&"block", {"on": false, "dir": &""})
		_blocking = false
	return _close_in(b.cell_to_world(go), float(pace.get("walk_mps", 2.6)) * 1.6 * dt)


## Out from under a roof that comes loose, as soon as he reads it; and, when he has learnt what the pillars are for (skill `lures`), to the
## far side of the one nearest the lord, where he waits for the stroke. True while he walks.
func _hall_moves(bl: DbBossLive, by: float) -> bool:
	var hall := bl.event.pieces
	if _dirty:
		_refresh()
	if hall == null:
		return _by_the_light(bl, by)
	var b := bl.best
	var me := b.world_to_cell(hero.global_position)
	for f: Dictionary in hall.falls:
		if not bool(f.his) and t >= float(f.from) and LordEvent._under(me, f.roof) and _reads("roof@%s" % String(f.key)):
			var mid := (Vector2(f.roof[0]) + Vector2(f.roof[1])) * 0.5
			var out := Vector3.INF
			for k: Vector3i in _room_cells.get(String(bl.card.room), []):
				var c := Vector3(_nodes[k])
				if not LordEvent._under(c, [Vector2i(f.roof[0]) - Vector2i(10, 10), Vector2i(f.roof[1]) + Vector2i(10, 10)]) and (not out.is_finite() or c.distance_squared_to(me) < out.distance_squared_to(me)):
					out = c
			if out.is_finite() and mid.is_finite():
				return _close_in(b.cell_to_world(out), by * 1.4)
	var rec := bl.boss_rec()
	# the charge: before a pillar, on the line, and aside at the last (the sign itself is answered by his roll)
	if bool(skill.get("lures", false)) and bl.event.get_script() == LordEvent and (bl.event.charging == "scrape" or not bl.event._back.is_empty()) and bool(bl.fight.phase_row().get("charge", false)):
		var stand := Vector3.INF
		for id: String in hall.standing():
			var pm := bl.event._middle(id)
			var c := pm + (((rec.cell as Vector3) - pm) * Vector3(1, 0, 1)).normalized() * 34.0
			if c.distance_to(rec.cell as Vector3) > 45.0 and (not stand.is_finite() or c.distance_to(me) < stand.distance_to(me)):
				stand = c
		if stand.is_finite() and stand.distance_to(me) > 8.0:
			return _close_in(b.cell_to_world(stand), by)
	if bl.event is LordRoost or not bool(skill.get("lures", false)) or bl.event.arriving != "" or float(rec.reel_t) > 0.4 or not (bl.fight.phase_row().get("breaks", []) as Array).has("fists") \
			or hall.count(LordPieces.DOWN) >= 3:
		return false
	var best_id := ""
	var bd := INF
	for id: String in hall.standing():
		var d := bl.event._middle(id).distance_to(rec.cell as Vector3) - (40.0 if String(hall.state[id]) == "cracked" else 0.0)
		if d < bd:
			bd = d
			best_id = id
	if best_id == "":
		return false
	var m := bl.event._middle(best_id)
	var goal := m + ((m - (rec.cell as Vector3)) * Vector3(1, 0, 1)).normalized() * 30.0
	# once the pillar is between them he stands and waits for the stroke (he does not dance round it)
	if goal.distance_to(me) < 14.0 or b.wall_between(rec.cell as Vector3, me) and me.distance_to(m) < 44.0:
		_waits_since = t if _waits_since < 0.0 or t - _waits_since > 6.0 else _waits_since
		return skill.has("see_s") and t - _waits_since < 2.5      # (a person stands there a moment and looks; a bot without pauses goes on)
	return _close_in(b.cell_to_world(goal), by)


## The king who is carried (LordBier), met by one who has understood his bearers (skill `lures`): he stands in the light of a bowl until
## they shy, strikes while they do, and has the bowl between himself and the blade when it is swept out. True while he walks or waits.
func _by_the_light(bl: DbBossLive, by: float) -> bool:
	if bool(skill.get("lures", false)) and bl.event.has_method(&"spares"):      # the source of the blight: past his pod, and off when it glows
		var go := bl.event.cover(bl.best.world_to_cell(hero.global_position))
		return go.is_finite() and go.distance_to(bl.best.world_to_cell(hero.global_position)) > 8.0 and _close_in(bl.best.cell_to_world(go), by)
	if bl.event.has_method(&"hidden"):                 # the one under a sheet: who knows her goes for the one with the wreath; who does not guesses among them
		if not bool(bl.event.call(&"hidden")) or bool(skill.get("lures", false)):
			return false
		var key := "sheet@%d_%d" % [int(bl.event.get(&"rose_n")), int(bl.event.get(&"found_n"))]
		if not _read_room.has(key):
			_read_room[key] = R.chance(1.0 / (1.0 + (bl.event.get(&"sheets") as Array).size()))
		return not bool(_read_room[key])
	if bl.event.has_method(&"eye_near"):               # the one who sees where he goes: who knows her steps where no eye is; who does not backs away from her as she rises, and goes on
		return _out_of_the_eye(bl, by)
	if bl.event.has_method(&"to_blot"):                # the one who writes: two steps out of a line that runs (who reads the sign); who knows him goes for the line
		var me_at := hero.global_position
		if bool(bl.event.call(&"in_its_way", me_at)):
			var l: Dictionary = (bl.event.get(&"lines") as Array).filter(func(x: Dictionary) -> bool: return x.state == "runs")[0]
			var side := (l.dir as Vector3).cross(Vector3.UP)
			return _reads("line@%d" % int(bl.event.get(&"_shown_own"))) and _close_in(me_at + side * (2.0 if (me_at - (l.at as Vector3)).dot(side) >= 0.0 else -2.0), by)
		if not bool(skill.get("lures", false)):        # (who does not know it keeps off from what he cannot read, as from any lit sign)
			return String(bl.event.get(&"doing")) in ["write", "stands", "close"] and _reads("writes@%d" % int(bl.event.get(&"_shown_own")))
		var at: Vector3 = bl.event.call(&"to_blot", me_at)
		return at.is_finite() and DbBossLive._flat(at, me_at) > 0.6 and _close_in(at, by * 1.5)
	if not bool(skill.get("lures", false)) or not bl.event.has_method(&"light_at") or bl.event.arriving != "" or not bool(bl.fight.phase_row().get("light", false)):
		return false
	var b := bl.best
	var me := b.world_to_cell(hero.global_position)
	var rec := bl.boss_rec()
	var doing := String(bl.event.get(&"doing"))
	if doing == "shy" or (float(rec.reel_t) > 0.3 and doing == ""):
		return false                                   # now he is open
	var i := int(bl.event.get(&"_at")) if doing in ["go", "snuff", "back"] else int(bl.event.call(&"light_at", me, 1.0e6))
	if i < 0:
		return false
	var bowl: Vector3 = (bl.event.get(&"_bowls") as Array)[i]
	var off := (((rec.cell as Vector3) - bowl) * Vector3(1, 0, 1)).normalized()
	if doing in ["snuff", "back"]:
		if not _reads("snuff@%d" % i):
			return false
		off = -off * 28.0
	elif doing == "go":
		return false                                   # it is not he who draws him there
	else:
		off *= 18.0
	var goal := bowl + off
	if goal.distance_to(me) < 8.0:
		return doing in ["snuff", "back"]
	return _close_in(b.cell_to_world(goal), by * (1.5 if doing in ["snuff", "back"] else 1.0))


func _out_of_the_eye(bl: DbBossLive, by: float) -> bool:
	var me := hero.global_position
	var eye: Dictionary = bl.event.call(&"eye_near", me, 0.35)
	if not bool(skill.get("lures", false)) and String(bl.event.get(&"doing")) in ["rises", "looks"] and _reads("rises@%d" % int(bl.event.get(&"_shown_own"))):
		var off := (me - bl.best.cell_to_world(bl.boss_rec().cell)) * Vector3(1, 0, 1)
		off = off.normalized() if off.length() > 0.1 else Vector3(0, 0, 1)
		for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
			var on := me + off.rotated(Vector3.UP, turn) * 2.0
			if _can_reach(on):
				return _close_in(on, by)
	if eye.is_empty() or not _reads("eye@%.2f" % float(eye.lands)):
		return false
	for far: float in [1.2, 1.8, 2.6]:
		for k in 12:
			var to := me + Vector3.RIGHT.rotated(Vector3.UP, TAU * float(k) / 12.0) * far
			if (bl.event.call(&"eye_near", to, 0.25) as Dictionary).is_empty() and _can_reach(to):
				return _close_in(to, by * 1.3)
	return false


var _waits_since := -1.0

## Is he standing in a patch that burns now?
func _burning_underfoot() -> bool:
	var bl := boss_live()
	if bl == null or bl.finished:
		return false
	var here := hero.global_position
	for h: Dictionary in bl.hazards:
		if String(h.kind) == "fire" and t_fight() >= float(h.lands) and Vector2((h.at as Vector3).x - here.x, (h.at as Vector3).z - here.z).length() <= 1.4:
			return true
	return false


## A gaze about to land that he reads: he turns his back to it. True while he stands turned.
func _turn_from_gaze() -> bool:
	var bl := boss_live()
	if bl == null or bl.fight == null or bl.finished or bl._gaze_at <= 0.0 or bl._gaze_at - t_fight() > 0.6 or not _reads("gaze@%.2f" % bl._gaze_at):
		return false
	var foe := bl.boss_rec()
	if foe.is_empty():
		return false
	var to := bl.best.cell_to_world(foe.cell) - hero.global_position
	hero.face_yaw = atan2(-to.x, -to.z)
	hero.rotation.y = hero.face_yaw
	return true


func t_fight() -> float:
	var b := _best()
	return b.sim_time if b != null else 0.0


## Whether he reads the thing `key`: drawn once, by the skill's read_tell.
func _reads(key: String) -> bool:
	if not _read_room.has(key):
		_read_room[key] = R.chance(float(skill.get("read_tell", 0.5)))
		_seen_from[key] = t + _to_see()
	return bool(_read_room[key]) and t >= float(_seen_from[key])


## How long a person takes to see a sign before he can heed it (skill `see_s` [from, to], seconds; none for a bot without it).
var _seen_from := {}

func _to_see() -> float:
	var s: Array = skill.get("see_s", [])
	return R.f() * (float(s[1]) - float(s[0])) + float(s[0]) if s.size() == 2 else 0.0


func _hook_best() -> void:
	var b := _best()
	if b == null or _best_hooked.has(b.get_instance_id()):
		return
	_best_hooked[b.get_instance_id()] = true
	b.enemy_attack_resolved.connect(func(ev: Dictionary) -> void: _blows.append(ev))
	b.loot_rolled.connect(func(d: Dictionary) -> void:
		if int(d.get("slot", pslot)) == pslot and bool(d.get("ok", false)):
			out.kill_loot = int(out.kill_loot) + 1)
	b.combat_hit.connect(func(h: Dictionary) -> void:
		if bool(h.get("defeated", false)):
			_hops = 0                             # something happened: the shuttling guard starts again
			out.kills = int(out.kills) + 1)


func _frac() -> float:
	return hero.hp / maxf(hero.max_hp, 1.0)


## One tick of the world while he walks or fights: the dwellers, then his own body (held where the bot put it).
func _tick(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_tick_now(dt)
	prof["tick"] = int(prof.get("tick", 0)) + (Time.get_ticks_usec() - t0) / 1000
	prof["ticks"] = int(prof.get("ticks", 0)) + 1


func _tick_now(dt: float) -> void:
	t += dt
	_spent[_doing] = float(_spent.get(_doing, 0.0)) + dt
	var b := _best()
	var hp0 := hero.hp
	_blows.clear()
	if b != null:
		var rows: Array = b.get_lock_on_candidates(pslot, false)
		for row: Dictionary in rows:
			if DungeonBestiary.telegraph_shown(row) and float(row.get("windup_sec", 0.0)) >= CombatProfiles.telegraph_min_sec() - 0.001:
				_seen_tell[String(row.id)] = t
		b.tick_combat(dt, [{"slot": pslot, "actor": hero, "untouchable": false}])
		var bl := boss_live()
		if bl != null:
			if bl.finished and boss_done_at < 0.0:
				boss_done_at = t
			bl.step()                             # what its _process does each frame of play: no frame runs in here
			if _lord_from.is_empty() and bl.engaged and not bl.finished:
				_lord_from = {at_s = roundi(t), hp = roundi(hero.hp), kit = kit.duplicate()}
				_lord_blows.clear()
		if decides.live() != null:
			decides.live().step()
	var keep := hero.global_position
	var yaw := hero.face_yaw
	hero.tick(dt)
	hero.global_position = keep
	hero.velocity = Vector3.ZERO
	hero.knock = Vector3.ZERO
	hero.face_yaw = yaw
	hero.rotation.y = yaw
	var explained := 0.0
	if _blows.any(func(e: Dictionary) -> bool: return not String(e.get("result", "")) in ["missed", "dodged"]):
		_last_exchange = t                          # (two who only strike at air are at a stand-off)
	for ev: Dictionary in _blows:
		var lost := float(ev.get("hp_lost", 0.0))
		var res := String(ev.get("result", ""))
		var a0: Dictionary = _answer.get(String(ev.get("attacker_id", "")), {})
		var told := t - float(_seen_tell.get(String(ev.get("attacker_id", "")), -99.0)) <= 3.0
		_answer.erase(String(ev.get("attacker_id", "")))
		if res in ["missed", "dodged"]:
			_open_until = t + 0.5                 # it struck at nothing: now
		if res == "missed":
			continue
		explained += lost
		if OS.get_environment("REALM_BOTS_VERBOSE") == "1":
			print("     blow t=%.1f hp %.0f %s %s lost %.0f of %.0f" % [t, hero.hp, String(ev.get("attacker_id", "")), res, lost, float(ev.get("damage", 0.0))])
		_last_blows.append("%s %s %.0f at %.1f" % [String(ev.get("attacker_id", "")).get_slice("#", 0).get_file(), res, lost, t])
		if _last_blows.size() > 10:
			_last_blows.pop_front()
		if not _lord_from.is_empty():
			var by: Dictionary = b.find(String(ev.get("attacker_id", ""))) if b != null else {}
			_lord_blows.append({t = snappedf(t, 0.1), lord = by.has("db_boss"), stroke = String(by.get("tell", "")) if by.has("db_boss") else String(ev.get("attacker_id", "")).get_file(), res = res, lost = roundi(lost),
				hp = roundi(hero.hp), shown_s = snappedf(b.sim_time - float(by.get("windup_at", b.sim_time)), 0.05), bot_s = snappedf(t - float(a0.get("first", t)), 0.05), read = bool(a0.get("read", false)), how = String(a0.get("how", "")), breath = int(a0.get("breath", -1)), busy = bool(a0.get("busy", false)),
				counter = bool(ev.get("counter", false)), dark = boss_live() != null and boss_live().fight != null and boss_live().fight.dark})
		out.blows_taken = int(out.blows_taken) + 1
		if res == "parried":
			out.blows_parried = int(out.blows_parried) + 1
		elif res == "blocked":
			out.blows_blocked = int(out.blows_blocked) + 1
		if lost > 0.0 and not told:
			out.untold_hits = int(out.untold_hits) + 1
		if hero.is_down():
			_last_down_untold = not told
	var lost_all := maxf(0.0, hp0 - hero.hp)
	if _first_on:
		(out.first_fight as Dictionary).lost = float((out.first_fight as Dictionary).lost) + lost_all / maxf(hero.max_hp, 1.0)
	if lost_all > explained + 0.01:
		if OS.get_environment("REALM_BOTS_VERBOSE") == "1":
			print("     other t=%.1f hp %.0f lost %.1f, %s" % [t, hero.hp, lost_all - explained, str(boss_live().hazards.map(func(h: Dictionary) -> String: return "%s@%.1f in %.1f" % [String(h.kind), (h.at as Vector3).distance_to(hero.global_position), float(h.lands) - t_fight()])) if boss_live() != null else "-"])
		out.unexplained_hp = float(out.unexplained_hp) + (lost_all - explained)


# ------------------------------------------------------------------ levels, the flood and the grid

func _enter_level(lv: int, via_link: String) -> bool:
	var t0 := Time.get_ticks_msec()
	var at := Vector3.INF
	if via_link == "":
		if world.mount(slot, lv) == null:
			return false
		at = sd.entry_world(slot)
	else:
		var r := sd.take_link(slot, via_link)
		if not bool(r.ok):
			return false
		at = r.at
	level = lv
	prof["mount"] = int(prof.get("mount", 0)) + Time.get_ticks_msec() - t0
	_hook_best()
	if not mem.has(level):
		mem[level] = {visited = {}, peeked = {}, used = {}, searched = {}, spotted = {}, read = {}, dead_ends = {}}
		_level_dead_ends()
	session.submit_sim_command(pslot, &"site_dungeon_progress", {site_id = site_id, action = "visit_level", arg = level})
	_take_supplies()
	hero.global_position = at
	_dirty = true
	_refresh()
	_cur_room = ""
	_enter_room(sd.room_at(slot, at))
	return true


## The delve setting's supplies for a level reached the first time (DelveLive.on_level's rule: per_level, and the
## deepest level's own), into the bot's kit. Nothing when no setting is known.
func _take_supplies() -> void:
	if setting.is_empty() or _supplied.has(level):
		return
	_supplied[level] = true
	var sup: Dictionary = setting.get("supplies", {})
	var rows: Array = (sup.get("per_level", []) as Array).duplicate()
	if level == (plan.levels as Array).size() - 1:
		rows.append_array(sup.get("deepest", []))
	rows.append_array(SitePreset.stores(plan, level))
	for r: Variant in rows:
		var a: Array = r
		kit[String(a[0])] = int(kit.get(String(a[0]), 0)) + int(a[1])
		out.supplies_found = int(out.supplies_found) + int(a[1])


## Whoever drives him asks again and again and neither his clock, nor his feet, nor the frame has moved: after STALL_MAX of
## it he has nothing more to do (`stalled`: no task, no room), so no loop round him can go on for ever.
const STALL_MAX := 60
static var stall_guard := true              # (a test plants false)
var stalled := false
var _still := [0.0, Vector3.INF, -1, 0]     # his clock, his place, the frame, how often it was so

func _refresh() -> void:
	if not _dirty:
		return
	var fr := Engine.get_process_frames()
	if is_equal_approx(float(_still[0]), t) and hero.global_position == _still[1] and int(_still[2]) == fr:
		_still[3] = int(_still[3]) + 1
		if int(_still[3]) == STALL_MAX and stall_guard:
			stalled = true
			push_warning("DelveBot: asked %d times on one spot and nothing moved; he stops" % STALL_MAX)
	else:
		_still = [t, hero.global_position, fr, 0]
		stalled = false
	var t0 := Time.get_ticks_msec()
	_refresh_now()
	prof["refresh"] = int(prof.get("refresh", 0)) + Time.get_ticks_msec() - t0


func _refresh_now() -> void:
	_dirty = false
	_epoch += 1
	_ignored.clear()
	_chase.clear()
	var st := sd.state(slot)
	var built: Dictionary = st.built
	var closed := SiteDungeonPlay.closed_blockers(save, site_id, built)
	if doors_open:
		closed.clear()
	if closed.is_empty():
		closed["-"] = true                        # (an id no blocker has: the lint still lists what it reached)
	# the flood from where he stands (a lift or a drop can set him down past a door still shut, where the level's
	# own entry is not his way back): the built dict as it is, its entrance read as his feet
	var from := built.duplicate()
	var origin0: Vector3i = built.get("origin", Vector3i.ZERO)
	from["entrance_pos"] = Vector3i(sd.world_cell(slot, hero.global_position).floor()) + origin0
	_walk = SiteDungeonWalk.lint(from, plan, level, {closed = closed, keep_reach = true})
	if (_walk.get("reach", {}) as Dictionary).size() < 60:       # (he stands hard against something that has just changed: no floor of his own)
		_walk = SiteDungeonWalk.lint(built, plan, level, {closed = closed, keep_reach = true})
	_nodes.clear()
	_room_of.clear()
	_room_cells.clear()
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	var rects: Array = []
	var rids: Array = (built.rooms as Dictionary).keys()
	rids.sort()
	for rid: Variant in rids:
		var rm: Dictionary = built.rooms[rid]
		rects.append([String(rid), (rm.lo as Vector3i) - origin, (rm.hi as Vector3i) - origin])
	var hall := _hall()
	if hall != null and not hall.changed.is_connected(_hall_changed):
		hall.changed.connect(_hall_changed)
		hall.fell.connect(func(_id: String, _who: Array) -> void: _dirty = true)
	for c: Vector3i in (_walk.get("reach", {}) as Dictionary).keys():
		var k := Vector3i(c.x / CO, c.y / CY, c.z / CO)
		if _nodes.has(k) or (hall != null and hall.takes(Vector3(c))):
			continue
		_nodes[k] = c
		var rid := ""
		for rr: Array in rects:
			var lo: Vector3i = rr[1]
			var hi: Vector3i = rr[2]
			if c.x >= lo.x and c.x < hi.x and c.z >= lo.z and c.z < hi.z and c.y >= lo.y - 2 and c.y < hi.y:
				rid = String(rr[0])
				break
		_room_of[k] = rid
		if rid != "":
			if not _room_cells.has(rid):
				_room_cells[rid] = []
			(_room_cells[rid] as Array).append(k)


func _world_of(c: Vector3i) -> Vector3:
	return sd.cell_world(slot, Vector3(float(c.x) + 0.5, float(c.y) + 0.3, float(c.z) + 0.5))


func _key_of(w: Vector3) -> Vector3i:
	var c := sd.world_cell(slot, w)
	var k := Vector3i(floori(c.x) / CO, floori(c.y) / CY, floori(c.z) / CO)
	if _nodes.has(k):
		return k
	var best := k
	var bd := INF
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			for dy in range(-1, 2):
				var q := k + Vector3i(dx, dy, dz)
				if _nodes.has(q):
					var d := float(dx * dx + dz * dz + dy * dy * 4)
					if d < bd:
						bd = d
						best = q
	return best


const _NB := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1),
	Vector3i(1, 0, 1), Vector3i(1, 0, -1), Vector3i(-1, 0, 1), Vector3i(-1, 0, -1)]


## Dijkstra-lite over the coarse grid from `from`: {dist: {key: metres}, prev: {key: key}} (8-neighbour, a y step of
## one band either way).
func _flood_from(from: Vector3i, goal := Vector3i(-999, -999, -999)) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var r := _flood_now(from, goal)
	prof["flood"] = int(prof.get("flood", 0)) + Time.get_ticks_msec() - t0
	return r


func _flood_now(from: Vector3i, goal: Vector3i) -> Dictionary:
	if not _nodes.has(from):
		return {dist = {}, prev = {}}             # off the grid (a step, a ledge): no way is known from here
	var dist := {from: 0.0}
	var prev := {}
	var q: Array = [from]
	var head := 0
	var step := float(CO) / 16.0
	while head < q.size():
		var k: Vector3i = q[head]
		head += 1
		if k == goal:
			break                                 # (a chase: the first way found will do)
		var d0 := float(dist[k])
		var ky: int = (_nodes[k] as Vector3i).y
		for nb: Vector3i in _NB:
			for dy in [0, 1, -1, 2, -2]:
				var n := k + nb + Vector3i(0, dy, 0)
				if not _nodes.has(n) or absi((_nodes[n] as Vector3i).y - ky) > MAX_RISE:
					continue
				var nd := d0 + step * (1.4142 if nb.x != 0 and nb.z != 0 else 1.0)
				if not dist.has(n) or nd + 0.001 < float(dist[n]):
					dist[n] = nd
					prev[n] = k
					q.append(n)
	return {dist = dist, prev = prev}


func _path_to(fl: Dictionary, goal: Vector3i) -> Array:
	var p: Array = []
	var k := goal
	var prev: Dictionary = fl.prev
	while prev.has(k):
		p.push_front(k)
		k = prev[k]
	return p


# ------------------------------------------------------------------ rooms: what is in them, dead ends

func _points() -> Dictionary:
	return ((sd.state(slot).built as Dictionary).get("mission_points", {}) as Dictionary)


func _s_points() -> Dictionary:
	var out_pts := SiteLive.points(plan, level).duplicate()
	var st := sd.puzzle_stage(slot)
	if st == null:
		return out_pts
	for sid: String in out_pts.keys():
		if sid.begins_with("puzzle:"):              # he goes to its tablet
			var row: Dictionary = (out_pts[sid] as Dictionary).duplicate()
			row.pos = st.cell_of_thing(sid.substr(7), "sign")
			out_pts[sid] = row
	out_pts.merge(st.far_things())
	return out_pts


func _room_of_point(mp: Dictionary) -> String:
	var r := String(mp.get("room", mp.get("from_room", "")))
	if r != "":
		return r
	return sd.room_at(slot, _world_of((mp.pos as Vector3i) - ((sd.state(slot).built as Dictionary).get("origin", Vector3i.ZERO) as Vector3i)))


## Rooms of this level with something in them for a player: a pack, a usable point, a clue, lore or a puzzle, a link.
func _busy_rooms() -> Dictionary:
	var busy := {}
	for pk: Dictionary in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		if int(pk.get("level", -1)) == level:
			busy[String(pk.get("room", ""))] = true
	var mps := _points()
	for id: String in mps.keys():
		var kind := id.split(":", true, 1)[0]
		if kind in ValleySiteDungeons.USABLE or kind == "boss":
			busy[_room_of_point(mps[id])] = true
	for id: String in _s_points().keys():
		busy[String((_s_points()[id] as Dictionary).get("room", ""))] = true
	var L: Dictionary = plan.levels[level]
	busy[String(L.get("entry", ""))] = true
	busy[String(L.get("exit_down", ""))] = true
	return busy


## The plan's dead ends of this level: a room with one way in and nothing in it, and the empty rooms in a row that
## lead only to it. Longest in rooms goes to the result; each dead-end room is remembered (a bot entering one counts).
func _level_dead_ends() -> void:
	var L: Dictionary = plan.levels[level]
	var deg := {}
	var adj := {}
	for e: Dictionary in L.get("edges", []):
		for pair: Array in [[String(e.a), String(e.b)], [String(e.b), String(e.a)]]:
			deg[pair[0]] = int(deg.get(pair[0], 0)) + 1
			if not adj.has(pair[0]):
				adj[pair[0]] = []
			(adj[pair[0]] as Array).append(pair[1])
	var busy := _busy_rooms()
	var ids: Array = (L.rooms as Dictionary).keys()
	ids.sort()
	for id: String in ids:
		if int(deg.get(id, 0)) != 1 or busy.has(id):
			continue
		var n := 1
		var prev := id
		var cur := String((adj[id] as Array)[0])
		(mem[level].dead_ends as Dictionary)[id] = true
		while int(deg.get(cur, 0)) == 2 and not busy.has(cur) and n < 20:
			(mem[level].dead_ends as Dictionary)[cur] = true
			n += 1
			var nx := ""
			for o: String in adj[cur]:
				if o != prev:
					nx = o
			prev = cur
			cur = nx
		out.longest_dead_end = maxi(int(out.longest_dead_end), n)


func _enter_room(room: String) -> void:
	if room == "" or room == _cur_room:
		return
	_cur_room = room
	for f: Dictionary in out.get("falls", []):                 # back where he fell: how long the way took him this time
		if not f.has("back_s") and String(f.room) == room and t > float(f.get("up_s", INF)):
			f["back_s"] = roundi(t - float(f.up_s))
	var m: Dictionary = mem[level]
	if (m.visited as Dictionary).has(room):
		out.revisits = int(out.revisits) + 1
		return
	(m.visited as Dictionary)[room] = true
	_hops = 0
	_look_next = room
	out.rooms_seen = int(out.rooms_seen) + 1
	var busy := _busy_rooms()
	if busy.has(room):
		_empty_run = 0
	else:
		_empty_run += 1
		out.empty_in_a_row = maxi(int(out.empty_in_a_row), _empty_run)
		if (m.dead_ends as Dictionary).has(room):
			out.dead_ends = int(out.dead_ends) + 1
	var bp: Dictionary = _points().get("boss", {})
	if not bp.is_empty() and _room_of_point(bp) == room:
		out.boss_reached = true
	# what he notices on coming in: a plate (spot_traps), a wall with a tell (search)
	for id: String in _points().keys():
		var mp: Dictionary = _points()[id]
		# a secret wall has the room BEHIND it for its room: he who plays to the end sees it from this side, as a player does
		# (the measuring bots learn of one only from what they read, until DB says otherwise)
		if to_the_last and id.begins_with("secret:") and _door_seen(mp):
			(m.searched as Dictionary)[id] = "search"
			continue
		if _room_of_point(mp) != room:
			continue
		if id.begins_with("trap:") and R.chance(float(skill.get("spot_traps", 0.5))):
			(m.spotted as Dictionary)[id] = true
		if id.begins_with("secret:") and not (m.searched as Dictionary).has(id):
			var p := float(skill.get("search", 0.5)) * (1.0 if String(mp.get("tell", "")) != "" else 0.4)
			if R.chance(p):
				(m.searched as Dictionary)[id] = "search"


# ------------------------------------------------------------------ tasks

## The nearest thing worth doing that he knows of and can reach: {kind: "point"|"s", id, room, target key}.
func _next_task() -> Dictionary:
	if stalled:
		return {}
	var m: Dictionary = mem[level]
	var here := _key_of(hero.global_position)
	var fl := _flood_from(here)
	var best := {}
	var bd := INF
	var st := save.site_state(site_id)
	var mps := _points()
	var reached: Array = _walk.get("reached_points", [])
	for id: String in mps.keys():
		if _refused.has([level, id]) and int(_refused[[level, id]]) != _progress():
			_refused.erase([level, id])
			(m.used as Dictionary).erase(id)
		if (m.used as Dictionary).has(id):
			continue
		var kind := id.split(":", true, 1)[0]
		if not (kind in ValleySiteDungeons.USABLE) or not reached.has(id) or decides.asks(id):
			continue
		var mp: Dictionary = mps[id]
		var room := _room_of_point(mp)
		if not (m.visited as Dictionary).has(room) and not _door_seen(mp):
			continue                                  # he has not seen it yet
		var arg := id.split(":", true, 1)[1] if id.contains(":") else ""
		match kind:
			"lock":
				if save.is_lock_open(site_id, arg) or not save.has_key(pslot, site_id, arg):
					continue
			"secret":
				if not (m.searched as Dictionary).has(id) or (st.secrets_opened as Array).has(arg):
					continue
			"trap":
				if not (m.spotted as Dictionary).has(id) or (st.traps_sprung as Array).has(arg):
					continue
			"reward":
				if (st.rewards_looted as Array).has(String(mp.get("room", ""))):
					continue
				if not (m.used as Dictionary).has("roll:" + id):
					(m.used as Dictionary)["roll:" + id] = true
					if not R.chance(float(skill.get("loot", 1.0))):
						(m.used as Dictionary)[id] = true
						continue
			"oneway":
				if (st.oneways_opened as Array).has(arg):
					continue
		var goal := _near_key(mp.pos as Vector3i, fl)
		if goal == Vector3i(-999, -999, -999):
			continue
		var d := float((fl.dist as Dictionary)[goal])
		if d < bd:
			bd = d
			best = {kind = "point", id = id, room = room, goal = goal, fl = fl}
	# a dweller he has seen standing (asleep, or not yet come for him) where he can get to it
	var b := _best()
	if b != null:
		for row: Dictionary in b.get_lock_on_candidates(pslot, false):
			if not bool(row.get("valid", false)) or bool(row.get("aggro", false)) or _ignored.has(String(row.id)) or decides.lets_sleep(String(row.id)):
				continue
			var fr := sd.room_at(slot, row.feet as Vector3)
			if fr == "" or not (m.visited as Dictionary).has(fr) or not _can_reach(row.feet as Vector3):
				continue
			var goal := _key_of(row.feet as Vector3)
			if not (fl.dist as Dictionary).has(goal):
				continue
			var d := float((fl.dist as Dictionary)[goal])
			if d < bd:
				bd = d
				best = {kind = "foe", id = String(row.id), room = fr, goal = goal, fl = fl}
	var sps := _s_points()
	for sid: String in sps.keys():
		var sp: Dictionary = sps[sid]
		if (m.read as Dictionary).has(sid) or not (m.visited as Dictionary).has(String(sp.room)):
			continue
		if String(sp.kind) == "puzzle" and save.is_puzzle_solved(site_id, String(sp.ref)):
			continue
		if _waits.has(sid) and not _clues_known(SiteLive.puzzle_of(plan, String(sp.ref))):
			continue                                  # its answer is elsewhere: when he has read it, or has nothing else to do
		if String(sp.kind) == "own" and SiteOwnThings.spent(save, site_id, plan):
			continue
		if String(sp.kind) == "puzzle" and int(_refused_puzzles.get(String(sp.ref), -1)) == _learnt():
			continue                                 # he waits for its key
		if String(sp.kind) != "puzzle" and String(sp.kind) != "thing" and not (m.read as Dictionary).has("roll:" + sid):
			(m.read as Dictionary)["roll:" + sid] = true
			if not R.chance(float(skill.get("read_clues", 1.0))):
				(m.read as Dictionary)[sid] = "skimmed"
				continue
		var goal := _near_key(sp.pos as Vector3i, fl)
		if goal == Vector3i(-999, -999, -999):
			continue
		var d := float((fl.dist as Dictionary)[goal])
		if d < bd:
			bd = d
			best = {kind = "s", id = sid, room = String(sp.room), goal = goal, fl = fl}
	return best


## A point at a door (a lock, a one-way door, a secret wall) is seen from either room of its edge.
func _door_seen(mp: Dictionary) -> bool:
	var eid := String(mp.get("edge", ""))
	if eid == "":
		return false
	for e: Dictionary in (plan.levels[level] as Dictionary).get("edges", []):
		if String(e.get("id", "")) == eid:
			return ((mem[level].visited as Dictionary).has(String(e.a))) or ((mem[level].visited as Dictionary).has(String(e.b)))
	return false


## The reached grid node nearest a point's floor (within NEAR_M), else a sentinel.
func _near_key(pos: Vector3i, fl: Dictionary) -> Vector3i:
	var origin: Vector3i = (sd.state(slot).built as Dictionary).get("origin", Vector3i.ZERO)
	var c := pos - origin
	var k := Vector3i(c.x / CO, c.y / CY, c.z / CO)
	var best := Vector3i(-999, -999, -999)
	var bd := INF
	var r := int(ceil(NEAR_M * 16.0 / CO))
	var dist: Dictionary = fl.dist
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			for dy in range(-1, 2):
				var q := k + Vector3i(dx, dy, dz)
				if not dist.has(q):
					continue
				var f: Vector3i = _nodes[q]
				var h := Vector2(float(f.x - c.x), float(f.z - c.z)).length() / 16.0
				if h > NEAR_M or absi(f.y - c.y) > 20:
					continue
				var score := h * 4.0 + float(dist[q]) * 0.01
				if score < bd:
					bd = score
					best = q
	return best


func _do_task(task: Dictionary) -> void:
	var m: Dictionary = mem[level]
	if OS.get_environment("REALM_BOTS_VERBOSE") == "1":
		print("   task %s %s path=%d" % [task.kind, task.id, _path_to(task.fl, task.goal).size()])
	var trips := int(out.deaths) + int(out.retreats)
	var lv0 := level
	_walk_path(_path_to(task.fl, task.goal))
	if hero.is_down() or level != lv0 or int(out.deaths) + int(out.retreats) != trips:
		return                                     # beaten back on the way: it is still there to be used
	var id := String(task.id)
	if String(task.kind) == "foe":
		_force_id = id                            # he goes for it: awake or not, it is his foe now
		_fight()
		_force_id = ""
		return
	if String(task.kind) == "s":
		_use_s(id)
		return
	var from := sd.room_at(slot, hero.global_position)
	var r := sd.use_point(slot, id, pslot, from)
	(m.used as Dictionary)[id] = true
	_wait_as("solve" if id.begins_with("secret:") else "use", float(pace.get("search_s" if id.begins_with("secret:") else "use_s", 2.0)))
	if not bool(r.ok):
		if String(r.why) == "barred_from_this_side":
			(m.used as Dictionary).erase(id)        # another side, another time
			(m.used as Dictionary)["barred:" + id] = true
		else:
			(out.notes as Array).append("refused: L%d %s (%s) from %s" % [level, id, String(r.why), from])
			_refused[[level, id]] = _progress()      # he comes back to it when something has changed
		return
	if id.begins_with("secret:"):
		out.secrets_found = int(out.secrets_found) + 1
	elif id.begins_with("trap:"):
		out.traps_disarmed = int(out.traps_disarmed) + 1
	elif id.begins_with("reward:"):
		out.loot_found = int(out.loot_found) + 1
	if not (r.opened as Array).is_empty():
		_dirty = true
		_hops = 0


## A clue, lore, mark or puzzle: looked at, and a puzzle solved, forced or skipped as the skill plays it.
func _use_s(sid: String) -> void:
	_doing = "solve"
	_read_s(sid)
	_doing = "walk"


func _read_s(sid: String) -> void:
	var m: Dictionary = mem[level]
	(m.read as Dictionary)[sid] = true
	if sid.begins_with("thing:"):                  # a stone cut for a puzzle, or the key of one
		var th := sid.substr(6).split("/")
		if not _work_thing(th[0], th[1], Vector2.ZERO).is_empty():
			out.clues_read = int(out.clues_read) + 1
			var home := int(SiteLive.puzzle_of(plan, th[0]).get("level", -1))
			if th[1] == "key0" and mem.has(home):
				(mem[home] as Dictionary).erase("seen_all_at")      # there is something to do with it up there
		return
	sd.use_s_point(slot, sid, pslot, "")
	_wait(float(pace.get("read_s", 6.0)))
	if sid.begins_with(SiteOwnThings.PREFIX):          # the thing of its own: he looked, and does it
		var did := sd.use_s_point(slot, sid, pslot, "do")
		_wait(float(pace.get("use_s", 2.0)))
		out.own_used = int(out.own_used) + int(bool(did.get("solved", false)))
		_dirty = _dirty or not (did.get("opened", []) as Array).is_empty()
		return
	if not sid.begins_with("puzzle:"):
		out.clues_read = int(out.clues_read) + 1
		var rv := String((_s_points().get(sid, {}) as Dictionary).get("reveals", ""))
		if rv != "":
			for id: String in _points().keys():
				if id.begins_with("secret:") and id.contains(rv):
					(m.searched as Dictionary)[id] = "lore"
		return
	var pid := sid.substr(7)
	var pz := SiteLive.puzzle_of(plan, pid)
	if (skill.get("puzzle", []) as Array).has("solve") and not _no_waiting and not _clues_known(pz):
		(m.read as Dictionary).erase(sid)
		_waits[sid] = true
		return
	_waits.erase(sid)
	out.puzzles = int(out.puzzles) + 1
	if not SitePuzzles.far_rooms(pz).is_empty():
		out.puzzles_far = int(out.puzzles_far) + 1
	_wait(float((skill.get("look", {}) as Dictionary).get("think_s", 0.0)))   # what a person needs to see how it works
	var trips := int(out.deaths) + int(out.retreats)
	for how: Variant in skill.get("puzzle", ["skip"]):
		var got := false
		match String(how):
			"solve":
				if not _clues_known(pz):
					(m.read as Dictionary).erase(sid)  # he comes back when he has seen more
					_refused_puzzles[pid] = _learnt()
					continue
				got = _work_by_hand(pid, pz)
				if got:
					out.puzzles_solved = int(out.puzzles_solved) + 1
			"force", "skip":                    # both are blows at the old bolt: with a force way it is soon through
				var forced := (pz.get("alts", {}) as Dictionary).has("force")
				if String(how) == "force" and not forced:
					continue
				for _i in SitePuzzleHands.blows(pz):
					var r := _work_thing(pid, "heart", Vector2.ZERO)
					if r.is_empty() or not bool(r.get("ok", false)):
						break
					got = bool(r.get("solved", false))
				if got:
					var tally := "puzzles_forced" if forced else "puzzles_skipped"
					out[tally] = int(out[tally]) + 1
		if int(out.deaths) + int(out.retreats) != trips or hero.is_down():
			(m.read as Dictionary).erase(sid)      # beaten back over it: it is still there
			return
		if got:
			_dirty = true
			return


## Works puzzle `pid` through, thing by thing, as a player who has understood it. False when he is not done (the key hangs
## elsewhere, somebody came, a thing could not be got at: noted).
func _work_by_hand(pid: String, pz: Dictionary) -> bool:
	var st := sd.puzzle_stage(slot)
	if st == null or not st.has_puzzle(pid):
		(out.notes as Array).append("puzzle not there: L%d %s" % [level, pid])
		return false
	var s := st.state_of(pid)
	if bool(s.solved):
		return true
	var way := SitePuzzleHands.way_from(pz, s)
	if way.size() > int(skill.get("max_puzzle_len", 0)) * 3:
		return false
	if way.is_empty() and String(pz.model) == "push":
		_work_thing(pid, "winch0", Vector2.ZERO)
		way = SitePuzzleHands.way_from(pz, st.state_of(pid))
	for step: Array in way:
		var id := String(step[0])
		if id == "key0" and int((st.state_of(pid).v as Array)[0]) == 0 and not st.has_thing(pid, "key0"):
			(mem[level].read as Dictionary).erase("puzzle:" + pid)
			_refused_puzzles[pid] = _learnt()
			return false                           # the key hangs in another room: he comes back with it
		var r := _tread_on(pid, id) if id.begins_with("plate") else _work_thing(pid, id, step[1])
		if r.is_empty() or not bool(r.get("ok", false)):
			(out.notes as Array).append("puzzle stopped: L%d %s %s at %s (%s)" % [level, pid, String(pz.family), id, String(r.get("why", "no way to it"))])
			return false
		if bool(r.get("solved", false)):
			return true
	(out.notes as Array).append("puzzle not solved by its own way: L%d %s %s" % [level, pid, String(pz.family)])
	return false


## Walks to where the key works thing `id` of puzzle `pid` and nothing else, looks at it and presses. {} when there is no such
## place. `side`: the side to stand on (what is pushed).
func _work_thing(pid: String, id: String, side: Vector2) -> Dictionary:
	var st := sd.puzzle_stage(slot)
	if st == null:
		return {}
	var full := "%s/%s" % [pid, id]
	var pts := st.points()
	if not pts.has(full):
		return {}
	var at: Vector3 = pts[full]
	_refresh()
	var fl := _flood_from(_key_of(hero.global_position))
	var near: Array = []                         # [metres from the thing, key]
	for k: Vector3i in (fl.dist as Dictionary).keys():
		var w := _world_of(_nodes[k])
		var off := w - at
		if absf(off.y) > 1.2:
			continue
		off.y = 0.0
		if off.length() > SitePuzzleStage.REACH_M - 0.15 or side != Vector2.ZERO and Vector2(off.x, off.z).normalized().dot(side) < 0.85:
			continue
		near.append([absf(off.length() - 0.75) + 0.01 * float((fl.dist as Dictionary)[k]), k])
	near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) or float(a[0]) == float(b[0]) and str(a[1]) < str(b[1]))
	for row: Array in near:
		var w := _world_of(_nodes[row[1]])
		var look := at - w
		look.y = 0.0
		var u := sd.nearest_use(slot, w, pslot, false, look)
		if String(u.get("id", "")) != "h|" + full:
			continue
		var trips := int(out.deaths) + int(out.retreats)
		_walk_path(_path_to(fl, row[1]))
		if hero.is_down() or int(out.deaths) + int(out.retreats) != trips:
			return {}
		hero.face_yaw = atan2(look.x, look.z)
		hero.rotation.y = hero.face_yaw
		if sd.use_prompt(slot, u) == "":
			(out.notes as Array).append("no words at L%d %s" % [level, full])
			return {}
		var r := sd.use_point(slot, String(u.id), pslot)
		_things_done += 1
		hero.vitals.hp = maxf(1.0, hero.vitals.hp - float(r.get("hurt", 0)))
		_wait(float(pace.get("puzzle_move_s", 3.0)))
		return r
	(out.notes as Array).append("not to be got at: L%d %s (%d places near it)" % [level, full, near.size()])
	return {}


## Goes onto a plate in a straight line from where he stands (the first from off the plates).
func _tread_on(pid: String, id: String) -> Dictionary:
	var st := sd.puzzle_stage(slot)
	var goal := st.thing_at(pid, id)
	if goal == Vector3.INF:
		return {}
	var s := st.state_of(pid)
	if int(s.hold) < 0:                           # to the edge of the field first
		_refresh()
		var fl := _flood_from(_key_of(hero.global_position))
		var best := Vector3i(-999, -999, -999)
		var bd := INF
		for k: Vector3i in (fl.dist as Dictionary).keys():
			var d := _world_of(_nodes[k]).distance_to(goal)
			if d < bd:
				bd = d
				best = k
		if bd > 1.0:
			return {}
		_walk_path(_path_to(fl, best))
	var from := hero.global_position
	for i in 12:
		hero.global_position = from.lerp(goal, float(i + 1) / 12.0)
		st.tread(hero.global_position, pslot)
	_things_done += 1
	_tick(0.5)
	var now := st.state_of(pid)
	return {ok = bool(now.solved) or int(now.hold) >= 0, solved = bool(now.solved), why = "the plates came up"}


## A puzzle's clues are known when every clue room of it has been seen and its clue read (expert and steady read them).
func _clues_known(pz: Dictionary) -> bool:
	if SitePuzzles.rev(plan) >= 2:         # he has read what lies in the other room, not only been there
		if not SiteLive.told(pz, save.slot_state(pslot, site_id).get("clues_read", [])):
			return false
		var st := sd.puzzle_stage(slot)     # and what hangs there he has in his hand, or it hangs before him
		var pid := String(pz.id)
		return String(pz.model) != "lock" or st == null or not st.has_puzzle(pid) or int((st.state_of(pid).v as Array)[0]) == 1 or st.has_thing(pid, "key0")
	for c: Dictionary in pz.get("clues", []):
		var room := String(c.get("room", ""))
		if room == String(pz.get("room", "")):
			continue
		var seen := false
		for lv: Variant in mem.keys():
			if ((mem[lv] as Dictionary).visited as Dictionary).has(room):
				seen = true
		if not seen:
			return false
	return true


# ------------------------------------------------------------------ choosing where to go

## The room he goes to next, by its id ("" when there is none). (It was "id|spot" once: a driver that looked for a room of
## that name stood still, found itself there, marked it seen and asked again for ever, no frame between.)
func _pick_room() -> String:
	if stalled:
		return ""
	var m: Dictionary = mem[level]
	var here := _key_of(hero.global_position)
	var fl := _flood_from(here)
	var dist: Dictionary = fl.dist
	var front: Array = []          # [room, metres, goal key]
	for room: String in _room_cells.keys():
		if (m.visited as Dictionary).has(room) or (m.peeked as Dictionary).has(room):
			continue
		var bk := Vector3i.ZERO
		var bdist := INF
		for k: Vector3i in _room_cells[room]:
			if dist.has(k) and float(dist[k]) < bdist:
				bdist = float(dist[k])
				bk = k
		if bdist < INF:
			front.append([room, bdist, bk])
	if front.is_empty():
		return ""
	front.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) < float(b[1]) or (float(a[1]) == float(b[1]) and String(a[0]) < String(b[0])))
	# a dead end that shows itself empty from the door is looked into, not walked into (peek_dead_ends)
	var busy := _busy_rooms()
	for f: Array in front.duplicate():
		var room := String(f[0])
		if (m.dead_ends as Dictionary).has(room) and not busy.has(room) and _adjacent_to_seen(room) and R.chance(float(skill.get("peek_dead_ends", 0.0))):
			(m.peeked as Dictionary)[room] = true
			front.erase(f)
	if front.is_empty():
		return _pick_room()
	var pick: Array = front[0]
	match String(skill.get("pick", "nearest")):
		"wander":
			if R.chance(float(skill.get("wander_back", 0.0))) and (m.visited as Dictionary).size() > 1:
				var seen: Array = (m.visited as Dictionary).keys()
				seen.sort()
				var back := String(R.pick(seen))
				if back != _cur_room and _room_cells.has(back):
					_walk_to(back, fl)
			var w := {}
			for f: Array in front:
				w[String(f[0])] = 1.0 / (1.0 + float(f[1]) / 8.0)
			var r := R.pick_w(w)
			for f: Array in front:
				if String(f[0]) == r:
					pick = f
		"main_way":
			var spine: Array = (plan.get("mission", {}) as Dictionary).get("spine", [])
			for f: Array in front:
				if spine.has(String(f[0])) and float(f[1]) <= float((front[0] as Array)[1]) * 1.6 + 4.0:
					pick = f
					break
	return String(pick[0])


func _adjacent_to_seen(room: String) -> bool:
	for e: Dictionary in (plan.levels[level] as Dictionary).get("edges", []):
		var o := String(e.b) if String(e.a) == room else (String(e.a) if String(e.b) == room else "")
		if o != "" and ((mem[level].visited as Dictionary).has(o)):
			return true
	return false


func _walk_to_room(room: String) -> void:
	var fl := _flood_from(_key_of(hero.global_position))
	_walk_to(room, fl)


func _walk_to(room: String, fl: Dictionary) -> void:
	var dist: Dictionary = fl.dist
	var bk := Vector3i.ZERO
	var bd := INF
	for k: Vector3i in _room_cells.get(room, []):
		if dist.has(k) and float(dist[k]) < bd:
			bd = float(dist[k])
			bk = k
	if bd == INF:
		(mem[level].peeked as Dictionary)[room] = true
		return
	# into the room a little way: two metres past its door, or its middle
	var path := _path_to(fl, bk)
	var cells: Array = _room_cells[room]
	var mid := Vector3i.ZERO
	for k: Vector3i in cells:
		mid += k
	mid /= maxi(cells.size(), 1)
	var inner := bk
	var idist := INF
	for k: Vector3i in cells:
		var dd := Vector3(k - mid).length()
		if dist.has(k) and dd < idist:
			idist = dd
			inner = k
	if inner != bk:
		path = _path_to(fl, inner)
	if path.is_empty() and _key_of(hero.global_position) != inner:
		(mem[level].peeked as Dictionary)[room] = true     # no way in: do not try forever
		return
	_walk_path(path)
	if not hero.is_down() and not (mem[level].visited as Dictionary).has(room):
		_tries[room] = int(_tries.get(room, 0)) + 1
		if int(_tries[room]) >= 3:
			(mem[level].peeked as Dictionary)[room] = true # walked there three times and never in: let it be


## A link to another level with work left (packs standing or rooms not seen), the deeper one first.
func _pick_link() -> String:
	var built: Dictionary = sd.state(slot).built
	if String(plan.get("preset", "")) != "":
		return SitePresetProof.link_toward(plan, save, site_id, _cur_room, level, mem, _walk.get("reached_links", []))
	var best := ""
	var best_score := -INF
	var reached: Array = _walk.get("reached_links", [])
	var fl := _flood_from(_key_of(hero.global_position))
	var door := _door_of_his_key()
	for id: String in (built.get("link_points", {}) as Dictionary).keys():
		var tg := sd.link_target(slot, id)
		if tg.is_empty() or int(tg.level) == level or not reached.has(id):
			continue
		var lv := int(tg.level)
		if not _worth(lv):
			continue
		var goal := _near_key(built.link_points[id] as Vector3i, fl)
		if goal == Vector3i(-999, -999, -999):
			continue
		# the next level by the way it was built first (a level not yet seen, the nearest in depth), not a shortcut
		var score := (1000.0 if not mem.has(lv) else 0.0) + (500.0 if _work_left(lv) else 0.0) - float(absi(lv - level)) * 100.0 \
			- float(lv) - float((fl.dist as Dictionary)[goal]) * 0.01
		if door >= 0 and absi(lv - door) < absi(level - door):
			score += 2000.0                       # with a key in his hand he goes to the door it belongs to
		if score > best_score:
			best_score = score
			best = id
	return best


## The level of the nearest shut lock he holds the key of and has not stood at with it, else -1.
func _door_of_his_key() -> int:
	var best := -1
	for lk: Dictionary in (plan.get("mission", {}) as Dictionary).get("locks", []):
		var lv := int(lk.get("level", -1))
		if lv < 0 or lv == level or String(lk.get("kind", "")) != "key" or save.is_lock_open(site_id, String(lk.id)) or not save.has_key(pslot, site_id, String(lk.id)):
			continue
		if mem.has(lv) and int((mem[lv] as Dictionary).get("seen_all_at", -1)) == _opened_count():
			continue
		if best < 0 or absi(lv - level) < absi(best - level):
			best = lv
	return best


## A level is worth going to when it has work left, or a level with work left lies beyond it (by the plan's links).
func _worth(lv: int) -> bool:
	var seen := {level: true}
	var q: Array = [lv]
	while not q.is_empty():
		var x := int(q.pop_front())
		if seen.has(x):
			continue
		seen[x] = true
		if _work_left(x):
			return true
		for l: Dictionary in plan.get("links", []):
			if bool(l.get("shortcut", false)) and int(l.from_level) != x:
				continue                          # (a rope let down from the roof is no way up: he went to and fro below it)
			if int(l.from_level) == x and int(l.to_level) >= 0:
				q.append(int(l.to_level))
			elif int(l.to_level) == x and int(l.from_level) >= 0:
				q.append(int(l.from_level))
	return false


func _work_left(lv: int) -> bool:
	if not mem.has(lv):
		return true
	var st := save.site_state(site_id)
	for pk: Dictionary in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		if int(pk.get("level", -1)) == lv and String(pk.get("role", "")) != "wander" and not (st.packs_slain as Array).has(SiteDungeonSave.pack_key(pk)):
			return true
	var m: Dictionary = mem[lv]
	for pid: String in _refused_puzzles:           # one he could not do then, and has learnt more since
		if int(SiteLive.puzzle_of(plan, pid).get("level", -1)) == lv and not save.is_puzzle_solved(site_id, pid) and int(_refused_puzzles[pid]) != _learnt():
			return true
	if int(m.get("seen_all_at", -1)) == int(_opened_count()):
		return false
	return true


## What he has got done here so far: a thing refused once is worth another try when this has moved.
func _progress() -> int:
	return _opened_count() + int(out.puzzles_solved) + int(out.puzzles_forced) + int(out.puzzles_skipped)


## Rooms seen and things worked: more of it, and a puzzle he could not do is worth another look.
func _learnt() -> int:
	return _things_done + int(out.rooms_seen)


func _opened_count() -> int:
	var st := save.site_state(site_id)
	return (st.locks_opened as Array).size() + (st.secrets_opened as Array).size() + (st.oneways_opened as Array).size() + \
		(save.slot_state(pslot, site_id).get("keys_taken", []) as Array).size()


func _take_link(id: String) -> void:
	_hops += 1
	(mem[level] as Dictionary)["seen_all_at"] = _opened_count()
	var built: Dictionary = sd.state(slot).built
	var fl := _flood_from(_key_of(hero.global_position))
	var goal := _near_key(built.link_points[id] as Vector3i, fl)
	_walk_path(_path_to(fl, goal))
	if hero.is_down():
		return
	var tg := sd.link_target(slot, id)
	_wait_as("use", float(pace.get("use_s", 2.0)))
	_enter_level(int(tg.level), id)


# ------------------------------------------------------------------ walking

func _walk_path(path: Array) -> void:
	var step_m := float(pace.get("walk_tick_m", 0.6))
	var mps := float(pace.get("walk_mps", 2.6)) * _pace_k
	var acc := 0.0
	var last := hero.global_position
	var epoch := _epoch
	for k: Vector3i in path:
		if epoch != _epoch or not _nodes.has(k):
			return                                # he fell, went back up or a door opened: the way is planned again
		var w := _world_of(_nodes[k])
		var d := w.distance_to(last)
		var to := w - last
		if Vector2(to.x, to.z).length() > 0.05:
			hero.face_yaw = atan2(to.x, to.z)
			hero.rotation.y = hero.face_yaw
		hero.global_position = w
		last = w
		acc += d
		_enter_room(String(_room_of.get(k, "")))
		_trap_check()
		if acc >= step_m:
			_tick(acc / mps)
			acc = 0.0
			if _foes_awake():
				_fight()
				if hero.is_down():
					return
	if acc > 0.0:
		_tick(acc / mps)
	if _foes_awake():
		_fight()


## A plate underfoot that he did not see springs (LivingValley.site_dungeon_trap_tick's rule: over the bus, then its
## hurt, never the last breath).
func _trap_check() -> void:
	var tr := sd.trap_underfoot(slot, hero.global_position)
	if tr.is_empty():
		return
	var r := sd.use_point(slot, String(tr.id), pslot)
	if not bool(r.ok):
		return
	out.traps_sprung = int(out.traps_sprung) + 1
	var row: Array = LivingValley.SITE_TRAPS.get(String(tr.trap), LivingValley.SITE_TRAPS["dart_wall"])
	if float(row[0]) > 0.0:
		hero.vitals.hp = maxf(1.0, hero.vitals.hp - float(row[0]))


## Waits `sec` (the world goes on). A foe coming on is fought, unless `fight_ok` is false (catching breath after a
## fight: the wait just ends and the next decision meets it, so fights never nest).
func _wait(sec: float, fight_ok := true) -> void:
	var dt := 0.25
	var n := int(ceil(sec / dt))
	for _i in n:
		_tick(dt)
		if _foes_awake():
			if fight_ok:
				_fight()
			return


# ------------------------------------------------------------------ fighting

func _foes() -> Array:
	var b := _best()
	if b == null:
		return []
	var outr: Array = []
	for row: Dictionary in b.get_lock_on_candidates(pslot, false):
		if not bool(row.get("valid", false)) and not bool(row.get("lurking", false)):
			continue
		if not bool(row.get("aggro", false)) and String(row.id) != _force_id:
			continue
		if (row.pos as Vector3).distance_to(hero.global_position) > LEASH_M:
			continue
		if _ignored.has(String(row.id)) or ((row.feet as Vector3).distance_to(hero.global_position) > 2.5 and not _can_reach(row.feet as Vector3)):
			continue                              # behind a shut door, across a chasm: it cannot come, he cannot go
		outr.append(row)
	return outr


## True when the floor at `w` is on the flood he walks (its grid node or one beside it).
func _can_reach(w: Vector3) -> bool:
	if _deep() != null:
		return true
	var c := sd.world_cell(slot, w)
	var k := Vector3i(floori(c.x) / CO, floori(c.y) / CY, floori(c.z) / CO)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for dy in range(-1, 2):
				if _nodes.has(k + Vector3i(dx, dy, dz)):
					return true
	return false


func _foes_awake() -> bool:
	return not _foes().is_empty()


func _fight() -> void:
	var was := _doing
	_doing = "fight"
	var first: Dictionary = out.first_fight
	if first.is_empty():                          # what the first of them cost him, for the reading at the mouth to be judged by
		first.merge({who = _foes().map(func(f: Dictionary) -> String: return String(f.get("species", f.get("name", "")))), from = t, share = _frac(), room = _cur_room, lost = 0.0, s = 0.0, fell = false})
		_first_on = true
	_fight_on()
	if _first_on:
		_first_on = false
		first.s = t - float(first.from)
		var with := boss_live()
		first["boss"] = with != null and with.engaged
		first.fell = hero.is_down() or int(out.deaths) > 0
		if float(first.s) < 1.0 and is_zero_approx(float(first.lost)) and not bool(first.fell):
			first.clear()                         # one who only showed himself: the first fight is still to come
	_doing = was


func _fight_on() -> void:
	var dt := float(pace.get("fight_dt", 0.05))
	var cap := t + float(pace.get("fight_cap_s", 240.0))
	var wcfg: Dictionary = cfg.get("weapon", {})
	var reach := float(CombatProfiles.resolve(_arch(), String(wcfg.get("profile", "tp"))).get("reach_m", 1.6))
	var pw := CombatRules.parry_window(hero.family, hero.stance)
	_last_exchange = t
	_own_blow = t
	var verbose := OS.get_environment("REALM_BOTS_VERBOSE") == "1"
	var n_it := 0
	while t < cap:
		n_it += 1
		if verbose and n_it % 200 == 0:
			print("    fight t=%.1f hp=%.0f foes=%d blocking=%s fsm=%d" % [t, hero.hp, _foes().size(), str(_blocking), hero.fsm.state])
		if hero.is_down():
			return
		if t - _last_exchange > 25.0:
			for row: Dictionary in _foes():
				_ignored[String(row.id)] = true   # nobody has touched anybody for a long while: he lets them be
			break
		var foes := _foes()
		if foes.is_empty():
			break
		# the nearest standing foe
		var tgt: Dictionary = {}
		var td := INF
		for row: Dictionary in foes:
			var d := Vector2((row.feet as Vector3).x - hero.global_position.x, (row.feet as Vector3).z - hero.global_position.z).length()
			if bool(row.get("valid", false)) and d < td:
				td = d
				tgt = row
		if tgt.is_empty():
			break                                 # only a lurker above: he walks on, it drops when it will
		if _turn_from_gaze():
			_tick(dt)
			continue
		if _hides(dt):                                # from a fire no guard and no roll will do for
			_tick(dt)
			continue
		var incoming := _incoming(foes, pw)
		if bool(skill.get("guard_up", false)) and td < 3.5 and _stands_behind_his_guard(incoming, foes, tgt):
			_tick(dt)
			_land_swing()
			continue
		if _threat_s > 0.35 and _burning_underfoot() and _boss_moves(dt):
			if _blocking:                             # nobody stands in fire to hold a guard
				hero.command(&"block", {"on": false, "dir": &""})
				_blocking = false
			_tick(dt)
			continue
		if incoming != "":
			for row: Dictionary in foes:              # he turns to the one whose blow is coming
				if String(row.id) == incoming:
					var at := (row.feet as Vector3) - hero.global_position
					if Vector2(at.x, at.z).length() > 0.05:
						hero.face_yaw = atan2(at.x, at.z)
						hero.rotation.y = hero.face_yaw
			_defend(incoming)
		elif _blocking:
			hero.command(&"block", {"on": false, "dir": &""})
			_blocking = false
		if incoming == "" and not _blocking and _boss_moves(dt):
			_last_exchange = maxf(_last_exchange, t - 20.0)
			_tick(dt)
			continue
		if incoming == "" and not _blocking:
			if _frac() < float(skill.get("drink_at", 0.0)) and _has_drink():
				if not bool(skill.get("drinks_with_room", false)) or _room_to_drink(foes) or t > _wants_drink + 4.0:
					_wants_drink = INF
					_drink()
					continue
				_wants_drink = minf(_wants_drink, t)          # he gives ground until there is room for it, and strikes nobody meanwhile
				var back := (hero.global_position - (tgt.feet as Vector3)) * Vector3(1, 0, 1)
				if back.length() > 0.05:
					_step_straight(hero.global_position + back.normalized() * 2.0, float(pace.get("walk_mps", 2.6)) * 1.3 * dt)
				_tick(dt)
				_land_swing()
				continue
			if _frac() < float(skill.get("retreat_at", 0.0)) and _supplies_left() == 0:
				_go_back_up("retreat")
				return
			if true:
				var f := tgt.feet as Vector3
				var to := f - hero.global_position
				if Vector2(to.x, to.z).length() > 0.05:
					hero.face_yaw = atan2(to.x, to.z)
					hero.rotation.y = hero.face_yaw
				var want := reach + float(tgt.get("radius", 0.4)) * 0.5
				if _walled(f):
					if not _step_clear(f, float(pace.get("walk_mps", 2.6)) * 1.6 * dt) and td > 3.5:
						_ignored[String(tgt.id)] = true
				elif td > want:
					if not _close_in(f, minf(td - want * 0.8, float(pace.get("walk_mps", 2.6)) * 1.6 * dt)) and td > 3.5:
						_ignored[String(tgt.id)] = true   # no way to it from here
				elif _opening(foes, tgt):
					_swing()
		_tick(dt)
		_land_swing()
	if _blocking:
		hero.command(&"block", {"on": false, "dir": &""})
		_blocking = false
	if not hero.is_down():
		_after_fight()


## The id of a foe whose shown wind-up is aimed at him and lands soon, "" when none (only what the HUD shows).
func _incoming(foes: Array, pw: float) -> String:
	var soonest := ""
	var left_min := INF
	_threat_s = INF
	for row: Dictionary in foes:
		if not DungeonBestiary.telegraph_shown(row) or int(row.get("target_slot", pslot)) != pslot:
			continue
		var id := String(row.id)
		var left := float(row.windup_sec) * (1.0 - float(row.windup_frac))
		if int(row.get("tolls", 0)) > 0 and not bool(skill.get("counts", true)):      # he hears no count, and waits as long as such a blow has always taken
			left = float(skill.get("expects_s", 1.35)) - float(row.windup_sec) * float(row.windup_frac)
			if left < 0.0:
				continue
		var turned: bool = _answer.has(id) and bool((_answer[id] as Dictionary).get("heavy", false)) != bool(row.get("heavy", false))
		if turned:
			_answer.erase(id)                      # the stroke has turned into another: he reads it anew, or does not
		if not _answer.has(id):
			var luck := R.f()                          # one throw a blow; whether it is enough depends on how long the blow is shown (reads)
			var how := "block"
			var x := R.f()
			if x < float(skill.get("parry_share", 0.0)):
				how = "parry"
			elif x < float(skill.get("parry_share", 0.0)) + float(skill.get("dodge_share", 0.0)):
				how = "dodge"
			if bool(row.get("heavy", false)) and skill.get("heeds_colour", true):
				how = "dodge"                          # shown in the colour no guard holds
			var jit := (R.f() * 2.0 - 1.0) * float(skill.get("react_jitter_s", 0.1))
			_answer[id] = {luck = luck, read = false, how = how, jit = jit, heavy = bool(row.get("heavy", false)), first = t if turned else t - float(row.windup_sec) * float(row.windup_frac), breath = roundi(hero.vitals.stamina), busy = hero.fsm.is_busy()}
		var a: Dictionary = _answer[id]
		a.read = float(a.luck) < reads(float(skill.get("read_tell", 0.5)), t + left - float(a.first), cfg)
		if not bool(a.read) or t < float(a.first) + float((cfg.get("reading", {}) as Dictionary).get("see_s", 0.25)) + float((cfg.get("reading", {}) as Dictionary).get("act_s", 0.25)):
			continue
		_threat_s = minf(_threat_s, left)
		var dt := float(pace.get("fight_dt", 0.05))
		var lead := pw * 0.6 + dt if String(a.how) == "parry" else (0.2 + dt if String(a.how) == "dodge" else 0.45)
		if left <= lead + float(a.jit) and left < left_min:
			left_min = left
			soonest = id
	return soonest


## The chance to read a blow that is shown `shown_s` seconds: nothing in the time it takes to see it at all, `skill_p` (the
## skill's read_tell) at bots.json reading.at_s, and from there on as if he had that many more looks at it.
static func reads(skill_p: float, shown_s: float, c: Dictionary) -> float:
	var q: Dictionary = c.get("reading", {})
	var see := float(q.get("see_s", 0.25))
	return 1.0 - pow(1.0 - clampf(skill_p, 0.0, 1.0), maxf(0.0, shown_s - see) / (float(q.get("at_s", 0.7)) - see))


## One who only guards (skill `guard_up`): his guard is up whenever he is not striking or rolling, and no sign tells him when to raise
## it. It costs him what any guard costs, and it can be broken. False: he strikes now, or rolls from what no guard holds.
func _stands_behind_his_guard(incoming: String, foes: Array, tgt: Dictionary) -> bool:
	if incoming != "" and String((_answer.get(incoming, {}) as Dictionary).get("how", "block")) != "block" or incoming == "" and _opening(foes, tgt) \
			or _frac() < float(skill.get("drink_at", 0.0)) and _has_drink() and incoming == "":
		if _blocking:
			hero.command(&"block", {"on": false, "dir": &""})
			_blocking = false
		return false
	if hero.fsm.state != ActionFSM.State.BLOCK:
		hero.command(&"block", {"on": true, "dir": &""})
	_blocking = hero.fsm.state == ActionFSM.State.BLOCK
	var to := (tgt.feet as Vector3) - hero.global_position
	if Vector2(to.x, to.z).length() > 0.05:
		hero.face_yaw = atan2(to.x, to.z)
		hero.rotation.y = hero.face_yaw
	return true


func _defend(id: String) -> void:
	var a: Dictionary = _answer.get(id, {})
	if String(a.get("how", "block")) == "dodge" and not _blocking:
		var back := -Vector3(sin(hero.face_yaw), 0.0, cos(hero.face_yaw))
		var from := _best().find(id) if _best() != null else {}
		if float(from.get("blow_cone_deg", 0.0)) > 0.0 and float(from.blow_cone_deg) < 90.0:      # it comes down on a line: aside, not back along it
			back = back.rotated(Vector3.UP, PI / 2.0 if R.f() < 0.5 else -PI / 2.0)
		if bool(skill.get("one_press", false)):       # as a hand does it: the key once, by the player's own command, and he trusts to it
			if not bool(a.get("pressed", false)):
				a["pressed"] = true
				hero.command(&"dodge", {"dir": back})
			return
		if hero.dodge(back):
			_answer.erase(id)
			return
	if not _blocking:
		hero.command(&"block", {"on": true, "dir": &""})
		_blocking = hero.fsm.state == ActionFSM.State.BLOCK


## May he start a blow now? One who fights by answering (skill `patient`) strikes a foe that reels or recovers from its
## own blow, and otherwise only when nobody near has wound up for a while; the rest strike whenever they can.
func _opening(foes: Array, tgt: Dictionary) -> bool:
	if bool(skill.get("keeps_a_roll", false)) and hero.vitals.stamina < 2.0 * float(CombatData.dodge().get("stamina", 18.0)):
		return false                              # a blow costs about what a roll does: after it there is one left
	if not bool(skill.get("patient", false)):
		return true
	for row: Dictionary in foes:
		if DungeonBestiary.telegraph_shown(row) and int(row.get("target_slot", pslot)) == pslot:
			_last_tell = t
	if hero.vitals.stamina < hero.vitals.max_stamina * float(skill.get("keep_breath", 0.0)):
		return false                              # what is left is for the next guard or roll
	if t - _own_blow > ONLY_PARRIES_S:
		return true                               # two who strike by turns leave no pause (the grey lady's ghosts: 300 parries, 400 s): he strikes between
	if _last_tell == t:
		return false                              # somebody's blow is coming: he waits for it
	if t < _open_until or String(tgt.get("state", "")) in ["staggered", "recover"]:
		return true
	return t - _last_tell > 1.6 or t - _last_exchange > 6.0     # long enough at a stand-off: he takes the first step


const ONLY_PARRIES_S := 8.0
var _own_blow := 0.0                     # when a blow of his own last landed

func _swing() -> void:
	if hero.fsm.is_busy() or t < _swing_ready_at or t < _breathes_until or _blocking or _threat_s < (0.4 if t - _own_blow > ONLY_PARRIES_S else 0.75):
		return                                    # a tell he has read is up: he does not start a blow into it
	hero.command(&"attack_press", {"dir": &"auto"})
	hero.command(&"attack_release", {})
	_swing_ready_at = t + float(skill.get("swing_gap_s", 0.3))
	var B: Array = skill.get("breath_s", [])      # [blows from, to, pause from, to]: nobody strikes on and on
	if B.size() == 4:
		_blows_left -= 1
		if _blows_left <= 0:
			if _blows_left == 0:
				_breathes_until = t + float(B[2]) + R.f() * (float(B[3]) - float(B[2]))
			_blows_left = int(B[0]) + int(R.f() * (float(B[1]) - float(B[0]) + 0.99))


var _blows_left := 0
var _breathes_until := -1.0



## The blow lands on the tick his swing turns ACTIVE (DungeonFight.perform_swing: reach, arc, walls, profiles).
func _land_swing() -> void:
	if hero.fsm.state == ActionFSM.State.ACTIVE and hero.fsm.swing_id != _last_swing:
		_last_swing = hero.fsm.swing_id
		var hr := fight.perform_swing(pslot, hero.fsm.heavy)
		out.swings = int(out.swings) + 1
		if bool(hr.get("hit", false)):
			out.swing_hits = int(out.swing_hits) + 1
			_last_exchange = t
			_own_blow = t


## A corner stands between him and `f`: no blow passes either way (DungeonBestiary.wall_between).
func _walled(f: Vector3) -> bool:
	var b := _best()
	return b != null and f.distance_to(hero.global_position) < 4.0 and b.wall_between(b.world_to_cell(hero.global_position), b.world_to_cell(f))


## Round the corner: to the nearest place of the grid beside the foe that no wall parts from it, else (it stands in a
## nook) to the nearest open place a few steps off, where it will come out to him.
func _step_clear(f: Vector3, by: float) -> bool:
	var b := _best()
	var fc := b.world_to_cell(f)
	# he keeps to the place he chose until he stands there, or the foe has moved behind something else
	if not _clear_goal.is_finite() or hero.global_position.distance_to(_clear_goal) < 0.05 or not _open_line(b, _clear_goal, fc):
		_clear_goal = Vector3.INF
		var k0 := _key_of(f)
		for reach: Array in [[4, 0.6, 2.2], [14, 1.5, 3.5]]:
			var bd := INF
			var n := int(reach[0])
			for dx in range(-n, n + 1):
				for dz in range(-n, n + 1):
					for dy in range(-1, 2):
						var k := k0 + Vector3i(dx, dy, dz)
						if not _nodes.has(k):
							continue
						var w := _world_of(_nodes[k])
						var d := w.distance_to(hero.global_position)
						var df := w.distance_to(f)
						if d < bd and d > 0.2 and df > float(reach[1]) and df < float(reach[2]) and _open_line(b, w, fc):
							bd = d
							_clear_goal = w
			if _clear_goal.is_finite():
				break
	if not _clear_goal.is_finite():
		return false
	hero.global_position = hero.global_position.move_toward(_clear_goal, by)
	return true


## A clear line from about `w` (a hand's breadth to either side too) to the foe's cell.
static func _open_line(b: DungeonBestiary, w: Vector3, fc: Vector3) -> bool:
	for off: Vector3 in [Vector3.ZERO, Vector3(0.15, 0.0, 0.0), Vector3(-0.15, 0.0, 0.0), Vector3(0.0, 0.0, 0.15), Vector3(0.0, 0.0, -0.15)]:
		if b.wall_between(b.world_to_cell(w + off), fc):
			return false
	return true


## No way over the coarse grid, but the foe is at hand (on a step, by a pillar): straight at it over whatever floor the
## dwellers themselves may stand on. False when it is far, or the floor ends.
func _step_straight(f: Vector3, by: float) -> bool:
	var b := _best()
	var to := Vector3(f.x - hero.global_position.x, 0.0, f.z - hero.global_position.z)
	if b == null or to.length() > 3.5 or to.length() < 0.05:
		return false
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var c := b.world_to_cell(hero.global_position + to.normalized().rotated(Vector3.UP, turn) * minf(by, to.length()))
		var st := b._stand_at(c)
		if st.x >= 0:
			hero.global_position = b.cell_to_world(Vector3(c.x, float(st.y), c.z))
			return true
	return false


## The queen's hall when nobody stands on its floor any more (LordSluice), else null.
func _deep() -> LordSluice:
	var bl := boss_live()
	var ev := bl.event as LordSluice if bl != null else null
	return ev if ev != null and ev.tide != null and not bl.finished and bool(bl.fight.phase_row().get("quays", false)) else null


## Straight over the water, slower than on foot, and up on whatever quay lies there.
func _swims(f: Vector3, by: float) -> bool:
	var ev := _deep()
	var b := _best()
	var to := Vector3(f.x - hero.global_position.x, 0.0, f.z - hero.global_position.z)
	by *= 1.0 if ev.tide.y < 0.8 else 0.55
	var at := b.world_to_cell(hero.global_position + to.normalized() * minf(by, to.length()))
	at.y = ev.pieces._floor + (16.0 if ev._quay_under(at) != "" else maxf(0.0, ev.tide.y / DungeonBestiary.S - 14.0))
	hero.global_position = b.cell_to_world(at)
	return true


## He goes for the foe at `f` by the walkable way (a path over the grid, refreshed twice a second), `by` metres this
## tick. False when there is no way to it (then it is let be until something opens).
func _close_in(f: Vector3, by: float) -> bool:
	if by <= 0.0:
		return true
	if _deep() != null:
		return _swims(f, by)
	var goal := _key_of(f)
	if goal != _chase_goal or t > _chase_at + 0.5 or _chase.is_empty():
		var here := _key_of(hero.global_position)
		var fl := _flood_from(here, goal)
		_chase = _path_to(fl, goal) if (fl.dist as Dictionary).has(goal) else []
		_chase_goal = goal
		_chase_at = t
		if _chase.is_empty() and here != goal:
			return _step_straight(f, by)
	var left := by
	while left > 0.0 and not _chase.is_empty():
		var k: Vector3i = _chase[0]
		var p := _world_of(_nodes[k])
		var d := p.distance_to(hero.global_position)
		if d > left:
			hero.global_position = hero.global_position.lerp(p, left / d)
			break
		hero.global_position = p
		left -= d
		_chase.pop_front()
		_enter_room(String(_room_of.get(k, "")))
	return true


## The most any one thing he knows of heals (the draught he keeps for a fight).
func _strongest_heal() -> float:
	var m := 0.0
	for id: String in item_heal.keys():
		m = maxf(m, float(item_heal[id]))
	return m


func _supplies_left() -> int:
	var n := 0
	for id: String in kit.keys():
		if item_heal.has(id):
			n += int(kit[id])
	return n


## Drinks the strongest healing thing he carries (a draught), else binds; true when something was used.
var _wants_drink := INF                  # since when he has been looking for room to drink

func _has_drink() -> bool:
	return kit.keys().any(func(id: String) -> bool: return int(kit[id]) > 0 and item_heal.has(id))


## Nobody's blow is on its way to him, and whoever stands near has just struck, reels, or is some steps off.
func _room_to_drink(foes: Array) -> bool:
	for row: Dictionary in foes:
		if DungeonBestiary.telegraph_shown(row) and int(row.get("target_slot", pslot)) == pslot:
			return false
		var d := ((row.feet as Vector3) - hero.global_position) * Vector3(1, 0, 1)
		if d.length() < 3.0 and not String(row.get("state", "")) in ["staggered", "recover"]:
			return false
	return true


func _drink() -> bool:
	var best := ""
	for id: String in kit.keys():
		if int(kit[id]) > 0 and item_heal.has(id) and (best == "" or float(item_heal[id]) > float(item_heal[best])):
			best = id
	if best == "":
		return false
	_use_item(best, float(pace.get("drink_s", 1.5)))
	return true


func _use_item(id: String, sec: float) -> void:
	var was := _doing
	_doing = "mend"
	_use_it(id, sec)
	_doing = was


func _use_it(id: String, sec: float) -> void:
	kit[id] = int(kit[id]) - 1
	out.supplies_used = int(out.supplies_used) + 1
	var n := int(ceil(sec / float(pace.get("fight_dt", 0.05))))
	for _i in n:
		_tick(float(pace.get("fight_dt", 0.05)))
		if hero.is_down():
			return
	hero.vitals.hp = minf(hero.vitals.max_hp, hero.vitals.hp + float(item_heal.get(id, 0.0)))


## After a fight: bind wounds below `bind_at` with the weakest thing that heals (bandages before a draught).
func _after_fight() -> void:
	_answer.clear()
	while _frac() < float(skill.get("bind_at", 0.0)):
		var best := ""
		for id: String in kit.keys():
			if int(kit[id]) > 0 and item_heal.has(id) and (best == "" or float(item_heal[id]) < float(item_heal[best])):
				best = id
		if best == "" or (float(item_heal[best]) >= _strongest_heal() and _frac() > float(skill.get("drink_at", 0.0)) + 0.15):
			break
		_use_item(best, float(pace.get("bind_s", 2.0)))
	if bool(skill.get("breath", false)):
		_doing = "wait"
		_wait(float(pace.get("breath_s", 4.0)), false)


## He fell: the dwellers carried the day. The valley's defeat sets him down outside the mouth (the delve setting's
## fall story, when there is one: its hours and health); the place keeps what was done in it.
func _fallen() -> void:
	out.deaths = int(out.deaths) + 1
	var b := _best()
	var by: Array = _foes().map(func(f: Dictionary) -> String:
		var ai: MonsterAI = b.find(String(f.get("id", ""))).get("ai") if b != null else null
		return "%s:%d%%" % [String(f.get("species", f.get("name", ""))), roundi(100.0 * ai.hp / maxf(ai.max_hp, 1.0)) if ai != null else -1])
	var bl := boss_live()
	(out.get_or_add("falls", []) as Array).append({level = level, room = _cur_room, by = by, lord = bl != null and is_instance_valid(bl) and bl.engaged and not bl.finished, at_s = roundi(t), kit = kit.duplicate(), blows = _last_blows.duplicate(), before = _lord_from.duplicate(true), lord_blows = _lord_blows.duplicate(true)})
	_lord_from = {}
	if _last_down_untold:
		out.untold_deaths = int(out.untold_deaths) + 1
	_last_down_untold = false
	DelveRecord.apply(save, pslot, site_id, "delve_fall", {outcome = "found_by_passerby"})
	_go_back_up("fall")


func _go_back_up(why: String) -> void:
	var hp := float(pace.get("come_back_hp", 0.4))
	var hours := 8.0
	if why == "fall":
		var wake: Dictionary = (((cfg.get("_settings_doc", {}) as Dictionary).get("defeat", {}) as Dictionary).get("wake", {}) as Dictionary).get("found_by_passerby", {})
		if not wake.is_empty():
			hours = float(wake.get("hours", 6))
			hp = float(wake.get("hp", hp))         # as the game wakes him (DelveDefeat)
		if bool(skill.get("mends_after_a_fall", false)):       # he sleeps it off in the town and buys what he had, before he goes down again
			hours += 8.0
			hp = 1.0
			for id: String in (cfg.get("kit", {}) as Dictionary).keys():
				kit[id] = maxi(int(kit.get(id, 0)), int(cfg.kit[id]))
	else:
		out.retreats = int(out.retreats) + 1
		hp = 1.0                              # a night at the inn, then back, with what the town sells bought again
		if bool(pace.get("restock", false)):
			for id: String in (cfg.get("kit", {}) as Dictionary).keys():
				kit[id] = maxi(int(kit.get(id, 0)), int(cfg.kit[id]))
			out["restocked"] = int(out.get("restocked", 0)) + 1
	out.downtime_h = float(out.downtime_h) + hours
	t += float(pace.get("return_down_s_per_level", 45.0)) * float(level)
	_spent["walk"] = float(_spent.get("walk", 0.0)) + float(pace.get("return_down_s_per_level", 45.0)) * float(level)
	_blocking = false
	_answer.clear()
	sd.unmount(slot)                          # hours have gone by (DelveLive.after_fall): all are back at their places
	world.mount(slot, 0)
	level = 0
	_hook_best()
	_dirty = true
	_epoch += 1
	hero.revive(sd.entry_world(slot), 0.0)
	hero.vitals.hp = hero.vitals.max_hp * hp
	_dirty = true
	_refresh()
	_cur_room = ""
	_enter_room(sd.room_at(slot, hero.global_position))
	if why == "fall":
		var last: Dictionary = (out.falls as Array).back()
		last["up_s"] = t
		last["up_hp"] = snappedf(hero.vitals.hp / hero.vitals.max_hp, 0.01)


## What was left when he found nothing more to do (for BOTS.md): packs standing, rooms not seen, shut ways, points.
func _why_stuck() -> void:
	var st := save.site_state(site_id)
	var notes: Array = out.notes
	for pk: Dictionary in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		if String(pk.get("role", "")) != "wander" and not (st.packs_slain as Array).has(SiteDungeonSave.pack_key(pk)):
			notes.append("pack standing: %s (%s)" % [SiteDungeonSave.pack_key(pk), String(pk.get("role", ""))])
	for lv: Variant in mem.keys():
		var L: Dictionary = plan.levels[int(lv)]
		for rid: String in (L.rooms as Dictionary).keys():
			if not ((mem[lv] as Dictionary).visited as Dictionary).has(rid):
				notes.append("not seen: L%d %s (%s)%s" % [int(lv), rid, String((L.rooms[rid] as Dictionary).get("role", "")),
					" peeked" if ((mem[lv] as Dictionary).peeked as Dictionary).has(rid) else ""])
	var b := _best()
	if b != null:
		for row: Dictionary in b.get_lock_on_candidates(pslot, false):
			if bool(row.get("fallen", false)):
				continue
			notes.append("standing here: %s %s valid=%s aggro=%s lurking=%s reach=%s ignored=%s room=%s %.1f m" % [String(row.id), String(row.kind),
				str(row.get("valid", false)), str(row.get("aggro", false)), str(row.get("lurking", false)), str(_can_reach(row.feet as Vector3)),
				str(_ignored.has(String(row.id))), sd.room_at(slot, row.feet as Vector3), (row.pos as Vector3).distance_to(hero.global_position)])
	for lk: Dictionary in (plan.get("mission", {}) as Dictionary).get("locks", []):
		notes.append("lock %s kind=%s open=%s key=%s" % [String(lk.id), String(lk.get("kind", "")), str(save.is_lock_open(site_id, String(lk.id))),
			str(save.has_key(pslot, site_id, String(lk.id)))])
	notes.append("levels seen %s; reached points %s" % [str(mem.keys()), str(_walk.get("reached_points", []))])
	notes.append("at level %d: grid rooms %s; peeked %s; reached links %s; links %s" % [level, str(_room_cells.keys()),
		str(((mem[level] as Dictionary).peeked as Dictionary).keys()), str(_walk.get("reached_links", [])),
		str(((sd.state(slot).built as Dictionary).get("link_points", {}) as Dictionary).keys().map(func(id: String) -> String: return "%s->%s" % [id, str(sd.link_target(slot, id))]))])
	notes.append("plan links %s" % str((plan.get("links", []) as Array).map(func(l: Dictionary) -> String: return "%s:%d->%d %s" % [String(l.id), int(l.from_level), int(l.to_level), String(l.kind)])))
	if mem.size() < (plan.levels as Array).size():
		notes.append("levels never reached: %d of %d" % [(plan.levels as Array).size() - mem.size(), (plan.levels as Array).size()])


func _finish() -> void:
	var st := save.site_state(site_id)
	out.cleared = int(st.get("cleared", 0)) == 1
	out.boss_slain = int(st.get("boss_slain", 0)) == 1
	out.minutes = snappedf(t / 60.0, 0.1)
	out.purse_cp = session.purse.coin(pslot) - _purse0 if session.purse != null else 0
	for k: String in ["walk", "fight", "solve", "use", "look", "mend", "wait"]:
		(out.spent as Dictionary)[k] = roundi(float(_spent.get(k, 0.0)))
	out.loot_found = (save.slot_state(pslot, site_id).get("rewards_taken", []) as Array).size()   # chests and what puzzles gave
	out.unexplained_hp = snappedf(float(out.unexplained_hp), 0.1)
