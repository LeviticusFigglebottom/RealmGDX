class_name PeopleEnums
extends RefCounted
## Core enums mirrored from SIM_CONTRACT v0.3 (generated from the doc's enum blocks; append-only there).
## Index = the contract's numeric value; the string is the token used in data ("deed.Theft", "event.Married").

const EVENT_KINDS: Array[StringName] = [&"None", &"Founded", &"Death", &"Succession", &"WarDeclared", &"Peace", &"Battle", &"SettlementCaptured", &"Annexed", &"PlotFormed", &"PlotJoined", &"PlotRevealed", &"Execution", &"Exile", &"Revolt", &"RevoltRecognised", &"RealmFell", &"Famine", &"PriceShock", &"Plague", &"Drought", &"OreStrike", &"TierChange", &"DebugNudge", &"ArmyRaised", &"ArmyDisbanded", &"CapitalMoved", &"NotableArrived", &"OfficeGranted", &"PlotAbandoned", &"SuccessionCrisis", &"Married", &"Birth", &"FireStarted", &"FireFought", &"FirebreakCut", &"FireContained", &"BuildingBurned", &"Rebuilt", &"CaravanLost", &"Promoted", &"FellInBattle", &"MarriagePact", &"Sacked", &"AllianceCall", &"ColonyFounded", &"ColonyJoined", &"Deed", &"AmbitionFulfilled", &"AmbitionThwarted", &"InjectorStarted", &"SituationOpened", &"SituationClosed", &"SiteCleared", &"Seizure", &"ThreatEscalated", &"CaravanRecovered", &"Reconciled", &"Judgement", &"FeudEscalated", &"DebtForgiven", &"DebtCollected", &"MissingPresumedDead", &"Pardon", &"Riot", &"PlagueEnded", &"FactionDissolved", &"Purge", &"Rite", &"Burial", &"Expulsion", &"ContestWon", &"PolicyEnacted", &"PolicyRepealed", &"BountyPosted", &"ExecutionScheduled", &"Harvest", &"EraBegan", &"EraEnded", &"GuildSchism", &"LicenceIssued", &"LicenceRevoked", &"WitchTrial", &"TomeFound", &"SpellDiscovered", &"Duel", &"Brawl", &"Rout", &"MonsterRaid", &"Flood", &"Shipwreck", &"BuildingConverted", &"Crafted", &"Feast", &"FeastSickness", &"TechniqueLearned", &"PatternWritten", &"Trial", &"Verdict", &"Election", &"Inheritance", &"Massacre", &"PlayerJoined", &"PlayerLeft", &"CaravanDelayed", &"SiegeLaid", &"SiegeLifted", &"PlaceFounded", &"HouseholdCame", &"HouseholdLeft", &"PlaceRaided", &"PlaceHelped", &"PlaceHeld", &"Relief"]
const DEED_KINDS: Array[StringName] = [&"None", &"Kill", &"Wound", &"Assault", &"Theft", &"Arson", &"Vandalism", &"Trespass", &"Rescue", &"Heal", &"Gift", &"Trade", &"Bribe", &"Threaten", &"Lie", &"Desecrate", &"Consecrate", &"Free", &"Imprison", &"Extinguish", &"Build", &"Repair", &"BuildingDamaged", &"Death", &"Spared", &"Accuse", &"Recruit", &"Escort", &"Mediate", &"Inform", &"Betray", &"Bewitch", &"IllegalCasting", &"Defeat", &"Yield", &"Poison", &"Poach", &"Pickpocket", &"Plant", &"LockPicked", &"Dig"]
const SITUATION_KINDS: Array[StringName] = [&"shortage", &"feud", &"threat", &"debt", &"missing_person", &"succession", &"plot_forming", &"caravan_missing", &"ambition_blocked", &"heresy", &"siege", &"lost_item", &"fire", &"opportunity"]

# Entity types (§5.2)
const T_PERSON := 1
const T_HOUSEHOLD := 2
const T_SETTLEMENT := 3
const T_PROVINCE := 4
const T_FACTION := 5
const T_PARTY := 6
const T_SITE := 7
const T_ITEM := 8
const T_EVENT := 9
const T_SITUATION := 10
const T_BUILDING := 11

# Person flags (§6.2)
const P_ALIVE := 1
const P_NOTABLE := 2
const P_HASHED := 4
const P_PLAYER := 8
const P_PERMANENT := 16
const P_IN_BUBBLE := 32
const P_CAPTIVE := 64
const P_OUTLAW := 128
const P_COMPANION := 256
const P_HIDDEN_IDENTITY := 512

# Event flags (§6.12)
const E_SECRET := 1
const E_WITNESSED := 2
const E_TRACED := 4
const E_DEED := 8
const E_PLAYER_INVOLVED := 16
const E_FABRICATED := 32
const E_GORE := 64

# Event origin
const O_CHRONICLE := 0
const O_BUBBLE_DEED := 1
const O_PLAYER_COMMAND := 2
const O_INJECTOR := 3

# Actor roles in Event.actors
const R_AGENT := 0
const R_VICTIM := 1
const R_TARGET := 2
const R_BENEFICIARY := 3
const R_WITNESS := 4
const R_INSTRUMENT := 5

# Bond bits (§6.11)
const B_KIN := 1
const B_SPOUSE := 2
const B_RIVAL := 4
const B_OATH := 8
const B_DEBT := 16
const B_LOVER := 32
const B_MENTOR := 64
const B_LIEGE := 128
const B_COMPANION := 256
const B_LIFE_DEBT := 512
const BOND_NAMES := {1: &"kin", 2: &"spouse", 4: &"rival", 8: &"oath", 16: &"debt", 32: &"lover", 64: &"mentor",
	128: &"liege", 256: &"companion", 512: &"life_debt"}

# Deed payload[1] flag bits (§10.1)
const DF_DISHONOUR := 1
const DF_FALSE_ACCUSATION := 2
const DF_AIDING_FUGITIVE := 4
const DF_PUBLIC := 8
const DF_SELF_DEFENCE := 16
const DF_UNSEEN_BY_VICTIM := 32   # the victim was not there: wronged, but with no memory of who did it

# Situation state
const S_OPEN := 0
const S_CLOSED := 1

# Trait order (§7.1): positive pole, negative pole
const TRAIT_POLES := [[&"bold", &"timid"], [&"kind", &"cruel"], [&"honest", &"deceitful"], [&"greedy", &"generous"],
	[&"pious", &"profane"], [&"ambitious", &"content"], [&"loyal", &"fickle"], [&"hot", &"calm"]]
# Needs order (§6.2)
const NEEDS := [&"food", &"safety", &"rest", &"social", &"wealth", &"purpose"]

const FX_ONE := 65536


static func event_kind(token: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	return EVENT_KINDS.find(token)


static func deed_kind(token: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	return DEED_KINDS.find(token)


static func situation_kind(token: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	return SITUATION_KINDS.find(token)


## Pole strength for a pole name given the 8 traits (positive pole = t, negative pole = -t).
static func pole(traits: Array, name: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	for i in TRAIT_POLES.size():
		if StringName(TRAIT_POLES[i][0]) == name:
			return int(traits[i])
		if StringName(TRAIT_POLES[i][1]) == name:
			return -int(traits[i])
	zzt = LoadTrace.zz(zzt, "people_enums.gd pole:112")
	return 0


static func is_pole(name: StringName) -> bool:
	var zzt := Time.get_ticks_usec()
	for p in TRAIT_POLES:
		if p[0] == name or p[1] == name:
			return true
	zzt = LoadTrace.zz(zzt, "people_enums.gd is_pole:119")
	return false
