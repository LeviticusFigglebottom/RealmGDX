class_name Overcast
extends RefCounted
## Cloud SK magic, spec G118 (docs/MAGIC.md section 5): a spell cast with more Will than he has. It answers, and the rest comes
## out of him: health for every point over, and the school itself for a moment. Known and written spells alike, wherever he
## stands: the matter simulation's own backlash (MagicSystem) is a chance, and only at a house. Asked once for every spell that
## leaves a player's hand (ValleyMagicLife.left_hand). It never takes his last point. Numbers: data/magic/walked.json
## `overcast`; words: the theme's `overcast`. The journey's knob magic.backlash scales it (0: none), a skill tree may soften it.

static var planted_free := false          # tests: what he has not costs him nothing (what it was before G118)


static func rules() -> Dictionary:
	return SpellCraft.rules().get("overcast", {})


## Pays for `res.will_over`. Returns {hp, school, line}; hp 0.0 when there was nothing to pay.
static func pay(lv: Node, slot: int, school: String, res: Dictionary) -> Dictionary:
	var out := {"hp": 0.0, "school": school, "line": ""}
	var over := float(res.get("will_over", 0.0))
	var a := lv.call(&"fight_actor", slot) as RigActor if lv.has_method(&"fight_actor") else lv.get(&"player_actor") as RigActor
	var sp: ValleySpellCaster = lv.get(&"_spells") as ValleySpellCaster
	if planted_free or over <= 0.01 or a == null or a.vitals == null or a.is_down() or sp == null:
		return out
	var k := float(sp.knobs.get("magic.backlash", 1.0)) * ValleySpellCaster.sk_school_fx(sp.sk_book(), slot, school, ".backlash_mult", 1.0)
	if k <= 0.0:
		return out
	var r := rules()
	var hurt := maxf(float(r.get("least_hp", 0.0)), over * float(r.get("hp_per_will", 0.0))) * k
	out.hp = minf(hurt, maxf(0.0, a.vitals.hp - 1.0))
	a.vitals.hp -= float(out.hp)
	var t: Dictionary = (r.get("touches", {}) as Dictionary).get(school, {})
	match String(t.get("kind", "")):
		"burn":
			SpellField.of(lv).ember(a, float(t.s) * k, float(t.hp_per_s))
		"slow":
			a.vitals.limp = maxf(a.vitals.limp, float(t.s) * k)
		"jolt":
			a.vitals.stamina = maxf(0.0, a.vitals.stamina - float(t.stamina) * k)
		"hush":
			sp.hush_will(a.actor_id, float(t.s) * k)
	if a.anim != null:
		a.anim.hit_react(Vector3(0.0, 0.0, -0.15), 0.6)
	SpellField.of(lv)._show(school, "touch", a.global_position + Vector3.UP, a.global_position + Vector3.UP)
	FoeCaster.sound(lv, school, "impact", a.global_position)
	out.line = SpellField._word(school, "overcast")
	var hud: Variant = lv.get(&"hud")
	if String(out.line) != "" and slot == int(lv.get(&"local_slot")) and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", String(out.line), 4.0)
	return out
