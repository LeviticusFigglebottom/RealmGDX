extends SceneTree
## Cloud SK, spec P05: the New Journey knobs player.skill_rate and player.perk_pace reach the skill trees (SkillBook), by
## the road a journey takes: config_overrides -> ValleySession.boot -> JourneyKnobs.apply_progression -> WeaponSkills ->
## ValleySkillBookLife.ensure. No valley is built: a bare node stands for it.
##   SP1  skill_rate 2 makes a source worth twice the XP, and a landed blow too (not four times: the weapon model's XP
##        carries the rate already)
##   SP2  perk_pace 0.5 opens a tier at half the levels, 2.0 at twice; what was chosen before stays chosen
##   SP3  with the defaults nothing moves: a tier each 25 levels, the rate as the rules have it
##   SP4  the pace holds for a book that was loaded from a save
## Planted: SK_PACE_FAULT=1 leaves the pace out of the book (as before this part): SP2 and SP4 fail.
## Run: godot --headless --path game --script res://tests/sk/test_sk_pace.gd

class Stand extends Node:
	var session: ValleySession
	var local_slot := 0


var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("sk_pace: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 4 else 0)


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, detail])


func _boot(ov: Dictionary) -> Dictionary:
	var s := ValleySession.new()
	var r := s.boot({"seed": 4, "player_slots": [0], "jump_in_year": 1, "config_overrides": ov})
	var lv := Stand.new()
	lv.session = s
	root.add_child(lv)
	var life := ValleySkillBookLife.new()
	if OS.get_environment("SK_PACE_FAULT") != "":
		s.progression.weapon_skills.perk_pace = 1.0
	var b := life.ensure(lv)
	b.seed_slot(0, {"levels": {"trade": 0, "blade": 0}})
	var t0 := b.xp(0, "trade")
	b.practise(0, "trade", 10.0)
	var used := b.xp(0, "trade") - t0
	var b0 := b.xp(0, "blade")
	s.progression.weapon_skills.record_combat_use(0, "blade", "light_hit", {"target_kind": "live_foe"})
	return {"ok": bool(r.get("ok", false)), "b": b, "life": life, "lv": lv, "used": used, "hit": b.xp(0, "blade") - b0}


## The first level at which a tier of `skill` waits to be chosen.
func _opens(b: SkillBook, skill: String) -> int:
	for lv in range(1, 120):
		b.seed_slot(0, {"levels": {skill: lv}})
		if b.pending(0).any(func(p: Dictionary) -> bool: return String(p["skill"]) == skill):
			return lv
	return -1


func _run() -> void:
	var base := _boot({})
	var fast := _boot({"player.skill_rate": 2.0})
	_gate("SP1", base.ok and fast.ok and float(base.used) > 0.0 and is_equal_approx(float(fast.used), 2.0 * float(base.used))
		and float(base.hit) > 0.0 and absf(float(fast.hit) / float(base.hit) - 2.0) < 0.25, "skill_rate 2: twice the XP by use and by blows",
		"use %.2f -> %.2f, blow %.2f -> %.2f" % [base.used, fast.used, base.hit, fast.hit])
	var near := _boot({"player.perk_pace": 0.5})
	var far := _boot({"player.perk_pace": 2.0})
	var at := [_opens(near.b, "trade"), _opens(base.b, "trade"), _opens(far.b, "trade")]
	var nb: SkillBook = near.b
	nb.seed_slot(0, {"levels": {"trade": int(at[0])}})
	var chose := nb.choose(0, "trade", 1, "a")
	nb.configure({"perk_pace": 2.0})
	var kept := nb.chosen(0, "trade", 1) != ""
	nb.configure({"perk_pace": 0.5})
	_gate("SP2", int(at[0]) == 13 and int(at[2]) == 50 and bool(chose["ok"]) and kept, "perk_pace: the first perk comes at half or twice the level, and a choice made stays", at)
	_gate("SP3", int(at[1]) == 25 and is_equal_approx((base.b as SkillBook).rate_mult, 1.0) and is_equal_approx((base.b as SkillBook).pace_mult, 1.0), "the defaults move nothing", at)
	var d := nb.to_dict(0)
	var again := SkillBook.new()
	again.load_data()
	again.from_dict(0, d)
	var gs: GameSession = (near.lv as Stand).session.game_session
	gs.register_subsystem(SkillBook.SUB_NAME, again)
	var taken := (near.life as ValleySkillBookLife).ensure(near.lv)
	_gate("SP4", taken == again and again.tier_step() == 13 and again.chosen(0, "trade", 1) != "", "a loaded book takes the journey's pace and keeps its choice", again.tier_step())
