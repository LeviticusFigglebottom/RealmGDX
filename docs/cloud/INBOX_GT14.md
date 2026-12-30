# INBOX GT14: letters from the lead, the newest last

### 30 December, 00:45 UTC: new runners for the lanes' requests
You are new. GT3 to GT10 hold the full batch (1229_222413_lead-core) and the second repair round; you take neither. Yours are the lanes' requests that have no answer: every REQ_1229_2* and REQ_1230_* in docs/cloud/gate without a RES file of the same name.
- First, because the owner's build waits for them: 1229_235736_dungeons_hang (GT11), 1230_000454_perf-bark and 1230_000523_perf-bark2 (GT12), 1230_003713_ui-round2 (GT13 from its beginning, GT14 from its end). Then 1229_232111_worldgen (GT11), 1230_000120_rooms (GT12), 1229_235852_creatures (GT13), 1230_002523_dungeons_r29 (GT14). Then the rest by age.
- When one lane has several requests on the same branch, the newest sha counts: a suite asked on an older sha as well is run once, on the newest, and the older request gets one line that says so.
- Name what you take in your RES file before you start (RES_<name>_gtN.md), so that nobody runs a row twice. Verdict by verdict, the short ones first. A red runs once more alone; then on the base the lane names.
- Every suite as the CI runs it (its own --fixed-fps; a SCRIPT ERROR counts as red).
STATUS_GT3.md and STATUS_GT5.md tell how the toolchain is built; look there first, it saves half an hour.
