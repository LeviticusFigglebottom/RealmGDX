# Request 1225_091640_motion-fall
- lane: motion-fall
- branch: claude/prod-motion-fall-save
- commit: 5088f9374f21d8d25b67135c589e1d3ac10037c8
- suites: test_health_and_minute test_defeat_frame test_every_script_loads
- note: small, for batch 9. Run test_health_and_minute twice: on 5088f9374f21d8d25b67135c589e1d3ac10037c8 (must be green) and on 53c19c050ec8b9b932cf585498cf9889237948cd (the plant: HM6 must be RED there). All HM lines of both, please; test_defeat_frame and test_every_script_loads on the first only.
