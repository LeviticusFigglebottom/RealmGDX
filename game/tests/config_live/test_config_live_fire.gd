extends SceneTree
## Cloud T config gate: systems.fire_spread ("whole-system toggle") reaches the valley's matter.
##
## Before, only VoxelBreachSim (never built in the game) read it. Now ValleySpellCaster takes it from the journey
## (JourneyKnobs.CASTER_KEYS, bound through bind_session as the Living Valley does) and, when the fire system is off,
## holds MagicSystem's burning cap shut: heat fizzles with the hard-cap tell, so nothing at the cottage catches fire
## and nothing can spread. A Flame bolt at the Belorgard cottage's door, then 90 matter steps:
##   FS01  untouched journey: a fire starts at the cottage (MatterWatch.fire_started), no fizzle
##   FS02  systems.fire_spread false: the bolt fizzles (its heat and its hot ember motes), no fire starts
##   FS03  planted fault: the same rule under a misspelt key burns like the untouched journey
##
##   godot --headless --path game --script res://tests/config_live/test_config_live_fire.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Rig := preload("res://scenes/valley/tests/valley_magic_rig.gd")
const P0 := 7001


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
	var u = U.new("config_live_fire")
	_data = MagicData.new().load_all()
	_registry = MatterRegistry.new().load_all()
	var base := _burn({})
	var off := _burn({"systems.fire_spread": false})
	var fault := _burn({"systems.fire_spreads": false})
	print("untouched=%s off=%s fault=%s" % [base, off, fault])
	u.check(int(base.fires) > 0 and int(base.fizzles) == 0, "FS01 untouched: the Flame bolt starts a fire at the cottage", base)
	u.check(int(off.fires) == 0 and int(off.fizzles) > 0 and float(off.heat) * 5.0 < float(base.heat),
		"FS02 systems.fire_spread false: the bolt fizzles (heat and its hot motes), no fire starts", off)
	u.check(int(fault.fires) == int(base.fires) and int(fault.fizzles) == 0, "FS03 planted fault: a misspelt rule burns like the untouched journey", fault)
	quit(u.finish())


func _burn(ov: Dictionary) -> Dictionary:
	var fs := FakeSession.new()
	fs.game_session.config_overrides = ov.duplicate(true)
	var c := ValleySpellCaster.new().setup({data = _data, registry = _registry})
	c.bind_session(fs)
	root.add_child(c)
	var site := c.add_site({id = Rig.SITE.id, kind = Rig.SITE.type, seed = Rig.SITE.seed, xf = c.site_xf(Rig.SITE)})
	var hero := site.to_world(site.yard(0.0, 6.0))
	c.register_player(0, P0, 0, func() -> Vector3: return hero)
	var magic: MagicSystem = c.magic_of[site.site_id]
	var fizzles := [0]
	magic.tell.connect(func(kind: StringName, _p: Vector3, _s: Variant) -> void:
		if kind == &"fizzle":
			fizzles[0] += 1)
	var fires := [0]
	site.watch.fire_started.connect(func(_f: Dictionary) -> void: fires[0] += 1)
	var target := site.to_world(site.door_centre())
	c.cast(0, hero + Vector3(0, 1.4, 0), target)
	var heat := 0.0
	for k in 90:
		c.step_once()
		var h := 0.0
		for spot: Dictionary in site.region.hot_spots(64):
			h += float(spot.w)
		heat = maxf(heat, h)
	root.remove_child(c)
	c.free()
	return {"heat": snappedf(heat, 0.01), "fizzles": fizzles[0], "fires": fires[0]}
