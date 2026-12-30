extends SceneTree
## Combat, row 7: the balance table over all arms and all foes, from fights. Every melee arm of weapons.json (and three
## with a shield) against every species of species.json, one against one in a plain room below ground: the same player
## (SKILL: he reads four tells in five and answers them by guard, parry or roll, strikes when there is an opening, drinks
## nothing), fit for the foe's own tier (bots.json `fit`), the steel the same. The arm's own reach, arc, pace, stamina,
## poise and damage type do the rest: DungeonFight strikes, RigActor.receive_hit takes.
## What it does not say: nothing of bows, spells and thrown arms, of blows from behind (a dagger's trade), of groups (a
## sweep's trade), nor of a person's hands.
##   M|  one line a foe: every arm as seconds/health left in percent, or L<health the foe has left> for a lost fight
##   F|  one line a foe: tier, fights won, the middle won fight, the three best and the three worst arms
##   A|  one line an arm: fights won by tier of the foe, its pace beside the middle arm's (1.00), health left, best against
## --only=<species,...>  --arms=<weapon id,...>  --part=1/4 (every fourth foe, from the first)  --runs=N (default 1)
## godot --headless --path game --script res://world/dungeons/db/tests/measure_arms_and_foes.gd

const Duels := preload("res://world/dungeons/db/tests/test_db_boss_duels.gd")
const SHIELDED: Array[String] = ["wpn.blade.arming+shd.heater", "wpn.blade.curved+shd.buckler", "wpn.blunt.mace+shd.heater"]
const SKILL := {"read_tell": 0.8, "parry_share": 0.3, "choose_weapon": 0.0, "dodge_share": 0.3, "react_jitter_s": 0.1, "drink_at": 0.0,
	"bind_at": 0.0, "breath": false, "retreat_at": 0.0, "swing_gap_s": 0.25, "patient": true, "keep_breath": 0.3}
const CAP_S := 120.0
const APART_M := 4.0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _arg(n: String, d := "") -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.substr(n.length() + 3)
	return d


## A plan with one body of `species` in one room and nobody else.
static func plan_with(base: Dictionary, species: String, tier: int) -> Dictionary:
	var p := base.duplicate(true)
	p.tier = tier
	p.site_id = "arms_%s" % species
	var pk := DbBossBook.boss_pack(p)
	pk.role = "guard"
	pk.species = species
	pk.count = [1, 1]
	pk.erase("escort")
	pk.erase("live_species")
	(p.occupants as Dictionary).packs = [pk]
	return p


## One fight: {won, s, left (his health, 0 to 1), foe (its health, 0 to 1), why}.
static func fight(world: DelveBotWorld, plan: Dictionary, prep: Dictionary, arm: String, cfg: Dictionary, seed_v: int) -> Dictionary:
	var out := {won = false, s = 0.0, left = 0.0, foe = 1.0, why = "", hits = 0}
	plan = plan.duplicate(true)
	plan.site_id = "%s_%s_%d" % [plan.site_id, arm, seed_v]      # a site remembers its slain: each fight has its own
	world.set_sites([{site_id = plan.site_id, plan = plan, slot = Duels.SLOT}])
	var bot := DelveBot.new(world, String(plan.site_id), "arms", cfg, {}, seed_v)
	bot._spawn_hero()
	var id := arm.get_slice("+", 0)
	bot.loadout.equip_slot(1, id, String((cfg.get("weapon", {}) as Dictionary).get("tier", "steel")), arm.get_slice("+", 1) if arm.contains("+") else "")
	bot.loadout.select_slot(1)
	var fam := SceneGear.family_of(bot.loadout)
	if fam != &"":
		bot.hero.family = fam
		bot.hero.fsm.family = fam
	CombatProfiles.bind(bot.hero.fsm, CombatProfiles.held_key(bot._arch(), id), &"tp")
	var pr := prep.duplicate()
	for k: String in ["roster", "best_pre", "occupants", "pack_bodies"]:
		if pr.get(k) is Array or pr.get(k) is Dictionary:
			pr[k] = pr[k].duplicate(true)
	var lv := int(((plan.occupants as Dictionary).packs[0] as Dictionary).get("level", 0))
	world.site_dungeons._pending[Duels.SLOT] = {lv: {level = lv, plan = plan, task = -1, out = [pr], slain = [], steps = null, ctx = {}, ready = false}}
	if world.mount(Duels.SLOT, lv) == null or bot._best() == null or bot._best().occupants.is_empty():
		out.why = "no body"
		bot._teardown()
		return out
	bot.level = lv
	bot.doors_open = true
	bot.mem[lv] = {visited = {}, peeked = {}, used = {}, searched = {}, spotted = {}, read = {}, dead_ends = {}}
	bot._hook_best()
	var best := bot._best()
	var rec: Dictionary = best.occupants[0]
	var ai: MonsterAI = rec.ai
	var foe := best.cell_to_world(rec.cell)
	bot.hero.global_position = foe
	bot._dirty = true
	bot._refresh()
	var at := Vector3.INF
	for k: Vector3i in bot._nodes:
		var w := bot._world_of(bot._nodes[k])
		if absf(w.y - foe.y) < 0.6 and w.distance_to(foe) < APART_M * 2.0 and (not at.is_finite() or absf(w.distance_to(foe) - APART_M) < absf(at.distance_to(foe) - APART_M)) \
				and not best.wall_between(best.world_to_cell(w), best.world_to_cell(foe)):
			at = w
	if not at.is_finite():
		out.why = "no place"
		bot._teardown()
		return out
	bot.hero.global_position = at
	rec.lurk = false
	rec.awake = true
	rec.hurt_by_slot = bot.pslot
	bot._force_id = String(rec.id)
	var t0 := bot.t
	while bool(rec.alive) and not bot.hero.is_down() and bot.t - t0 < CAP_S:
		bot._ignored.clear()
		var was := bot.t
		bot._fight()
		if not bool(rec.alive) or bot.hero.is_down():
			break
		if not bot._close_in(best.cell_to_world(rec.cell), 0.2):
			bot._tick(0.05)
		elif bot.t == was:
			bot._tick(0.05)
	out.won = not bool(rec.alive)
	out.s = bot.t - t0
	out.left = bot._frac()
	out.foe = clampf(ai.hp / maxf(ai.max_hp, 1.0), 0.0, 1.0) if not out.won else 0.0
	out.why = "won" if out.won else ("fell" if bot.hero.is_down() else "time")
	out.hits = int(bot.out.swing_hits)
	bot._teardown()
	return out


static func _mid(a: Array) -> float:
	var b := a.duplicate()
	b.sort()
	return 0.0 if b.is_empty() else float(b[b.size() / 2])


static func _short(arm: String) -> String:
	return arm.replace("wpn.", "").replace("shd.", "")


func _run() -> void:
	print("== measure_arms_and_foes ==")
	var cfg := DelveBotRun.config().duplicate(true)
	(cfg.skills as Dictionary)["arms"] = SKILL
	(cfg.pace as Dictionary)["fight_cap_s"] = 30.0
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	var knobs := DungeonRoster.resolve_knobs({})
	var arms: Array[String] = []
	for w: Dictionary in (DataRoot.load_json("combat/weapons.json") as Dictionary).melee:
		arms.append(String(w.id))
	arms.append_array(SHIELDED)
	if _arg("arms") != "":
		arms.assign(Array(_arg("arms").split(",", false)))
	var foes: Array = ((DataRoot.load_json("monsters/species.json") as Dictionary).species as Dictionary).keys()
	if _arg("only") != "":
		foes = Array(_arg("only").split(",", false))
	var part := _arg("part", "1/1").split("/")
	var runs := maxi(1, int(_arg("runs", "1")))
	var base := Duels.plan_for(DbBossBook.def_of("bandit_captain"), 2, knobs)
	var level := int(DbBossBook.boss_pack(base).get("level", 0))
	var by_arm := {}
	for a: String in arms:
		by_arm[a] = {n = {}, won = {}, pace = [], left = [], top = []}
	var none: Array[String] = []
	var unbeaten: Array[String] = []
	var heads := PackedStringArray()
	for a: String in arms:
		heads.append(_short(a))
	print("M|foe|", "|".join(heads))
	for fi in foes.size():
		if fi % int(part[1]) != int(part[0]) - 1:
			continue
		var ms := Time.get_ticks_msec()
		var sp := String(foes[fi])
		var tier := clampi(SiteDungeonPlanner.species_tier(sp), 1, 6)
		var plan := plan_with(base, sp, tier)
		var prep := Duels.open_level(plan, level)
		var got := {}
		for a: String in arms:
			var r := {won = 0, s = 0.0, left = 0.0, foe = 0.0, why = ""}
			for k in runs:
				var o := fight(world, plan, prep, a, cfg, 11 + k * 97)
				r.won += int(o.won)
				r.s += float(o.s) / runs
				r.left += float(o.left) / runs
				r.foe += float(o.foe) / runs
				r.why = o.why
			got[a] = r
			if r.why in ["no body", "no place"]:
				break
		if got.size() < arms.size() or got[arms.back()].why in ["no body", "no place"]:
			none.append("%s: %s" % [sp, String(got[got.keys().back()].why)])
			continue
		var cells := PackedStringArray()
		var secs: Array = []
		var lefts: Array = []
		var wins := 0
		for a: String in arms:
			var r: Dictionary = got[a]
			var won := int(r.won) * 2 > runs
			wins += int(won)
			cells.append("%.0f/%d" % [r.s, roundi(100.0 * float(r.left))] if won else ("%s%d" % ["T" if r.why == "time" else "L", roundi(100.0 * float(r.foe))]))
			if won:
				secs.append(r.s)
				lefts.append(r.left)
			(by_arm[a].n as Dictionary)[tier] = int((by_arm[a].n as Dictionary).get(tier, 0)) + 1
			(by_arm[a].won as Dictionary)[tier] = int((by_arm[a].won as Dictionary).get(tier, 0)) + int(won)
		print("M|%s|" % sp, "|".join(cells))
		# best first: a won fight before a lost one, then what it left him of his health and how long it took
		var mid := maxf(_mid(secs), 1.0)
		var worth := func(a: String) -> float:
			var r: Dictionary = got[a]
			return 10.0 + float(r.left) - 0.5 * float(r.s) / mid if int(r.won) * 2 > runs else 1.0 - float(r.foe)
		var rank := arms.duplicate()
		rank.sort_custom(func(x: String, y: String) -> bool: return float(worth.call(x)) > float(worth.call(y)))
		if wins == 0:
			unbeaten.append(sp)
		for i in rank.size():
			var r: Dictionary = got[rank[i]]
			if int(r.won) * 2 > runs:
				(by_arm[rank[i]].pace as Array).append(float(r.s) / mid)
				(by_arm[rank[i]].left as Array).append(r.left)
				if i < 3:
					(by_arm[rank[i]].top as Array).append(sp)
		print("F|%s|tier %d|%d of %d|%.0f s, %d%% left|%s|%s|%d ms" % [sp, tier, wins, arms.size(), _mid(secs), roundi(100.0 * _mid(lefts)),
			" ".join(PackedStringArray(rank.slice(0, 3).map(_short))), " ".join(PackedStringArray(rank.slice(-3).map(_short))), Time.get_ticks_msec() - ms])
	for a: String in arms:
		var b: Dictionary = by_arm[a]
		var tiers := PackedStringArray()
		for t in range(1, 7):
			if (b.n as Dictionary).has(t):
				tiers.append("t%d %d/%d" % [t, int(b.won[t]), int(b.n[t])])
		print("A|%s|%s|pace %.2f|left %d%%|among the best three %d times: %s" % [_short(a), ", ".join(tiers), _mid(b.pace), roundi(100.0 * _mid(b.left)), (b.top as Array).size(),
			" ".join(PackedStringArray((b.top as Array).slice(0, 8)))])
	print("no fight with: %s" % str(none))
	print("beaten by no arm: %s" % str(unbeaten))
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	quit(0)
