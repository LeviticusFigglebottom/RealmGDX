# Request 1223_054401_worldgen-forms
- lane: worldgen-forms
- branch: claude/prod-worldgen-forms
- commit: b4a6de023611fe2735cd6dc57e1e117120b2affc
- suites: one headless tool, please BEFORE the rest of worldgen's (the lead's word: row 4 waits for it): import first, then --script res://world/settlement/tools/peoples_table.gd -- seeds=1,7 grow=1 out=<abs>/peoples.json . If it stops with a script error, print it and stop. Else: count the SCRIPT ERRORs, print the lines that begin with 'P ' but not 'P {' in the RES, and commit the whole peoples.json beside it as docs/cloud/gate/RES_<name>_peoples.json. It replaces nothing of prod-worldgen-near or prod-worldgen2.
