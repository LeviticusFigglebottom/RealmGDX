// Knob resolution and year-0 worldgen (World tier): the Map grid, settlements founded on resources,
// households by trade, provinces (cells on the Map), realms, notables and caravans.
// Every draw uses entity 0 (or the site's id) and a site/cell key (§4.4).
#include <algorithm>
#include "knobs.h"
#include "knob_ids.h"
#include "pipeline.h"
#include "lairs.h"

namespace chr {

void resolve_params(World& w, const Knobs& k, u64 seed) {
    Params& P = w.P;
    P.seed = seed;
    std::string size = k.option(KnobId::world_size, "medium");
    fx km = size == "custom" ? k.fixed(KnobId::world_size_km, fx_from_int(4)) : k.fixed(KnobId::world_size, fx_from_int(4));
    km = fx_clamp(km, FX_ONE, fx_from_int(64));
    P.world_edge_vox = (i32)fxl_round(fxl_mul(km, fxl_from_int(16000)));
    fx area = fx_mul(km, km);                                   // km^2
    P.gen_v2 = k.option(KnobId::world_generator, "classic") == "v2";
    // politics.model (docs/VISION.md section 4): auto follows the map; living runs v2 politics on any map, while
    // classic + auto stays bit-exact with its goldens.
    P.politics_v2 = P.gen_v2 || k.option(KnobId::politics_model, "auto") == "living";
    P.politics_living = k.option(KnobId::politics_model, "auto") == "living";
    {   // politics.government_mix for the classic map under living politics (v2 reads it with the world data).
        static const char* kGov[5] = {"monarchy", "council", "theocracy", "free_city", "chiefdom"};
        const json::Value& gm = k.raw(KnobId::politics_government_mix);
        for (int g = 0; g < 5; ++g) {
            const json::Value* v = gm.type == json::Value::Obj ? gm.get(kGov[g]) : nullptr;
            bool ok = v && v->type == json::Value::Num;
            const fx share = ok ? parse_decimal_fx(v->s, ok) : 0;
            P.gov_mix[g] = ok ? fx_max(0, share) : (g == 0 ? FX_ONE : 0);
        }
    }
    P.economy_living = k.option(KnobId::economy_model, "auto") == "living";
    P.wilderness = k.fixed(KnobId::world_wilderness_share, FXR(35, 100));
    fx n_fx = fx_mul(fx_mul(area, FXR(5, 2)), k.fixed(KnobId::settlement_density, FX_ONE)); // ~2.5/km^2
    if (P.gen_v2 && P.wilderness != FXR(35, 100)) {
        // v2 matches rules.cpp ($settlements.expected); classic & default 0.35 stay bit-exact with goldens.
        n_fx = fx_mul(n_fx, fx_max(FXR(1, 10), fx_add(FX_ONE - P.wilderness, FXR(35, 100))));
    }
    i32 n = fx_round(n_fx);
    fx cap = k.fixed(KnobId::perf_max_settlements, 0);
    if (cap > 0 && n > fx_floor(cap)) n = fx_floor(cap);
    P.n_settlements = n < 3 ? 3 : n;
    P.size_distribution = k.option(KnobId::settlement_size_distribution, "balanced");
    P.war_curve = k.option(KnobId::politics_war_curve, "flat");
    P.landmass = k.option(KnobId::world_landmass, "coastline");
    std::string mt = k.option(KnobId::settlement_max_tier, "city");
    P.max_tier = fx_from_int(mt == "hamlet" ? 0 : mt == "village" ? 1 : mt == "town" ? 2 : mt == "city" ? 3 : 4);
    P.growth_rate = k.fixed(KnobId::settlement_growth_rate, FX_ONE);
    P.notable_density = k.fixed(KnobId::people_notable_density, FX_ONE);
    P.trait_spread = k.fixed(KnobId::people_trait_spread, FX_ONE);
    P.demography_rate = k.fixed(KnobId::people_demography_rate, FX_ONE);
    P.volatility = k.fixed(KnobId::economy_volatility, FX_ONE);
    P.starting_wealth = k.fixed(KnobId::economy_starting_wealth, FX_ONE);
    P.price_band = k.fixed(KnobId::economy_price_band, fx_from_int(4));
    P.caravan_density = k.fixed(KnobId::economy_caravan_density, FX_ONE);
    P.max_realm_share = k.fixed(KnobId::politics_max_realm_share, FXR(85, 100));
    P.bounded = P.politics_living && P.max_realm_share < FXR(75, 100);
    if (P.politics_living) P.fear_share = fx_min(P.fear_share, fx_max(FXR(10, 100), P.max_realm_share));
    P.admin_mult = k.fixed(KnobId::politics_admin_capacity_mult, FXR(6, 10));
    P.plot_rate = k.fixed(KnobId::politics_plot_rate, FX_ONE);
    P.war_frequency = k.fixed(KnobId::politics_war_frequency, FX_ONE);
    P.dynamism = k.fixed(KnobId::sim_dynamism, FX_ONE);
    P.injector_rate = k.fixed(KnobId::sim_injector_rate, FX_ONE);
    P.sea_level = k.fixed(KnobId::world_sea_level, FXR(18, 100));
    P.mountainousness = k.fixed(KnobId::world_mountainousness, FX_ONE);
    P.rainfall = k.fixed(KnobId::world_rainfall, FX_ONE);
    P.resource_richness = k.fixed(KnobId::world_resource_richness, FX_ONE);
    P.fire_brigade_share = k.fixed(KnobId::sim_fire_brigade_share, FXR(25, 100));
    P.fire_spread_rate = k.fixed(KnobId::magic_fire_spread_rate, FX_ONE);
    P.fire_lethality = k.fixed(KnobId::sim_fire_lethality, FX_ONE);
    P.rebuild_rate = k.fixed(KnobId::sim_rebuild_rate, FX_ONE);
    P.fire_in_towns = k.fixed(KnobId::magic_fire_spread_in_towns, FX_ONE) != 0;
    P.firebreaks = k.fixed(KnobId::sim_firebreak_demolition, FX_ONE) != 0;
    std::string fr = k.option(KnobId::sim_fire_response, "organised");
    P.fire_response = fr == "none" ? FRS_NONE : (fr == "basic" ? FRS_BASIC : FRS_ORGANISED);
    if (!P.fire_in_towns) P.fire_spread_rate = fx_mul(P.fire_spread_rate, FXR(1, 2));   // no lot-to-lot spread
    k.int_range(KnobId::politics_realm_count, P.realm_lo, P.realm_hi, 1, 1);
    k.int_range(KnobId::politics_minor_realms, P.minor_lo, P.minor_hi, 0, 0);
    P.succ_primo = k.set_contains(KnobId::politics_succession_laws, "primogeniture", true);
    P.succ_elective = k.set_contains(KnobId::politics_succession_laws, "elective", true);
    P.inj_plague = k.set_contains(KnobId::sim_injector_set, "plague", true);
    P.inj_drought = k.set_contains(KnobId::sim_injector_set, "drought", true);
    P.inj_ore = k.set_contains(KnobId::sim_injector_set, "ore_strike", true);
    P.inj_migration = k.set_contains(KnobId::sim_injector_set, "monster_migration", true);   // both: living models only (lairs.cpp)
    P.inj_prophet = k.set_contains(KnobId::sim_injector_set, "prophet", true);
    P.culture_count = fx_floor(k.fixed(KnobId::culture_count, fx_from_int(5)));
    if (P.culture_count < 1) P.culture_count = 1;
    P.notable_budget = fx_floor(k.fixed(KnobId::perf_notable_budget, fx_from_int(4000)));
    P.quests_density = k.fixed(KnobId::quests_density, FX_ONE);
    P.quests_clock_speed = fx_clamp(k.fixed(KnobId::quests_clock_speed, FX_ONE), FXR(25, 100), fx_from_int(3));
    P.quests_moot_enabled = k.fixed(KnobId::quests_moot_enabled, FX_ONE) != 0;
    P.fauna_density = k.fixed(KnobId::monsters_fauna_density, FX_ONE);
    P.days_per_season = fx_floor(k.fixed(KnobId::time_days_per_season, fx_from_int(90)));
    if (P.days_per_season < 30) P.days_per_season = 30;
    // world.generator (worldgen lane): v2 reads the climate, hydrology and biome knobs and the biome registry.
    P.gen_v2 = k.option(KnobId::world_generator, "classic") == "v2";
    P.climate_c = k.fixed(KnobId::world_climate, fx_from_int(9));
    P.guilds = k.fixed(KnobId::factions_guilds, FX_ONE);
    P.wild = P.economy_living ? fx_clamp(fx_sub(k.fixed(KnobId::monsters_pressure, FXR(1, 2)), FXR(1, 2)), 0, fx_from_int(2)) : 0;
    P.lair_pressure = P.economy_living ? fx_clamp(k.fixed(KnobId::monsters_pressure, FXR(1, 2)), 0, fx_from_int(4)) : 0;
    P.lair_growth = k.fixed(KnobId::monsters_lair_growth, FX_ONE);
    P.lair_empty_ticks = (Tick)fx_floor(fx_mul(k.fixed(KnobId::monsters_recolonize_years, fx_from_int(3)), fx_from_int(360))) * TICKS_PER_DAY;
    P.stagnation_guard = k.fixed(KnobId::sim_stagnation_guard, FX_ONE) != 0;
    if (P.economy_living && !P.gen_v2)                 // (v2 grows its own woods by climate)
        P.hearth = fx_clamp(fx_add(FX_ONE, fx_div(fx_sub(fx_from_int(9), P.climate_c), fx_from_int(26))), FXR(1, 2), fx_from_int(2));
    P.climate_spread = k.fixed(KnobId::world_climate_spread, FX_ONE);
    P.climate_axis = k.option(KnobId::world_climate_axis, "north_south");
    P.river_density = k.fixed(KnobId::world_river_density, FX_ONE);
    P.lake_density = k.fixed(KnobId::world_lake_density, FX_ONE);
    P.patch_km = fx_max(FXR(1, 4), k.fixed(KnobId::biomes_patch_scale_km, FX_ONE));
    P.climate_fidelity = fx_clamp(k.fixed(KnobId::biomes_climate_fidelity, FXR(75, 100)), 0, FX_ONE);
    P.biome_target = fx_floor(k.fixed(KnobId::biomes_target_count, 0));
    w.wd = WorldData();
    if (P.gen_v2) {
        std::string err;
        if (!load_world_data(w.wd, k.data_dir(), k, err)) w.wd_error = err;
    }

    // RNG: seed, per-domain salts (rng.salt.<domain>) and the stream intensity table of
    // SIM_CONTRACT §13.3 (chance() and bell() apply these automatically).
    RngCtx& R = w.R;
    R.set_seed(seed);
    static const KnobId salts[16] = {KnobId::rng_salt_sys, KnobId::rng_salt_wg, KnobId::rng_salt_gen, KnobId::rng_salt_dem,
                                     KnobId::rng_salt_eco, KnobId::rng_salt_ppl, KnobId::rng_salt_pol, KnobId::rng_salt_inj,
                                     KnobId::rng_salt_fire, KnobId::rng_salt_mon, KnobId::rng_salt_qst, KnobId::rng_salt_cnt,
                                     KnobId::rng_salt_trv, KnobId::rng_salt_mag, KnobId::rng_salt_crf, KnobId::rng_salt_plr};
    for (int d = 0; d < 16; ++d) R.salt[d] = (u32)fx_floor(k.fixed(salts[d], 0));   // domain index = stream high byte
    auto chance = [&](Stream s, fx v) { R.chance_scale[stream_slot(s)] = v; };
    auto spread = [&](Stream s, fx v) { R.spread_scale[stream_slot(s)] = v; };
    spread(Stream::GEN_Traits, P.trait_spread);
    chance(Stream::DEM_Birth, P.demography_rate);
    chance(Stream::DEM_Death, P.demography_rate);
    chance(Stream::DEM_Marriage, P.demography_rate);
    chance(Stream::DEM_NotableDeath, P.demography_rate);
    chance(Stream::DEM_Migration, k.fixed(KnobId::people_migration_rate, FX_ONE));
    spread(Stream::ECO_Production, P.volatility);
    spread(Stream::ECO_Price, P.volatility);
    chance(Stream::ECO_Caravan, P.caravan_density);
    chance(Stream::ECO_Growth, P.growth_rate);
    spread(Stream::PPL_Decision, P.dynamism);
    spread(Stream::PPL_Opinion, k.fixed(KnobId::people_opinion_volatility, FX_ONE));
    chance(Stream::PPL_Rumour, k.fixed(KnobId::people_rumor_speed, FX_ONE));
    spread(Stream::PPL_Schedule, k.fixed(KnobId::people_schedule_jitter, FX_ONE));
    spread(Stream::PPL_CatchUp, k.fixed(KnobId::people_schedule_jitter, FX_ONE));
    chance(Stream::POL_Plot, P.plot_rate);
    chance(Stream::POL_War, P.war_frequency);
    chance(Stream::POL_RevoltResponse, k.fixed(KnobId::politics_revolt_response, FX_ONE));
    chance(Stream::POL_Diplomacy, k.fixed(KnobId::politics_diplomacy_rate, FX_ONE));
    spread(Stream::POL_Battle, k.fixed(KnobId::combat_autoresolve_variance, FX_ONE));
    chance(Stream::POL_Succession, k.fixed(KnobId::politics_succession_crisis_rate, FX_ONE));
    chance(Stream::POL_Justice, k.fixed(KnobId::politics_law_harshness, FX_ONE));
    chance(Stream::POL_Colony, k.fixed(KnobId::politics_colony_founding, FXR(3, 10)));
    chance(Stream::INJ_Roll, fx_mul(P.injector_rate, P.dynamism));
    chance(Stream::FIRE_Ignite, k.fixed(KnobId::sim_town_fire_rate, FX_ONE));
    spread(Stream::FIRE_Spread, P.fire_spread_rate);
    chance(Stream::FIRE_Rebuild, P.rebuild_rate);
    chance(Stream::FIRE_Casualty, P.fire_lethality);
    // v0.3 (§19.1 item 3): every constant declared since v0.2 is bound to the first knob of its §13.3
    // row, for both chance() and bell(). None of them is drawn by Chronicle yet (no hash effect); a
    // first knob that is not a scale (int / int_range / bool, or an enum without values{}) leaves 1.0.
    static const struct { Stream s; KnobId k; } kBind[] = {
        {Stream::WG_Faiths, KnobId::culture_lore_variety}, {Stream::WG_Myth, KnobId::culture_lore_variety},
        {Stream::WG_Calendar, KnobId::culture_lore_variety}, {Stream::WG_Ley, KnobId::magic_ley_density},
        {Stream::GEN_Background, KnobId::player_background_mode}, {Stream::GEN_AnimalTraits, KnobId::people_trait_spread},
        {Stream::PPL_Witness, KnobId::player_crime_witnesses}, {Stream::POL_Verdict, KnobId::politics_law_harshness},
        {Stream::INJ_DarkEvent, KnobId::content_dark_events},
        {Stream::MON_LairGrowth, KnobId::monsters_pressure}, {Stream::MON_Raid, KnobId::monsters_raid_rate},
        {Stream::MON_Migrate, KnobId::monsters_migration_rate}, {Stream::MON_Spawn, KnobId::monsters_pressure},
        {Stream::MON_Bestiary, KnobId::monsters_pressure}, {Stream::MON_Hunt, KnobId::monsters_raid_rate},
        {Stream::MON_Response, KnobId::monsters_sim_coupling},
        {Stream::QST_Detect, KnobId::quests_density}, {Stream::QST_Beat, KnobId::quests_density},
        {Stream::QST_Twist, KnobId::quests_twist_rate}, {Stream::QST_Director, KnobId::quests_director_strength},
        {Stream::QST_Reward, KnobId::quests_reward_scale}, {Stream::QST_Moot, KnobId::quests_clock_speed},
        {Stream::QST_Complication, KnobId::quests_complication_rate}, {Stream::QST_Callback, KnobId::quests_callback_rate},
        {Stream::CNT_SettlementPlan, KnobId::content_variety}, {Stream::CNT_BuildingPlan, KnobId::content_variety},
        {Stream::CNT_Interior, KnobId::content_clutter}, {Stream::CNT_NpcLook, KnobId::content_variety},
        {Stream::CNT_Loot, KnobId::dungeon_loot_richness}, {Stream::CNT_Ageing, KnobId::content_ruin_frequency},
        {Stream::CNT_BiomePOI, KnobId::world_poi_density}, {Stream::CNT_BiomeQuirk, KnobId::biomes_quirk_intensity},
        {Stream::CNT_Flora, KnobId::content_flora_density}, {Stream::CNT_Text, KnobId::history_chronicler_bias},
        {Stream::CNT_Loadout, KnobId::combat_arms_level}, {Stream::CNT_MonsterLook, KnobId::content_variety},
        {Stream::CNT_SettlementIdentity, KnobId::settlement_identity_strength}, {Stream::CNT_ItemLook, KnobId::content_variety},
        {Stream::TRV_Encounter, KnobId::travel_encounter_rate}, {Stream::TRV_Weather, KnobId::weather_variability},
        {Stream::TRV_News, KnobId::people_rumor_speed},
        {Stream::MAG_NpcCaster, KnobId::magic_npc_casters}, {Stream::MAG_Backlash, KnobId::magic_backlash},
        {Stream::MAG_Surge, KnobId::magic_wild_surges}, {Stream::MAG_Aptitude, KnobId::magic_prevalence},
        {Stream::MAG_Lore, KnobId::magic_lore_density}, {Stream::MAG_Guild, KnobId::magic_guild_politics},
        {Stream::MAG_WitchHunt, KnobId::magic_witch_hunts},
        {Stream::CRF_Variance, KnobId::crafting_variance}, {Stream::CRF_Profile, KnobId::crafting_regional_spread},
        {Stream::CRF_Repertoire, KnobId::crafting_lore_density}, {Stream::CRF_Feast, KnobId::crafting_feast_impact},
        {Stream::PLR_Gather, KnobId::player_gather_yield}, {Stream::PLR_Farm, KnobId::player_farm_variance},
        {Stream::PLR_Disease, KnobId::people_disease_virulence}, {Stream::PLR_Gamble, KnobId::player_gamble_luck},
        // GEN_EraName (history.era_min_years: int), CNT_DungeonPlan (dungeon.depth: int_range) and
        // TRV_Defeat (combat.permadeath: bool) have no scale as their first knob: they stay 1.0.
    };
    for (auto& b : kBind) {
        KnobType t = kKnobType[(u16)b.k];
        if (t != KnobType::Float && t != KnobType::Enum) continue;
        fx v = k.fixed(b.k, FX_ONE);
        chance(b.s, v); spread(b.s, v);
    }
    w.knob_text = k.canonical_text();
}

namespace {
constexpr fx F(i64 n, i64 d) { return FXR(n, d); }
i64 dist2(const Settlement& a, const Settlement& b) {
    i64 dx = a.x - b.x, dz = a.z - b.z;
    return dx * dx + dz * dz;
}
// How well a registry biome suits a culture (v2): its homeland weight for the biome, else 0.4 x its tolerance for
// the biome's family, else 0; -1 for a family it avoids.
fx culture_affinity(const World& w, const CultureDef& c, u8 rb) {
    if (rb >= w.wd.biomes.size()) return 0;
    const BiomeDef& b = w.wd.biomes[rb];
    for (auto& h : c.homeland) if (h.first == b.id) return h.second;
    for (auto& a : c.avoid) if (a == b.family) return -FX_ONE;
    for (auto& t : c.tolerated) if (t.first == b.family) return fx_mul(t.second, F(4, 10));
    return 0;
}
u32 tier_for_pop(u32 pop) { return pop < 150 ? 0 : pop < 500 ? 1 : pop < 1500 ? 2 : pop < 5000 ? 3 : 4; }

// Mean resources of a site: the cell and 8 points 12 cells out (about 200 m), plus "water near".
fx site_score(const fx r[NUM_RES]) {
    fx s = fx_add(r[RES_FERTILITY], fx_mul(F(1, 2), r[RES_PASTURE]));
    s = fx_add(s, fx_add(fx_mul(F(3, 10), r[RES_FOREST]), fx_mul(F(25, 100), r[RES_STONE])));
    s = fx_add(s, fx_add(fx_mul(F(6, 10), r[RES_ORE]), fx_mul(F(35, 100), r[RES_WATER])));
    return s;
}
} // namespace

// The land around a spot: the mean of nine cells of the Map (also places.cpp).
void site_resources(const World& w, i32 x, i32 z, fx* out) {
    const Map& m = w.map;
    i32 cx = x / m.cell_vox, cz = z / m.cell_vox, r = std::max(2, 3072 / m.cell_vox);
    static const i32 dx[9] = {0, 1, 1, 0, -1, -1, -1, 0, 1}, dz[9] = {0, 0, 1, 1, 1, 0, -1, -1, -1};
    fxl acc[NUM_RES] = {};
    for (int k = 0; k < 9; ++k) {
        fx c[NUM_RES];
        cell_resources(w, cx + dx[k] * r, cz + dz[k] * r, c);
        for (int i = 0; i < NUM_RES; ++i) acc[i] += c[i];
    }
    for (int i = 0; i < NUM_RES; ++i) out[i] = fx_narrow(acc[i] / 9);
    if (out[RES_WATER] > 0) out[RES_WATER] = FX_ONE;
}
u32 settlement_tier_for_pop(u32 pop) { return tier_for_pop(pop); }

void spawn_caravan(World& w, EntityId sid) {
    Settlement& s = w.settlement(sid);
    Party p;
    p.id = make_id(T_PARTY, w.parties.size() + 1);
    p.flags = PTF_ALIVE; p.created = w.tick; p.kind = PK_CARAVAN; p.owner = s.owner; p.home = sid;
    p.x = s.x; p.z = s.z; p.order = PO_IDLE; p.speed = 400; p.morale = FX_ONE; p.supplies = FX_ONE;
    p.troops = 6 * (1 + s.tier);
    p.strength = fx_from_int(p.troops);
    p.depart = w.tick; p.arrive = w.tick + (Tick)(1 + s.caravans * 3) * TICKS_PER_DAY;   // staggered first trip
    s.caravans++;
    w.parties.push_back(p);
    w.party_added(w.parties.back());
    EntityId pid = w.parties.back().id;
    // The master: a merchant notable of the town, else a commoner raised to it (§11.2 party leader).
    EntityId lead = 0;
    w.each_living([&](const Person& q) {
        if (lead || !(q.flags & PF_ALIVE) || q.residence != sid || q.role != ROLE_MERCHANT) return;
        bool busy = false;
        for (EntityId o : w.live_caravans) if (w.party(o).leader == q.id) busy = true;
        if (!busy) lead = q.id;
    });
    if (!lead) lead = w.promote_from(sid, ROLE_MERCHANT, w.settlement(sid).owner, 0);
    w.party(pid).leader = lead;
}

void generate_world(World& w) {
    const Params& P = w.P;
    const i32 edge = P.world_edge_vox;
    w.tick = 0;
    w.notable_slots.assign(144, {});
    w.notable_slot_meta.assign(144, {});

    // 0. Map terrain (height, moisture, biome classes).
    generate_map_terrain(w);

    // 1. Cultures: trait means and a centre each.
    std::vector<std::pair<i32, i32>> ccentre;
    std::vector<i32> cslot;                                          // v2 registry cultures: slot -> wd.cultures index
    const bool reg_cultures = P.gen_v2 && !w.wd.cultures.empty();
    if (!reg_cultures) {
        for (i32 c = 0; c < P.culture_count; ++c) {
            RngCursor r(w.R, 0, Stream::WG_Cultures, (u64)c);
            ccentre.push_back({(i32)r.below((u32)edge), (i32)r.below((u32)edge)});
            for (int t = 0; t < NUM_TRAITS; ++t) w.culture_mean.push_back((i8)fx_round(r.bell(fx_from_int(18))));
        }
    } else {
        // v2: each culture grows from a homeland. Its centre is the land cell farthest from the homelands already
        // placed among 24 seeded land cells (keys 0x1000 + slot x 64 + n); the homeland biome is the most common
        // registry biome within about 400 m of it; the culture is a registry culture drawn by its fit to that biome
        // (homeland weight, else family tolerance, avoided families nearly never; each culture once while any is
        // left), its trait means the registry's plus a bell of 6 (cursor key = slot, as classic).
        const Map& m = w.map;
        const auto& CD = w.wd.cultures;
        std::vector<u8> used(CD.size(), 0);
        u16 max_index = 0;
        for (auto& c : CD) max_index = std::max(max_index, c.index);
        w.culture_mean.assign(((size_t)max_index + 1) * NUM_TRAITS, 0);
        std::vector<u8> mean_set((size_t)max_index + 1, 0);
        for (i32 c = 0; c < P.culture_count; ++c) {
            i32 bx = -1, bz = -1; i64 bd = -1;
            for (u32 n = 0; n < 24; ++n) {
                RngCursor pr(w.R, 0, Stream::WG_Cultures, 0x1000 + (u64)c * 64 + n);
                i32 x = (i32)pr.below((u32)edge), z = (i32)pr.below((u32)edge);
                if (m.water[(size_t)m.cell_of(x, z)] != 0) continue;
                i64 d = (i64)1 << 62;
                for (auto& o : ccentre) { i64 dx = x - o.first, dz = z - o.second; d = std::min(d, dx * dx + dz * dz); }
                if (d > bd) { bd = d; bx = x; bz = z; }
            }
            if (bx < 0) { RngCursor pr(w.R, 0, Stream::WG_Cultures, 0x1000 + (u64)c * 64); bx = (i32)pr.below((u32)edge); bz = (i32)pr.below((u32)edge); }
            ccentre.push_back({bx, bz});
            // Homeland biome: the most common registry biome in a window of about 400 m round the centre.
            std::vector<u32> bc(w.wd.biomes.size(), 0);
            const i32 cx0 = bx / m.cell_vox, cz0 = bz / m.cell_vox, rr = std::max(2, 6400 / m.cell_vox);
            for (i32 dz = -rr; dz <= rr; dz += 2)
                for (i32 dx = -rr; dx <= rr; dx += 2) {
                    i32 x = cx0 + dx, z = cz0 + dz;
                    if (x < 0 || z < 0 || x >= m.w || z >= m.h) continue;
                    u8 rb = m.rbiome[(size_t)z * m.w + x];
                    if (rb < bc.size() && m.water[(size_t)z * m.w + x] != 1 && m.water[(size_t)z * m.w + x] != 2) bc[rb]++;
                }
            u8 hb = m.rbiome[(size_t)m.cell_of(bx, bz)];
            for (size_t b = 0; b < bc.size(); ++b) if (bc[b] > (hb < bc.size() ? bc[hb] : 0)) hb = (u8)b;
            bool any_free = false;
            for (u8 u : used) if (!u) any_free = true;
            std::vector<fxl> cw(CD.size(), 0);
            fxl tot = 0;
            for (size_t k = 0; k < CD.size(); ++k) {
                if (any_free && used[k]) continue;
                fx a = culture_affinity(w, CD[k], hb);
                fx fit = a < 0 ? F(2, 100) : fx_add(F(5, 100), a);
                cw[k] = fx_mul(fit, CD[k].weight);
                tot += cw[k];
            }
            size_t pick = 0;
            if (tot > 0) {
                RngCursor pr(w.R, 0, Stream::WG_Cultures, 0x2000 + (u64)c);
                pick = pr.pick_weighted(cw.data(), (u32)CD.size());
            }
            used[pick] = 1;
            cslot.push_back((i32)pick);
            const CultureDef& cd = CD[pick];
            w.wd.homes.push_back({bx, bz, cd.index, hb});
            RngCursor r(w.R, 0, Stream::WG_Cultures, (u64)c);
            if (!mean_set[cd.index]) {
                mean_set[cd.index] = 1;
                for (int t = 0; t < NUM_TRAITS; ++t)
                    w.culture_mean[(size_t)cd.index * NUM_TRAITS + t] = (i8)std::clamp<i32>(cd.means[t] + fx_round(r.bell(fx_from_int(6))), -100, 100);
            }
        }
    }

    // 2. Founding sites on resources: dart throwing over land, a site must score well enough
    //    (fields, pasture, woods, stone, ore, water) and keep its distance; both bars relax over rounds.
    std::vector<std::vector<fx>> sres;
    {
        i64 mind = (i64)edge * 7 / 10 / (i64)isqrt_u64((u64)P.n_settlements);
        fx thr = F(12, 10);
        u64 attempt = 0;
        for (int round = 0; (i32)w.settlements.size() < P.n_settlements; ++round) {
            for (int tries = 0; tries < 40 * P.n_settlements && (i32)w.settlements.size() < P.n_settlements; ++tries) {
                RngCursor r(w.R, 0, Stream::WG_SiteFounding, attempt++);
                Settlement s;
                s.x = (i32)r.below((u32)edge); s.z = (i32)r.below((u32)edge);
                if (round < 12 && w.map.biome[(size_t)w.map.cell_of(s.x, s.z)] == BC_WATER) continue;
                if (P.gen_v2 && w.map.water[(size_t)w.map.cell_of(s.x, s.z)] != 0) continue;   // v2: never in sea, lake or river
                fx res[NUM_RES];
                site_resources(w, s.x, s.z, res);
                if (round < 12 && site_score(res) < thr) continue;
                bool ok = true;
                for (auto& o : w.settlements) if (dist2(o, s) < mind * mind) { ok = false; break; }
                if (!ok) continue;
                s.id = make_id(T_SETTLEMENT, w.settlements.size() + 1);
                w.settlements.push_back(s);
                sres.push_back(std::vector<fx>(res, res + NUM_RES));
            }
            mind = mind * 8 / 10;
            thr = fx_mul(thr, F(85, 100));
        }
    }
    const u32 N = (u32)w.settlements.size();

    // 3. Yields, culture, tier and population per site; households by trade.
    std::vector<fxl> tier_w;
    if (P.size_distribution == "many_small") tier_w = {fxl_from_int(55), fxl_from_int(33), fxl_from_int(10), fxl_from_int(2)};
    else if (P.size_distribution == "few_large") tier_w = {fxl_from_int(25), fxl_from_int(30), fxl_from_int(30), fxl_from_int(15)};
    else tier_w = {fxl_from_int(40), fxl_from_int(36), fxl_from_int(18), fxl_from_int(6)};
    static const u32 pop_lo[4] = {60, 160, 520, 1600}, pop_hi[4] = {140, 480, 1400, 4200};
    u32 max_tier = (u32)fx_floor(P.max_tier);
    // living: this world's ordinary yield of each good (the same formulas as below, over every site; no draw), which the
    // opening shares of hands are measured against: a world poor in ore sends more of its people down the mines.
    fx ordinary[NUM_GOODS] = {FX_ONE, FX_ONE, FX_ONE, FX_ONE, FX_ONE, FX_ONE, FX_ONE, FX_ONE};
    if (P.economy_living && N) {
        fxl sum[NUM_RES] = {};
        for (u32 i = 0; i < N; ++i) for (int k = 0; k < NUM_RES; ++k) sum[k] += sres[i][(size_t)k];
        fx m[NUM_RES];
        for (int k = 0; k < NUM_RES; ++k) m[k] = fx_narrow(sum[k] / (fxl)N);
        ordinary[GOOD_STAPLE] = fx_add(F(4, 10), fx_mul(F(9, 10), m[RES_FERTILITY]));
        ordinary[GOOD_FARE] = fx_add(fx_add(F(3, 10), fx_mul(F(8, 10), m[RES_PASTURE])), fx_mul(F(4, 10), m[RES_WATER]));
        ordinary[GOOD_FUEL] = fx_add(F(3, 10), fx_mul(F(9, 10), m[RES_FOREST]));
        ordinary[GOOD_BUILD] = fx_add(F(3, 10), fx_mul(F(9, 10), m[RES_STONE]));
        ordinary[GOOD_METAL] = fx_add(F(15, 100), fx_mul(F(15, 10), m[RES_ORE]));
        ordinary[GOOD_CLOTH] = fx_add(F(6, 10), fx_mul(F(5, 10), m[RES_PASTURE]));
    }
    for (u32 i = 0; i < N; ++i) {
        Settlement& s = w.settlements[i];
        const fx* res = sres[i].data();
        RngCursor r(w.R, s.id, Stream::WG_SiteFounding, 0);
        s.name_seed = r.next_u32();
        s.yield[GOOD_STAPLE] = fx_add(F(4, 10), fx_mul(F(9, 10), res[RES_FERTILITY]));
        s.yield[GOOD_FARE] = fx_add(fx_add(F(3, 10), fx_mul(F(8, 10), res[RES_PASTURE])), fx_mul(F(4, 10), res[RES_WATER]));
        s.yield[GOOD_FUEL] = fx_add(F(3, 10), fx_mul(F(9, 10), res[RES_FOREST]));
        s.yield[GOOD_BUILD] = fx_add(F(3, 10), fx_mul(F(9, 10), res[RES_STONE]));
        s.yield[GOOD_METAL] = fx_add(F(15, 100), fx_mul(F(15, 10), res[RES_ORE]));
        s.yield[GOOD_TOOL] = FX_ONE;
        s.yield[GOOD_CLOTH] = fx_add(F(6, 10), fx_mul(F(5, 10), res[RES_PASTURE]));
        s.yield[GOOD_LUXURY] = FX_ONE;
        // v2: poor land feeds fewer people, not hungrier ones. A field or pasture under 0.9 keeps three quarters of
        // the shortfall as land (fewer hands it can hold, `land_f`), so each farmer brings in nearly a fair harvest and a
        // cold, dry or rough town is small and sparse instead of starving down over the centuries (docs/WORLD_VITALITY.md,
        // run F). The quarter left in the yield still makes a poor harvest, a drought and a famine bite harder there.
        fx land_f = FX_ONE;
        if (P.gen_v2) {
            const fx fair = F(9, 10);
            for (int g : {(int)GOOD_STAPLE, (int)GOOD_FARE}) {
                if (s.yield[g] >= fair) continue;
                const fx short_by = fx_sub(fair, s.yield[g]);
                if (g == GOOD_STAPLE) land_f = fx_max(F(35, 100), fx_div(s.yield[g], fair));
                s.yield[g] = fx_sub(fair, fx_mul(short_by, F(1, 4)));
            }
        }
        // Founding reason: the strongest local draw.
        static const TagId reason_of[NUM_RES] = {FR_FIELDS, FR_PASTURE, FR_WOODS, FR_QUARRY, FR_MINE, FR_HARBOUR};
        fx bestr = -1; s.founding_reason = FR_FIELDS;
        for (int k = 0; k < NUM_RES; ++k) {
            fx v = k == RES_ORE ? fx_mul(res[k], fx_from_int(2)) : res[k];
            if (v > bestr) { bestr = v; s.founding_reason = reason_of[k]; }
        }
        i64 best = -1;
        if (!reg_cultures) {
            for (i32 c = 0; c < P.culture_count; ++c) {
                i64 dx = s.x - ccentre[(size_t)c].first, dz = s.z - ccentre[(size_t)c].second, d = dx * dx + dz * dz;
                if (best < 0 || d < best) { best = d; s.culture = (CultureId)c; }
            }
        } else {
            // v2: the nearest homeland, distance shortened where the land suits the culture (homeland biomes pull
            // a culture along its own country) and stretched four times where it avoids the land.
            const u8 rb = w.map.rbiome[(size_t)w.map.cell_of(s.x, s.z)];
            for (i32 c = 0; c < P.culture_count; ++c) {
                i64 dx = s.x - ccentre[(size_t)c].first, dz = s.z - ccentre[(size_t)c].second, d = dx * dx + dz * dz;
                const fx a = culture_affinity(w, w.wd.cultures[(size_t)cslot[(size_t)c]], rb);
                d = a < 0 ? d * 4 : d * 65536 / (65536 + (i64)a);
                if (best < 0 || d < best) { best = d; s.culture = (CultureId)w.wd.cultures[(size_t)cslot[(size_t)c]].index; }
            }
        }
        u32 tier = r.pick_weighted(tier_w.data(), 4);
        if (tier > max_tier) tier = max_tier;
        s.tier = (u8)tier;
        // v2: hamlets are 6-15 households (data/structures/settlements.json hamlet households), not 15-30.
        u32 pop = P.gen_v2 && tier == 0 ? (u32)r.range(28, 70) : (u32)r.range((i32)pop_lo[tier], (i32)pop_hi[tier]);
        if (land_f != FX_ONE) pop = std::max<u32>(28, (u32)fx_floor(fx_mul(fx_from_int((i32)pop), land_f)));
        // Households of 2-7 members: a head, maybe a spouse, children; trades by local yields.
        fxl gw[NUM_GOODS] = {fxl_mul(fxl_from_int(52), s.yield[GOOD_STAPLE]), fxl_mul(fxl_from_int(14), s.yield[GOOD_FARE]),
                             fxl_mul(fxl_from_int(6), s.yield[GOOD_FUEL]), fxl_mul(fxl_from_int(5), s.yield[GOOD_BUILD]),
                             fxl_mul(fxl_from_int(7), s.yield[GOOD_METAL]), fxl_from_int(4), fxl_mul(fxl_from_int(4), s.yield[GOOD_CLOTH]),
                             fxl_from_int(1 + (i32)tier)};
        // living: a realm that has stood for generations already works at what it uses. The old shares put 63 hands in a
        // hundred on grain (2.3 times what is eaten) and made a sixth of the iron, so within two years every town had
        // used up its opening stores of all but grain and stood at the price ceiling. These shares (in a thousand) are
        // use over output at an ordinary yield, with a fifth to a half over for war, waste and trade, the mines' share growing where
        // ore is thin; a town whose land gives more or less of a good than ordinary has more or fewer hands in it.
        static const i32 hands[NUM_GOODS] = {500, 250, 95, 36, 78, 42, 58, 34};
        if (P.economy_living) for (int g = 0; g < NUM_GOODS; ++g) {
            fx f = fx_div(s.yield[g], ordinary[g]);
            // Food does not travel in bulk (a cart feeds a hamlet for a day): poor land takes more hands to the plough.
            if (g == GOOD_STAPLE && f < FX_ONE) f = fx_div(FX_ONE, fx_max(F(1, 4), f));
            gw[g] = fxl_mul(fxl_from_int(hands[g]), f);
            // What a country lives by, from its own rules: many guilds (factions.guilds) are many weavers and makers of fine
            // wares; a country cut from the wild (world.wilderness_share over 0.35) has few hands at any craft yet, and
            // waits for its tools, cloth and luxuries.
            if (g == GOOD_CLOTH || g == GOOD_LUXURY) gw[g] = fxl_mul(gw[g], fx_clamp(P.guilds, F(1, 2), fx_from_int(2)));
            if (g == GOOD_FUEL) gw[g] = fxl_mul(gw[g], fx_add(FX_ONE, fx_sub(P.hearth, FX_ONE) / 2));      // half of what the cold asks: wood stays dear
            if (g == GOOD_STAPLE && P.guilds > FX_ONE) gw[g] = fxl_mul(gw[g], F(12, 10));      // and they must be fed
            if (g == GOOD_TOOL || g == GOOD_CLOTH || g == GOOD_LUXURY)
                gw[g] = fxl_mul(gw[g], fx_clamp(fx_sub(FX_ONE, fx_mul(F(14, 10), fx_sub(P.wilderness, F(35, 100)))), F(4, 10), F(12, 10)));
            // War eats three times the tools (kPerCap, sys_economy.cpp): a country that has fought for generations keeps the
            // smiths and the miners for it, by politics.war_frequency.
            if (g == GOOD_TOOL || g == GOOD_METAL) gw[g] = fxl_mul(gw[g], fx_clamp(P.war_frequency, FX_ONE, g == GOOD_TOOL ? fx_from_int(2) : F(3, 2)));
            if (g == GOOD_METAL) gw[g] = fxl_mul(gw[g], fx_clamp(fx_div(F(36, 100), ordinary[g]), FX_ONE, fx_from_int(3)));
        }
        if (P.gen_v2) {
            // v2: poor land takes more hands, not fewer. A field or flock that yields under 1 draws households in
            // inverse proportion (52 / yield), so a cold or dry town lives on its land with few crafts, instead of
            // starting short of food and starving down over the centuries (docs/WORLD_VITALITY.md, run F).
            if (s.yield[GOOD_STAPLE] < FX_ONE) gw[GOOD_STAPLE] = fxl_div(fxl_from_int(P.economy_living ? hands[GOOD_STAPLE] : 52), fx_max(F(1, 4), s.yield[GOOD_STAPLE]));
            if (s.yield[GOOD_FARE] < FX_ONE) gw[GOOD_FARE] = fxl_div(fxl_from_int(P.economy_living ? hands[GOOD_FARE] : 14), fx_max(F(1, 4), s.yield[GOOD_FARE]));
        }
        u32 made = 0, houses = 0; i32 had[NUM_GOODS] = {};
        while (made < pop) {
            RngCursor hr(w.R, s.id, Stream::WG_SiteFounding, (u64)s.next_household_slot);
            u8 good = (u8)hr.pick_weighted(gw, NUM_GOODS);
            if (P.economy_living) {
                // living: the trade drawn, unless the place still lacks a household its size should have in another (the
                // one furthest short). Drawn alone, a hamlet of thirty houses had no smith, or no fisher, as often as not.
                fxl all = 0, worst = 0; int lack = -1;
                for (int g = 0; g < NUM_GOODS; ++g) all += gw[g];
                for (int g = 0; g < NUM_GOODS; ++g) {
                    const fxl want = fxl_mul(fxl_div(gw[g], fxl_max(1, all)), fxl_from_int((i32)houses + 1)) - fxl_from_int(had[g]);
                    if (want >= FX_ONE && want > worst) { worst = want; lack = g; }
                }
                if (lack >= 0) good = (u8)lack;
                ++had[good]; ++houses;
            }
            TagId role = role_of_good(good);
            if (good == GOOD_FARE && s.founding_reason == FR_HARBOUR) role = ROLE_FISHER;
            EntityId hid = w.spawn_household(s.id, role, good);
            Household& h = w.household(hid);
            i32 head_age = hr.range(18, 55);
            u32 size = (u32)hr.range(2, 7);
            for (u32 m = 0; m < size; ++m) {
                i32 age = m == 0 ? head_age : m == 1 ? head_age - hr.range(-5, 5) : hr.range(0, head_age - 17 > 0 ? head_age - 17 : 0);
                if (age < 0) age = 0;
                Member mem{};
                mem.birth_tick = -(Tick)age * TICKS_PER_YEAR - (Tick)hr.below((u32)TICKS_PER_YEAR);
                mem.sex = (u8)(m == 0 ? hr.below(2) : m == 1 ? 1 - h.members[0].sex : hr.below(2));
                mem.role = h.role;
                h.members.push_back(mem);
            }
            h.food = fx_from_int(30);
            made += size;
        }
        w.rebuild_settlement_cache(s);
        for (int g = 0; g < NUM_GOODS; ++g) s.land[g] = s.workers[g] * 13 / 10 + (g >= GOOD_TOOL && g != GOOD_CLOTH ? 4 : 8);
        // living: the fields that fed the old shares are still there to be broken by later generations.
        if (P.economy_living) { u32 all = 0; for (int g = 0; g < NUM_GOODS; ++g) all += s.workers[g]; s.land[GOOD_STAPLE] = std::max(s.land[GOOD_STAPLE], all * 8 / 10 + 8);
            // Nor were the woods felled to the last tree at the founding: a town twice the size still finds its timber.
            s.land[GOOD_FUEL] = std::max(s.land[GOOD_FUEL], all * 3 / 10 + 8);
            // Nor the pastures and the fishing water: measured by the first herders alone they were full within a generation, the
            // later ones brought in a quarter each, and in one town of five meat stood at the price ceiling for good, in the
            // greatest first (tests/pasture_test.cpp). A share of 4 in 10 keeps it as often dear as any other good.
            s.land[GOOD_FARE] = std::max(s.land[GOOD_FARE], all * 4 / 10 + 8);
            // world.wilderness_share: what is left wild round a town is neither ploughed nor grazed (0.35 is ordinary).
            if (P.wilderness != FXR(35, 100)) {
                const fx open = fx_clamp(fx_add(fx_sub(FX_ONE, P.wilderness), FXR(35, 100)), F(1, 4), F(135, 100));
                for (int g : {(int)GOOD_STAPLE, (int)GOOD_FARE}) s.land[g] = (u32)fx_floor(fx_mul(fx_from_int((i32)s.land[g]), open)) + 4;
            }
        }
        fxl pl = fxl_from_int(s.population);
        static const i32 days[NUM_GOODS] = {90, 30, 6, 5, 1, 1, 1, 0};
        for (int g = 0; g < NUM_GOODS; ++g) {
            s.stock[g] = fxl_mul(fxl_mul(pl, fxl_from_int(days[g])), P.starting_wealth);
            s.price[g] = kGoodBase[g]; s.price_smoothed[g] = kGoodBase[g];
        }
        s.stock[GOOD_TOOL] = fxl_mul(pl, F(1, 2)); s.stock[GOOD_LUXURY] = fxl_mul(pl, F(5, 100));
        s.food_security = FX_ONE; s.prosperity = FXR(6, 10); s.safety = fx_sub(FXR(7, 10), fx_mul(FXR(8, 100), P.wild)); s.unrest = FXR(1, 10);
        s.garrison = (u16)(s.population * 3 / 100);
        s.walls = (u8)(s.tier >= 2 ? 1 : 0);
        s.founded = -(Tick)(50 + (s.name_seed % 300)) * TICKS_PER_YEAR;
    }

    // 4. Routes: 3 nearest neighbours (symmetric), then join components by their closest pair.
    w.routes.assign(N, {});
    for (u32 i = 0; i < N; ++i) {
        std::vector<std::pair<i64, u32>> d;
        for (u32 j = 0; j < N; ++j) if (j != i) d.push_back({dist2(w.settlements[i], w.settlements[j]), j});
        std::sort(d.begin(), d.end());
        for (u32 k = 0; k < 3 && k < d.size(); ++k) { w.routes[i].push_back(d[k].second); w.routes[d[k].second].push_back(i); }
    }
    for (;;) {
        std::vector<i32> comp(N, -1); i32 nc = 0;
        for (u32 i = 0; i < N; ++i) {
            if (comp[i] >= 0) continue;
            std::vector<u32> st{i}; comp[i] = nc;
            while (!st.empty()) { u32 a = st.back(); st.pop_back(); for (u32 b : w.routes[a]) if (comp[b] < 0) { comp[b] = nc; st.push_back(b); } }
            ++nc;
        }
        if (nc <= 1) break;
        i64 best = -1; u32 ba = 0, bb = 0;
        for (u32 i = 0; i < N; ++i) for (u32 j = 0; j < N; ++j)
            if (comp[i] == 0 && comp[j] != 0) { i64 d = dist2(w.settlements[i], w.settlements[j]); if (best < 0 || d < best) { best = d; ba = i; bb = j; } }
        w.routes[ba].push_back(bb); w.routes[bb].push_back(ba);
    }
    for (auto& r : w.routes) { std::sort(r.begin(), r.end()); r.erase(std::unique(r.begin(), r.end()), r.end()); }
    w.route_dist.assign(N, {});                    // straight-line length of each route (voxels, isqrt floor)
    for (u32 i = 0; i < N; ++i)
        for (u32 j : w.routes[i]) {
            i64 dx = (i64)w.settlements[j].x - w.settlements[i].x, dz = (i64)w.settlements[j].z - w.settlements[i].z;
            w.route_dist[i].push_back((i64)isqrt_u64((u64)(dx * dx + dz * dz)));
        }
    // Crossroads: a site with many roads and no strong resource is a market town.
    for (u32 i = 0; i < N; ++i) if (w.routes[i].size() >= 6 && w.settlements[i].founding_reason == FR_FIELDS) w.settlements[i].founding_reason = FR_CROSSROADS;

    // 5. Provinces: farthest-point seeds over settlements, nearest-seed assignment; then the Map
    //    cells (BFS from the settlements) carry the province ids.
    u32 NP = (N + 1) / 3; if (NP < 1) NP = 1;
    std::vector<u32> seeds;
    { RngCursor r(w.R, 0, Stream::WG_Provinces, 0); seeds.push_back(r.below(N)); }
    while (seeds.size() < NP) {
        i64 bestd = -1; u32 bi = 0;
        for (u32 i = 0; i < N; ++i) {
            i64 dmin = -1;
            for (u32 s : seeds) { i64 d = dist2(w.settlements[i], w.settlements[s]); if (dmin < 0 || d < dmin) dmin = d; }
            if (dmin > bestd) { bestd = dmin; bi = i; }
        }
        seeds.push_back(bi);
    }
    for (u32 p = 0; p < NP; ++p) {
        Province pv; pv.id = make_id(T_PROVINCE, p + 1);
        RngCursor r(w.R, pv.id, Stream::WG_Provinces, 0); pv.name_seed = r.next_u32();
        w.provinces.push_back(pv);
    }
    for (u32 i = 0; i < N; ++i) {
        i64 best = -1; u32 bp = 0;
        for (u32 p = 0; p < NP; ++p) { i64 d = dist2(w.settlements[i], w.settlements[seeds[p]]); if (best < 0 || d < best) { best = d; bp = p; } }
        w.settlements[i].province = w.provinces[bp].id;
        w.provinces[bp].settlements.push_back(w.settlements[i].id);
    }
    assign_map_provinces(w);
    for (auto& pv : w.provinces) {
        if (pv.settlements.empty()) continue;                    // guarded: capital stays 0
        EntityId cap = pv.settlements[0];
        for (EntityId s : pv.settlements) if (w.settlement(s).population > w.settlement(cap).population) cap = s;
        pv.capital = cap;
        fxl f = 0, o = 0, t = 0, fi = 0, st = 0;
        for (EntityId s : pv.settlements) {
            const Settlement& x = w.settlement(s);
            f += x.yield[GOOD_STAPLE]; o += x.yield[GOOD_METAL]; t += x.yield[GOOD_FUEL]; fi += x.yield[GOOD_FARE]; st += x.yield[GOOD_BUILD];
        }
        fxl n = (fxl)pv.settlements.size();
        pv.resources[0] = fx_narrow(f / n); pv.resources[1] = fx_narrow(o / n); pv.resources[2] = fx_narrow(fi / n);
        pv.resources[3] = fx_narrow(t / n); pv.resources[4] = fx_narrow(st / n);
        pv.danger = fx_add(FXR(1, 10), fx_mul(FXR(6, 100), P.wild));
    }
    for (u32 i = 0; i < N; ++i)
        for (u32 j : w.routes[i]) {
            EntityId a = w.settlements[i].province, b = w.settlements[j].province;
            if (a != b) w.province(a).neighbours.push_back(b);
        }
    for (auto& pv : w.provinces) { std::sort(pv.neighbours.begin(), pv.neighbours.end()); pv.neighbours.erase(std::unique(pv.neighbours.begin(), pv.neighbours.end()), pv.neighbours.end()); }
    w.province_hops.assign(NP, std::vector<u32>(NP, 0xFFFF));
    for (u32 p = 0; p < NP; ++p) {
        std::vector<u32> q{p}; w.province_hops[p][p] = 0;
        for (size_t qi = 0; qi < q.size(); ++qi)
            for (EntityId nb : w.provinces[q[qi]].neighbours) {
                u32 j = (u32)id_index(nb);
                if (w.province_hops[p][j] == 0xFFFF) { w.province_hops[p][j] = w.province_hops[p][q[qi]] + 1; q.push_back(j); }
            }
    }

    // 6. Realms: majors grow from the biggest/farthest provinces up to max_realm_share each,
    //    minors take what is left; unclaimed land goes to the nearest realm.
    RngCursor fr(w.R, 0, Stream::WG_Factions, 0);
    i32 majors = fr.range(P.realm_lo, P.realm_hi), minors = fr.range(P.minor_lo, P.minor_hi);
    i32 NR = majors + minors;
    if (NR > (i32)NP) NR = (i32)NP;
    if (majors > NR) majors = NR;
    std::vector<i32> owner(NP, -1);
    std::vector<u32> rseed;
    u32 biggest = 0;
    for (u32 i = 0; i < N; ++i) if (w.settlements[i].population > w.settlements[biggest].population) biggest = i;
    for (i32 r = 0; r < NR; ++r) {
        u32 pick;
        if (r == 0) pick = (u32)id_index(w.settlements[biggest].province);
        else {
            u32 bestd = 0; pick = 0; bool found = false;
            for (u32 p = 0; p < NP; ++p) {
                if (owner[p] >= 0) continue;
                u32 dmin = 0xFFFF;
                for (u32 s : rseed) dmin = std::min(dmin, w.province_hops[p][s]);
                if (!found || dmin > bestd) { bestd = dmin; pick = p; found = true; }
            }
        }
        owner[pick] = r; rseed.push_back(pick);
    }
    std::vector<u32> held((size_t)NR, 0);
    for (i32 r = 0; r < NR; ++r) held[(size_t)r] = (u32)w.provinces[rseed[(size_t)r]].settlements.size();
    u32 major_target = (u32)fx_floor(fx_mul(fx_from_int(N), P.max_realm_share));
    for (bool grew = true; grew;) {
        grew = false;
        for (i32 r = 0; r < NR; ++r) {
            if (r < majors && held[(size_t)r] >= major_target) continue;
            if (r >= majors) {                       // minors wait until majors are done
                bool majors_done = true;
                for (i32 m = 0; m < majors; ++m) if (held[(size_t)m] < major_target) majors_done = false;
                if (!majors_done) continue;
            }
            u32 bestp = 0xFFFFFFFF, bestd = 0xFFFF;
            for (u32 p = 0; p < NP; ++p) {
                if (owner[p] >= 0) continue;
                bool adj = false;
                for (EntityId nb : w.provinces[p].neighbours) if (owner[id_index(nb)] == r) adj = true;
                if (!adj) continue;
                u32 d = w.province_hops[rseed[(size_t)r]][p];
                if (d < bestd) { bestd = d; bestp = p; }
            }
            if (bestp != 0xFFFFFFFF) { owner[bestp] = r; held[(size_t)r] += (u32)w.provinces[bestp].settlements.size(); grew = true; }
        }
    }
    if (P.bounded) {
        // Land left over when every great realm is full goes to the realm beside it that holds least, and a step at a time, so
        // that no lord begins over the world's own rule while a smaller one stands next to the same valley (cloud PR,
        // 2026-12-24: free_cities began with a realm of 0.43 where 0.30 is the most).
        for (bool grew = NR > 0; grew;) {
            grew = false;
            u32 bp = 0; i32 br = -1;
            for (u32 p = 0; p < NP; ++p) {
                if (owner[p] >= 0) continue;
                for (EntityId nb : w.provinces[p].neighbours) {
                    const i32 r = owner[id_index(nb)];
                    if (r >= 0 && (br < 0 || held[(size_t)r] < held[(size_t)br])) { br = r; bp = p; }
                }
            }
            if (br >= 0) { owner[bp] = br; held[(size_t)br] += (u32)w.provinces[bp].settlements.size(); grew = true; }
        }
    }
    for (u32 p = 0; p < NP; ++p) if (owner[p] < 0 && NR > 0) {
        u32 bestd = 0xFFFF; i32 br = 0;
        for (i32 r = 0; r < NR; ++r) if (w.province_hops[p][rseed[(size_t)r]] < bestd) { bestd = w.province_hops[p][rseed[(size_t)r]]; br = r; }
        owner[p] = br;
    }
    // One great realm is an empire only where the world's own rules let a realm grow so great (politics.max_realm_share):
    // in a small land of free cities one of them may hold half the towns and is a city all the same.
    const bool great_realms = P.max_realm_share >= F(1, 2);
    auto realm_towns = [&](size_t r) { u32 n = 0; for (u32 p = 0; p < NP; ++p) if (owner[p] == (i32)r) n += (u32)w.provinces[p].settlements.size(); return n; };
    for (i32 r = 0; r < NR; ++r) {
        Faction f; f.id = make_id(T_FACTION, (u64)r + 1); f.flags = FF_ALIVE; f.kind = FK_REALM;
        RngCursor rr(w.R, f.id, Stream::WG_Factions, 0);
        f.name_seed = rr.next_u32();
        f.lineage_seed = f.name_seed;                                // NameRef v0.3: founding dynasty (no draw)
        f.succession_law = (P.succ_primo && (!P.succ_elective || rr.unit() < FXR(7, 10))) ? SUCC_PRIMOGENITURE : SUCC_ELECTIVE;
        f.legitimacy = r < majors ? FXR(75, 100) : FXR(6, 10);
        f.cohesion = FXR(85, 100);
        f.government = (TagId)(r < majors ? 1 : 2);
        if (P.gen_v2) {                                              // v2: government by politics.government_mix
            fx tot = 0;
            for (fx g : w.wd.gov_w) tot = fx_add(tot, g);
            fx u = fx_mul(rr.unit(), fx_max(1, tot));
            int pick = 0;
            while (pick < 4 && u >= w.wd.gov_w[pick]) { u = fx_sub(u, w.wd.gov_w[pick]); ++pick; }
            f.government = (TagId)(GOV_MONARCHY + pick);
        } else if (P.politics_living && (realm_towns((size_t)r) * 2 < N || !great_realms)) {
            // living, on the classic map: the same draw, the last of this cursor (nothing after it moves). A crown keeps the
            // classic marks 1 and 2; a realm that holds half the towns or more is one crown's work whatever the mix says.
            // Cities, councils and temples choose their heads, as the free towns that rise later do (OP_UPRISING).
            fx tot = 0;
            for (fx g : P.gov_mix) tot = fx_add(tot, g);
            fx u = fx_mul(rr.unit(), fx_max(1, tot));
            int pick = 0;
            while (pick < 4 && u >= P.gov_mix[pick]) { u = fx_sub(u, P.gov_mix[pick]); ++pick; }
            if (pick) f.government = (TagId)(GOV_MONARCHY + pick);
            if (pick >= 1 && pick <= 3) f.succession_law = SUCC_ELECTIVE;
        }
        if (P.politics_living && r == 0 && (realm_towns(0) * 2 < N || !great_realms)) f.flags |= FF_KINGDOM;
        if (P.politics_living && r == 0 && realm_towns(0) * 2 >= N && P.max_realm_share >= F(75, 100)) f.flags |= FF_MANDATE;
        w.factions.push_back(f);
    }
    for (u32 p = 0; p < NP && NR > 0; ++p) {
        EntityId fid = w.factions[(size_t)owner[p]].id;
        w.provinces[p].owner = fid;
        for (EntityId s : w.provinces[p].settlements) { w.settlement(s).owner = fid; w.faction(fid).settlements.push_back(s); }
    }
    for (auto& f : w.factions) {
        std::sort(f.settlements.begin(), f.settlements.end());
        EntityId cap = f.settlements[0];
        for (EntityId s : f.settlements) if (w.settlement(s).population > w.settlement(cap).population) cap = s;
        f.capital = cap;
        f.culture = w.settlement(cap).culture;
        f.treasury = fxl_mul(fxl_from_int(w.realm_population(f.id) * 2), P.starting_wealth);
    }

    // 7. Notables: ruler + heir (the ruler's child) per realm, a governor per province, then
    //    settlement notables. spawn_person links each newcomer to the notables of its town.
    i32 budget = P.notable_budget;
    for (size_t r = 0; r < w.factions.size(); ++r) {
        EntityId fid = w.factions[r].id, cap = w.factions[r].capital;
        RngCursor ar(w.R, fid, Stream::GEN_Attributes, 1);
        EntityId ruler = w.spawn_person(cap, fid, ROLE_RULER, 0, -(Tick)ar.range(25, 55) * TICKS_PER_YEAR);
        w.faction(fid).leader = ruler;
        EntityId heir = w.spawn_person(cap, fid, ROLE_HEIR, ruler, -(Tick)ar.range(4, 20) * TICKS_PER_YEAR);
        if (w.age_years(w.person(heir).birth_tick) < 16) w.person(heir).role = ROLE_CHILD;
        w.faction(fid).heir = heir;
        w.person(ruler).office = w.settlement(cap).province;
        budget -= 2;
    }
    for (auto& pv : w.provinces) {
        if (!pv.owner || w.settlement(w.faction(pv.owner).capital).province == pv.id) continue;
        RngCursor ar(w.R, pv.id, Stream::GEN_Attributes, 1);
        EntityId g = w.spawn_person(pv.capital, pv.owner, ROLE_NOBLE, 0, -(Tick)ar.range(22, 60) * TICKS_PER_YEAR);
        w.person(g).office = pv.id;
        --budget;
    }
    static const TagId extra_roles[6] = {ROLE_PRIEST, ROLE_MERCHANT, ROLE_GUARD, ROLE_ARTISAN, ROLE_SCHOLAR, ROLE_NOBLE};
    for (u32 i = 0; i < N && budget > 0; ++i) {
        const Settlement& s = w.settlements[i];
        i32 n = fx_round(fx_mul(fx_from_int(4 + 3 * s.tier), P.notable_density));
        RngCursor ar(w.R, s.id, Stream::GEN_Attributes, 1);
        for (i32 k = 0; k < n && budget > 0; ++k, --budget)
            w.spawn_person(s.id, s.owner, extra_roles[ar.below(6)], 0, -(Tick)ar.range(18, 60) * TICKS_PER_YEAR);
    }

    // 7b. v2: realms come with a past. Founding year (Faction.created, before year 0: 20-320 years for the
    //     first realm-kind draw), and relations at year 0 between realms that share a road: a claim of the
    //     larger on the smaller (a grudge to fight over), a marriage pact, or nothing. Draws on WG_Factions,
    //     entity 0, keys 0x7000+ (no other WG_Factions draw uses entity 0).
    if (P.gen_v2) {
        for (auto& f : w.factions) {
            if (f.kind != FK_REALM) continue;
            u64 r = rng(w.R, 0, Stream::WG_Factions, 0x7000 + id_serial(f.id), 0);
            i64 age = 20 + (i64)((r >> 40) % 300);
            if (f.government == GOV_FREE_CITY || f.government == GOV_COUNCIL) age += 60;   // old charters
            f.created = -(Tick)age * TICKS_PER_YEAR;
        }
        for (size_t a = 0; a < w.factions.size(); ++a)
            for (size_t b = a + 1; b < w.factions.size(); ++b) {
                Faction& fa = w.factions[a]; Faction& fb = w.factions[b];
                if (fa.kind != FK_REALM || fb.kind != FK_REALM) continue;
                bool nb = false;
                for (EntityId s : fa.settlements) { for (u32 j : w.routes[id_index(s)]) if (w.settlements[j].owner == fb.id) { nb = true; break; } if (nb) break; }
                if (!nb) continue;
                fx u = (fx)(rng(w.R, 0, Stream::WG_Factions, 0x8000 + a * 1024 + b, 0) >> 48);
                if (u < FXR(30, 100)) {                              // the larger claims the smaller's land
                    bool a_big = w.realm_population(fa.id) >= w.realm_population(fb.id);
                    Faction& big = a_big ? fa : fb; EntityId small = a_big ? fb.id : fa.id;
                    big.claims.insert(std::lower_bound(big.claims.begin(), big.claims.end(), small), small);
                } else if (u < FXR(50, 100)) {                       // a marriage pact between the houses
                    auto add = [](Faction& x, EntityId o) {
                        War t{o, 0, 0, 0};
                        x.treaties.insert(std::lower_bound(x.treaties.begin(), x.treaties.end(), t, [](const War& p, const War& q) { return p.other < q.other; }), t);
                    };
                    add(fa, fb.id); add(fb, fa.id);
                }
            }
    }

    // 8. Caravans: one per settlement tier (hamlets have none), at most three.
    for (u32 i = 0; i < N; ++i) {
        u32 n = std::min<u32>(3, w.settlements[i].tier);
        for (u32 k = 0; k < n; ++k) spawn_caravan(w, w.settlements[i].id);
    }
    if (P.politics_living) {
        // Names by the world's make-up as well as its seed: from the seed alone the same Empire under the same ruler opened
        // five presets of six. One mix over realms and people alike, so houses, parents and namesakes still agree. The name
        // seeds are stored in the save; nothing in the simulation reads them.
        const u64 make = mix64(((u64)N << 32) ^ ((u64)NR << 8));
        auto renamed = [&](u32& s) { if (s) s = (u32)(mix64((u64)s ^ make) >> 32) | 1u; };
        for (auto& f : w.factions) { renamed(f.name_seed); renamed(f.lineage_seed); renamed(f.parent_seed); }
        for (auto& p : w.persons) { renamed(p.name_seed); renamed(p.lineage_seed); renamed(p.parent_seed); }
    }
    if (P.gen_v2) generate_roads_v2(w);                            // the `road` map layer (a view: no draws)
    for (auto& f : w.factions)
        w.emit(EK_FOUNDED, f.capital, {{f.id, AR_AGENT}, {f.leader, AR_AGENT}}, 0, 0, FX_ONE, FXR(2, 10));
    // 9. M3: a Site per settlement and its buildings from the founding to year 0 (sites.cpp; no draws).
    generate_sites(w);
    lairs_make(w);                                      // lairs.cpp: living economy only
    // 10. M4: settlement livestock herds/flocks + wild biome packs (animals.cpp; GEN_AnimalTraits only).
    generate_animals(w);
}
} // namespace chr
