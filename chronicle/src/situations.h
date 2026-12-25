// M4 6 Quest-Kind Situations & Visible Clocks (SIM_CONTRACT v0.4 §6.11, GAME_PLAN M4, data/quests/*).
// Kinds: shortage (0), feud (1), threat (2), debt (3), missing_person (4), caravan_missing (7).
// Ladders: standard (simmer -> boil -> crisis -> due) and recurring (simmer -> strike x3 -> fail).
// Organic resolution without the player transitions cleanly to SS_MOOT with a rumour Info row.
#pragma once
#include <string>
#include <vector>
#include "world.h"

namespace chr {

struct SituationClockInfo {
    u8 stage = CS_SIMMER;
    fx progress = 0;           // 0..FX_ONE
    i64 days_remaining = 0;    // >= 0
    i64 ticks_remaining = 0;   // >= 0
    fx urgency = 0;            // 0..FX_ONE (clocks.json formula)
};

// Pure read-only clock evaluation for any Situation at tick `t`.
SituationClockInfo situation_clock(const World& w, const Situation& s, Tick t);
bool is_m4_situation_kind(u8 kind);

// Core token strings.
const char* situation_kind_token(u8 kind);
const char* situation_state_token(u8 state);
const char* clock_ladder_token(u8 ladder);
const char* clock_stage_token(u8 stage);
const char* situation_outcome_token(u8 outcome);

// Queries (ascending EntityId order). settlement_id == 0 returns all open M4 situations in the world.
std::vector<EntityId> active_situations(const World& w, EntityId settlement_id, bool include_closed = false);
bool has_open_situation(const World& w, EntityId place, u8 kind);
EntityId find_open_situation(const World& w, EntityId place, u8 kind);

// APPLY-phase helpers (serial only): open or close an M4 Situation with full event & rumour wiring.
void open_lair_threat(World& w, EntityId sid, EntityId lair, EventId cause);   // a den's raid asks for help (lairs.cpp)
EntityId open_m4_situation(World& w, u8 kind, EntityId place,
                           EntityId w0, EntityId w1, EntityId w2,
                           EntityId s0, EntityId s1, EntityId s2,
                           EventId cause0, EventId cause1,
                           fx stakes, TagId subkind, const SituationPredicate& pred);
EventId close_m4_situation(World& w, EntityId sit_id, u8 new_state, u8 outcome,
                           EntityId agent, EventId cause0, bool player_involved);

// Causal chain walk (§9.2): returns EventIds from `ev` back along causes[0] (falling back to causes[1]), up to `depth`.
std::vector<EventId> event_why_ids(const World& w, EventId ev, int max_depth = 12);
// True iff any ancestor within `max_depth` hops (walking both causes[0] and causes[1]) has EF_PLAYER.
bool event_worldline(const World& w, EventId ev, int max_depth = 12);

// Canonical one-line JSON views (integer fixed-point formatting, never exposes world_seed).
std::string situation_json(const World& w, const Situation& s);
std::string situations_json(const World& w, const std::vector<EntityId>& ids);

} // namespace chr
