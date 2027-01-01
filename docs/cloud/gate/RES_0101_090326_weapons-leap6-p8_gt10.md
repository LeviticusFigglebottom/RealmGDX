# Result 0101_090326_weapons-leap6-p8_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-weapons-leap6 @ 62180193; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 1 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 09:08 UTC: probe_leap.** What is not named here is free.
A measurement: the LEAP, END and SUM lines are the answer, rc is no verdict.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_leap | 62180193 | **FAIL** rc=1 | 431 | 3.6 | 0 |
| probe_leap (once more) | 62180193 | **FAIL** rc=-15 | 253 | 3.6 | 0 |

**probe_leap** @ 62180193 (rc=1, 431 s)
```
  [FAIL] END 108 yaw 690 :: room got 0.60 then 0.41 there 0.36 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 0.66, eye 0.64, raise 0.00 side -1.00 his false
  [FAIL] END 111 yaw 694 :: room got 0.60 then 0.40 there 0.36 (false) tight false want -1 raise>0.35 wide>1 bad 0.00 much 0.00 was 0.61, eye 0.61, raise 0.20 side -1.00 his false
  [FAIL] END 114 yaw 697 :: room got 0.70 then 0.41 there 0.36 (false) tight false want -1 raise>0.35 wide>1 bad 0.05 much 0.00 was 0.62, eye 0.62, raise 0.35 side -1.00 his true
  [FAIL] END 117 yaw 701 :: room got 0.84 then 0.43 there 0.38 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.64, eye 0.67, raise 0.65 side -1.00 his true
  [FAIL] END 120 yaw 704 :: room got 0.99 then 0.44 there 0.41 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 0.70 side -1.00 his false
  [FAIL] END 123 yaw 708 :: room got 0.93 then 0.43 there 0.44 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 0.70 side -1.00 his false
  [FAIL] END 126 yaw 712 :: room got 0.88 then 0.43 there 0.48 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 0.70 side -1.00 his false
  [FAIL] END 129 yaw 715 :: room got 0.83 then 0.42 there 0.49 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 0.70 side -1.00 his false
  [FAIL] END 132 yaw 719 :: room got 0.76 then 0.41 there 0.46 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.70, eye 0.70, raise 0.70 side -1.00 his false
  [FAIL] END 135 yaw 722 :: room got 0.70 then 0.39 there 0.44 (false) tight false want -1 raise>0.70 wide>0 bad 0.00 much 0.00 was 0.71, eye 0.71, raise 0.70 side -1.00 his false
  [FAIL] END 138 yaw 726 :: room got 0.64 then 0.38 there 0.43 (false) tight false want -1 raise>0.70 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.67, raise 0.70 side -1.00 his false
  [FAIL] END 141 yaw 730 :: room got 0.60 then 0.37 there 0.42 (false) tight false want -1 raise>0.70 wide>0 bad 0.00 much 0.00 was 0.64, eye 0.63, raise 0.70 side -1.00 his false
  [FAIL] END 144 yaw 733 :: room got 0.63 then 0.36 there 0.41 (false) tight false want -1 raise>1.00 wide>0 bad 0.03 much 0.00 was 0.60, eye 0.61, raise 0.90 side -1.00 his true
  [FAIL] END 147 yaw 737 :: room got 0.83 then 0.36 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.64, eye 0.66, raise 1.00 side -1.00 his true
  [FAIL] END 150 yaw 740 :: room got 0.81 then 0.36 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 1.00 side -0.98 his false
  [FAIL] END 153 yaw 744 :: room got 0.80 then 0.36 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 1.00 side -0.95 his false
  [FAIL] END 156 yaw 748 :: room got 0.80 then 0.36 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 1.00 side -0.92 his false
  [FAIL] END 159 yaw 751 :: room got 0.80 then 0.36 there 0.37 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 1.00 side -0.89 his false
  [FAIL] END 162 yaw 755 :: room got 0.81 then 0.37 there 0.37 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.70, raise 1.00 side -0.78 his false
  [FAIL] END 165 yaw 758 :: room got 0.86 then 0.37 there 0.36 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.71, eye 0.71, raise 1.00 side -0.62 his false
  [FAIL] END 168 yaw 762 :: room got 0.94 then 0.38 there 0.36 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.72, eye 0.73, raise 1.00 side -0.46 his false
  [FAIL] END 171 yaw 766 :: room got 1.16 then 0.39 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.76, eye 0.78, raise 1.00 side -0.35 his false
  [FAIL] END 174 yaw 769 :: room got 1.16 then 0.41 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.80, eye 0.82, raise 1.00 side -0.35 his false
  [FAIL] END 177 yaw 773 :: room got 1.16 then 0.42 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.84, eye 0.85, raise 1.00 side -0.35 his false
  [FAIL] END 180 yaw 776 :: room got 1.16 then 0.44 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.88, eye 0.89, raise 1.00 side -0.35 his false
  [FAIL] END 183 yaw 780 :: room got 1.17 then 0.47 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.91, eye 0.92, raise 1.00 side -0.46 his false
  [FAIL] END 186 yaw 784 :: room got 1.18 then 0.49 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.93, eye 0.94, raise 1.00 side -0.62 his false
  [FAIL] END 189 yaw 787 :: room got 1.19 then 0.49 there 0.39 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.97, raise 1.00 side -0.78 his false
  [FAIL] END 192 yaw 791 :: room got 1.20 then 0.46 there 0.40 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 195 yaw 794 :: room got 1.20 then 0.44 there 0.41 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 198 yaw 798 :: room got 1.20 then 0.42 there 0.43 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 201 yaw 802 :: room got 1.20 then 0.41 there 0.45 (true) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 204 yaw 805 :: room got 1.20 then 0.40 there 0.47 (true) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 207 yaw 809 :: room got 1.18 then 0.99 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.03 was 0.96, eye 0.96, raise 1.00 side -0.45 his false
  [FAIL] END 210 yaw 812 :: room got 1.16 then 1.18 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.08 was 0.96, eye 0.97, raise 1.00 side -0.10 his false
  [FAIL] END 213 yaw 816 :: room got 1.16 then 1.47 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.13 was 1.05, eye 1.05, raise 1.00 side 0.25 his false
  [FAIL] END 216 yaw 820 :: room got 1.17 then 2.23 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.18 was 1.06, eye 1.06, raise 1.00 side 0.60 his false
  [FAIL] END 219 yaw 823 :: room got 1.20 then 2.21 there 0.42 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.23 was 1.07, eye 1.08, raise 1.00 side 0.94 his false
  [FAIL] END 222 yaw 827 :: room got 1.21 then 2.20 there 0.41 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.28 was 1.09, eye 1.09, raise 1.00 side 0.97 his false
  [FAIL] END 225 yaw 830 :: room got 1.22 then 2.19 there 0.39 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.33 was 1.10, eye 1.10, raise 1.00 side 1.00 his false
```

probe_leap @ 62180193, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [FAIL] END 108 yaw 690 :: room got 0.60 then 0.41 there 0.36 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 0.66, eye 0.64, raise 0.00 side -1.00 his false
  [FAIL] END 111 yaw 694 :: room got 0.60 then 0.40 there 0.36 (false) tight false want -1 raise>0.35 wide>1 bad 0.00 much 0.00 was 0.61, eye 0.61, raise 0.20 side -1.00 his false
  [FAIL] END 114 yaw 697 :: room got 0.70 then 0.41 there 0.36 (false) tight false want -1 raise>0.35 wide>1 bad 0.05 much 0.00 was 0.62, eye 0.62, raise 0.35 side -1.00 his true
  [FAIL] END 117 yaw 701 :: room got 0.84 then 0.43 there 0.38 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.64, eye 0.67, raise 0.65 side -1.00 his true
  [FAIL] END 120 yaw 704 :: room got 0.99 then 0.44 there 0.41 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 0.70 side -1.00 his false
  [FAIL] END 123 yaw 708 :: room got 0.93 then 0.43 there 0.44 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 0.70 side -1.00 his false
  [FAIL] END 126 yaw 712 :: room got 0.88 then 0.43 there 0.48 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 0.70 side -1.00 his false
  [FAIL] END 129 yaw 715 :: room got 0.83 then 0.42 there 0.49 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 0.70 side -1.00 his false
  [FAIL] END 132 yaw 719 :: room got 0.76 then 0.41 there 0.46 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.70, eye 0.70, raise 0.70 side -1.00 his false
  [FAIL] END 135 yaw 722 :: room got 0.70 then 0.39 there 0.44 (false) tight false want -1 raise>0.70 wide>0 bad 0.00 much 0.00 was 0.71, eye 0.71, raise 0.70 side -1.00 his false
  [FAIL] END 138 yaw 726 :: room got 0.64 then 0.38 there 0.43 (false) tight false want -1 raise>0.70 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.67, raise 0.70 side -1.00 his false
  [FAIL] END 141 yaw 730 :: room got 0.60 then 0.37 there 0.42 (false) tight false want -1 raise>0.70 wide>0 bad 0.00 much 0.00 was 0.64, eye 0.63, raise 0.70 side -1.00 his false
  [FAIL] END 144 yaw 733 :: room got 0.63 then 0.36 there 0.41 (false) tight false want -1 raise>1.00 wide>0 bad 0.03 much 0.00 was 0.60, eye 0.61, raise 0.90 side -1.00 his true
  [FAIL] END 147 yaw 737 :: room got 0.83 then 0.36 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.64, eye 0.66, raise 1.00 side -1.00 his true
  [FAIL] END 150 yaw 740 :: room got 0.81 then 0.36 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 1.00 side -0.98 his false
  [FAIL] END 153 yaw 744 :: room got 0.80 then 0.36 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 1.00 side -0.95 his false
  [FAIL] END 156 yaw 748 :: room got 0.80 then 0.36 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 1.00 side -0.92 his false
  [FAIL] END 159 yaw 751 :: room got 0.80 then 0.36 there 0.37 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 1.00 side -0.89 his false
  [FAIL] END 162 yaw 755 :: room got 0.81 then 0.37 there 0.37 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.70, raise 1.00 side -0.78 his false
  [FAIL] END 165 yaw 758 :: room got 0.86 then 0.37 there 0.36 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.71, eye 0.71, raise 1.00 side -0.62 his false
  [FAIL] END 168 yaw 762 :: room got 0.94 then 0.38 there 0.36 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.72, eye 0.73, raise 1.00 side -0.46 his false
  [FAIL] END 171 yaw 766 :: room got 1.16 then 0.39 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.76, eye 0.78, raise 1.00 side -0.35 his false
  [FAIL] END 174 yaw 769 :: room got 1.16 then 0.41 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.80, eye 0.82, raise 1.00 side -0.35 his false
  [FAIL] END 177 yaw 773 :: room got 1.16 then 0.42 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.84, eye 0.85, raise 1.00 side -0.35 his false
  [FAIL] END 180 yaw 776 :: room got 1.16 then 0.44 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.88, eye 0.89, raise 1.00 side -0.35 his false
  [FAIL] END 183 yaw 780 :: room got 1.17 then 0.47 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.91, eye 0.92, raise 1.00 side -0.46 his false
  [FAIL] END 186 yaw 784 :: room got 1.18 then 0.49 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.93, eye 0.94, raise 1.00 side -0.62 his false
  [FAIL] END 189 yaw 787 :: room got 1.19 then 0.49 there 0.39 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.97, raise 1.00 side -0.78 his false
  [FAIL] END 192 yaw 791 :: room got 1.20 then 0.46 there 0.40 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 195 yaw 794 :: room got 1.20 then 0.44 there 0.41 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 198 yaw 798 :: room got 1.20 then 0.42 there 0.43 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 201 yaw 802 :: room got 1.20 then 0.41 there 0.45 (true) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 204 yaw 805 :: room got 1.20 then 0.40 there 0.47 (true) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 207 yaw 809 :: room got 1.18 then 0.99 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.03 was 0.96, eye 0.96, raise 1.00 side -0.45 his false
  [FAIL] END 210 yaw 812 :: room got 1.16 then 1.18 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.08 was 0.96, eye 0.97, raise 1.00 side -0.10 his false
  [FAIL] END 213 yaw 816 :: room got 1.16 then 1.47 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.13 was 1.05, eye 1.05, raise 1.00 side 0.25 his false
  [FAIL] END 216 yaw 820 :: room got 1.17 then 2.23 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.18 was 1.06, eye 1.06, raise 1.00 side 0.60 his false
  [FAIL] END 219 yaw 823 :: room got 1.20 then 2.21 there 0.42 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.23 was 1.07, eye 1.08, raise 1.00 side 0.94 his false
  [FAIL] END 222 yaw 827 :: room got 1.21 then 2.20 there 0.41 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.28 was 1.09, eye 1.09, raise 1.00 side 0.97 his false
  [FAIL] END 225 yaw 830 :: room got 1.22 then 2.19 there 0.39 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.33 was 1.10, eye 1.10, raise 1.00 side 1.00 his false
  [FAIL] END 228 yaw 834 :: room got 1.22 then 2.20 there 0.38 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.38 was 1.11, eye 1.12, raise 1.00 side 1.00 his false
  [FAIL] END 231 yaw 838 :: room got 1.22 then 2.21 there 0.38 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.43 was 1.12, eye 1.13, raise 1.00 side 1.00 his false
  [FAIL] END 234 yaw 841 :: room got 1.22 then 4.00 there 0.37 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.48 was 1.13, eye 1.14, raise 1.00 side 1.00 his false
  [FAIL] END 237 yaw 845 :: room got 1.21 then 4.00 there 0.37 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.53 was 1.14, eye 1.14, raise 1.00 side 1.00 his false
  [FAIL] END 240 yaw 848 :: room got 1.21 then 4.00 there 0.36 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.58 was 1.15, eye 1.15, raise 1.00 side 1.00 his false
  [FAIL] END 243 yaw 852 :: room got 1.21 then 4.00 there 0.36 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.63 was 1.16, eye 1.16, raise 1.00 side 1.00 his false
  [FAIL] SUM a small house, a host without one before 0: eyes 17 of 1528, changes 1 (0 turning), middle 110, wall 0, cut 0, leap 0.32; to the corner by the post after 0.32 s: in the picture; 
  [PASS] RL1 :: a small house, a host without one: 1528 ticks, his own eyes 1 %, 1 changes (0 while he looks round) to the corner by the post after 0.32 s: in the picture; 
  [PASS] RL2 :: a small house, a host without one: cut in 0 ticks 
  [PASS] RL2 :: a small house, a host without one: in the middle of the picture in 110 of 1528 ticks looks round at the corner by the post after 0.55 s arm 2.22 raised 0.00 side 0.68 narrow 0.5; looks round at the end wall after 1.43 s arm 1.40 raised 0.00 side 0.56 narrow 0.0; looks round at the other corner after 3.08 s arm 0.94 raised 1.00 side -0.62 narrow 0.6; 
  [PASS] RL8 :: a small house, a host without one: in or behind a wall in 0 of 1528 ticks 
  [PASS] RL10 :: a small house, a host without one: the picture looks at most 0.0 degrees beside where he looks
  [PASS] RL3 :: a small house, a host without one: at most 0.32 m in a tick (looks round at the end wall after 0.62 s, arm 2.87 of 1.83, raised 0.00, side 1.00, by (-0.11, -0.06, -0.29))
  [FAIL] SUM a small house, a host with its own view before 0: eyes 17 of 1528, changes 1 (0 turning), middle 118, wall 0, cut 0, leap 0.38; to the corner by the post after 0.32 s: in the picture; 
  [PASS] RL1 :: a small house, a host with its own view: 1528 ticks, his own eyes 1 %, 1 changes (0 while he looks round) to the corner by the post after 0.32 s: in the picture; 
  [PASS] RL2 :: a small house, a host with its own view: cut in 0 ticks 
  [PASS] RL2 :: a small house, a host with its own view: in the middle of the picture in 118 of 1528 ticks looks round at the corner by the post after 0.52 s arm 1.88 raised 0.00 side 0.78 narrow 0.3; looks round at the corner by the post after 3.77 s arm 1.07 raised 1.00 side -0.45 narrow 0.0; looks round at the other corner after 2.95 s arm 0.86 raised 1.00 side -0.35 narrow 1.0; 
  [PASS] RL8 :: a small house, a host with its own view: in or behind a wall in 0 of 1528 ticks 
  [PASS] RL10 :: a small house, a host with its own view: the picture looks at most 0.0 degrees beside where he looks
  [PASS] RL3 :: a small house, a host with its own view: at most 0.38 m in a tick (to the end wall after 0.48 s, arm 3.01 of 3.30, raised 0.00, side 1.00, by (0.12, 0.08, 0.35))
  [PASS] RL4 :: his back to the wall: arm 0.92, his own view 0.0, cut 0 
  [PASS] RL4 :: his back to the wall: the lens in or behind it in 0 ticks
  [PASS] RL9 :: the leaf of a door stays where the open is behind it
  [PASS] RL9 :: the leaf of a door on its wall gives way, with a room behind it
  [PASS] RL9 :: a wall as thin does not
  [PASS] RL9 :: nor does it beside its end, as at a doorway
  [PASS] RL5 :: a post 1.1 m behind him: arm 2.67
       in the niche: his own view 1.0, arm 0.36, changes 0
  [PASS] RL6 :: into the niche and out: 1 changes, now 0.0
  [FAIL] SUM the Flagon's upper floor before 0: eyes 0 of 2427, changes 0 (0 turning), middle 131, wall 0, cut 0, leap 0.40; 
  [PASS] RL1 :: the Flagon's upper floor: 2427 ticks, his own eyes 0 %, 0 changes (0 while he looks round) 
  [PASS] RL2 :: the Flagon's upper floor: cut in 0 ticks 
  [PASS] RL2 :: the Flagon's upper floor: in the middle of the picture in 131 of 2427 ticks to the passage after 0.60 s arm 2.02 raised 0.00 side 0.62 narrow 0.6; looks round in the passage after 2.57 s arm 0.70 raised 0.00 side -0.05 narrow 0.0; to Marta's room after 0.43 s arm 0.99 raised 0.00 side 0.35 narrow 1.0; to the merchant's room after 0.65 s arm 1.55 raised 0.00 side -0.35 narrow 1.0; 
  [PASS] RL8 :: the Flagon's upper floor: in or behind a wall in 0 of 2427 ticks 
  [PASS] RL10 :: the Flagon's upper floor: the picture looks at most 0.0 degrees beside where he looks
  [PASS] RL3 :: the Flagon's upper floor: at most 0.40 m in a tick (to the merchant's room after 0.27 s, arm 0.93 of 2.62, raised 0.00, side -1.00, by (-0.19, -0.07, 0.34))
  [FAIL] SUM plant 2: eyes 0 of 2427, changes 0 (0 turning), middle 131, leap 0.40; 
  [FAIL] RL7 :: planted: room that counts while he turns is seen, 0 changes upstairs
  [FAIL] SUM plant 2: eyes 17 of 1528, changes 1 (0 turning), middle 110, leap 0.32; to the corner by the post after 0.32 s: in the picture; 
       HOUSE way 2: his eyes 17 of 1528, 1 changes, 0 turning, leap 0.32 to the corner by the post after 0.32 s: in the picture; 
  [FAIL] SUM plant 8: eyes 17 of 1528, changes 1 (0 turning), middle 111, leap 0.32; to the corner by the post after 0.32 s: in the picture; 
       HOUSE way 8: his eyes 17 of 1528, 1 changes, 0 turning, leap 0.32 to the corner by the post after 0.32 s: in the picture; 
  [FAIL] SUM plant 32: eyes 95 of 1528, changes 3 (2 turning), middle 84, leap 0.32; to the corner by the post after 0.32 s: in the picture; looks round at the other corner after 2.40 s: his eyes; looks round at the other corner after 3.92 s: in the picture; 
       HOUSE way 32: his eyes 95 of 1528, 3 changes, 2 turning, leap 0.32 to the corner by the post after 0.32 s: in the picture; looks round at the other corner after 2.40 s: his eyes; looks round at the other corner after 3.92 s: in the picture; 
  [PASS] RL7 :: planted: a lens that rises late over him loses him while he looks round, 2 changes
  [FAIL] SUM plant 4: eyes 17 of 1528, changes 1 (0 turning), middle 198, leap 0.40; to the corner by the post after 0.32 s: in the picture; 
  [PASS] RL7 :: planted: slow from shoulder to shoulder he is seen in the middle, 198 of 1528 ticks
       CORNER way 0: his eyes 0 of 900, 0 changes 
  [FAIL] SUM plant 0: eyes 0 of 900, changes 0 (0 turning), middle 77, leap 0.30; 
       CORNER way 2: his eyes 0 of 900, 0 changes 
  [FAIL] SUM plant 2: eyes 0 of 900, changes 0 (0 turning), middle 77, leap 0.30; 
       CORNER way 8: his eyes 0 of 900, 0 changes 
  [FAIL] SUM plant 8: eyes 0 of 900, changes 0 (0 turning), middle 106, leap 0.30; 
       CORNER way 16: his eyes 0 of 900, 0 changes 
  [PASS] RL7 :: planted: a post met at its corner is a wall, and the lens leaps 1.26 m
  [FAIL] SUM plant 16: eyes 0 of 900, changes 0 (0 turning), middle 82, leap 1.26; 
  [FAIL] SUM a small house before 0: eyes 878 of 1506, changes 9 (8 turning), middle 134, wall 0, cut 9, leap 0.33; looks round at the corner by the post after 0.72 s: in the picture; looks round at the corner by the post after 1.48 s: his eyes; to the end wall after 0.37 s: in the picture; looks round at the end wall after 1.63 s: his eyes; looks round at the end wall after 4.32 s: in the picture; looks round at the other corner after 1.13 s: his eyes; looks round at the other corner after 4.52 s: in the picture; looks round at the door again after 1.62 s: his eyes; looks round at the door again after 4.33 s: in the picture; 
       planted: a small house: 1506 ticks, his own eyes 58 %, 9 changes (8 while he looks round) looks round at the corner by the post after 0.72 s: in the picture; looks round at the corner by the post after 1.48 s: his eyes; to the end wall after 0.37 s: in the picture; looks round at the end wall after 1.63 s: his eyes; looks round at the end wall after 4.32 s: in the picture; looks round at the other corner after 1.13 s: his eyes; looks round at the other corner after 4.52 s: in the picture; looks round at the door again after 1.62 s: his eyes; looks round at the door again after 4.33 s: in the picture;  cut 9
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: planted: a picture turned 34 degrees is seen (34.4)
  [PASS] RL8 :: planted: a lens that goes into the wall behind him is seen in 443 ticks
  [PASS] RL7 :: planted: the lens of before is seen to change or to cut him
ROOM LENS: 63 checks, 1 failed
```

**probe_leap (once more)** @ 62180193 (rc=-15, 253 s)
```
  [FAIL] END 108 yaw 690 :: room got 0.60 then 0.41 there 0.36 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 0.66, eye 0.64, raise 0.00 side -1.00 his false
  [FAIL] END 111 yaw 694 :: room got 0.60 then 0.40 there 0.36 (false) tight false want -1 raise>0.35 wide>1 bad 0.00 much 0.00 was 0.61, eye 0.61, raise 0.20 side -1.00 his false
  [FAIL] END 114 yaw 697 :: room got 0.70 then 0.41 there 0.36 (false) tight false want -1 raise>0.35 wide>1 bad 0.05 much 0.00 was 0.62, eye 0.62, raise 0.35 side -1.00 his true
  [FAIL] END 117 yaw 701 :: room got 0.84 then 0.43 there 0.38 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.64, eye 0.67, raise 0.65 side -1.00 his true
  [FAIL] END 120 yaw 704 :: room got 0.99 then 0.44 there 0.41 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 0.70 side -1.00 his false
  [FAIL] END 123 yaw 708 :: room got 0.93 then 0.43 there 0.44 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 0.70 side -1.00 his false
  [FAIL] END 126 yaw 712 :: room got 0.88 then 0.43 there 0.48 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 0.70 side -1.00 his false
  [FAIL] END 129 yaw 715 :: room got 0.83 then 0.42 there 0.49 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 0.70 side -1.00 his false
  [FAIL] END 132 yaw 719 :: room got 0.76 then 0.41 there 0.46 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.70, eye 0.70, raise 0.70 side -1.00 his false
  [FAIL] END 135 yaw 722 :: room got 0.70 then 0.39 there 0.44 (false) tight false want -1 raise>0.70 wide>0 bad 0.00 much 0.00 was 0.71, eye 0.71, raise 0.70 side -1.00 his false
  [FAIL] END 138 yaw 726 :: room got 0.64 then 0.38 there 0.43 (false) tight false want -1 raise>0.70 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.67, raise 0.70 side -1.00 his false
  [FAIL] END 141 yaw 730 :: room got 0.60 then 0.37 there 0.42 (false) tight false want -1 raise>0.70 wide>0 bad 0.00 much 0.00 was 0.64, eye 0.63, raise 0.70 side -1.00 his false
  [FAIL] END 144 yaw 733 :: room got 0.63 then 0.36 there 0.41 (false) tight false want -1 raise>1.00 wide>0 bad 0.03 much 0.00 was 0.60, eye 0.61, raise 0.90 side -1.00 his true
  [FAIL] END 147 yaw 737 :: room got 0.83 then 0.36 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.64, eye 0.66, raise 1.00 side -1.00 his true
  [FAIL] END 150 yaw 740 :: room got 0.81 then 0.36 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 1.00 side -0.98 his false
  [FAIL] END 153 yaw 744 :: room got 0.80 then 0.36 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 1.00 side -0.95 his false
  [FAIL] END 156 yaw 748 :: room got 0.80 then 0.36 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 1.00 side -0.92 his false
  [FAIL] END 159 yaw 751 :: room got 0.80 then 0.36 there 0.37 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 1.00 side -0.89 his false
  [FAIL] END 162 yaw 755 :: room got 0.81 then 0.37 there 0.37 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.70, raise 1.00 side -0.78 his false
  [FAIL] END 165 yaw 758 :: room got 0.86 then 0.37 there 0.36 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.71, eye 0.71, raise 1.00 side -0.62 his false
  [FAIL] END 168 yaw 762 :: room got 0.94 then 0.38 there 0.36 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.72, eye 0.73, raise 1.00 side -0.46 his false
  [FAIL] END 171 yaw 766 :: room got 1.16 then 0.39 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.76, eye 0.78, raise 1.00 side -0.35 his false
  [FAIL] END 174 yaw 769 :: room got 1.16 then 0.41 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.80, eye 0.82, raise 1.00 side -0.35 his false
  [FAIL] END 177 yaw 773 :: room got 1.16 then 0.42 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.84, eye 0.85, raise 1.00 side -0.35 his false
  [FAIL] END 180 yaw 776 :: room got 1.16 then 0.44 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.88, eye 0.89, raise 1.00 side -0.35 his false
  [FAIL] END 183 yaw 780 :: room got 1.17 then 0.47 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.91, eye 0.92, raise 1.00 side -0.46 his false
  [FAIL] END 186 yaw 784 :: room got 1.18 then 0.49 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.93, eye 0.94, raise 1.00 side -0.62 his false
  [FAIL] END 189 yaw 787 :: room got 1.19 then 0.49 there 0.39 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.97, raise 1.00 side -0.78 his false
  [FAIL] END 192 yaw 791 :: room got 1.20 then 0.46 there 0.40 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 195 yaw 794 :: room got 1.20 then 0.44 there 0.41 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 198 yaw 798 :: room got 1.20 then 0.42 there 0.43 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 201 yaw 802 :: room got 1.20 then 0.41 there 0.45 (true) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 204 yaw 805 :: room got 1.20 then 0.40 there 0.47 (true) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 207 yaw 809 :: room got 1.18 then 0.99 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.03 was 0.96, eye 0.96, raise 1.00 side -0.45 his false
  [FAIL] END 210 yaw 812 :: room got 1.16 then 1.18 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.08 was 0.96, eye 0.97, raise 1.00 side -0.10 his false
  [FAIL] END 213 yaw 816 :: room got 1.16 then 1.47 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.13 was 1.05, eye 1.05, raise 1.00 side 0.25 his false
  [FAIL] END 216 yaw 820 :: room got 1.17 then 2.23 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.18 was 1.06, eye 1.06, raise 1.00 side 0.60 his false
  [FAIL] END 219 yaw 823 :: room got 1.20 then 2.21 there 0.42 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.23 was 1.07, eye 1.08, raise 1.00 side 0.94 his false
  [FAIL] END 222 yaw 827 :: room got 1.21 then 2.20 there 0.41 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.28 was 1.09, eye 1.09, raise 1.00 side 0.97 his false
  [FAIL] END 225 yaw 830 :: room got 1.22 then 2.19 there 0.39 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.33 was 1.10, eye 1.10, raise 1.00 side 1.00 his false
```

probe_leap (once more) @ 62180193, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [FAIL] END 108 yaw 690 :: room got 0.60 then 0.41 there 0.36 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 0.66, eye 0.64, raise 0.00 side -1.00 his false
  [FAIL] END 111 yaw 694 :: room got 0.60 then 0.40 there 0.36 (false) tight false want -1 raise>0.35 wide>1 bad 0.00 much 0.00 was 0.61, eye 0.61, raise 0.20 side -1.00 his false
  [FAIL] END 114 yaw 697 :: room got 0.70 then 0.41 there 0.36 (false) tight false want -1 raise>0.35 wide>1 bad 0.05 much 0.00 was 0.62, eye 0.62, raise 0.35 side -1.00 his true
  [FAIL] END 117 yaw 701 :: room got 0.84 then 0.43 there 0.38 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.64, eye 0.67, raise 0.65 side -1.00 his true
  [FAIL] END 120 yaw 704 :: room got 0.99 then 0.44 there 0.41 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 0.70 side -1.00 his false
  [FAIL] END 123 yaw 708 :: room got 0.93 then 0.43 there 0.44 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 0.70 side -1.00 his false
  [FAIL] END 126 yaw 712 :: room got 0.88 then 0.43 there 0.48 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 0.70 side -1.00 his false
  [FAIL] END 129 yaw 715 :: room got 0.83 then 0.42 there 0.49 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 0.70 side -1.00 his false
  [FAIL] END 132 yaw 719 :: room got 0.76 then 0.41 there 0.46 (false) tight false want -1 raise>0.70 wide>1 bad 0.00 much 0.00 was 0.70, eye 0.70, raise 0.70 side -1.00 his false
  [FAIL] END 135 yaw 722 :: room got 0.70 then 0.39 there 0.44 (false) tight false want -1 raise>0.70 wide>0 bad 0.00 much 0.00 was 0.71, eye 0.71, raise 0.70 side -1.00 his false
  [FAIL] END 138 yaw 726 :: room got 0.64 then 0.38 there 0.43 (false) tight false want -1 raise>0.70 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.67, raise 0.70 side -1.00 his false
  [FAIL] END 141 yaw 730 :: room got 0.60 then 0.37 there 0.42 (false) tight false want -1 raise>0.70 wide>0 bad 0.00 much 0.00 was 0.64, eye 0.63, raise 0.70 side -1.00 his false
  [FAIL] END 144 yaw 733 :: room got 0.63 then 0.36 there 0.41 (false) tight false want -1 raise>1.00 wide>0 bad 0.03 much 0.00 was 0.60, eye 0.61, raise 0.90 side -1.00 his true
  [FAIL] END 147 yaw 737 :: room got 0.83 then 0.36 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.64, eye 0.66, raise 1.00 side -1.00 his true
  [FAIL] END 150 yaw 740 :: room got 0.81 then 0.36 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 1.00 side -0.98 his false
  [FAIL] END 153 yaw 744 :: room got 0.80 then 0.36 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 1.00 side -0.95 his false
  [FAIL] END 156 yaw 748 :: room got 0.80 then 0.36 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 1.00 side -0.92 his false
  [FAIL] END 159 yaw 751 :: room got 0.80 then 0.36 there 0.37 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.69, raise 1.00 side -0.89 his false
  [FAIL] END 162 yaw 755 :: room got 0.81 then 0.37 there 0.37 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.69, eye 0.70, raise 1.00 side -0.78 his false
  [FAIL] END 165 yaw 758 :: room got 0.86 then 0.37 there 0.36 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.71, eye 0.71, raise 1.00 side -0.62 his false
  [FAIL] END 168 yaw 762 :: room got 0.94 then 0.38 there 0.36 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.72, eye 0.73, raise 1.00 side -0.46 his false
  [FAIL] END 171 yaw 766 :: room got 1.16 then 0.39 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.76, eye 0.78, raise 1.00 side -0.35 his false
  [FAIL] END 174 yaw 769 :: room got 1.16 then 0.41 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.80, eye 0.82, raise 1.00 side -0.35 his false
  [FAIL] END 177 yaw 773 :: room got 1.16 then 0.42 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.84, eye 0.85, raise 1.00 side -0.35 his false
  [FAIL] END 180 yaw 776 :: room got 1.16 then 0.44 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.88, eye 0.89, raise 1.00 side -0.35 his false
  [FAIL] END 183 yaw 780 :: room got 1.17 then 0.47 there 0.00 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.91, eye 0.92, raise 1.00 side -0.46 his false
  [FAIL] END 186 yaw 784 :: room got 1.18 then 0.49 there 0.38 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.93, eye 0.94, raise 1.00 side -0.62 his false
  [FAIL] END 189 yaw 787 :: room got 1.19 then 0.49 there 0.39 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.97, raise 1.00 side -0.78 his false
  [FAIL] END 192 yaw 791 :: room got 1.20 then 0.46 there 0.40 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 195 yaw 794 :: room got 1.20 then 0.44 there 0.41 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 198 yaw 798 :: room got 1.20 then 0.42 there 0.43 (false) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 201 yaw 802 :: room got 1.20 then 0.41 there 0.45 (true) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 204 yaw 805 :: room got 1.20 then 0.40 there 0.47 (true) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.96, eye 0.96, raise 1.00 side -0.80 his false
  [FAIL] END 207 yaw 809 :: room got 1.18 then 0.99 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.03 was 0.96, eye 0.96, raise 1.00 side -0.45 his false
  [FAIL] END 210 yaw 812 :: room got 1.16 then 1.18 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.08 was 0.96, eye 0.97, raise 1.00 side -0.10 his false
  [FAIL] END 213 yaw 816 :: room got 1.16 then 1.47 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.13 was 1.05, eye 1.05, raise 1.00 side 0.25 his false
  [FAIL] END 216 yaw 820 :: room got 1.17 then 2.23 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.18 was 1.06, eye 1.06, raise 1.00 side 0.60 his false
  [FAIL] END 219 yaw 823 :: room got 1.20 then 2.21 there 0.42 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.23 was 1.07, eye 1.08, raise 1.00 side 0.94 his false
  [FAIL] END 222 yaw 827 :: room got 1.21 then 2.20 there 0.41 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.28 was 1.09, eye 1.09, raise 1.00 side 0.97 his false
  [FAIL] END 225 yaw 830 :: room got 1.22 then 2.19 there 0.39 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.33 was 1.10, eye 1.10, raise 1.00 side 1.00 his false
  [FAIL] END 228 yaw 834 :: room got 1.22 then 2.20 there 0.38 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.38 was 1.11, eye 1.12, raise 1.00 side 1.00 his false
  [FAIL] END 231 yaw 838 :: room got 1.22 then 2.21 there 0.38 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.43 was 1.12, eye 1.13, raise 1.00 side 1.00 his false
  [FAIL] END 234 yaw 841 :: room got 1.22 then 4.00 there 0.37 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.48 was 1.13, eye 1.14, raise 1.00 side 1.00 his false
  [FAIL] END 237 yaw 845 :: room got 1.21 then 4.00 there 0.37 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.53 was 1.14, eye 1.14, raise 1.00 side 1.00 his false
  [FAIL] END 240 yaw 848 :: room got 1.21 then 4.00 there 0.36 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.58 was 1.15, eye 1.15, raise 1.00 side 1.00 his false
  [FAIL] END 243 yaw 852 :: room got 1.21 then 4.00 there 0.36 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.63 was 1.16, eye 1.16, raise 1.00 side 1.00 his false
  [FAIL] SUM a small house, a host without one before 0: eyes 17 of 1528, changes 1 (0 turning), middle 110, wall 0, cut 0, leap 0.32; to the corner by the post after 0.32 s: in the picture; 
  [PASS] RL1 :: a small house, a host without one: 1528 ticks, his own eyes 1 %, 1 changes (0 while he looks round) to the corner by the post after 0.32 s: in the picture; 
  [PASS] RL2 :: a small house, a host without one: cut in 0 ticks 
  [PASS] RL2 :: a small house, a host without one: in the middle of the picture in 110 of 1528 ticks looks round at the corner by the post after 0.55 s arm 2.22 raised 0.00 side 0.68 narrow 0.5; looks round at the end wall after 1.43 s arm 1.40 raised 0.00 side 0.56 narrow 0.0; looks round at the other corner after 3.08 s arm 0.94 raised 1.00 side -0.62 narrow 0.6; 
  [PASS] RL8 :: a small house, a host without one: in or behind a wall in 0 of 1528 ticks 
  [PASS] RL10 :: a small house, a host without one: the picture looks at most 0.0 degrees beside where he looks
  [PASS] RL3 :: a small house, a host without one: at most 0.32 m in a tick (looks round at the end wall after 0.62 s, arm 2.87 of 1.83, raised 0.00, side 1.00, by (-0.11, -0.06, -0.29))
  [FAIL] SUM a small house, a host with its own view before 0: eyes 17 of 1528, changes 1 (0 turning), middle 118, wall 0, cut 0, leap 0.38; to the corner by the post after 0.32 s: in the picture; 
  [PASS] RL1 :: a small house, a host with its own view: 1528 ticks, his own eyes 1 %, 1 changes (0 while he looks round) to the corner by the post after 0.32 s: in the picture; 
  [PASS] RL2 :: a small house, a host with its own view: cut in 0 ticks 
  [PASS] RL2 :: a small house, a host with its own view: in the middle of the picture in 118 of 1528 ticks looks round at the corner by the post after 0.52 s arm 1.88 raised 0.00 side 0.78 narrow 0.3; looks round at the corner by the post after 3.77 s arm 1.07 raised 1.00 side -0.45 narrow 0.0; looks round at the other corner after 2.95 s arm 0.86 raised 1.00 side -0.35 narrow 1.0; 
  [PASS] RL8 :: a small house, a host with its own view: in or behind a wall in 0 of 1528 ticks 
  [PASS] RL10 :: a small house, a host with its own view: the picture looks at most 0.0 degrees beside where he looks
  [PASS] RL3 :: a small house, a host with its own view: at most 0.38 m in a tick (to the end wall after 0.48 s, arm 3.01 of 3.30, raised 0.00, side 1.00, by (0.12, 0.08, 0.35))
  [PASS] RL4 :: his back to the wall: arm 0.92, his own view 0.0, cut 0 
  [PASS] RL4 :: his back to the wall: the lens in or behind it in 0 ticks
  [PASS] RL9 :: the leaf of a door stays where the open is behind it
  [PASS] RL9 :: the leaf of a door on its wall gives way, with a room behind it
  [PASS] RL9 :: a wall as thin does not
  [PASS] RL9 :: nor does it beside its end, as at a doorway
  [PASS] RL5 :: a post 1.1 m behind him: arm 2.67
       in the niche: his own view 1.0, arm 0.36, changes 0
  [PASS] RL6 :: into the niche and out: 1 changes, now 0.0
  [FAIL] SUM the Flagon's upper floor before 0: eyes 0 of 2427, changes 0 (0 turning), middle 131, wall 0, cut 0, leap 0.40; 
  [PASS] RL1 :: the Flagon's upper floor: 2427 ticks, his own eyes 0 %, 0 changes (0 while he looks round) 
  [PASS] RL2 :: the Flagon's upper floor: cut in 0 ticks 
  [PASS] RL2 :: the Flagon's upper floor: in the middle of the picture in 131 of 2427 ticks to the passage after 0.60 s arm 2.02 raised 0.00 side 0.62 narrow 0.6; looks round in the passage after 2.57 s arm 0.70 raised 0.00 side -0.05 narrow 0.0; to Marta's room after 0.43 s arm 0.99 raised 0.00 side 0.35 narrow 1.0; to the merchant's room after 0.65 s arm 1.55 raised 0.00 side -0.35 narrow 1.0; 
  [PASS] RL8 :: the Flagon's upper floor: in or behind a wall in 0 of 2427 ticks 
  [PASS] RL10 :: the Flagon's upper floor: the picture looks at most 0.0 degrees beside where he looks
  [PASS] RL3 :: the Flagon's upper floor: at most 0.40 m in a tick (to the merchant's room after 0.27 s, arm 0.93 of 2.62, raised 0.00, side -1.00, by (-0.19, -0.07, 0.34))
  [FAIL] SUM plant 2: eyes 0 of 2427, changes 0 (0 turning), middle 131, leap 0.40; 
  [FAIL] RL7 :: planted: room that counts while he turns is seen, 0 changes upstairs
  [FAIL] SUM plant 2: eyes 17 of 1528, changes 1 (0 turning), middle 110, leap 0.32; to the corner by the post after 0.32 s: in the picture; 
       HOUSE way 2: his eyes 17 of 1528, 1 changes, 0 turning, leap 0.32 to the corner by the post after 0.32 s: in the picture; 
  [FAIL] SUM plant 8: eyes 17 of 1528, changes 1 (0 turning), middle 111, leap 0.32; to the corner by the post after 0.32 s: in the picture; 
       HOUSE way 8: his eyes 17 of 1528, 1 changes, 0 turning, leap 0.32 to the corner by the post after 0.32 s: in the picture; 
```
