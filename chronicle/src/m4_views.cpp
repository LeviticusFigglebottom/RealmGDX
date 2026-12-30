// M4 Read-Only Views: price board, caravan/party snapshots, room-slot schedules (SIM_CONTRACT v0.4).
#include "m4_views.h"
#include <algorithm>
#include <cstdio>
#include "pipeline.h"

namespace chr {
namespace {
constexpr fx F(i64 n, i64 d) { return FXR(n, d); }

void append_fx4(std::string& out, fx v) {
    i64 a = v < 0 ? -(i64)v : (i64)v;
    i64 q = (a * 10000 + 32768) >> 16;
    char b[48];
    std::snprintf(b, sizeof b, "%s%lld.%04lld", v < 0 ? "-" : "", (long long)(q / 10000), (long long)(q % 10000));
    out += b;
}
void append_fxl4(std::string& out, fxl v) {
    bool neg = v < 0;
    i128 a = neg ? -(i128)v : (i128)v;
    i128 q = (a * 10000 + 32768) >> 16;
    i64 whole = (i64)(q / 10000);
    i64 frac = (i64)(q % 10000);
    char b[64];
    std::snprintf(b, sizeof b, "%s%lld.%04lld", neg ? "-" : "", (long long)whole, (long long)frac);
    out += b;
}
void append_str(std::string& out, const char* s) {
    out += '"';
    for (; s && *s; ++s) {
        if (*s == '"' || *s == '\\') out += '\\';
        if ((unsigned char)*s >= 0x20) out += *s;
    }
    out += '"';
}

u8 classify_price_band(fx ratio) {
    // §17.2 thresholds: <= 0.60 glut, <= 0.85 cheap, <= 1.20 fair, < 1.80 dear, >= 1.80 scarce.
    if (ratio <= F(60, 100)) return 0;
    if (ratio <= F(85, 100)) return 1;
    if (ratio <= F(120, 100)) return 2;
    if (ratio < F(180, 100)) return 3;
    return 4;
}

bool shock_affects_good(const Event& e, EntityId sid, EntityId prov_id, u8 g) {
    switch (e.kind) {
    case EK_PRICE_SHOCK:
        return e.place == sid && e.payload[0] == (i64)g;
    case EK_FAMINE:
        return e.place == sid && (g == GOOD_STAPLE || g == GOOD_FARE);
    case EK_DROUGHT:
        return e.actors[0].id == prov_id && (g == GOOD_STAPLE || g == GOOD_FARE);
    case EK_FIRE_CONTAINED: case EK_BUILDING_BURNED: case EK_SACKED:
        return e.place == sid && g != GOOD_METAL && g != GOOD_TOOL;
    case EK_CARAVAN_LOST:
        return (e.place == sid || e.actors[0].id == sid) &&
               (e.payload[1] == (i64)g || (e.payload[1] == 0 && g == GOOD_STAPLE));
    case EK_DEED:
        if (e.place != sid) return false;
        if (e.deed_kind == DK_ARSON && e.subkind == DS_BURN_BUILDING)
            return e.payload[0] == (i64)g || (e.payload[0] == 0 && g == GOOD_STAPLE);
        return false;
    default:
        return false;
    }
}

EntityId find_settlement_at_pos(const World& w, i32 x, i32 z, EntityId fallback) {
    for (const auto& s : w.settlements) {
        if (s.x == x && s.z == z) return s.id;
    }
    return fallback;
}
} // namespace

const char* good_core_token(u8 g) {
    static const char* kTok[NUM_GOODS] = {"STAPLE", "FARE", "FUEL", "BUILD", "METAL", "TOOL", "CLOTH", "LUXURY"};
    return g < NUM_GOODS ? kTok[g] : "UNKNOWN";
}
std::vector<const char*> good_tag_tokens(u8 g) {
    std::vector<const char*> out;
    if (g >= NUM_GOODS) return out;
    u16 bits = kGoodTags[g];
    if (bits & GT_FOOD)     out.push_back("food");
    if (bits & GT_FUEL)     out.push_back("fuel");
    if (bits & GT_BUILD)    out.push_back("build");
    if (bits & GT_METAL)    out.push_back("metal");
    if (bits & GT_TOOL)     out.push_back("tool");
    if (bits & GT_MILITARY) out.push_back("military");
    if (bits & GT_CLOTH)    out.push_back("cloth");
    if (bits & GT_LUXURY)   out.push_back("luxury");
    return out;
}
const char* price_band_token(u8 band) {
    static const char* kBand[5] = {"glut", "cheap", "fair", "dear", "scarce"};
    return band < 5 ? kBand[band] : "fair";
}
const char* party_kind_token(u8 kind) {
    static const char* kKind[8] = {"army", "caravan", "warband", "monster_pack", "pilgrims", "refugees", "patrol", "player_party"};
    return kind < 8 ? kKind[kind] : "unknown";
}
const char* party_order_token(u8 order) {
    static const char* kOrd[10] = {"idle", "trade", "return", "travel", "siege", "raid", "patrol", "flee", "escort", "hunt"};
    return order < 10 ? kOrd[order] : "idle";
}
const char* deed_kind_token(u16 kind) {
    static const char* kDeed[DK_COUNT] = {
        "none", "kill", "wound", "assault", "theft", "arson", "vandalism", "trespass", "rescue", "heal",
        "gift", "trade", "bribe", "threaten", "lie", "desecrate", "consecrate", "free", "imprison", "extinguish",
        "build", "repair", "building_damaged", "death", "spared", "accuse", "recruit", "escort", "mediate", "inform",
        "betray", "bewitch", "illegal_casting", "defeat", "yield", "poison", "poach", "pickpocket", "plant",
        "lock_picked", "dig"
    };
    return kind < DK_COUNT ? kDeed[kind] : "unknown";
}
const char* deed_subkind_token(TagId sub) {
    static const char* kSub[DS_COUNT] = {
        "none", "deliver_goods", "escort_caravan", "raid_caravan", "burn_building",
        "kill_bandit_captain", "mediate_feud", "settle_debt", "rescue_missing"
    };
    return sub < DS_COUNT ? kSub[sub] : "none";
}
const char* schedule_phase_token(u8 phase) {
    static const char* kPh[SP_COUNT] = {"sleep", "work", "meal", "social", "errand", "worship", "shelter", "emergency"};
    return phase < SP_COUNT ? kPh[phase] : "sleep";
}

// ---------------------------------------------------------------- Local Settlement Prices
bool settlement_prices(const World& w, EntityId sid, PriceBoard& out) {
    out = PriceBoard();
    if (!sid || id_type(sid) != T_SETTLEMENT || id_serial(sid) == 0 || id_index(sid) >= w.settlements.size()) return false;
    const Settlement& s = w.settlement(sid);
    out.settlement = sid;
    out.tick = w.tick;
    out.price_band = w.P.price_band;
    const Tick cutoff = w.tick > 90 * TICKS_PER_DAY ? w.tick - 90 * TICKS_PER_DAY : 0;
    EventId shocks[NUM_GOODS] = {};
    u32 found_mask = 0;
    for (size_t i = w.events.size(); i > 0 && found_mask != ((1u << NUM_GOODS) - 1u); --i) {
        const Event& e = w.events[i - 1];
        if (e.tick < cutoff) break;
        for (u8 g = 0; g < NUM_GOODS; ++g) {
            if (found_mask & (1u << g)) continue;
            if (shock_affects_good(e, sid, s.province, g)) {
                shocks[g] = e.id;
                found_mask |= (1u << g);
            }
        }
    }
    for (u8 g = 0; g < NUM_GOODS; ++g) {
        PriceGoodRow& r = out.goods[g];
        r.index = g;
        r.base = kGoodBase[g];
        r.price = s.price[g] > 0 ? s.price[g] : kGoodBase[g];
        r.price_smoothed = s.price_smoothed[g] > 0 ? s.price_smoothed[g] : r.price;
        r.index_ratio = fx_div(r.price, r.base);
        r.trend = r.price_smoothed > 0 ? fx_div(fx_sub(r.price, r.price_smoothed), r.price_smoothed) : 0;
        r.band = classify_price_band(r.index_ratio);
        r.stock = s.stock[g];
        r.demand = s.demand[g];
        r.last_shock_event = shocks[g];
    }
    size_t si = id_index(sid);
    if (si < w.routes.size()) {
        for (u32 nb : w.routes[si]) {
            if (nb >= w.settlements.size()) continue;
            const Settlement& o = w.settlements[nb];
            NeighbourPrices np;
            np.settlement = o.id;
            for (u8 g = 0; g < NUM_GOODS; ++g) np.prices_smoothed[g] = o.price_smoothed[g];
            out.neighbours.push_back(np);
        }
    }
    return true;
}

std::string settlement_prices_json(const PriceBoard& pb) {
    std::string s;
    char buf[128];
    s += '{';
    std::snprintf(buf, sizeof buf, "\"settlement\":%llu,\"tick\":%lld,\"goods_set\":\"basic8\",\"price_band\":",
                  (unsigned long long)pb.settlement, (long long)pb.tick);
    s += buf; append_fx4(s, pb.price_band);
    s += ",\"goods\":[";
    for (u8 g = 0; g < NUM_GOODS; ++g) {
        if (g) s += ',';
        const PriceGoodRow& r = pb.goods[g];
        s += '{';
        std::snprintf(buf, sizeof buf, "\"index\":%u,\"core_token\":", (unsigned)r.index);
        s += buf; append_str(s, good_core_token(r.index));
        s += ",\"tags\":[";
        auto tags = good_tag_tokens(r.index);
        for (size_t k = 0; k < tags.size(); ++k) { if (k) s += ','; append_str(s, tags[k]); }
        s += "],\"base\":"; append_fx4(s, r.base);
        s += ",\"price\":"; append_fx4(s, r.price);
        s += ",\"price_smoothed\":"; append_fx4(s, r.price_smoothed);
        s += ",\"index_ratio\":"; append_fx4(s, r.index_ratio);
        s += ",\"trend\":"; append_fx4(s, r.trend);
        s += ",\"band\":"; append_str(s, price_band_token(r.band));
        s += ",\"stock\":"; append_fxl4(s, r.stock);
        s += ",\"demand\":"; append_fxl4(s, r.demand);
        std::snprintf(buf, sizeof buf, ",\"last_shock_event\":%llu}", (unsigned long long)r.last_shock_event);
        s += buf;
    }
    s += "],\"neighbours\":[";
    for (size_t i = 0; i < pb.neighbours.size(); ++i) {
        if (i) s += ',';
        const NeighbourPrices& np = pb.neighbours[i];
        std::snprintf(buf, sizeof buf, "{\"settlement\":%llu,\"prices_smoothed\":[", (unsigned long long)np.settlement);
        s += buf;
        for (u8 g = 0; g < NUM_GOODS; ++g) { if (g) s += ','; append_fx4(s, np.prices_smoothed[g]); }
        s += "]}";
    }
    s += "]}";
    return s;
}

// ---------------------------------------------------------------- Caravans & Parties
bool party_snapshot(const World& w, EntityId party_id, PartySnapshot& out) {
    out = PartySnapshot();
    if (!party_id || id_type(party_id) != T_PARTY || id_serial(party_id) == 0 || id_index(party_id) >= w.parties.size()) return false;
    const Party& p = w.party(party_id);
    if (!(p.flags & PTF_ALIVE)) return false;
    out.id = p.id;
    out.kind = p.kind;
    out.owner = p.owner;
    out.leader = p.leader;
    out.notables = p.notables;
    out.home = p.home;
    out.goal = p.goal;
    out.order = p.order;
    out.origin_x = p.x;
    out.origin_z = p.z;
    w.party_pos(p, w.tick, out.x, out.z);
    if (p.kind == PK_CARAVAN) {
        if (p.order == PO_RETURN) out.origin = find_settlement_at_pos(w, p.x, p.z, p.home);
        else out.origin = p.home;
    } else {
        out.origin = p.home;
    }
    out.relief = (p.flags & PTF_RELIEF) != 0;
    out.speed = p.speed;
    out.troops = p.troops;
    out.strength = p.strength > 0 ? p.strength : fx_mul(fx_from_int(p.troops), p.morale);
    out.morale = p.morale;
    out.supplies = p.supplies;
    out.depart = p.depart;
    out.arrive = p.arrive;
    if (p.kind == PK_CARAVAN && p.order != PO_IDLE && p.goal && p.arrive > p.depart) {
        Tick span = p.arrive - p.depart;
        Tick el = w.tick - p.depart;
        if (el <= 0) out.progress = 0;
        else if (el >= span) out.progress = 1000;
        else out.progress = (i32)((i64)el * 1000 / span);
    } else {
        out.progress = 0;
    }
    for (u8 g = 0; g < NUM_GOODS; ++g) out.cargo[g] = p.cargo[g];
    return true;
}

std::vector<PartySnapshot> active_caravans(const World& w) {
    std::vector<PartySnapshot> out;
    for (EntityId pid : w.live_caravans) {
        PartySnapshot ps;
        if (party_snapshot(w, pid, ps)) out.push_back(ps);
    }
    return out;
}

std::vector<PartySnapshot> parties_near(const World& w, i32 x, i32 z, i64 radius_vox) {
    std::vector<PartySnapshot> out;
    if (radius_vox < 0) return out;
    const i128 r2 = (i128)radius_vox * (i128)radius_vox;
    for (const auto& p : w.parties) {
        if (!(p.flags & PTF_ALIVE)) continue;
        i32 px = 0, pz = 0;
        w.party_pos(p, w.tick, px, pz);
        i128 dx = (i128)px - x, dz = (i128)pz - z;
        if (dx * dx + dz * dz <= r2) {
            PartySnapshot ps;
            if (party_snapshot(w, p.id, ps)) out.push_back(ps);
        }
    }
    return out;
}

std::string party_snapshot_json(const PartySnapshot& p) {
    std::string s;
    char buf[160];
    s += '{';
    std::snprintf(buf, sizeof buf, "\"id\":%llu,\"kind\":", (unsigned long long)p.id);
    s += buf; append_str(s, party_kind_token(p.kind));
    std::snprintf(buf, sizeof buf, ",\"owner\":%llu,\"leader\":%llu,\"notables\":[",
                  (unsigned long long)p.owner, (unsigned long long)p.leader);
    s += buf;
    for (size_t i = 0; i < p.notables.size(); ++i) {
        if (i) s += ',';
        std::snprintf(buf, sizeof buf, "%llu", (unsigned long long)p.notables[i]);
        s += buf;
    }
    std::snprintf(buf, sizeof buf, "],\"home\":%llu,\"origin\":%llu,\"destination\":%llu,\"goal\":%llu,\"order\":%u,\"order_token\":",
                  (unsigned long long)p.home, (unsigned long long)p.origin, (unsigned long long)p.goal,
                  (unsigned long long)p.goal, (unsigned)p.order);
    s += buf; append_str(s, party_order_token(p.order));
    s += ",\"status\":"; append_str(s, party_order_token(p.order));
    std::snprintf(buf, sizeof buf, ",\"progress\":%d,\"x\":%d,\"z\":%d,\"origin_x\":%d,\"origin_z\":%d,\"speed\":%d,\"troops\":%u,\"guard_strength\":",
                  (int)p.progress, (int)p.x, (int)p.z, (int)p.origin_x, (int)p.origin_z, (int)p.speed, (unsigned)p.troops);
    s += buf; append_fx4(s, p.strength);
    s += ",\"strength\":"; append_fx4(s, p.strength);
    s += ",\"morale\":"; append_fx4(s, p.morale);
    s += ",\"supplies\":"; append_fx4(s, p.supplies);
    std::snprintf(buf, sizeof buf, ",\"depart\":%lld,\"arrive\":%lld,\"cargo\":[", (long long)p.depart, (long long)p.arrive);
    s += buf;
    for (u8 g = 0; g < NUM_GOODS; ++g) { if (g) s += ','; append_fxl4(s, p.cargo[g]); }
    s += "]}";
    return s;
}

std::string caravans_json(const std::vector<PartySnapshot>& list) {
    std::string s = "[";
    for (size_t i = 0; i < list.size(); ++i) {
        if (i) s += ',';
        s += party_snapshot_json(list[i]);
    }
    s += ']';
    return s;
}

// ---------------------------------------------------------------- Room-Slot Schedule Anchor (§11.4, §17.2)
bool schedule_of(const World& w, EntityId person_id, Tick t, ScheduleAnchor& out) {
    out = ScheduleAnchor();
    const Person* p = w.find_person(person_id);
    if (!p || !(p->flags & PF_ALIVE)) return false;
    out.person = p->id;
    out.tick = t;
    EntityId sid = p->residence;
    out.place = sid;
    const Settlement* s = (sid && id_type(sid) == T_SETTLEMENT && id_index(sid) < w.settlements.size())
                              ? &w.settlement(sid) : nullptr;
    EntityId dwelling = 0;
    if (p->household && id_type(p->household) == T_HOUSEHOLD && id_index(p->household) < w.households.size())
        dwelling = w.household(p->household).dwelling;

    const i32 mod = (i32)minute_of_day(t);
    const i32 day_w = (i32)dow(t);
    RngCursor rs(w.R, p->id, Stream::PPL_Schedule, (u64)(t / TICKS_PER_DAY));
    // Trait-shifted work bounds: Greedy +60 min, Content (Ambitious <= -30) -60 min (§11.4).
    i32 work_start = 7 * 60;
    i32 work_end = 17 * 60;
    if (p->traits[T_GREEDY] >= 30) work_end += 60;
    if (p->traits[T_AMBITIOUS] <= -30) work_end -= 60;
    i32 jitter_min = fx_round(rs.bell(fx_from_int(20)));
    work_start = std::clamp(work_start + jitter_min, 5 * 60, 9 * 60);
    work_end = std::clamp(work_end + jitter_min, 15 * 60, 19 * 60);

    out.jitter_x = fx_round(rs.bell(fx_from_int(16)));
    out.jitter_z = fx_round(rs.bell(fx_from_int(16)));

    // Overrides: fire -> emergency; siege -> emergency/shelter; plague -> shelter.
    if (s && s->fire_active) {
        out.override_token = "fire";
        out.phase = (p->traits[T_BOLD] >= 0 || p->traits[T_LOYAL] >= 20) ? SP_EMERGENCY : SP_SHELTER;
        out.building = dwelling;
        out.room_kind = out.phase == SP_EMERGENCY ? "yard" : "hearth_room";
        out.slot_kind = out.phase == SP_EMERGENCY ? "" : "sit";
        out.slot_index = out.phase == SP_EMERGENCY ? -1 : 0;
        out.owner_scope = out.phase == SP_EMERGENCY ? "public" : "household";
        out.hours_template = "always";
        out.phase_start = 0; out.phase_end = (i32)TICKS_PER_DAY;
        return true;
    }
    if (s && s->besieger && id_index(s->besieger) < w.parties.size() && (w.party(s->besieger).flags & PTF_ALIVE)) {
        out.override_token = "siege";
        out.phase = (p->role == ROLE_GUARD || p->role == ROLE_SOLDIER) ? SP_EMERGENCY : SP_SHELTER;
        out.building = dwelling;
        out.room_kind = "hearth_room";
        out.slot_kind = out.phase == SP_EMERGENCY ? "" : "sit";
        out.slot_index = out.phase == SP_EMERGENCY ? -1 : 0;
        out.owner_scope = out.phase == SP_EMERGENCY ? "faction" : "household";
        out.hours_template = "always";
        out.phase_start = 0; out.phase_end = (i32)TICKS_PER_DAY;
        return true;
    }
    if (s && w.province(s->province).plague_until > t) {
        out.override_token = "plague";
    }

    // Normal daily rhythm (§11.4): Sleep -> Meal -> Work -> Worship(holy day/pious) -> Meal -> Social -> Sleep.
    if (mod < 6 * 60 || mod >= 22 * 60) {
        out.phase = SP_SLEEP;
        out.building = dwelling;
        out.room_kind = "bedchamber";
        out.slot_kind = "sleep";
        out.slot_index = dwelling ? 0 : -1;
        out.owner_scope = "household";
        out.hours_template = "private";
        out.phase_start = 22 * 60; out.phase_end = 6 * 60;
    } else if (mod < work_start || (mod >= work_end && mod < work_end + 60)) {
        out.phase = SP_MEAL;
        out.building = dwelling;
        out.room_kind = "hearth_room";
        out.slot_kind = "sit";
        out.slot_index = dwelling ? 0 : -1;
        out.owner_scope = "household";
        out.hours_template = "private";
        out.phase_start = mod < work_start ? 6 * 60 : work_end;
        out.phase_end = mod < work_start ? work_start : work_end + 60;
    } else if (day_w == 5 && (p->traits[T_PIOUS] >= 10 || p->role == ROLE_PRIEST) && mod >= 9 * 60 && mod < 11 * 60) {
        out.phase = SP_WORSHIP;
        out.room_kind = "nave";
        out.slot_kind = "sit";
        out.slot_index = 0;
        out.owner_scope = "faith";
        out.hours_template = "temple";
        out.phase_start = 9 * 60; out.phase_end = 11 * 60;
        if (s && id_index(s->id) < w.settlement_buildings.size()) {
            for (u32 bi : w.settlement_buildings[id_index(s->id)]) {
                if (w.buildings[bi].type == BT_WAYSIDE_SHRINE) { out.building = w.buildings[bi].id; break; }
            }
        }
    } else if (mod < work_end) {
        out.phase = SP_WORK;
        out.building = dwelling;
        out.room_kind = (p->role == ROLE_FARMER || p->role == ROLE_HERDER) ? "byre" : (p->role == ROLE_MERCHANT ? "shopfront" : "workshop_floor");
        out.slot_kind = "work";
        out.slot_index = dwelling ? 0 : -1;
        out.owner_scope = (p->role == ROLE_FARMER || p->role == ROLE_HERDER) ? "household" : "business";
        out.hours_template = (p->role == ROLE_FARMER || p->role == ROLE_HERDER) ? "dawn_dusk" : "shop";
        out.phase_start = work_start; out.phase_end = work_end;
    } else {
        out.phase = (p->traits[T_PIOUS] >= 40) ? SP_WORSHIP : SP_SOCIAL;
        out.building = 0;
        out.room_kind = out.phase == SP_WORSHIP ? "nave" : "common_room";
        out.slot_kind = "sit";
        out.slot_index = 0;
        out.owner_scope = "public";
        out.hours_template = out.phase == SP_WORSHIP ? "temple" : "tavern";
        out.phase_start = work_end + 60; out.phase_end = 22 * 60;
    }
    return true;
}

std::vector<FateRow> fates_remembered(const World& w, EntityId settlement, Tick max_age) {
    std::vector<FateRow> out;
    if (!settlement || id_type(settlement) != T_SETTLEMENT || id_index(settlement) >= w.settlements.size()) return out;
    auto hear = [&](const Person& p) {
        if (!(p.flags & PF_ALIVE) || !(p.flags & PF_NOTABLE) || p.role == ROLE_CHILD) return;
        for (const Fact& f : p.facts) {
            const Event& e = w.event(f.event);
            if ((e.kind != EK_SUCCESSION && e.kind != EK_REALM_FELL && e.kind != EK_PLAGUE) || w.tick - e.tick > max_age) continue;
            auto it = std::find_if(out.begin(), out.end(), [&](const FateRow& r) { return r.event == e.id; });
            if (it == out.end()) {
                FateRow r; r.event = e.id; r.tick = e.tick; r.place = e.place;
                if (e.kind == EK_SUCCESSION) {
                    r.what = e.subkind == SH_COUP ? "coup" : e.subkind == SH_CLAIM ? "claim" : "heir";
                    r.realm = e.actors[0].id; r.ruler = e.actors[1].id; r.old_ruler = e.actors[2].id;
                    const u16 by = e.causes[0] ? w.event(e.causes[0]).kind : (u16)EK_NONE;
                    const bool lives = r.old_ruler && w.person_exists(r.old_ruler) && (w.person(r.old_ruler).flags & PF_ALIVE);
                    r.how = e.subkind == SH_VOTE ? "voted" : lives ? "driven_out" : by == EK_FELL_IN_BATTLE ? "battle" : by == EK_EXECUTION ? "gallows" : "died";
                } else if (e.kind == EK_REALM_FELL) {
                    r.what = "fallen"; r.realm = e.actors[0].id; r.conqueror = e.actors[1].id; r.old_ruler = e.actors[2].id;
                } else {
                    r.what = "plague";
                }
                it = out.insert(out.end(), r);
            }
            ++it->holders;
            if (p.residence == settlement) ++it->holders_here;
        }
    };
    const EntityId owner = w.settlement(settlement).owner;
    w.each_settlement_living(settlement, hear);
    if (owner) w.each_faction_living(owner, [&](const Person& p) { if (p.residence != settlement) hear(p); });
    std::sort(out.begin(), out.end(), [](const FateRow& a, const FateRow& b) { return a.event > b.event; });
    return out;
}

} // namespace chr
