// Named RNG streams (SIM_CONTRACT §4.3). High byte = domain, low byte = sub-stream.
// APPEND-ONLY: never renumber, never reuse. Only the streams the prototype draws from are listed
// in kStreamUsed (tests/lint checks every Stream used in src/ appears in §13.3 of the contract).
#pragma once
#include "types.h"

namespace chr {
enum class Stream : u16 {
    SYS_ApplyOrder = 0x0001, SYS_IdSalt = 0x0002, SYS_Diag = 0x0003,
    WG_Height = 0x0101, WG_Warp = 0x0102, WG_Rivers = 0x0103, WG_Climate = 0x0104, WG_Biomes = 0x0105,
    WG_Resources = 0x0106, WG_SiteFounding = 0x0107, WG_Cultures = 0x0108, WG_Factions = 0x0109,
    WG_Roads = 0x010A, WG_POI = 0x010B, WG_Lairs = 0x010C, WG_Provinces = 0x010D,
    GEN_Name = 0x0201, GEN_Traits = 0x0202, GEN_Quirks = 0x0203, GEN_Look = 0x0204, GEN_Attributes = 0x0205,
    GEN_Ambition = 0x0206, GEN_Faith = 0x0207, GEN_Skills = 0x0208,
    DEM_Birth = 0x0301, DEM_Death = 0x0302, DEM_Marriage = 0x0303, DEM_Migration = 0x0304,
    DEM_Illness = 0x0305, DEM_Twins = 0x0306,
    DEM_NotableDeath = 0x0307,                        // appended M0 review: notables no longer share DEM_Death
    ECO_Production = 0x0401, ECO_Price = 0x0402, ECO_Caravan = 0x0403, ECO_RoadDecay = 0x0404,
    ECO_Growth = 0x0405, ECO_Trade = 0x0406,
    PPL_Decision = 0x0501, PPL_Opinion = 0x0502, PPL_Memory = 0x0503, PPL_Rumour = 0x0504,
    PPL_Schedule = 0x0505, PPL_CatchUp = 0x0506, PPL_Lie = 0x0507,
    POL_Policy = 0x0601, POL_Succession = 0x0602, POL_Plot = 0x0603, POL_Diplomacy = 0x0604,
    POL_War = 0x0605, POL_Battle = 0x0606, POL_Admin = 0x0607, POL_Justice = 0x0608,
    POL_RevoltResponse = 0x0609,                      // appended M0 review: reactions no longer share POL_War
    POL_Colony = 0x060A,                              // M1 S10: free settlements band into colonies
    INJ_Roll = 0x0701, INJ_Plague = 0x0702, INJ_Drought = 0x0703, INJ_MonsterMigration = 0x0704,
    INJ_Omen = 0x0705, INJ_Prophet = 0x0706, INJ_OreStrike = 0x0707,
    // M1 Track S: abstract fire (SIM_CONTRACT §12; owner decision 8).
    FIRE_Ignite = 0x0801, FIRE_Spread = 0x0802, FIRE_Response = 0x0803, FIRE_Rebuild = 0x0804, FIRE_Casualty = 0x0805,
};
inline u16 stream_domain(Stream s) { return (u16)s >> 8; }
// Index into the per-stream scale tables: 16 domains x 32 sub-streams.
constexpr u32 kStreamSlots = 16 * 32;
inline u32 stream_slot(Stream s) { return (((u16)s >> 8) & 15) * 32 + ((u16)s & 31); }
} // namespace chr
