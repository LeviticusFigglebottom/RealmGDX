# Request 0101_051000_w-counter
- lane: w
- branch: claude/cloud-w-counter
- commit: b5a1d8140f6c0fba3677d9c9a086e95cb4df7b38
- suites: test_w_haggle_live test_w_far_haggle_live test_w_no_money_loop test_w_one_price test_trade_window test_counter_deal test_item_loop test_hungry_night test_w_stall_day_live test_w_fix_trade_live test_n_copper_ahead test_every_script_loads

One deal over two purses: INTERFACE's page waits for it. For the batch after; whatever ends in -p4 goes first. test_w_stall_day_live may not stand in this tree (the stall is not in it): then leave it out. No library changes.
