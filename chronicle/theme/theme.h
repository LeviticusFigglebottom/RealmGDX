// Fantasy theme stand-in (SIM_CONTRACT §14): turns NameRef seeds, core tokens and Events into words
// and colours. Shared by chronicle_cli and the GDExtension binding so both print identical text.
// This is the theme side: the library (chronicle/src) never sees these nouns.
#pragma once
#include <string>
#include "world.h"
#include "world_sites.h"

namespace theme {
std::string place_name(chr::u32 seed);
std::string person_name(const chr::World& w, chr::EntityId id);
std::string given_name(chr::u32 name_seed);    // the words person_name gives a person of that seed
std::string person_name_at(const chr::World& w, chr::EntityId id, chr::Tick t);   // whom the id meant then (a player's heir keeps the id)
std::string realm_name(const chr::World& w, chr::EntityId id);
std::string town(const chr::World& w, chr::EntityId id);
std::string date(chr::Tick t);
const char* trait_name(int t);
const char* good_name(int g);
const char* good_theme_id(int g);             // §6.4 fantasy theme id: grain, meat_fish, timber, ...
std::string animal_name(chr::u32 name_seed);  // named individual animals (empty when name_seed == 0)
const char* role_name(chr::TagId r);
const char* biome_name(int b);              // registry biome id (data/biomes) for a core biome class
// Worldgen / Cloud K & L POI site theme labels (RECORDS.md §4).
const char* poi_id(chr::u16 poi_code);
const char* dungeon_origin_id(chr::u8 origin);
const char* occupant_id(chr::u8 occ);
std::string site_story(const chr::World& w, const chr::PoiSiteRow& r);
std::string site_history_detail(const chr::World& w, const chr::PoiSiteHistory& h);
// One line per event (theme grammar stand-in). Empty for kinds without text.
std::string describe(const chr::World& w, const chr::Event& e);
// Events the chronicle ticker and the divergence test print ("major history").
bool is_major(const chr::Event& e, chr::fx min_importance);
// Colours as 0xRRGGBB.
chr::u32 realm_color(const chr::World& w, chr::EntityId f);
chr::u32 biome_color(int b, int height);
} // namespace theme
