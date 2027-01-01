# RES idle_0101_witness_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 16:56 UTC. claude/cloud-n-drill 5a72338ac. GT7's own question while the queue is empty: why of those who saw the theft only one says so (test_town_services_gate, witness; 0101_133118_n-drill2).
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 2 suites.

**Found, two causes; both know what they saw (ValleyLawTowns.what_saw has their words), and they are not silent out of a rule about witnesses.** Two runs of Haliathas alone, one green (2 of 3), one red (1 of 3):
- **Quince Owlbreath never says it, in both runs: his own matter comes instead.** His whole greeting is one line of kind "deed" ("It's shut because I shut it. The rye's resting ...", data/themes/fantasy/hamlets/matters.json). SettlementTalk adds the witness line only later on (settlement_talk.gd:322 and on), and for him the answer has gone out before. A player who strikes somebody before his eyes hears about the rye. Whether that is wanted is the lane's to say; the words for it are there.
- **Elder Puddlepocket was not the one he spoke with: the suite's.** He was 3.2 m from the elder when he pressed E and the talk opened with somebody nearer (settlement_hamlet_3_p23), who had seen nothing. The suite takes any open talk for the right one. It should ask `talk.talking_key == a.key` and else close, run up and try again.
With two or three witnesses one of these is enough to make the row red; with eight (Evorias alone) it does not show.

## Red
- `test_town_services_gate:the witnesses of Haliathas, 2` rc 1, 306 s, 0 SCRIPT ERROR, peak 5848 MB, 0 beside at start
    - FAIL Haliathas (hedgefolk, village, seed 7, settlement_hamlet_3): witness  [3 saw it, 1 said so ["settlement_hamlet_3_p5: I saw you raise your hand to them. Keep it down while I am by."]28]
    - SERVICES GATE: 1 FAILED

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_town_services_gate -- the witnesses of Haliathas, 1 | 5a72338ac | pass | 308 | 5.8 | yes |
