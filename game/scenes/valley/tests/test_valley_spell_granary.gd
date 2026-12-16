extends SceneTree
## ws6b gate (item 1): a spell fire at the tithe granary becomes ws5's granary arson, and no Chronicle deed is sent
## twice. The live binding is LivingValley._bind_spells_ws6b: `_spells.deed_sink = _deeds_presenter().on_matter_deed`.
## Here: a booted ValleySession (live Chronicle, slot 0), ws5's ValleyDeedsPresenter on a stand-in host, and the
## caster with the valley site plan's granary (VoxelCraft.grow_structure("granary", 13), the building the town draws)
## as a MatterSim site. Player slot 0 casts Flame at the granary wall; nothing else is scripted.
## Checks: the fire is the player's (MatterDeeds Arson / BuildingDamaged from the cast's blame slot); ws5 recorded it
## as the granary arson (ValleyDeeds.burn_granary: victim Old Wendel, Chronicle burn_granary accepted) and the M4
## consequence follows (the session's structure state: granary burned, condition down); the caster did not submit its
## own DEED_BURN_BUILDING for the granary, so exactly one Chronicle burn deed exists for it, also after more fire.
## Run: godot --headless --path game --script res://scenes/valley/tests/test_valley_spell_granary.gd  (exit = failures)

## world/grammar/valley_site_plan.gd: _structure("granary", "granary", Vector2(24.25, -19.75), 3, 13, ...)
const GRANARY := {id = "granary", kind = "structure", type = "granary", pos = Vector2(24.25, -19.75), rot = 3, seed = 13, y = 2.0}
const P_ACTOR := 7001
const WATCHER := 41
const RESPONSE_DELAY_S := 4.0

var checks := 0
var fails := 0


class Host extends Node:
	var session: ValleySession = null
	var player_actor: Node3D = null
	var hud: Object = null
	var ai_director: Object = null
	var hud_orchestrator: Object = null


func _initialize() -> void:
	var sess := ValleySession.new()
	var boot: Dictionary = sess.boot({preset = "old_empire", seed = 42, jump_in_year = 2, player_slots = [0]})
	_ok(bool(boot.get("ok", false)), "ValleySession booted (Chronicle live) %s" % [boot.get("error", "")])
	if not bool(boot.get("ok", false)):
		_finish(null, null)
		return
	var person := int(sess.game_session.slots.person_of(0))
	var host := Host.new()
	host.session = sess
	root.add_child(host)
	var presenter := ValleyDeedsPresenter.new()
	host.add_child(presenter)
	presenter.bind(host, 0)

	var caster := ValleySpellCaster.new().setup({knobs = {"sim.fire_response_delay_s": RESPONSE_DELAY_S}})
	root.add_child(caster)
	caster.bind_session(sess)
	var own_submits := []
	var submit: Callable = caster.deed_submit
	caster.deed_submit = func(ps: int, action: String, params: Dictionary) -> Dictionary:
		own_submits.append([ps, action, params.get("site", "")])
		return submit.call(ps, action, params)
	caster.deed_sink = presenter.on_matter_deed            # the ws6b one-liner, as LivingValley binds it
	var site := caster.add_site({id = GRANARY.id, kind = GRANARY.type, seed = GRANARY.seed, xf = caster.site_xf(GRANARY)})
	_ok(site != null and site.kind == "granary" and int(site.watch.footprints[site.footprint_name].base_solid) > 1000,
		"the tithe granary wakes as a MatterSim site (grown by the town's own builder, %d ms, %d solid footprint samples)" % [site.build_ms if site else -1, int(site.watch.footprints[site.footprint_name].base_solid) if site else 0])
	var front := site.to_world(Vector3(0, 0, 0)) + site.xf.basis.z.normalized() * 9.0
	var player_at := Vector3(front.x, GRANARY.y, front.z)
	caster.register_player(0, P_ACTOR, person, func() -> Vector3: return player_at)
	host.player_actor = Node3D.new()
	host.add_child(host.player_actor)
	host.player_actor.position = player_at
	caster.add_resident(WATCHER, player_at + site.xf.basis.x.normalized() * 2.0, {bold = 20})
	var wall := site.to_world(Vector3(0, 1.2, 0))
	caster.select_spell(0, 0)
	var c := caster.cast(0, player_at + Vector3(0, 1.4, 0), wall)
	_ok(bool(c.matter) and String(c.site) == "granary", "player slot 0 casts Flame at the granary wall %s" % [c])

	var dl: Object = sess.get(&"deeds")
	var granary_recs := func() -> Array:
		return (dl.get(&"log") as Array).filter(func(x: Dictionary) -> bool: return String(x.get("subkind", "")) == "granary" and String(x.get("kind", "")) == "Arson")
	var burned := false
	for k in 3600:
		caster.step_once()
		if not (granary_recs.call() as Array).is_empty():
			burned = true
			break
	print("caster deeds %s" % [caster.deed_log.map(func(d: Dictionary) -> String: return "%s(agent %d slot %d) chronicle %s" % [d.kind_name, d.agent, d.player_slot, d.chronicle])])
	var first_burn: Array = caster.deed_log.filter(func(d: Dictionary) -> bool: return int(d.player_slot) == 0 and (int(d.kind) == MatterDeeds.Kind.ARSON or int(d.kind) == MatterDeeds.Kind.BUILDING_DAMAGED))
	_ok(not first_burn.is_empty() and int(first_burn[0].agent) == P_ACTOR and String(first_burn[0].cause.act) == "spell.ember_dart",
		"the fire is the player's: %s by actor %d from the cast (%s)" % [first_burn[0].kind_name if not first_burn.is_empty() else "-", int(first_burn[0].agent) if not first_burn.is_empty() else 0, first_burn[0].cause if not first_burn.is_empty() else {}])
	var recs: Array = granary_recs.call()
	_ok(burned and recs.size() == 1, "ws5 recorded it as the granary arson (ValleyDeeds.burn_granary) %s" % [recs.map(func(x: Dictionary) -> String: return "%s/%s victim %d chronicle %s ok %s" % [x.kind, x.subkind, int(x.victim), x.chronicle, x.chronicle_ok])])
	if not recs.is_empty():
		var g: Dictionary = recs[0]
		_ok(String(g.chronicle) == "burn_granary" and bool(g.chronicle_ok), "the granary's Chronicle deed went through ws5's path (burn_granary accepted)")
		_ok(int(g.slot) == 0 and int(g.agent) == int(dl.call(&"person_of", 0)), "the arson's agent is player slot 0 (person %d)" % int(g.agent))
	var st: Dictionary = sess.get_structure_state(0)
	_ok(bool(st.get("granary_burned", false)) and int(st.get("granary_condition", 100)) < 100,
		"the M4 consequence follows: the session's structure state says the granary burned (condition %d)" % int(st.get("granary_condition", 100)))
	_ok(own_submits.filter(func(x: Array) -> bool: return String(x[2]) == "granary").is_empty(),
		"the caster did not submit its own DEED_BURN_BUILDING for the granary %s" % [own_submits])
	var via := caster.chronicle_log.filter(func(x: Dictionary) -> bool: return String(x.get("via", "")) == "deed_sink" and String(x.get("site", "")) == "granary")
	_ok(via.size() == 1, "one Chronicle burn deed for the granary, through the deed sink (%d)" % via.size())
	for k in 450:
		caster.step_once()
	var recs2: Array = granary_recs.call()
	var total: int = recs2.filter(func(x: Dictionary) -> bool: return String(x.chronicle) == "burn_granary").size() + own_submits.filter(func(x: Array) -> bool: return String(x[2]) == "granary").size()
	print("after 15 s more fire: caster deeds %s | ws5 granary arsons %d | own submits %s" % [caster.deed_log.map(func(d: Dictionary) -> String: return String(d.kind_name)), recs2.size(), own_submits])
	_ok(total == 1, "15 s more fire: still exactly one Chronicle burn deed for the granary (%d)" % total)
	_finish(caster, host)


func _finish(caster: ValleySpellCaster, host: Node) -> void:
	if caster != null:
		root.remove_child(caster)
		caster.free()
	if host != null:
		root.remove_child(host)
		host.free()
	print("SUMMARY %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)


func _ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)
