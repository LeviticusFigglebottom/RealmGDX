class_name M5QuestCatalog
extends RefCounted
## M5 Full 12-Kind Situation & 40-Beat Template Catalog, Schema Validator & Token-Safe Renderer.
## Loads every registry in `data/quests/`, `data/config/schema.json` (quest/tone knobs),
## and `data/themes/fantasy/quests/` strictly read-only via canonical DataRoot & ChronicleFormat.
## Zero RNG; zero raw schema `doc` leaks; 100% diegetic fantasy prose.

const _DataRoot = preload("res://core/data_root.gd")
const _ThemeData = preload("res://themes/theme_data.gd")
const _TextFormat = preload("res://core/chronicle_format.gd")

## The 12 v1 Situation kinds from GAME_PLAN §4.8 & SIM_CONTRACT §6.11 (core_index 0..11).
const CORE_12_SITUATION_KINDS: Array[String] = [
	"shortage",
	"feud",
	"threat",
	"debt",
	"missing_person",
	"succession",
	"plot_forming",
	"caravan_missing",
	"ambition_blocked",
	"heresy",
	"siege",
	"lost_item",
]

## Extended kinds in data/quests/situation_kinds.json (contract-owned `fire` + requested `opportunity`).
const EXTENDED_SITUATION_KINDS: Array[String] = [
	"fire",
	"opportunity",
]

const SITUATION_TO_QUEST_KIND := {
	"shortage": "relieve_shortage",
	"feud": "end_feud",
	"threat": "clear_threat",
	"debt": "settle_debt",
	"missing_person": "find_missing",
	"succession": "shape_succession",
	"plot_forming": "unmask_plot",
	"caravan_missing": "recover_caravan",
	"ambition_blocked": "break_deadlock",
	"heresy": "answer_heresy",
	"siege": "break_siege",
	"lost_item": "recover_heirloom",
	"fire": "fight_fire",
	"opportunity": "seize_opportunity",
}

const BASIC8_GOODS: Array[String] = [
	"grain", "meat_fish", "timber", "stone", "iron", "tools_weapons", "cloth", "luxury"
]

const GOOD_TO_TAG := {
	"grain": "food",
	"meat_fish": "food",
	"timber": "fuel",
	"stone": "build",
	"iron": "metal",
	"tools_weapons": "tool",
	"cloth": "cloth",
	"luxury": "luxury",
}

## Diegetic fantasy quest specs for the 6 new M5 core kinds (+ fire & opportunity)
## whose `quest_kinds` text entries do not yet exist in `quest_kinds_m4.json` / `text_kinds.json`.
const M5_EXTRA_QUEST_SPECS := {
	"shape_succession": {
		"situation_kind": "succession",
		"titles": ["The Empty Chair of #place#", "Who Wears the Seal", "Claimants at #place#"],
		"objective": "Settle who claims the seat of #place# before the realm fractures.",
		"offers": {
			"duty": [
				"The old lord's seal sits unclaimed in #place#, and three rival banners gather on the road. Help us see an orderly successor crowned.",
				"The court of #place# is split down the middle. Speak for a claimant, or bring them to terms before steel settles it."
			],
			"worry": [
				"If #subject0# and #subject1# come to blows over #place#, the common folk will pay in burned roofs.",
				"Soldiers are marching from both directions toward #place#. We need a hand steady enough to choose or broker a peace."
			]
		},
		"thanks": [
			"The herald has cried the name across #place#, and the banners are lowered in peace.",
			"You kept the hall of #place# from drowning in civil strife. The court will remember."
		],
		"moot": [
			"The council voted by law at dawn, and #subject0# took the seat before you intervened.",
			"One claimant withdrew overnight, leaving #place# under a new banner without your hand."
		],
		"approaches": {
			"mediate": "Bring #subject0# and #subject1# to one table and broker a shared succession pact.",
			"fight": "Back #subject0# in the yard and drive the rival faction's retainers out of #place#.",
			"deceive": "Forge a sealed codicil in #place# to swing the council's vote for coin.",
			"expose": "Uncover the rival claimant's quiet bribes and lay the ledger before the #official#."
		}
	},
	"unmask_plot": {
		"situation_kind": "plot_forming",
		"titles": ["Whispers in the Back Room", "Knives Beneath #place#", "The Sealed Rota"],
		"objective": "Uncover the conspiracy gathering in #place# and decide its fate.",
		"offers": {
			"duty": [
				"Someone in #place# has been buying forty spears and asking which nights the gate stands unbarred. Find who leads them.",
				"Lamplight burns in the old cellar of #place# after curfew, and half the watch looks away. Bring me proof."
			],
			"worry": [
				"A half-burned letter naming folk of #place# turned up in the gutter. Stop whatever is planned for the feast.",
				"The #official# and the watch-captain no longer speak in public. Something foul is ripening in #place#."
			]
		},
		"thanks": [
			"The cellars of #place# are quiet tonight, and the watch holds the keys again.",
			"Because of your proof, the feast in #place# passed without a single blade drawn."
		],
		"moot": [
			"A nervous plotter lost heart and confessed to the watch in #place# before dusk.",
			"The garrison traced the spear-crates to #place# and rounded up the ring without you."
		],
		"approaches": {
			"expose": "Carry the conspirators' cipher and witness marks straight to the #official#.",
			"fight": "Break into the midnight cellar in #place# and scatter the plotters by force.",
			"side_with_other": "Strike a quiet bargain with #subject1# and take a conspirator's share of silver.",
			"persuade": "Talk the wavering conspirators down before blood is spilled in #place#."
		}
	},
	"break_deadlock": {
		"situation_kind": "ambition_blocked",
		"titles": ["The Mill and the Grudge", "A Closed Door in #place#", "The Stubborn Bargain"],
		"objective": "Resolve the deadlock between #wanting# and #subject# in #place#.",
		"offers": {
			"duty": [
				"#wanting# has tried three honest offers for the holding in #place#, and #subject# laughs each one out of the square.",
				"Unless someone steps between #wanting# and #subject#, ambition in #place# will curdle into arson."
			],
			"worry": [
				"#subject# now sleeps with a cudgel by the bed, and #wanting# was seen buying lamp oil in #place#.",
				"This stubborn quarrel over the mill is stalling trade across #place#. Settle it one way or another."
			]
		},
		"thanks": [
			"The deed is signed in ink instead of ash, and the wheel turns again in #place#.",
			"Both parties have walked away from the brink — #place# breathes easier for it."
		],
		"moot": [
			"Old #subject# finally sold the lease to a passing merchant, leaving #wanting# empty-handed.",
			"#wanting# found a new venture downriver and dropped the quarrel in #place#."
		],
		"approaches": {
			"mediate": "Broker a fair partnership or buyout terms that preserve both sides' pride.",
			"threaten": "Lean hard on #subject# until the stubborn lease is surrendered.",
			"bribe": "Slip silver to the #official# to redraw the boundary mark in #wanting#'s favour.",
			"pay": "Make up the gap in coin yourself so the bargain closes cleanly."
		}
	},
	"answer_heresy": {
		"situation_kind": "heresy",
		"titles": ["Voices at the Standing Stones", "The Defaced Shrine", "Ashes and Hymns"],
		"objective": "Settle the breach of faith troubling #place# before mobs take to the lane.",
		"offers": {
			"duty": [
				"A preacher at the stones outside #place# draws half the choir away, and the wayshrine has been defaced. Restore order.",
				"Pamphlets pass hand to hand through #place#, and talk of a pyre grows louder every evening."
			],
			"mercy": [
				"The temple watch has written out lists in #place#. Speak for reason before innocent neighbours burn.",
				"Folk are frightened in #place#, and frightened folk reach for torches. Find the truth behind the sermons."
			]
		},
		"thanks": [
			"The lanterns burn calmly at the shrine of #place# once more, and the crowd has gone home.",
			"Peace has returned to the churchyard of #place# without a pyre being lit."
		],
		"moot": [
			"A wandering inquisitor rode into #place# at dawn and settled the matter with an iron seal.",
			"The preacher moved on down the pilgrim road, and #place# settled back into quiet custom."
		],
		"approaches": {
			"sanctify": "Reconsecrate the wayshrine of #place# and broker formal tolerance for peaceful folk.",
			"fight": "Scatter the militant zealots gathering at #rite_site# by force of arms.",
			"deceive": "Plant forged writs to cover the secret circle and pocket their gratitude.",
			"expose": "Name the true desecrator before the #official# so the parish stops blaming the innocent."
		}
	},
	"break_siege": {
		"situation_kind": "siege",
		"titles": ["Banners on the Ridge", "The Closed Gate of #place#", "Rations Behind the Wall"],
		"objective": "Lift the siege tightening around #place# or decide who holds the gate.",
		"offers": {
			"duty": [
				"Tents ring the walls of #place#, the aqueduct is cut, and the gate will not hold another week. Break the cordon.",
				"Our captain counts every remaining arrow in #place#. Bring relief, strike their camp, or win us terms."
			],
			"plea": [
				"The last loaf in #place# sold for a silver piece today. Help us break this ring before the walls fall.",
				"Families from the outlying farms are packed behind our gate. End the siege of #place#."
			]
		},
		"thanks": [
			"The banners on the ridge are gone, and the gates of #place# stand unbarred to the morning road.",
			"Carts of #good# roll into #place# again — you broke the ring when the walls were failing."
		],
		"moot": [
			"A relief column crested the south ridge at dawn and drove the besiegers away from #place#.",
			"Envoys sealed a truce at the camp tent, lifting the siege of #place# before you reached the gate."
		],
		"approaches": {
			"deliver": "Smuggle #good# through the east drain and broker a truce that buys #place# safe terms.",
			"fight": "Lead a dawn sally from #place# to smash the besieging command banner.",
			"side_with_other": "Take the besieger's silver and unbar the postern gate of #place# after midnight.",
			"sabotage": "Burn the besiegers' supply wagons under cover of dark so their camp dissolves."
		}
	},
	"recover_heirloom": {
		"situation_kind": "lost_item",
		"titles": ["The Missing Keepsake", "Trail of the #item#", "What Changed Hands"],
		"objective": "Trace #giver#'s #item# through #place# and decide where it belongs.",
		"offers": {
			"worry": [
				"My family's #item# vanished from #place# three nights past, and a fence in town has been boasting of a fine piece.",
				"That #item# carries three generations of memory in #place#. Bring it back before a pedlar carries it past the border."
			],
			"duty": [
				"A relic tied to #place# was taken in the night. Trace who holds it and return it before the feast.",
				"Someone is auctioning #giver#'s #item# behind the #tavern# tonight. Recover it before it disappears for good."
			]
		},
		"thanks": [
			"You brought the #item# home to #place# intact — its story stays where it belongs.",
			"#giver# clasped the #item# with shaking hands and counted out your silver on the spot."
		],
		"moot": [
			"The town watch caught the fence near the #tavern# and returned the #item# to #giver# before you arrived.",
			"The pedlar pawned the #item# back in #place#, and #giver# bought it straight off the shelf."
		],
		"approaches": {
			"persuade": "Track the current holder in #place# and buy or talk the #item# back peacefully.",
			"fight": "Corner the thieves behind the #tavern# and take the #item# back by steel.",
			"steal": "Lift the #item# cleanly in the dark — or fence it to a rival bidder for triple coin.",
			"expose": "Hand the pawnbroker's ledger to the watch so the #item# is seized lawfully."
		}
	},
	"fight_fire": {
		"situation_kind": "fire",
		"titles": ["Sparks Over #place#", "The Bucket Chain", "Embers in the Thatch"],
		"objective": "Quench the blaze spreading through #place# and trace who sparked it.",
		"offers": {
			"plea": [
				"The bell is ringing over #place# and the #building# roof is catching fast. Grab a bucket or cut a firebreak!",
				"Sparks are jumping the lane in #place# — help save the street before the whole quarter turns to ash."
			]
		},
		"thanks": [
			"Wet thatch steams over #place#, and half the street still stands because you held the line.",
			"The embers are dead in #place#, and the folk are already stacking timber to rebuild."
		],
		"moot": [
			"A sudden downpour and the wardens' bucket chain doused the blaze in #place#.",
			"The watch pulled down the shed in time and saved the lane without you."
		],
		"approaches": {
			"labour": "Haul buckets from the well and cut a clean firebreak before the lane catches.",
			"rescue": "Charge into the smoke-filled #building# to pull trapped folk clear.",
			"sabotage": "Let the rival's storehouse burn and strip what falls out of the ash.",
			"expose": "Trace the soot-stained cuffs to name the arsonist before the #official#."
		}
	},
	"seize_opportunity": {
		"situation_kind": "opportunity",
		"titles": ["A Map Half-Torn", "The Prize of #place#", "Word in the Taproom"],
		"objective": "Follow the rumour spreading through #place# before a rival claims the prize.",
		"offers": {
			"worry": [
				"Half a map and a tall tale are making the rounds at the #tavern# in #place# — worth a look if you beat #rival# to it.",
				"The fair in #place# puts up #prize# this week, and #rival# boasts nobody can take it."
			]
		},
		"thanks": [
			"The taproom in #place# raises a cup to your win — and #rival# pays for the round.",
			"The rumour proved truer than anyone expected, and the prize rests in your hands."
		],
		"moot": [
			"#rival# got there ahead of you and paraded the prize down the high street of #place#.",
			"The festival closed at sundown, and the chance slipped past #place# until next year."
		],
		"approaches": {
			"persuade": "Win the fair contest cleanly and trade honestly for the missing half of the trail.",
			"fight": "Drive off the beasts guarding the old ruin outside #place# and claim the hoard.",
			"deceive": "Rig the wager at the #tavern# or slip past #rival# with a false lead.",
			"expose": "Expose the rigged bout before the organiser and claim the honest winner's purse."
		}
	},
}

## Diegetic beat prose fallbacks for template beats that have no dedicated key in text_templates.json.
## Guarantees ZERO raw schema `doc` strings are ever shown to players across all 40 templates.
const FALLBACK_BEAT_PROSE := {
	"sympathetic_target.hook": "Smoke rises above the trees near #place#, and the watch warns that raiders are watching the road.",
	"cursed_item.choice": "You weigh what to do with the blighted keepsake: hand it over as promised, seek a shrine to lift the hex, keep its strange power, or bury it deep.",
	"doesnt_want_found.choice": "Now that you have found #subject#, the choice is yours: bring them home against their will, carry back the plain truth, tell a kind lie, or mend the rift.",
	"double_hire.hire_A": "#subject0# draws you aside in #place# and presses coppers into your palm to tip the quarrel their way.",
	"hidden_culprit.choice": "With the hoarded stores uncovered in #place#, you must decide whether to expose the culprit to the #official#, throw the barn open to the crowd, demand hush money, or put the storehouse to the torch.",
	"ticking_hostage.exchange": "At the appointed meeting ground outside #place#, you can pay the ransom, draw steel, or gamble on a clever ruse.",
	"rival_adventurer.outcome": "Either #rival# beats you to the prize and boasts of it in every tavern of #place#, or you finish first and settle the score between you.",
	"too_late_already.salvage": "The first blow has already fallen near #place#, yet what remains can still be saved if you act before dusk.",
	"old_debt_old_wound.choice": "Returning the lost keepsake or speaking an honest apology at the old graveside could lay both grievances to rest at once.",
	"love_across_lines.wedding_or_flight": "Bless their match and both families in #place# may yet share a feast table; force them to flee and both hearths will search the roads in grief.",
	"the_price_of_mercy.return": "The soul you spared remembers your face on the roads around #place#, whether in gratitude, relapse, or bitter reckoning.",
	"weather_turns.matter_answer": "The turning weather blocks the easy road to #place# — you must cross the flooded ford, cut through snowdrifts, douse the smouldering peat, or wait out the gale under cover.",
	"ambition_ladder.return_favour": "Once raised to higher standing in #place#, your patron will either remember your service with favour or conveniently forget who opened the door.",
	"the_informant.deal": "The informant asks a small favour in return for what they know — though whether their word holds true depends on how much honesty sits behind their smile.",
	"the_last_heir.choice": "With the hidden claimant found near #place#, you can proclaim their birthright, guard their quiet life in secret, or sell the truth to their rivals.",
	"siege_supply.ask": "Slip #good#, medicine, or urgent word past the cordon before the defenders of #place# break.",
	"siege_supply.inside": "Inside the walls of #place#, lean rations show on every face; every sack brought through buys the town another week.",
	"relic_chain.second_holder": "The next owner prizes the #item# too dearly to part with it lightly — unless it was already pawned or laid to rest in the churchyard.",
	"contest_champion.result": "Win cleanly on the green at #place# and the crowd cheers your name; fall short and the champion buys the next round; get caught cheating and the stocks await.",
	"contest.result": "When the final bout ends at #place#, the organiser awards #prize# before the crowd — unless a rigged bout sends the culprit to the pillory.",
	"dawn_execution.cell_visit": "In the cold lock-up of #place#, #condemned# speaks with bitter defiance, quiet remorse, or a secret worth hearing before dawn.",
	"the_quiet_cult.choice": "By the standing stones outside #place#, you must decide whether to break up the rite, name the participants in town, steer them toward harmless ways, or step into the circle.",
	"body_snatcher.choice": "In the cellar at #place#, you can expose the physician, return the dead in silence, or broker a lawful arrangement through the #official#.",
	"gibbet_debt.choice": "At the crossroads outside #place#, you can settle the balance, cut down the dead under cover of dark, shame the creditor publicly, or petition the lord for mercy.",
}

## Diegetic complication titles & prose covering ALL 12 core Situation kinds (+ fire).
const COMPLICATION_TITLES := {
	"shortage:feud": "Accusations of Hoarding",
	"shortage:heresy": "Doomsday Preacher",
	"shortage:threat": "Desperate Brigands",
	"feud:debt": "Hired Muscle on Credit",
	"feud:threat": "Sellswords Gone Rogue",
	"feud:missing_person": "Runaway Heirs",
	"threat:missing_person": "Taken in the Raid",
	"threat:plot_forming": "Hidden Patron",
	"threat:shortage": "Raided Stores",
	"debt:feud": "Bitter Seizure",
	"debt:missing_person": "Debtor in Flight",
	"debt:lost_item": "Heirloom Sold On",
	"missing_person:threat": "Tracks to a Lair",
	"missing_person:feud": "Elopement and Bad Blood",
	"missing_person:heresy": "Chalk on the Lintel",
	"caravan_missing:threat": "Raiders Holding the Road",
	"caravan_missing:shortage": "Empty Market Stalls",
	"caravan_missing:debt": "Creditors at the Gate",
	"succession:plot_forming": "Whispered Conspiracy",
	"succession:missing_person": "Vanished Claimant",
	"succession:siege": "Banners Before the Gate",
	"plot_forming:succession": "Sudden Vacancy",
	"plot_forming:heresy": "Oaths at the Stones",
	"ambition_blocked:feud": "Spilled Bad Blood",
	"ambition_blocked:debt": "Borrowed Silver",
	"heresy:feud": "Split Parish",
	"heresy:plot_forming": "Secret Cellar Circle",
	"heresy:missing_person": "Accused in Hiding",
	"siege:shortage": "Lean Rations Inside",
	"siege:plot_forming": "Treachery at the Postern",
	"lost_item:threat": "Carried to a Lair",
	"lost_item:heresy": "Rumours of a Curse",
	"fire:shortage": "Charred Granary",
	"fire:feud": "Traced to an Arsonist",
	"fire:debt": "Rebuild Loans",
}

const COMPLICATION_PROSE := {
	"shortage:feud": "Hungry households in #place# accuse the local merchants of hoarding #good#, and tempers are flaring in the market.",
	"shortage:heresy": "A wandering preacher in #place# declares the empty stores are heaven's judgment, drawing a restless crowd.",
	"shortage:threat": "Desperate folk driven out by the shortage have set up a brigand camp along the road outside #place#.",
	"feud:debt": "One of the feuding houses in #place# has fallen deep into debt to hire armed kinsmen.",
	"feud:threat": "The hired blades brought into #place# for the feud have begun preying on travellers along the road.",
	"feud:missing_person": "A young heir of one feuding house has vanished from #place# — folk whisper they slipped away with kin from the rival hearth.",
	"threat:missing_person": "During the latest raid near #place#, the attackers carried off a local resident into the hills.",
	"threat:plot_forming": "Captured supplies bear a lordly wax seal — someone of high rank is secretly funding the raiders troubling #place#.",
	"threat:shortage": "Raiders struck the outlying barns and herds of #place#, leaving the town's stores dangerously thin.",
	"debt:feud": "Bailiffs moving to seize collateral in #place# have turned a ledger dispute into open hostility between two households.",
	"debt:missing_person": "Pressed past endurance by creditors, #debtor# has slipped out of #place# under cover of night.",
	"debt:lost_item": "The pawned heirloom pledged in #place# has already been sold on to a passing pedlar.",
	"missing_person:threat": "Lantern searchers outside #place# found fresh tracks leading straight toward a hostile camp beyond the ridge.",
	"missing_person:feud": "Rumour spreads through #place# that #subject# fled willingly with a rival's kin, sparking bitter accusations between both families.",
	"missing_person:heresy": "Strange chalk marks left near #subject#'s threshold point toward a secretive gathering outside #place#.",
	"caravan_missing:threat": "The highwaymen who took #giver#'s wagons have entrenched themselves along the #origin# road, threatening all traffic to #goal#.",
	"caravan_missing:shortage": "With #giver#'s cargo of #good# overdue from #origin#, market stalls in #goal# are beginning to run dry.",
	"caravan_missing:debt": "With the wagons still unaccounted for, #giver#'s creditors in #goal# are pressing hard for repayment.",
	"succession:plot_forming": "A slighted claimant's retainers in #place# have begun meeting behind barred shutters after midnight.",
	"succession:missing_person": "One of the claimants to #place# vanished on the road before the council could convene.",
	"succession:siege": "Impatient retainers have pitched tents outside the gates of #place# to press their claim by steel.",
	"plot_forming:succession": "The sudden collapse of authority in #place# has thrown the high chair open to rival bids.",
	"plot_forming:heresy": "Witnesses in #place# report that the conspirators swear strange oaths around the standing stones.",
	"ambition_blocked:feud": "A public insult in the market of #place# has turned a stubborn buyout into a bitter family feud.",
	"ambition_blocked:debt": "#wanting# borrowed heavily from the moneylender in #place# to outbid the rival, putting their own roof at risk.",
	"heresy:feud": "Half the pews in #place# refuse to speak to the other half, and stones flew through a shutter last night.",
	"heresy:plot_forming": "Driven underground by the watch in #place#, the faithful have forged a secretive pact against the #official#.",
	"heresy:missing_person": "Fearing the watch's lists, #accused# slipped out of #place# before dawn leaving an empty hearth.",
	"siege:shortage": "With no wagons crossing the cordon into #place#, flour prices have tripled inside the walls.",
	"siege:plot_forming": "Exhausted townsfolk in #place# whisper that someone inside the gate is bargaining to unbar the postern.",
	"lost_item:threat": "Tracks from the burglary in #place# lead straight to a brigand camp overlooking the road.",
	"lost_item:heresy": "Those who handled the missing #item# in #place# swear frost crept over their pack and crows followed them home.",
	"fire:shortage": "The flames in #place# gutted the storehouse, leaving households scrambling for #good#.",
	"fire:feud": "Witnesses in #place# spotted soot on a rival's sleeves, turning grief over the fire into open vendetta.",
	"fire:debt": "Families left roofless in #place# are signing steep rebuild loans with the local factor.",
}

## Diegetic fallback chronicle lines for M5 outcomes & the 3 contest rows missing from text_consequences.json.
const FALLBACK_CONSEQUENCE_LINES := {
	"template.contest_won": "In #year#, #agent# won the games at #place# and claimed #prize# before the cheering green.",
	"template.contest_fix_exposed": "In #year#, #agent# laid bare a rigged contest at #place#, and the cheat was marched to the stocks.",
	"template.contest_cheat_caught": "In #year#, the fair at #place# ended in uproar when a rigged bout was caught red-handed.",
	"succession.brokered_accord": "In #year#, #agent# brought the claimants of #place# to one table and sealed a peaceful succession.",
	"succession.won_by_arms": "In #year#, #agent# backed #subject0# with drawn steel and drove the rival banners from #place#.",
	"succession.forged_claim": "In #year#, a sealed codicil carried by #agent# tipped the council of #place#, though whispers lingered for years.",
	"plot.exposed": "In #year#, #agent# laid the conspirators' letters before the #official# of #place#, breaking the plot before the feast.",
	"plot.crushed": "In #year#, #agent# stormed the midnight cellar in #place# and scattered the conspirators at sword-point.",
	"plot.joined_betrayed": "In #year#, #agent# struck a dark bargain with the plotters of #place#, and the hall changed hands before dawn.",
	"ambition.mediated": "In #year#, #agent# brokered a fair deed between #wanting# and #subject#, turning rivalry into shared trade in #place#.",
	"ambition.coerced": "In #year#, #agent# forced #subject# to yield the holding in #place# under heavy threat.",
	"ambition.bribed_reeve": "In #year#, a quiet purse from #agent# redrew the boundary lines of #place# in #wanting#'s favour.",
	"heresy.tolerated": "In #year#, #agent# hallowed the wayshrine of #place# and persuaded the parish to lay down its torches.",
	"heresy.dispersed": "In #year#, #agent# broke up the gathering at #rite_site# by force, restoring the temple's order in #place#.",
	"heresy.covered_cult": "In #year#, #agent# hid the secret circle of #place# behind false writs, leaving strange songs at the stones.",
	"siege.relieved_parley": "In #year#, #agent# slipped #good# into #place# and brokered terms that lifted the siege without a sack.",
	"siege.sally_victory": "In #year#, #agent# led a fierce dawn sally from #place# that shattered the besieging camp.",
	"siege.postern_betrayal": "In #year#, the postern gate of #place# swung open in the dark, and silver changed hands in the smoke.",
	"lost_item.returned_fair": "In #year#, #agent# traced the #item# through #place# and bought it safely home to #giver#.",
	"lost_item.reclaimed_force": "In #year#, #agent# cornered the thieves behind the #tavern# and took back #giver#'s #item# by steel.",
	"lost_item.fenced_dark": "In #year#, #giver#'s #item# vanished from #place# into a smuggler's pack, leaving #agent# with a heavy purse.",
	"fire.doused_buckets": "In #year#, #agent# held the bucket line at #place# and saved the street from the flames.",
	"fire.rescued_trapped": "In #year#, #agent# braved the burning #building# of #place# and carried folk out through the smoke.",
	"fire.looted_ashes": "In #year#, while the #building# of #place# burned, unseen hands stripped the storeroom bare.",
	"opportunity.won_fair": "In #year#, #agent# outpaced #rival# and claimed the prize of #place# fairly.",
	"opportunity.cleared_ruin": "In #year#, #agent# fought through the old ruin near #place# and returned with its forgotten hoard.",
	"opportunity.rigged_wager": "In #year#, #agent# emptied the wager pot at the #tavern# in #place# with a sly hand.",
}

var loaded := false
var load_errors: Array[String] = []

var situation_kinds: Dictionary = {}        # sit_kind_id -> Dictionary (14 total: 12 core + fire + opportunity)
var situation_kind_order: Array[String] = []
var story_templates: Dictionary = {}        # template_id -> Dictionary (31)
var dark_templates: Dictionary = {}         # template_id -> Dictionary (9)
var all_templates: Dictionary = {}          # template_id -> Dictionary (40)
var m4_quest_kinds: Dictionary = {}         # quest_kind_id -> Dictionary (6)
var clock_ladders: Dictionary = {}          # ladder_id -> Dictionary (4)
var clocks_raw: Dictionary = {}
var approaches: Dictionary = {}             # approach_id -> Dictionary (22)
var consequences: Dictionary = {}           # consequence_id -> Dictionary (77)
var job_sources: Dictionary = {}            # source_id -> Dictionary (7)
var predicates: Dictionary = {}             # field_id -> Dictionary (30)
var director_rules: Dictionary = {}         # data/quests/director.json
var schema_knobs: Dictionary = {}           # quest + tone knobs from data/config/schema.json
var text_kinds: Dictionary = {}             # themes/fantasy/quests/text_kinds.json
var nouns: Dictionary = {}                  # themes/fantasy/quests/nouns.json
var text_templates: Dictionary = {}         # themes/fantasy/quests/text_templates.json -> templates
var text_consequences: Dictionary = {}      # themes/fantasy/quests/text_consequences.json -> lines


## `theme_name` "" reads the active theme (ThemeData; falls back to the default theme's quests folder).
func load_all(base_data_dir := "", theme_name := "") -> bool:
	var zzt := Time.get_ticks_usec()
	load_errors.clear()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:458")
	loaded = false
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:459")
	var root_dir := base_data_dir if base_data_dir != "" else _DataRoot.dir()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:460")
	var qdir := root_dir.path_join("quests")

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:462")
	var sit_raw := _load_json(qdir.path_join("situation_kinds.json"))
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:463")
	var st_raw := _load_json(qdir.path_join("story_templates.json"))
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:464")
	var dt_raw := _load_json(qdir.path_join("dark_templates.json"))
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:465")
	var qm4_raw := _load_json(qdir.path_join("quest_kinds_m4.json"))
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:466")
	clocks_raw = _load_json(qdir.path_join("clocks.json"))
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:467")
	var app_raw := _load_json(qdir.path_join("approaches.json"))
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:468")
	var cons_raw := _load_json(qdir.path_join("consequences.json"))
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:469")
	var js_raw := _load_json(qdir.path_join("job_sources.json"))
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:470")
	var pred_raw := _load_json(qdir.path_join("predicates.json"))
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:471")
	director_rules = _load_json(qdir.path_join("director.json"))
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:472")
	var schema_raw := _load_json(root_dir.path_join("config").path_join("schema.json"))

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:474")
	text_kinds = _theme_quest_doc(root_dir, theme_name, "text_kinds.json")
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:475")
	nouns = _theme_quest_doc(root_dir, theme_name, "nouns.json")
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:476")
	var tt_raw := _theme_quest_doc(root_dir, theme_name, "text_templates.json")
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:477")
	var tc_raw := _theme_quest_doc(root_dir, theme_name, "text_consequences.json")

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:479")
	situation_kinds.clear()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:480")
	situation_kind_order.clear()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:481")
	for s in sit_raw.get("kinds", []):
		if s is Dictionary and s.has("id"):
			var sid := String(s["id"])
			situation_kinds[sid] = s
			situation_kind_order.append(sid)

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:487")
	story_templates.clear()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:488")
	dark_templates.clear()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:489")
	all_templates.clear()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:490")
	for t in st_raw.get("templates", []):
		if t is Dictionary and t.has("id"):
			var tid := String(t["id"])
			var entry: Dictionary = t.duplicate(true)
			entry["_is_dark"] = false
			story_templates[tid] = entry
			all_templates[tid] = entry

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:498")
	for t in dt_raw.get("templates", []):
		if t is Dictionary and t.has("id"):
			var tid := String(t["id"])
			var entry: Dictionary = t.duplicate(true)
			entry["_is_dark"] = true
			dark_templates[tid] = entry
			all_templates[tid] = entry

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:506")
	m4_quest_kinds.clear()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:507")
	for k in qm4_raw.get("kinds", []):
		if k is Dictionary and k.has("id"):
			m4_quest_kinds[String(k["id"])] = k

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:511")
	clock_ladders.clear()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:512")
	for l in clocks_raw.get("ladders", []):
		if l is Dictionary and l.has("id"):
			clock_ladders[String(l["id"])] = l

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:516")
	approaches.clear()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:517")
	for a in app_raw.get("approaches", []):
		if a is Dictionary and a.has("id"):
			approaches[String(a["id"])] = a

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:521")
	consequences = cons_raw.get("rows", {}) if cons_raw.get("rows") is Dictionary else {}

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:523")
	job_sources.clear()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:524")
	for js in js_raw.get("sources", []):
		if js is Dictionary and js.has("id"):
			job_sources[String(js["id"])] = js

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:528")
	predicates.clear()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:529")
	for pr in pred_raw.get("fields", []):
		if pr is Dictionary and pr.has("id"):
			predicates[String(pr["id"])] = pr

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:533")
	schema_knobs.clear()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:534")
	for kn in schema_raw.get("knobs", []):
		if kn is Dictionary and kn.has("key"):
			var kstr := String(kn["key"])
			if kstr.begins_with("quests.") or kstr.begins_with("content.dark") or kstr.begins_with("content.gore"):
				schema_knobs[kstr] = kn

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:540")
	text_templates = tt_raw.get("templates", {}) if tt_raw.get("templates") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:541")
	text_consequences = tc_raw.get("lines", {}) if tc_raw.get("lines") is Dictionary else {}

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:543")
	loaded = load_errors.is_empty()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd load_all:544")
	return loaded


func _load_json(path: String) -> Dictionary:
	# Layered read (docs/prod/packs/DESIGN.md): a file under the data root that a theme override or a data pack
	# touches comes from DataPacks; everything else is read below exactly as before.
	var zzt := Time.get_ticks_usec()
	var rel := DataPacks.rel_of(path)
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _load_json:551")
	if rel != "" and DataPacks.has_overlay(rel):
		var merged: Variant = DataPacks.load_json(rel)
		if not (merged is Dictionary):
			load_errors.append("Missing JSON file: %s" % path)
			return {}
		return merged
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _load_json:557")
	if not FileAccess.file_exists(path):
		load_errors.append("Missing JSON file: %s" % path)
		return {}
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _load_json:560")
	var parsed: Variant = _DataRoot.load_json(path)
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _load_json:561")
	if not (parsed is Dictionary):
		load_errors.append("Invalid JSON object in %s" % path)
		return {}
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _load_json:564")
	return parsed


func quest_kind_for_situation(sit_kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(SITUATION_TO_QUEST_KIND.get(sit_kind, ""))


func has_situation_kind(sit_kind: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return situation_kinds.has(sit_kind) and SITUATION_TO_QUEST_KIND.has(sit_kind)


func get_situation_kind(sit_kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return situation_kinds.get(sit_kind, {})


func get_template(template_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return all_templates.get(template_id, {})


func get_template_text(template_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d: Variant = text_templates.get(template_id, {})
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_template_text:585")
	return d if d is Dictionary else {}


func get_clock_ladder_id(sit_kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	var sk := get_situation_kind(sit_kind)
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_clock_ladder_id:590")
	var raw_l := String(sk.get("ladder", "standard"))
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_clock_ladder_id:591")
	var space_idx := raw_l.find(" ")
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_clock_ladder_id:592")
	if space_idx != -1:
		raw_l = raw_l.substr(0, space_idx)
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_clock_ladder_id:594")
	return raw_l if clock_ladders.has(raw_l) else "standard"


func get_clock_ladder(ladder_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return clock_ladders.get(ladder_id, clock_ladders.get("standard", {}))


func get_knob_default(key: String, fallback: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	if schema_knobs.has(key):
		return (schema_knobs[key] as Dictionary).get("default", fallback)
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_knob_default:604")
	return fallback


## Returns sorted template IDs matching `sit_kind`, filtered by `mode` ("frame"|"twist"|"")
## and `allow_dark` (false strictly excludes all dark_templates.json entries!).
func templates_for_situation(sit_kind: String, mode := "", allow_dark := true) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd templates_for_situation:611")
	var keys := all_templates.keys()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd templates_for_situation:612")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd templates_for_situation:613")
	for tid_v in keys:
		var tid := String(tid_v)
		var tpl: Dictionary = all_templates[tid]
		if not allow_dark and bool(tpl.get("_is_dark", false)):
			continue
		var applies: Array = tpl.get("applies_to", [])
		if not (sit_kind in applies):
			continue
		if not mode.is_empty():
			var modes: Array = tpl.get("modes", [])
			if not (mode in modes):
				continue
		out.append(tid)
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd templates_for_situation:626")
	return out


func story_template_ids() -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd story_template_ids:631")
	for k in story_templates.keys():
		out.append(String(k))
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd story_template_ids:633")
	out.sort()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd story_template_ids:634")
	return out


func dark_template_ids() -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd dark_template_ids:639")
	for k in dark_templates.keys():
		out.append(String(k))
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd dark_template_ids:641")
	out.sort()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd dark_template_ids:642")
	return out


func all_template_ids() -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd all_template_ids:647")
	for k in all_templates.keys():
		out.append(String(k))
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd all_template_ids:649")
	out.sort()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd all_template_ids:650")
	return out


func get_quest_text_bundle(sit_kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var qkind_id := quest_kind_for_situation(sit_kind)
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_quest_text_bundle:655")
	var tq_map: Dictionary = text_kinds.get("quest_kinds", {}) if text_kinds.get("quest_kinds") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_quest_text_bundle:656")
	if tq_map.has(qkind_id):
		var tq: Dictionary = tq_map[qkind_id]
		return {
			"quest_kind": qkind_id,
			"titles": tq.get("title", [qkind_id]),
			"objective": String(tq.get("objective", "")),
			"objective_variants": tq.get("objective_variants", {}),
			"offers": tq.get("offer", {}),
			"thanks": tq.get("thanks", ["You have our thanks."]),
			"moot": tq.get("moot", ["Someone else settled it before you."]),
			"approaches": tq.get("approaches", {}),
		}
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_quest_text_bundle:668")
	if M5_EXTRA_QUEST_SPECS.has(qkind_id):
		var ex: Dictionary = M5_EXTRA_QUEST_SPECS[qkind_id]
		return {
			"quest_kind": qkind_id,
			"titles": ex["titles"],
			"objective": String(ex["objective"]),
			"objective_variants": {},
			"offers": ex["offers"],
			"thanks": ex["thanks"],
			"moot": ex["moot"],
			"approaches": ex["approaches"],
		}
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_quest_text_bundle:680")
	return {}


func get_situation_text(sit_kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sk_map: Dictionary = text_kinds.get("kinds", {}) if text_kinds.get("kinds") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_situation_text:685")
	if sk_map.has(sit_kind) and sk_map[sit_kind] is Dictionary:
		return sk_map[sit_kind]
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_situation_text:687")
	if sit_kind == "opportunity":
		return {
			"rumour": {
				"low": ["A pedlar at the #tavern# swears there is forgotten silver outside #place#."],
				"mid": ["#rival# has been asking about the old ruin near #place#."],
				"high": ["The fair bell rings in #place# tomorrow, and #prize# waits on the green."],
			},
			"bark": ["Fortune favours quick boots.", "Heard about the prize at #place#?"],
		}
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_situation_text:696")
	return {}


func get_consequence_chronicle_template(consequence_key: String) -> String:
	var zzt := Time.get_ticks_usec()
	if text_consequences.has(consequence_key):
		var row: Variant = text_consequences[consequence_key]
		if row is Dictionary and row.has("chronicle"):
			return String(row["chronicle"])
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_consequence_chronicle_template:704")
	if consequences.has(consequence_key):
		var crow: Dictionary = consequences[consequence_key]
		var ckey := String(crow.get("chronicle", ""))
		if not ckey.is_empty() and text_consequences.has(ckey):
			var trow: Variant = text_consequences[ckey]
			if trow is Dictionary and trow.has("chronicle"):
				return String(trow["chronicle"])
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_consequence_chronicle_template:711")
	if FALLBACK_CONSEQUENCE_LINES.has(consequence_key):
		return String(FALLBACK_CONSEQUENCE_LINES[consequence_key])
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_consequence_chronicle_template:713")
	return "In #year#, word of #agent#'s choice spread through #place#."


func get_template_beat_line(template_id: String, beat_id: String, gore_tier: String, pick_idx: int) -> String:
	var zzt := Time.get_ticks_usec()
	var tpl_text := get_template_text(template_id)
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_template_beat_line:718")
	var raw_line := ""
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_template_beat_line:719")
	if tpl_text.has(beat_id):
		var bv: Variant = tpl_text[beat_id]
		if bv is Array and not (bv as Array).is_empty():
			raw_line = String(bv[posmod(pick_idx, (bv as Array).size())])
		elif bv is Dictionary:
			var g_key := gore_tier if bv.has(gore_tier) else ("low" if bv.has("low") else "off")
			var gpool: Variant = bv.get(g_key, [])
			if gpool is Array and not (gpool as Array).is_empty():
				raw_line = String(gpool[posmod(pick_idx, (gpool as Array).size())])
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_template_beat_line:728")
	if raw_line.is_empty():
		var matched_keys: Array[String] = []
		var prefix := beat_id + "_"
		for k in tpl_text.keys():
			if String(k).begins_with(prefix):
				matched_keys.append(String(k))
		matched_keys.sort()
		if not matched_keys.is_empty():
			var subk := matched_keys[posmod(pick_idx, matched_keys.size())]
			var sbv: Variant = tpl_text[subk]
			if sbv is Array and not (sbv as Array).is_empty():
				raw_line = String(sbv[posmod(pick_idx, (sbv as Array).size())])
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_template_beat_line:740")
	if raw_line.is_empty():
		var fb_key := "%s.%s" % [template_id, beat_id]
		if FALLBACK_BEAT_PROSE.has(fb_key):
			raw_line = String(FALLBACK_BEAT_PROSE[fb_key])
		else:
			raw_line = "Fresh word reaches #place# as events turn."
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd get_template_beat_line:746")
	return raw_line


func validate_catalog() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var errors: Array[String] = []
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_catalog:751")
	for e: String in load_errors:
		errors.append(e)

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_catalog:754")
	var kind_stats: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_catalog:755")
	for sk_id: String in CORE_12_SITUATION_KINDS:
		if not situation_kinds.has(sk_id):
			errors.append("Missing core v1 Situation kind: %s" % sk_id)
			continue
		var sk: Dictionary = situation_kinds[sk_id]
		var ladder_id := get_clock_ladder_id(sk_id)
		if not clock_ladders.has(ladder_id):
			errors.append("Situation kind %s references unknown ladder '%s'" % [sk_id, ladder_id])
		var story_t := templates_for_situation(sk_id, "", false)
		var all_t := templates_for_situation(sk_id, "", true)
		var dark_t_count := all_t.size() - story_t.size()
		if all_t.is_empty():
			errors.append("Situation kind %s has 0 compatible beat templates" % sk_id)
		var bundle := get_quest_text_bundle(sk_id)
		if bundle.is_empty():
			errors.append("Situation kind %s missing quest text bundle" % sk_id)
		var comps: Array = sk.get("complications", [])
		for c in comps:
			if not (c is Dictionary) or not situation_kinds.has(String(c.get("kind", ""))):
				errors.append("Situation kind %s has invalid complication %s" % [sk_id, str(c)])
		kind_stats[sk_id] = {
			"core_index": int(sk.get("core_index", -1)),
			"quest_kind": quest_kind_for_situation(sk_id),
			"ladder": ladder_id,
			"story_templates": story_t.size(),
			"dark_templates": dark_t_count,
			"total_templates": all_t.size(),
			"complications": comps.size(),
		}

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_catalog:785")
	var total_beats := 0
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_catalog:786")
	for tid: String in all_template_ids():
		var tpl: Dictionary = all_templates[tid]
		var modes: Array = tpl.get("modes", [])
		var applies: Array = tpl.get("applies_to", [])
		var beats: Array = tpl.get("beats", [])
		if modes.is_empty():
			errors.append("Template %s has empty modes" % tid)
		if applies.is_empty():
			errors.append("Template %s has empty applies_to" % tid)
		if beats.is_empty():
			errors.append("Template %s has 0 beats" % tid)
		for b in beats:
			if not (b is Dictionary) or String(b.get("id", "")).is_empty() or String(b.get("trigger", "")).is_empty():
				errors.append("Template %s has beat missing id/trigger" % tid)
			else:
				total_beats += 1

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_catalog:803")
	var nudges: Array = director_rules.get("nudges", [])
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_catalog:804")
	if nudges.size() < 6:
		errors.append("director.json missing expected nudges (got %d, need >= 6)" % nudges.size())

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_catalog:807")
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"core_12_count": kind_stats.size(),
		"total_situation_kinds": situation_kinds.size(),
		"story_template_count": story_templates.size(),
		"dark_template_count": dark_templates.size(),
		"total_template_count": all_templates.size(),
		"total_beats": total_beats,
		"clock_ladder_count": clock_ladders.size(),
		"approach_count": approaches.size(),
		"consequence_count": consequences.size(),
		"job_source_count": job_sources.size(),
		"director_nudge_count": nudges.size(),
		"schema_knob_count": schema_knobs.size(),
		"kinds": kind_stats,
	}


## Substitutes both `#token#` and `{token}` using `bindings` (up to 3 nested passes).
static func render_text(template: String, bindings: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := template
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd render_text:829")
	for _pass in 3:
		var changed := false
		for k in bindings.keys():
			var key_s := String(k)
			var val_s := String(bindings[k])
			var hash_tok := "#" + key_s + "#"
			if out.find(hash_tok) != -1:
				out = out.replace(hash_tok, val_s)
				changed = true
			var brace_tok := "{" + key_s + "}"
			if out.find(brace_tok) != -1:
				out = out.replace(brace_tok, val_s)
				changed = true
		if not changed:
			break
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd render_text:844")
	var unresolved := find_unresolved_tokens(out)
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd render_text:845")
	var clean := _normalize_articles(_TextFormat.collapse_spaces(out))
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd render_text:846")
	return {
		"ok": unresolved.is_empty() and not clean.is_empty(),
		"text": clean,
		"unresolved": unresolved,
	}


static func _normalize_articles(text: String) -> String:
	var zzt := Time.get_ticks_usec()
	var out := text
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _normalize_articles:855")
	var re_the_the := RegEx.new()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _normalize_articles:856")
	re_the_the.compile(r'\b(The|the)\s+(?:The|the)\s+')
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _normalize_articles:857")
	out = re_the_the.sub(out, "$1 ", true)
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _normalize_articles:858")
	var re_the_a := RegEx.new()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _normalize_articles:859")
	re_the_a.compile(r'\b(The|the)\s+an?\s+')
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _normalize_articles:860")
	out = re_the_a.sub(out, "$1 ", true)
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _normalize_articles:861")
	var re_a_a := RegEx.new()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _normalize_articles:862")
	re_a_a.compile(r'\b(A|a)\s+a\s+')
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _normalize_articles:863")
	out = re_a_a.sub(out, "$1 ", true)
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _normalize_articles:864")
	return _TextFormat.collapse_spaces(out)


static func find_unresolved_tokens(text: String) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var found: Array[String] = []
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd find_unresolved_tokens:869")
	var re_hash := RegEx.new()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd find_unresolved_tokens:870")
	re_hash.compile("#([A-Za-z0-9_\\.]+)#")
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd find_unresolved_tokens:871")
	for m: RegExMatch in re_hash.search_all(text):
		var tok := m.get_string(0)
		if not (tok in found):
			found.append(tok)

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd find_unresolved_tokens:876")
	var re_brace := RegEx.new()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd find_unresolved_tokens:877")
	re_brace.compile("\\{([A-Za-z0-9_\\.]+)\\}")
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd find_unresolved_tokens:878")
	for m: RegExMatch in re_brace.search_all(text):
		var tok := m.get_string(0)
		if not (tok in found):
			found.append(tok)

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd find_unresolved_tokens:883")
	var re_dollar := RegEx.new()
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd find_unresolved_tokens:884")
	re_dollar.compile("\\$([A-Za-z][A-Za-z0-9_]*)")
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd find_unresolved_tokens:885")
	for m: RegExMatch in re_dollar.search_all(text):
		var tok := m.get_string(0)
		if not (tok in found):
			found.append(tok)

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd find_unresolved_tokens:890")
	return found


static func find_dev_doc_leaks(text: String) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var found: Array[String] = []
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd find_dev_doc_leaks:895")
	var patterns := [
		[r'\(template\s+[A-Za-z0-9_]+\)', "raw_template_id"],
		[r'\bMatterSim\b', "MatterSim"],
		[r'\b(POL|PPL|ECO|MON|DEM|QST|INJ|MAG|CNT|TRV|CRF|PLR)_[A-Za-z0-9_]+\b', "internal_stream_id"],
		[r'\bP1 granary\b', "P1_granary_note"],
		[r'\b(moot_rival|missing_person|returned_unwilling|let_go|covered_for|plot_forming|caravan_missing|ambition_blocked|lost_item|dawn_execution|plague_house|the_quiet_cult)\b', "raw_schema_token"],
		[r'\b(bld|role|site)\.[a-z_]+\b', "raw_tag_token"],
		[r'\bSite\b', "capitalized_Site"],
		[r'\bSituations?\b', "capitalized_Situation"],
		[r'\bSide [AB]\b', "dev_Side_AB"],
		[r'^Standard threat\.?$', "placeholder_doc"],
		[r'^The variant\.?$', "placeholder_doc"],
		[r'\bthe Day \d+', "grammar_the_Day"],
		[r'\bBefore the Day\b', "grammar_Before_the_Day"],
		[r'\b[Tt]he\s+[Tt]he\b', "grammar_double_the"],
		[r'\b[Tt]he\s+an?\s+', "grammar_the_a"],
		[r'\b[Aa]\s+a\s+', "grammar_a_a"],
		[r'\bMaster\s+Factor\b', "grammar_double_title"],
		[r'  ', "grammar_double_space"],
	]
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd find_dev_doc_leaks:915")
	for p: Array in patterns:
		var re := RegEx.new()
		re.compile(String(p[0]))
		var m := re.search(text)
		if m != null:
			var tag := "%s(%s)" % [String(p[1]), m.get_string(0)]
			if not (tag in found):
				found.append(tag)
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd find_dev_doc_leaks:923")
	return found


## Audits EVERY player-facing string in a materialized Quest for unresolved tokens & dev-doc leaks.
static func validate_quest_surface(quest: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var token_leaks: Array[String] = []
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_quest_surface:929")
	var doc_leaks: Array[String] = []
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_quest_surface:930")
	var missing: Array[String] = []

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_quest_surface:932")
	var surfaces: Dictionary = quest.get("surfaces", {}) if quest.get("surfaces") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_quest_surface:933")
	var required_fields: Array[String] = [
		"title", "objective", "giver_stance", "giver_offer",
		"giver_thanks", "giver_moot", "ambient_rumour", "ambient_bark",
		"journal_full", "journal_light", "journal_none",
	]
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_quest_surface:938")
	for f: String in required_fields:
		var val := String(surfaces.get(f, ""))
		if val.strip_edges().is_empty():
			missing.append(f)
		else:
			_scan_surface_field(f, val, token_leaks, doc_leaks)

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_quest_surface:945")
	if not String(surfaces.get("notice", "")).is_empty():
		_scan_surface_field("notice", String(surfaces["notice"]), token_leaks, doc_leaks)

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_quest_surface:948")
	for bi in (quest.get("beats", []) as Array).size():
		var b: Variant = quest["beats"][bi]
		if b is Dictionary:
			var bt := String((b as Dictionary).get("text", ""))
			if bt.is_empty():
				missing.append("beats[%d].text" % bi)
			else:
				_scan_surface_field("beats[%d]" % bi, bt, token_leaks, doc_leaks)

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_quest_surface:957")
	for ci in (quest.get("complications", []) as Array).size():
		var c: Variant = quest["complications"][ci]
		if c is Dictionary:
			var cd: Dictionary = c
			_scan_surface_field("complications[%d].title" % ci, String(cd.get("title", "")), token_leaks, doc_leaks)
			_scan_surface_field("complications[%d].summary" % ci, String(cd.get("summary", "")), token_leaks, doc_leaks)

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_quest_surface:964")
	for ri in (quest.get("resolution_options", []) as Array).size():
		var r: Variant = quest["resolution_options"][ri]
		if r is Dictionary:
			var rd: Dictionary = r
			_scan_surface_field("resolution_options[%d].label" % ri, String(rd.get("label", "")), token_leaks, doc_leaks)
			_scan_surface_field("resolution_options[%d].pitch" % ri, String(rd.get("pitch", "")), token_leaks, doc_leaks)
			_scan_surface_field("resolution_options[%d].chronicle_line" % ri, String(rd.get("chronicle_line", "")), token_leaks, doc_leaks)
			_scan_surface_field("resolution_options[%d].worldline_hook" % ri, String(rd.get("worldline_hook", "")), token_leaks, doc_leaks)
			_scan_surface_field("resolution_options[%d].callback_summary" % ri, String(rd.get("callback_summary", "")), token_leaks, doc_leaks)

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_quest_surface:974")
	var moot_cause := String(quest.get("moot_cause", ""))
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_quest_surface:975")
	if not moot_cause.is_empty():
		_scan_surface_field("moot_cause", moot_cause, token_leaks, doc_leaks)

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_quest_surface:978")
	var res: Variant = quest.get("resolution", {})
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_quest_surface:979")
	if res is Dictionary and not (res as Dictionary).is_empty():
		var rd: Dictionary = res
		_scan_surface_field("resolution.chronicle_line", String(rd.get("chronicle_line", "")), token_leaks, doc_leaks)
		_scan_surface_field("resolution.worldline_hook", String(rd.get("worldline_hook", "")), token_leaks, doc_leaks)

	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd validate_quest_surface:984")
	return {
		"ok": token_leaks.is_empty() and doc_leaks.is_empty() and missing.is_empty(),
		"token_leaks": token_leaks,
		"doc_leaks": doc_leaks,
		"missing": missing,
	}


static func _scan_surface_field(field_name: String, text: String, token_leaks: Array[String], doc_leaks: Array[String]) -> void:
	var zzt := Time.get_ticks_usec()
	var unres := find_unresolved_tokens(text)
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _scan_surface_field:994")
	for tok: String in unres:
		token_leaks.append("%s:%s" % [field_name, tok])
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _scan_surface_field:996")
	var dleaks := find_dev_doc_leaks(text)
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _scan_surface_field:997")
	for dl: String in dleaks:
		doc_leaks.append("%s:%s" % [field_name, dl])


## One theme quest document, resolved per file (ThemeData): the active theme's copy when it ships one (merged onto
## the default theme's when it is an `over_default` layer), else the default theme's. `theme_name` reads that theme.
func _theme_quest_doc(root_dir: String, theme_name: String, file: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sub := "quests/" + file
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _theme_quest_doc:1005")
	if theme_name != "":
		return _load_json(root_dir.path_join(_ThemeData.rel(sub, theme_name)))
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _theme_quest_doc:1007")
	var doc: Variant = _ThemeData.over_default(_load_json(root_dir.path_join(_ThemeData.resolve_rel(sub, root_dir))), sub, root_dir)
	zzt = LoadTrace.zz(zzt, "m5_quest_catalog.gd _theme_quest_doc:1008")
	return doc if doc is Dictionary else {}
