extends SceneTree
## Cloud DB: what is read at the mouth and what waits in the first room agree (docs/cloud/db/DIFFICULTY.md "The reading and the
## first room"; QA: "well within your strength", dead in twelve seconds by giant termites). All 25 kinds at tier 1:
##   FR1  no dweller but the boss brings more than the tier's band, what its venom takes after the bite counted
##   FR2  the first fight of a new hero who only strikes (reads no tell, never guards, takes nothing): where the mouth says
##        "well within your strength" it leaves him standing
##   FR3  the reading looks at who lives there: a place with a pack beyond its tier is read as worse than its tier
##   planted: FF1 without the venom counted the termite is over the band; FF2 a pack of five in the first room that nobody
##        reads fells him, and the reading that looks says so
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_first_room.gd

const TIER := 1
const SEEDS := [11, 29]

var _passed := 0
var _failed := 0


func _ok(id: String, cond: bool, what: String, got: Variant = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] [%s] %s%s" % ["PASS" if cond else "FAIL", id, what, (" -- " + str(got)) if str(got) != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


static func plan_of(kind: String, s: int) -> Dictionary:
	var rec := SiteDungeonRecord.from_dict({site_id = "fr_%s_%d" % [kind, s], seed = 7000 + s * 131, kind = kind, tier = TIER})
	rec["size"] = "den" if SiteSize.band_of_tier(SiteDungeonPlanner.rules(), TIER) != "" and s == SEEDS[0] else "hold"
	return SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))


## What a plain blow of each dweller weighs, its venom with it, over the band: [species, weight].
static func over_band(species: Array, md: MonsterData) -> Array:
	var band := DelveNumbers._band_of(TIER)
	var out: Array = []
	for sid: String in species:
		var ai := MonsterAI.new(1, 1, md.resolve_species(sid), md)
		var tn := EncounterTuning.kind(String(ai.species_data.get("archetype_id", "")))
		if tn.has("damage"):
			ai.species_data = ai.species_data.duplicate(true)
			(ai.species_data["stats"] as Dictionary)["damage"] = float(tn.damage)
		DelveNumbers.dweller_band([{id = "g", ai = ai}], TIER, "")
		var keep := DelveNumbers.count_venom
		DelveNumbers.count_venom = true
		var w := float((ai.species_data.stats as Dictionary).damage) + DelveNumbers.venom_of(ai.species_data)
		DelveNumbers.count_venom = keep
		if w > band.y + 0.01 or ai.max_hp > band.x + 0.01:
			out.append([sid, snappedf(w, 0.1)])
	return out


func _run() -> void:
	print("== test_db_first_room ==")
	var cfg := DelveBotRun.config().duplicate(true)
	var plain: Dictionary = (cfg.skills.novice as Dictionary).duplicate(true)
	plain.merge({read_tell = 0.0, drink_at = 0.0, bind_at = 0.0, retreat_at = 0.0, pick = "nearest", wander_back = 0.0}, true)
	(cfg.skills as Dictionary)["plain"] = plain
	var prof := DelveSettings.profile(DelveSettings.default_id())
	var plans: Array = []
	var who := {}
	for kind: String in (SiteDungeonPlanner.theme_kinds().kinds as Dictionary).keys():
		for s: int in SEEDS:
			var p := plan_of(kind, s)
			plans.append(p)
			for pk: Dictionary in p.occupants.packs:
				if String(pk.role) != "boss":
					who[String(pk.species)] = true
	var md := DelveDanger.monsters()
	var over := over_band(who.keys(), md)
	_ok("FR1", over.is_empty() and who.size() > 20, "%d kinds of dweller at tier %d keep to its band, venom and all" % [who.size(), TIER], over if not over.is_empty() else "")
	DelveNumbers.count_venom = false
	var over2 := over_band(["giant_termite"], md)
	DelveNumbers.count_venom = true
	_ok("FF1", not over2.is_empty(), "planted: with its venom left out the termite is over it", over2)
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	var fell: Array = []
	var fought := 0
	var calm := 0
	var least := 1.0
	var skill := maxi(8, DelveLive.skill_of(vs, 0))      # what a New Journey's own hero has in his best weapon
	var arm := DelveLive.arm_of(vs, 0)
	print("  he reads it with skill %d, his weapon wounds by %s" % [skill, arm])
	for p: Dictionary in plans:
		var r := DelveDanger.reading(p, prof, 1, skill, "", arm)
		var got := first(world, p, cfg)
		if got.is_empty() or bool(got.boss):
			continue                              # (a boss is no first room: who reads nothing loses to every one, test_db_boss_duels)
		fought += 1
		if int(r.band) == 0:
			calm += 1
			least = minf(least, 1.0 - float(got.lost))
		print("  | %s | %s | %s | %s | %.0f s | %d%% lost%s |" % [p.site_id, String(p.size), String(r.danger_line), " ".join(PackedStringArray(got.who)), float(got.s), roundi(100.0 * float(got.lost)), ", fell" if bool(got.fell) else ""])
		if int(r.band) == 0 and bool(got.fell):
			fell.append("%s: %s" % [p.site_id, str(got.who)])
	_ok("FR2", fell.is_empty() and fought >= 35 and calm >= 20, "%d first fights by one who only strikes, %d of them called well within his strength: those he survives (at worst %d%% left)" % [fought, calm, roundi(100.0 * least)], fell if not fell.is_empty() else "")
	# FR3 / FF2: the hive with five of the dead host in every hall
	var bad: Dictionary = plan_of("insect_hive", SEEDS[1]).duplicate(true)
	bad.site_id = "fr_bad"
	for pk: Dictionary in bad.occupants.packs:
		if String(pk.role) != "boss":
			pk.species = "skeleton_host"
			pk.count = [5, 5]
	var fair: Dictionary = plan_of("insect_hive", SEEDS[1])
	DelveNumbers.keep_crowd = false                 # (as strong as the place, so but two of the five would come)
	var rb := DelveDanger.reading(bad, prof, 1, skill, "", arm)
	var rf := DelveDanger.reading(fair, prof, 1, skill, "", arm)
	var g := first(world, bad, cfg)
	DelveNumbers.keep_crowd = true
	_ok("FR3", int(rb.band) > int(rf.band), "five of the dead host in a hall are read: \"%s\" (as it is: \"%s\")" % [rb.danger_line, rf.danger_line])
	_ok("FF2", bool(g.get("fell", false)), "planted: and they fell him", g)
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)


## The first fight of plan `p`: {who, s, lost, fell}, {} when he met nobody.
func first(world: DelveBotWorld, p: Dictionary, cfg: Dictionary) -> Dictionary:
	world.set_sites([{site_id = String(p.site_id), plan = p, slot = 1}])
	var bot := DelveBot.new(world, String(p.site_id), "plain", cfg, {}, 7)
	bot.only_first = true
	return bot.run().first_fight
