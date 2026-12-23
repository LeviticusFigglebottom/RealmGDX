# Cloud lead PR: six worlds and every way to start, and the centuries behind them

You own rows 1 and 13 of `docs/cloud/SLICE_PLAN.md`. Read first: that plan, `docs/VISION.md` (sections 2 to 4 are law), `docs/WORLD_VITALITY.md`, `docs/cloud/CLOUD_BRIEF.md` for the toolchain and rules, `docs/cloud/qa/AUDIT_3.md`.

**Aim:** a player who picks a preset gets a world with a character of its own, seen in the first hour and more so after three days: who rules and how, what is scarce, what people fear, who the enemy is, what a poor man can become. And the world goes on by itself for centuries without freezing, collapsing or becoming one realm.

**Base:** `claude/cloud-z-nextfix` until `claude/one` exists, then that. Branches `claude/cloud-pr-<part>`.

1. **Look first.** `docs/cloud/pr/PRESETS.md`: for each of the six world presets and each way to start, what the player really meets by keys in the first hour and by day three (QA's drivers are the model), against what its text on the screen promises. Name what is the same in all.
2. **Then make them differ**, by data and existing systems, not by new ones: rulers, laws, prices, dangers, people's talk, the realm's quarrel, first errands, the look of a town in that condition. The dullest first. No preset may promise what the world does not keep.
3. **Own settings:** every setting in New Journey changes the world he then walks in. A setting that does nothing is given its effect.
4. **Centuries:** the soak of VISION 4.2 over six presets, ten seeds, 300 years, on this tree; bands kept or the cause repaired. Same seed and same deeds give the same history, also across a save.
5. **His mark:** what a player did in his first year is still to be seen in year ten by someone who walks there: a name, a ruin, a ruler, a price, a custom.
6. **Blind test for QA:** three days in each, without the title being told; QA must name the preset.

**Rules:** as in `CLOUD_BRIEF.md`. Tests by keys with a planted fault; deterministic; words by X's style sheet; `chronicle/` changes named, with goldens. Never push to `main`, `claude/overhaul-integration` or another lane's branch; never force-push. The repository is public: no personal data, no local paths. Report in `docs/cloud/STATUS_PR.md` on `claude/cloud-hub`: sha, what is proved, what is not, what the PC must look at. Read `INBOX_PR.md` at least every 30 minutes. Test boxes are shared: named suites, not full lists.
