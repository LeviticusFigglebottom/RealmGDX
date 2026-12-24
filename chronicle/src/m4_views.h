// M4 Read-Only Views (SIM_CONTRACT v0.4 §6.4, §6.8, §11.4, §17.2):
//   - Local settlement price table & price-board feed (`settlement_prices`)
//   - Active physical caravan & party snapshots (`active_caravans`, `party_view`, `parties_near`)
//   - Closed-form NPC room-slot schedule anchors (`schedule_of`)
// Pure fixed-point C++ (no floats, no theme nouns); float display conversion lives only in CLI/GDExtension.
#pragma once
#include <string>
#include <vector>
#include "world.h"

namespace chr {

// ---- Local Settlement Price Board (§6.4, §17.2) ----
struct PriceGoodRow {
    u8 index = 0;
    fx base = 0;
    fx price = 0;
    fx price_smoothed = 0;
    fx index_ratio = 0;          // price / base
    fx trend = 0;                // (price - price_smoothed) / price_smoothed
    u8 band = 2;                 // 0 glut, 1 cheap, 2 fair, 3 dear, 4 scarce
    fxl stock = 0;
    fxl demand = 0;
    EventId last_shock_event = 0;
};
struct NeighbourPrices {
    EntityId settlement = 0;
    fx prices_smoothed[NUM_GOODS] = {};
};
struct PriceBoard {
    EntityId settlement = 0;
    Tick tick = 0;
    fx price_band = 0;
    PriceGoodRow goods[NUM_GOODS];
    std::vector<NeighbourPrices> neighbours;
};

bool settlement_prices(const World& w, EntityId settlement_id, PriceBoard& out);
std::string settlement_prices_json(const PriceBoard& pb);

// ---- Active Caravans & Party Snapshots (§6.8, §17.2) ----
struct PartySnapshot {
    EntityId id = 0;
    u8 kind = PK_ARMY;
    EntityId owner = 0;
    EntityId leader = 0;
    std::vector<EntityId> notables;
    EntityId home = 0;
    EntityId origin = 0;         // leg origin settlement (caravans)
    EntityId goal = 0;           // leg destination settlement
    u8 order = PO_IDLE;
    bool relief = false;         // grain for a hungry town, by its ruler's order (PTF_RELIEF)
    i32 x = 0, z = 0;            // evaluated party_pos(p, tick)
    i32 origin_x = 0, origin_z = 0;
    i32 speed = 0;
    u32 troops = 0;
    fx strength = 0;
    fx morale = 0;
    fx supplies = 0;
    Tick depart = 0, arrive = 0;
    i32 progress = 0;            // 0..1000 fixed-point leg progress
    fxl cargo[NUM_GOODS] = {};
};

bool party_snapshot(const World& w, EntityId party_id, PartySnapshot& out);
std::vector<PartySnapshot> active_caravans(const World& w);
std::vector<PartySnapshot> parties_near(const World& w, i32 x, i32 z, i64 radius_vox);
std::string party_snapshot_json(const PartySnapshot& p);
std::string caravans_json(const std::vector<PartySnapshot>& list);

// ---- Closed-Form Room-Slot Schedule Anchors (§11.4, §17.2) ----
struct ScheduleAnchor {
    EntityId person = 0;
    Tick tick = 0;
    u8 phase = SP_SLEEP;
    EntityId building = 0;
    EntityId place = 0;
    const char* room_kind = "hearth_room";
    const char* slot_kind = "";
    i32 slot_index = -1;
    const char* owner_scope = "public";
    const char* hours_template = "";
    i32 phase_start = 0;
    i32 phase_end = 0;
    const char* override_token = "";
    i32 jitter_x = 0, jitter_z = 0;
};

bool schedule_of(const World& w, EntityId person_id, Tick t, ScheduleAnchor& out);

// ---- The fates of realms a town still speaks of (§20.15) ----
struct FateRow {
    EventId event = 0; Tick tick = 0;
    const char* what = "";     // heir (the throne by right) | coup | claim | fallen | plague
    const char* how = "";      // of the old ruler: died | battle | gallows | driven_out; "" for fallen and plague
    EntityId realm = 0, ruler = 0, old_ruler = 0, conqueror = 0, place = 0;
    u32 holders = 0, holders_here = 0;   // living notables who hold it in mind: of the town or its realm; of the town
};
// Newest first; only what a living notable of the town or of the realm that holds it remembers, `max_age` ticks back.
std::vector<FateRow> fates_remembered(const World& w, EntityId settlement, Tick max_age);

// ---- Core token strings (§6.4, §6.8, §10.1, §11.4, §14.2) ----
const char* good_core_token(u8 g);
std::vector<const char*> good_tag_tokens(u8 g);
const char* price_band_token(u8 band);
const char* party_kind_token(u8 kind);
const char* party_order_token(u8 order);
const char* deed_kind_token(u16 kind);
const char* deed_subkind_token(TagId sub);
const char* schedule_phase_token(u8 phase);

} // namespace chr
