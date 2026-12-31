extends SceneTree
## A boss is dead: what the player reads of it. One box (the fight's own line, DbBossLive); the rest is written into the
## journal, in plain words, with his own name.
##   FW1  a boss killed live: both lines are in the journal and none comes up over the fight's own line
##   FW2  the lines name the hero, and neither the handle he was joined under nor the relic's inner name in brackets
##   FW3  a boss the simulation alone knows (a co-op table) is still told on the screen
##   FW4  a sword with a deed has its short name in the quick bar and everywhere; the deed stands on its card
##   PLANT (FIGHT_PLANT=1: the kill is taken for one nobody saw) FW1 must go red
##   godot --headless --path game --script res://tests/ui/test_a_fight_won.gd

const U := preload("res://people/tests/t_util.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")


func _initialize() -> void:
	var u: RefCounted = U.new("a_fight_won")
	PlayerWords.set_hero_name(0, "Wynn Ashby")
	for live: bool in [true, false]:
		var sim := BossEncounterSim.new(77, 2880, 100)
		var nf := NoticeFeed.new(true)
		sim.attach_notice_feed(nf)
		var led := ItemLedger.new(null, 77, 100, 2880)
		nf.register_slot(0)
		led.join_player(0, 1000, "Traveller 0")
		sim.join_slot(0, 1000, "Traveller 0")
		var key := "site:barrow" if live and OS.get_environment("FIGHT_PLANT") == "" else ""
		var r := sim.record_live_kill(key, "barrow_wight", "Beornoth Under-Lord", "Under-Lord", "the Hollowbone Barrow", 0)
		var c := sim.claim_relic(0, int(r.get("boss_id", 0)), led)
		u.check(bool(r.ok) and bool(c.ok), "FW1 he is dead and his sword is taken", [r, c])
		var toasts := nf.get_toasts(0)
		if not live:
			u.check(toasts.size() >= 1, "FW3 a boss only the simulation knows is told on the screen", toasts.size())
			continue
		u.check(toasts.is_empty(), "FW1 no box comes up over the fight's own line", toasts.size())
		var told: Array[String] = []
		for j: Dictionary in nf.get_journal(0):
			told.append(PlayerWords.our_names(String(j.get("text", ""))))
		print("  the journal: ", told)
		u.check(told.size() == 2, "FW1 the journal has both", told.size())
		var all := " ".join(told)
		u.check(all.contains("Beornoth Under-Lord fell at the Hollowbone Barrow, by the hand of Wynn Ashby."), "FW2 who fell, where, and by whom", all)
		u.check(all.contains("Wynn Ashby carries the ") and not all.contains("[") and not all.contains("Traveller") and not all.contains("{"), "FW2 no handle, no name in brackets", all)
	var data := CraftingData.new()
	var it := GearMaker.make(data, "wpn.short.dagger", GearMaker.context(null, 1000))
	var plain := GearCatalog.title(it)
	it.record_slay(data, "Beornoth Under-Lord", 10, 1, 1000, "Traveller 0", "the Hollowbone Barrow")
	u.check(it.display_name.contains("(Slew "), "FW4 the record itself keeps the deed in the name", it.display_name)
	u.check(not GearCatalog.plain(it).contains("(") and GearCatalog.plain(it) != "", "FW4 a notice, a talk and a trade row call it by its short name too", GearCatalog.plain(it))
	u.check(GearCatalog.title(it) == plain and plain != "", "FW4 the short name is the name it had", [plain, GearCatalog.title(it)])
	var story := " ".join(preload("res://ui/items/item_card.gd").story(it, 0))
	u.check(story.contains("Slew Beornoth Under-Lord at the Hollowbone Barrow"), "FW4 its card tells the deed", story)
	quit(u.finish())
