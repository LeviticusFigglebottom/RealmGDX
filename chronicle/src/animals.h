// M4 Owned & Biome Animals (SIM_CONTRACT v0.4 §6.13, §17.2; ANML chunk v1).
// Fixed 76-byte wire row (16 little-endian scalars, bare u32 name_seed, DLT2 F = 16).
// Per-head Bubble seeds come from GEN_AnimalTraits (key = head_index + 1); key = 0 is reserved
// for row genesis (bold, hot). Bubble never reads world_seed (§4.4, §6.13).
#pragma once
#include <string>
#include <vector>
#include "world.h"

namespace chr {

// Species metadata (content tokens, §14.2).
const char* animal_species_token(TagId species);
const char* animal_kind_token(u8 kind);
fx animal_species_base_value(TagId species);
u16 animal_species_herd_cap(TagId species);
bool animal_species_is_predator(TagId species);

// Chronicle-derived Bubble seeds (§6.13, §17.2). Returns 0 if invalid, dead, or head_index >= count.
u32 animal_head_seed(const World& w, const Animal& a, u32 head_index);
u32 animal_head_seed(const World& w, EntityId animal_id, u32 head_index);
u32 animal_plan_seed(const World& w, const Animal& a);   // == animal_head_seed(w, a, 0) (key = 1)

// Queries (ascending EntityId order, alive only).
std::vector<EntityId> animals_at(const World& w, EntityId place);
std::vector<EntityId> animals_in_settlement(const World& w, EntityId settlement_id);

// APPLY-phase mutation helper: lose `lost` heads; clears AF_ALIVE and sets death_tick when count reaches 0.
void animal_reduce_count(World& w, EntityId animal_id, u16 lost);

// Canonical one-line JSON views (integer fixed-point formatting, never exposes world_seed).
std::string animal_json(const World& w, const Animal& a, const std::string& display_name);
std::string animals_json(const World& w, const std::vector<EntityId>& ids);

} // namespace chr
