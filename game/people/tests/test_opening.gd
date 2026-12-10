extends SceneTree
## OPENING.md gate (sim half of "the first 10 minutes"): for every preset background and for generated
## backgrounds of several players, jump in at the Sunken Flagon and check
##   - the background's tie is written into the actor graph (bond / Situation / learned secret) with someone present;
##   - the arrival guarantees that live in the sim hold: loud_notable, boiling_situation, personal_tie
##     (dark_poi_in_sight and physics_toy are scene checks; their data side is reported);
##   - the tie talks: the partner's first conversation differs from a no-background player's;
##   - generated ties are deterministic per (seed, player) and differ across players.
##   godot --headless --path game --script res://people/tests/test_opening.gd

const Seed := preload("res://people/inn_seed.gd")
const Op := preload("res://people/opening.gd")
const Svc := preload("res://dialogue/dialogue_service.gd")
const U := preload("res://people/tests/t_util.gd")

const SKILLS := ["blade", "short", "heavy", "polearm", "ranged", "unarmed", "skill.magic.heat", "skill.magic.cold",
	"skill.magic.charge", "skill.magic.water", "skill.magic.earth", "skill.magic.sanctity", "athletics", "stealth",
	"speech", "trade", "craft", "lore", "riding"]


func _init() -> void:
	var u = U.new("opening")
	for p: Dictionary in Op.presets():
		var bad: Array = p.skills.keys().filter(func(k): return not (k in SKILLS))
		u.check(bad.is_empty(), "%s uses only the 19 skill ids" % p.id, bad)
		_one(u, "preset", String(p.id), 0)
	var kinds := {}
	for slot in 4:
		var r := _one(u, "generated", "", slot)
		kinds[r.tie.kind + ":" + str(r.tie.partner)] = true
		var again := _one(null, "generated", "", slot)
		u.check(var_to_str(r.tie) == var_to_str(again.tie), "generated tie for slot %d is deterministic" % slot, r.tie)
	u.check(kinds.size() >= 2, "generated ties vary across players", kinds.keys())
	quit(u.finish())


func _one(u: Variant, mode: String, preset: String, slot: int) -> Dictionary:
	var s = Seed.build()
	for k in slot:                       # earlier players take earlier ids, as in a real session
		s.player_join(k, "Early %d" % k, {"location": s.venue})
	var pl: int = s.player_join(slot, "Newcomer", {"location": s.venue})
	var res: Dictionary = Op.apply(s, pl, mode, preset)
	var chk: Dictionary = Op.arrival_check(s, pl)
	if u == null:
		return res
	var tag := preset if preset != "" else "generated(slot %d)" % slot
	print("%s: tie %s with %s; %s" % [tag, res.tie.kind, s.first_name(int(res.tie.partner)), res.hook])
	for k in ["loud_notable", "boiling_situation", "personal_tie"]:
		u.check(bool(chk[k].ok), "[%s] %s" % [tag, k], chk[k].detail)
	u.check(bool(chk.dark_poi_in_sight.ok), "[%s] dark POI data present (scene shows it)" % tag, chk.dark_poi_in_sight.detail)
	# The tie talks: the partner greets this player differently from a player without one.
	var svc = Svc.new(s)
	var other: int = s.player_join(7, "Control", {"location": s.venue})
	var partner := int(res.tie.partner)
	var a: Dictionary = svc.choose(pl, partner, "open")
	var b: Dictionary = svc.choose(other, partner, "open")
	var ta: Array = a.lines.map(func(l): return l.text)
	var tb: Array = b.lines.map(func(l): return l.text)
	u.check(var_to_str(ta) != var_to_str(tb) or var_to_str(a.menu) != var_to_str(b.menu), "[%s] the tie changes the partner's first words" % tag, ta)
	return res
