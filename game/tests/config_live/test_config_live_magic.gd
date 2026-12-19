extends SceneTree
## Lane c-config gate: the journey's magic and fire-response knobs reach the valley's spell caster. ValleySpellCaster
## .bind_session (what the Living Valley calls on its caster) now writes the journey's overrides into the caster's
## knobs (JourneyKnobs.apply_caster); before, the valley caster always ran on its built-in defaults. For each knob one
## caster is bound to a session carrying it, another to a session without it, both at the same Belorgard cottage
## (the valley site plan's cottage_nw on MatterSim), and the player meets the difference:
##   magic.cost_scale            the Will one Flame bolt costs
##   magic.will_regen            the Will a drained caster gets back in 6 s
##   magic.backlash              overcasting from an empty pool: how many casts lash back on the caster
##   magic.cast_variance         where the same ten bolts fly (released directions)
##   magic.schools               whether the Flame bolt answers at all (a journey without heat: it fizzles, no Will spent)
##   sim.fire_response           the cottage's fire response (none / basic / organised: who fetches water, if anyone)
##   sim.fire_response_delay_s   how long before the response starts
## One real ValleySession is also booted with them, to show the session path carries them (overrides_of).
##   godot --headless --path game --script res://tests/config_live/test_config_live_magic.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Rig := preload("res://scenes/valley/tests/valley_magic_rig.gd")
const JK := preload("res://core/journey_knobs.gd")
const P0 := 7001

const CASES := {
	"magic.cost_scale": [3.0, "cost"],
	"magic.will_regen": [3.0, "regen"],
	"magic.backlash": [0.0, "backlash"],
	"magic.cast_variance": [2.0, "dirs"],     # the edge of its range (3.0 is refused by the validator)
	"magic.schools": [["cold", "charge", "water", "earth", "sanctity"], "flame"],
	"sim.fire_response": ["none", "fire"],
	"sim.fire_response_delay_s": [90.0, "fire"],
}


class FakeGameSession extends RefCounted:
	var config_overrides: Dictionary = {}


class FakeSession extends RefCounted:
	var active_settlement_id := 1
	var game_session: FakeGameSession = FakeGameSession.new()
	var quest_director: Object = null
	var chronicle: Object = null


var _data: MagicData
var _registry: MatterRegistry


func _initialize() -> void:
	var u = U.new("config_live_magic")
	_data = MagicData.new().load_all()
	_registry = MatterRegistry.new().load_all()
	var schema: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DataRoot.schema_path()))
	var defs := {}
	for kd: Dictionary in schema.get("knobs", []):
		defs[String(kd["key"])] = kd

	var all_ov := {}
	for k: String in CASES:
		all_ov[k] = CASES[k][0]
	var s := ValleySession.new()
	var boot := s.boot({"seed": 2, "player_slots": [0], "jump_in_year": 1, "config_overrides": all_ov})
	u.check(bool(boot.get("ok", false)), "the valley session boots with the journey's magic knobs", boot.get("error", ""))
	if bool(boot.get("ok", false)):
		var c := ValleySpellCaster.new().setup({data = _data, registry = _registry})
		c.bind_session(s)
		var miss: Array = []
		for k: String in all_ov:
			if str(c.knobs[k]) != str(all_ov[k]):
				miss.append([k, c.knobs[k]])
		u.check(miss.is_empty(), "the caster bound to the valley session takes every journey value", miss)
		c.free()

	var base := _observe({})
	print("default: ", base)
	for k: String in CASES:
		var kd: Dictionary = defs.get(k, {})
		var got := _observe({k: CASES[k][0]})
		var part := String(CASES[k][1])
		u.check(String(kd.get("reach", "")) == "live" and str(got[part]) != str(base[part]),
			"%s: %s against %s changes the %s" % [k, str(CASES[k][0]), str(kd.get("default")), part], [base[part], got[part]])
	quit(u.finish())


func _observe(ov: Dictionary) -> Dictionary:
	var fs := FakeSession.new()
	fs.game_session.config_overrides = ov.duplicate(true)
	var c := ValleySpellCaster.new().setup({data = _data, registry = _registry})
	c.bind_session(fs)
	root.add_child(c)
	var site := c.add_site({id = Rig.SITE.id, kind = Rig.SITE.type, seed = Rig.SITE.seed, xf = c.site_xf(Rig.SITE)})
	var hero := site.to_world(site.yard(0.0, 6.0))
	c.register_player(0, P0, 0, func() -> Vector3: return hero)
	var target := site.to_world(site.door_centre())
	var magic: MagicSystem = c.magic_of[site.site_id]
	var out := {}
	# cost: one Flame bolt from a full pool
	var w := c.will_of(P0)
	var before := float(w.cur)
	var first := c.cast(0, hero + Vector3(0, 1.4, 0), target)
	out["cost"] = snappedf(before - float(w.cur), 0.001)
	out["flame"] = "%s:%s" % [String(first.get("spell", "")), "answers" if String(first.get("why", "")) == "" else String(first.why)]
	# regen: from a third of the pool, 6 s after the last cast
	w.cur = float(w.max) / 3.0
	w.last_cast = -1e9
	var r0 := float(w.cur)
	c._regen_will(6.0)
	out["regen"] = snappedf(float(w.cur) - r0, 0.001)
	# backlash and variance: twelve bolts overcast from an empty pool, stepped through
	var lashes := [0]
	var dirs: Array = []
	magic.backlash.connect(func(_a: int, _s: String) -> void: lashes[0] += 1)
	magic.cast_released.connect(func(_a: int, _sp: String, _o: Vector3, d: Vector3) -> void: dirs.append(d.snapped(Vector3.ONE * 0.0001)))
	for i in 12:
		w.cur = 0.0
		c.cast(0, hero + Vector3(0, 1.4, 0), target)
		for k in 20:
			c.step_once()
	out["backlash"] = lashes[0]
	out["dirs"] = str(dirs).sha256_text().substr(0, 16)
	out["fire"] = "%s/%.1f" % [String(site.fire.mode), float(site.fire.response_delay_s)]
	root.remove_child(c)
	c.free()
	return out
