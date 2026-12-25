class_name DelveNumbers
extends RefCounted
## Numbers of a delve setting (docs/cloud/db/DIFFICULTY.md "Numbers"): how many stand in each pack, how many wander,
## how big a boss's escort is, and how a party of players who go down together raises them (bounded).
##
## Pure data on the plan's own occupant lines (PLAN_FORMAT.md `occupants.packs[]`): `packs_for` returns a copy of the
## plan whose pack `count` and `escort` ranges are scaled and whose quiet rooms gain wanderer packs, for
## SiteDungeonOccupants.plan to place. The plan in the roster is never changed (its digest, the save's pack keys and
## the story stay as they were). A wanderer only goes into a room no pack holds, so every pack key stays unique.
## Determinism: SiteRng on the plan's seed (raw_rng_lint clean). Default setting at one player: the plan as it was.

const KEY := 0xDE17


## The pack multiplier of `profile` for `players` going down together: pack_mult x party growth, capped.
static func pack_mult(profile: Dictionary, players: int) -> float:
	var party: Dictionary = profile.get("party", {})
	var n := clampi(players, 1, int(party.get("max_players", 4)))
	var grow := 1.0 + float(party.get("per_extra_player", 0.35)) * float(n - 1)
	var base := float((profile.get("numbers", {}) as Dictionary).get("pack_mult", 1.0))
	if n == 1:
		return base
	return minf(base * grow, maxf(base, float(party.get("max_mult", 1.9))))


## A copy of `plan` with its occupants sized for `profile` and `players`. Unchanged (the same Dictionary) for the
## default setting at one player.
static func packs_for(plan: Dictionary, profile: Dictionary, players := 1) -> Dictionary:
	var nums: Dictionary = profile.get("numbers", {})
	var m := pack_mult(profile, players)
	var esc_add := int(nums.get("escort_add", 0))
	var wanderers := int(nums.get("wanderers", 0))
	if is_equal_approx(m, 1.0) and esc_add == 0 and wanderers == 0:
		return plan
	var out := plan.duplicate()
	var occ: Dictionary = (plan.get("occupants", {}) as Dictionary).duplicate()
	var src: Array = occ.get("packs", [])
	var packs: Array = []
	var held := {}
	for pk_v: Variant in src:
		var pk: Dictionary = (pk_v as Dictionary).duplicate()
		held["%d/%s" % [int(pk.get("level", 0)), String(pk.get("room", ""))]] = true
		pk["count"] = scale_range(pk.get("count", [1, 1]), m)
		pk["crowd_k"] = maxf(1.0, m)
		if String(pk.get("role", "")) == "boss":
			var e: Array = pk.get("escort", [0, 0])
			pk["escort"] = [maxi(0, int(e[0]) + esc_add), maxi(0, int(e[1]) + esc_add)]
		packs.append(pk)
	if wanderers > 0:
		packs.append_array(_wanderers(plan, wanderers, held, m))
	occ["packs"] = packs
	out["occupants"] = occ
	return out


## [lo, hi] scaled by `m`: each end rounded, never under one, never past four times the plan's own top, lo <= hi.
static func scale_range(r: Variant, m: float) -> Array:
	var lo := 1
	var hi := 1
	if r is Array and (r as Array).size() >= 2:
		lo = int(r[0])
		hi = int(r[1])
	var top := maxi(1, hi) * 4
	var nlo := clampi(roundi(float(lo) * m), 1, top)
	var nhi := clampi(roundi(float(hi) * m), nlo, top)
	return [nlo, nhi]


## Up to `n` extra wanderer packs on each level, in rooms of the level no pack holds (rooms and junctions first),
## of the species the level's guards already are (the same faction; none when the level has no guard).
static func _wanderers(plan: Dictionary, n: int, held: Dictionary, m: float) -> Array:
	var out: Array = []
	var R := SiteRng.new(int(plan.get("seed", 0)), KEY)
	var guards_by_level := {}
	for pk: Dictionary in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		if String(pk.get("role", "")) in ["guard", "wander"]:
			var lv := int(pk.get("level", 0))
			if not guards_by_level.has(lv):
				guards_by_level[lv] = []
			if not (guards_by_level[lv] as Array).has(String(pk.species)):
				(guards_by_level[lv] as Array).append(String(pk.species))
	for L: Dictionary in plan.get("levels", []):
		var lv := int(L.get("index", 0))
		var sp: Array = guards_by_level.get(lv, [])
		if sp.is_empty():
			continue
		var ids: Array = (L.get("rooms", {}) as Dictionary).keys()
		ids.sort()
		var free: Array = []
		for id: Variant in ids:
			var r: Dictionary = L.rooms[id]
			if held.has("%d/%s" % [lv, String(id)]) or not (String(r.get("role", "")) in ["room", "junction"]):
				continue
			free.append(String(id))
		var lr := R.fork(lv)
		free = lr.shuffled(free)
		for k in mini(n, free.size()):
			var room := String(free[k])
			held["%d/%s" % [lv, room]] = true
			out.append({role = "wander", count = scale_range([1, 2], minf(m, 1.0)), species = String(lr.pick(sp)), room = room,
				level = lv, live_species = "", delve = true})
	return out


static var keep_crowd := true    # (a test plants false)
static var _share := {}          # "species/tier": what a full pack of them costs, over what the tier allows
static var _share_lock := Mutex.new()

## How many the planner gives a hall of `tier` at the most.
static func hall_top(tier: int) -> int:
	return 2 + tier / 3 if tier >= 3 else 2 + tier / 2


## What a full hall of `species` costs him, over what the tier's own measure allows (1: just that). Safe on a worker.
static func full_share(species: String, tier: int) -> float:
	var key := "%s/%d" % [species, tier]
	_share_lock.lock()
	if not _share.has(key):
		var band := _band_of(tier)
		_share[key] = pack_cost(species, hall_top(tier), tier) / maxf(_cost(hall_top(tier), band.x, band.y, 0.55, 0.8), 1.0)
	var out := float(_share[key])
	_share_lock.unlock()
	return out


## How many of a pack come at the most: of those whose full pack takes from him all the tier allows, or nearly
## (site_rules tier_rules.crowd.share), one less than a full hall, and never fewer than two; more only as the setting and the
## party grow the packs. The proof bots: three such at once beat the hero who fits the tier and the one two tiers better dressed
## alike, four falls in one room (fire elementals, a kurgan's guardians, shard wraiths). The lord and his escort have their own numbers.
static func crowd(pk: Dictionary, tier: int) -> int:
	var C: Dictionary = (SiteDungeonPlanner.rules().get("tier_rules", {}) as Dictionary).get("crowd", {})
	if not keep_crowd or C.is_empty() or String(pk.get("role", "")) == "boss" or full_share(String(pk.get("species", "")), tier) < float(C.get("share", 0.9)):
		return 1 << 20
	return roundi(float(maxi(2, hall_top(tier) - 1)) * float(pk.get("crowd_k", 1.0)))


## Bodies a plan fields on `level` (the top of every count range, with escorts): what the reading counts.
static func bodies_top(plan: Dictionary, level := -1) -> int:
	var n := 0
	for pk: Dictionary in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		if level >= 0 and int(pk.get("level", 0)) != level:
			continue
		n += mini(int((pk.get("count", [1, 1]) as Array)[1]), crowd(pk, int(plan.get("tier", 1))))
		if String(pk.get("role", "")) == "boss":
			n += int((pk.get("escort", [0, 0]) as Array)[1])
	return n


## No dweller of a site is past all steel: the share of a cut, a thrust or a crushing blow that reaches a body is at
## least site_rules tier_rules.weapon_floor. A body it changes gets its own copy of the species' matter.
static func weapon_floor(occupants: Array, floor_k := -1.0) -> int:
	var k := floor_k if floor_k >= 0.0 else float((SiteDungeonPlanner.rules().get("tier_rules", {}) as Dictionary).get("weapon_floor", 0.0))
	var n := 0
	for rec: Dictionary in occupants:
		var ai: MonsterAI = rec.get("ai", null)
		if ai == null:
			continue
		var low: Array = ["cut", "pierce", "crush"].filter(func(dt: String) -> bool: return ai.damage_multiplier(dt) < k)
		if low.is_empty():
			continue
		ai.species_data = ai.species_data.duplicate(true)
		for dt: String in low:
			((ai.species_data["matter"] as Dictionary)["resist"] as Dictionary)[dt] = k
		n += 1
	return n


## No dweller of a site is blind to a hero beside it: the reach of its sight is at least site_rules tier_rules.sense_floor_m
## (MonsterAI picks its quarry by sight alone, so a body with none never fought back).
static func sense_floor(occupants: Array, floor_m := -1.0) -> int:
	var m := floor_m if floor_m >= 0.0 else float((SiteDungeonPlanner.rules().get("tier_rules", {}) as Dictionary).get("sense_floor_m", 0.0))
	var n := 0
	for rec: Dictionary in occupants:
		var ai: MonsterAI = rec.get("ai", null)
		if ai == null or float((ai.species_data.get("stats", {}) as Dictionary).get("sight_m", 30.0)) >= m:
			continue
		ai.species_data = ai.species_data.duplicate(true)
		(ai.species_data["stats"] as Dictionary)["sight_m"] = m
		n += 1
	return n


## An ordinary dweller is no stronger than the place (site_rules tier_rules.dweller_band): its health and its plain blow at
## most the tier's. The boss himself (`boss_id`) is left to DbBossLive. Returns how many it changed.
static func dweller_band(occupants: Array, tier: int, boss_id: String) -> int:
	var B: Dictionary = (SiteDungeonPlanner.rules().get("tier_rules", {}) as Dictionary).get("dweller_band", {})
	if B.is_empty():
		return 0
	var i := clampi(tier, 1, 6) - 1
	var hp := float((B.health as Array)[i])
	var dmg_at := float((B.damage as Array)[i])
	var n := 0
	for rec: Dictionary in occupants:
		var ai: MonsterAI = rec.get("ai", null)
		if ai == null or String(rec.id) == boss_id:
			continue
		var dmg := dmg_at * float(rec.get("dmg_k", 1.0))     # the delve setting's weight stays on top
		# what goes on hurting after the bite is part of its weight (a termite of 9 with 6 of venom was heavier than any guard)
		dmg = maxf(dmg - venom_of(ai.species_data) * float(rec.get("dmg_k", 1.0)), dmg * 0.4)
		var was := float((ai.species_data.get("stats", {}) as Dictionary).get("damage", 12.0))
		if ai.max_hp <= hp and was <= dmg:
			continue
		n += 1
		ai.max_hp = minf(ai.max_hp, hp)
		ai.hp = minf(ai.hp, ai.max_hp)
		if was > dmg:
			ai.species_data = ai.species_data.duplicate(true)
			(ai.species_data["stats"] as Dictionary)["damage"] = dmg
	return n


const VENOM_HP := 6.0            # what one bite's venom takes after it (MonsterAI marks 3 steps, DungeonBestiary._apply_venom 2 a step)
static var count_venom := true   # (a test plants false)

static func venom_of(species: Dictionary) -> float:
	return VENOM_HP if count_venom and (species.get("attacks", []) as Array).any(func(a: Variant) -> bool: return a is Dictionary and String((a as Dictionary).get("applies", "")) == "venom") else 0.0


# ------------------------------------------------------------------ what a pack costs

const HERO_DPS := 18.0           # what a new hero's blade does to them a second, his misses in it (run_db_play: 25 a hit)
const STEP_IN_S := 0.4           # from one blow to the next wind-up, beside what its numbers say

## What a pack of `n` takes from a hero who only strikes, in health: they strike by turns (the gap of the barrow's rule),
## each as heavy and as hard to fell as the tier's band lets it be, until the last of them is down.
static func pack_cost(species: String, n: int, tier: int, arm := "") -> float:
	var md := DelveDanger.monsters()
	var res := md.resolve_species(species)
	if not bool(res.get("ok", false)) or n < 1:
		return 0.0
	var tn := EncounterTuning.species(species)
	if tn.is_empty():
		tn = EncounterTuning.kind(String(res.get("archetype_id", "")))
	var st: Dictionary = res.get("stats", {})
	var band := _band_of(tier)
	var venom := venom_of(res)
	return _cost(n, minf(float(tn.get("hp", st.get("health", 60.0))), band.x) / _steel_through(res, arm), minf(float(tn.get("damage", st.get("damage", 12.0))), maxf(band.y - venom, band.y * 0.4)) + venom,
		float(tn.get("windup_s", 0.6)), float(tn.get("recover_s", 0.8)))


## The share of a blow of common steel that gets through to them: of the way his own weapon wounds (`arm`: cut, pierce, crush),
## the mean of the three when nobody knows it; none under the floor a site gives them (weapon_floor), never better than a man's.
static func _steel_through(species: Dictionary, arm := "") -> float:
	var m: Dictionary = species.get("matter", {})
	var low := float((SiteDungeonPlanner.rules().get("tier_rules", {}) as Dictionary).get("weapon_floor", 0.5))
	var sum := 0.0
	var arms := [arm] if arm in ["cut", "pierce", "crush"] else ["cut", "pierce", "crush"]
	for dt: String in arms:
		sum += maxf(low, float((m.get("weak", {}) as Dictionary).get(dt, (m.get("resist", {}) as Dictionary).get(dt, 1.0))))
	return clampf(sum / arms.size(), low, 1.0)


static func _cost(n: int, hp: float, blow: float, windup: float, recover: float) -> float:
	var gap := float(EncounterTuning.encounter("barrow").get("gap_between_attackers_s", 0.7))   # theme-lint: ok (an encounter id of the tuning data)
	var out := 0.0
	for left in range(n, 0, -1):
		out += minf(float(left) / (windup + recover + STEP_IN_S), 1.0 / (windup + gap)) * blow * hp / HERO_DPS
	return out


static func _band_of(tier: int) -> Vector2:
	var B: Dictionary = (SiteDungeonPlanner.rules().get("tier_rules", {}) as Dictionary).get("dweller_band", {})
	var i := clampi(tier, 1, 6) - 1
	return Vector2(float((B.health as Array)[i]), float((B.damage as Array)[i])) if not B.is_empty() else Vector2(80.0, 11.0)


## How much worse than its tier the worst pack of a place is, the boss's aside (1: no worse). The tier's own measure is a full
## pack of what the band allows, as many as the planner gives a hall there.
static func worst_pack(plan: Dictionary, arm := "") -> float:
	var tier := int(plan.get("tier", 1))
	var band := _band_of(tier)
	var full := _cost(hall_top(tier), band.x, band.y, 0.55, 0.8)
	var worst := 0.0
	for pk: Dictionary in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		if String(pk.get("role", "")) != "boss":
			worst = maxf(worst, pack_cost(String(pk.get("species", "")), mini(int((pk.get("count", [1, 1]) as Array)[1]), crowd(pk, tier)), tier, arm))
	return maxf(1.0, worst / maxf(full, 1.0))
