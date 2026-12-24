extends SceneTree
## Cloud PR gate (QA AUDIT_8, section 3: "the seed every newcomer gets breaks the world's own rule"): who names no seed begins
## in a world that is what its card says.
##   FS01 every world on offer has a first seed, and on its first morning every promise of data/config/first_seeds.json holds
##   FS02 the cards offer it by themselves: choosing another world changes the seed in the box, until he types or rolls one
##   FS03 a typed seed stays, whichever world he then looks at; and a rolled one
##   FS04 PLANTED: The Old Empire's morning does not pass for Free Cities', nor the other way round
##   godot --headless --path game --script res://tests/pr/test_first_seeds.gd   (exit = failures; no valley, about a minute)

const U := preload("res://people/tests/t_util.gd")
const F := preload("res://tests/pr/pr_first_seeds.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var u: Object = U.new("first_seeds")
	var menu := await F.menu_of(self, "first_seeds_t")
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	for _i in 4:
		await process_frame
	var spin := menu.find_child("SeedSpin", true, false) as SpinBox
	var shown := {}
	var seen := {}
	for p: String in (FirstSeeds.doc()["worlds"] as Dictionary):
		(menu.find_child("RealmCard_" + p, true, false).find_child("Choose", true, false) as Button).pressed.emit()
		await process_frame
		shown[p] = [int(spin.value), menu.schema_config.active_seed, FirstSeeds.seed_for(p)]
		seen[p] = F.morning(menu, p, 0)
		var no := FirstSeeds.broken(p, seen[p])
		u.check(FirstSeeds.seed_for(p) > 0 and no.is_empty(), "FS01 %s is what its card says" % p, [FirstSeeds.seed_for(p), no, seen[p]])
	u.check(shown.values().all(func(r: Array) -> bool: return r[0] == r[2] and r[1] == r[2]), "FS02 each card brings its own first seed", shown)
	spin.value = 4711
	(menu.find_child("RealmCard_dark_age", true, false).find_child("Choose", true, false) as Button).pressed.emit()
	await process_frame
	var typed := [int(spin.value), menu.schema_config.active_seed]
	(menu.find_child("RerollSeedButton", true, false) as Button).pressed.emit()
	var rolled := menu.schema_config.active_seed
	(menu.find_child("RealmCard_old_empire", true, false).find_child("Choose", true, false) as Button).pressed.emit()
	await process_frame
	u.check(typed == [4711, 4711] and rolled != 4711 and menu.schema_config.active_seed == rolled, "FS03 his own seed stays", [typed, rolled, menu.schema_config.active_seed])
	u.check(not FirstSeeds.broken("free_cities", seen["old_empire"]).is_empty() and not FirstSeeds.broken("old_empire", seen["free_cities"]).is_empty(),
		"FS04 PLANTED: one world does not pass for the other", [FirstSeeds.broken("free_cities", seen["old_empire"]), FirstSeeds.broken("old_empire", seen["free_cities"])])
	quit(u.finish())
