extends SceneTree
## Cloud DB part 3 (docs/cloud/db/LOOT.md): the loot rules and the theme's catalogue are sound, and every structural
## check catches its planted fault (a hoard that showers junk must fail).
##   LR1 the shipped rules and catalogue pass SiteLootCatalog.check for every kind (today's 13 and the kinds part's 12)
##   LR2 planted faults, each must turn the check red: a goods row that showers (60 of a thing), a room with three goods
##       stacks, an ordinary boss hoard past boss_cp_max, a grand hoard past the ceiling, a boss hoard with five things,
##       a unique with no past, a set with two pieces of one base, a kind with no boss hoard, a keepsake reward past
##       the cap, a value outside its tier band, an unknown tool, a dweller whose coin passes the room cap
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_loot_rules.gd

const KINDS := ["barrow", "catacomb", "cave", "mine", "ruin_hideout", "sunken_temple", "delve_hold", "spire", "sewer",
	"warren", "flooded_depth", "lava_depth", "lair", "crypt", "dragon_roost", "beast_nest", "insect_hive", "oubliette",
	"smugglers_cove", "haunted_manor", "ice_cavern", "fey_hollow", "cult_shrine", "siege_tunnel", "vault_library"]

var fails := 0
var passes := 0


func _ok(c: bool, what: String) -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	var base := SiteLootCatalog.get_default()
	_ok(base.ok(), "LR0 the rules and the catalogue load")
	var e := base.check(KINDS)
	for m: String in e:
		print("     " + m)
	_ok(e.is_empty(), "LR1 the shipped catalogue passes for all %d kinds (%d errors)" % [KINDS.size(), e.size()])
	var faults := {
		"junk shower (60 of a good)": func(r: Dictionary, c: Dictionary) -> void: ((c.goods.bandits.goods as Array)[0] as Dictionary)["count"] = [1, 60],
		"three goods stacks a room": func(r: Dictionary, c: Dictionary) -> void: r.rooms.hoard["goods"] = 3,
		"boss hoard past boss_cp_max": func(r: Dictionary, c: Dictionary) -> void: c.boss_hoards.barrow["cp"] = [400, 900],
		"grand hoard past the ceiling": func(r: Dictionary, c: Dictionary) -> void: c.boss_hoards.dragon_roost["cp"] = [2000, 9000],
		"boss hoard of five things": func(r: Dictionary, c: Dictionary) -> void: c.boss_hoards.cave["things"] = 5,
		"a unique with no past": func(r: Dictionary, c: Dictionary) -> void: c.uniques.u_coalbiter["past"] = "",
		"a true line that does not say who did it": func(r: Dictionary, c: Dictionary) -> void: c.history.h_slain["line"] = "It killed {victim}.",
		"no line for a world without a killing": func(r: Dictionary, c: Dictionary) -> void: c.history.erase("h_plain"),
		"a set of one base twice": func(r: Dictionary, c: Dictionary) -> void: ((c.sets.warden.pieces as Array)[1] as Dictionary)["base"] = "arm.open_helm",
		"a kind with no boss hoard": func(r: Dictionary, c: Dictionary) -> void: c.boss_hoards.erase("mine"),
		"a keepsake reward past the cap": func(r: Dictionary, c: Dictionary) -> void: c.keepsakes.k_marsh_ring["reward_cp"] = 5000,
		"a value outside its band": func(r: Dictionary, c: Dictionary) -> void: c.relics.r_jade_figure["value"] = 40.0,
		"an unknown tool": func(r: Dictionary, c: Dictionary) -> void: c.tools.t_grapnel["tool"] = "teleporter",
		"a dweller's coin past the room cap": func(r: Dictionary, c: Dictionary) -> void: c.goods.dragon["cp"] = 6.0,
		"a den paid like a deep delve": func(r: Dictionary, c: Dictionary) -> void: r.caps.bounty["den"] = [150, 100],
		"more draws than a room holds": func(r: Dictionary, c: Dictionary) -> void: r.rooms.relic["draws"] = 4,
	}
	var caught := 0
	for name: String in faults:
		var r: Dictionary = base.rules.duplicate(true)
		var c: Dictionary = base.cat.duplicate(true)
		(faults[name] as Callable).call(r, c)
		var bad := SiteLootCatalog.from_dicts(r, c).check(KINDS)
		var red := not bad.is_empty()
		caught += 1 if red else 0
		_ok(red, "LR2 planted fault caught: %s (%s)" % [name, bad[0] if red else "missed"])
	var pay := ["den", "hold", "delve", "deep_delve"].map(func(z: String) -> int: return SiteLoot.bounty_cp({size = z}, true, true))
	_ok(int(pay[1]) >= 75 and int(pay[1]) <= 120 and SiteLoot.bounty_cp({size = "hold"}, false, true) < int(pay[1]) and SiteLoot.bounty_cp({}, true, true) == 250,
		"LR3 a hold cleared is paid about as a good errand (75), by the size of the place: %s; a place on no roster as before" % str(pay))
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)
