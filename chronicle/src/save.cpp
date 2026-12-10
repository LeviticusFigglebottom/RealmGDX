// Canonical serialisation, snapshot save/load and the golden state hash (SIM_CONTRACT §15, §16).
// ONE serialiser: every table is described once by a template over the archive direction, and the
// hash is computed over the same bytes a save contains (plan risk 7).
// Contract chunks, in this order: KNOB PERS HOUS SETL PROV FCTN PRTY EVNT INFO RELN SITU SCHD.
// Non-contract: JRNL (journal). MAP_ is omitted: the Map regenerates from seed + knobs and is
// immutable in M1 (no roads or depletion yet).
#include <cstdio>
#include <cstring>
#include "chronicle.h"
#include "contract.h"
#include "knobs.h"

namespace chr {
namespace {
constexpr u32 SAVE_FORMAT = 1;
constexpr u16 CHUNK_CONTRACT = 1, CHUNK_OPTIONAL = 2;

struct Out {
    static constexpr bool reading = false;
    std::vector<u8> b;
    template <class T> void v(const T& x) {
        static_assert(sizeof(T) <= 8, "scalar");
        u64 u = (u64)x;
        for (size_t i = 0; i < sizeof(T); ++i) b.push_back((u8)(u >> (8 * i)));
    }
    void count(u32& n) { v(n); }
};
struct In {
    static constexpr bool reading = true;
    const u8* p = nullptr; size_t n = 0, pos = 0; bool ok = true;
    template <class T> void v(T& x) {
        if (pos + sizeof(T) > n) { ok = false; x = T(); return; }
        u64 u = 0;
        for (size_t i = 0; i < sizeof(T); ++i) u |= (u64)p[pos + i] << (8 * i);
        pos += sizeof(T);
        x = (T)u;
    }
    void count(u32& c) { v(c); if (c > (u32)(n - pos)) { ok = false; c = 0; } }   // a count can never exceed the bytes left
};
template <class A, class T> void vec_size(A& a, std::vector<T>& v) {
    u32 c = (u32)v.size(); a.count(c);
    if (A::reading) v.resize(c);
}
template <class A, class T, size_t N> void arr(A& a, T (&x)[N]) { for (size_t i = 0; i < N; ++i) a.v(x[i]); }

template <class A> void io_person(A& a, Person& p) {
    a.v(p.id); a.v(p.flags); a.v(p.created);
    a.v(p.origin_settlement); a.v(p.origin_household_slot); a.v(p.birth_tick); a.v(p.twin_index);
    a.v(p.death_tick); a.v(p.sex); a.v(p.body); a.v(p.culture); a.v(p.name_seed);
    a.v(p.household); a.v(p.residence); a.v(p.location); a.v(p.party);
    a.v(p.role); a.v(p.employer); a.v(p.liege);
    arr(a, p.traits); arr(a, p.attributes);
    a.v(p.health); a.v(p.fame); a.v(p.infamy); a.v(p.wealth);
    a.v(p.office); a.v(p.plot); a.v(p.spouse); a.v(p.parent);
}
template <class A> void pers(A& a, World& w) {
    vec_size(a, w.persons);
    for (auto& p : w.persons) io_person(a, p);
    vec_size(a, w.hpersons);
    for (auto& p : w.hpersons) io_person(a, p);
}
template <class A> void hous(A& a, World& w) {
    vec_size(a, w.households);
    for (auto& h : w.households) {
        a.v(h.id); a.v(h.flags); a.v(h.created); a.v(h.settlement); a.v(h.household_slot);
        a.v(h.culture); a.v(h.faith); a.v(h.head);
        vec_size(a, h.members);
        for (auto& m : h.members) { a.v(m.birth_tick); a.v(m.twin_index); a.v(m.sex); a.v(m.age_band); a.v(m.role); a.v(m.flags); a.v(m.promoted_id); }
        a.v(h.dwelling); a.v(h.wealth); a.v(h.food); a.v(h.mood); a.v(h.role); a.v(h.good);
    }
}
template <class A> void setl(A& a, World& w) {
    vec_size(a, w.settlements);
    for (auto& s : w.settlements) {
        a.v(s.id); a.v(s.flags); a.v(s.created); a.v(s.name_seed); a.v(s.province); a.v(s.site);
        a.v(s.founded); a.v(s.founding_reason); a.v(s.tier); a.v(s.culture); a.v(s.faith); a.v(s.owner);
        arr(a, s.stock); arr(a, s.demand); arr(a, s.price); arr(a, s.price_smoothed);
        a.v(s.safety); a.v(s.prosperity); a.v(s.food_security); a.v(s.unrest);
        a.v(s.garrison); a.v(s.walls);
        a.v(s.x); a.v(s.z);
        arr(a, s.land); arr(a, s.yield);
        a.v(s.next_household_slot); a.v(s.besieger); a.v(s.siege_progress);
        a.v(s.fire_active); a.v(s.fire_intensity); a.v(s.fire_response); a.v(s.fire_flags);
        a.v(s.fire_burned); a.v(s.fire_started); a.v(s.fire_event); a.v(s.ruined); a.v(s.caravans); a.v(s.fire_delay);
        arr(a, s.workers);          // age-banded at the last rebuild: state, not derivable at load time
    }
}
template <class A> void ids(A& a, std::vector<EntityId>& v) { vec_size(a, v); for (auto& x : v) a.v(x); }
template <class A> void wars(A& a, std::vector<War>& v) { vec_size(a, v); for (auto& x : v) { a.v(x.other); a.v(x.kind); a.v(x.since); a.v(x.cause); } }
template <class A> void prov(A& a, World& w) {
    vec_size(a, w.provinces);
    for (auto& p : w.provinces) {
        a.v(p.id); a.v(p.flags); a.v(p.created); a.v(p.name_seed); a.v(p.owner); a.v(p.capital);
        ids(a, p.settlements); ids(a, p.neighbours);
        arr(a, p.resources);
        a.v(p.danger); a.v(p.plague_until); a.v(p.drought_until); a.v(p.plague_event); a.v(p.drought_event); a.v(p.biome);
    }
}
template <class A> void fctn(A& a, World& w) {
    vec_size(a, w.factions);
    for (auto& f : w.factions) {
        a.v(f.id); a.v(f.flags); a.v(f.created); a.v(f.kind); a.v(f.name_seed); a.v(f.culture);
        a.v(f.parent); a.v(f.leader); a.v(f.heir); a.v(f.government); a.v(f.succession_law);
        a.v(f.treasury); a.v(f.legitimacy); a.v(f.cohesion); a.v(f.admin_capacity); a.v(f.admin_load);
        ids(a, f.settlements); wars(a, f.wars); ids(a, f.claims);
        a.v(f.capital); a.v(f.army); a.v(f.plot); a.v(f.war_weariness); a.v(f.last_succession); a.v(f.origin);
        wars(a, f.treaties);
    }
}
template <class A> void prty(A& a, World& w) {
    vec_size(a, w.parties);
    for (auto& p : w.parties) {
        a.v(p.id); a.v(p.flags); a.v(p.created); a.v(p.kind); a.v(p.owner); a.v(p.leader);
        a.v(p.troops); a.v(p.x); a.v(p.z); a.v(p.goal); a.v(p.order); a.v(p.speed);
        a.v(p.morale); a.v(p.supplies); a.v(p.home); a.v(p.cause);
        arr(a, p.cargo); a.v(p.depart); a.v(p.arrive);
    }
}
template <class A> void evnt(A& a, World& w) {
    vec_size(a, w.events);
    for (auto& e : w.events) {
        a.v(e.id); a.v(e.tick); a.v(e.kind); a.v(e.subkind); a.v(e.place);
        for (auto& x : e.actors) { a.v(x.id); a.v(x.role); }
        a.v(e.causes[0]); a.v(e.causes[1]); a.v(e.magnitude); a.v(e.base_importance);
        a.v(e.payload[0]); a.v(e.payload[1]); a.v(e.flags); a.v(e.origin);
    }
}
// Side tables keyed by person, in ascending person ID (serial persons first, then hashed).
template <class A> void info(A& a, World& w) {
    w.each_person([&](Person& p) {
        vec_size(a, p.facts);
        for (auto& f : p.facts) { a.v(f.event); a.v(f.subject); a.v(f.valence); a.v(f.salience); a.v(f.hops); a.v(f.learned); }
    });
}
template <class A> void reln(A& a, World& w) {
    w.each_person([&](Person& p) {
        vec_size(a, p.rels);
        for (auto& r : p.rels) { a.v(r.to); a.v(r.opinion); a.v(r.familiarity); a.v(r.bonds); }
    });
}
template <class A> void situ(A& a, World& w) {
    vec_size(a, w.situations);
    for (auto& s : w.situations) {
        a.v(s.id); a.v(s.flags); a.v(s.created); a.v(s.kind);
        arr(a, s.wanting); arr(a, s.subjects);
        a.v(s.place); a.v(s.urgency); a.v(s.due); a.v(s.stakes); a.v(s.causes[0]); a.v(s.causes[1]);
        a.v(s.state); a.v(s.event);
    }
}
template <class A> void schd(A& a, World& w) {
    a.v(w.tick); a.v(w.next_tick);
    vec_size(a, w.reactions);
    for (auto& r : w.reactions) { a.v(r.target); a.v(r.cause); a.v(r.seq); a.v(r.kind); a.v(r.due); }
    a.v(w.reaction_seq);
    u64 jc = (u64)w.journal_cursor; a.v(jc); w.journal_cursor = (size_t)jc;
}
template <class A> void knob(A& a, World& w) {
    u32 n = (u32)w.knob_text.size(); a.count(n);
    if (A::reading) w.knob_text.resize(n);
    for (u32 i = 0; i < n; ++i) { u8 ch = (u8)w.knob_text[i]; a.v(ch); w.knob_text[i] = (char)ch; }
}
template <class A> void jrnl(A& a, World& w) {
    vec_size(a, w.journal);
    for (auto& j : w.journal) { a.v(j.arrival); a.v(j.seq); a.v(j.kind); arr(a, j.payload); }
}

struct ChunkDef { const char* tag; void (*out)(Out&, World&); void (*in)(In&, World&); bool contract; };
const ChunkDef kChunks[] = {
    {"KNOB", knob<Out>, knob<In>, true}, {"PERS", pers<Out>, pers<In>, true}, {"HOUS", hous<Out>, hous<In>, true},
    {"SETL", setl<Out>, setl<In>, true}, {"PROV", prov<Out>, prov<In>, true}, {"FCTN", fctn<Out>, fctn<In>, true},
    {"PRTY", prty<Out>, prty<In>, true}, {"EVNT", evnt<Out>, evnt<In>, true}, {"INFO", info<Out>, info<In>, true},
    {"RELN", reln<Out>, reln<In>, true}, {"SITU", situ<Out>, situ<In>, true}, {"SCHD", schd<Out>, schd<In>, true},
    {"JRNL", jrnl<Out>, jrnl<In>, false},
};

u32 fourcc(const char* t) { return (u32)(u8)t[0] | (u32)(u8)t[1] << 8 | (u32)(u8)t[2] << 16 | (u32)(u8)t[3] << 24; }
u64 hash_chunk(const char* tag, const std::vector<u8>& b) {
    u64 h = mix64(fourcc(tag));
    for (size_t i = 0; i < b.size(); i += 8) {
        u64 word = 0;
        for (size_t k = 0; k < 8 && i + k < b.size(); ++k) word |= (u64)b[i + k] << (8 * k);
        h = mix64(h ^ word);
    }
    return h;
}
u32 crc32(const u8* p, size_t n) {
    u32 c = 0xFFFFFFFFu;
    for (size_t i = 0; i < n; ++i) {
        c ^= p[i];
        for (int k = 0; k < 8; ++k) c = (c >> 1) ^ (0xEDB88320u & (0u - (c & 1u)));
    }
    return ~c;
}
void put_str(Out& o, const std::string& s) { u32 n = (u32)s.size(); o.v(n); for (char ch : s) o.v((u8)ch); }
bool get_str(In& in, std::string& s) {
    u32 n = 0; in.count(n); if (!in.ok) return false;
    s.assign((const char*)in.p + in.pos, n); in.pos += n; return true;
}
const char kMagic[8] = {'R', 'L', 'M', 'S', 'A', 'V', 'E', 0};
} // namespace

u64 Chronicle::state_hash(std::vector<ChunkHash>* chunks) const {
    u64 H = mix64(((u64)CONTRACT_VERSION_MAJOR << 32 | CONTRACT_VERSION_MINOR) ^ w_.R.seed);
    World& w = const_cast<World&>(w_);                      // Out never mutates
    for (auto& d : kChunks) {
        if (!d.contract) continue;
        Out o;
        d.out(o, w);
        u64 h = hash_chunk(d.tag, o.b);
        H = mix64(H ^ h);
        if (chunks) { ChunkHash c; for (int i = 0; i < 4; ++i) c.tag[i] = d.tag[i]; c.tag[4] = 0; c.hash = h; chunks->push_back(c); }
    }
    return H;
}

std::vector<u8> Chronicle::save_bytes() const {
    World& w = const_cast<World&>(w_);
    Out o;
    for (char ch : kMagic) o.v((u8)ch);
    o.v(SAVE_FORMAT); o.v((u16)CONTRACT_VERSION_MAJOR); o.v((u16)CONTRACT_VERSION_MINOR);
    // Header: seed, tick, theme, build, canonical knob table, journal cursor, state hash.
    o.v(w.R.seed); o.v(w.tick);
    put_str(o, "fantasy"); put_str(o, "chronicle m1");
    put_str(o, w.knob_text);
    o.v((u64)w.journal_cursor); o.v(state_hash(nullptr));
    for (auto& d : kChunks) {
        Out c;
        d.out(c, w);
        o.v(fourcc(d.tag)); o.v((u16)1); o.v((u16)(d.contract ? CHUNK_CONTRACT : CHUNK_OPTIONAL));
        o.v((u64)c.b.size()); o.v(crc32(c.b.data(), c.b.size()));
        o.b.insert(o.b.end(), c.b.begin(), c.b.end());
    }
    return o.b;
}

bool Chronicle::save(const std::string& path) const {
    std::vector<u8> b = save_bytes();
    FILE* f = std::fopen(path.c_str(), "wb");
    if (!f) return false;
    bool ok = std::fwrite(b.data(), 1, b.size(), f) == b.size();
    return std::fclose(f) == 0 && ok;
}

bool Chronicle::peek(const std::vector<u8>& b, u64& seed, Tick& tick) {
    In in; in.p = b.data(); in.n = b.size();
    if (b.size() < 16 || std::memcmp(b.data(), kMagic, 8) != 0) return false;
    in.pos = 8;
    u32 fmt; u16 ma, mi; in.v(fmt); in.v(ma); in.v(mi); in.v(seed); in.v(tick);
    return in.ok;
}

bool Chronicle::load_bytes(const std::vector<u8>& b, const std::string& schema_path, std::string& err) {
    In in; in.p = b.data(); in.n = b.size();
    if (b.size() < 16 || std::memcmp(b.data(), kMagic, 8) != 0) { err = "not a RLMSAVE file"; return false; }
    in.pos = 8;
    u32 fmt = 0; u16 ma = 0, mi = 0; in.v(fmt); in.v(ma); in.v(mi);
    if (fmt != SAVE_FORMAT) { err = "unknown save format"; return false; }
    if (ma != CONTRACT_VERSION_MAJOR) { err = "contract major mismatch (save " + std::to_string(ma) + ", build " + std::to_string(CONTRACT_VERSION_MAJOR) + ")"; return false; }
    if (mi > CONTRACT_VERSION_MINOR) { err = "save is from a newer contract minor"; return false; }
    u64 seed = 0; Tick tick = 0; std::string theme, build, knobs_text;
    in.v(seed); in.v(tick);
    if (!get_str(in, theme) || !get_str(in, build) || !get_str(in, knobs_text)) { err = "truncated header"; return false; }
    u64 jc = 0, hash = 0; in.v(jc); in.v(hash);
    if (!in.ok) { err = "truncated header"; return false; }
    // The Map, routes and culture means regenerate from seed + the stored knob table (worldgen);
    // every contract table is then replaced by the snapshot.
    Knobs k;
    if (!k.load_resolved(schema_path, knobs_text, err)) return false;
    create(k, seed);
    if (w_.knob_text != knobs_text) { err = "knob table does not round-trip through the schema"; return false; }
    World& w = w_;
    w.persons.clear(); w.hpersons.clear(); w.households.clear(); w.settlements.clear(); w.provinces.clear();
    w.factions.clear(); w.parties.clear(); w.situations.clear(); w.events.clear(); w.reactions.clear(); w.journal.clear();
    for (auto& d : kChunks) {
        u32 cc = 0; u16 ver = 0, flags = 0; u64 len = 0; u32 crc = 0;
        in.v(cc); in.v(ver); in.v(flags); in.v(len); in.v(crc);
        if (!in.ok || in.pos + len > in.n) { err = std::string("truncated chunk ") + d.tag; return false; }
        if (cc != fourcc(d.tag)) { err = std::string("expected chunk ") + d.tag; return false; }
        if (crc32(in.p + in.pos, (size_t)len) != crc) { err = std::string("crc mismatch in ") + d.tag; return false; }
        In c; c.p = in.p + in.pos; c.n = (size_t)len;
        d.in(c, w);
        if (!c.ok || c.pos != c.n) { err = std::string("malformed chunk ") + d.tag; return false; }
        in.pos += (size_t)len;
    }
    w.rebuild_derived();
    if (state_hash(nullptr) != hash) { err = "state hash after load differs from the saved hash"; return false; }
    return true;
}

bool Chronicle::load(const std::string& path, const std::string& schema_path, std::string& err) {
    FILE* f = std::fopen(path.c_str(), "rb");
    if (!f) { err = "cannot open " + path; return false; }
    std::vector<u8> b;
    u8 buf[65536];
    for (size_t n; (n = std::fread(buf, 1, sizeof buf, f)) > 0;) b.insert(b.end(), buf, buf + n);
    std::fclose(f);
    return load_bytes(b, schema_path, err);
}
} // namespace chr
