extends SceneTree
## Cloud T, KNOBS: New Journey's rules on beasts, ghosts, bandits, cults and magic reach the walked valley. They used to
## reach only LairSim, the faction ledger and the composer behind hidden pages, so a journey with no monsters met as many
## as any other, and one without magic cast as before (docs/cloud/t/KNOBS.md).
## Real New Journeys through the launcher and the menu's own model into the Living Valley; the roads are asked as the
## valley asks them (WildEncounters.collect_hooks, the director's weights), the dens as their cards read them.
##   JW01  untouched: no hook of the journey, dens at their own numbers, spells answer; the data's rules are the code's
##   JW02  no bandits, no cults, no undead, no monsters: toll-takers, looters, cultists, ghosts and beasts weigh nothing on
##         the road, the wolf den is empty and the pack leaves the hero alone; pilgrims and carters come as before
##   JW03  more of them: toll-takers twice as often, beasts nearly thrice, the den holds twice as many
##   JW04  each rule of the dens alone: growth, raids, resettling, the spring, winter's hunger, famine, the game
##   JW05  no beasts among the kinds of monster: none on the road; night bonus 0: none after dark, as many by day
##   JW06  systems.magic off, and magic.prevalence none: the staff's bolt does not fly and the hero is told why; rare and
##         everywhere: Will comes back at half pace and at twice the pace
##   JW07  factions.cults off: no cult leader rises where one would have
##   JW08  planted: the same rules under misspelt keys change nothing
##   JW09  player.gather_yield: what a dig, a hunt and a snare bring home
##   JW10  culture.holiday_density and culture.minor_observances: the feast days Belorgard keeps in a year (TownRhythm)
##   godot --headless --path game --script res://tests/config_live/test_config_live_wilds.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const DEN := "deepwood_wolf_den"

var u: Object
var _tmp := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## One New Journey under `rows`, read by `look`; returns what it returns.
func _journey(rows: Dictionary, tag: String) -> Dictionary:
	var launcher: RealmLauncher = FD.make_launcher(self, _tmp, tag)
	await _frames(3)
	var menu := launcher.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(11)
	var refused := ""
	for k: String in rows:
		var r: Dictionary = menu.schema_config.set_knob(k, rows[k], true)
		if not bool(r["ok"]):
			refused = String(r["error"])
	menu.prepare_spawn_picker()
	var cfg: Dictionary = menu.launch_new_world()
	await _frames(6)
	var v := launcher.active_world as LivingValley
	var out := {"ok": v != null and bool(cfg.get("ok", false)), "refused": refused}
	if v != null:
		out.merge(_look(v))
	launcher.return_to_menu()
	await _frames(3)
	root.remove_child(launcher)
	launcher.free()
	await _frames(2)
	return out


func _look(v: LivingValley) -> Dictionary:
	var vl := ValleyLife.of(v)
	var wild: WildEncounters = vl.provider(WildEncounters.PROVIDER)
	var places: ValleyPlaces = vl.provider(ValleyPlaces.PROVIDER)
	var out := {}
	var at := Vector3(112.0, 0.0, 147.0)
	var own: Array = wild.collect_hooks(v, at).filter(func(h: Dictionary) -> bool: return String(h.get("source", "")) == "journey")
	out["hooks"] = own.size()
	# The road at a crossroads by night with a lair, a camp and an altar about: every kind may come.
	var facts := {"on_road": 1.0, "beasts_near": 1.0, "spirits_near": 1.0, "night": 1.0, "crossroads": 1.0, "caravans_transit": 0.5}
	var asked := own + [{"kind": "cultists", "weight": 0.8}, {"kind": "looters", "weight": 1.5}]
	out["road"] = WildEncounterDirector.weights(WildEncounterDirector.doc(), facts, asked)
	places.live_to_today(v)
	var ns := places.nest_state(v, DEN)
	out["wolves"] = float(ns["n"])
	out["keep"] = places.wn.k_eff(DEN, {})
	out["press"] = places.wn.pressure(DEN, ns, 0, 6.0)
	places._calm_pack(v)
	out["lie_low"] = v.combat_encounters.wolves_lie_low
	var caster: ValleySpellCaster = v._valley_spells()
	var why := [""]
	caster.cast_refused.connect(func(_s: int, _sp: String, w: String) -> void: why[0] = w)
	var shots := v.player_projectiles_root.get_child_count() if v.player_projectiles_root != null else -1
	var res := v.action_cast_spell_bolt(1.0, "fire")
	out["bolt"] = bool(res.get("ok", false))
	out["flew"] = v.player_projectiles_root.get_child_count() - shots if v.player_projectiles_root != null else -1
	out["why"] = ValleySpellCaster.refusal_line(why[0]) if why[0] != "" else ""
	var w: Dictionary = caster.will_of(v.player_actor.actor_id)
	w["cur"] = 0.0
	w["last_cast"] = -1000.0
	caster._regen_will(1.0)
	out["will"] = float(w["cur"])
	return out


func _go() -> void:
	u = U.new("config_live_wilds")
	_tmp = OS.get_user_data_dir().path_join("config_live_wilds")
	var data: Array = []
	var d := JourneyWilds.doc()
	data.append_array((d["roads"] as Dictionary).keys())
	data.append_array((d["dens"] as Dictionary).keys())
	data.append_array([d["night"]["rule"], d["families"]["rule"]])
	data.append_array((d["villains"] as Dictionary).keys())
	var missing := data.filter(func(k: Variant) -> bool: return not JourneyWilds.RULES.has(String(k)))
	var unread := JourneyWilds.RULES.filter(func(k: String) -> bool: return not data.has(k))
	u.check(missing.is_empty() and unread.is_empty(), "JW01 the rules of the data are the rules of the code", [missing, unread])

	var base: Dictionary = await _journey({}, "base")
	print("untouched: ", base)
	u.check(bool(base["ok"]) and int(base["hooks"]) == 0 and is_equal_approx(float(base["keep"]), 9.0) and float(base["wolves"]) > 0.0
		and bool(base["bolt"]) and int(base["flew"]) == 1 and not bool(base["lie_low"]), "JW01 untouched: the valley as it was", base)
	var none: Dictionary = await _journey({"factions.bandits": "off", "factions.cults": "off", "monsters.undead": "off", "systems.monsters": false, "systems.magic": false}, "none")
	print("none: ", none)
	var gone: Array = ["highwaymen", "looters", "cultists", "ghost", "beast_on_kill"].filter(func(k: String) -> bool: return float(none["road"][k]) > 0.0 or float(base["road"][k]) <= 0.0)
	u.check(gone.is_empty() and is_equal_approx(float(none["road"]["pilgrims"]), float(base["road"]["pilgrims"])) and is_equal_approx(float(none["road"]["broken_cart"]), float(base["road"]["broken_cart"])),
		"JW02 none of them on the road, pilgrims and carters as before", [gone, base["road"], none["road"]])
	u.check(is_zero_approx(float(none["wolves"])) and is_zero_approx(float(none["press"])) and bool(none["lie_low"]), "JW02 the wolf den is empty and the pack leaves the hero alone", none)
	u.check(not bool(none["bolt"]) and int(none["flew"]) == 0 and String(none["why"]).contains("no magic"), "JW06 without magic no bolt flies and the hero is told why", none)
	var many: Dictionary = await _journey({"factions.bandits": "many", "monsters.pressure": "very_high", "magic.prevalence": "rare"}, "many")
	print("many: ", many)
	u.check(is_equal_approx(float(many["road"]["highwaymen"]), 2.0 * float(base["road"]["highwaymen"])) and is_equal_approx(float(many["road"]["beast_on_kill"]), 3.0 * float(base["road"]["beast_on_kill"]))
		and is_equal_approx(float(many["keep"]), 18.0) and float(many["wolves"]) > 1.9 * float(base["wolves"]), "JW03 more of them on the road and in the den", many)
	u.check(is_equal_approx(float(many["will"]), 0.5 * float(base["will"])) and float(base["will"]) > 0.0, "JW06 where magic is rare Will comes back at half pace", [base["will"], many["will"]])
	var fault: Dictionary = await _journey_raw({"monster.pressure": "none", "faction.bandits": "off", "system.magic": false})
	u.check(fault["hooks"] == 0 and fault["dens"] == {}, "JW08 planted: misspelt rules change nothing", fault)
	_rules()
	_caster()
	_villains()
	_feast_rules()
	quit(u.finish())


## The pure part under rules nothing reads (New Journey refuses them, so they are handed straight in).
func _journey_raw(ov: Dictionary) -> Dictionary:
	await process_frame
	return {"hooks": JourneyWilds.road_hooks(ov, true).size(), "dens": JourneyWilds.den_scales(ov)}


func _nests(ov: Dictionary) -> WildNests:
	var n := WildNests.new()
	n.rules = JourneyWilds.den_scales(ov)
	return n


## Days until a half-cleared den has two more wolves, from day `d0`.
static func _grown(n: WildNests, d0: int, days: int, world := {}) -> float:
	var st := {"n": 3.0, "day": d0, "cleared_day": -1, "resettle_day": -1, "paused_until": -1}
	n.advance(DEN, st, d0 + days, world)
	return float(st["n"])


func _rules() -> void:
	var base := _nests({})
	var summer := 100
	u.check(_grown(_nests({"monsters.lair_growth": 3.0}), summer, 20) > _grown(base, summer, 20) + 0.5 and is_equal_approx(_grown(_nests({"monsters.lair_growth": 0.0}), summer, 20), 3.0),
		"JW04 growth: the den fills faster, or not at all", [_grown(base, summer, 20)])
	var st := {"n": 9.0, "paused_until": -1, "cleared_day": -1}
	u.check(is_equal_approx(_nests({"monsters.raid_rate": 2.0}).pressure(DEN, st, summer, 6.0), 2.0 * base.pressure(DEN, st, summer, 6.0)) and is_zero_approx(_nests({"monsters.raid_rate": 0.0}).pressure(DEN, st, summer, 6.0)),
		"JW04 raids: twice as hard on the road, or not at all")
	var back: Array = []
	for yrs: Variant in [null, 0.0, 6.0]:
		var n := _nests({} if yrs == null else {"monsters.recolonize_years": yrs})
		var s2 := {"n": 4.0}
		n.clear(DEN, s2, 100)
		back.append(int(s2["resettle_day"]) - 100)
	u.check(back == [24, 0, 48], "JW04 a cleared den stays empty 24 days, none, 48", back)
	u.check(_grown(_nests({"monsters.brood_pulse": false}), 0, 20) < _grown(base, 0, 20) and is_equal_approx(_grown(_nests({"monsters.brood_pulse": false}), summer, 20), _grown(base, summer, 20)),
		"JW04 without the spring's broods the den fills slower in spring and the same in summer")
	u.check(is_equal_approx(_nests({"monsters.migration_rate": 0.0}).roam_of("winter"), 1.0) and _nests({"monsters.migration_rate": 2.0}).roam_of("winter") > base.roam_of("winter"),
		"JW04 winter's hunger: no wider, or wider still", base.roam_of("winter"))
	u.check(is_equal_approx(_nests({"monsters.sim_coupling": 0.0}).k_eff(DEN, {"famine": true}), 9.0) and base.k_eff(DEN, {"famine": true}) < 9.0, "JW04 famine leaves the den alone at 0")
	var game := _nests({"monsters.fauna_density": 2.0})
	u.check(is_equal_approx(game.k_eff("stag_hollow", {}), 2.0 * base.k_eff("stag_hollow", {})) and is_equal_approx(game.k_eff(DEN, {}), 9.0) and is_zero_approx(float(_nests({"monsters.fauna_density": 0.0}).fresh_state("stag_hollow")["n"])),
		"JW04 the game of the hunting grounds: twice as much, or none; the wolves are not game")
	var home: Array = []
	for by: Variant in [null, 0.0, 0.5, 2.0]:
		var fs := FakeSession.new()
		if by != null:
			fs.config_overrides = {"player.gather_yield": by}
		home.append([JourneyWilds.gathered(fs, 3, 0.4), JourneyWilds.gathered(fs, 3, 0.6)])
	u.check(home == [[3, 3], [0, 0], [2, 1], [6, 6]], "JW09 player.gather_yield: three of a dig or a hunt are three, none, one or two, six", home)
	var kinds := JourneyWilds.road_scales({"monsters.species_set": ["undead", "spirit"]}, false)
	u.check(kinds == {"beast_on_kill": 0.0}, "JW05 without beasts among the kinds none meets you, ghosts do", kinds)
	var dark := JourneyWilds.road_scales({"monsters.night_bonus": 0.0}, true)
	u.check(is_zero_approx(float(dark.get("beast_on_kill", 1.0))) and is_zero_approx(float(dark.get("ghost", 1.0))) and JourneyWilds.road_scales({"monsters.night_bonus": 0.0}, false).is_empty(),
		"JW05 night bonus 0: none after dark, as before by day", dark)


## Feast days in one year at a town, under the journey's rules laid on it as the valley lays them.
static func _feasts(ov: Dictionary) -> Dictionary:
	var town := TownRhythm.with_feast_rules({"entity": 5, "tier": "town", "culture": "hearthfolk"}, ov)
	var out := {"holiday": 0, "observance": 0}
	for d in 360:
		var r := TownRhythm.feast_of(11, town, "hearthfolk", d, d + 1)
		if not r.is_empty():
			out[String(r["from"])] += 1
	return out


func _feast_rules() -> void:
	var got := {"as_it_is": _feasts({}), "core": _feasts({"culture.holiday_density": 0.0}), "long": _feasts({"culture.holiday_density": 2.0}),
		"none_small": _feasts({"culture.minor_observances": 0.0}), "often": _feasts({"culture.minor_observances": 2.0}), "fault": _feasts({"culture.holidays": 0.0})}
	u.check(got["core"]["holiday"] < got["as_it_is"]["holiday"] and got["core"]["holiday"] > 0 and got["long"]["holiday"] > got["as_it_is"]["holiday"],
		"JW10 the town keeps only the core holidays, or keeps every one longer", got)
	u.check(got["none_small"]["observance"] == 0 and got["none_small"]["holiday"] == got["as_it_is"]["holiday"] and got["often"]["observance"] > got["as_it_is"]["observance"] and got["as_it_is"]["observance"] > 0
		and got["fault"] == got["as_it_is"], "JW10 the small feast days: none, or oftener; planted: a misspelt rule changes nothing", got)


class FakeSession extends RefCounted:
	var active_settlement_id := 1
	var config_overrides: Dictionary = {}


func _caster() -> void:
	var got: Array = []
	for prev: String in ["none", "rare", "common", "everywhere"]:
		var fs := FakeSession.new()
		fs.config_overrides = {"magic.prevalence": prev}
		var c := ValleySpellCaster.new().setup({})
		c.bind_session(fs)
		root.add_child(c)
		var w: Dictionary = c.will_of(1)
		w["cur"] = 0.0
		w["last_cast"] = -1000.0
		c._regen_will(1.0)
		got.append([c.magic_silent(), snappedf(float(w["cur"]), 0.001)])
		c.free()
	u.check(got[0][0] and not got[1][0] and is_zero_approx(got[0][1]) and is_equal_approx(got[1][1] * 2.0, got[2][1]) and is_equal_approx(got[2][1] * 2.0, got[3][1]) and got[2][1] > 0.0,
		"JW06 how thick magic is: none, half, as before, twice", got)


func _villains() -> void:
	var snap := {"seed": 7, "day": 1, "home": 1, "realm": 1, "settlements": {1: {"x": 0, "z": 0, "unrest": 0.2, "name": "Home"}}, "realms": [{"id": 1, "leader": 0}],
		"notables": [], "lairs": []}
	for i in 60:
		(snap["notables"] as Array).append({"id": 100 + i, "name": "P%d" % i, "home": 1, "liege": 0, "role": ["priest", "commoner"][i % 2], "alive": true, "age": 40,
			"traits": [60, -60, -60, 60, 70, 60, -60, 60], "fame": 50})
	for k: int in 3:
		(snap["lairs"] as Array).append({"id": k + 1, "x": 1000 * (k + 1), "z": 0, "near": 1, "poi": "crypt", "occupant": ["raider_hold", "raider_hold", "sect_sanctum"][k], "species": "bandit"})
	var with := VillainRoll.new()
	with.cast(snap)
	var kinds := with.villains.values().map(func(r: Dictionary) -> String: return VillainRoll.role_slot_of(String(r["kind"])))
	var s2 := snap.duplicate(true)
	s2["kept_out"] = JourneyWilds.villains_kept_out({"factions.cults": "off", "factions.bandits": "off"})
	var without := VillainRoll.new()
	without.cast(s2)
	var left := without.villains.values().map(func(r: Dictionary) -> String: return VillainRoll.role_slot_of(String(r["kind"])))
	u.check((kinds.has("cult") or kinds.has("outlaw")) and not left.has("cult") and not left.has("outlaw") and s2["kept_out"] == ["cult", "outlaw"],
		"JW07 without cults and bandits none of their leaders rises where one did", [kinds, left])
