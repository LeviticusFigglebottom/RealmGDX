class_name TownParts
extends RefCounted
## Cloud CT: the parts of town life that are code, not data (docs/cloud/ct/TOWN_LIFE.md section 4). One line per part,
## sorted by name, so parallel parts each touch one line. A part is an Object with any of:
##   handle(tl, lv, biz, act, ctx) -> {ok, text, effects}   an act whose `handler` is the part's name
##   choose(tl, lv, biz, id) -> Dictionary                   a card choice whose id starts with "<name>:"
##   extra_choices(tl, lv, biz, st) -> Array                 choices added to every business's main card
##   extra_body(tl, lv, biz, st) -> String                   words above the greeting on every business's main card
##   after_act(tl, lv, biz, act, role, won) -> String        what it makes of an act that was done, in words
##   price_bp(tl, lv, biz) -> int                            basis points added to that business's prices
##   about_more(tl, lv, sid) -> Array                       lines added to what a town's keepers say of it (TownAbout)
##   rhythm_at(tl, lv, sid) -> Dictionary                    (the rhythm part only) the town's day
##   eve_line(tl, lv) -> String                              what the dusk bell says instead of its own words
##   part_candidates(tl, lv, pos), part_prompt(tl, lv, id), part_open(tl, lv, id)   things of its own to walk up to
##   decorate_talk(tl, lv, out, key), answer(tl, lv, choice)   rows "<name>:..." in a resident's own talk (ValleyTalk)
##   tick(tl, lv, dt)                                        on the valley's frame


const TownLocks := preload("res://world/townlife/parts/town_locks.gd")


static func register_all(tl: Object) -> void:
	(tl as Object).call(&"add_handler", "about", TownAbout.new())  # cloud CT: ask a keeper about the town (parts/town_about.gd)
	(tl as Object).call(&"add_handler", "arena", TownArena.new())  # cloud CT: bouts, betting, the champion (parts/town_arena.gd)
	(tl as Object).call(&"add_handler", "bank", TownBank.new())  # cloud CT: deposits, loans, letters of credit, the vault (parts/town_bank.gd)
	(tl as Object).call(&"add_handler", "blessing", TownBlessing.new())  # cloud CT: what a prayer gives, once a day (parts/town_blessing.gd)
	(tl as Object).call(&"add_handler", "board", TownBoard.new())  # cloud CT: the board on a country square, where things are, what sells where (parts/town_board.gd)
	(tl as Object).call(&"add_handler", "brew", TownBrew.new())  # cloud CT: the alchemist's bench through StationCraft (parts/town_brew.gd)
	(tl as Object).call(&"add_handler", "city", TownCity.new())  # lane N: a town's people by the hours of its houses, its quarters, its hard days (parts/town_city.gd)
	(tl as Object).call(&"add_handler", "election", TownElection.new())  # cloud CT: the hustings, the ballot and the count (parts/town_election.gd)
	(tl as Object).call(&"add_handler", "evening", TownEvening.new())  # lane N: the inn of an evening, who sits there and what is told (parts/town_evening.gd)
	(tl as Object).call(&"add_handler", "fair", TownFair.new())  # cloud CT: the season's fair, its butts and its ring (parts/town_fair.gd)
	(tl as Object).call(&"add_handler", TownGuild.PART, TownGuild.new())  # cloud X: what a guild's badge is worth (parts/town_guild.gd)
	(tl as Object).call(&"add_handler", TownFronts.PART, TownFronts.new())  # cloud CT: signs and counters before the doors of a country town (parts/town_fronts.gd)
	(tl as Object).call(&"add_handler", "hamlet", TownHamlet.new())  # cloud MQ: prices after a hamlet's matter (parts/town_hamlet.gd)
	(tl as Object).call(&"add_handler", "horses", TownHorses.new())  # lane N: the horse market on a town's market day (parts/town_horses.gd)      # theme-lint: ok (part id)
	(tl as Object).call(&"add_handler", TownLocks.PART, TownLocks.new())  # cloud X: back doors and boxes, by pick, key or a blow (parts/town_locks.gd)
	(tl as Object).call(&"add_handler", "matter", TownMatter.new())  # cloud CT: what is going on in a town, over days; the regular's usual (parts/town_matter.gd)
	(tl as Object).call(&"add_handler", "duty", TownDuty.new())  # cloud PR: the day's work of one who serves a household (parts/town_duty.gd)
	(tl as Object).call(&"add_handler", "kin", TownKin.new())  # cloud PR: somebody of the past the player chose, on the first evening (parts/town_kin.gd)
	(tl as Object).call(&"add_handler", "own", TownOwn.new())  # cloud CT: buy or found a business (parts/town_own.gd)
	(tl as Object).call(&"add_handler", "penance", TownPenance.new())  # cloud CT: confession, and what takes a little off a bad name (parts/town_penance.gd)
	(tl as Object).call(&"add_handler", TownPledge.PART, TownPledge.new())  # cloud X: leave something for coin (parts/town_pledge.gd)
	(tl as Object).call(&"add_handler", TownPrides.PART, TownPrides.new())  # cloud CT: what a country town is proud of, on its square (parts/town_prides.gd)
	(tl as Object).call(&"add_handler", "rhythm", TownRhythm.new())  # cloud CT: market days, feasts, curfew, bells (parts/town_rhythm.gd)
	(tl as Object).call(&"add_handler", "school", TownSchoolPart.new())  # cloud SK: who keeps a house and teaches (parts/town_school.gd)
	(tl as Object).call(&"add_handler", "road", TownRoad.new())  # cloud W: the days the long carts stand in one place of the country (parts/town_road.gd)
	(tl as Object).call(&"add_handler", TownStand.PART, TownStand.new())  # cloud W: a day behind his own stall on the square (parts/town_stand.gd)
	(tl as Object).call(&"add_handler", TownSavedFor.PART, TownSavedFor.new())  # cloud W: a thing of the place worth saving for (parts/town_saved_for.gd)
	(tl as Object).call(&"add_handler", "service", TownDuties.new())  # cloud W: forge, kitchen and still at the town's own houses, by role (parts/town_duties.gd)
	(tl as Object).call(&"add_handler", TownStables.PART, TownStables.new())  # cloud WE: horses in every town: bought, borrowed, left in care (parts/town_stables.gd)
	(tl as Object).call(&"add_handler", TownTables.PART, TownTables.new())  # cloud CT: mugs and food before who sits at an inn's table (parts/town_tables.gd)
	(tl as Object).call(&"add_handler", TownWorks.PART, TownWorks.new())  # cloud PR: the crown's works, on the board and from the keepers (parts/town_works.gd)
	(tl as Object).call(&"add_handler", TownRiot.PART, TownRiot.new())  # cloud PR: a hungry town before its granary (parts/town_riot.gd)
	(tl as Object).call(&"add_handler", TownTrial.PART, TownTrial.new())  # cloud PR: whoever spoke for it before the bench (parts/town_trial.gd)
	(tl as Object).call(&"add_handler", "visitors", TownVisitors.new())  # cloud CT: three traders from away on market day (parts/town_visitors.gd)
