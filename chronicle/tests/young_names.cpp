// Six worlds, the old promotion and the new side by side (SIM_CONTRACT 20.25): a count for the lead's page.
//   young_names <years> <seeds> [preset]     "errors": how many standard errors the change is from none, over the worlds pairwise; under 2.5 it may be chance
#include "chronicle.h"
#include "world.h"
#include "knobs.h"
#include "sim_time.h"
#include <cstdio>
#include <cstdlib>
#include <cmath>
#include <string>
#include <vector>
using namespace chr;
struct R { double age = 0, over50 = 0, under35 = 0, wed = 0, kids = 0, named = 0; double births = 0, weddings = 0, pacts = 0, succ = 0, noheir = 0, wars = 0, ruined = 0, towns = 0, people = 0, realms = 0, plots = 0, revolts = 0, battles = 0, crises = 0, fell = 0, unions = 0; };
static void add(R& a, const R& b) { double* x = (double*)&a; const double* y = (const double*)&b; for (size_t i = 0; i < sizeof(R) / sizeof(double); ++i) x[i] += y[i]; }
int main(int c, char** v) {
    const int years = c > 1 ? std::atoi(v[1]) : 200, seeds = c > 2 ? std::atoi(v[2]) : 3;
    R all[2]; std::vector<R> each[2];                   // every world by itself, for the scatter
    const char* names[] = {"mean age of the named", "over fifty, %", "under 35, %", "wed, %", "children, %", "named people", "births (named)", "weddings", "marriage pacts", "successions", "of them not by the heir", "wars declared", "towns in ruins", "towns", "people", "realms", "plots formed", "revolts", "battles", "succession crises", "realms fallen", "unions by blood"};
    auto line = [&](const char* p, R* r) {
        std::printf("%s\n", p);
        for (size_t i = 0; i < sizeof(R) / sizeof(double); ++i) {
            const double a = ((double*)&r[0])[i] / seeds, b = ((double*)&r[1])[i] / seeds;
            double m = 0, q = 0; const size_t n = each[0].size();
            for (size_t j = 0; j < n; ++j) m += (((double*)&each[1][j])[i] - ((double*)&each[0][j])[i]) / (double)n;
            for (size_t j = 0; j < n; ++j) { const double d = ((double*)&each[1][j])[i] - ((double*)&each[0][j])[i] - m; q += d * d; }
            const double se = n > 1 ? std::sqrt(q / (double)(n - 1) / (double)n) : 0;
            std::printf("  %-26s %10.1f %10.1f  %+6.1f %%  %5.1f errors%s\n", names[i], a, b, a > 0 ? 100.0 * (b - a) / a : 0.0, se > 0 ? std::fabs(m) / se : 0.0, se > 0 && std::fabs(m) > 2.5 * se ? "" : "  (chance)");
        }
    };
    const std::string only = c > 3 ? v[3] : "";
    for (const char* p : {"daggerfall_classic", "old_empire", "shattered_provinces", "free_cities", "frontier_colonies", "dark_age"}) {
        if (!only.empty() && only != p) continue;
        R r[2];
        for (int s = 1; s <= seeds; ++s) for (int k = 0; k < 2; ++k) {
            std::string err; Knobs kn;
            if (!kn.load("../data/config/schema.json", std::string("../data/config/presets/") + p + ".json", {{"politics.model", "living"}, {"economy.model", "living"}}, err)) return 1;
            Chronicle ch(nullptr, 1u << 30); ch.world_mut().elders_only = k == 0;
            ch.create(kn, (u64)s); ch.world_mut().elders_only = k == 0;
            R x; int n = 0;
            for (int y = 25; y <= years; y += 25) {
                ch.run_until((Tick)y * TICKS_PER_YEAR, nullptr);
                int all_ = 0, o = 0, u = 0, w = 0, kid = 0; double sum = 0;
                ch.world().each_person([&](const Person& q) { if (!(q.flags & PF_ALIVE) || !(q.flags & PF_NOTABLE)) return; const i64 a = ch.world().age_years(q.birth_tick); ++all_; sum += (double)a; o += a >= 50; u += a < 35; w += q.spouse != 0; kid += q.role == ROLE_CHILD; });
                x.age += sum / all_; x.over50 += 100.0 * o / all_; x.under35 += 100.0 * u / all_; x.wed += 100.0 * w / all_; x.kids += 100.0 * kid / all_; x.named += all_; ++n;
            }
            x.age /= n; x.over50 /= n; x.under35 /= n; x.wed /= n; x.kids /= n; x.named /= n;
            const World& w = ch.world();
            for (auto& e : w.events) switch (e.kind) {
                case EK_BIRTH: ++x.births; break; case EK_MARRIED: ++x.weddings; break; case EK_MARRIAGE_PACT: ++x.pacts; break;
                case EK_SUCCESSION: ++x.succ; x.noheir += e.payload[0] != 0; break; case EK_WAR_DECLARED: ++x.wars; break; case EK_PLOT_FORMED: ++x.plots; break; case EK_REVOLT: ++x.revolts; break;
                case EK_BATTLE: ++x.battles; break; case EK_SUCCESSION_CRISIS: ++x.crises; break; case EK_REALM_FELL: ++x.fell; break; case EK_INHERITANCE: ++x.unions; break; default: break; }
            for (auto& st : w.settlements) { x.people += st.population; if (st.population) ++x.towns; else ++x.ruined; }
            for (auto& f : w.factions) if ((f.flags & FF_ALIVE) && f.kind == FK_REALM) ++x.realms;
            add(r[k], x); add(all[k], x); each[k].push_back(x);
        }
        line(p, r); each[0].clear(); each[1].clear(); std::fflush(stdout);
    }
    for (int k = 0; k < 2; ++k) for (size_t i = 0; i < sizeof(R) / sizeof(double); ++i) ((double*)&all[k])[i] /= 6;
    if (only.empty()) line("all six", all);
}
