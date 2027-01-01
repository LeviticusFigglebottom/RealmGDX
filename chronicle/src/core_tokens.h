// Core tokens (SIM_CONTRACT §14.2): roles, goods tags, event kinds, ops. APPEND-ONLY.
// Core code knows tags and roles, never theme nouns; the theme table (chronicle/theme/) names them.
#pragma once
#include "types.h"

namespace chr {
// Roles (§14.2 order).
enum Role : TagId {
    ROLE_NONE = 0, ROLE_RULER, ROLE_HEIR, ROLE_NOBLE, ROLE_OFFICIAL, ROLE_PRIEST, ROLE_GUARD, ROLE_SOLDIER,
    ROLE_MERCHANT, ROLE_ARTISAN, ROLE_LABORER, ROLE_FARMER, ROLE_HERDER, ROLE_FISHER, ROLE_MINER,
    ROLE_SCHOLAR, ROLE_HEALER, ROLE_ENTERTAINER, ROLE_CRIMINAL, ROLE_BEGGAR, ROLE_CHILD,
    ROLE_EXECUTIONER, ROLE_GRAVEDIGGER,
};
// The 8 goods (GAME_PLAN §4.4, decided), by core tag. Index order is the storage and hash order.
// The fantasy theme maps them to grain, meat/fish, timber, stone, iron, tools/weapons, cloth, luxury.
//   STAPLE  food           farmers          FARE    food           herders/fishers
//   FUEL    fuel + build   woodcutters      BUILD   build          quarrymen
//   METAL   metal          miners           TOOL    tool+military  smiths   (METAL + FUEL in)
//   CLOTH   cloth          weavers          LUXURY  luxury         artisans (CLOTH + METAL in)
enum Good : u8 {
    GOOD_STAPLE = 0, GOOD_FARE, GOOD_FUEL, GOOD_BUILD, GOOD_METAL, GOOD_TOOL, GOOD_CLOTH, GOOD_LUXURY, NUM_GOODS,
    GOOD_NONE = NUM_GOODS,
};
enum GoodTag : u16 { GT_FOOD = 1, GT_FUEL = 2, GT_BUILD = 4, GT_METAL = 8, GT_TOOL = 16, GT_MILITARY = 32, GT_CLOTH = 64, GT_LUXURY = 128 };
constexpr u16 kGoodTags[NUM_GOODS] = {GT_FOOD, GT_FOOD, GT_FUEL | GT_BUILD, GT_BUILD, GT_METAL, GT_TOOL | GT_MILITARY, GT_CLOTH, GT_LUXURY};

// Map biome classes (core). The theme maps each class to a registry biome (data/biomes/), e.g.
// MEADOW -> temperate_meadow, FOREST -> mixed_forest, UPLAND -> pine_upland, WETLAND -> lakeland.
enum BiomeClass : u8 { BC_WATER = 0, BC_MEADOW, BC_FOREST, BC_UPLAND, BC_MOUNTAIN, BC_WETLAND, BC_COUNT };
// Founding reason tags (§6.4 founding_reason).
enum FoundReason : TagId { FR_NONE = 0, FR_FIELDS, FR_PASTURE, FR_WOODS, FR_QUARRY, FR_MINE, FR_HARBOUR, FR_CROSSROADS };

enum Trait : u8 { T_BOLD = 0, T_KIND, T_HONEST, T_GREEDY, T_PIOUS, T_AMBITIOUS, T_LOYAL, T_HOT, NUM_TRAITS };

enum FactionKind : u8 { FK_REALM = 0, FK_VASSAL, FK_GUILD, FK_CULT, FK_ORDER, FK_BANDIT, FK_COLONY, FK_CITYSTATE, FK_MONSTER };
enum Succession : u8 { SUCC_PRIMOGENITURE = 0, SUCC_ELECTIVE = 1 };
enum PartyKind : u8 { PK_ARMY = 0, PK_CARAVAN, PK_WARBAND, PK_MONSTER_PACK, PK_PILGRIMS, PK_REFUGEES, PK_PATROL, PK_PLAYER_PARTY };
// §6.8 v0.3: M1 numbering, then appended.
enum PartyOrder : u8 { PO_IDLE = 0, PO_TRADE = 1, PO_RETURN = 2, PO_TRAVEL = 3, PO_SIEGE = 4,
                       PO_RAID = 5, PO_PATROL = 6, PO_FLEE = 7, PO_ESCORT = 8, PO_HUNT = 9 };
// §6.11 SituationKind (u8, append-only; data/quests/situation_kinds.json core_index). v0.3 moved fire to 12
// (M1 never opened a fire Situation: abstract fire is settlement state, §12).
enum SituationKind : u8 {
    SK_SHORTAGE = 0, SK_FEUD = 1, SK_THREAT = 2, SK_DEBT = 3, SK_MISSING = 4, SK_SUCCESSION = 5, SK_PLOT = 6,
    SK_CARAVAN_MISSING = 7, SK_AMBITION_BLOCKED = 8, SK_HERESY = 9, SK_SIEGE = 10, SK_LOST_ITEM = 11,
    SK_FIRE = 12, SK_OPPORTUNITY = 13,
};
// §6.11 bond bits. companion and life_debt (v0.3); life_debt is never evicted.
enum Bond : u16 { BOND_KIN = 1, BOND_SPOUSE = 2, BOND_RIVAL = 4, BOND_OATH = 8, BOND_DEBT = 16, BOND_LOVER = 32, BOND_MENTOR = 64,
                  BOND_LIEGE = 128, BOND_COMPANION = 256, BOND_LIFE_DEBT = 512 };
// TK_LEAGUE (politics.model=living): a league against the strongest realm (OP_LEAGUE); the threat is actors[1] of the
// treaty's cause event (EK_ALLIANCE_CALL subkind AC_LEAGUE_FORMED). APPEND-ONLY.
enum TreatyKind : u8 { TK_MARRIAGE_PACT = 1, TK_LEAGUE = 2,
    TK_PACT = 3 };
// EK_ALLIANCE_CALL.subkind and EK_INHERITANCE.subkind (politics.model=living, sys_politics.cpp "Roads up"). APPEND-ONLY.
enum AllianceCallKind : u8 { AC_LEAGUE_FORMED = 1, AC_LEAGUE_DISBANDED = 2, AC_WAR_ANSWERED = 3,
    AC_PACT_OFFERED = 4, AC_TRIBUTE_ASKED = 5 };   // an embassy to a player's court (players.cpp court_initiative)
enum InheritanceKind : u8 { IK_CLAIM = 1, IK_UNION = 2 };
// EK_INJECTOR_STARTED.subkind and OP_INJECTOR a0 (0 plague, 1 drought and 2 ore strike have events of their own). APPEND-ONLY.
enum InjectorKind : u8 { INK_PLAGUE = 0, INK_DROUGHT = 1, INK_ORE_STRIKE = 2, INK_MONSTER_MIGRATION = 3, INK_PROPHET = 4 };
// EK_TOWN_WORKS.subkind: what the town lacks. APPEND-ONLY.
enum WorkKind : u8 { WK_ROOFS = 1, WK_GRANARY = 2, WK_WELL = 3, WK_ROAD = 4, WK_BRIDGE = 5 };
enum FireResponse : u8 { FRS_NONE = 0, FRS_BASIC = 1, FRS_ORGANISED = 2 };

// Event kinds (subset of §6.12; append-only).
enum EventKind : u16 {
    EK_NONE = 0, EK_FOUNDED, EK_DEATH, EK_SUCCESSION, EK_WAR_DECLARED, EK_PEACE, EK_BATTLE,
    EK_SETTLEMENT_CAPTURED, EK_ANNEXED, EK_PLOT_FORMED, EK_PLOT_JOINED, EK_PLOT_REVEALED, EK_EXECUTION,
    EK_EXILE, EK_REVOLT, EK_REVOLT_RECOGNISED, EK_REALM_FELL, EK_FAMINE, EK_PRICE_SHOCK, EK_PLAGUE,
    EK_DROUGHT, EK_ORE_STRIKE, EK_TIER_CHANGE, EK_DEBUG_NUDGE, EK_ARMY_RAISED, EK_ARMY_DISBANDED,
    EK_CAPITAL_MOVED, EK_NOTABLE_ARRIVED, EK_OFFICE_GRANTED, EK_PLOT_ABANDONED, EK_SUCCESSION_CRISIS,
    // M1 Track S (appended)
    EK_MARRIED, EK_BIRTH, EK_FIRE_STARTED, EK_FIRE_FOUGHT, EK_FIREBREAK_CUT, EK_FIRE_CONTAINED,
    EK_BUILDING_BURNED, EK_REBUILT, EK_CARAVAN_LOST, EK_PROMOTED, EK_FELL_IN_BATTLE, EK_MARRIAGE_PACT,
    EK_SACKED, EK_ALLIANCE_CALL,
    EK_COLONY_FOUNDED, EK_COLONY_JOINED,          // M1 S10 (verifier follow-up)
    // v0.3 (§6.12): 47-103 appended in contract order.
    EK_DEED = 47, EK_AMBITION_FULFILLED, EK_AMBITION_THWARTED, EK_INJECTOR_STARTED, EK_SITUATION_OPENED,
    EK_SITUATION_CLOSED, EK_SITE_CLEARED, EK_SEIZURE, EK_THREAT_ESCALATED, EK_CARAVAN_RECOVERED, EK_RECONCILED,
    EK_JUDGEMENT, EK_FEUD_ESCALATED, EK_DEBT_FORGIVEN, EK_DEBT_COLLECTED, EK_MISSING_PRESUMED_DEAD, EK_PARDON,
    EK_RIOT, EK_PLAGUE_ENDED, EK_FACTION_DISSOLVED, EK_PURGE, EK_RITE, EK_BURIAL, EK_EXPULSION, EK_CONTEST_WON,
    EK_POLICY_ENACTED, EK_POLICY_REPEALED, EK_BOUNTY_POSTED, EK_EXECUTION_SCHEDULED, EK_HARVEST, EK_ERA_BEGAN,
    EK_ERA_ENDED, EK_GUILD_SCHISM, EK_LICENCE_ISSUED, EK_LICENCE_REVOKED, EK_WITCH_TRIAL, EK_TOME_FOUND,
    EK_SPELL_DISCOVERED, EK_DUEL, EK_BRAWL, EK_ROUT, EK_MONSTER_RAID, EK_FLOOD, EK_SHIPWRECK, EK_BUILDING_CONVERTED,
    EK_CRAFTED, EK_FEAST, EK_FEAST_SICKNESS, EK_TECHNIQUE_LEARNED, EK_PATTERN_WRITTEN, EK_TRIAL, EK_VERDICT,
    EK_ELECTION, EK_INHERITANCE, EK_MASSACRE, EK_PLAYER_JOINED, EK_PLAYER_LEFT,
    // Live caravan hazards (SIM_CONTRACT §20.11; only while a player is joined): subkind = CaravanHazard,
    // payload {days late, new arrival tick}, place = the settlement nearest to where it was held up.
    EK_CARAVAN_DELAYED,
    // A siege in the history (cloud U; politics.model living): laid by actors[0] before a town of actors[1] (its war the cause), and
    // lifted: subkind SiegeEnd, the laying its cause. A town taken needs no lifting (EK_SETTLEMENT_CAPTURED).
    EK_SIEGE_LAID, EK_SIEGE_LIFTED,
    // A player's place (places.cpp, SIM_CONTRACT §20.19; only where a player founded one): actors = {household or
    // founder, the settlement it came from / goes to / that helped, the place}, subkind = PlaceReason (came, left) or
    // CaravanHazard (raided), causes[0] = what drove them.
    EK_PLACE_FOUNDED, EK_HOUSEHOLD_CAME, EK_HOUSEHOLD_LEFT, EK_PLACE_RAIDED, EK_PLACE_HELPED,
    // The founder met the robbers of his place while they were there (PLA_ANSWER): causes[0] = the raid, payload = {food
    // kept, permille of what they had taken}.
    EK_PLACE_HELD,
    // Grain sent by a ruler to a town of the realm whose bread stands at the ceiling (relief_day, §20.21; economy.model living): place =
    // the hungry town, actors = {it, the town the grain leaves, the ruler, the cart}, subkind = ReliefStep, payload = {measures, days on the road}.
    EK_RELIEF,
    // A ruler takes more than a province bears (tax_day, §20.22; one vast realm, politics.model living): place = the seat of the province,
    // actors = {the governor, the ruler, the realm}, payload = {the levy, what its towns bear; basis points}.
    EK_HEAVY_TAXES,
    // A player's town, day by day (town_days, docs/cloud/pr/YEAR_TO_DAYS.md; only while a player lives there): somebody without a row of
    // their own is born, dies, or moves out into a new house with somebody of another. actors = {the town, the household, the new household}, payload = {the name's
    // seed (of a new house also whom with, << 32), age in years | sex << 8 | how many of them << 16}.
    EK_TOWN_BIRTH, EK_TOWN_DEATH, EK_TOWN_HOUSE,
    // What a crown's wages of the month are paid for (works_month, §20.26; only while a player is joined): place = the town, actors = {it, the
    // ruler, the realm}, subkind = WorkKind, payload = {the wages, the days it lasts}.
    EK_TOWN_WORKS,
    EK_COUNT
};
static_assert(EK_COLONY_JOINED == 46 && EK_DEED == 47 && EK_PLAYER_LEFT == 103 && EK_CARAVAN_DELAYED == 104 && EK_SIEGE_LIFTED == 106 && EK_PLACE_FOUNDED == 107 && EK_PLACE_HELD == 112 && EK_RELIEF == 113 && EK_HEAVY_TAXES == 114 && EK_TOWN_BIRTH == 115 && EK_TOWN_HOUSE == 117 && EK_TOWN_WORKS == 118, "EventKind numbering (§6.12)");
// §10.1 DeedKind (u16, append-only). Kinds 35-40 have no judgement rows yet (DIALOGUE, M4).
enum DeedKind : u16 {
    DK_NONE = 0, DK_KILL, DK_WOUND, DK_ASSAULT, DK_THEFT, DK_ARSON, DK_VANDALISM, DK_TRESPASS, DK_RESCUE, DK_HEAL,
    DK_GIFT, DK_TRADE, DK_BRIBE, DK_THREATEN, DK_LIE, DK_DESECRATE, DK_CONSECRATE, DK_FREE, DK_IMPRISON, DK_EXTINGUISH,
    DK_BUILD, DK_REPAIR, DK_BUILDING_DAMAGED, DK_DEATH, DK_SPARED, DK_ACCUSE, DK_RECRUIT, DK_ESCORT, DK_MEDIATE, DK_INFORM,
    DK_BETRAY, DK_BEWITCH, DK_ILLEGAL_CASTING, DK_DEFEAT, DK_YIELD, DK_POISON, DK_POACH, DK_PICKPOCKET, DK_PLANT,
    DK_LOCK_PICKED, DK_DIG, DK_COUNT
};
static_assert(DK_YIELD == 34 && DK_DIG == 40, "DeedKind numbering (§10.1)");
enum EventFlag : u16 { EF_SECRET = 1, EF_WITNESSED = 2, EF_TRACED = 4, EF_DEED = 8, EF_PLAYER = 16, EF_FABRICATED = 32, EF_GORE = 64 };
enum EventOrigin : u8 { EO_CHRONICLE = 0, EO_DEED = 1, EO_PLAYER = 2, EO_INJECTOR = 3 };
enum ActorRole : u8 { AR_AGENT = 0, AR_VICTIM, AR_TARGET, AR_BENEFICIARY, AR_WITNESS, AR_INSTRUMENT };

// Commands (§8.4). APPEND-ONLY. Appliers live in apply*.cpp. Ops 2, 3 and 4 are retired (the
// 3-good economy) but keep their numbers.
enum Op : u16 {
    OP_NONE = 0, OP_NUDGE_TRAIT, OP_ECO_STOCK, OP_ECO_INDICES, OP_TRADE, OP_HOUSEHOLD_YEAR, OP_MIGRATE,
    OP_PERSON_DIES, OP_SET_OPINION, OP_FORM_PLOT, OP_JOIN_PLOT, OP_LEAVE_PLOT, OP_DECLARE_REVOLT,
    OP_FACTION_STATS, OP_DECLARE_WAR, OP_MAKE_PEACE, OP_RAISE_ARMY, OP_ANNEX, OP_REVEAL_PLOT,
    OP_SUCCEED, OP_RESPOND_REVOLT, OP_INJECTOR, OP_ARMY_MOVE, OP_ARMY_TARGET, OP_BATTLE, OP_SIEGE,
    OP_DISBAND, OP_SET_TIER,
    // M1 Track S (appended)
    OP_ECO_DAY, OP_CARAVAN_DEPART, OP_CARAVAN_ARRIVE, OP_CARAVAN_LOST, OP_MARRY, OP_BIRTH, OP_SHARE_FACT,
    OP_UPBRING, OP_FIRE_IGNITE, OP_FIRE_HOUR, OP_FIRE_END, OP_FIRE_REBUILD, OP_PROMOTE, OP_SPAWN_CARAVAN,
    OP_FOUND_COLONY, OP_JOIN_COLONY,
    // v0.3 player commands (§17.3, §20.2): submitted as PlayerCommands, applied in P0. Ops whose system
    // has not landed yet (craft, eat, dig, build_piece) are reserved: their applier rejects them.
    OP_P_TRAVEL, OP_P_BUY, OP_P_SELL, OP_P_PAY, OP_P_REST, OP_P_CRAFT, OP_P_EAT, OP_P_DIG, OP_P_BUILD_PIECE,
    OP_DEED,
    // M4 Living Valley ops (SIM_CONTRACT v0.4, append-only).
    OP_ANIMAL_SEASON,
    OP_SITUATION_OPEN,
    OP_SITUATION_TICK,
    OP_SITUATION_CLOSE,
    // Worldgen lane v2 politics (append-only; only world.generator=v2 emits it).
    OP_UPRISING,
    // Player directives (P5 leader verbs; SIM_CONTRACT §20.2): target faction, a0 DirectiveKind, a1 target settlement.
    OP_P_DIRECTIVE,
    // Instanced battle (GAME_PLAN §4.5; SIM_CONTRACT §20.9): target = the player's side's army, a0 = the enemy army,
    // a1 = BattlePhase | outcome << 4, a2 = the slice's counts (ours_n | ours_lost << 16 | theirs_n << 32 | theirs_lost << 48).
    OP_P_BATTLE,
    // Tax at the collector (SIM_CONTRACT §20.10): target = the realm, a0 = coin paid in copper pennies (cp),
    // a1 = TaxOutcome, a2 = the settlement where the collector stood (the slot's town).
    OP_P_TAX,
    // Plots against a ruler (SIM_CONTRACT §20.12): target = the realm, a0 = PlotAction, a1 = the person acted on
    // (a claimant, a notable to win), a2 = the gift in copper pennies from the slot's purse (win_pay, as OP_P_TAX).
    OP_P_PLOT,
    // League against the strongest realm (politics.model=living, sys_politics.cpp "Roads up"): issuer = the realm,
    // target = the threat, a0 = 0 form or join with the partner a1 / 1 leave, a2 = the threat's share (fx).
    OP_LEAGUE,
    // Journaled host/system setup for tests (cloud U, Chronicle.debug_set_host_troops): target = an army, a0 = its
    // troops. Never emitted by the simulation; a save's journal replays it like debug_ignite's OP_FIRE_IGNITE.
    OP_DEBUG_HOST,
    // Succession by claim (SIM_CONTRACT §20.13): a player's act seats a chosen living claimant on a realm's throne.
    // target = the realm, a0 = the claimant, a1 = a cause event (the deed that opened the way; 0 = none).
    OP_P_SEAT,
    // The yearly feast of a town (economy.model=living, sys_people.cpp intent_feast): target = the town, a0 = FeastKind.
    OP_FEAST,
    // A plot's own leader strikes for the crown (cloud U; politics.model living, no player among the plotters): target = the realm,
    // a0 = the unit draw against plot_odds' strike, the odds a player has. Won: a coup; lost: the plot is crushed.
    OP_STRIKE,
    // A player's heir takes up the road (cloud U; SIM_CONTRACT 20.17): the slot's person is the heir from now on, the parent gets a
    // record of their own. target = 1 the parent died of it, 0 they step down; a0..a2 = the heir's name, UTF-8, at most 24 bytes.
    OP_P_SUCCEED,
    // The weather that lies on the roads round the players (cloud WE; SIM_CONTRACT §20.18), journaled as host/system
    // input: a0 = 1 known / 0 forgotten (the season's own dice again), a1 = pass (RoadPass) | why (CaravanHazard) << 8 |
    // what a loaded cart loses of its day << 16 | what a host loses << 32 (both in basis points, 0..10000).
    OP_ROAD_WEATHER,
    // A player's place (places.cpp, SIM_CONTRACT §20.19): target = the place (0 for PLA_FOUND), the journal entry's ext
    // carries {target, PlaceAction, its words...}. Never emitted by the simulation.
    OP_P_PLACE,
    // A player at a town that has risen for bread (cloud PR; SIM_CONTRACT §20.28): target = the town, a0 = RiotWay,
    // a1 = BREAD: whole units of grain he gives / WORD: copper pennies he answers for / CROWD, WATCH: 1 his side won, 0 it lost.
    OP_P_RIOT,
    // How the case of whoever spoke for a risen town ends by a player's doing (cloud PR; SIM_CONTRACT §20.30): target = the town, a0 = TrialStep
    // (LET_GO, FINED or SENT_AWAY: the bench is the host's), a1 = TrialSide, a2 = copper pennies when he paid the fine.
    OP_P_TRIAL,
};
// EK_TRIAL.subkind: he is called before the bench (payload = {the day it sits, what the town did: RiotStep}), and how it ends (payload = {the town he
// was sent to, TrialSide}; actors[3] the player whose doing it was). APPEND-ONLY.
enum TrialStep : u8 { TRIAL_CALLED = 1, TRIAL_LET_GO = 2, TRIAL_FINED = 3, TRIAL_SENT_AWAY = 4 };
enum TrialSide : u8 { TSIDE_NONE = 0, TSIDE_FOR = 1, TSIDE_AGAINST = 2, TSIDE_PAID = 3 };
// OP_P_TRIAL rejections (diagnostics reason = 800 + code). APPEND-ONLY.
enum TrialReject : u8 { TX_OK = 0, TX_NO_ACTOR = 1, TX_BAD_TOWN = 2, TX_BAD_VERDICT = 3, TX_BAD_SIDE = 4, TX_BAD_AMOUNT = 5, TX_NO_TRIAL = 6, TX_NOT_TODAY = 7, TX_COUNT };
// OP_P_RIOT ways and rejections (diagnostics reason = 700 + code). APPEND-ONLY.
enum RiotWay : u8 { RWAY_NONE = 0, RWAY_BREAD = 1, RWAY_WORD = 2, RWAY_CROWD = 3, RWAY_WATCH = 4, RWAY_COUNT };
enum RiotReject : u8 { RX_OK = 0, RX_NO_ACTOR = 1, RX_BAD_TOWN = 2, RX_BAD_WAY = 3, RX_BAD_AMOUNT = 4, RX_NO_RIOT = 5, RX_NO_CART = 6, RX_COUNT };
// OP_P_PLACE actions and rejections (diagnostics reason = 600 + code). APPEND-ONLY.
//   FOUND  {x, z, homes | hearth << 8 | fenced << 16, metres to the road, 5 words of name}
//   STATE  {homes | hearth << 8 | fenced << 16, metres to the road}: what stands there now, counted in the Bubble
//   RENAME {5 words of name}          GIVE {good, units}: into the place's store, from the slot's own pack
//   ANSWER {the raid's event id, permille of the loot taken back}: once a raid, within a day of it
enum PlaceAction : u8 { PLA_NONE = 0, PLA_FOUND = 1, PLA_STATE = 2, PLA_RENAME = 3, PLA_GIVE = 4, PLA_ANSWER = 5, PLA_COUNT };
enum PlaceReject : u8 {
    PX_OK = 0, PX_NO_ACTOR = 1, PX_BAD_ACTION = 2, PX_HAS_PLACE = 3, PX_TOO_CLOSE = 4, PX_OFF_MAP = 5, PX_WATER = 6,
    PX_NO_HOUSES = 7, PX_NO_HEARTH = 8, PX_NAME = 9, PX_NOT_YOURS = 10, PX_BAD_GOODS = 11, PX_NO_RAID = 12, PX_COUNT
};
// Why a household came to a player's place or left it (Event.subkind, Settler.reason). APPEND-ONLY.
enum PlaceReason : u8 {
    PWHY_NONE = 0, PWHY_HUNGER = 1, PWHY_FIRE = 2, PWHY_WAR = 3, PWHY_LEVY = 4, PWHY_FEAR = 5, PWHY_LAND = 6, PWHY_REGARD = 7,
    PWHY_NO_ROOF = 8, PWHY_SICKNESS = 9, PWHY_COUNT
};
// What a player's place still lacks before a household will come (place_needs, bits).
enum PlaceNeed : u8 { PN_HEARTH = 1, PN_HOMES = 2, PN_FOOD = 4, PN_SAFETY = 8, PN_ROAD = 16, PN_NOBODY = 32 };
// EK_FEAST.subkind: how a town kept its harvest feast; a town that could keep none has no event that year. APPEND-ONLY.
enum FeastKind : u8 { FEAST_PLAIN = 1, FEAST_RICH = 2 };
// How the ways over the high ground lie (World::road_weather, OP_ROAD_WEATHER a1 & 255). APPEND-ONLY.
enum RoadPass : u8 { RP_OPEN = 0, RP_HARD = 1, RP_SHUT = 2, RP_COUNT };
// OP_P_TAX outcomes (a1) and rejections (diagnostics reason = 300 + code). APPEND-ONLY.
enum TaxOutcome : u8 { TAX_PAID = 0, TAX_PLEADED = 1, TAX_REFUSED = 2, TAX_OUTCOME_COUNT };
enum TaxReject : u8 { TR_OK = 0, TR_NO_ACTOR = 1, TR_BAD_REALM = 2, TR_BAD_OUTCOME = 3, TR_BAD_AMOUNT = 4, TR_BAD_SETTLEMENT = 5, TR_COUNT };
// Why a caravan was held up or lost on the road while a player is joined (EK_CARAVAN_DELAYED.subkind, and
// EK_CARAVAN_LOST.subkind of a road loss; 0 = the classic army raid). APPEND-ONLY.
enum CaravanHazard : u8 { CH_NONE = 0, CH_WEATHER = 1, CH_WAR = 2, CH_BANDITS = 3, CH_BEASTS = 4,
    // The weather that really was, where the host has told it (OP_ROAD_WEATHER); CH_WEATHER stays the season's dice.
    CH_MUD = 5, CH_SNOW = 6, CH_STORM = 7, CH_PASS_SHUT = 8, CH_COUNT };
// EK_RIOT.subkind: a hungry town whose ruler sent nothing (riot_day, §20.27): it rises; and how it ends three days later. APPEND-ONLY.
// payload of the rising = {the price of bread in hundredths of its base, RiotWhy: why nothing came}.
enum RiotWhy : u8 { RW_PURSE = 1, RW_BARNS = 2, RW_UNTOLD = 3 };   // his purse was empty; no barn within reach had any, or no cart; the town was not yet so low that he heard
// GIVEN, OPENED and CLEARED are a player's doing (OP_P_RIOT; he is actors[3]): his bread, the granary broken open, the square emptied by the watch.
enum RiotStep : u8 { RIOT_ROSE = 1, RIOT_HEARD = 2, RIOT_UNHEARD = 3, RIOT_FED = 4, RIOT_GIVEN = 5, RIOT_OPENED = 6, RIOT_CLEARED = 7 };
enum ReliefStep : u8 { RELIEF_SENT = 1, RELIEF_CAME = 2 };          // EK_RELIEF.subkind. APPEND-ONLY.
// What a lord holds against his ruler as his own wrong (grudge_of, §20.22). EK_PLOT_FORMED.payload[0] of a plot begun for it; the event it
// comes from is the plot's first cause. APPEND-ONLY.
enum Grudge : u8 { GR_NONE = 0, GR_PASSED_OVER = 1, GR_OFFICE_LOST = 2, GR_TAXES = 3, GR_KIN_HANGED = 4, GR_TOWN_LOST = 5, GR_COUNT };
// EK_SIEGE_LIFTED.subkind. APPEND-ONLY.
enum SiegeEnd : u8 { SE_MARCHED_OFF = 0, SE_HOST_GONE = 1, SE_PEACE = 2, SE_DRIVEN_OFF = 3 };
// OP_P_BATTLE phases (a1 & 15) and outcomes (a1 >> 4 & 15). APPEND-ONLY.
// BP_SIEGE (cloud U): a day at the walls. target = the besieging host, a0 = the town, a1 = phase | outcome << 4 |
// SiegeAct << 8 | (1 << 12 when the player stood with the town), a2 = the counts, the player's side first.
enum BattlePhase : u8 { BP_OPEN = 0, BP_CLOSE = 1, BP_SIEGE = 2 };
enum SiegeAct : u8 { SA_STORM = 0, SA_SALLY = 1, SA_PRESS = 2, SA_MEND = 3, SA_YIELD = 4, SA_COUNT };
enum BattleOutcome : u8 { BO_OURS = 0, BO_THEIRS = 1, BO_UNDECIDED = 2, BO_ABANDONED = 3 };
// Directive kinds (OP_P_DIRECTIVE a0; Directive.kind; Event.subkind of EK_POLICY_ENACTED/REPEALED). APPEND-ONLY.
enum DirectiveKind : u8 {
    DIR_NONE = 0, DIR_RAISE_TAXES = 1, DIR_LOWER_TAXES = 2, DIR_MAKE_PEACE = 3, DIR_MUSTER = 4, DIR_BUILD_WALL = 5,
    DIR_DECLARE_WAR = 6,
    // A ruler's terms of peace (cloud U, AUDIT_2 #1): applied at once, never held in World::directives. a1 = a town
    // of the enemy realm (it names the realm; for DIR_TERMS_TAKE_TOWN it is the town taken). war_score decides which
    // terms the enemy accepts (players.cpp terms_check).
    DIR_TERMS_WHITE = 7, DIR_TERMS_TAKE_TRIBUTE = 8, DIR_TERMS_PAY_TRIBUTE = 9, DIR_TERMS_TAKE_TOWN = 10,
    DIR_TERMS_CEDE_TOWN = 11,
    // Before the hosts march the crown may call its heralds back (its standing pays). A peace dictated under the walls
    // of a player's capital is never a directive anyone issues: it is only an event's subkind (players.cpp war_dictate).
    DIR_RECALL_WAR = 12, DIR_TERMS_DICTATED = 13,
    // A small crown calls a league against a neighbour that outweighs it (cloud U; players.cpp league_check). a1 = a town of
    // that realm. Applied at once: OP_LEAGUE's own treaties, never held in World::directives.
    DIR_CALL_LEAGUE = 14,
    // A ruler leaves the league against the realm of a1's town: he will not answer its call to arms (players.cpp war_calls).
    // At once; the treaties go and its other rulers think the worse of him. Three days without an answer say the same.
    DIR_LEAVE_LEAGUE = 15,
    // Envoys in peace (cloud U; players.cpp envoy_check). a1 = a town of the realm they ride to. At once: a gift from the
    // treasury warms its ruler; a pact (TK_PACT) keeps both from war and brings each to the other's defence; breaking one shames.
    DIR_ENVOY_GIFT = 16, DIR_ENVOY_PACT = 17, DIR_BREAK_PACT = 18,
    // The answers to an embassy at a player's court (a1 = a town of the realm that sent it): the tribute paid, or the embassy sent
    // home (an offered pact is taken by DIR_ENVOY_PACT). Five days' silence sends it home too.
    DIR_PAY_DEMAND = 19, DIR_SEND_HOME = 20,
    // The common man at his ruler's court (cloud W; players.cpp bear_answer). a1 = a town of the realm that asks a tribute of the
    // ruler he serves, who is no player: he brings its envoy that ruler's own answer as it is, kinder than it was, ruder, or he pays
    // the sum himself. Their events are DIR_PAY_DEMAND and DIR_SEND_HOME with him as the agent; the way
    // stands in payload[0] of a tribute paid and in payload[1] of an embassy sent home.
    DIR_BEAR_AS_IS = 21, DIR_BEAR_KINDER = 22, DIR_BEAR_RUDER = 23, DIR_BEAR_PAID = 24,
    // A ruler sees to one of his towns (cloud PR, §20.29): a1 = the town; the kind is TownWork's, 25 the roofs to 29 the bridge. At once, never held in World::directives.
    DIR_WORKS_ROOFS = 25, DIR_WORKS_GRANARY = 26, DIR_WORKS_WELL = 27, DIR_WORKS_ROAD = 28, DIR_WORKS_BRIDGE = 29,
    DIR_COUNT
};
// Why a directive was refused (players.cpp directive_check; diagnostics reason = 100 + code). APPEND-ONLY.
enum DirectiveReject : u8 {
    DR_OK = 0, DR_NO_ACTOR = 1, DR_BAD_KIND = 2, DR_BAD_REALM = 3, DR_NOT_SWORN = 4, DR_NOT_OFFICER = 5,
    DR_ACTIVE = 6, DR_AT_PEACE = 7, DR_TREASURY = 8, DR_BAD_SETTLEMENT = 9, DR_WALLS_MAX = 10,
    DR_NOT_RULER = 11, DR_NOT_NEIGHBOUR = 12, DR_AT_WAR = 13, DR_PACTED = 14,
    DR_CANT_FEED = 15,    // a second war while the treasury cannot keep the hosts (players.cpp war_feed_need)
    DR_TERMS = 16,        // the enemy does not accept these terms (war_score), or there is nothing to give
    DR_NO_PARTNER = 17,   // nobody would answer the call to a league
    DR_NOT_FEARED = 18,   // the realm named does not outweigh this one
    DR_COLD = 19,         // their ruler does not think well enough of this one for a pact
    DR_NOTHING_TO_MEND = 20,   // no burnt house there to roof
    DR_COUNT
};
// OP_P_PLOT actions (a0) and rejections (diagnostics reason = 400 + code). APPEND-ONLY. The actions are also the
// subkind of the EK_PLOT_FORMED / EK_PLOT_JOINED events a player's plot emits.
enum PlotAction : u8 {
    PA_NONE = 0, PA_START = 1, PA_JOIN = 2, PA_BACK = 3, PA_WIN_PERSUADE = 4, PA_WIN_PAY = 5, PA_STRIKE = 6,
    PA_REVOLT = 7, PA_EXPOSE = 8, PA_LEAVE = 9,
    PA_HEAR = 10,         // somebody told the actor of the realm's plot (its own man, or one who warns a ruler): they know its leader from then on
    PA_SERVED = 11,       // a prisoner of a plot has sat a day at least in the walked world's cell; what he owned bought him out
    // A sentenced plotter's ways out (players.cpp sentence_*): the odds are read before (plot_state), each is drawn on POL_Plot.
    PA_RANSOM = 12,       // prison: a2 copper pennies, a price by standing: free now
    PA_FRIEND = 13,       // prison, gallows: a1 = somebody who thinks well of the actor speaks for them to the ruler
    PA_ESCAPE = 14,       // prison, gallows: once; out, and banished with a price; caught, it costs
    PA_PLEAD = 15,        // gallows: once, everything he owns; heard, it is prison instead
    PA_PARDON = 16,       // banishment: a2 copper pennies: back in the realm
    PA_COUNT
};
enum PlotReject : u8 {
    PR_OK = 0, PR_NO_ACTOR = 1, PR_BAD_ACTION = 2, PR_BAD_REALM = 3, PR_NOT_SWORN = 4, PR_IS_RULER = 5,
    PR_STANDING = 6, PR_NO_PLOT = 7, PR_PLOT_EXISTS = 8, PR_IN_PLOT = 9, PR_NOT_MEMBER = 10, PR_NOT_ORGANIZER = 11,
    PR_BAD_TARGET = 12, PR_FUNDS = 13, PR_UNKNOWN_PLOT = 14, PR_NO_LANDS = 15,
    PR_NOT_READY = 16,    // the plot's own leader will not strike yet (leader_dares)
    PR_NOT_HELD = 17,     // served: no prisoner of a plot, or not yet a day
    PR_TRIED = 18,        // a way out tried already
    PR_COUNT
};
// How a plot came to light (EK_PLOT_REVEALED.subkind; 0 = the court found it, as before). APPEND-ONLY.
enum PlotReveal : u8 { PRV_COURT = 0, PRV_INFORMER = 1, PRV_BETRAYED = 2, PRV_CRUSHED = 3,
                            PRV_RULER = 4 /* the ruler, warned, took them first */, PRV_COUNT };
// EK_SUCCESSION.subkind: 0 = by right or election (as before), 1 = a plot seated a new ruler by force. APPEND-ONLY.
enum SuccessionHow : u8 { SH_RIGHT = 0, SH_COUP = 1, SH_CLAIM = 2, SH_VOTE = 3 };   // SH_CLAIM: OP_P_SEAT seated a chosen claimant
// OP_P_SEAT rejections (diagnostics reason = 500 + code). APPEND-ONLY.
enum SeatReject : u8 {
    SEATR_OK = 0, SEATR_NO_ACTOR = 1, SEATR_BAD_REALM = 2, SEATR_DEAD = 3, SEATR_RULES = 4, SEATR_PLAYER = 5, SEATR_NOT_SWORN = 6,
    SEATR_COUNT
};
// EK_VERDICT.subkind of a plotter's sentence (players.cpp). APPEND-ONLY.
enum PlotSentence : u8 { PS_NONE = 0, PS_PRISON = 1, PS_GALLOWS = 2, PS_EXILE = 3 };   // PS_EXILE is read off the EK_EXILE event
// Reaction kinds (P1).
enum ReactionKind : u16 { RK_SUCCESSION = 1, RK_RESPOND_REVOLT = 2 };
// Journal kinds (§15.3). v0.3: PlayerJoin 6, PlayerLeave 7, RequestCompression 8.
enum JournalKind : u8 { JK_COMMAND = 0, JK_DEED, JK_SET_KNOB, JK_SET_FOCUS, JK_PROMOTE, JK_DEMOTE,
                        JK_PLAYER_JOIN, JK_PLAYER_LEAVE, JK_REQUEST_COMPRESSION };
constexpr u8 SLOT_HOST_SYSTEM = 255;               // journal slot of host/system input (debug nudges, §15.3)
// Command flags (§8.4).
enum CommandFlag : u16 { CF_POOLED = 1, CF_PLAYER = 2, CF_FROM_DEED = 4 };

// ---- M3 Sites and Buildings (SIM_CONTRACT §6.5, §6.9, §14.2) ----
// Site roles (§14.2 order). A settlement's Site has kind SR_SETTLEMENT.
enum SiteRole : TagId { SR_SETTLEMENT = 0, SR_DUNGEON, SR_LAIR, SR_RUIN, SR_SHRINE, SR_BATTLEFIELD, SR_EXECUTION, SR_BURIAL,
                        SR_MASS_GRAVE, SR_PLAGUE_PIT, SR_WAYSTATION, SR_LANDMARK, SR_RESOURCE };
// Building roles (§14.2 order; v0.3 roles appended). The sim counts roles; content reads types.
enum BuildingRole : u8 { BR_DWELLING = 0, BR_MARKET, BR_TAVERN, BR_TEMPLE, BR_SMITHY, BR_GRANARY, BR_WAREHOUSE, BR_BARRACKS,
                         BR_HALL, BR_WELL, BR_WALL, BR_GATE, BR_GALLOWS, BR_CRYPT, BR_JAIL, BR_WORKSHOP, BR_FARMSTEAD, BR_MILL,
                         BR_DOCK, BR_SEAT, BR_TOWER, BR_BATH, BR_VENUE, BR_SCHOOL, BR_HOSPICE, BR_BANK, BR_STABLE, BR_BRIDGE };
// Building type TagIds `bt.<id>` (STRUCTURES ids, data/structures/types/*.json). APPEND-ONLY. M3 rolls out
// five types (STRUCTURES §15): cottage, farmstead, barn, wayside_shrine, well.
enum BuildingType : TagId { BT_NONE = 0, BT_COTTAGE = 1, BT_FARMSTEAD = 2, BT_BARN = 3, BT_WAYSIDE_SHRINE = 4, BT_WELL = 5, BT_COUNT };
// §6.5 Building flags.
enum BuildingFlag : u32 { BF_RUINED = 1, BF_BURNING = 2, BF_UNDER_CONSTRUCTION = 4, BF_ABANDONED = 8, BF_FIREBREAK = 16, BF_WELL = 32,
                         BF_CLEARED = 64 };   // M3: the ruin was cleared away; the row keeps its plot, which is built on again
// Building history change kinds (the `change` of a history row; see world.h BuildingMark). APPEND-ONLY.
enum BuildingChange : u8 { BH_FOUNDED = 0, BH_BUILT = 1, BH_EXPANDED = 2, BH_BURNED = 3, BH_REBUILT = 4, BH_ABANDONED = 5,
                           BH_CONVERTED = 6, BH_REOCCUPIED = 7, BH_DEMOLISHED = 8, BH_CLEARED = 9, BH_COUNT };

// ---- M4 Living Valley tokens (SIM_CONTRACT v0.4 §6.11, §6.13, §10.1, §11.4, §14.2) ----
// Animal kinds (§6.13, §14.2). APPEND-ONLY.
enum AnimalKind : u8 { AK_LIVESTOCK = 0, AK_WORKING = 1, AK_MOUNT = 2, AK_PET = 3, AK_COUNT };
// Animal flags (§6.13, fixed in v0.4).
enum AnimalFlag : u32 { AF_ALIVE = 1, AF_STOLEN = 2, AF_IN_BUBBLE = 4, AF_COMPANION = 8, AF_HERD = 16, AF_PENNED = 32 };
// Stable animal species content tokens (§14.2 content-token rule; display nouns live in theme). APPEND-ONLY.
enum AnimalSpecies : TagId {
    AS_NONE = 0, AS_SHEEP = 1, AS_CATTLE = 2, AS_PIG = 3, AS_GOAT = 4, AS_POULTRY = 5,
    AS_DOG = 6, AS_OX = 7, AS_HORSE = 8, AS_DEER = 9, AS_BOAR = 10, AS_WOLF = 11, AS_ELK = 12,
    AS_COUNT
};
// Situation clock ladders (data/quests/clocks.json order) and visible stages. APPEND-ONLY.
enum ClockLadder : u8 { CL_STANDARD = 0, CL_HOSTAGE = 1, CL_SLOW_BURN = 2, CL_RECURRING = 3, CL_COUNT };
enum ClockStage : u8 { CS_HIDDEN = 0, CS_SIMMER = 1, CS_BOIL = 2, CS_CRISIS = 3, CS_DUE = 4, CS_STRIKE = 5, CS_COUNT };
enum SituationOutcome : u8 { SO_NONE = 0, SO_RESOLVED = 1, SO_MOOT = 2, SO_FAILED = 3, SO_ABANDONED = 4 };
// Situation goal predicate fields and comparators (§6.11, data/quests/predicates.json). APPEND-ONLY.
enum PredicateField : u16 {
    PF_NONE = 0, PF_SETTLEMENT_STOCK = 1, PF_SETTLEMENT_SAFETY = 2, PF_PARTY_ARRIVED = 3,
    PF_OPINION_PAIR = 4, PF_BOND_CLEARED = 5, PF_PERSON_HOME = 6,
};
enum PredicateCmp : u8 { CMP_LT = 0, CMP_LE = 1, CMP_EQ = 2, CMP_NE = 3, CMP_GE = 4, CMP_GT = 5 };
// M4 Deed subkinds (carried in Deed.subkind / Event.subkind on EK_DEED). APPEND-ONLY.
enum DeedSubkind : TagId {
    DS_NONE = 0,
    DS_DELIVER_GOODS = 1,
    DS_ESCORT_CARAVAN = 2,
    DS_RAID_CARAVAN = 3,
    DS_BURN_BUILDING = 4,
    DS_KILL_BANDIT_CAPTAIN = 5,
    DS_MEDIATE_FEUD = 6,
    DS_SETTLE_DEBT = 7,
    DS_RESCUE_MISSING = 8,
    DS_CLEAR_LAIR = 9,                   // DK_KILL: the den that hunts round `place` is emptied (targets[0] = its site, or 0)
    DS_COUNT
};
// Named M4 Deed action identifiers for two-phase Deed submission helpers.
enum M4DeedAction : u16 {
    DEED_DELIVER_GOODS = DS_DELIVER_GOODS,
    DEED_ESCORT_CARAVAN = DS_ESCORT_CARAVAN,
    DEED_RAID_CARAVAN = DS_RAID_CARAVAN,
    DEED_BURN_BUILDING = DS_BURN_BUILDING,
    DEED_KILL_BANDIT_CAPTAIN = DS_KILL_BANDIT_CAPTAIN,
    DEED_MEDIATE_FEUD = DS_MEDIATE_FEUD,
    DEED_SETTLE_DEBT = DS_SETTLE_DEBT,
    DEED_RESCUE_MISSING = DS_RESCUE_MISSING,
};
// SchedulePhase (§11.4, 0..7). APPEND-ONLY.
enum SchedulePhase : u8 {
    SP_SLEEP = 0, SP_WORK = 1, SP_MEAL = 2, SP_SOCIAL = 3,
    SP_ERRAND = 4, SP_WORSHIP = 5, SP_SHELTER = 6, SP_EMERGENCY = 7, SP_COUNT
};
} // namespace chr
