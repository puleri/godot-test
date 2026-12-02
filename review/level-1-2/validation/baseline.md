# Regression baseline

Godot 4.7.2 headless with fixed-fps 60, before the level or its transition was implemented. Each suite ran in a fresh process. The chapter-spanning 1–1 test drives some movement through velocity and calls move_and_slide directly. Its timing differs from a normal playthrough.

| Suite | Result | Observation |
|---|---|---|
| test_controller_input | passed | PASS: Releasing Circle interrupts objective work |
| test_last_barrel | failed | Movement interrupted at (-6.095003, 0.478512, 3.399617) toward (-6.1, 0.0, 3.55) / Rook was spotted.  Retrying from the checkpoint… |
| test_last_barrel_alley_camera | passed | PASS smooth alley tracking, stable heading and corner visibility |
| test_last_barrel_backdoor | passed | PASS back door chair, clearance, and escape objective |
| test_last_barrel_bedroom_office | passed | PASS expanded bedroom floor, room view, and shipmaster response |
| test_last_barrel_concealment_fade | passed | PASS hidden eye and unchanged player materials |
| test_last_barrel_guard_turn | passed | PASS head, shoulders, hips and feet turn sequence |
| test_last_barrel_quarters_dispatch | passed | PASS quarters clues, latch, and signed receipt |
| test_last_barrel_quarters_start | passed | PASS quarters playtest scene and restart |
| test_last_barrel_quarters_watch | failed | SCRIPT ERROR: Assertion failed: The landing watch warns the player before confirming a sighting |
| test_last_barrel_rooms | passed | PASS room floors and door visibility |
| test_last_barrel_stair_peek | passed | PASS upstairs fade, stair peek, and detection on the landing |
| test_last_barrel_west_quay | passed | PASS warehouse backdrop clears the expanded quay |
| test_movement_tuning | passed | MOVEMENT TUNING: 24 passed, 0 failed |

The separate awareness-integration baseline run by the builder passed nine of eleven checks. Two short movement samples missed their expected full footstep noise radius. See final validation for the state after integration.
