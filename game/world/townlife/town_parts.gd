class_name TownParts
extends RefCounted
## Cloud CT: the parts of town life that are code, not data (docs/cloud/ct/TOWN_LIFE.md section 4). One line per part,
## sorted by name, so parallel parts each touch one line. A part is an Object with any of:
##   handle(tl, lv, biz, act, ctx) -> {ok, text, effects}   an act whose `handler` is the part's name
##   choose(tl, lv, biz, id) -> Dictionary                   a card choice whose id starts with "<name>:"
##   extra_choices(tl, lv, biz, st) -> Array                 choices added to every business's main card
##   extra_body(tl, lv, biz, st) -> String                   words above the greeting on every business's main card
##   price_bp(tl, lv, biz) -> int                            basis points added to that business's prices
##   about_more(tl, lv, sid) -> Array                       lines added to what a town's keepers say of it (TownAbout)
##   rhythm_at(tl, lv, sid) -> Dictionary                    (the rhythm part only) the town's day
##   eve_line(tl, lv) -> String                              what the dusk bell says instead of its own words
##   part_candidates(tl, lv, pos), part_prompt(tl, lv, id), part_open(tl, lv, id)   things of its own to walk up to
##   decorate_talk(tl, lv, out, key), answer(tl, lv, choice)   rows "<name>:..." in a resident's own talk (ValleyTalk)
##   tick(tl, lv, dt)                                        on the valley's frame


static func register_all(tl: Object) -> void:
	var zzt := Time.get_ticks_usec()
	(tl as Object).call(&"add_handler", "about", TownAbout.new())  # cloud CT: ask a keeper about the town (parts/town_about.gd)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:20")
	(tl as Object).call(&"add_handler", "arena", TownArena.new())  # cloud CT: bouts, betting, the champion (parts/town_arena.gd)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:21")
	(tl as Object).call(&"add_handler", "bank", TownBank.new())  # cloud CT: deposits, loans, letters of credit, the vault (parts/town_bank.gd)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:22")
	(tl as Object).call(&"add_handler", "blessing", TownBlessing.new())  # cloud CT: what a prayer gives, once a day (parts/town_blessing.gd)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:23")
	(tl as Object).call(&"add_handler", "board", TownBoard.new())  # cloud CT: the board on a country square, where things are, what sells where (parts/town_board.gd)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:24")
	(tl as Object).call(&"add_handler", "brew", TownBrew.new())  # cloud CT: the alchemist's bench through StationCraft (parts/town_brew.gd)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:25")
	(tl as Object).call(&"add_handler", "city", TownCity.new())  # lane N: a town's people by the hours of its houses, its quarters, its hard days (parts/town_city.gd)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:26")
	(tl as Object).call(&"add_handler", "election", TownElection.new())  # cloud CT: the hustings, the ballot and the count (parts/town_election.gd)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:27")
	(tl as Object).call(&"add_handler", "fair", TownFair.new())  # cloud CT: the season's fair, its butts and its ring (parts/town_fair.gd)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:28")
	(tl as Object).call(&"add_handler", "hamlet", TownHamlet.new())  # cloud MQ: prices after a hamlet's matter (parts/town_hamlet.gd)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:29")
	(tl as Object).call(&"add_handler", "horses", TownHorses.new())  # lane N: the horse market on a town's market day (parts/town_horses.gd)      # theme-lint: ok (part id)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:30")
	(tl as Object).call(&"add_handler", "matter", TownMatter.new())  # cloud CT: what is going on in a town, over days; the regular's usual (parts/town_matter.gd)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:31")
	(tl as Object).call(&"add_handler", "duty", TownDuty.new())  # cloud PR: the day's work of one who serves a household (parts/town_duty.gd)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:32")
	(tl as Object).call(&"add_handler", "kin", TownKin.new())  # cloud PR: somebody of the past the player chose, on the first evening (parts/town_kin.gd)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:33")
	(tl as Object).call(&"add_handler", "own", TownOwn.new())  # cloud CT: buy or found a business (parts/town_own.gd)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:34")
	(tl as Object).call(&"add_handler", "penance", TownPenance.new())  # cloud CT: confession, and what takes a little off a bad name (parts/town_penance.gd)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:35")
	(tl as Object).call(&"add_handler", "rhythm", TownRhythm.new())  # cloud CT: market days, feasts, curfew, bells (parts/town_rhythm.gd)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:36")
	(tl as Object).call(&"add_handler", "service", TownDuties.new())  # cloud W: forge, kitchen and still at the town's own houses, by role (parts/town_duties.gd)
	zzt = LoadTrace.zz(zzt, "town_parts.gd register_all:37")
	(tl as Object).call(&"add_handler", "visitors", TownVisitors.new())  # cloud CT: three traders from away on market day (parts/town_visitors.gd)
