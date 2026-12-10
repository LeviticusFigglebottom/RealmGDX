// Named RNG streams (SIM_CONTRACT §4.3). High byte = domain, low byte = sub-stream.
// APPEND-ONLY: never renumber, never reuse. This is the whole v0.3 registry (every constant of §4.3,
// each in exactly one schema rng_streams[] entry); constants no Chronicle system draws from yet are
// declared so their scale knobs can be bound (worldgen.cpp resolve_params) and tools can name them.
#pragma once
#include "types.h"

namespace chr {
enum class Stream : u16 {
    SYS_ApplyOrder = 0x0001, SYS_IdSalt = 0x0002, SYS_Diag = 0x0003,
    WG_Height = 0x0101, WG_Warp = 0x0102, WG_Rivers = 0x0103, WG_Climate = 0x0104, WG_Biomes = 0x0105,
    WG_Resources = 0x0106, WG_SiteFounding = 0x0107, WG_Cultures = 0x0108, WG_Factions = 0x0109,
    WG_Roads = 0x010A, WG_POI = 0x010B, WG_Lairs = 0x010C, WG_Provinces = 0x010D,
    WG_Faiths = 0x010E, WG_Myth = 0x010F, WG_Calendar = 0x0110, WG_Ley = 0x0111,          // v0.3
    GEN_Name = 0x0201, GEN_Traits = 0x0202, GEN_Quirks = 0x0203, GEN_Look = 0x0204, GEN_Attributes = 0x0205,
    GEN_Ambition = 0x0206, GEN_Faith = 0x0207, GEN_Skills = 0x0208,
    GEN_Background = 0x0209,                                                               // v0.2 registry
    GEN_EraName = 0x020A, GEN_AnimalTraits = 0x020B,                                       // v0.3
    DEM_Birth = 0x0301, DEM_Death = 0x0302, DEM_Marriage = 0x0303, DEM_Migration = 0x0304,
    DEM_Illness = 0x0305, DEM_Twins = 0x0306,
    DEM_NotableDeath = 0x0307,                        // appended M0 review: notables no longer share DEM_Death
    ECO_Production = 0x0401, ECO_Price = 0x0402, ECO_Caravan = 0x0403, ECO_RoadDecay = 0x0404,
    ECO_Growth = 0x0405, ECO_Trade = 0x0406,
    PPL_Decision = 0x0501, PPL_Opinion = 0x0502, PPL_Memory = 0x0503, PPL_Rumour = 0x0504,
    PPL_Schedule = 0x0505, PPL_CatchUp = 0x0506, PPL_Lie = 0x0507,
    PPL_Witness = 0x0508,                                                                  // v0.2 registry
    POL_Policy = 0x0601, POL_Succession = 0x0602, POL_Plot = 0x0603, POL_Diplomacy = 0x0604,
    POL_War = 0x0605, POL_Battle = 0x0606, POL_Admin = 0x0607, POL_Justice = 0x0608,
    POL_RevoltResponse = 0x0609,                      // appended M0 review: reactions no longer share POL_War
    POL_Colony = 0x060A,                              // M1 S10: free settlements band into colonies
    POL_Verdict = 0x060B,                                                                  // v0.3
    INJ_Roll = 0x0701, INJ_Plague = 0x0702, INJ_Drought = 0x0703, INJ_MonsterMigration = 0x0704,
    INJ_Omen = 0x0705, INJ_Prophet = 0x0706, INJ_OreStrike = 0x0707,
    INJ_DarkEvent = 0x0708,                                                                // v0.2 registry
    // M1 Track S: abstract fire (SIM_CONTRACT §12; owner decision 8).
    FIRE_Ignite = 0x0801, FIRE_Spread = 0x0802, FIRE_Response = 0x0803, FIRE_Rebuild = 0x0804, FIRE_Casualty = 0x0805,
    MON_LairGrowth = 0x0901, MON_Raid = 0x0902, MON_Migrate = 0x0903, MON_Spawn = 0x0904, MON_Bestiary = 0x0905,
    MON_Hunt = 0x0906, MON_Response = 0x0907,                                              // v0.3: 06-07
    QST_Detect = 0x0A01, QST_Beat = 0x0A02, QST_Twist = 0x0A03, QST_Director = 0x0A04, QST_Reward = 0x0A05,
    QST_Moot = 0x0A06, QST_Complication = 0x0A07, QST_Callback = 0x0A08,                   // v0.3: 07-08
    CNT_SettlementPlan = 0x0B01, CNT_BuildingPlan = 0x0B02, CNT_Interior = 0x0B03, CNT_DungeonPlan = 0x0B04,
    CNT_NpcLook = 0x0B05, CNT_Loot = 0x0B06, CNT_Ageing = 0x0B07, CNT_BiomePOI = 0x0B08,
    CNT_BiomeQuirk = 0x0B09, CNT_Flora = 0x0B0A,                                           // v0.2 registry
    CNT_Text = 0x0B0B, CNT_Loadout = 0x0B0C, CNT_MonsterLook = 0x0B0D, CNT_SettlementIdentity = 0x0B0E,
    CNT_ItemLook = 0x0B0F,                                                                 // v0.3
    TRV_Encounter = 0x0C01, TRV_Weather = 0x0C02, TRV_Defeat = 0x0C03, TRV_News = 0x0C04,
    MAG_NpcCaster = 0x0D01, MAG_Backlash = 0x0D02, MAG_Surge = 0x0D03,
    MAG_Aptitude = 0x0D04, MAG_Lore = 0x0D05, MAG_Guild = 0x0D06, MAG_WitchHunt = 0x0D07,  // v0.3
    CRF_Variance = 0x0E01, CRF_Profile = 0x0E02, CRF_Repertoire = 0x0E03, CRF_Feast = 0x0E04,   // v0.3 domain
    PLR_Gather = 0x0F01, PLR_Farm = 0x0F02, PLR_Disease = 0x0F03, PLR_Gamble = 0x0F04,          // v0.3 domain
};
inline u16 stream_domain(Stream s) { return (u16)s >> 8; }
// Index into the per-stream scale tables: 16 domains x 32 sub-streams (0x0F PLR is the last domain that fits).
constexpr u32 kStreamSlots = 16 * 32;
inline u32 stream_slot(Stream s) { return (((u16)s >> 8) & 15) * 32 + ((u16)s & 31); }
} // namespace chr
