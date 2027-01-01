// Lairs as living things (GAME_PLAN 4.6 "Lairs"; ledger P38; cloud PR 2026-12-23): SR_LAIR rows of World.sites.
#pragma once
#include "world.h"

namespace chr {
// World making under the living economy: dens in the wild by monsters.pressure (none = none). No other world gets one,
// and a save from before them has none and stays as it was.
void lairs_make(World& w);
// P5 daily, serial: each den lives on its own day of the month (grow, breed out, raid, be hunted, be found again).
void lairs_day(World& w, Tick t);
// The largest living den that hunts round `sid` (the town nearest to it), 0 when there is none.
EntityId lair_of_town(const World& w, EntityId sid);
EntityId lair_town(const World& w, const Site& l);      // the town a den lies by (0: none)
bool lair_alive(const World& w, EntityId id);
// The den falls on its town now: stores, herds, safety; its event (0 when nothing came of it).
EventId lair_raid(World& w, EntityId lair, EventId cause);
// Beasts killed at the den; the last of them empties it. `by` = who did it (a person or the town).
void lair_cull(World& w, EntityId lair, u32 killed);
// The beasts one hunt of `men` of the watch brings down (the month's own hunt and the moot's): it thins a den.
u32 lair_hunt_bag(i32 men);

// The guard against a standstill (GAME_PLAN 2 "dynamism meter"; ledger G033; sim.stagnation_guard, living politics).
constexpr i64 kStandstillYears = 50;
bool moves_a_border(u16 event_kind);
// What the monthly injector chances are multiplied by: 1 until the map has stood still for kStandstillYears, then one
// more for every ten years, at most 4.
fx standstill_scale(const World& w, Tick t);
// Two more pressure injectors (GAME_PLAN 2, ledger G032; living models only): beasts driven into a province from outside
// it, and a prophet in one of its towns. False when nothing came of it.
bool beasts_migrate(World& w, EntityId province);
bool prophet_arises(World& w, EntityId province);
} // namespace chr
