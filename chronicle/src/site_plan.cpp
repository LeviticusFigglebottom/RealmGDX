// Worldgen lane v2: the site plan of a settlement, a read-only view added to its SiteDescriptor (`plan`). It picks
// the settlement's kind by role (capital, port, mining camp, fortress town, colony, monastery town, or hamlet /
// village / market town / city by tier) from data/structures/settlements.json, lists its structures (required,
// typical, optional; "a|b" alternatives, "x2" counts, "?" maybes, "(GOV)" seats and "(threat)" walls), its walls,
// gates, districts, layout and quarters, each with the year it stood from and what befell it (taken, burned,
// rebuilt) read from the Site's own history. Pure function of sim state and the plan seed: no stream draws, no
// writes, so it changes no hash. Only worlds made with world.generator=v2 carry it (World::wd.kinds loaded).
#include <algorithm>
#include <cstdio>
#include "sites.h"

namespace chr {
namespace {
u64 hk(u64 seed, u64 k) { return mix64(seed ^ (k * 0x9E3779B97F4A7C15ull)); }
bool hchance(u64 seed, u64 k, u32 percent) { return hk(seed, k) % 100 < percent; }
std::string trim(const std::string& s) {
    size_t a = s.find_first_not_of(' '), b = s.find_last_not_of(' ');
    return a == std::string::npos ? std::string() : s.substr(a, b - a + 1);
}
struct Item { std::string type; u32 count = 1; bool resolved = false; std::string need, cond; i64 since = 0; std::vector<std::pair<i64, const char*>> fate; };

bool is_type(const World& w, const std::string& t) { return std::binary_search(w.wd.structure_types.begin(), w.wd.structure_types.end(), t); }

// Seat by government: the first alternative of these the entry offers.
const char* const kSeatPref[6][5] = {
    {"palace", "fortified_manor", "manor_house", "stone_keep", nullptr},          // monarchy (and classic)
    {"council_hall", "moot_hall", "guildhall", nullptr, nullptr},                 // council
    {"temple_citadel", "cathedral", "monastery", "temple", nullptr},              // theocracy
    {"council_hall", "guildhall", "moot_hall", nullptr, nullptr},                 // free city
    {"clan_hall", "longhouse", "moot_hall", nullptr, nullptr},                    // chiefdom
    {"manor_house", "council_hall", nullptr, nullptr, nullptr},                   // colony
};
int gov_index(u8 g) { return g == 12 ? 1 : g == 13 ? 2 : g == 14 ? 3 : g == 15 ? 4 : g == 3 ? 5 : 0; }

// Parse one data entry into an Item; returns false when a maybe or a condition leaves it out.
bool parse_entry(const World& w, const std::string& raw, u64 seed, u64 key, u8 gov, bool threat, u8 tier, Item& it) {
    std::string s = raw, cond;
    size_t p = s.find('(');
    if (p != std::string::npos) { size_t q = s.find(')', p); cond = trim(s.substr(p + 1, q == std::string::npos ? std::string::npos : q - p - 1)); s = trim(s.substr(0, p)); }
    bool maybe = !s.empty() && s.back() == '?';
    if (maybe) s = trim(s.substr(0, s.size() - 1));
    u32 count = 1;
    size_t x = s.rfind(" x");
    if (x != std::string::npos && x + 2 < s.size()) {
        std::string c = s.substr(x + 2);
        bool num = !c.empty() && c != "+";
        for (size_t ci = 0; ci < c.size(); ++ci) if (!((c[ci] >= '0' && c[ci] <= '9') || (c[ci] == '+' && ci + 1 == c.size()))) num = false;
        size_t dd = c.find("..");
        if (c == "N") { count = 2u + tier; s = trim(s.substr(0, x)); }
        else if (dd != std::string::npos) {                       // "3..6": a count in the range, by the plan seed
            u32 lo = 0, hi = 0;
            for (size_t ci = 0; ci < dd; ++ci) if (c[ci] >= '0' && c[ci] <= '9') lo = lo * 10 + (u32)(c[ci] - '0');
            for (size_t ci = dd + 2; ci < c.size(); ++ci) if (c[ci] >= '0' && c[ci] <= '9') hi = hi * 10 + (u32)(c[ci] - '0');
            if (hi < lo) hi = lo;
            count = std::max<u32>(1, lo + (u32)(hk(seed, key + 3) % (hi - lo + 1)));
            s = trim(s.substr(0, x));
        }
        else if (num) { count = 0; for (char ch : c) if (ch >= '0' && ch <= '9') count = count * 10 + (u32)(ch - '0'); if (!count) count = 1; s = trim(s.substr(0, x)); }
    }
    std::vector<std::string> alts;
    size_t a = 0;
    while (true) { size_t b = s.find('|', a); std::string t = trim(s.substr(a, b == std::string::npos ? std::string::npos : b - a)); if (!t.empty()) alts.push_back(t); if (b == std::string::npos) break; a = b + 1; }
    if (alts.empty()) return false;
    for (auto& t : alts) {                                         // "culture temple", "great temple": the last word
        if (t.back() == '?') { maybe = true; t.pop_back(); }
        size_t sp = t.rfind(' ');
        if (sp != std::string::npos && !is_type(w, t)) t = t.substr(sp + 1);
    }
    if (cond == "threat" && !threat) return false;
    if (maybe && !hchance(seed, key, 50)) return false;
    // Alternatives run small to great in the data ("market_cross|market_hall", "stone_keep|citadel|concentric_castle"):
    // the settlement's tier picks along the list, now and then one step either way.
    size_t ai = std::min<size_t>(alts.size() - 1, (size_t)tier * alts.size() / 4);
    const u64 jit = hk(seed, key + 7) % 8;
    if (jit == 0 && ai > 0) --ai; else if (jit == 1 && ai + 1 < alts.size()) ++ai;
    std::string pick = alts[ai];
    if (cond == "GOV" || raw.find("seat") == 0) {
        const auto& pref = kSeatPref[gov_index(gov)];
        bool found = false;
        for (int k = 0; k < 5 && pref[k] && !found; ++k) for (auto& t : alts) if (t == pref[k]) { pick = t; found = true; break; }
        if (!found && alts.size() == 1 && alts[0] == "seat") pick = pref[0] ? pref[tier >= 3 ? 0 : (pref[1] ? 1 : 0)] : "manor_house";
    }
    it.type = pick; it.count = count; it.resolved = is_type(w, pick); it.cond = cond;
    return true;
}

void jstr(std::string& o, const std::string& v) { o += '"'; for (char c : v) { if (c == '"' || c == '\\') o += '\\'; if ((unsigned char)c >= 0x20) o += c; } o += '"'; }
} // namespace

std::string site_plan_json(const World& w, const SiteDescriptor& d) {
    if (w.wd.kinds.empty() || !d.row) return "null";
    const Settlement& s = w.settlement(d.settlement);
    const u64 seed = d.row->plan_seed;
    const Map& m = w.map;
    const size_t cell = (size_t)m.cell_of(s.x, s.z);
    const bool v2map = !m.water.empty();
    const bool coast = v2map && m.coast_d[cell] <= (u16)std::max(4, 250 / std::max(1, m.cell_vox / 16));   // within about 250 m of the sea
    bool river = false;
    if (v2map) {
        const i32 cx = (i32)(cell % (size_t)m.w), cz = (i32)(cell / (size_t)m.w);
        for (i32 dz = -3; dz <= 3 && !river; ++dz) for (i32 dx = -3; dx <= 3; ++dx) {
            i32 x = cx + dx, z = cz + dz;
            if (x >= 0 && z >= 0 && x < m.w && z < m.h && (m.water[(size_t)z * m.w + x] == 3 || m.water[(size_t)z * m.w + x] == 2)) { river = true; break; }
        }
    }
    const bool alive_owner = s.owner && (w.faction(s.owner).flags & FF_ALIVE);
    const u8 gov = alive_owner ? (u8)w.faction(s.owner).government : 0;
    const bool is_capital = alive_owner && w.faction(s.owner).capital == s.id;
    bool frontier = false;
    for (u32 j : w.routes[id_index(s.id)]) if (!w.place_of(w.settlements[j].id) && w.settlements[j].owner != s.owner) frontier = true;
    // History read from the Site: tier changes, captures, sacks, rebuilding.
    i64 founded_year = s.founded >= 0 ? year_of(s.founded) : -((-s.founded + TICKS_PER_YEAR - 1) / TICKS_PER_YEAR);
    u8 tier0 = s.tier;
    bool first_tc = true, taken = false;
    std::vector<std::pair<i64, u8>> tier_up;                       // (year, new tier)
    std::vector<std::pair<i64, u16>> marks;                        // (year, event kind) for fates
    for (EventId ev : d.row->history) {
        if (id_index(ev) >= w.events.size()) continue;
        const Event& e = w.event(ev);
        if (e.kind == EK_TIER_CHANGE) { if (first_tc) { tier0 = (u8)e.payload[0]; first_tc = false; } if (e.payload[1] > e.payload[0]) tier_up.push_back({year_of(e.tick), (u8)e.payload[1]}); }
        if (e.kind == EK_SETTLEMENT_CAPTURED || e.kind == EK_SACKED || e.kind == EK_REBUILT) marks.push_back({year_of(e.tick), e.kind});
        if (e.kind == EK_SETTLEMENT_CAPTURED) taken = true;
    }
    auto reach_year = [&](u8 t) -> i64 {
        if (tier0 >= t) return founded_year;
        for (auto& tu : tier_up) if (tu.second >= t) return tu.first;
        return founded_year;
    };
    // Kind by role.
    const char* want = s.tier <= 0 ? "hamlet" : s.tier == 1 ? "village" : s.tier == 2 ? "market_town" : "city";
    if (gov == 3) want = "colony";
    else if (is_capital && s.tier >= 3) want = "capital";
    else if (coast && s.tier >= 1 && (s.founding_reason == FR_HARBOUR || hchance(seed, 11, 60))) want = "port";
    else if (s.founding_reason == FR_MINE && s.tier <= 2) want = "mining_camp";
    else if (frontier && ((s.tier >= 2 && s.tier <= 3 && hchance(seed, 12, 35)) || (s.tier == 1 && taken && hchance(seed, 12, 10)))) want = "fortress_town";
    else if (gov == 13 && s.tier >= 1 && s.tier <= 2 && hchance(seed, 13, 40)) want = "monastery_town";
    const KindDef* kd = nullptr;
    for (auto& k : w.wd.kinds) if (k.id == want && s.tier >= k.tier_lo && s.tier <= k.tier_hi) kd = &k;
    if (!kd) { const char* fb = s.tier <= 0 ? "hamlet" : s.tier == 1 ? "village" : s.tier == 2 ? "market_town" : "city";
               for (auto& k : w.wd.kinds) if (k.id == fb) kd = &k; }
    if (!kd) return "null";
    const char* tier_name = s.households.size() < 3 ? "farmstead"
                          : (std::string(kd->id) == "capital" ? "capital" : tier_token(s.tier));
    // Walls and gates.
    std::string walls = "none"; u32 rings = 0;
    if (std::string(kd->id) == "fortress_town" || std::string(kd->id) == "capital") { walls = "curtain_wall"; rings = std::string(kd->id) == "capital" ? 2 : 1; }
    else if (s.walls > 0) { walls = s.tier >= 3 || s.prosperity >= FXR(6, 10) ? "curtain_wall" : "palisade"; rings = 1; }
    else if (taken || (frontier && s.tier >= 1)) { walls = "palisade"; rings = 1; }
    const u32 gates = rings ? (u32)std::min<size_t>(4, std::max<size_t>(1, d.roads.size())) : 0;
    // Structures (a "(threat)" structure stands where the walls do).
    const bool threat = rings > 0;
    std::vector<Item> items;
    const i64 base_year = reach_year(kd->tier_lo);
    auto add_list = [&](const std::vector<std::string>& list, const char* need, u32 percent, u64 salt) {
        for (size_t i = 0; i < list.size(); ++i) {
            if (percent < 100 && !hchance(seed, salt + i, percent)) continue;
            Item it;
            if (!parse_entry(w, list[i], seed, salt * 31 + i, gov, threat, s.tier, it)) continue;
            it.need = need;
            it.since = it.cond == "threat" && !s.walls && taken ? marks.front().first : base_year;
            if (std::string(need) != "required") {                    // later additions come with growth
                i64 up = reach_year((u8)std::min<u32>(4, kd->tier_lo + 1u));
                if (hchance(seed, salt + 100 + i, 50) && up > it.since) it.since = up;
            }
            items.push_back(it);
        }
    };
    add_list(kd->required, "required", 100, 1000);
    add_list(kd->typical, "typical", std::min<u32>(95, 55 + 10u * s.tier), 2000);
    add_list(kd->optional, "optional", 25, 3000);
    // Fates: a sack burns about half the standing structures, the rebuilding raises them again; a capture is noted.
    for (size_t i = 0; i < items.size(); ++i) {
        bool burned = false;
        for (size_t k = 0; k < marks.size(); ++k) {
            if (marks[k].first < items[i].since) continue;
            if (marks[k].second == EK_SACKED && hchance(seed, 5000 + i * 64 + k, 50)) { items[i].fate.push_back({marks[k].first, "burned"}); burned = true; }
            else if (marks[k].second == EK_REBUILT && burned) { items[i].fate.push_back({marks[k].first, "rebuilt"}); burned = false; }
        }
    }
    bool castle = false;
    for (auto& it : items) if (it.type == "stone_keep" || it.type == "citadel" || it.type == "concentric_castle" || it.type == "fortified_manor" || it.type == "palace" || it.type == "hillfort") castle = true;
    // Districts (town and up).
    std::vector<std::string> districts;
    for (size_t i = 0; i < kd->districts.size(); ++i) {
        std::string t = kd->districts[i];
        size_t p = t.find('('); if (p != std::string::npos) t = trim(t.substr(0, p));
        bool maybe = !t.empty() && t.back() == '?'; if (maybe) t.pop_back();
        bool ok = !maybe;
        if (t == "docks") ok = coast || river;
        else if (t == "garrison") ok = rings > 0;
        else if (t == "noble") ok = s.tier >= 2;
        else if (t == "slum") ok = s.tier >= 3;
        else if (t == "native") ok = false;
        else if (maybe) ok = hchance(seed, 6000 + i, 50);
        if (ok) districts.push_back(t);
    }
    // Layout by the kind's weights.
    std::string layout;
    { u64 tot = 0; for (auto& l : kd->layout) tot += l.second;
      if (tot) { u64 r = hk(seed, 7000) % tot; for (auto& l : kd->layout) { if (r < l.second) { layout = l.first; break; } r -= l.second; } } }
    // Quarters: the old core, the boom quarter (the biggest step up), the burned district (each sack).
    std::string o = "{";
    o += "\"schema\":\"realm-site-plan/1\",\"kind_id\":"; jstr(o, kd->id);
    o += ",\"tier_name\":"; jstr(o, tier_name);
    o += ",\"households\":" + std::to_string(s.households.size()) + ",\"realm\":" + std::to_string((unsigned long long)(alive_owner ? s.owner : 0));
    o += ",\"year\":" + std::to_string((long long)year_of(w.tick));
    o += ",\"capital\":"; o += is_capital ? "true" : "false";
    o += ",\"coast\":"; o += coast ? "true" : "false";
    o += ",\"river\":"; o += river ? "true" : "false";
    o += ",\"frontier\":"; o += frontier ? "true" : "false";
    o += ",\"captured\":[";
    { bool f1 = true; i64 last = -1000000; for (auto& mk : marks) if (mk.second == EK_SETTLEMENT_CAPTURED && mk.first != last) { if (!f1) o += ','; f1 = false; o += std::to_string((long long)mk.first); last = mk.first; } }
    o += "]";
    o += ",\"layout\":"; jstr(o, layout);
    o += ",\"walls\":{\"type\":"; jstr(o, walls); o += ",\"rings\":" + std::to_string(rings) + ",\"gates\":" + std::to_string(gates) + "}";
    o += ",\"castle\":"; o += castle ? "true" : "false";
    o += ",\"districts\":[";
    for (size_t i = 0; i < districts.size(); ++i) { if (i) o += ','; jstr(o, districts[i]); }
    o += "],\"quarters\":[{\"name\":\"old_core\",\"since\":" + std::to_string((long long)founded_year) + "}";
    if (!tier_up.empty()) {
        auto best = tier_up.back();
        o += ",{\"name\":\"boom_quarter\",\"since\":" + std::to_string((long long)best.first) + ",\"tier\":" + std::to_string(best.second) + "}";
    }
    for (auto& mk : marks) if (mk.second == EK_SACKED) o += ",{\"name\":\"burned_district\",\"since\":" + std::to_string((long long)mk.first) + "}";
    o += "],\"structures\":[";
    for (size_t i = 0; i < items.size(); ++i) {
        const Item& it = items[i];
        if (i) o += ',';
        o += "{\"type\":"; jstr(o, it.type);
        o += ",\"count\":" + std::to_string(it.count) + ",\"need\":"; jstr(o, it.need);
        o += ",\"resolved\":"; o += it.resolved ? "true" : "false";
        if (!it.cond.empty()) { o += ",\"when\":"; jstr(o, it.cond); }
        o += ",\"since\":" + std::to_string((long long)it.since) + ",\"fate\":[";
        for (size_t k = 0; k < it.fate.size(); ++k) { if (k) o += ','; o += "{\"year\":" + std::to_string((long long)it.fate[k].first) + ",\"change\":\"" + it.fate[k].second + "\"}"; }
        o += "]}";
    }
    o += "]}";
    return o;
}
} // namespace chr
