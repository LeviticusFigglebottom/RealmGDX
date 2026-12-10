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
enum PartyKind : u8 { PK_ARMY = 0, PK_CARAVAN, PK_WARBAND };
enum PartyOrder : u8 { PO_IDLE = 0, PO_TRADE = 1, PO_RETURN = 2, PO_TRAVEL = 3, PO_SIEGE = 4 };
enum SituationKind : u8 { SK_SHORTAGE = 0, SK_FEUD, SK_THREAT, SK_DEBT, SK_MISSING, SK_SUCCESSION, SK_PLOT, SK_FIRE };
enum Bond : u16 { BOND_KIN = 1, BOND_SPOUSE = 2, BOND_RIVAL = 4, BOND_OATH = 8, BOND_DEBT = 16, BOND_LOVER = 32, BOND_MENTOR = 64, BOND_LIEGE = 128 };
enum TreatyKind : u8 { TK_MARRIAGE_PACT = 1 };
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
    EK_COUNT
};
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
};
// Reaction kinds (P1).
enum ReactionKind : u16 { RK_SUCCESSION = 1, RK_RESPOND_REVOLT = 2 };
// Journal kinds (§15.3).
enum JournalKind : u8 { JK_COMMAND = 0, JK_DEED, JK_SET_KNOB, JK_SET_FOCUS, JK_PROMOTE, JK_DEMOTE };
} // namespace chr
