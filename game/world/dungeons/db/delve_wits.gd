class_name DelveWits
extends RefCounted
## Wits, damage and tells of a delve setting on the bodies of a DungeonBestiary (docs/cloud/db/DIFFICULTY.md).
##
## DungeonBestiary carries `delve` (the profile, {} for the barrow and the wild lairs: nothing changes there) and asks
## here at a few points; each answer is written onto the occupant's own record at spawn, so the AI step reads a field:
##   tune(rec, ai, profile)      at spawn: wake_m, leash_m, flank_mode, call_m, gap_k, extra_tokens, may_lunge,
##                               callout; the blow's damage x damage.mult; the wind-up x tells.windup_mult, never under
##                               the combat telegraph floor; the species' morale for breaking (wits.flee_morale)
##   flanks(rec, data_flank)     whether this body circles to the flank (never | the species' data | always)
##   call_for_help(best, rec, slot)  a body that has just seen the hero, or breaks and runs, cries out: every sleeping
##                               body within call_m of it comes for that player (`called_slot`), up to CALL_CAP
## Health is never touched (DelveSettings.lint refuses it).

const CALL_CAP := 6                  # one cry wakes at most this many


static func tune(rec: Dictionary, ai: MonsterAI, profile: Dictionary, wake_m: float, leash_m: float) -> void:
	if profile.is_empty():
		return
	var w: Dictionary = profile.get("wits", {})
	rec.wake_m = wake_m * float(w.get("wake_mult", 1.0)) * quiet_k(profile, String(rec.get("species", "")))
	rec.leash_m = leash_m * float(w.get("leash_mult", 1.0))
	rec.flank_mode = String(w.get("flank", "data"))
	rec.call_m = float(w.get("call_m", 0.0))
	rec.gap_k = float(w.get("gap_mult", 1.0))
	rec.extra_tokens = int(w.get("extra_tokens", 0))
	rec.may_lunge = bool(w.get("lunge", true))
	var fm := float(w.get("flee_morale", -1.0))
	if fm >= 0.0 and ai != null:
		ai.morale = clampf(fm, 0.0, 100.0)
	var t: Dictionary = profile.get("tells", {})
	rec.windup_s = maxf(CombatProfiles.telegraph_min_sec(), float(rec.windup_s) * float(t.get("windup_mult", 1.0)))
	rec.callout = bool(t.get("callout", false))
	var dm := float((profile.get("damage", {}) as Dictionary).get("mult", 1.0))
	rec["dmg_k"] = dm                                 # the bands of the site's tier are set before it (DelveNumbers, DbBossLive)
	if ai != null and not is_equal_approx(dm, 1.0):
		var sd: Dictionary = ai.species_data.duplicate()
		var st: Dictionary = (sd.get("stats", {}) as Dictionary).duplicate()
		st["damage"] = float(st.get("damage", 10.0)) * dm
		sd["stats"] = st
		ai.species_data = sd
	rec.delve_id = String(profile.get("id", ""))


## The share of its own distance a body of `species` still notices a hero at, when a relic quiets it (never the boss's
## fight: he is met, not crept past).
static func quiet_k(profile: Dictionary, species: String) -> float:
	var k := 1.0
	for q: Variant in profile.get("quiet", []):
		if q is Dictionary and ((q as Dictionary).get("species", []) as Array).has(species):
			k = minf(k, clampf(float((q as Dictionary).get("mult", 1.0)), 0.1, 1.0))
	return k


static func flanks(rec: Dictionary, data_flank: bool) -> bool:
	match String(rec.get("flank_mode", "data")):
		"never":
			return false
		"always":
			return true
	return data_flank


## The heavy blow's call ("" when the setting does not call, or the blow is not heavy: a boss's, or a wind-up of
## 0.6 s or more).
static func callout_line(rec: Dictionary) -> String:
	if not bool(rec.get("callout", false)):
		return ""
	if not (String(rec.get("role", "")) == "boss" or float(rec.get("windup_s", 0.0)) >= 0.6 or bool(rec.get("leads", false))):
		return ""
	return DelveSettings.fill(String(DelveSettings.text().get("callout", "")), {name = String(rec.get("display_name", ""))})


## A cry for help from `rec` (it has just seen `slot`'s hero, or breaks and runs): the sleeping bodies within its
## call_m come. Returns how many answered.
static func call_for_help(occupants: Array, rec: Dictionary, slot: int, s: float, why := "wake") -> int:
	var r := float(rec.get("call_m", 0.0))
	if r <= 0.0 or bool(rec.get("cried_" + why, false)):
		return 0
	rec["cried_" + why] = true
	var me: Vector3 = rec.cell
	var n := 0
	for o: Dictionary in occupants:
		if n >= CALL_CAP:
			break
		if o == rec or not bool(o.alive) or bool(o.awake) or int(o.get("called_slot", -1)) >= 0:
			continue
		if (Vector3(o.cell) - me).length() * s <= r:
			o.called_slot = slot
			n += 1
	return n
