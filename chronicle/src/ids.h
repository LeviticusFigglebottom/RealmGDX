// Entity IDs (SIM_CONTRACT §5): [0][type:7][H:1][payload:55]. Serial payloads start at 1 and are
// never reused. Hashed IDs (H = 1) are promoted commoners (§5.3, promoted_id below).
#pragma once
#include "types.h"
#include "rng.h"

namespace chr {
enum EntityType : u8 {
    T_NULL = 0, T_PERSON = 1, T_HOUSEHOLD = 2, T_SETTLEMENT = 3, T_PROVINCE = 4, T_FACTION = 5,
    T_PARTY = 6, T_SITE = 7, T_ITEM = 8, T_EVENT = 9, T_SITUATION = 10, T_BUILDING = 11,
    T_QUEST = 12, T_ROUTE = 13, T_POLICY = 14, T_LAIR = 15, T_ANIMAL = 16, T_DEBUG = 127,
};
constexpr u64 PAYLOAD_MASK_55 = (1ull << 55) - 1;
constexpr EntityId make_id(EntityType t, u64 serial) { return ((u64)t << 56) | (serial & PAYLOAD_MASK_55); }
constexpr u8 id_type(EntityId id) { return (u8)(id >> 56); }
constexpr bool id_hashed(EntityId id) { return (id >> 55) & 1; }
constexpr u64 id_serial(EntityId id) { return id & PAYLOAD_MASK_55; }
constexpr size_t id_index(EntityId id) { return (size_t)(id_serial(id) - 1); }   // serial -> vector slot
constexpr EntityId make_hashed_id(EntityType t, u64 h) { return ((u64)t << 56) | (1ull << 55) | (h & PAYLOAD_MASK_55); }

// SIM_CONTRACT §5.3, verbatim. The world seed is deliberately not part of the ID.
constexpr EntityId promoted_id(EntityId settlement, u32 household_slot, Tick birth_tick, u8 twin_index, u32 retry = 0) {
    u64 h = mix64(0x50524F4D4F544521ull ^ settlement);            // "PROMOTE!"
    h = mix64(h ^ (((u64)household_slot << 8) | twin_index));
    h = mix64(h ^ (u64)birth_tick);
    for (u32 k = 1; k <= retry; ++k) h = mix64(h ^ k);            // collision retry (§5.3)
    return make_hashed_id(T_PERSON, h);
}
} // namespace chr
